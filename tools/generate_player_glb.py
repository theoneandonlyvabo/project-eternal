#!/usr/bin/env python3
"""
Generate a PSX low-poly bald lean humanoid GLB (feet to head, no jar, no weapons)
rigged natively to Godot 4's SkeletonProfileHumanoid (23 bones, T-Pose) so it
plays all 121 animations from Cat's Modular Souls-like Template (melee_lib.res)
directly with zero retargeting distortion.
"""

import json
import math
import os
import struct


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


def inverse_bind_matrix_col_major(world_pos, world_quat):
    """Inverse of T(world_pos) * R(world_quat), column-major 16 floats."""
    R = q_to_mat3(world_quat)
    # R^T columns are R rows; R^T * (-world_pos)
    px, py, pz = -world_pos[0], -world_pos[1], -world_pos[2]
    # R^T * p: row i of R^T is col i of R
    tx = R[0][0] * px + R[1][0] * py + R[2][0] * pz
    ty = R[0][1] * px + R[1][1] * py + R[2][1] * pz
    tz = R[0][2] * px + R[1][2] * py + R[2][2] * pz
    # Column-major layout of [R^T | t]
    return [
        R[0][0], R[0][1], R[0][2], 0.0,
        R[1][0], R[1][1], R[1][2], 0.0,
        R[2][0], R[2][1], R[2][2], 0.0,
        tx,      ty,      tz,      1.0,
    ]


# ---------------------------------------------------------------------------
# Godot 4 SkeletonProfileHumanoid Exact Reference Bone Hierarchy & Rotations
# ---------------------------------------------------------------------------

S2 = math.sqrt(0.5)

# (name, parent_name, world_pos, exact SkeletonProfileHumanoid local rest quaternion)
BONE_SPECS = [
    ("Root",           None,            (0.000, 0.000,  0.000), (0.0,  0.0,  0.0,  1.0)),
    ("Hips",           "Root",          (0.000, 0.900,  0.000), (0.0,  0.0,  0.0,  1.0)),
    ("Spine",          "Hips",          (0.000, 1.030,  0.000), (0.0,  0.0,  0.0,  1.0)),
    ("Chest",          "Spine",         (0.000, 1.175,  0.000), (0.0,  0.0,  0.0,  1.0)),
    ("UpperChest",     "Chest",         (0.000, 1.320,  0.000), (0.0,  0.0,  0.0,  1.0)),
    ("Neck",           "UpperChest",    (0.000, 1.445,  0.004), (0.0,  0.0,  0.0,  1.0)),
    ("Head",           "Neck",          (0.000, 1.535,  0.012), (0.0,  0.0,  0.0,  1.0)),

    # Left arm (+X in T-Pose)
    ("LeftShoulder",   "UpperChest",    ( 0.085, 1.365, -0.008), ( 0.5,  0.5,  0.5, -0.5)),
    ("LeftUpperArm",   "LeftShoulder",  ( 0.185, 1.365, -0.012), ( 0.0,  1.0,  0.0,  0.0)),
    ("LeftLowerArm",   "LeftUpperArm",  ( 0.465, 1.365, -0.016), ( 0.0,  -S2,  0.0,   S2)),
    ("LeftHand",       "LeftLowerArm",  ( 0.725, 1.365, -0.010), ( 0.0,   S2,  0.0,   S2)),

    # Right arm (-X in T-Pose)
    ("RightShoulder",  "UpperChest",    (-0.085, 1.365, -0.008), ( 0.5, -0.5, -0.5, -0.5)),
    ("RightUpperArm",  "RightShoulder", (-0.185, 1.365, -0.012), ( 0.0,  1.0,  0.0,  0.0)),
    ("RightLowerArm",  "RightUpperArm", (-0.465, 1.365, -0.016), ( 0.0,   S2,  0.0,   S2)),
    ("RightHand",      "RightLowerArm", (-0.725, 1.365, -0.010), ( 0.0,  -S2,  0.0,   S2)),

    # Left leg (+X, straight down)
    ("LeftUpperLeg",   "Hips",          ( 0.095, 0.890,  0.000), ( 0.0,  0.0,  1.0,  0.0)),
    ("LeftLowerLeg",   "LeftUpperLeg",  ( 0.102, 0.480,  0.010), ( 0.0,  1.0,  0.0,  0.0)),
    ("LeftFoot",       "LeftLowerLeg",  ( 0.102, 0.085, -0.012), ( 0.0,   S2,  -S2,  0.0)),
    ("LeftToes",       "LeftFoot",      ( 0.102, 0.020,  0.095), ( 0.0,  1.0,  0.0,  0.0)),

    # Right leg (-X, straight down)
    ("RightUpperLeg",  "Hips",          (-0.095, 0.890,  0.000), ( 0.0,  0.0,  1.0,  0.0)),
    ("RightLowerLeg",  "RightUpperLeg", (-0.102, 0.480,  0.010), ( 0.0,  1.0,  0.0,  0.0)),
    ("RightFoot",      "RightLowerLeg", (-0.102, 0.085, -0.012), ( 0.0,   S2,  -S2,  0.0)),
    ("RightToes",      "RightFoot",     (-0.102, 0.020,  0.095), ( 0.0,  1.0,  0.0,  0.0)),
]

