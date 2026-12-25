#!/usr/bin/env python3
"""
Rig and skin NobleCrow's 'Low Poly PSX Skeleton' (CC-BY-4.0) onto Godot 4's
23-bone SkeletonProfileHumanoid (T-Pose) so it plays all animations from
UAL_Standard.res and MeleeLib.res natively via %GeneralSkeleton with zero
retargeting distortion, while preserving the original mesh, UVs, normals,
alpha-mask PSX texture (Nearest filter), and CC-BY-4.0 attribution metadata.
"""

import json
import math
import os
import struct
import sys
from collections import defaultdict, deque


# ---------------------------------------------------------------------------
# Vector, Quaternion & Matrix Helpers
# ---------------------------------------------------------------------------

def v_add(a, b):
    return (a[0] + b[0], a[1] + b[1], a[2] + b[2])


def v_sub(a, b):
    return (a[0] - b[0], a[1] - b[1], a[2] - b[2])


def v_scale(a, s):
    return (a[0] * s, a[1] * s, a[2] * s)


def v_dot(a, b):
    return a[0] * b[0] + a[1] * b[1] + a[2] * b[2]


def v_cross(a, b):
    return (
        a[1] * b[2] - a[2] * b[1],
        a[2] * b[0] - a[0] * b[2],
        a[0] * b[1] - a[1] * b[0],
    )


def v_len(a):
    return math.sqrt(v_dot(a, a))


def v_norm(a):
    l = v_len(a)
    return (a[0] / l, a[1] / l, a[2] / l) if l > 1e-8 else (0.0, 1.0, 0.0)


def q_mul(a, b):
    ax, ay, az, aw = a
    bx, by, bz, bw = b
    return (
        aw * bx + ax * bw + ay * bz - az * by,
        aw * by - ax * bz + ay * bw + az * bx,
        aw * bz + ax * by - ay * bx + az * bw,
        aw * bw - ax * bx - ay * by - az * bz,
    )


def q_conj(q):
    return (-q[0], -q[1], -q[2], q[3])


def q_norm(q):
    l = math.sqrt(q[0] ** 2 + q[1] ** 2 + q[2] ** 2 + q[3] ** 2)
    return tuple(c / l for c in q) if l > 1e-8 else (0.0, 0.0, 0.0, 1.0)


def q_rotate_vec(q, v):
    qx, qy, qz, qw = q
    t = v_scale(v_cross((qx, qy, qz), v), 2.0)
    return v_add(v_add(v, v_scale(t, qw)), v_cross((qx, qy, qz), t))


def q_to_mat3(q):
    """Return 3x3 rotation matrix as rows [r0, r1, r2]."""
    x, y, z, w = q_norm(q)
    return (
        (1.0 - 2.0 * (y * y + z * z), 2.0 * (x * y - z * w),       2.0 * (x * z + y * w)),
        (2.0 * (x * y + z * w),       1.0 - 2.0 * (x * x + z * z), 2.0 * (y * z - x * w)),
        (2.0 * (x * z - y * w),       2.0 * (y * z + x * w),       1.0 - 2.0 * (x * x + y * y)),
    )


def mat3_mul_vec(M, v):
    return (
        M[0][0] * v[0] + M[0][1] * v[1] + M[0][2] * v[2],
        M[1][0] * v[0] + M[1][1] * v[1] + M[1][2] * v[2],
        M[2][0] * v[0] + M[2][1] * v[1] + M[2][2] * v[2],
    )


def mat3_from_frame_map(src_x, src_y, src_z, dst_x, dst_y, dst_z):
    """Return 3x3 proper rotation R such that R * src_i = dst_i (orthonormal bases)."""
    # R = [dst_x dst_y dst_z] * [src_x src_y src_z]^T
    R = []
    for r in range(3):
        row = []
        for c in range(3):
            row.append(dst_x[r] * src_x[c] + dst_y[r] * src_y[c] + dst_z[r] * src_z[c])
        R.append(tuple(row))
    return tuple(R)


def inverse_bind_matrix_col_major(world_pos, world_quat):
    """Inverse of T(world_pos) * R(world_quat), column-major 16 floats."""
    R = q_to_mat3(world_quat)
    px, py, pz = -world_pos[0], -world_pos[1], -world_pos[2]
    tx = R[0][0] * px + R[1][0] * py + R[2][0] * pz
    ty = R[0][1] * px + R[1][1] * py + R[2][1] * pz
    tz = R[0][2] * px + R[1][2] * py + R[2][2] * pz
    return [
        R[0][0], R[0][1], R[0][2], 0.0,
        R[1][0], R[1][1], R[1][2], 0.0,
        R[2][0], R[2][1], R[2][2], 0.0,
        tx,      ty,      tz,      1.0,
    ]


