---
tags: [system, animation, principle, combat]
---
# Animation Principles

Core animation engineering & artistic rules for **ETERNAFALL** across [[Eterna]], enemies, NPCs, and bosses (see [[Combat System]], [[Controls & Movement]], [[VISUAL_STYLE]], and [[ARCHITECTURE]]).

## 1. Mixamo-First Sourcing & Reference Rule (Mandatory)
**Before authoring, scripting, or synthesizing ANY animation**, always search **Mixamo** (`https://www.mixamo.com`) first for an authentic motion-capture source clip or direct motion reference:
1. **Check Mixamo First**: Search Mixamo's humanoid mocap library for the exact action (locomotion, sword/2H/polearm/magic attacks, rolls, hit reactions, climbs, emotes, boss telegraphs) to obtain clean biomechanical weight transfer, hip shift, spine twist, and follow-through arcs — never invent stiff robotic procedural keyframes from scratch when real mocap exists.
2. **Existing Retargeted Libraries**: Cross-check our retargeted 23-bone `SkeletonProfileHumanoid` (`%GeneralSkeleton`) libraries (`UAL_Standard.res`, `UAL2_Standard.res`, `MeleeLib.res`) alongside Mixamo FBX imports before adding duplicate clips.
3. **Retarget Pipeline**: Export Mixamo clips (`FBX`, `30 fps`, *Without Skin* or *In Place* for locomotion) and retarget cleanly onto Godot 4's `SkeletonProfileHumanoid` (`%GeneralSkeleton`) so [[Eterna]] (`player_male_body.glb`), humanoid NPCs (`player_humanoid.glb`), and rigged enemies (`low_poly_psx_skeleton.glb`) share every clip natively.
4. **Non-Humanoid / Quadruped Exception**: Only when a rig cannot retarget Mixamo humanoid mocap (e.g., quadruped `Wither Hound` or giant articulated [[Shard Golem]]), still use Mixamo / real motion reference for timing, silhouette contrast, and weight arcs before implementing 30 TPS procedural animation.

## 2. Masahiro Sakurai 4-Phase Attack Animation Architecture
Derived directly from Masahiro Sakurai — *Breaking Down Attack Animations* (`https://youtu.be/LewXWM7HDd8`) and implemented live in `scripts/player/player_anim_controller.gd` (`SAKURAI_ATTACK_PROFILES`) & `scripts/player/player.gd`:

Every melee/unarmed attack is structured into **4 unmistakable phases** (never flat constant-speed playback):
1. **Idle (`待機 / Taiki`)**: Neutral stance waiting for input (`GroundUnarmed`, `GroundSword1H`, `GroundDual1H`, `GroundGS`).
2. **Frame-1 Snap → Anticipation (`構え / Kamae`)**:
   - **Skip mushy idle-to-windup in-betweens**: On the input frame, `play_attack_action()` jumps `_action_blend_weight` immediately to `0.76–0.85` (`fade_in = 0.033s`, `fade_in = 0.028s` for upper-body punches) and snaps past dead `t = 0` idle creep at **`1.90×–2.80×`** speed (`snap_spd`) straight into the readable coiled wind-up pose (`windup_spd = 0.80×–1.08×`).
   - Instant visual confirmation that button input registered + clear silhouette telegraph.
3. **Explosive Action / Strike (`攻撃 / Kougeki`)**:
   - Accelerates sharply through the active blade sweep at **`1.30×–1.48×`** (`active_spd`) paired with peak forward lunge surge (`1.12×` lunge).
   - **Hit-onset & Active Window locked 1:1 to real FK motion**: `act_start` and `act_end` are calibrated from actual `%GeneralSkeleton` hand/blade velocity profiles (never arbitrary hardcoded ticks), driving both blade pill hitboxes (`_check_blade_sweep_hits`) and PSX `WeaponSlashTrail` ribbons across every weapon weight.
   - **Hit-Stop Clarity**: Dual-side hit-stop (`1–5f` @ 30 TPS via `set_hit_stop`) freezes both `AnimationTree` speed scales and `_action_clip_time` cleanly on the sharp impact pose.