BONE_INDEX = {name: i for i, (name, _, _, _) in enumerate(BONE_SPECS)}
BONE_WORLD_POS = {name: pos for name, _, pos, _ in BONE_SPECS}

# Compute world rest quaternions & exact parent-space local translations
BONE_WORLD_QUAT = {}
BONE_LOCAL_TRANS = {}
for name, pname, wpos, lquat in BONE_SPECS:
    if pname is None:
        BONE_WORLD_QUAT[name] = q_norm(lquat)
        BONE_LOCAL_TRANS[name] = wpos
    else:
        pq = BONE_WORLD_QUAT[pname]
        BONE_WORLD_QUAT[name] = q_norm(q_mul(pq, lquat))
        delta = v_sub(wpos, BONE_WORLD_POS[pname])
        BONE_LOCAL_TRANS[name] = q_rotate_vec(q_conj(pq), delta)


# ---------------------------------------------------------------------------
# Skinned PSX Mesh Builder
# ---------------------------------------------------------------------------

class SkinnedMeshBuilder:
    def __init__(self):
        self.positions = []
        self.joints = []
        self.weights = []
        self.colors = []
        self.indices = []

    def add_vertex(self, pos, bone_weights, color):
        bw = sorted([(b, w) for b, w in bone_weights if w > 1e-5], key=lambda x: -x[1])[:4]
        total = sum(w for _, w in bw)
        if total <= 1e-6:
            bw = [(BONE_INDEX["Hips"], 1.0)]
            total = 1.0
        j = [0, 0, 0, 0]
        w = [0.0, 0.0, 0.0, 0.0]
        for idx, (b, wt) in enumerate(bw):
            j[idx] = b
            w[idx] = wt / total
        vi = len(self.positions)
        self.positions.append(tuple(float(c) for c in pos))
        self.joints.append(tuple(j))
        self.weights.append(tuple(w))
        self.colors.append(tuple(float(c) for c in color))
        return vi

    def add_tri(self, i0, i1, i2, outward_hint=None):
        p0, p1, p2 = self.positions[i0], self.positions[i1], self.positions[i2]
        n = v_cross(v_sub(p1, p0), v_sub(p2, p0))
        if v_len(n) < 1e-9:
            return
        if outward_hint is not None and v_dot(n, outward_hint) < 0.0:
            self.indices.extend([i0, i2, i1])
        else:
            self.indices.extend([i0, i1, i2])

    def add_quad(self, i00, i10, i11, i01, center_ref=None):
        if center_ref is not None:
            mid = v_scale(
                v_add(v_add(self.positions[i00], self.positions[i10]),
                      v_add(self.positions[i11], self.positions[i01])),
                0.25,
            )
            hint = v_sub(mid, center_ref)
        else:
            hint = None
        self.add_tri(i00, i10, i11, hint)
        self.add_tri(i00, i11, i01, hint)

    def add_loft(self, rings, cap_bottom=True, cap_top=True):
        ring_indices = []
        for r in rings:
            r_idx = [self.add_vertex(pos, r["weights"], r["color"]) for pos in r["verts"]]
            ring_indices.append(r_idx)

        n_seg = len(rings[0]["verts"])
        for ri in range(len(rings) - 1):
            r0 = ring_indices[ri]
            r1 = ring_indices[ri + 1]
            c_mid = v_scale(v_add(rings[ri]["center"], rings[ri + 1]["center"]), 0.5)
            for k in range(n_seg):
                kn = (k + 1) % n_seg
                self.add_quad(r0[k], r0[kn], r1[kn], r1[k], center_ref=c_mid)

        if cap_bottom:
            r0 = rings[0]
            ci = self.add_vertex(r0["center"], r0["weights"], r0["color"])
            axis_down = v_sub(r0["center"], rings[1]["center"])
            for k in range(n_seg):
                kn = (k + 1) % n_seg
                self.add_tri(ci, ring_indices[0][kn], ring_indices[0][k], outward_hint=axis_down)

        if cap_top:
            rt = rings[-1]
            ci = self.add_vertex(rt["center"], rt["weights"], rt["color"])
            axis_up = v_sub(rt["center"], rings[-2]["center"])
            for k in range(n_seg):
                kn = (k + 1) % n_seg
                self.add_tri(ci, ring_indices[-1][k], ring_indices[-1][kn], outward_hint=axis_up)

    def compute_normals(self):
        acc = [[0.0, 0.0, 0.0] for _ in self.positions]
        for i in range(0, len(self.indices), 3):
            i0, i1, i2 = self.indices[i], self.indices[i + 1], self.indices[i + 2]
            p0, p1, p2 = self.positions[i0], self.positions[i1], self.positions[i2]
            fn = v_cross(v_sub(p1, p0), v_sub(p2, p0))
            for idx in (i0, i1, i2):
                acc[idx][0] += fn[0]
                acc[idx][1] += fn[1]
                acc[idx][2] += fn[2]
        return [v_norm(tuple(n)) for n in acc]