def clamp(v, lo, hi):
    return max(lo, min(hi, v))


def smoothstep(e0, e1, x):
    t = clamp((x - e0) / (e1 - e0), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


# ---------------------------------------------------------------------------
# glTF Reader Helpers
# ---------------------------------------------------------------------------

def load_glb(path):
    with open(path, "rb") as f:
        magic, version, length = struct.unpack("<4sII", f.read(12))
        assert magic == b"glTF" and version == 2, f"Not a valid GLB 2.0: {path}"
        c0_len, c0_type = struct.unpack("<I4s", f.read(8))
        assert c0_type == b"JSON"
        gltf = json.loads(f.read(c0_len).decode("utf-8"))
        c1_len, c1_type = struct.unpack("<I4s", f.read(8))
        assert c1_type == b"BIN\x00"
        bin_data = f.read(c1_len)
    return gltf, bin_data


def read_accessor(gltf, bin_data, idx):
    acc = gltf["accessors"][idx]
    bv = gltf["bufferViews"][acc["bufferView"]]
    offset = bv.get("byteOffset", 0) + acc.get("byteOffset", 0)
    count = acc["count"]
    ctype = acc["componentType"]
    atype = acc["type"]
    fmt_map = {5120: "b", 5121: "B", 5122: "h", 5123: "H", 5125: "I", 5126: "f"}
    cnt_map = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}
    n = cnt_map[atype]
    fmt = "<" + fmt_map[ctype] * n
    stride = bv.get("byteStride") or struct.calcsize(fmt)
    out = []
    for i in range(count):
        vals = struct.unpack_from(fmt, bin_data, offset + i * stride)
        out.append(vals[0] if n == 1 else vals)
    return out


# ---------------------------------------------------------------------------
# Rigging & Skinning Pipeline
# ---------------------------------------------------------------------------

S2 = math.sqrt(0.5)

# Anatomical joint positions measured from the 1.78m normalized skeleton in A-pose
SHOULDER_L_A = ( 0.158, 1.445, -0.016)
ELBOW_L_A    = ( 0.230, 1.186, -0.045)
WRIST_L_A    = ( 0.320, 0.915,  0.029)

SHOULDER_R_A = (-SHOULDER_L_A[0], SHOULDER_L_A[1], SHOULDER_L_A[2])
ELBOW_R_A    = (-ELBOW_L_A[0],    ELBOW_L_A[1],    ELBOW_L_A[2])
WRIST_R_A    = (-WRIST_L_A[0],    WRIST_L_A[1],    WRIST_L_A[2])

UPPER_ARM_LEN = v_len(v_sub(ELBOW_L_A, SHOULDER_L_A))  # ~0.270m
FOREARM_LEN   = v_len(v_sub(WRIST_L_A, ELBOW_L_A))     # ~0.295m

