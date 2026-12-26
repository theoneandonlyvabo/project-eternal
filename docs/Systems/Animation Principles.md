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
   - **Responsive IASA (Interruptible As Soon As) Cancel Windows**:
     - `cancel_s`: Combo chains (`0.055s` ping-pong `ActionXFade` directly into the next swing's anticipation) and Roll cancels open right after the impact follow-through pose registers.
     - `move_cancel_s`: Pushing L3 walks cleanly out of trailing recovery (`abort_full_action(0.14)`).

## 3. Calibrated Player Attack Profiles (`SAKURAI_ATTACK_PROFILES`)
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
| `MeleeLib/LightJumpAttack` / `HeavyJumpAttack` / `PairedJumpLight` | `0.18` (`2.60–2.80×`) | `0.20..0.34` (`1.30–1.32×`) | `0.34..0.417` (`0.36–0.38×`) | `0.39` / `0.41` / `0.417` |
| `UAL/Punch_Jab` · `UAL2/Melee_Hook_Full` · `UAL/Punch_Cross` | `0.08–0.12` (`2.0–2.6×`) | `0.13–0.20..0.21–0.30` (`1.42–1.45×`) | `→0.34–0.46` (`0.60–0.68×`) | synced to `_upper_action_ticks` |