def make_ellipse_ring(cx, cy, cz, rx, rz, n_seg=8, front_push=0.0, back_push=0.0):
    verts = []
    for k in range(n_seg):
        ang = (2.0 * math.pi * k) / n_seg
        sx = math.sin(ang)
        cz_dir = math.cos(ang)
        x = cx + rx * sx
        z = cz + rz * cz_dir
        if cz_dir > 0.0:
            z += front_push * (cz_dir ** 2)
        else:
            z -= back_push * ((-cz_dir) ** 2)
        verts.append((x, cy, z))
    return verts


def build_humanoid_mesh():
    mb = SkinnedMeshBuilder()
    SKIN = (0.76, 0.65, 0.56, 1.0)
    BRIEFS = (0.86, 0.85, 0.82, 1.0)

    HIPS = BONE_INDEX["Hips"]
    SPINE = BONE_INDEX["Spine"]
    CHEST = BONE_INDEX["Chest"]
    UCHEST = BONE_INDEX["UpperChest"]
    NECK = BONE_INDEX["Neck"]
    HEAD = BONE_INDEX["Head"]

    # 1. TORSO + PELVIS + NECK + BALD HEAD (8-sided continuous PSX shell)
    torso_rings = [
        (0.825,  0.000, 0.050, 0.062,  0.006, 0.012, [(HIPS, 1.0)], BRIEFS),
        (0.885, -0.004, 0.148, 0.098,  0.008, 0.020, [(HIPS, 1.0)], BRIEFS),
        (0.955, -0.005, 0.144, 0.096,  0.005, 0.014, [(HIPS, 0.75), (SPINE, 0.25)], BRIEFS),
        (1.020,  0.000, 0.120, 0.086,  0.004, 0.002, [(HIPS, 0.25), (SPINE, 0.75)], SKIN),
        (1.100,  0.002, 0.118, 0.086,  0.006, 0.000, [(SPINE, 0.65), (CHEST, 0.35)], SKIN),
        (1.205,  0.003, 0.152, 0.102,  0.014, 0.006, [(CHEST, 0.75), (UCHEST, 0.25)], SKIN),
        (1.320,  0.000, 0.184, 0.106,  0.018, 0.010, [(CHEST, 0.20), (UCHEST, 0.80)], SKIN),
        (1.395, -0.005, 0.194, 0.088,  0.005, 0.008, [(UCHEST, 0.92), (NECK, 0.08)], SKIN),
        (1.448,  0.002, 0.076, 0.064,  0.004, 0.004, [(UCHEST, 0.30), (NECK, 0.70)], SKIN),
        (1.500,  0.010, 0.053, 0.053,  0.002, 0.002, [(NECK, 0.75), (HEAD, 0.25)], SKIN),
        (1.542,  0.014, 0.056, 0.060,  0.014, 0.002, [(NECK, 0.20), (HEAD, 0.80)], SKIN),
        # Bald sculpted low-poly head
        (1.578,  0.018, 0.070, 0.084,  0.024, 0.002, [(HEAD, 1.0)], SKIN),
        (1.630,  0.016, 0.086, 0.098,  0.025, 0.008, [(HEAD, 1.0)], SKIN),
        (1.685,  0.012, 0.093, 0.105,  0.014, 0.014, [(HEAD, 1.0)], SKIN),
        (1.740,  0.008, 0.082, 0.096,  0.004, 0.012, [(HEAD, 1.0)], SKIN),
        (1.776,  0.006, 0.048, 0.056,  0.000, 0.004, [(HEAD, 1.0)], SKIN),
    ]
    mb.add_loft([
        {"verts": make_ellipse_ring(0.0, y, cz, rx, rz, 8, fp, bp), "center": (0.0, y, cz), "weights": bw, "color": col}
        for y, cz, rx, rz, fp, bp, bw, col in torso_rings
    ])

    # 2. LEGS + FEET (6-sided continuous PSX limbs)
    for prefix, s_sign in (("Left", 1.0), ("Right", -1.0)):
        THIGH = BONE_INDEX[f"{prefix}UpperLeg"]
        SHIN = BONE_INDEX[f"{prefix}LowerLeg"]
        FOOT = BONE_INDEX[f"{prefix}Foot"]
        TOES = BONE_INDEX[f"{prefix}Toes"]

        leg_rings = [
            (0.068 * s_sign, 0.905, -0.004, 0.058, 0.068, 0.004, 0.006, [(HIPS, 0.70), (THIGH, 0.30)], SKIN),
            (0.086 * s_sign, 0.840,  0.000, 0.068, 0.074, 0.006, 0.008, [(HIPS, 0.20), (THIGH, 0.80)], SKIN),
            (0.096 * s_sign, 0.720,  0.006, 0.062, 0.067, 0.006, 0.004, [(THIGH, 1.0)], SKIN),
            (0.102 * s_sign, 0.585,  0.010, 0.051, 0.055, 0.005, 0.002, [(THIGH, 0.92), (SHIN, 0.08)], SKIN),
            # 3-ring knee
            (0.102 * s_sign, 0.515,  0.014, 0.048, 0.052, 0.008, 0.000, [(THIGH, 0.72), (SHIN, 0.28)], SKIN),
            (0.102 * s_sign, 0.480,  0.015, 0.046, 0.050, 0.009, 0.000, [(THIGH, 0.50), (SHIN, 0.50)], SKIN),
            (0.102 * s_sign, 0.445,  0.011, 0.047, 0.051, 0.005, 0.004, [(THIGH, 0.25), (SHIN, 0.75)], SKIN),
            # Calf -> shin -> ankle
            (0.102 * s_sign, 0.345,  0.000, 0.050, 0.056, 0.002, 0.014, [(SHIN, 1.0)], SKIN),
            (0.102 * s_sign, 0.205, -0.008, 0.038, 0.042, 0.002, 0.004, [(SHIN, 0.95), (FOOT, 0.05)], SKIN),
            (0.102 * s_sign, 0.095, -0.012, 0.035, 0.040, 0.002, 0.004, [(SHIN, 0.45), (FOOT, 0.55)], SKIN),
            # Foot instep -> sole
            (0.103 * s_sign, 0.048,  0.032, 0.044, 0.088, 0.028, 0.004, [(FOOT, 0.75), (TOES, 0.25)], SKIN),
            (0.103 * s_sign, 0.002,  0.048, 0.048, 0.106, 0.022, 0.000, [(FOOT, 0.60), (TOES, 0.40)], SKIN),
        ]
        mb.add_loft([
            {"verts": make_ellipse_ring(cx, y, cz, rx, rz, 6, fp, bp), "center": (cx, y, cz), "weights": bw, "color": col}
            for cx, y, cz, rx, rz, fp, bp, bw, col in leg_rings
        ])

    # 3. ARMS + HANDS (T-Pose along +X / -X for exact SkeletonProfileHumanoid alignment)
    for prefix, s_sign in (("Left", 1.0), ("Right", -1.0)):
        SHLDR = BONE_INDEX[f"{prefix}Shoulder"]
        UPPER = BONE_INDEX[f"{prefix}UpperArm"]
        FORE = BONE_INDEX[f"{prefix}LowerArm"]
        HAND = BONE_INDEX[f"{prefix}Hand"]

        def arm_ring_tpose(x, y, z, r_z, r_y, n_seg=6, thumb_bump=0.0):
            verts = []
            for k in range(n_seg):
                ang = (2.0 * math.pi * k) / n_seg
                ca = math.cos(ang)
                sa = math.sin(ang)
                # +Z is front (thumb side in T-pose), +Y is top of arm
                z_off = r_z * ca + (thumb_bump if ca > 0.5 else 0.0)
                y_off = r_y * sa
                verts.append((x, y + y_off, z + z_off))
            return verts

        y_arm = 1.365
        arm_stations = [
            # Nestled into upper chest / deltoid
            (0.140 * s_sign, y_arm, -0.008, 0.056, 0.048, 0.0,   [(UCHEST, 0.65), (SHLDR, 0.25), (UPPER, 0.10)]),
            (0.185 * s_sign, y_arm, -0.012, 0.052, 0.048, 0.0,   [(SHLDR, 0.25), (UPPER, 0.75)]),
            (0.320 * s_sign, y_arm, -0.014, 0.042, 0.042, 0.0,   [(UPPER, 1.0)]),
            # 3-ring elbow at x = 0.465
            (0.435 * s_sign, y_arm, -0.015, 0.039, 0.039, 0.0,   [(UPPER, 0.78), (FORE, 0.22)]),
            (0.465 * s_sign, y_arm, -0.016, 0.038, 0.038, 0.0,   [(UPPER, 0.50), (FORE, 0.50)]),
            (0.495 * s_sign, y_arm, -0.015, 0.040, 0.039, 0.0,   [(UPPER, 0.22), (FORE, 0.78)]),
            # Forearm -> wrist at x = 0.725
            (0.600 * s_sign, y_arm, -0.013, 0.037, 0.036, 0.0,   [(FORE, 1.0)]),
            (0.700 * s_sign, y_arm, -0.011, 0.029, 0.027, 0.0,   [(FORE, 0.75), (HAND, 0.25)]),
            (0.725 * s_sign, y_arm, -0.010, 0.031, 0.024, 0.0,   [(FORE, 0.25), (HAND, 0.75)]),
            # Palm (flat horizontally, palm faces down -Y, thumb forward +Z in T-pose)
            (0.785 * s_sign, y_arm, -0.008, 0.042, 0.021, 0.018, [(HAND, 1.0)]),
            (0.845 * s_sign, y_arm, -0.008, 0.035, 0.016, 0.0,   [(HAND, 1.0)]),
            (0.885 * s_sign, y_arm, -0.008, 0.018, 0.010, 0.0,   [(HAND, 1.0)]),
        ]
        mb.add_loft([
            {"verts": arm_ring_tpose(x, y, z, rz, ry, 6, tb), "center": (x, y, z), "weights": bw, "color": SKIN}
            for x, y, z, rz, ry, tb, bw in arm_stations
        ])

    return mb


