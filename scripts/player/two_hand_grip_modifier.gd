extends SkeletonModifier3D
class_name TwoHandGripModifier

# Analytic 2-Bone Left-Arm IK + Subtle Right-Shoulder Centering for Two-Handed Swords.
# Uses local bone rotation updates (set_bone_pose_rotation) so Skeleton3D automatically propagates
# rigid kinematics to every child joint, finger, and BoneAttachment3D with zero detached bones!

var target_weight: float = 0.0
var loco_assist_weight: float = 0.0 # Pulls RightUpperArm gently inward during idle/walk/run so hilt sits naturally in 2H reach
var blend_speed: float = 8.5
var lower_hilt_y: float = -0.18
var weapon_local_xform: Transform3D = Transform3D.IDENTITY
var hand_pivot_local_xform: Transform3D = Transform3D.IDENTITY

var _current_weight: float = 0.0
var _current_loco_assist: float = 0.0
var _indices_cached: bool = false
var _idx_chest: int = -1
var _idx_r_upper: int = -1
var _idx_r_hand: int = -1
var _idx_l_shoulder: int = -1
var _idx_l_upper: int = -1
var _idx_l_lower: int = -1
var _idx_l_hand: int = -1
var _upper_len: float = 0.28
var _lower_len: float = 0.26
var _last_hand_to_hilt_dist: float = 999.0


func get_current_weight() -> float:
	return _current_weight


func get_last_hand_to_hilt_dist() -> float:
	return _last_hand_to_hilt_dist


func _cache_indices(skel: Skeleton3D) -> void:
	if _indices_cached or skel == null:
		return
	_idx_chest = skel.find_bone("Chest")
	_idx_r_upper = skel.find_bone("RightUpperArm")
	_idx_r_hand = skel.find_bone("RightHand")
	_idx_l_shoulder = skel.find_bone("LeftShoulder")
	_idx_l_upper = skel.find_bone("LeftUpperArm")
	_idx_l_lower = skel.find_bone("LeftLowerArm")
	_idx_l_hand = skel.find_bone("LeftHand")
	if _idx_l_upper >= 0 and _idx_l_lower >= 0 and _idx_l_hand >= 0:
		var u_p := skel.get_bone_global_rest(_idx_l_upper).origin
		var l_p := skel.get_bone_global_rest(_idx_l_lower).origin
		var h_p := skel.get_bone_global_rest(_idx_l_hand).origin
		_upper_len = maxf(0.10, u_p.distance_to(l_p))
		_lower_len = maxf(0.10, l_p.distance_to(h_p))
	_indices_cached = true


func _apply_global_delta(skel: Skeleton3D, bone_idx: int, delta_q: Quaternion) -> void:
	var parent_idx := skel.get_bone_parent(bone_idx)
	var parent_basis := skel.get_bone_global_pose(parent_idx).basis if parent_idx >= 0 else Basis.IDENTITY
	var cur_global_basis := skel.get_bone_global_pose(bone_idx).basis
	var new_global_basis := (Basis(delta_q) * cur_global_basis).orthonormalized()
	var new_local_basis := (parent_basis.inverse() * new_global_basis).orthonormalized()
	skel.set_bone_pose_rotation(bone_idx, new_local_basis.get_rotation_quaternion())