# Exact SkeletonProfileHumanoid 23-bone hierarchy (T-Pose bind pose)
BONE_SPECS = [
    ("Root",           None,            (0.000, 0.000,  0.000), (0.0,  0.0,  0.0,  1.0)),
    ("Hips",           "Root",          (0.000, 0.900,  0.012), (0.0,  0.0,  0.0,  1.0)),
    ("Spine",          "Hips",          (0.000, 1.030,  0.005), (0.0,  0.0,  0.0,  1.0)),
    ("Chest",          "Spine",         (0.000, 1.180,  0.005), (0.0,  0.0,  0.0,  1.0)),
    ("UpperChest",     "Chest",         (0.000, 1.350,  0.000), (0.0,  0.0,  0.0,  1.0)),
    ("Neck",           "UpperChest",    (0.000, 1.495, -0.008), (0.0,  0.0,  0.0,  1.0)),
    ("Head",           "Neck",          (0.000, 1.565,  0.015), (0.0,  0.0,  0.0,  1.0)),

    # Left arm (+X in T-Pose, exact skeleton bone lengths anchored at shoulder socket)
    ("LeftShoulder",   "UpperChest",    ( 0.095,                              SHOULDER_L_A[1], SHOULDER_L_A[2]), ( 0.5,  0.5,  0.5, -0.5)),
    ("LeftUpperArm",   "LeftShoulder",  ( SHOULDER_L_A[0],                    SHOULDER_L_A[1], SHOULDER_L_A[2]), ( 0.0,  1.0,  0.0,  0.0)),
    ("LeftLowerArm",   "LeftUpperArm",  ( SHOULDER_L_A[0] + UPPER_ARM_LEN,    SHOULDER_L_A[1], SHOULDER_L_A[2]), ( 0.0,  -S2,  0.0,   S2)),
    ("LeftHand",       "LeftLowerArm",  ( SHOULDER_L_A[0] + UPPER_ARM_LEN + FOREARM_LEN, SHOULDER_L_A[1], SHOULDER_L_A[2]), ( 0.0,   S2,  0.0,   S2)),

    # Right arm (-X in T-Pose)
    ("RightShoulder",  "UpperChest",    (-0.095,                              SHOULDER_R_A[1], SHOULDER_R_A[2]), ( 0.5, -0.5, -0.5, -0.5)),
    ("RightUpperArm",  "RightShoulder", ( SHOULDER_R_A[0],                    SHOULDER_R_A[1], SHOULDER_R_A[2]), ( 0.0,  1.0,  0.0,  0.0)),
    ("RightLowerArm",  "RightUpperArm", ( SHOULDER_R_A[0] - UPPER_ARM_LEN,    SHOULDER_R_A[1], SHOULDER_R_A[2]), ( 0.0,   S2,  0.0,   S2)),
    ("RightHand",      "RightLowerArm", ( SHOULDER_R_A[0] - UPPER_ARM_LEN - FOREARM_LEN, SHOULDER_R_A[1], SHOULDER_R_A[2]), ( 0.0,  -S2,  0.0,   S2)),

    # Left leg (+X, straight down)
    ("LeftUpperLeg",   "Hips",          ( 0.115, 0.892,  0.015), ( 0.0,  0.0,  1.0,  0.0)),
    ("LeftLowerLeg",   "LeftUpperLeg",  ( 0.075, 0.520,  0.018), ( 0.0,  1.0,  0.0,  0.0)),
    ("LeftFoot",       "LeftLowerLeg",  ( 0.067, 0.087, -0.005), ( 0.0,   S2,  -S2,  0.0)),
    ("LeftToes",       "LeftFoot",      ( 0.079, 0.020,  0.105), ( 0.0,  1.0,  0.0,  0.0)),

    # Right leg (-X, straight down)
    ("RightUpperLeg",  "Hips",          (-0.115, 0.892,  0.015), ( 0.0,  0.0,  1.0,  0.0)),
    ("RightLowerLeg",  "RightUpperLeg", (-0.075, 0.520,  0.018), ( 0.0,  1.0,  0.0,  0.0)),
    ("RightFoot",      "RightLowerLeg", (-0.067, 0.087, -0.005), ( 0.0,   S2,  -S2,  0.0)),
    ("RightToes",      "RightFoot",     (-0.079, 0.020,  0.105), ( 0.0,  1.0,  0.0,  0.0)),
]

BONE_INDEX = {name: i for i, (name, _, _, _) in enumerate(BONE_SPECS)}
BONE_WORLD_POS = {name: pos for name, _, pos, _ in BONE_SPECS}

BONE_WORLD_QUAT = {}
BONE_LOCAL_TRANS = {}
for _name, _pname, _wpos, _lquat in BONE_SPECS:
    if _pname is None:
        BONE_WORLD_QUAT[_name] = q_norm(_lquat)
        BONE_LOCAL_TRANS[_name] = _wpos
    else:
        _pq = BONE_WORLD_QUAT[_pname]
        BONE_WORLD_QUAT[_name] = q_norm(q_mul(_pq, _lquat))
        _delta = v_sub(_wpos, BONE_WORLD_POS[_pname])
        BONE_LOCAL_TRANS[_name] = q_rotate_vec(q_conj(_pq), _delta)


def build_arm_segment_rot(p_start, p_end, side_sign):
    """
    Build proper 3x3 rotation mapping an A-pose arm segment (p_start -> p_end)
    into the canonical T-pose frame:
      axis (+X if side_sign > 0 else -X), up (+Y), front (+Z).
    """
    a_axis = v_norm(v_sub(p_end, p_start))
    # Project world +Z perpendicular to bone axis -> forward/thumb direction
    z_proj = v_sub((0.0, 0.0, 1.0), v_scale(a_axis, v_dot((0.0, 0.0, 1.0), a_axis)))
    a_front = v_norm(z_proj)
    if side_sign > 0.0:
        # Right-handed frame: (a_axis, a_up, a_front) where a_up = a_front x a_axis
        a_up = v_norm(v_cross(a_front, a_axis))
        dst_axis = (1.0, 0.0, 0.0)
        dst_up = (0.0, 1.0, 0.0)
        dst_front = (0.0, 0.0, 1.0)
        return mat3_from_frame_map(a_axis, a_up, a_front, dst_axis, dst_up, dst_front)
    else:
        # Right-handed frame: (-a_axis, a_up, a_front) where a_up = a_axis x a_front
        a_up = v_norm(v_cross(a_axis, a_front))
        # Map (-a_axis)->(+X), a_up->(+Y), a_front->(+Z) so a_axis->(-X) with det=+1
        return mat3_from_frame_map(v_scale(a_axis, -1.0), a_up, a_front, (1.0, 0.0, 0.0), (0.0, 1.0, 0.0), (0.0, 0.0, 1.0))