4. **Follow-Through Hold & Graceful Return (`フォロースルー` + IASA Cancels)**:
   - Immediately after `act_end`, playback decelerates hard (`hold_spd = 0.36×–0.68×`) while velocity plants (`11.5 * delta`) so the extended post-swing silhouette lingers and sells kinetic weight.
   - **Graceful Return**: If the player takes no further input, the clip smoothly plays its full return-to-idle tail (`return_spd = 1.10×–1.35×`) and fades cleanly (`0.20–0.22s`) back into `LocoSM` without snapping.
   - **Responsive IASA (Interruptible As Soon As) Cancel Windows & Smooth Cubic Combo Blending**:
     - `cancel_s`: Combo chains crossfade directly over **`0.145s–0.185s`** (`ActionXFade`) or **`0.110s–0.115s`** (`UpperXFade` for unarmed punches) using a **smooth cubic Hermite S-curve `xfade_curve`**, while the outgoing slot drifts gently at `0.55×` follow-through momentum, incoming snap speed softens to `<= 1.28×` (keeping aggressive `1.8–2.8×` Frame-1 snap strictly for `Idle → Hit 1`), and combo yaw turns smoothly (`0.26` vs `0.78` from idle) so chains flow seamlessly with zero snap/pop.
     - `move_cancel_s`: Pushing L3 walks cleanly out of trailing recovery (`abort_full_action(0.16)`).

## 3. Runtime Trimmed Mixamo `ComboLib` & 3–5 Hit Weapon Movesets
Built at `PlayerAnimController.setup()` via exact boundary-interpolated trimming of Mixamo mocap clips in `MeleeLib.res` (`ComboLib/MixamoStab`, `MixamoCrossSlash`, `MixamoUppercut`, `MixamoHeavySpin`, `MixamoHeavyUppercut`) plus expanded `DualLib` mirrors (`LeftSlash3`, `PairedLight4`, `LeftHook`):
- **Medium 2H (`Broadsword`, `Longsword`, `Katana`, `Staff`) — 5-Hit**: `Sword_Heavy_A` → `Sword_Heavy_B` → `Sword_Heavy_C` → `ComboLib/MixamoHeavySpin` (360° whirlwind) → `ComboLib/MixamoHeavyUppercut` (launcher).
- **Colossal 2H (`Dragonslayer`, `Greataxe`, `War Mace`) — 4-Hit**: `Sword_Heavy_A` → `Sword_Heavy_B` → `ComboLib/MixamoHeavySpin` → `Sword_Heavy_Slam`.
- **1H Sword (`Falchion`, `Saber`) — 5-Hit**: `Sword_Regular_A_Full` → `Sword_Regular_B_Full` → `Sword_Regular_C` → `ComboLib/MixamoCrossSlash` → `Sword_Dash`.
- **1H Dagger — 5-Hit**: `Sword_Regular_A_Full` → `Sword_Regular_B_Full` → `ComboLib/MixamoUppercut` → `Sword_Dash` → `ComboLib/MixamoStab`.
- **1H Rapier — 5-Hit**: `ComboLib/MixamoStab` → `Sword_Regular_B_Full` → `Sword_Regular_A_Full` → `ComboLib/MixamoCrossSlash` → `Sword_Dash`.
- **1H Magic Wand — 3-Hit**: `Sword_Regular_A_Full` → `Sword_Regular_B_Full` → `ComboLib/MixamoStab`.
- **Dual Wield**: 4-Hit Paired Powerstance (`DualLib/PairedLight1–4`) & 3-Hit Off-Hand Left (`DualLib/LeftSlash1–3`).
- **Unarmed Brawler — 4-Hit**: `Punch_Jab` → `Punch_Cross` → `DualLib/LeftHook` → `Melee_Hook_Full` (via Ping-Pong `UpperXFade`).

## 4. Calibrated Player Attack Profiles (`SAKURAI_ATTACK_PROFILES`, 27 Clips)
Measured directly via 30 TPS forward kinematics on `player_male_body.glb` (`%GeneralSkeleton`):