def export_glb(output_path):
    mb = build_humanoid_mesh()
    normals = mb.compute_normals()

    bin_buf = bytearray()
    buffer_views = []
    accessors = []

    def add_buffer_view(raw_bytes, target=None):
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

    def add_accessor(bv_idx, comp_type, count, acc_type, min_v=None, max_v=None):
        acc = {"bufferView": bv_idx, "componentType": comp_type, "count": count, "type": acc_type}
        if min_v is not None:
            acc["min"] = min_v
        if max_v is not None:
            acc["max"] = max_v
        idx = len(accessors)
        accessors.append(acc)
        return idx

    pos_bytes = b"".join(struct.pack("<3f", *p) for p in mb.positions)
    norm_bytes = b"".join(struct.pack("<3f", *n) for n in normals)
    col_bytes = b"".join(struct.pack("<4f", *c) for c in mb.colors)
    jnt_bytes = b"".join(struct.pack("<4H", *j) for j in mb.joints)
    wgt_bytes = b"".join(struct.pack("<4f", *w) for w in mb.weights)
    idx_bytes = b"".join(struct.pack("<H", i) for i in mb.indices)

    pos_min = [min(p[k] for p in mb.positions) for k in range(3)]
    pos_max = [max(p[k] for p in mb.positions) for k in range(3)]

    acc_pos = add_accessor(add_buffer_view(pos_bytes, 34962), 5126, len(mb.positions), "VEC3", pos_min, pos_max)
    acc_norm = add_accessor(add_buffer_view(norm_bytes, 34962), 5126, len(normals), "VEC3")
    acc_col = add_accessor(add_buffer_view(col_bytes, 34962), 5126, len(mb.colors), "VEC4")
    acc_jnt = add_accessor(add_buffer_view(jnt_bytes, 34962), 5123, len(mb.joints), "VEC4")
    acc_wgt = add_accessor(add_buffer_view(wgt_bytes, 34962), 5126, len(mb.weights), "VEC4")
    acc_idx = add_accessor(add_buffer_view(idx_bytes, 34963), 5123, len(mb.indices), "SCALAR", [min(mb.indices)], [max(mb.indices)])

    # Exact inverse bind matrices matching SkeletonProfileHumanoid world rest poses
    ibm_bytes = bytearray()
    for name, _, wpos, _ in BONE_SPECS:
        mat = inverse_bind_matrix_col_major(wpos, BONE_WORLD_QUAT[name])
        ibm_bytes.extend(struct.pack("<16f", *mat))
    acc_ibm = add_accessor(add_buffer_view(bytes(ibm_bytes)), 5126, len(BONE_SPECS), "MAT4")

    bone_node_offset = 2
    children_map = {i: [] for i in range(len(BONE_SPECS))}
    for i, (bname, pname, _, _) in enumerate(BONE_SPECS):
        if pname is not None:
            children_map[BONE_INDEX[pname]].append(bone_node_offset + i)

    nodes = [
        {"name": "HumanoidRoot", "children": [1, bone_node_offset]},
        {"name": "PlayerBody", "mesh": 0, "skin": 0},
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

    gltf = {
        "asset": {"version": "2.0", "generator": "ETERNAFALL PSX SkeletonProfileHumanoid Generator"},
        "scene": 0,
        "scenes": [{"name": "Scene", "nodes": [0]}],
        "nodes": nodes,
        "materials": [
            {
                "name": "PSX_BaseBody",
                "pbrMetallicRoughness": {
                    "baseColorFactor": [1.0, 1.0, 1.0, 1.0],
                    "metallicFactor": 0.0,
                    "roughnessFactor": 0.92,
                },
                "doubleSided": False,
            }
        ],
        "meshes": [
            {
                "name": "PlayerBodyMesh",
                "primitives": [
                    {
                        "attributes": {
                            "POSITION": acc_pos,
                            "NORMAL": acc_norm,
                            "COLOR_0": acc_col,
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

    json_bytes = json.dumps(gltf, separators=(",", ":")).encode("utf-8")
    while len(json_bytes) % 4 != 0:
        json_bytes += b" "

    total_len = 12 + 8 + len(json_bytes) + 8 + len(bin_buf)
    header = struct.pack("<III", 0x46546C67, 2, total_len)
    json_chunk = struct.pack("<II", len(json_bytes), 0x4E4F534A) + json_bytes
    bin_chunk = struct.pack("<II", len(bin_buf), 0x004E4942) + bytes(bin_buf)

    os.makedirs(os.path.dirname(output_path), exist_ok=True)
    with open(output_path, "wb") as f:
        f.write(header + json_chunk + bin_chunk)

    print(f"Wrote {output_path} ({len(mb.positions)} verts, {len(mb.indices)//3} tris, {len(BONE_SPECS)} SkeletonProfileHumanoid bones)")


if __name__ == "__main__":
    dst = os.path.join(
        os.path.dirname(os.path.dirname(os.path.abspath(__file__))),
        "assets", "models", "characters", "humanoid_classic.glb",
    )
    export_glb(dst)