def build_hand_rot(side_sign):
    """Pure +-90deg Z rotation mapping downward hand (0,-1,0) to (+-1,0,0) with palm -Y, thumb +Z."""
    a_axis = (0.0, -1.0, 0.0)
    a_front = (0.0, 0.0, 1.0)
    if side_sign > 0.0:
        a_up = (1.0, 0.0, 0.0)
        return mat3_from_frame_map(a_axis, a_up, a_front, (1.0, 0.0, 0.0), (0.0, 1.0, 0.0), (0.0, 0.0, 1.0))
    else:
        a_up = (-1.0, 0.0, 0.0)
        return mat3_from_frame_map(v_scale(a_axis, -1.0), a_up, a_front, (1.0, 0.0, 0.0), (0.0, 1.0, 0.0), (0.0, 0.0, 1.0))


def segment_mesh_topology(gpos, indices):
    """Partition welded mesh vertices cleanly into arm_L, arm_R, leg_L, leg_R, and core."""
    key_to_wid = {}
    v_to_wid = []
    wid_pos = []
    for p in gpos:
        k = (round(p[0], 4), round(p[1], 4), round(p[2], 4))
        if k not in key_to_wid:
            key_to_wid[k] = len(wid_pos)
            wid_pos.append(p)
        v_to_wid.append(key_to_wid[k])

    adj = defaultdict(set)
    for i in range(0, len(indices), 3):
        a, b, c = v_to_wid[indices[i]], v_to_wid[indices[i + 1]], v_to_wid[indices[i + 2]]
        adj[a].add(b); adj[a].add(c)
        adj[b].add(a); adj[b].add(c)
        adj[c].add(a); adj[c].add(b)

    def bfs_region(seed, cut_set):
        region = {seed}
        q = deque([seed])
        while q:
            u = q.popleft()
            for v in adj[u]:
                if v not in region and v not in cut_set:
                    region.add(v)
                    q.append(v)
        return region

    torso_cut_L = {w for w, p in enumerate(wid_pos) if p[0] <= 0.135 and p[1] >= 1.38}
    seed_arm_L = max(range(len(wid_pos)), key=lambda w: wid_pos[w][0])
    arm_L = bfs_region(seed_arm_L, torso_cut_L)

    torso_cut_R = {w for w, p in enumerate(wid_pos) if p[0] >= -0.135 and p[1] >= 1.38}
    seed_arm_R = min(range(len(wid_pos)), key=lambda w: wid_pos[w][0])
    arm_R = bfs_region(seed_arm_R, torso_cut_R)

    pelvis_cut_L = {w for w, p in enumerate(wid_pos) if (p[1] > 0.915) or (p[1] > 0.80 and p[0] < 0.11)}
    seed_leg_L = min([w for w in range(len(wid_pos)) if wid_pos[w][0] > 0.02], key=lambda w: wid_pos[w][1])
    leg_L = bfs_region(seed_leg_L, pelvis_cut_L)

    pelvis_cut_R = {w for w, p in enumerate(wid_pos) if (p[1] > 0.915) or (p[1] > 0.80 and p[0] > -0.11)}
    seed_leg_R = min([w for w in range(len(wid_pos)) if wid_pos[w][0] < -0.02], key=lambda w: wid_pos[w][1])
    leg_R = bfs_region(seed_leg_R, pelvis_cut_R)

    assert len(arm_L) == len(arm_R) == 100, f"Unexpected arm counts: L={len(arm_L)}, R={len(arm_R)}"
    assert len(leg_L) == len(leg_R) == 54, f"Unexpected leg counts: L={len(leg_L)}, R={len(leg_R)}"
    assert not (arm_L & arm_R) and not (leg_L & leg_R) and not (arm_L & leg_L)

    return v_to_wid, arm_L, arm_R, leg_L, leg_R


