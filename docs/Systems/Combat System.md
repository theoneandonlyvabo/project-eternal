---
tags: [system, combat]
---
# Combat System

Soulslike combat enhancement layered on top of comfortable third-person RPG exploration movement (see [[GAME_DESIGN]] and [[ARCHITECTURE]]).

## Core Pillars
- **Movement vs. Combat Split**: Exploring [[Witherfeld]] feels relaxed and fluid (upright RPG walk/sprint/crouch in [[Controls & Movement]]); engaging enemies introduces deliberate Soulslike commitment timed at deterministic **30 TPS**, stamina management, lock-on (`R3`), roll (double-tap `B` — **13 i-frames** from tick 0 + **8 recovery frames** = 21 ticks @ 30 TPS), guard (`L1`), and parry (`L2`).
- **Default Unarmed & Colossal Greatsword Movesets**: Unarmed `R1`/`R2` defaults to fist attacks (`UAL/Punch_Jab` → `UAL/Punch_Cross`). Picking up the two-handed **Dragonslayer Greatsword** switches locomotion to over-shoulder 2H carry (`MeleeLib/GS_Idle`, `GS_Walk`, `GS_Run`) and heavy striking (*Elden Ring* Greatsword `ix8Md6GVx9Q` reference): `R1` 2-hit diagonal cleave combo (`GS_Heavy1` → `GS_Heavy2`), `R2` overhead earth-crushing slam (`GS_HeavySlam`), and airborne `GS_JumpAttack`, driving multi-frame active blade hitboxes at 30 TPS.
- **Neutral Real-Time Parry**: Active timing window (not stat-scaled in [[Core Stats]]). Clean parry voids damage and rewards counter/stagger; missed parry or attempting to parry unparryable attacks punishes heavily.
- **Stamina Economy**: Offense and defense share stamina (governed by [[Core Stats|Endurance]]); overcommitting leaves the player exposed.
- **Visual Readability**: High-contrast unshaded/emissive telegraphs for parry flashes, unparryable cues, and hit sparks so attacks remain clear under PSX downscaling (see [[VISUAL_STYLE]]).
- **Heavy Animation & Combat Reference**: *MoonG Dev — Godot Souls-like Combat Demo* (`sVWERhTaOmY`) for grounded, weighty third-person melee swings, enemy stagger/hit reactions, lock-on posture, and Godot-native Soulslike combat feel; *Ex-03 Run Cycle* (`dUDRcG9ihY4`) & *Elden Ring Unarmed* (`PVVQSZ6Lk44`) for 30 FPS locomotion cycles.
- **Build Interplay**: Modified by [[Equipment & Inventory]] (weapon movesets, armor poise/defense, relics) and the [[Path System]] (which can alter core rules like trading parry for burst).
