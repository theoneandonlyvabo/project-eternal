#!/usr/bin/env python3
"""
Rig and skin the low-poly male body GLB (/Users/bytedance/Downloads/low-poly_male_body.glb)
onto Godot 4's exact 23-bone SkeletonProfileHumanoid (T-Pose) as res://assets/models/characters/humanoid_base.glb.

Preserves the original faceted 560-tri mesh, normals, UVs, and material while unfolding
the A-pose arms cleanly into canonical T-pose so ual_standard.res, ual2_standard.res,
melee_lib.res, TwoHandGripModifier, weapons, dual-wield, and sheathing work natively via
HumanoidRoot/GeneralSkeleton with zero retargeting distortion.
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


def mat4_mul(A, B):
    out = [0.0] * 16
    for c in range(4):
        for r in range(4):
            out[c * 4 + r] = sum(A[k * 4 + r] * B[c * 4 + k] for k in range(4))
    return out


def mat4_vec(M, v):
    x, y, z = v
    return (
        M[0] * x + M[4] * y + M[8] * z + M[12],
        M[1] * x + M[5] * y + M[9] * z + M[13],
        M[2] * x + M[6] * y + M[10] * z + M[14],
    )


def mat4_dir(M, v):
    x, y, z = v
    return v_norm((
        M[0] * x + M[4] * y + M[8] * z,
        M[1] * x + M[5] * y + M[9] * z,
        M[2] * x + M[6] * y + M[10] * z,
    ))


def mat3_from_frame_map(src_x, src_y, src_z, dst_x, dst_y, dst_z):
    R = []
    for r in range(3):
        row = []
        for c in range(3):
            row.append(dst_x[r] * src_x[c] + dst_y[r] * src_y[c] + dst_z[r] * src_z[c])
        R.append(tuple(row))
    return tuple(R)


def inverse_bind_matrix_col_major(world_pos, world_quat):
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
        magic, version, _length = struct.unpack("<4sII", f.read(12))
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


def compute_node_world_matrix(gltf, target_node_idx):
    nodes = gltf["nodes"]
    parent_of = {}
    for ni, n in enumerate(nodes):
        for ch in n.get("children", []):
            parent_of[ch] = ni
    chain = []
    cur = target_node_idx
    while cur is not None:
        chain.append(cur)
        cur = parent_of.get(cur)
    chain.reverse()
    I = [1.0, 0.0, 0.0, 0.0,  0.0, 1.0, 0.0, 0.0,  0.0, 0.0, 1.0, 0.0,  0.0, 0.0, 0.0, 1.0]
    M = I
    for ni in chain:
        nm = nodes[ni].get("matrix", I)
        M = mat4_mul(M, nm)
    return M


# ---------------------------------------------------------------------------
# Anatomical Joint Specs (Measured from 1.78m Normalized low-poly_male_body)
# ---------------------------------------------------------------------------

S2 = math.sqrt(0.5)

SHOULDER_L_A = ( 0.205, 1.392, -0.036)
ELBOW_L_A    = ( 0.292, 1.190, -0.036)
WRIST_L_A    = ( 0.398, 0.934,  0.045)
HAND_TIP_L_A = ( 0.430, 0.746,  0.072)

SHOULDER_R_A = (-SHOULDER_L_A[0], SHOULDER_L_A[1], SHOULDER_L_A[2])
ELBOW_R_A    = (-ELBOW_L_A[0],    ELBOW_L_A[1],    ELBOW_L_A[2])
WRIST_R_A    = (-WRIST_L_A[0],    WRIST_L_A[1],    WRIST_L_A[2])
HAND_TIP_R_A = (-HAND_TIP_L_A[0], HAND_TIP_L_A[1], HAND_TIP_L_A[2])

UPPER_ARM_LEN = v_len(v_sub(ELBOW_L_A, SHOULDER_L_A))  # ~0.220m
FOREARM_LEN   = v_len(v_sub(WRIST_L_A, ELBOW_L_A))     # ~0.289m

# Exact SkeletonProfileHumanoid 23-bone hierarchy (identical indices to humanoid_classic.glb!)
BONE_SPECS = [
    ("Root",           None,            (0.000, 0.000,  0.000), (0.0,  0.0,  0.0,  1.0)),
    ("Hips",           "Root",          (0.000, 0.880, -0.015), (0.0,  0.0,  0.0,  1.0)),
    ("Spine",          "Hips",          (0.000, 1.000, -0.015), (0.0,  0.0,  0.0,  1.0)),
    ("Chest",          "Spine",         (0.000, 1.170, -0.015), (0.0,  0.0,  0.0,  1.0)),
    ("UpperChest",     "Chest",         (0.000, 1.345, -0.025), (0.0,  0.0,  0.0,  1.0)),
    ("Neck",           "UpperChest",    (0.000, 1.496, -0.005), (0.0,  0.0,  0.0,  1.0)),
    ("Head",           "Neck",          (0.000, 1.565,  0.005), (0.0,  0.0,  0.0,  1.0)),

    # Left arm (+X in T-Pose)
    ("LeftShoulder",   "UpperChest",    ( 0.115,                                      SHOULDER_L_A[1], SHOULDER_L_A[2]), ( 0.5,  0.5,  0.5, -0.5)),
    ("LeftUpperArm",   "LeftShoulder",  ( SHOULDER_L_A[0],                            SHOULDER_L_A[1], SHOULDER_L_A[2]), ( 0.0,  1.0,  0.0,  0.0)),
    ("LeftLowerArm",   "LeftUpperArm",  ( SHOULDER_L_A[0] + UPPER_ARM_LEN,            SHOULDER_L_A[1], SHOULDER_L_A[2]), ( 0.0,  -S2,  0.0,   S2)),
    ("LeftHand",       "LeftLowerArm",  ( SHOULDER_L_A[0] + UPPER_ARM_LEN + FOREARM_LEN, SHOULDER_L_A[1], SHOULDER_L_A[2]), ( 0.0,   S2,  0.0,   S2)),

    # Right arm (-X in T-Pose)
    ("RightShoulder",  "UpperChest",    (-0.115,                                      SHOULDER_R_A[1], SHOULDER_R_A[2]), ( 0.5, -0.5, -0.5, -0.5)),
    ("RightUpperArm",  "RightShoulder", ( SHOULDER_R_A[0],                            SHOULDER_R_A[1], SHOULDER_R_A[2]), ( 0.0,  1.0,  0.0,  0.0)),
    ("RightLowerArm",  "RightUpperArm", ( SHOULDER_R_A[0] - UPPER_ARM_LEN,            SHOULDER_R_A[1], SHOULDER_R_A[2]), ( 0.0,   S2,  0.0,   S2)),
    ("RightHand",      "RightLowerArm", ( SHOULDER_R_A[0] - UPPER_ARM_LEN - FOREARM_LEN, SHOULDER_R_A[1], SHOULDER_R_A[2]), ( 0.0,  -S2,  0.0,   S2)),

    # Left leg (+X, straight down)
    ("LeftUpperLeg",   "Hips",          ( 0.115, 0.860, -0.015), ( 0.0,  0.0,  1.0,  0.0)),
    ("LeftLowerLeg",   "LeftUpperLeg",  ( 0.130, 0.488, -0.042), ( 0.0,  1.0,  0.0,  0.0)),
    ("LeftFoot",       "LeftLowerLeg",  ( 0.154, 0.084, -0.072), ( 0.0,   S2,  -S2,  0.0)),
    ("LeftToes",       "LeftFoot",      ( 0.160, 0.015,  0.075), ( 0.0,  1.0,  0.0,  0.0)),

    # Right leg (-X, straight down)
    ("RightUpperLeg",  "Hips",          (-0.115, 0.860, -0.015), ( 0.0,  0.0,  1.0,  0.0)),
    ("RightLowerLeg",  "RightUpperLeg", (-0.130, 0.488, -0.042), ( 0.0,  1.0,  0.0,  0.0)),
    ("RightFoot",      "RightLowerLeg", (-0.154, 0.084, -0.072), ( 0.0,   S2,  -S2,  0.0)),
    ("RightToes",      "RightFoot",     (-0.160, 0.015,  0.075), ( 0.0,  1.0,  0.0,  0.0)),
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
    """Map an A-pose arm/hand segment into canonical T-pose (+X/-X axis, +Y up, +Z thumb/front)."""
    a_axis = v_norm(v_sub(p_end, p_start))
    z_proj = v_sub((0.0, 0.0, 1.0), v_scale(a_axis, v_dot((0.0, 0.0, 1.0), a_axis)))
    a_front = v_norm(z_proj)
    if side_sign > 0.0:
        a_up = v_norm(v_cross(a_front, a_axis))
        return mat3_from_frame_map(a_axis, a_up, a_front, (1.0, 0.0, 0.0), (0.0, 1.0, 0.0), (0.0, 0.0, 1.0))
    else:
        a_up = v_norm(v_cross(a_axis, a_front))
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

    # Cut cleanly right inside the shoulder ring (armpit w=1 at x=0.186, shoulder front/back at 0.210)
    torso_cut_L = {w for w, p in enumerate(wid_pos) if p[0] < 0.180 and p[1] >= 1.10}
    seed_arm_L = max(range(len(wid_pos)), key=lambda w: wid_pos[w][0])
    arm_L = bfs_region(seed_arm_L, torso_cut_L)

    torso_cut_R = {w for w, p in enumerate(wid_pos) if p[0] > -0.180 and p[1] >= 1.10}
    seed_arm_R = min(range(len(wid_pos)), key=lambda w: wid_pos[w][0])
    arm_R = bfs_region(seed_arm_R, torso_cut_R)

    # Cut cleanly right above hip crease (y > 0.855) and groin centerline (|x| < 0.02 and y > 0.78)
    pelvis_cut_L = {w for w, p in enumerate(wid_pos) if (p[1] > 0.855) or (p[0] < 0.02 and p[1] > 0.75)}
    seed_leg_L = min([w for w in range(len(wid_pos)) if wid_pos[w][0] > 0.05], key=lambda w: wid_pos[w][1])
    leg_L = bfs_region(seed_leg_L, pelvis_cut_L)

    pelvis_cut_R = {w for w, p in enumerate(wid_pos) if (p[1] > 0.855) or (p[0] > -0.02 and p[1] > 0.75)}
    seed_leg_R = min([w for w in range(len(wid_pos)) if wid_pos[w][0] < -0.05], key=lambda w: wid_pos[w][1])
    leg_R = bfs_region(seed_leg_R, pelvis_cut_R)

    assert len(arm_L) == len(arm_R) and len(arm_L) >= 40, f"Unexpected arm counts: L={len(arm_L)}, R={len(arm_R)}"
    assert len(leg_L) == len(leg_R) and len(leg_L) >= 35, f"Unexpected leg counts: L={len(leg_L)}, R={len(leg_R)}"
    assert not (arm_L & arm_R) and not (leg_L & leg_R) and not (arm_L & leg_L) and not (arm_R & leg_R)

    print(f"Segmented topology: arm_L={len(arm_L)}, arm_R={len(arm_R)}, leg_L={len(leg_L)}, leg_R={len(leg_R)}, core={len(wid_pos) - len(arm_L) - len(arm_R) - len(leg_L) - len(leg_R)}")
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
        HAND  = BONE_INDEX[f"{prefix}Hand"]
        UCHEST = BONE_INDEX["UpperChest"]

        ax = abs(x)
        # Shoulder ring (ax ~ 0.186..0.233, y >= 1.33): smooth clavicle -> upper arm transition
        if y >= 1.325 and ax <= 0.240:
            t_arm = smoothstep(0.182, 0.236, ax)
            if y < 1.36:
                # Armpit vertex blends softly with UpperChest + UpperArm so chest never pinches
                raw = [(UCHEST, 0.35), (SHLDR, 0.25), (UPPER, 0.40)]
            else:
                raw = [
                    (UCHEST, 0.18 * (1.0 - t_arm)),
                    (SHLDR,  0.52 * (1.0 - t_arm) + 0.15 * t_arm),
                    (UPPER,  0.30 * (1.0 - t_arm) + 0.85 * t_arm),
                ]
        elif y > 1.235:
            raw = [(UPPER, 1.0)]
        elif y >= 1.145:
            # Double-ring elbow (1.151..1.227)
            t_low = smoothstep(1.232, 1.148, y)
            raw = [(UPPER, 1.0 - t_low), (LOWER, t_low)]
        elif y > 0.960:
            raw = [(LOWER, 1.0)]
        elif y >= 0.912:
            # Double-ring wrist (0.917..0.955)
            t_h = smoothstep(0.958, 0.915, y)
            raw = [(LOWER, 1.0 - t_h), (HAND, t_h)]
        else:
            raw = [(HAND, 1.0)]

    elif region in ("leg_L", "leg_R"):
        prefix = "Left" if region == "leg_L" else "Right"
        HIPS  = BONE_INDEX["Hips"]
        THIGH = BONE_INDEX[f"{prefix}UpperLeg"]
        SHIN  = BONE_INDEX[f"{prefix}LowerLeg"]
        FOOT  = BONE_INDEX[f"{prefix}Foot"]
        TOES  = BONE_INDEX[f"{prefix}Toes"]

        if y >= 0.800:
            t_hip = smoothstep(0.800, 0.855, y)
            raw = [(HIPS, 0.42 * t_hip), (THIGH, 1.0 - 0.42 * t_hip)]
        elif y > 0.530:
            raw = [(THIGH, 1.0)]
        elif y >= 0.435:
            # Double-ring knee (0.440..0.519)
            t_shin = smoothstep(0.525, 0.438, y)
            raw = [(THIGH, 1.0 - t_shin), (SHIN, t_shin)]
        elif y > 0.105:
            raw = [(SHIN, 1.0)]
        elif y >= 0.068:
            # Ankle ring (0.079..0.092)
            t_ft = smoothstep(0.100, 0.072, y)
            raw = [(SHIN, 1.0 - t_ft), (FOOT, t_ft)]
        else:
            t_toe = smoothstep(0.025, 0.095, z)
            raw = [(FOOT, 1.0 - 0.72 * t_toe), (TOES, 0.72 * t_toe)]

    else:
        # Core: Pelvis -> Spine -> Chest -> UpperChest -> Neck -> Head (including detached ear comps!)
        HIPS   = BONE_INDEX["Hips"]
        SPINE  = BONE_INDEX["Spine"]
        CHEST  = BONE_INDEX["Chest"]
        UCHEST = BONE_INDEX["UpperChest"]
        NECK   = BONE_INDEX["Neck"]
        HEAD   = BONE_INDEX["Head"]

        if y < 0.945:
            raw = [(HIPS, 1.0)]
        elif y < 1.070:
            t = smoothstep(0.945, 1.055, y)
            raw = [(HIPS, 1.0 - t), (SPINE, t)]
        elif y < 1.240:
            t = smoothstep(1.070, 1.210, y)
            raw = [(SPINE, 1.0 - t), (CHEST, t)]
        elif y < 1.460:
            t = smoothstep(1.240, 1.370, y)
            raw = [(CHEST, 1.0 - t), (UCHEST, t)]
        elif y < 1.520:
            if abs(x) > 0.070:
                sh = BONE_INDEX["LeftShoulder" if x > 0 else "RightShoulder"]
                t_sh = smoothstep(0.075, 0.145, abs(x))
                raw = [(UCHEST, 1.0 - 0.35 * t_sh), (sh, 0.35 * t_sh)]
            else:
                t = smoothstep(1.460, 1.515, y)
                raw = [(UCHEST, 1.0 - t), (NECK, t)]
        elif y < 1.565:
            t = smoothstep(1.515, 1.562, y)
            raw = [(NECK, 1.0 - t), (HEAD, t)]
        else:
            raw = [(HEAD, 1.0)]

    cleaned = sorted([(b, float(w)) for b, w in raw if w > 1e-5], key=lambda item: -item[1])[:4]
    total = sum(w for _, w in cleaned)
    if total <= 1e-6:
        cleaned = [(BONE_INDEX["Hips"], 1.0)]
        total = 1.0
    return [(b, w / total) for b, w in cleaned]


def build_apose_to_tpose_bone_transforms():
    I3 = ((1.0, 0.0, 0.0), (0.0, 1.0, 0.0), (0.0, 0.0, 1.0))
    Z0 = (0.0, 0.0, 0.0)
    xforms = {i: (I3, Z0, Z0) for i in range(len(BONE_SPECS))}

    for prefix, side, s_a, e_a, w_a, ht_a in (
        ("Left",   1.0, SHOULDER_L_A, ELBOW_L_A, WRIST_L_A, HAND_TIP_L_A),
        ("Right", -1.0, SHOULDER_R_A, ELBOW_R_A, WRIST_R_A, HAND_TIP_R_A),
    ):
        s_t = BONE_WORLD_POS[f"{prefix}UpperArm"]
        e_t = BONE_WORLD_POS[f"{prefix}LowerArm"]
        w_t = BONE_WORLD_POS[f"{prefix}Hand"]

        R_upper = build_arm_segment_rot(s_a, e_a, side)
        R_lower = build_arm_segment_rot(e_a, w_a, side)
        R_hand  = build_arm_segment_rot(w_a, ht_a, side)

        xforms[BONE_INDEX[f"{prefix}UpperArm"]] = (R_upper, s_a, s_t)
        xforms[BONE_INDEX[f"{prefix}LowerArm"]] = (R_lower, e_a, e_t)
        xforms[BONE_INDEX[f"{prefix}Hand"]]     = (R_hand,  w_a, w_t)

    return xforms


def apply_lbs(pos, nrm, weights, bone_xforms):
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


def rig_male_body_glb(input_path, output_path):
    gltf_in, bin_in = load_glb(input_path)

    # Locate mesh node & compute its full world transform
    mesh_node_idx = next(i for i, n in enumerate(gltf_in["nodes"]) if "mesh" in n)
    world_M = compute_node_world_matrix(gltf_in, mesh_node_idx)

    prim_in = gltf_in["meshes"][0]["primitives"][0]
    raw_pos = read_accessor(gltf_in, bin_in, prim_in["attributes"]["POSITION"])
    raw_nrm = read_accessor(gltf_in, bin_in, prim_in["attributes"]["NORMAL"])
    raw_uv  = read_accessor(gltf_in, bin_in, prim_in["attributes"]["TEXCOORD_0"])
    raw_idx = read_accessor(gltf_in, bin_in, prim_in["indices"])

    # Transform to world space & normalize cleanly to 1.78m height, feet on Y=0, facing +Z
    wpos = [mat4_vec(world_M, p) for p in raw_pos]
    wnrm = [mat4_dir(world_M, n) for n in raw_nrm]

    ymin = min(p[1] for p in wpos)
    ymax = max(p[1] for p in wpos)
    scale = 1.78 / (ymax - ymin)
    apose_pos = [(p[0] * scale, (p[1] - ymin) * scale, p[2] * scale) for p in wpos]
    apose_nrm = wnrm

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
    for name, _, wpos_b, _ in BONE_SPECS:
        mat = inverse_bind_matrix_col_major(wpos_b, BONE_WORLD_QUAT[name])
        ibm_bytes.extend(struct.pack("<16f", *mat))
    acc_ibm = add_acc(add_bv(bytes(ibm_bytes)), 5126, len(BONE_SPECS), "MAT4")

    bone_node_offset = 2
    children_map = {i: [] for i in range(len(BONE_SPECS))}
    for i, (bname, pname, _, _) in enumerate(BONE_SPECS):
        if pname is not None:
            children_map[BONE_INDEX[pname]].append(bone_node_offset + i)

    nodes = [
        {"name": "HumanoidRoot", "children": [1, bone_node_offset]},
        {"name": "MaleBodyMesh", "mesh": 0, "skin": 0},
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

    asset_meta = {
        "version": "2.0",
        "generator": "ETERNAFALL PSX Male Body Rigging Pipeline",
    }
    if "extras" in gltf_in.get("asset", {}):
        asset_meta["extras"] = gltf_in["asset"]["extras"]

    # Calm low-contrast warm weathered PSX skin tone (harmonizes with dark-fantasy palette under Gouraud)
    gltf_out = {
        "asset": asset_meta,
        "scene": 0,
        "scenes": [{"name": "Scene", "nodes": [0]}],
        "nodes": nodes,
        "materials": [
            {
                "name": "PSX_MaleBody",
                "doubleSided": True,
                "pbrMetallicRoughness": {
                    "baseColorFactor": [0.76, 0.59, 0.44, 1.0],
                    "metallicFactor": 0.0,
                    "roughnessFactor": 1.0,
                },
            }
        ],
        "meshes": [
            {
                "name": "MaleBodyMesh",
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

    print(f"Wrote rigged PSX male body GLB -> {output_path}")
    print(f"  verts={len(tpose_pos)}, tris={len(raw_idx)//3}, bones={len(BONE_SPECS)}, pos_min={[round(v,3) for v in pos_min]}, pos_max={[round(v,3) for v in pos_max]}")


if __name__ == "__main__":
    src = sys.argv[1] if len(sys.argv) > 1 else "/Users/bytedance/Downloads/low-poly_male_body.glb"
    dst = sys.argv[2] if len(sys.argv) > 2 else os.path.join(
        os.path.dirname(os.path.dirname(os.path.abspath(__file__))),
        "assets", "models", "characters", "humanoid_base.glb",
    )
    rig_male_body_glb(src, dst)