def compute_vertex_weights(p, region):
    """Return normalized [(bone_idx, weight), ...] (at most 4) for vertex p in A-pose Godot space."""
    x, y, z = p
    raw = []

    if region in ("arm_L", "arm_R"):
        prefix = "Left" if region == "arm_L" else "Right"
        SHLDR = BONE_INDEX[f"{prefix}Shoulder"]
        UPPER = BONE_INDEX[f"{prefix}UpperArm"]
        LOWER = BONE_INDEX[f"{prefix}LowerArm"]
        HAND = BONE_INDEX[f"{prefix}Hand"]
        UCHEST = BONE_INDEX["UpperChest"]

        ax = abs(x)
        # Shoulder socket ring (ax ~ 0.139..0.155, y >= 1.42) blends softly into shoulder/clavicle
        if y >= 1.425 and ax < 0.155:
            t_arm = smoothstep(0.138, 0.155, ax)
            raw = [(UCHEST, 0.20 * (1.0 - t_arm)), (SHLDR, 0.65 * (1.0 - t_arm) + 0.15 * t_arm), (UPPER, 0.15 * (1.0 - t_arm) + 0.85 * t_arm)]
        elif y >= 1.410 and ax < 0.168:
            raw = [(SHLDR, 0.25), (UPPER, 0.75)]
        elif y > 1.225:
            # Upper arm shaft
            raw = [(UPPER, 1.0)]
        elif y >= 1.150:
            # Elbow joint (1.208 ring -> upper-leaning, 1.164 ring -> lower-leaning)
            t_low = smoothstep(1.222, 1.152, y)
            raw = [(UPPER, 1.0 - t_low), (LOWER, t_low)]
        elif y > 0.935:
            # Forearm shaft
            raw = [(LOWER, 1.0)]
        elif y >= 0.900:
            # Wrist ring at Y ~ 0.915
            t_h = smoothstep(0.930, 0.902, y)
            raw = [(LOWER, 1.0 - t_h), (HAND, t_h)]
        else:
            # Palm & fingers
            raw = [(HAND, 1.0)]

    elif region in ("leg_L", "leg_R"):
        prefix = "Left" if region == "leg_L" else "Right"
        HIPS = BONE_INDEX["Hips"]
        THIGH = BONE_INDEX[f"{prefix}UpperLeg"]
        SHIN = BONE_INDEX[f"{prefix}LowerLeg"]
        FOOT = BONE_INDEX[f"{prefix}Foot"]
        TOES = BONE_INDEX[f"{prefix}Toes"]

        if y >= 0.865:
            # Top of femur socket
            t_hip = smoothstep(0.865, 0.920, y)
            raw = [(HIPS, 0.30 * t_hip), (THIGH, 1.0 - 0.30 * t_hip)]
        elif y > 0.595:
            raw = [(THIGH, 1.0)]
        elif y >= 0.435:
            # 4-ring knee: 0.591, 0.552, 0.494, 0.439
            t_shin = smoothstep(0.595, 0.435, y)
            raw = [(THIGH, 1.0 - t_shin), (SHIN, t_shin)]
        elif y > 0.125:
            raw = [(SHIN, 1.0)]
        elif y >= 0.062:
            # Ankle (0.106 -> 0.068)
            t_ft = smoothstep(0.118, 0.065, y)
            raw = [(SHIN, 1.0 - t_ft), (FOOT, t_ft)]
        else:
            # Foot & toes
            t_toe = smoothstep(0.045, 0.115, z)
            raw = [(FOOT, 1.0 - 0.70 * t_toe), (TOES, 0.70 * t_toe)]

    else:
        # Core: Pelvis -> Spine -> Chest -> UpperChest -> Neck -> Head
        HIPS = BONE_INDEX["Hips"]
        SPINE = BONE_INDEX["Spine"]
        CHEST = BONE_INDEX["Chest"]
        UCHEST = BONE_INDEX["UpperChest"]
        NECK = BONE_INDEX["Neck"]
        HEAD = BONE_INDEX["Head"]

        if y < 0.955:
            raw = [(HIPS, 1.0)]
        elif y < 1.080:
            t = smoothstep(0.950, 1.060, y)
            raw = [(HIPS, 1.0 - t), (SPINE, t)]
        elif y < 1.240:
            t = smoothstep(1.080, 1.210, y)
            raw = [(SPINE, 1.0 - t), (CHEST, t)]
        elif y < 1.460:
            t = smoothstep(1.240, 1.370, y)
            raw = [(CHEST, 1.0 - t), (UCHEST, t)]
        elif y < 1.520:
            # Base of neck / clavicle border
            if abs(x) > 0.065:
                # Clavicle outer tips follow UpperChest + slight Shoulder
                sh = BONE_INDEX["LeftShoulder" if x > 0 else "RightShoulder"]
                t_sh = smoothstep(0.070, 0.125, abs(x))
                raw = [(UCHEST, 1.0 - 0.35 * t_sh), (sh, 0.35 * t_sh)]
            else:
                t = smoothstep(1.460, 1.515, y)
                raw = [(UCHEST, 1.0 - t), (NECK, t)]
        elif y < 1.575:
            t = smoothstep(1.515, 1.570, y)
            raw = [(NECK, 1.0 - t), (HEAD, t)]
        else:
            raw = [(HEAD, 1.0)]

    # Normalize & pack top 4
    cleaned = sorted([(b, float(w)) for b, w in raw if w > 1e-5], key=lambda item: -item[1])[:4]
    total = sum(w for _, w in cleaned)
    if total <= 1e-6:
        cleaned = [(BONE_INDEX["Hips"], 1.0)]
        total = 1.0
    return [(b, w / total) for b, w in cleaned]


