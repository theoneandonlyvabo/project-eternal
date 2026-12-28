#!/usr/bin/env python3
"""
ETERNAFALL — Player Model Pipeline (tools/rig_player_man_glb.py)

Builds res://assets/models/characters/player_eterna.glb +
res://assets/models/characters/player_eterna_albedo.png from Robin Butler's
'Proportional Low Poly Man' (CC-BY-4.0):

1. Normalizes to canonical Godot 4 humanoid scale (1.78m height, feet on Y=0, +Z forward).
2. Applies a subtle lean/wiry thinning pass around each anatomical segment's local axis
   ("rada kurus dikit — DIKIT AJA"), keeping height, warrior shoulders, and solid hands/feet intact.
3. Unfolds A-pose arms and splayed A-stance legs cleanly into canonical T-pose bind pose
   rigged onto Godot 4's exact 23-bone SkeletonProfileHumanoid (%GeneralSkeleton) so all
   animations in ual_standard.res, ual2_standard.res, and melee_lib.res, plus TwoHandGrip
   and weapon/sheath sockets, play natively with zero retargeting distortion.
4. Generates clean distortion-free anatomical cylindrical UVs (6 non-overlapping islands)
   with seam-safe triangle splitting and clean pelvis/thigh & ankle boundaries.
5. Paints a crisp 128x128 PS1-spec (<=24-color 15-bit RGB555 CLUT, zero baked dither,
   Nearest filter) post-war weathered, dirty, battle-worn skin & tattered loincloth albedo
   texture, saved externally AND embedded inside the GLB.
"""