| Clip | Snap (`s` / `spd`) | Active Strike (`s` / `spd`) | Follow Hold (`s` / `spd`) | IASA Cancel / Move / Unlock (`s`) |
|---|---|---|---|---|
| `UAL2/Sword_Regular_A_Full` / `DualLib/LeftSlash1` | `0.08` (`2.25×`) | `0.17..0.31` (`1.38×`) | `0.31..0.50` (`0.62×`) | `0.42` / `0.54` / `0.68` |
| `UAL2/Sword_Regular_B_Full` / `DualLib/LeftSlash2` | `0.09` (`2.20×`) | `0.20..0.32` (`1.38×`) | `0.32..0.50` (`0.62×`) | `0.43` / `0.56` / `0.72` |
| `UAL2/Sword_Regular_C` / `DualLib/PairedLight3` | `0.30` (`1.90×`) | `0.59..0.74` (`1.45×`) | `0.74..0.96` (`0.58×`) | `0.88` / `1.02` / `1.18` |
| `UAL2/Sword_Dash` | `0.14` (`2.00×`) | `0.26..0.40` (`1.42×`) | `0.40..0.60` (`0.58×`) | `0.52` / `0.66` / `0.82` |
| `UAL2/Sword_Heavy_A` | `0.14` (`2.40×`) | `0.34..0.55` (`1.38×`) | `0.55..0.76` (`0.62×`) | `0.69` / `0.82` / `0.96` |
| `UAL2/Sword_Heavy_B` | `0.12` (`2.15×`) | `0.36..0.52` (`1.38×`) | `0.52..0.72` (`0.60×`) | `0.65` / `0.78` / `0.92` |
| `UAL2/Sword_Heavy_C` | `0.08` (`2.00×`) | `0.24..0.44` (`1.35×`) | `0.44..0.64` (`0.56×`) | `0.58` / `0.70` / `0.84` |
| `UAL2/Sword_Heavy_Slam` | `0.14` (`2.00×`) | `0.43..0.58` (`1.48×`) | `0.58..0.92` (`0.65×`) | `0.92` / `1.18` / `1.44` |
| `ComboLib/MixamoStab` (trimmed `MeleeLib/Stab1`) | `0.06` (`1.90×`) | `0.18..0.30` (`1.45×`) | `0.30..0.46` (`0.62×`) | `0.39` / `0.49` / `0.60` |
| `ComboLib/MixamoCrossSlash` (trimmed `MeleeLib/Slash2`) | `0.07` (`1.95×`) | `0.23..0.37` (`1.42×`) | `0.37..0.56` (`0.62×`) | `0.48` / `0.60` / `0.74` |
| `ComboLib/MixamoUppercut` (trimmed `MeleeLib/SlashUppercut`) | `0.08` (`1.90×`) | `0.24..0.50` (`1.45×`) | `0.50..0.70` (`0.60×`) | `0.60` / `0.74` / `0.88` |
| `ComboLib/MixamoHeavySpin` (trimmed `MeleeLib/HeavySpin`) | `0.12` (`1.80×`) | `0.43..0.73` (`1.40×`) | `0.73..1.00` (`0.64×`) | `0.89` / `1.06` / `1.24` |
| `ComboLib/MixamoHeavyUppercut` (trimmed `MeleeLib/HeavyUppercut`) | `0.08` (`1.80×`) | `0.28..0.58` (`1.38×`) | `0.58..0.84` (`0.60×`) | `0.75` / `0.90` / `1.08` |
| `MeleeLib/LightJumpAttack` / `HeavyJumpAttack` / `PairedJumpLight` | `0.18` (`2.60–2.80×`) | `0.20..0.34` (`1.30–1.32×`) | `0.34..0.417` (`0.36–0.38×`) | `0.39` / `0.41` / `0.417` |
| `UAL/Punch_Jab` · `UAL2/Melee_Hook_Full` · `UAL/Punch_Cross` | `0.08–0.12` (`2.0–2.6×`) | `0.13–0.20..0.21–0.30` (`1.42–1.45×`) | `→0.34–0.46` (`0.60–0.68×`) | synced to `_upper_action_ticks` |