def build_apose_to_tpose_bone_transforms():
    """
    Build per-bone affine transforms (R, pivot_a, pivot_t) mapping the skeleton's
    original A-pose into exact SkeletonProfileHumanoid T-pose bind pose.
    Non-arm bones stay Identity; arm bones unfold cleanly into T-pose!
    """
    I3 = ((1.0, 0.0, 0.0), (0.0, 1.0, 0.0), (0.0, 0.0, 1.0))
    Z0 = (0.0, 0.0, 0.0)
    xforms = {i: (I3, Z0, Z0) for i in range(len(BONE_SPECS))}

    for prefix, side, s_a, e_a, w_a in (
        ("Left",   1.0, SHOULDER_L_A, ELBOW_L_A, WRIST_L_A),
        ("Right", -1.0, SHOULDER_R_A, ELBOW_R_A, WRIST_R_A),
    ):
        s_t = BONE_WORLD_POS[f"{prefix}UpperArm"]
        e_t = BONE_WORLD_POS[f"{prefix}LowerArm"]
        w_t = BONE_WORLD_POS[f"{prefix}Hand"]

        R_upper = build_arm_segment_rot(s_a, e_a, side)
        R_lower = build_arm_segment_rot(e_a, w_a, side)
        R_hand  = build_hand_rot(side)

        xforms[BONE_INDEX[f"{prefix}UpperArm"]] = (R_upper, s_a, s_t)
        xforms[BONE_INDEX[f"{prefix}LowerArm"]] = (R_lower, e_a, e_t)
        xforms[BONE_INDEX[f"{prefix}Hand"]]     = (R_hand,  w_a, w_t)

    return xforms


def apply_lbs(pos, nrm, weights, bone_xforms):
    """Apply Linear Blend Skinning from A-pose to T-pose for a single vertex + normal."""
    px, py, pz = 0.0, 0.0, 0.0
    nx, ny, nz = 0.0, 0.0, 0.0
    for bidx, w in weights:
        R, pa, pt = bone_xforms[bidx]
        dp = v_sub(pos, pa)
        rp = v_add(pt, mat3_mul_vec(R, dp))
        rn = mat3_mul_vec(R, nrm)
        px += w * rp[0]; py += w * rp[1]; pz += w * rp[2]
        nx += w * rn[0]; ny += w * rn[1]; nz += w * rn[2]
    return (px, py, pz), v_norm((nx, ny, nz))