import json
import math
import os
import struct
import sys
import zlib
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
    if abs(e1 - e0) < 1e-8:
        return 1.0 if x >= e1 else 0.0
    t = clamp((x - e0) / (e1 - e0), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def lerp(a, b, t):
    return a + (b - a) * t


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
# Anatomical Landmarks (Measured on 1.78m Normalized Proportional Low Poly Man)
# ---------------------------------------------------------------------------

S2 = math.sqrt(0.5)

# Source A-pose arm joints (+X = Left arm, -X = Right arm)
SHOULDER_L_A = ( 0.185, 1.402, -0.055)
ELBOW_L_A    = ( 0.324, 1.164, -0.065)
WRIST_L_A    = ( 0.452, 0.926,  0.087)
HAND_TIP_L_A = ( 0.505, 0.794,  0.165)

SHOULDER_R_A = (-SHOULDER_L_A[0], SHOULDER_L_A[1], SHOULDER_L_A[2])
ELBOW_R_A    = (-ELBOW_L_A[0],    ELBOW_L_A[1],    ELBOW_L_A[2])
WRIST_R_A    = (-WRIST_L_A[0],    WRIST_L_A[1],    WRIST_L_A[2])
HAND_TIP_R_A = (-HAND_TIP_L_A[0], HAND_TIP_L_A[1], HAND_TIP_L_A[2])

# Source A-stance leg joints (+X = Left leg, -X = Right leg)
HIP_L_A   = ( 0.105, 0.895, -0.005)
KNEE_L_A  = ( 0.212, 0.499, -0.029)
ANKLE_L_A = ( 0.288, 0.095, -0.059)
TOE_L_A   = ( 0.308, 0.015,  0.125)

HIP_R_A   = (-HIP_L_A[0],   HIP_L_A[1],   HIP_L_A[2])
KNEE_R_A  = (-KNEE_L_A[0],  KNEE_L_A[1],  KNEE_L_A[2])
ANKLE_R_A = (-ANKLE_L_A[0], ANKLE_L_A[1], ANKLE_L_A[2])
TOE_R_A   = (-TOE_L_A[0],   TOE_L_A[1],   TOE_L_A[2])

UPPER_ARM_LEN = v_len(v_sub(ELBOW_L_A, SHOULDER_L_A))  # ~0.276m
FOREARM_LEN   = v_len(v_sub(WRIST_L_A, ELBOW_L_A))     # ~0.309m

# Straight vertical T-pose leg positions (feet planted naturally beneath hips at Y=0)
HIP_L_T   = ( 0.100, HIP_L_A[1],   -0.005)
KNEE_L_T  = ( 0.104, KNEE_L_A[1],   0.002)
ANKLE_L_T = ( 0.106, ANKLE_L_A[1], -0.020)
TOE_L_T   = ( 0.108, 0.018,         0.100)

HIP_R_T   = (-HIP_L_T[0],   HIP_L_T[1],   HIP_L_T[2])
KNEE_R_T  = (-KNEE_L_T[0],  KNEE_L_T[1],  KNEE_L_T[2])
ANKLE_R_T = (-ANKLE_L_T[0], ANKLE_L_T[1], ANKLE_L_T[2])
TOE_R_T   = (-TOE_L_T[0],   TOE_L_T[1],   TOE_L_T[2])

# Slight slimming brings shoulder socket in ~6% for crisp lean silhouette
SHOULDER_L_T = ( 0.175, 1.402, -0.048)
SHOULDER_R_T = (-0.175, 1.402, -0.048)

# Exact SkeletonProfileHumanoid 23-bone hierarchy (identical bone indices to humanoid_base.glb!)
BONE_SPECS = [
    ("Root",           None,            (0.000, 0.000,  0.000), (0.0,  0.0,  0.0,  1.0)),
    ("Hips",           "Root",          (0.000, 0.905, -0.004), (0.0,  0.0,  0.0,  1.0)),
    ("Spine",          "Hips",          (0.000, 1.030,  0.008), (0.0,  0.0,  0.0,  1.0)),
    ("Chest",          "Spine",         (0.000, 1.185,  0.006), (0.0,  0.0,  0.0,  1.0)),
    ("UpperChest",     "Chest",         (0.000, 1.345, -0.012), (0.0,  0.0,  0.0,  1.0)),
    ("Neck",           "UpperChest",    (0.000, 1.488, -0.022), (0.0,  0.0,  0.0,  1.0)),
    ("Head",           "Neck",          (0.000, 1.565, -0.005), (0.0,  0.0,  0.0,  1.0)),

    # Left arm (+X in T-Pose)
    ("LeftShoulder",   "UpperChest",    ( 0.092,                                         SHOULDER_L_T[1], SHOULDER_L_T[2]), ( 0.5,  0.5,  0.5, -0.5)),
    ("LeftUpperArm",   "LeftShoulder",  ( SHOULDER_L_T[0],                               SHOULDER_L_T[1], SHOULDER_L_T[2]), ( 0.0,  1.0,  0.0,  0.0)),
    ("LeftLowerArm",   "LeftUpperArm",  ( SHOULDER_L_T[0] + UPPER_ARM_LEN,               SHOULDER_L_T[1], SHOULDER_L_T[2]), ( 0.0,  -S2,  0.0,   S2)),
    ("LeftHand",       "LeftLowerArm",  ( SHOULDER_L_T[0] + UPPER_ARM_LEN + FOREARM_LEN, SHOULDER_L_T[1], SHOULDER_L_T[2]), ( 0.0,   S2,  0.0,   S2)),

    # Right arm (-X in T-Pose)
    ("RightShoulder",  "UpperChest",    (-0.092,                                         SHOULDER_R_T[1], SHOULDER_R_T[2]), ( 0.5, -0.5, -0.5, -0.5)),
    ("RightUpperArm",  "RightShoulder", ( SHOULDER_R_T[0],                               SHOULDER_R_T[1], SHOULDER_R_T[2]), ( 0.0,  1.0,  0.0,  0.0)),
    ("RightLowerArm",  "RightUpperArm", ( SHOULDER_R_T[0] - UPPER_ARM_LEN,               SHOULDER_R_T[1], SHOULDER_R_T[2]), ( 0.0,   S2,  0.0,   S2)),
    ("RightHand",      "RightLowerArm", ( SHOULDER_R_T[0] - UPPER_ARM_LEN - FOREARM_LEN, SHOULDER_R_T[1], SHOULDER_R_T[2]), ( 0.0,  -S2,  0.0,   S2)),

    # Left leg (+X, straight down)
    ("LeftUpperLeg",   "Hips",          HIP_L_T,   ( 0.0,  0.0,  1.0,  0.0)),
    ("LeftLowerLeg",   "LeftUpperLeg",  KNEE_L_T,  ( 0.0,  1.0,  0.0,  0.0)),
    ("LeftFoot",       "LeftLowerLeg",  ANKLE_L_T, ( 0.0,   S2,  -S2,  0.0)),
    ("LeftToes",       "LeftFoot",      TOE_L_T,   ( 0.0,  1.0,  0.0,  0.0)),

    # Right leg (-X, straight down)
    ("RightUpperLeg",  "Hips",          HIP_R_T,   ( 0.0,  0.0,  1.0,  0.0)),
    ("RightLowerLeg",  "RightUpperLeg", KNEE_R_T,  ( 0.0,  1.0,  0.0,  0.0)),
    ("RightFoot",      "RightLowerLeg", ANKLE_R_T, ( 0.0,   S2,  -S2,  0.0)),
    ("RightToes",      "RightFoot",     TOE_R_T,   ( 0.0,  1.0,  0.0,  0.0)),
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


# ---------------------------------------------------------------------------
# Topology Segmentation & Subtle Lean Thinning ("rada kurus dikit - DIKIT AJA")
# ---------------------------------------------------------------------------

def segment_mesh_topology(gpos, indices):
    """Partition welded mesh vertices cleanly into arm_L, arm_R, leg_L, leg_R, head, and torso."""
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

    torso_cut_L = {w for w, p in enumerate(wid_pos) if p[0] < 0.215 and p[1] >= 1.24}
    torso_cut_L |= {w for w, p in enumerate(wid_pos) if p[0] > 0.0 and p[1] >= 1.44}
    seed_arm_L = max(range(len(wid_pos)), key=lambda w: wid_pos[w][0])
    arm_L = bfs_region(seed_arm_L, torso_cut_L)

    torso_cut_R = {w for w, p in enumerate(wid_pos) if p[0] > -0.215 and p[1] >= 1.24}
    torso_cut_R |= {w for w, p in enumerate(wid_pos) if p[0] < 0.0 and p[1] >= 1.44}
    seed_arm_R = min(range(len(wid_pos)), key=lambda w: wid_pos[w][0])
    arm_R = bfs_region(seed_arm_R, torso_cut_R)

    pelvis_cut_L = {w for w, p in enumerate(wid_pos) if p[1] > 0.80}
    seed_leg_L = min([w for w in range(len(wid_pos)) if wid_pos[w][0] > 0.05], key=lambda w: wid_pos[w][1])
    leg_L = bfs_region(seed_leg_L, pelvis_cut_L)

    pelvis_cut_R = {w for w, p in enumerate(wid_pos) if p[1] > 0.80}
    seed_leg_R = min([w for w in range(len(wid_pos)) if wid_pos[w][0] < -0.05], key=lambda w: wid_pos[w][1])
    leg_R = bfs_region(seed_leg_R, pelvis_cut_R)

    neck_cut = {w for w, p in enumerate(wid_pos) if p[1] < 1.522}
    seed_head = max(range(len(wid_pos)), key=lambda w: wid_pos[w][1])
    head = bfs_region(seed_head, neck_cut)

    assert len(arm_L) == len(arm_R) and len(arm_L) >= 18
    assert len(leg_L) == len(leg_R) and len(leg_L) >= 25
    assert not (arm_L & arm_R) and not (leg_L & leg_R) and not (arm_L & leg_L) and not (head & arm_L)

    torso_cnt = len(wid_pos) - len(arm_L) - len(arm_R) - len(leg_L) - len(leg_R) - len(head)
    print(f"Segmented topology: arm_L={len(arm_L)}, arm_R={len(arm_R)}, leg_L={len(leg_L)}, leg_R={len(leg_R)}, head={len(head)}, torso={torso_cnt}")
    return v_to_wid, wid_pos, arm_L, arm_R, leg_L, leg_R, head


def project_onto_polyline(p, pts):
    """Project 3D point p onto a multi-segment polyline, returning (closest_pt, seg_idx, seg_t, arc_t)."""
    seg_lens = [v_len(v_sub(pts[i + 1], pts[i])) for i in range(len(pts) - 1)]
    total_len = sum(seg_lens)
    best_d2 = 1e18
    best = (pts[0], 0, 0.0, 0.0)
    cum = 0.0
    for i in range(len(pts) - 1):
        a, b = pts[i], pts[i + 1]
        ab = v_sub(b, a)
        l2 = v_dot(ab, ab)
        t = clamp(v_dot(v_sub(p, a), ab) / l2, 0.0, 1.0) if l2 > 1e-10 else 0.0
        q = v_add(a, v_scale(ab, t))
        d = v_sub(p, q)
        d2 = v_dot(d, d)
        if d2 < best_d2:
            best_d2 = d2
            arc_t = (cum + t * seg_lens[i]) / max(total_len, 1e-6)
            best = (q, i, t, arc_t)
        cum += seg_lens[i]
    return best


def apply_subtle_lean_slimming(p, region):
    """
    Make the player slightly thinner ("rada kurus dikit — DIKIT AJA") by subtly tightening
    each anatomical segment radially around its OWN local centerline (~7%–11% leaner),
    keeping height 1.78m, strong warrior shoulder frame, and solid hands/feet intact.
    """
    x, y, z = p

    if region == "head":
        cx, cz = 0.0, 0.005
        return (cx + (x - cx) * 0.965, y, cz + (z - cz) * 0.985)

    if region in ("arm_L", "arm_R"):
        chain = [SHOULDER_L_A, ELBOW_L_A, WRIST_L_A, HAND_TIP_L_A] if region == "arm_L" else [SHOULDER_R_A, ELBOW_R_A, WRIST_R_A, HAND_TIP_R_A]
        q, seg_i, seg_t, arc_t = project_onto_polyline(p, chain)
        if seg_i == 0:
            # Upper arm: subtly lean (~0.89)
            r_scale = 0.89
        elif seg_i == 1:
            # Forearm: smooth brachioradialis bulge slightly (~0.82 at thick upper forearm -> 0.90 at wrist)
            r_scale = lerp(0.82, 0.90, seg_t)
        else:
            # Hand: keep solid for weapon grips (~0.94..0.97)
            r_scale = lerp(0.92, 0.97, seg_t)
        radial = v_sub(p, q)
        return v_add(q, v_scale(radial, r_scale))

    if region in ("leg_L", "leg_R"):
        chain = [HIP_L_A, KNEE_L_A, ANKLE_L_A, TOE_L_A] if region == "leg_L" else [HIP_R_A, KNEE_R_A, ANKLE_R_A, TOE_R_A]
        q, seg_i, seg_t, arc_t = project_onto_polyline(p, chain)
        if y < 0.065:
            return (q[0] + (x - q[0]) * 0.96, y, q[2] + (z - q[2]) * 0.98)
        r_scale = lerp(0.89, 0.91, smoothstep(0.10, 0.85, arc_t))
        radial = v_sub(p, q)
        return (q[0] + radial[0] * r_scale, y, q[2] + radial[2] * r_scale)

    # Torso + Neck + Pelvis
    if y < 1.00:
        cz = 0.000
    elif y < 1.25:
        cz = 0.015
    elif y < 1.45:
        cz = -0.015
    else:
        cz = -0.020

    if y >= 1.47:
        sx, sz = 0.92, 0.93
    elif y >= 1.32:
        t = smoothstep(1.32, 1.46, y)
        sx = lerp(0.915, 0.945, t)
        sz = lerp(0.905, 0.925, t)
    elif y >= 1.02:
        waist_bell = math.sin(clamp((y - 1.02) / 0.30, 0.0, 1.0) * math.pi)
        sx = 0.910 - 0.028 * waist_bell   # ~0.882 at narrowest waist
        sz = 0.915 - 0.018 * waist_bell
    else:
        sx, sz = 0.915, 0.920

    return (x * sx, y, cz + (z - cz) * sz)


# ---------------------------------------------------------------------------
# Skinning Weights & A-Pose -> Canonical T-Pose Unfolding
# ---------------------------------------------------------------------------

def compute_vertex_weights(p, region):
    """Return normalized [(bone_idx, weight), ...] (max 4) for vertex p in normalized A-pose space."""
    x, y, z = p
    raw = []

    if region in ("arm_L", "arm_R"):
        prefix = "Left" if region == "arm_L" else "Right"
        UPPER  = BONE_INDEX[f"{prefix}UpperArm"]
        LOWER  = BONE_INDEX[f"{prefix}LowerArm"]
        HAND   = BONE_INDEX[f"{prefix}Hand"]

        # Project onto arm polyline so entire Elbow/Wrist rings receive coherent uniform blends!
        chain = [SHOULDER_L_A, ELBOW_L_A, WRIST_L_A, HAND_TIP_L_A] if region == "arm_L" else [SHOULDER_R_A, ELBOW_R_A, WRIST_R_A, HAND_TIP_R_A]
        _, seg_i, seg_t, _ = project_onto_polyline(p, chain)

        if seg_i == 0:
            if seg_t < 0.78:
                raw = [(UPPER, 1.0)]
            else:
                # Approach elbow center cleanly
                t_low = smoothstep(0.78, 1.0, seg_t) * 0.50
                raw = [(UPPER, 1.0 - t_low), (LOWER, t_low)]
        elif seg_i == 1:
            if seg_t < 0.14:
                # Just past elbow center -> blend out of UpperArm into LowerArm
                t_low = 0.50 + smoothstep(0.0, 0.14, seg_t) * 0.50
                raw = [(UPPER, 1.0 - t_low), (LOWER, t_low)]
            elif seg_t < 0.86:
                raw = [(LOWER, 1.0)]
            else:
                t_h = smoothstep(0.86, 1.0, seg_t) * 0.50
                raw = [(LOWER, 1.0 - t_h), (HAND, t_h)]
        else:
            if seg_t < 0.14:
                t_h = 0.50 + smoothstep(0.0, 0.14, seg_t) * 0.50
                raw = [(LOWER, 1.0 - t_h), (HAND, t_h)]
            else:
                raw = [(HAND, 1.0)]

    elif region in ("leg_L", "leg_R"):
        prefix = "Left" if region == "leg_L" else "Right"
        THIGH = BONE_INDEX[f"{prefix}UpperLeg"]
        SHIN  = BONE_INDEX[f"{prefix}LowerLeg"]
        FOOT  = BONE_INDEX[f"{prefix}Foot"]
        TOES  = BONE_INDEX[f"{prefix}Toes"]

        if y > 0.560:
            raw = [(THIGH, 1.0)]
        elif y >= 0.440:
            t_shin = smoothstep(0.530, 0.465, y)
            raw = [(THIGH, 1.0 - t_shin), (SHIN, t_shin)]
        elif y > 0.125:
            raw = [(SHIN, 1.0)]
        elif y >= 0.068:
            t_ft = smoothstep(0.120, 0.075, y)
            raw = [(SHIN, 1.0 - t_ft), (FOOT, t_ft)]
        else:
            t_toe = smoothstep(0.020, 0.095, z)
            raw = [(FOOT, 1.0 - 0.72 * t_toe), (TOES, 0.72 * t_toe)]

    elif region == "head":
        NECK = BONE_INDEX["Neck"]
        HEAD = BONE_INDEX["Head"]
        if y < 1.560:
            t = smoothstep(1.520, 1.560, y)
            raw = [(NECK, 1.0 - t), (HEAD, t)]
        else:
            raw = [(HEAD, 1.0)]

    else:
        HIPS   = BONE_INDEX["Hips"]
        SPINE  = BONE_INDEX["Spine"]
        CHEST  = BONE_INDEX["Chest"]
        UCHEST = BONE_INDEX["UpperChest"]
        NECK   = BONE_INDEX["Neck"]
        HEAD   = BONE_INDEX["Head"]
        ax = abs(x)

        if y >= 1.320 and ax >= 0.140:
            prefix = "Left" if x > 0.0 else "Right"
            SHLDR = BONE_INDEX[f"{prefix}Shoulder"]
            UPPER = BONE_INDEX[f"{prefix}UpperArm"]
            if y >= 1.445 and ax >= 0.200:
                # Outer deltoid cap stays broad & natural in T-pose (minimal inward pull!)
                raw = [(UCHEST, 0.40), (SHLDR, 0.42), (UPPER, 0.18)]
            elif y >= 1.420 and ax >= 0.155:
                raw = [(UCHEST, 0.48), (SHLDR, 0.36), (UPPER, 0.16)]
            else:
                raw = [(UCHEST, 0.62), (SHLDR, 0.20), (UPPER, 0.18)]
        elif y < 0.945:
            if ax > 0.070:
                leg_b = BONE_INDEX["LeftUpperLeg" if x > 0.0 else "RightUpperLeg"]
                raw = [(HIPS, 0.78), (leg_b, 0.22)]
            else:
                raw = [(HIPS, 1.0)]
        elif y < 1.000:
            if ax > 0.110:
                leg_b = BONE_INDEX["LeftUpperLeg" if x > 0.0 else "RightUpperLeg"]
                raw = [(HIPS, 0.85), (leg_b, 0.15)]
            else:
                raw = [(HIPS, 0.90), (SPINE, 0.10)]
        elif y < 1.125:
            t = smoothstep(1.000, 1.120, y)
            raw = [(HIPS, 1.0 - t), (SPINE, t)]
        elif y < 1.240:
            t = smoothstep(1.125, 1.220, y)
            raw = [(SPINE, 1.0 - t), (CHEST, t)]
        elif y < 1.460:
            t = smoothstep(1.240, 1.370, y)
            raw = [(CHEST, 1.0 - t), (UCHEST, t)]
        elif y < 1.525:
            if ax > 0.075:
                sh = BONE_INDEX["LeftShoulder" if x > 0 else "RightShoulder"]
                t_sh = smoothstep(0.075, 0.130, ax)
                raw = [(UCHEST, 1.0 - 0.35 * t_sh), (sh, 0.35 * t_sh)]
            else:
                t = smoothstep(1.460, 1.520, y)
                raw = [(UCHEST, 1.0 - t), (NECK, t)]
        else:
            t = smoothstep(1.520, 1.560, y)
            raw = [(NECK, 1.0 - t), (HEAD, t)]

    cleaned = sorted([(b, float(w)) for b, w in raw if w > 1e-5], key=lambda item: -item[1])[:4]
    total = sum(w for _, w in cleaned)
    if total <= 1e-6:
        cleaned = [(BONE_INDEX["Hips"], 1.0)]
        total = 1.0
    return [(b, w / total) for b, w in cleaned]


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


def build_leg_segment_rot(p_start, p_end, dst_start, dst_end):
    """Map an A-stance leg segment cleanly to vertical T-pose leg orientation (keeping +Z forward)."""
    src_down = v_norm(v_sub(p_end, p_start))
    dst_down = v_norm(v_sub(dst_end, dst_start))
    src_f = v_norm(v_sub((0.0, 0.0, 1.0), v_scale(src_down, v_dot((0.0, 0.0, 1.0), src_down))))
    src_r = v_norm(v_cross(src_down, src_f))
    dst_f = v_norm(v_sub((0.0, 0.0, 1.0), v_scale(dst_down, v_dot((0.0, 0.0, 1.0), dst_down))))
    dst_r = v_norm(v_cross(dst_down, dst_f))
    return mat3_from_frame_map(src_r, src_down, src_f, dst_r, dst_down, dst_f)


def build_foot_yaw_rot(heel_to_toe_vec):
    ang = math.atan2(heel_to_toe_vec[0], heel_to_toe_vec[2])
    c = math.cos(-ang)
    s = math.sin(-ang)
    return ((c, 0.0, s), (0.0, 1.0, 0.0), (-s, 0.0, c))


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

    for prefix, h_a, k_a, a_a, t_a, h_t, k_t, a_t, t_t in (
        ("Left",  HIP_L_A, KNEE_L_A, ANKLE_L_A, TOE_L_A, HIP_L_T, KNEE_L_T, ANKLE_L_T, TOE_L_T),
        ("Right", HIP_R_A, KNEE_R_A, ANKLE_R_A, TOE_R_A, HIP_R_T, KNEE_R_T, ANKLE_R_T, TOE_R_T),
    ):
        R_thigh = build_leg_segment_rot(h_a, k_a, h_t, k_t)
        R_shin  = build_leg_segment_rot(k_a, a_a, k_t, a_t)
        R_foot  = build_foot_yaw_rot(v_sub(t_a, a_a))

        xforms[BONE_INDEX[f"{prefix}UpperLeg"]] = (R_thigh, h_a, h_t)
        xforms[BONE_INDEX[f"{prefix}LowerLeg"]] = (R_shin,  k_a, k_t)
        xforms[BONE_INDEX[f"{prefix}Foot"]]     = (R_foot,  a_a, a_t)
        xforms[BONE_INDEX[f"{prefix}Toes"]]     = (R_foot,  a_a, a_t)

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


# ---------------------------------------------------------------------------
# Clean 6-Island PS1 Anatomical UV Layout (128x128)
# ---------------------------------------------------------------------------

TEX_W = 128
TEX_H = 128

UV_ISLANDS = {
    "torso": (  2,   2,  80,  72),   # 78 x 70 px  (chest/ribs/back/pelvis/loincloth)
    "head":  ( 84,   2, 126,  46),   # 42 x 44 px  (face/brow/eyes/cheeks/skull)
    "leg_L": (  2,  76,  32, 126),   # 30 x 50 px  (hip -> thigh -> knee -> shin -> foot)
    "leg_R": ( 36,  76,  66, 126),   # 30 x 50 px  (independent: right ankle cloth wrap!)
    "arm_L": ( 70,  76,  96, 126),   # 26 x 50 px  (shoulder -> elbow -> forearm -> hand)
    "arm_R": (100,  76, 126, 126),   # 26 x 50 px  (independent asymmetric grime/scuffs!)
}


def map_island_uv(island, local_u, local_v):
    x0, y0, x1, y1 = UV_ISLANDS[island]
    px = lerp(x0 + 0.5, x1 - 0.5, clamp(local_u, 0.0, 1.0))
    py = lerp(y0 + 0.5, y1 - 0.5, clamp(local_v, 0.0, 1.0))
    return (px / TEX_W, py / TEX_H)


def compute_local_cyl_uv(p_slim, island, tri_centroid):
    x, y, z = p_slim
    cx, cy, cz = tri_centroid

    if island == "torso":
        z0 = 0.005 if y < 1.30 else -0.015
        ang = math.atan2(x, z - z0)
        if abs(x) < 1e-4 and (z - z0) < 0.0:
            ang = math.pi if cx >= 0.0 else -math.pi
        u = 0.5 + ang / (2.0 * math.pi)
        # v=0 at top of neck (y=1.535), v=1 at crotch bottom (y=0.845)
        v = clamp((1.535 - y) / (1.535 - 0.845), 0.0, 1.0)
        return u, v

    if island == "head":
        z0 = -0.005
        ang = math.atan2(x, z - z0)
        if abs(x) < 1e-4 and (z - z0) < 0.0:
            ang = math.pi if cx >= 0.0 else -math.pi
        u = 0.5 + ang / (2.0 * math.pi)
        v = clamp((1.782 - y) / (1.782 - 1.510), 0.0, 1.0)
        return u, v

    if island in ("leg_L", "leg_R"):
        is_left = (island == "leg_L")
        chain = [HIP_L_A, KNEE_L_A, ANKLE_L_A, TOE_L_A] if is_left else [HIP_R_A, KNEE_R_A, ANKLE_R_A, TOE_R_A]
        q, seg_i, seg_t, arc_t = project_onto_polyline(p_slim, chain)
        dx = x - q[0]
        dz = z - q[2]
        ang = math.atan2(dx, dz)
        u = 0.5 + ang / (2.0 * math.pi)
        # Pure height mapping down to Y=0.052 (heel/instep -> v=0.87), then foot Z -> v=0.87..1.00
        # This keeps the ankle bandage strictly above the heel/foot!
        if y >= 0.058:
            v = clamp((0.975 - y) / (0.975 - 0.058) * 0.87, 0.0, 0.87)
        else:
            foot_t = clamp((z - (-0.115)) / (0.155 - (-0.115)), 0.0, 1.0)
            v = 0.88 + 0.12 * foot_t
        return u, v

    # Arms (arm_L, arm_R)
    is_left = (island == "arm_L")
    chain = [SHOULDER_L_A, ELBOW_L_A, WRIST_L_A, HAND_TIP_L_A] if is_left else [SHOULDER_R_A, ELBOW_R_A, WRIST_R_A, HAND_TIP_R_A]
    q, seg_i, seg_t, arc_t = project_onto_polyline(p_slim, chain)
    seg_dir = v_norm(v_sub(chain[min(seg_i + 1, 2)], chain[min(seg_i, 2)]))
    d = v_sub(p_slim, q)
    f_vec = v_norm(v_sub((0.0, 0.0, 1.0), v_scale(seg_dir, v_dot((0.0, 0.0, 1.0), seg_dir))))
    r_vec = v_norm(v_cross(f_vec, seg_dir))
    ang = math.atan2(v_dot(d, r_vec), v_dot(d, f_vec))
    u = 0.5 + ang / (2.0 * math.pi)
    v = clamp(arc_t, 0.0, 1.0)
    return u, v


def choose_triangle_island(regs, pts):
    """Assign each triangle cleanly to one UV island with ZERO loincloth bleed onto thighs."""
    counts = defaultdict(int)
    for r in regs:
        counts[r] += 1
    # Any pelvis-to-thigh bridge triangle touching a leg vertex belongs cleanly to that leg!
    if counts["leg_L"] >= 1 and counts["leg_R"] == 0:
        return "leg_L"
    if counts["leg_R"] >= 1 and counts["leg_L"] == 0:
        return "leg_R"
    for limb in ("arm_L", "arm_R", "head"):
        if counts[limb] >= 2:
            return limb
    return "torso"


# ---------------------------------------------------------------------------
# Procedural PS1 128x128 Post-War Dirty/Weathered Albedo Texture Painter
# ---------------------------------------------------------------------------

def hash2(ix, iy, seed=0):
    n = (ix * 374761393 + iy * 668265263 + seed * 1442695041) & 0xFFFFFFFF
    n = ((n ^ (n >> 13)) * 1274126177) & 0xFFFFFFFF
    return ((n ^ (n >> 16)) & 0xFFFFFF) / float(0x1000000)


def vnoise(x, y, seed=0):
    ix = int(math.floor(x))
    iy = int(math.floor(y))
    fx = x - ix
    fy = y - iy
    ux = fx * fx * (3.0 - 2.0 * fx)
    uy = fy * fy * (3.0 - 2.0 * fy)
    a = hash2(ix, iy, seed)
    b = hash2(ix + 1, iy, seed)
    c = hash2(ix, iy + 1, seed)
    d = hash2(ix + 1, iy + 1, seed)
    return lerp(lerp(a, b, ux), lerp(c, d, ux), uy)


def fbm_periodic_u(u, v, freq_u, freq_v, seed=0, octaves=3):
    val = 0.0
    amp = 0.5
    norm = 0.0
    for o in range(octaves):
        fu = freq_u * (2 ** o)
        fv = freq_v * (2 ** o)
        ang = u * 2.0 * math.pi
        nx = math.cos(ang) * (fu / (2.0 * math.pi)) + 17.3 * o
        ny = math.sin(ang) * (fu / (2.0 * math.pi)) + v * fv
        val += amp * vnoise(nx, ny, seed + o * 53)
        norm += amp
        amp *= 0.5
    return val / norm


def c_lerp(c1, c2, t):
    t = clamp(t, 0.0, 1.0)
    return (c1[0] + (c2[0] - c1[0]) * t, c1[1] + (c2[1] - c1[1]) * t, c1[2] + (c2[2] - c1[2]) * t)


def snap_rgb555(c):
    return (
        math.floor(clamp(c[0], 0.0, 1.0) * 31.0 + 0.5) / 31.0,
        math.floor(clamp(c[1], 0.0, 1.0) * 31.0 + 0.5) / 31.0,
        math.floor(clamp(c[2], 0.0, 1.0) * 31.0 + 0.5) / 31.0,
    )


def dist2_perceptual(a, b):
    dr = a[0] - b[0]
    dg = a[1] - b[1]
    db = a[2] - b[2]
    return dr * dr * 0.30 + dg * dg * 0.59 + db * db * 0.11


def quantize_rgb555_clut(pixels, w, h, max_colors=24):
    """Exact PS1 RGB555 CLUT quantizer (deterministic Lloyd k-means, ZERO baked dither)."""
    hist = defaultdict(int)
    snapped = []
    for c in pixels:
        key = (
            int(math.floor(clamp(c[0], 0.0, 1.0) * 31.0 + 0.5)),
            int(math.floor(clamp(c[1], 0.0, 1.0) * 31.0 + 0.5)),
            int(math.floor(clamp(c[2], 0.0, 1.0) * 31.0 + 0.5)),
        )
        snapped.append(key)
        hist[key] += 1

    if len(hist) <= max_colors:
        return [(k[0] / 31.0, k[1] / 31.0, k[2] / 31.0) for k in snapped]

    pts = [(k[0] / 31.0, k[1] / 31.0, k[2] / 31.0) for k in hist.keys()]
    keys = list(hist.keys())
    weights = [float(hist[k]) for k in keys]

    best0 = max(range(len(pts)), key=lambda i: weights[i])
    centers = [pts[best0]]
    min_d2 = [dist2_perceptual(p, centers[0]) for p in pts]

    while len(centers) < max_colors:
        pick = max(range(len(pts)), key=lambda i: min_d2[i] * (weights[i] ** 0.35))
        nc = pts[pick]
        centers.append(nc)
        for i, p in enumerate(pts):
            d2 = dist2_perceptual(p, nc)
            if d2 < min_d2[i]:
                min_d2[i] = d2

    for _ in range(12):
        sums = [[0.0, 0.0, 0.0] for _ in range(max_colors)]
        wsums = [0.0] * max_colors
        for i, p in enumerate(pts):
            bi = min(range(max_colors), key=lambda ci: dist2_perceptual(p, centers[ci]))
            wi = weights[i]
            sums[bi][0] += p[0] * wi
            sums[bi][1] += p[1] * wi
            sums[bi][2] += p[2] * wi
            wsums[bi] += wi
        for ci in range(max_colors):
            if wsums[ci] > 0.0:
                centers[ci] = (sums[ci][0] / wsums[ci], sums[ci][1] / wsums[ci], sums[ci][2] / wsums[ci])

    palette = []
    seen = set()
    for c in centers:
        q = snap_rgb555(c)
        pk = (round(q[0] * 31), round(q[1] * 31), round(q[2] * 31))
        if pk not in seen:
            seen.add(pk)
            palette.append(q)

    lut = {}
    for k, p in zip(keys, pts):
        lut[k] = min(palette, key=lambda pc: dist2_perceptual(p, pc))

    print(f"  Quantized player albedo onto {len(palette)}-color 15-bit RGB555 CLUT (zero dither)")
    return [lut[k] for k in snapped]


def paint_player_albedo():
    """
    Paint a 128x128 authentic PS1 post-war weathered, dirty, exhausted warrior albedo
    matching the uploaded Let-Me-Solo-Her PS1 demake reference:
      - Sun-baked dusty weathered tan-ochre skin (readable under dark Wakeshore twilight!)
      - Mottled grime/ash/bruise chest-sternum weathering, sunken collarbone & throat V-hollow
      - Organic vertical PS1 pixel skin grain & subtle dried battle scuffs (no cartoon stripes!)
      - Ragged dirty off-white V-cut loincloth strictly on the pelvis (zero thigh bleed)
      - Frayed dirty white ankle wrap strictly on the right ankle (zero heel bleed)
    """
    # Calibrated warm-dusty weathered PS1 skin palette (matches reference warmth & readability!)
    SKIN_HI    = (0.76, 0.65, 0.53)   # dusty highlight (clavicles, deltoids, front quads)
    SKIN_BASE  = (0.64, 0.53, 0.42)   # weathered sun-dried ochre-tan skin
    SKIN_MID   = (0.53, 0.43, 0.34)   # dusty shaded tan
    SKIN_SHAD  = (0.39, 0.31, 0.24)   # gaunt hollows (neck V, under-pecs, rib flanks, spine)
    SOOT_GRIME = (0.29, 0.23, 0.18)   # war soot, ash & mud smears
    MUD_DEEP   = (0.21, 0.16, 0.13)   # deep grime around feet, knees, eye hollows, creases
    BRUISE_COL = (0.42, 0.34, 0.31)   # faded dusty plum/umber bruise
    SCAB_RUST  = (0.45, 0.25, 0.20)   # dried muted scab/rust battle graze (subtle, realistic!)

    # Dirty ragged off-white linen loincloth & ankle wrap
    CLOTH_HI   = (0.86, 0.84, 0.80)   # weathered off-white linen
    CLOTH_MID  = (0.70, 0.67, 0.62)   # dusty folded linen
    CLOTH_DIRT = (0.49, 0.45, 0.40)   # sweat/mud/ash stained hem & fold shadow

    img = [SKIN_MID for _ in range(TEX_W * TEX_H)]

    def set_px(x, y, col):
        if 0 <= x < TEX_W and 0 <= y < TEX_H:
            img[y * TEX_W + x] = col

    def base_weathered_skin(u, v, seed, grain_v=14.0):
        # Crunchy organic PS1 skin mottling + subtle vertical striations (like reference!)
        macro = fbm_periodic_u(u, v, 6.0, grain_v * 0.6, seed, 3)
        streak = fbm_periodic_u(u, v * 0.42, 18.0, grain_v * 0.32, seed + 19, 2)
        speck = fbm_periodic_u(u, v, 26.0, grain_v * 1.4, seed + 47, 2)
        c = c_lerp(SKIN_MID, SKIN_HI, clamp(macro * 1.18 - 0.10, 0.0, 1.0))
        c = c_lerp(c, SKIN_BASE, 0.30)
        # Organic streaky weathering
        c = c_lerp(c, SKIN_SHAD, clamp((streak - 0.50) * 1.10, 0.0, 0.42))
        # Subtle pixel-level mottled grit so skin never looks smooth or plastic
        c = c_lerp(c, SOOT_GRIME, clamp((speck - 0.60) * 1.25, 0.0, 0.30))
        return c

    # -----------------------------------------------------------------------
    # 1. TORSO + NECK + PELVIS + RAGGED LOINCLOTH (x: 2..80, y: 2..72)
    # -----------------------------------------------------------------------
    x0, y0, x1, y1 = UV_ISLANDS["torso"]
    pad = 2
    for py in range(y0 - pad, y1 + pad):
        v = clamp((py + 0.5 - (y0 + 0.5)) / max(1.0, (y1 - 0.5) - (y0 + 0.5)), 0.0, 1.0)
        for px in range(x0 - pad, x1 + pad):
            u = ((px + 0.5 - (x0 + 0.5)) / max(1.0, (x1 - 0.5) - (x0 + 0.5))) % 1.0
            front_d = abs(u - 0.5)
            back_d = min(u, 1.0 - u)
            side_d = abs(front_d - 0.25)

            c = base_weathered_skin(u, v, seed=101, grain_v=12.0)

            # --- THROAT / NECK V-HOLLOW & COLLARBONES (v = 0.00..0.20) ---
            if v < 0.22:
                # Gaunt dark throat pit & sternocleidomastoid tendons (just like reference!)
                throat_v = math.exp(-((front_d / 0.065) ** 2)) * smoothstep(0.0, 0.05, v) * (1.0 - smoothstep(0.09, 0.17, v))
                c = c_lerp(c, SOOT_GRIME, throat_v * 0.72)
                # Tendon highlights flanking throat pit
                tendon = math.exp(-(((front_d - 0.065) / 0.025) ** 2)) * smoothstep(0.01, 0.05, v) * (1.0 - smoothstep(0.10, 0.16, v))
                c = c_lerp(c, SKIN_HI, tendon * 0.45)
                # Bony clavicles across upper chest
                clav = math.exp(-(((v - 0.150) / 0.024) ** 2)) * smoothstep(0.02, 0.05, front_d) * (1.0 - smoothstep(0.16, 0.23, front_d))
                c = c_lerp(c, SKIN_HI, clav * 0.52)
                # Sweat/ash grime ring around upper neck
                neck_grime = (1.0 - smoothstep(0.04, 0.13, v)) * (0.30 + 0.35 * fbm_periodic_u(u, v, 10.0, 10.0, 12))
                c = c_lerp(c, SKIN_SHAD, neck_grime * 0.55)

            # --- ICONIC WIDE WEATHERED CHEST/STERNUM GRIME PATCH (v = 0.16..0.42) ---
            # Wide mottled dark weathering across center chest & pecs like the uploaded reference!
            ch_n = fbm_periodic_u(u, v, 16.0, 22.0, 211, 3)
            ch_tex = fbm_periodic_u(u, v, 32.0, 26.0, 217, 2)
            chest_patch = (
                math.exp(-((front_d / 0.155) ** 2))
                * math.exp(-(((v - 0.285) / 0.092) ** 2))
            )
            c = c_lerp(c, SOOT_GRIME, clamp(chest_patch * (0.32 + 0.58 * ch_n + 0.25 * (ch_tex - 0.45)), 0.0, 0.68))

            # Crisp dark under-pectoral shadow crease (v ~ 0.36)
            pec_line = (
                math.exp(-(((v - 0.362) / 0.024) ** 2))
                * smoothstep(0.015, 0.055, front_d)
                * (1.0 - smoothstep(0.145, 0.215, front_d))
            )
            c = c_lerp(c, SOOT_GRIME, pec_line * 0.70)

            # --- GAUNT RIBS, FLANK SHADOWS & SUNKEN ABDOMEN (v = 0.38..0.78) ---
            flank_band = math.exp(-((side_d / 0.11) ** 2)) * smoothstep(0.32, 0.44, v) * (1.0 - smoothstep(0.64, 0.78, v))
            rib_wave = 0.5 + 0.5 * math.sin((v - 0.38) * 85.0)
            c = c_lerp(c, SKIN_SHAD, flank_band * (0.32 + 0.26 * rib_wave))

            # Dusty vertical stomach/navel weathering (matches reference lower abdomen grime!)
            ab_n = fbm_periodic_u(u, v, 14.0, 18.0, 309, 3)
            ab_grime = (
                math.exp(-((front_d / 0.095) ** 2))
                * smoothstep(0.42, 0.54, v)
                * (1.0 - smoothstep(0.76, 0.85, v))
            )
            c = c_lerp(c, SOOT_GRIME, ab_grime * (0.28 + 0.55 * ab_n))

            # Navel hollow (v ~ 0.64, u ~ 0.5)
            navel = math.exp(-(((u - 0.5) / 0.016) ** 2 + ((v - 0.64) / 0.020) ** 2))
            c = c_lerp(c, MUD_DEEP, navel * 0.68)

            # --- BACK: SPINE GROOVE, SCAPULAE & BATTLE GRIME ---
            spine_groove = math.exp(-((back_d / 0.032) ** 2)) * smoothstep(0.08, 0.18, v) * (1.0 - smoothstep(0.72, 0.84, v))
            c = c_lerp(c, SKIN_SHAD, spine_groove * 0.68)
            scap_hi = math.exp(-(((back_d - 0.095) / 0.045) ** 2)) * math.exp(-(((v - 0.27) / 0.08) ** 2))
            c = c_lerp(c, SKIN_HI, scap_hi * 0.30)
            scap_under = math.exp(-(((back_d - 0.095) / 0.055) ** 2)) * math.exp(-(((v - 0.36) / 0.032) ** 2))
            c = c_lerp(c, SKIN_SHAD, scap_under * 0.56)

            # --- ORGANIC POST-WAR BRUISES, ASH SMEARS & SUBTLE DRIED GRAZES ---
            # Faded rib bruise + soot smear on left flank (u ~ 0.63, v ~ 0.49)
            b1_n = fbm_periodic_u(u, v, 14.0, 16.0, 411, 2)
            bruise1 = math.exp(-(((u - 0.63) / 0.070) ** 2 + ((v - 0.49) / 0.075) ** 2))
            c = c_lerp(c, BRUISE_COL, bruise1 * (0.40 + 0.35 * b1_n))

            # Dusty ash smear over right shoulder/clavicle (u ~ 0.34, v ~ 0.22)
            ash_sh = math.exp(-(((u - 0.34) / 0.075) ** 2 + ((v - 0.22) / 0.075) ** 2))
            c = c_lerp(c, SOOT_GRIME, ash_sh * (0.35 + 0.40 * b1_n))

            # Organic irregular dried graze/scrape across lower right ribs (noisy, broken, NOT a straight line!)
            s_t = clamp(((u - 0.40) * 0.11 + (v - 0.48) * 0.09) / (0.11 ** 2 + 0.09 ** 2), 0.0, 1.0)
            wob = (fbm_periodic_u(u, v, 24.0, 24.0, 431, 2) - 0.5) * 0.022
            s_du = u - (0.40 + 0.11 * s_t) + wob
            s_dv = v - (0.48 + 0.09 * s_t) - wob
            graze1 = math.exp(-((s_du ** 2 + s_dv ** 2) / (0.011 ** 2))) * (0.45 + 0.55 * b1_n)
            c = c_lerp(c, SCAB_RUST, clamp(graze1 * 0.68, 0.0, 0.58))

            # Organic weathered back scrape across upper left shoulder blade
            bt = clamp(((u - 0.90) * (-0.07) + (v - 0.28) * 0.10) / (0.07 ** 2 + 0.10 ** 2), 0.0, 1.0)
            b_du = u - (0.90 - 0.07 * bt) + wob
            b_dv = v - (0.28 + 0.10 * bt)
            graze2 = math.exp(-((b_du ** 2 + b_dv ** 2) / (0.011 ** 2))) * (0.45 + 0.55 * b1_n)
            c = c_lerp(c, SCAB_RUST, clamp(graze2 * 0.60, 0.0, 0.52))

            # General battlefield dirt & ash patches across torso
            dirt_blotch = fbm_periodic_u(u, v, 7.0, 9.0, 777, 3)
            if dirt_blotch > 0.55:
                c = c_lerp(c, SOOT_GRIME, clamp((dirt_blotch - 0.55) * 1.55, 0.0, 0.46))

            # --- WEATHERED DIRTY RAGGED OFF-WHITE LOINCLOTH (pelvis v = 0.77..1.00) ---
            # Cleanly wraps pelvis/hips in a V-front & back (zero bleed onto thighs!)
            fray = (fbm_periodic_u(u, v, 24.0, 22.0, 505, 2) - 0.5) * 0.026
            waist_top = 0.775 + 0.045 * math.exp(-((front_d / 0.16) ** 2)) + 0.020 * math.exp(-((back_d / 0.18) ** 2)) + fray
            in_cloth = (v >= waist_top)

            if in_cloth:
                fold_n = fbm_periodic_u(u, v, 18.0, 22.0, 611, 3)
                # Diagonal cloth folds converging down toward crotch V
                v_fold = 0.5 + 0.5 * math.sin((front_d * 26.0 + (v - 0.78) * 18.0) * 1.35)
                cloth_col = c_lerp(CLOTH_MID, CLOTH_HI, clamp(0.42 + 0.42 * fold_n + 0.18 * v_fold - (v - 0.78) * 0.95, 0.0, 1.0))
                # Dirty stains & mud along lower hem & folds
                stain = clamp((v - 0.85) * 3.0 + (fold_n - 0.50) * 1.1, 0.0, 0.75)
                cloth_col = c_lerp(cloth_col, CLOTH_DIRT, stain * 0.68)
                # Crisp dark crease right along waistband edge
                band_edge = math.exp(-(((v - waist_top) / 0.015) ** 2))
                cloth_col = c_lerp(cloth_col, CLOTH_DIRT, band_edge * 0.45)
                c = cloth_col
            elif v > waist_top - 0.030:
                sh_t = smoothstep(waist_top - 0.030, waist_top, v)
                c = c_lerp(c, SKIN_SHAD, sh_t * 0.40)

            set_px(px, py, c)

    # -----------------------------------------------------------------------
    # 2. HEAD / FACE (x: 84..126, y: 2..46) — Grim, battle-exhausted warrior
    # -----------------------------------------------------------------------
    x0, y0, x1, y1 = UV_ISLANDS["head"]
    for py in range(y0 - pad, y1 + pad):
        v = clamp((py + 0.5 - (y0 + 0.5)) / max(1.0, (y1 - 0.5) - (y0 + 0.5)), 0.0, 1.0)
        for px in range(x0 - pad, x1 + pad):
            u = ((px + 0.5 - (x0 + 0.5)) / max(1.0, (x1 - 0.5) - (x0 + 0.5))) % 1.0
            front_d = abs(u - 0.5)

            c = base_weathered_skin(u, v, seed=202, grain_v=10.0)

            # Crown & temples: dusty weathered skull + ash grime smears
            if v < 0.36:
                scalp_n = fbm_periodic_u(u, v, 10.0, 10.0, 223, 3)
                c = c_lerp(c, SOOT_GRIME, (1.0 - smoothstep(0.06, 0.36, v)) * (0.22 + 0.38 * scalp_n))

            # Strong brow ridge highlight & grim furrowed brow shadow
            brow_hi = math.exp(-(((v - 0.41) / 0.035) ** 2)) * (1.0 - smoothstep(0.11, 0.22, front_d))
            c = c_lerp(c, SKIN_HI, brow_hi * 0.45)
            furrow = math.exp(-(((u - 0.5) / 0.025) ** 2 + ((v - 0.44) / 0.028) ** 2))
            c = c_lerp(c, SKIN_SHAD, furrow * 0.65)

            # Grim shadowed eyes (narrow horizontal dark brow/socket shadow, realistic tired warrior look!)
            for eu in (0.430, 0.570):
                # Deep upper orbital shadow under brow
                orbit = math.exp(-(((u - eu) / 0.048) ** 2 + ((v - 0.505) / 0.040) ** 2))
                c = c_lerp(c, SOOT_GRIME, orbit * 0.78)
                # Narrow horizontal dark eye slit (NO huge round glowing clown dots!)
                slit = math.exp(-(((u - eu) / 0.032) ** 2 + ((v - 0.515) / 0.014) ** 2))
                c = c_lerp(c, MUD_DEEP, slit * 0.90)

            # Nose bridge highlight & nostrils shadow
            nose_hi = math.exp(-(((u - 0.5) / 0.022) ** 2)) * smoothstep(0.45, 0.51, v) * (1.0 - smoothstep(0.62, 0.67, v))
            c = c_lerp(c, SKIN_HI, nose_hi * 0.40)
            nose_sh = math.exp(-(((u - 0.5) / 0.038) ** 2 + ((v - 0.675) / 0.024) ** 2))
            c = c_lerp(c, SKIN_SHAD, nose_sh * 0.68)

            # Prominent cheekbones + gaunt sunken hollow cheeks below
            cheek_hi = math.exp(-(((front_d - 0.115) / 0.038) ** 2)) * math.exp(-(((v - 0.585) / 0.035) ** 2))
            c = c_lerp(c, SKIN_HI, cheek_hi * 0.26)
            cheek_hollow = math.exp(-(((front_d - 0.135) / 0.046) ** 2)) * math.exp(-(((v - 0.685) / 0.068) ** 2))
            c = c_lerp(c, SKIN_SHAD, cheek_hollow * 0.58)

            # Grim dry mouth line & weathered unshaven stubble / dirt across lower jaw & chin
            mouth = math.exp(-(((u - 0.5) / 0.056) ** 2 + ((v - 0.775) / 0.017) ** 2))
            c = c_lerp(c, MUD_DEEP, mouth * 0.72)
            jaw_grime = smoothstep(0.69, 0.85, v) * (1.0 - smoothstep(0.15, 0.28, front_d))
            jaw_n = fbm_periodic_u(u, v, 18.0, 16.0, 241, 2)
            c = c_lerp(c, SOOT_GRIME, jaw_grime * (0.28 + 0.42 * jaw_n))

            # Subtle dried dirt/graze smudge across right temple/cheekbone (away from eye!)
            smudge = math.exp(-(((u - 0.35) / 0.055) ** 2 + ((v - 0.59) / 0.055) ** 2))
            c = c_lerp(c, BRUISE_COL, smudge * 0.55)
            # Small subtle dried scratch on lower left cheek (u ~ 0.60..0.66, v ~ 0.60..0.67)
            ft = clamp(((u - 0.60) * 0.06 + (v - 0.60) * 0.07) / (0.06 ** 2 + 0.07 ** 2), 0.0, 1.0)
            f_du = u - (0.60 + 0.06 * ft)
            f_dv = v - (0.60 + 0.07 * ft)
            f_scar = math.exp(-((f_du ** 2 + f_dv ** 2) / (0.011 ** 2)))
            c = c_lerp(c, SCAB_RUST, f_scar * 0.55)

            # Shadow under jaw / back of neck
            nape = smoothstep(0.80, 0.96, v)
            c = c_lerp(c, SKIN_SHAD, nape * 0.48)

            set_px(px, py, c)

    # -----------------------------------------------------------------------
    # 3. LEFT & RIGHT LEGS (x: 2..32 and 36..66, y: 76..126)
    # -----------------------------------------------------------------------
    for side_idx, island in enumerate(("leg_L", "leg_R")):
        x0, y0, x1, y1 = UV_ISLANDS[island]
        seed = 303 + side_idx * 97
        is_right = (island == "leg_R")
        for py in range(y0 - pad, y1 + pad):
            v = clamp((py + 0.5 - (y0 + 0.5)) / max(1.0, (y1 - 0.5) - (y0 + 0.5)), 0.0, 1.0)
            for px in range(x0 - pad, x1 + pad):
                u = ((px + 0.5 - (x0 + 0.5)) / max(1.0, (x1 - 0.5) - (x0 + 0.5))) % 1.0
                front_d = abs(u - 0.5)
                back_d = min(u, 1.0 - u)

                c = base_weathered_skin(u, v, seed=seed, grain_v=16.0)

                # Vertical weathered PS1 leg striations (matches reference thighs & shins!)
                vert_grain = 0.5 + 0.5 * math.sin((u * 26.0 + fbm_periodic_u(u, v, 6.0, 8.0, seed + 5) * 2.8))
                c = c_lerp(c, SKIN_SHAD, vert_grain * 0.18)

                # Inner thigh & hip-crease contact shadow near top (v < 0.18)
                c = c_lerp(c, SKIN_SHAD, (1.0 - smoothstep(0.02, 0.20, v)) * 0.42)

                # Only the very top hip/crotch corner (Y > 0.90 -> v < 0.075) gets the high-cut loincloth edge
                # tapering cleanly to ZERO below Y=0.87 (v=0.10) so thighs stay 100% bare skin!
                # Outer hip is u~0.75 (left leg) or u~0.25 (right leg); inner groin is u~0.25 / u~0.75
                inner_u = 0.25 if not is_right else 0.75
                inner_d = min(abs(u - inner_u), 1.0 - abs(u - inner_u))
                # High-cut diagonal V: tiny white edge at top of outer hip (v<0.05) and inner crotch (v<0.095)
                cloth_lim = 0.032 + 0.055 * math.exp(-((inner_d / 0.24) ** 2)) + 0.025 * math.exp(-((front_d / 0.20) ** 2)) + 0.022 * math.exp(-((back_d / 0.20) ** 2))
                if v < cloth_lim:
                    fold_n = fbm_periodic_u(u, v, 16.0, 18.0, seed + 88, 2)
                    cc = c_lerp(CLOTH_MID, CLOTH_HI, clamp(0.40 + 0.45 * fold_n, 0.0, 1.0))
                    cc = c_lerp(cc, CLOTH_DIRT, smoothstep(cloth_lim - 0.03, cloth_lim, v) * 0.65)
                    c = cc

                # Scuffed, dirty, bruised knee (v ~ 0.41..0.52, front_d < 0.20)
                knee_n = fbm_periodic_u(u, v, 10.0, 12.0, seed + 17, 2)
                knee_pat = math.exp(-(((v - 0.46) / 0.062) ** 2)) * (1.0 - smoothstep(0.12, 0.28, front_d))
                c = c_lerp(c, SOOT_GRIME, knee_pat * (0.38 + 0.44 * knee_n))
                kcap = math.exp(-(((v - 0.45) / 0.024) ** 2 + (front_d / 0.058) ** 2))
                c = c_lerp(c, SKIN_HI, kcap * 0.28)
                # Subtle bruised/scraped left knee
                if not is_right:
                    kscrape = math.exp(-(((u - 0.48) / 0.048) ** 2 + ((v - 0.485) / 0.030) ** 2))
                    c = c_lerp(c, SCAB_RUST, kscrape * 0.48)

                # Mud, ash & dirt creeping up shins, ankles & bare feet (v = 0.62..1.00)
                mud_n = fbm_periodic_u(u, v, 9.0, 14.0, seed + 41, 3)
                mud_rise = smoothstep(0.60, 0.94, v + (mud_n - 0.5) * 0.18)
                c = c_lerp(c, SOOT_GRIME, mud_rise * 0.62)
                foot_mud = smoothstep(0.84, 0.98, v + (mud_n - 0.5) * 0.08)
                c = c_lerp(c, MUD_DEEP, foot_mud * 0.52)

                # Iconic tattered dirty white cloth band strictly around RIGHT ankle (Y ~ 0.09..0.15 -> v ~ 0.77..0.83)
                if is_right:
                    fray_a = (fbm_periodic_u(u, v, 16.0, 16.0, 888, 2) - 0.5) * 0.018
                    if (0.775 + fray_a) <= v <= (0.832 + fray_a):
                        wrap_n = fbm_periodic_u(u, v, 14.0, 18.0, 889, 2)
                        wc = c_lerp(CLOTH_MID, CLOTH_HI, clamp(0.45 + 0.42 * wrap_n, 0.0, 1.0))
                        wc = c_lerp(wc, CLOTH_DIRT, clamp((wrap_n - 0.45) * 0.85, 0.0, 0.52))
                        c = wc

                set_px(px, py, c)

    # -----------------------------------------------------------------------
    # 4. LEFT & RIGHT ARMS + HANDS (x: 70..96 and 100..126, y: 76..126)
    # -----------------------------------------------------------------------
    for side_idx, island in enumerate(("arm_L", "arm_R")):
        x0, y0, x1, y1 = UV_ISLANDS[island]
        seed = 404 + side_idx * 113
        for py in range(y0 - pad, y1 + pad):
            v = clamp((py + 0.5 - (y0 + 0.5)) / max(1.0, (y1 - 0.5) - (y0 + 0.5)), 0.0, 1.0)
            for px in range(x0 - pad, x1 + pad):
                u = ((px + 0.5 - (x0 + 0.5)) / max(1.0, (x1 - 0.5) - (x0 + 0.5))) % 1.0

                c = base_weathered_skin(u, v, seed=seed, grain_v=14.0)

                # Shoulder/deltoid dusty highlight (v ~ 0.06..0.18)
                deltoid_hi = math.exp(-(((v - 0.11) / 0.07) ** 2))
                c = c_lerp(c, SKIN_HI, deltoid_hi * 0.28)

                # Scuffed & bruised elbow (v ~ 0.35..0.46)
                elb_n = fbm_periodic_u(u, v, 10.0, 10.0, seed + 23, 2)
                elb = math.exp(-(((v - 0.40) / 0.06) ** 2))
                c = c_lerp(c, BRUISE_COL, elb * (0.36 + 0.34 * elb_n))

                # Soot, ash & battlefield grime darkening down forearms -> wrists -> grimy knuckles/hands
                arm_dirt_n = fbm_periodic_u(u, v, 10.0, 14.0, seed + 61, 3)
                forearm_grime = smoothstep(0.48, 0.94, v + (arm_dirt_n - 0.5) * 0.16)
                c = c_lerp(c, SOOT_GRIME, forearm_grime * 0.62)

                # Subtle dried scrape/scuff on forearm
                if side_idx == 0:
                    sc = math.exp(-(((u - 0.55) / 0.075) ** 2 + ((v - 0.63) / 0.032) ** 2))
                    c = c_lerp(c, SCAB_RUST, sc * 0.45)
                else:
                    sc = math.exp(-(((u - 0.45) / 0.07) ** 2 + ((v - 0.58) / 0.035) ** 2))
                    c = c_lerp(c, SCAB_RUST, sc * 0.42)

                # Dark dirty war-worn hands & palms (v = 0.78..1.00)
                hand_grime = smoothstep(0.76, 0.98, v)
                c = c_lerp(c, MUD_DEEP, hand_grime * 0.46)

                set_px(px, py, c)

    # Quantize strictly onto 24-color 15-bit RGB555 PS1 CLUT (ZERO baked dithering!)
    q_pixels = quantize_rgb555_clut(img, TEX_W, TEX_H, max_colors=24)

    raw = bytearray()
    for y in range(TEX_H):
        raw.append(0)
        for x in range(TEX_W):
            r, g, b = q_pixels[y * TEX_W + x]
            raw.append(int(round(r * 255.0)))
            raw.append(int(round(g * 255.0)))
            raw.append(int(round(b * 255.0)))
            raw.append(255)

    def png_chunk(tag, data):
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)

    ihdr = struct.pack(">IIBBBBB", TEX_W, TEX_H, 8, 6, 0, 0, 0)
    png_bytes = (
        b"\x89PNG\r\n\x1a\n"
        + png_chunk(b"IHDR", ihdr)
        + png_chunk(b"IDAT", zlib.compress(bytes(raw), 9))
        + png_chunk(b"IEND", b"")
    )
    return png_bytes, q_pixels


# ---------------------------------------------------------------------------
# Main Rigging + UV + Export Pipeline
# ---------------------------------------------------------------------------

def rig_player_man_glb(input_path, output_glb_path, output_png_path):
    gltf_in, bin_in = load_glb(input_path)

    mesh_node_idx = next(i for i, n in enumerate(gltf_in["nodes"]) if "mesh" in n)
    world_M = compute_node_world_matrix(gltf_in, mesh_node_idx)

    prim_in = gltf_in["meshes"][0]["primitives"][0]
    raw_pos = read_accessor(gltf_in, bin_in, prim_in["attributes"]["POSITION"])
    raw_nrm = read_accessor(gltf_in, bin_in, prim_in["attributes"]["NORMAL"])
    raw_idx = read_accessor(gltf_in, bin_in, prim_in["indices"])

    wpos = [mat4_vec(world_M, p) for p in raw_pos]
    wnrm = [mat4_dir(world_M, n) for n in raw_nrm]

    ymin = min(p[1] for p in wpos)
    ymax = max(p[1] for p in wpos)
    scale = 1.78 / (ymax - ymin)
    xmid = 0.5 * (min(p[0] for p in wpos) + max(p[0] for p in wpos))
    torso_z_raw = [p[2] for p in wpos if 0.9 <= (p[1] - ymin) * scale <= 1.4 and abs((p[0] - xmid) * scale) < 0.16]
    zmid = 0.5 * (min(torso_z_raw) + max(torso_z_raw))

    apose_raw = [((p[0] - xmid) * scale, (p[1] - ymin) * scale, (p[2] - zmid) * scale) for p in wpos]

    v_to_wid, wid_pos, arm_L, arm_R, leg_L, leg_R, head = segment_mesh_topology(apose_raw, raw_idx)

    def get_region(wid):
        if wid in arm_L:
            return "arm_L"
        if wid in arm_R:
            return "arm_R"
        if wid in leg_L:
            return "leg_L"
        if wid in leg_R:
            return "leg_R"
        if wid in head:
            return "head"
        return "torso"

    wid_slim = [apply_subtle_lean_slimming(p, get_region(w)) for w, p in enumerate(wid_pos)]

    bone_xforms = build_apose_to_tpose_bone_transforms()

    wid_tpose = []
    wid_weights = []
    for w, p_orig in enumerate(wid_pos):
        reg = get_region(w)
        bw = compute_vertex_weights(p_orig, reg)
        tp, _ = apply_lbs(wid_slim[w], (0.0, 1.0, 0.0), bw, bone_xforms)
        wid_tpose.append(tp)
        wid_weights.append(bw)

    t_ymin = min(p[1] for p in wid_tpose)
    if abs(t_ymin) > 1e-6:
        wid_tpose = [(p[0], p[1] - t_ymin, p[2]) for p in wid_tpose]

    out_pos = []
    out_nrm = []
    out_uv = []
    out_jnt = []
    out_wgt = []
    out_idx = []

    seam_wraps = 0
    for ti in range(0, len(raw_idx), 3):
        vi0, vi1, vi2 = raw_idx[ti], raw_idx[ti + 1], raw_idx[ti + 2]
        w0, w1, w2 = v_to_wid[vi0], v_to_wid[vi1], v_to_wid[vi2]
        regs = (get_region(w0), get_region(w1), get_region(w2))
        s0, s1, s2 = wid_slim[w0], wid_slim[w1], wid_slim[w2]
        island = choose_triangle_island(regs, (s0, s1, s2))
        centroid = ((s0[0] + s1[0] + s2[0]) / 3.0, (s0[1] + s1[1] + s2[1]) / 3.0, (s0[2] + s1[2] + s2[2]) / 3.0)

        luvs = [
            compute_local_cyl_uv(s0, island, centroid),
            compute_local_cyl_uv(s1, island, centroid),
            compute_local_cyl_uv(s2, island, centroid),
        ]
        us = [uv[0] for uv in luvs]
        if max(us) - min(us) > 0.55:
            seam_wraps += 1
            mid_u = sum(1 if u > 0.5 else -1 for u in us)
            fixed = []
            for u, v in luvs:
                if mid_u >= 0 and u < 0.25:
                    u = 1.0
                elif mid_u < 0 and u > 0.75:
                    u = 0.0
                fixed.append((u, v))
            luvs = fixed

        tp0, tp1, tp2 = wid_tpose[w0], wid_tpose[w1], wid_tpose[w2]
        fn = v_norm(v_cross(v_sub(tp1, tp0), v_sub(tp2, tp0)))

        base_out = len(out_pos)
        for k, (vi, wid, tp, (lu, lv)) in enumerate(((vi0, w0, tp0, luvs[0]), (vi1, w1, tp1, luvs[1]), (vi2, w2, tp2, luvs[2]))):
            bw = wid_weights[wid]
            _, tn = apply_lbs(wid_slim[wid], wnrm[vi], bw, bone_xforms)
            n_final = tn if v_dot(tn, fn) > 0.2 else fn
            j = [0, 0, 0, 0]
            wt = [0.0, 0.0, 0.0, 0.0]
            for bi, (bidx, bwt) in enumerate(bw):
                j[bi] = bidx
                wt[bi] = bwt
            out_pos.append(tp)
            out_nrm.append(n_final)
            out_uv.append(map_island_uv(island, lu, lv))
            out_jnt.append(tuple(j))
            out_wgt.append(tuple(wt))
            out_idx.append(base_out + k)

    print(f"UV unwrap complete: tris={len(out_idx)//3}, verts={len(out_pos)}, seam_wraps_resolved={seam_wraps}")

    png_bytes, _ = paint_player_albedo()
    os.makedirs(os.path.dirname(output_png_path), exist_ok=True)
    with open(output_png_path, "wb") as f:
        f.write(png_bytes)
    print(f"Wrote PS1 player albedo PNG -> {output_png_path} ({len(png_bytes)} bytes, {TEX_W}x{TEX_H})")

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
        idx_bv = len(buffer_views)
        buffer_views.append(bv)
        return idx_bv

    def add_acc(bv_idx, comp_type, count, acc_type, min_v=None, max_v=None):
        acc = {"bufferView": bv_idx, "componentType": comp_type, "count": count, "type": acc_type}
        if min_v is not None:
            acc["min"] = min_v
        if max_v is not None:
            acc["max"] = max_v
        idx_a = len(accessors)
        accessors.append(acc)
        return idx_a

    pos_bytes = b"".join(struct.pack("<3f", *p) for p in out_pos)
    nrm_bytes = b"".join(struct.pack("<3f", *n) for n in out_nrm)
    uv_bytes  = b"".join(struct.pack("<2f", *u) for u in out_uv)
    jnt_bytes = b"".join(struct.pack("<4H", *j) for j in out_jnt)
    wgt_bytes = b"".join(struct.pack("<4f", *w) for w in out_wgt)
    idx_bytes = b"".join(struct.pack("<H", i) for i in out_idx)

    pos_min = [min(p[k] for p in out_pos) for k in range(3)]
    pos_max = [max(p[k] for p in out_pos) for k in range(3)]

    acc_pos = add_acc(add_bv(pos_bytes, 34962), 5126, len(out_pos), "VEC3", pos_min, pos_max)
    acc_nrm = add_acc(add_bv(nrm_bytes, 34962), 5126, len(out_nrm), "VEC3")
    acc_uv  = add_acc(add_bv(uv_bytes,  34962), 5126, len(out_uv),  "VEC2")
    acc_jnt = add_acc(add_bv(jnt_bytes, 34962), 5123, len(out_jnt), "VEC4")
    acc_wgt = add_acc(add_bv(wgt_bytes, 34962), 5126, len(out_wgt), "VEC4")
    acc_idx = add_acc(add_bv(idx_bytes, 34963), 5123, len(out_idx), "SCALAR", [min(out_idx)], [max(out_idx)])

    ibm_bytes = bytearray()
    for name, _, wpos_b, _ in BONE_SPECS:
        mat = inverse_bind_matrix_col_major(wpos_b, BONE_WORLD_QUAT[name])
        ibm_bytes.extend(struct.pack("<16f", *mat))
    acc_ibm = add_acc(add_bv(bytes(ibm_bytes)), 5126, len(BONE_SPECS), "MAT4")

    bv_img = add_bv(png_bytes)

    bone_node_offset = 2
    children_map = {i: [] for i in range(len(BONE_SPECS))}
    for i, (bname, pname, _, _) in enumerate(BONE_SPECS):
        if pname is not None:
            children_map[BONE_INDEX[pname]].append(bone_node_offset + i)

    nodes = [
        {"name": "HumanoidRoot", "children": [1, bone_node_offset]},
        {"name": "PlayerEternaMesh", "mesh": 0, "skin": 0},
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
        "generator": "ETERNAFALL PSX Player Rigging & Weathered Albedo Pipeline",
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
                "magFilter": 9728,
                "minFilter": 9728,
                "wrapS": 33071,
                "wrapT": 33071,
            }
        ],
        "images": [{"bufferView": bv_img, "mimeType": "image/png", "name": "albedo"}],
        "textures": [{"sampler": 0, "source": 0}],
        "materials": [
            {
                "name": "PSX_PlayerEterna",
                "doubleSided": False,
                "pbrMetallicRoughness": {
                    "baseColorTexture": {"index": 0},
                    "baseColorFactor": [1.0, 1.0, 1.0, 1.0],
                    "metallicFactor": 0.0,
                    "roughnessFactor": 1.0,
                },
            }
        ],
        "meshes": [
            {
                "name": "PlayerEternaMesh",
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

    os.makedirs(os.path.dirname(output_glb_path), exist_ok=True)
    with open(output_glb_path, "wb") as f:
        f.write(header + json_chunk + bin_chunk)

    print(f"Wrote rigged PSX player GLB -> {output_glb_path}")
    print(f"  verts={len(out_pos)}, tris={len(out_idx)//3}, bones={len(BONE_SPECS)}, pos_min={[round(v,3) for v in pos_min]}, pos_max={[round(v,3) for v in pos_max]}")


if __name__ == "__main__":
    root_dir = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    src = sys.argv[1] if len(sys.argv) > 1 else "/Users/bytedance/Downloads/proportional_low_poly_man__free_download.glb"
    dst_glb = sys.argv[2] if len(sys.argv) > 2 else os.path.join(root_dir, "assets", "models", "characters", "player_eterna.glb")
    dst_png = sys.argv[3] if len(sys.argv) > 3 else os.path.join(root_dir, "assets", "models", "characters", "player_eterna_albedo.png")
    rig_player_man_glb(src, dst_glb, dst_png)