func _process_modification() -> void:
	var skel := get_skeleton()
	if skel == null:
		return
	_cache_indices(skel)
	if _idx_r_hand < 0 or _idx_l_upper < 0 or _idx_l_lower < 0 or _idx_l_hand < 0:
		return

	var dt := get_physics_process_delta_time() if is_inside_tree() else (1.0 / 30.0)
	_current_weight = move_toward(_current_weight, clampf(target_weight, 0.0, 1.0), blend_speed * dt)
	_current_loco_assist = move_toward(_current_loco_assist, clampf(loco_assist_weight, 0.0, 1.0), blend_speed * dt)
	if _current_weight <= 0.001:
		_last_hand_to_hilt_dist = 999.0
		return

	var chest_pose := skel.get_bone_global_pose(_idx_chest) if _idx_chest >= 0 else Transform3D.IDENTITY
	var chest_up := chest_pose.basis.y.normalized()
	var chest_fwd := chest_pose.basis.z.normalized()
	var chest_left := chest_pose.basis.x.normalized()

	# 1. Gentle Right-Upper-Arm inward tuck ONLY during idle/walk/run (loco_assist_weight = 0 during swings so swings sweep full wide!)
	#    For medium 2H swords (Broadsword/Longsword/Katana), positions the hilt squarely across chest like Elden Ring 2H;
	#    for heavy colossal weapons (Dragonslayer/Greataxe), preserves heavy shoulder-rest silhouette!
	if _idx_r_upper >= 0 and _current_loco_assist > 0.001:
		var assist := _current_weight * _current_loco_assist
		var tuck_q := Quaternion(chest_up, deg_to_rad(36.0 * assist)) * Quaternion(chest_left, deg_to_rad(8.0 * assist))
		_apply_global_delta(skel, _idx_r_upper, tuck_q)

	# 2. Compute EXACT same-frame lower-hilt grip point in Skeleton3D space directly from updated RightHand pose
	var rh_pose := skel.get_bone_global_pose(_idx_r_hand)
	var weapon_skel_xform := rh_pose * hand_pivot_local_xform * weapon_local_xform
	var hilt_target := weapon_skel_xform * Vector3(0.0, lower_hilt_y, 0.0)
	var sword_axis_up := weapon_skel_xform.basis.y.normalized()

	# 3. Natural Left-Clavicle (LeftShoulder) protraction FORWARD toward the lower hilt (-angle around +Y swings +X forward!)
	if _idx_l_shoulder >= 0:
		var lu_cur := skel.get_bone_global_pose(_idx_l_upper).origin
		var raw_dist := lu_cur.distance_to(hilt_target)
		var protract := clampf((raw_dist - (_upper_len + _lower_len) * 0.60) / 0.25, 0.35, 1.0) * _current_weight
		var ls_q := Quaternion(chest_up, deg_to_rad(-22.0 * protract))
		_apply_global_delta(skel, _idx_l_shoulder, ls_q)

	# 4. Analytic 2-Bone Law-of-Cosines IK on LeftUpperArm -> LeftLowerArm -> LeftHand
	var a_pos := skel.get_bone_global_pose(_idx_l_upper).origin
	var b_pos := skel.get_bone_global_pose(_idx_l_lower).origin
	var to_target := hilt_target - a_pos
	var raw_len := to_target.length()
	if raw_len < 0.001:
		return

	var max_reach := _upper_len + _lower_len
	# Keep full grip weight up to 1.18x arm reach (clamped cleanly at 0.99x); fade only on extreme wide follow-throughs
	var reach_fade := 1.0
	if raw_len > max_reach * 1.18:
		reach_fade = clampf(1.0 - (raw_len - max_reach * 1.18) / (max_reach * 0.45), 0.35, 1.0)
	var eff_w := _current_weight * reach_fade

	var min_reach := absf(_upper_len - _lower_len) + 0.03
	var clamped_d := clampf(raw_len, min_reach, max_reach * 0.99)
	var target_dir := to_target / raw_len
	var solved_c := a_pos + target_dir * clamped_d

	# Law of Cosines for shoulder angle (angle between target_dir and upper arm)
	var cos_a := clampf((_upper_len * _upper_len + clamped_d * clamped_d - _lower_len * _lower_len) / (2.0 * _upper_len * clamped_d), -1.0, 1.0)
	var sin_a := sqrt(maxf(0.0, 1.0 - cos_a * cos_a))

	# Natural outward-downward-back left elbow pole so elbow bends outside the ribcage!
	var pole_world := chest_pose.origin + chest_left * 0.72 - chest_up * 0.42 - chest_fwd * 0.30
	var pole_vec := pole_world - a_pos
	var bend_dir := pole_vec - target_dir * pole_vec.dot(target_dir)
	if bend_dir.length_squared() < 0.0001:
		bend_dir = (chest_left - chest_up * 0.5).normalized()
	else:
		bend_dir = bend_dir.normalized()

	var solved_b := a_pos + (target_dir * cos_a + bend_dir * sin_a) * _upper_len

	# Rotate LeftUpperArm to align (b_pos - a_pos) -> (solved_b - a_pos)
	var old_u_dir := (b_pos - a_pos).normalized()
	var new_u_dir := (solved_b - a_pos).normalized()
	if old_u_dir.length_squared() > 0.001 and new_u_dir.length_squared() > 0.001:
		var q_u := Quaternion(old_u_dir, new_u_dir)
		_apply_global_delta(skel, _idx_l_upper, Quaternion.IDENTITY.slerp(q_u, eff_w))

	# Re-read rigidly propagated LeftLowerArm & LeftHand poses, then rotate LeftLowerArm to hit solved_c!
	var cur_b := skel.get_bone_global_pose(_idx_l_lower).origin
	var cur_c := skel.get_bone_global_pose(_idx_l_hand).origin
	var old_l_dir := (cur_c - cur_b).normalized()
	var new_l_dir := (solved_c - cur_b).normalized()
	if old_l_dir.length_squared() > 0.001 and new_l_dir.length_squared() > 0.001:
		var q_l := Quaternion(old_l_dir, new_l_dir)
		_apply_global_delta(skel, _idx_l_lower, Quaternion.IDENTITY.slerp(q_l, eff_w))

	# Align LeftHand grip axis naturally along sword handle
	var lh_pose := skel.get_bone_global_pose(_idx_l_hand)
	var cur_hand_x := lh_pose.basis.x.normalized()
	if sword_axis_up.length_squared() > 0.01 and cur_hand_x.length_squared() > 0.01:
		var q_h := Quaternion(cur_hand_x, -sword_axis_up)
		_apply_global_delta(skel, _idx_l_hand, Quaternion.IDENTITY.slerp(q_h, eff_w * 0.75))

	_last_hand_to_hilt_dist = skel.get_bone_global_pose(_idx_l_hand).origin.distance_to(hilt_target)