def rig_skeleton_glb(input_path, output_path):
    gltf_in, bin_in = load_glb(input_path)
    prim_in = gltf_in["meshes"][0]["primitives"][0]
    raw_pos = read_accessor(gltf_in, bin_in, prim_in["attributes"]["POSITION"])
    raw_nrm = read_accessor(gltf_in, bin_in, prim_in["attributes"]["NORMAL"])
    raw_uv  = read_accessor(gltf_in, bin_in, prim_in["attributes"]["TEXCOORD_0"])
    raw_idx = read_accessor(gltf_in, bin_in, prim_in["indices"])

    # Extract embedded PNG texture verbatim
    img_bv = gltf_in["bufferViews"][gltf_in["images"][0]["bufferView"]]
    img_bytes = bin_in[img_bv.get("byteOffset", 0):img_bv.get("byteOffset", 0) + img_bv["byteLength"]]

    # Normalize to Godot humanoid convention: +Z forward, +Y up, +X Left, feet at Y=0, height=1.78m
    ymin = min(p[1] for p in raw_pos)
    ymax = max(p[1] for p in raw_pos)
    target_height = 1.78
    scale = target_height / (ymax - ymin)
    torso_x = [p[0] for p in raw_pos if -0.2 <= p[1] <= 0.4 and abs(p[2]) < 0.14]
    x_mid = sum(torso_x) / len(torso_x)

    apose_pos = [(-p[2] * scale, (p[1] - ymin) * scale, (p[0] - x_mid) * scale) for p in raw_pos]
    apose_nrm = [v_norm((-n[2], n[1], n[0])) for n in raw_nrm]

    # Segment mesh topologically
    v_to_wid, arm_L, arm_R, leg_L, leg_R = segment_mesh_topology(apose_pos, raw_idx)

    bone_xforms = build_apose_to_tpose_bone_transforms()

    tpose_pos = []
    tpose_nrm = []
    joints_out = []
    weights_out = []

    for vi, (p, n) in enumerate(zip(apose_pos, apose_nrm)):
        wid = v_to_wid[vi]
        if wid in arm_L:
            reg = "arm_L"
        elif wid in arm_R:
            reg = "arm_R"
        elif wid in leg_L:
            reg = "leg_L"
        elif wid in leg_R:
            reg = "leg_R"
        else:
            reg = "core"

        bw = compute_vertex_weights(p, reg)
        tp, tn = apply_lbs(p, n, bw, bone_xforms)
        tpose_pos.append(tp)
        tpose_nrm.append(tn)

        j = [0, 0, 0, 0]
        w = [0.0, 0.0, 0.0, 0.0]
        for k, (bidx, bwt) in enumerate(bw):
            j[k] = bidx
            w[k] = bwt
        joints_out.append(tuple(j))
        weights_out.append(tuple(w))

    # Build output GLB binary buffer
    bin_buf = bytearray()
    buffer_views = []
    accessors = []

    def add_bv(raw_bytes, target=None):
        while len(bin_buf) % 4 != 0:
            bin_buf.append(0)
        offset = len(bin_buf)
        bin_buf.extend(raw_bytes)
        bv = {"buffer": 0, "byteOffset": offset, "byteLength": len(raw_bytes)}
        if target is not None:
            bv["target"] = target
        idx = len(buffer_views)
        buffer_views.append(bv)
        return idx

    def add_acc(bv_idx, comp_type, count, acc_type, min_v=None, max_v=None):
        acc = {"bufferView": bv_idx, "componentType": comp_type, "count": count, "type": acc_type}
        if min_v is not None:
            acc["min"] = min_v
        if max_v is not None:
            acc["max"] = max_v
        idx = len(accessors)
        accessors.append(acc)
        return idx

    pos_bytes = b"".join(struct.pack("<3f", *p) for p in tpose_pos)
    nrm_bytes = b"".join(struct.pack("<3f", *n) for n in tpose_nrm)
    uv_bytes  = b"".join(struct.pack("<2f", *u) for u in raw_uv)
    jnt_bytes = b"".join(struct.pack("<4H", *j) for j in joints_out)
    wgt_bytes = b"".join(struct.pack("<4f", *w) for w in weights_out)
    idx_bytes = b"".join(struct.pack("<H", i) for i in raw_idx)

    pos_min = [min(p[k] for p in tpose_pos) for k in range(3)]
    pos_max = [max(p[k] for p in tpose_pos) for k in range(3)]

    acc_pos = add_acc(add_bv(pos_bytes, 34962), 5126, len(tpose_pos), "VEC3", pos_min, pos_max)
    acc_nrm = add_acc(add_bv(nrm_bytes, 34962), 5126, len(tpose_nrm), "VEC3")
    acc_uv  = add_acc(add_bv(uv_bytes,  34962), 5126, len(raw_uv),    "VEC2")
    acc_jnt = add_acc(add_bv(jnt_bytes, 34962), 5123, len(joints_out), "VEC4")
    acc_wgt = add_acc(add_bv(wgt_bytes, 34962), 5126, len(weights_out), "VEC4")
    acc_idx = add_acc(add_bv(idx_bytes, 34963), 5123, len(raw_idx), "SCALAR", [min(raw_idx)], [max(raw_idx)])

    ibm_bytes = bytearray()
    for name, _, wpos, _ in BONE_SPECS:
        mat = inverse_bind_matrix_col_major(wpos, BONE_WORLD_QUAT[name])
        ibm_bytes.extend(struct.pack("<16f", *mat))
    acc_ibm = add_acc(add_bv(bytes(ibm_bytes)), 5126, len(BONE_SPECS), "MAT4")

    bv_img = add_bv(img_bytes)

    bone_node_offset = 2
    children_map = {i: [] for i in range(len(BONE_SPECS))}
    for i, (bname, pname, _, _) in enumerate(BONE_SPECS):
        if pname is not None:
            children_map[BONE_INDEX[pname]].append(bone_node_offset + i)

    nodes = [
        {"name": "HumanoidRoot", "children": [1, bone_node_offset]},
        {"name": "SkeletonBody", "mesh": 0, "skin": 0},
    ]
    for i, (bname, pname, _, lquat) in enumerate(BONE_SPECS):
        lt = BONE_LOCAL_TRANS[bname]
        lq = q_norm(lquat)
        node = {
            "name": bname,
            "translation": [round(lt[0], 6), round(lt[1], 6), round(lt[2], 6)],
            "rotation": [round(lq[0], 6), round(lq[1], 6), round(lq[2], 6), round(lq[3], 6)],
        }
        if children_map[i]:
            node["children"] = children_map[i]
        nodes.append(node)

    while len(bin_buf) % 4 != 0:
        bin_buf.append(0)

    # Preserve original Sketchfab CC-BY-4.0 attribution metadata!
    asset_meta = {
        "version": "2.0",
        "generator": "ETERNAFALL PSX Skeleton Rigging Pipeline",
    }
    if "extras" in gltf_in.get("asset", {}):
        asset_meta["extras"] = gltf_in["asset"]["extras"]

    gltf_out = {
        "asset": asset_meta,
        "scene": 0,
        "scenes": [{"name": "Scene", "nodes": [0]}],
        "nodes": nodes,
        "samplers": [
            {
                # Nearest-neighbor filtering for authentic crisp PSX texels
                "magFilter": 9728,
                "minFilter": 9728,
                "wrapS": 10497,
                "wrapT": 10497,
            }
        ],
        "images": [{"bufferView": bv_img, "mimeType": "image/png", "name": "SkeletonPSX"}],
        "textures": [{"sampler": 0, "source": 0}],
        "materials": [
            {
                "name": "PSX_Skeleton",
                "alphaMode": "MASK",
                "alphaCutoff": 0.3,
                "doubleSided": True,
                "pbrMetallicRoughness": {
                    "baseColorTexture": {"index": 0},
                    "metallicFactor": 0.0,
                    "roughnessFactor": 0.92,
                },
            }
        ],
        "meshes": [
            {
                "name": "SkeletonMesh",
                "primitives": [
                    {
                        "attributes": {
                            "POSITION": acc_pos,
                            "NORMAL": acc_nrm,
                            "TEXCOORD_0": acc_uv,
                            "JOINTS_0": acc_jnt,
                            "WEIGHTS_0": acc_wgt,
                        },
                        "indices": acc_idx,
                        "material": 0,
                    }
                ],
            }
        ],
        "skins": [
            {
                "name": "GeneralSkeleton",
                "inverseBindMatrices": acc_ibm,
                "joints": [bone_node_offset + i for i in range(len(BONE_SPECS))],
                "skeleton": bone_node_offset,
            }
        ],
        "buffers": [{"byteLength": len(bin_buf)}],
        "bufferViews": buffer_views,
        "accessors": accessors,
    }

    json_bytes = json.dumps(gltf_out, separators=(",", ":")).encode("utf-8")
    while len(json_bytes) % 4 != 0:
        json_bytes += b" "

    total_len = 12 + 8 + len(json_bytes) + 8 + len(bin_buf)
    header = struct.pack("<III", 0x46546C67, 2, total_len)
    json_chunk = struct.pack("<II", len(json_bytes), 0x4E4F534A) + json_bytes
    bin_chunk = struct.pack("<II", len(bin_buf), 0x004E4942) + bytes(bin_buf)

    os.makedirs(os.path.dirname(output_path), exist_ok=True)
    with open(output_path, "wb") as f:
        f.write(header + json_chunk + bin_chunk)

    print(f"Wrote rigged PSX skeleton GLB -> {output_path}")
    print(f"  verts={len(tpose_pos)}, tris={len(raw_idx)//3}, bones={len(BONE_SPECS)}, pos_min={[round(v,3) for v in pos_min]}, pos_max={[round(v,3) for v in pos_max]}")


if __name__ == "__main__":
    src = sys.argv[1] if len(sys.argv) > 1 else "/Users/bytedance/Downloads/low_poly_psx_skeleton.glb"
    dst = sys.argv[2] if len(sys.argv) > 2 else os.path.join(
        os.path.dirname(os.path.dirname(os.path.abspath(__file__))),
        "assets", "characters", "low_poly_psx_skeleton.glb",
    )
    rig_skeleton_glb(src, dst)
