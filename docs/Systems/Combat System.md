---
tags: [system, combat]
---
# Combat System

Soulslike combat enhancement layered on top of comfortable third-person RPG exploration movement (see [[GAME_DESIGN]] and [[ARCHITECTURE]]).

## Core Pillars
- **In-Combat vs. Out-of-Combat Split (Enemy Vision Cone Detection)**: Exploring [[Witherfeld]] starts **Out of Combat** (zero stamina cost for sprint, roll, jump, climb, and swings). Swinging or punching in empty air does **not** trigger combat. Every world mob projects a forward **vision cone** (`11.5m`, `±52°`, LOS-checked, visible on ground & minimap):
  - Staying inside an enemy's vision cone for **2.0 seconds** (`60` ticks @ 30 TPS) fills its `?` awareness gauge into **`! DETECTED`** (physically striking a mob also alerts it immediately), switching the player into **In Combat** (Stamina economy ON).
  - Leaving all alerted enemies' combat radius (`12m`) and vision cone for **5.0 seconds** (`150` ticks) — or defeating all alerted enemies / resting at a [[Soul Shrine]] — drops aggro and returns the player to **Out of Combat**.
- **Stamina Economy (In Combat Only)**: Out of Combat exploration consumes **zero stamina** (*Elden Ring*-style free exploration). While **In Combat**, actions share stamina governed by [[Core Stats|Endurance]] (`36/s` base regen after `18`-tick delay):
  - Sprint (`16/s`), Roll (`22`), Unarmed `R1`/`R2` (`12`/`20`), Broadsword `R1`/`R2`/`Jump` (`14`/`22`/`18`), Dragonslayer `R1`/`R2`/`Jump` (`24`/`36`/`26`), Parry (`12`, refunds `+16` on clean parry), Guard Block (`22`; holding guard slows regen to `28%`).
  - Depleting stamina triggers **Exhausted** (`34`-tick delay) and **Guard Break** stagger (`24` ticks) if broken while blocking.
- **Rage Bar & Stat Enhancement**: Combat actions build **Rage** (`0–100%`) — melee hits (`+12` to `+28`), clean parry (`+30`), i-frame dodge (`+10`), damage taken (`+14`), blocking (`+8`), or **Fury Shard** consumable (`+50`). Decays slowly (`5/s`) only when Out of Combat. Reaching **100%** triggers **Rage Unleashed** (`12s` base duration, slightly extended by sustained hits), enhancing core stats:
  - **`+35%`** physical & arcane damage, **`+50%`** stamina regen, **`-25%`** stamina costs, **`-20%`** incoming damage taken, **`+12%`** movement speed, and **`+20`** Poise.
- **Arcane Pool & Casting**: Governed by [[Core Stats|Magicka]] (slow passive regen + **Arcane Draught** refill). `1` / `D-Pad Up` casts the slotted arcane spell (e.g. **Wither Bolt**, `20` Arcane).
- **Weapon Movesets (*Elden Ring* Reference — `Scarlet` & `ELDEN-RING-Combat-Rewrite`)**:
  - **Multi-Layer `AnimationTree` Blending** (`scripts/player/player_anim_controller.gd`): phase-synced 2D directional locomotion `BlendSpace2D` (`GroundUnarmed`, `GroundSword1H`, `GroundGS`: `Idle`, `Walk`, `Sprint`, `StrafeL/R`, `Strafe45L/R`, `RetreatLoop`) layered beneath upper-body bone-filtered (`Spine`..`Hands`) `WeaponCarryBlend` (backpedal carry), `GuardBlend` (`0.12s`), and `UpperOneShot`, followed by smooth full-body cross-fade `FullOneShot`.
  - **Fluid Unarmed Punches & Consumables**: Unarmed `R1`/`R2` (`UAL/Punch_Jab` → `UAL/Punch_Cross`), Guard (`L1`), Arcane cast (`1`), and Potion (`R`/`X`) blend onto the upper body over live directional footwork without braking to a dead stop.
  - **Regular Broadsword (1H Straight Sword)**: Cohesive authored 79-track 1H locomotion (`GroundSword1H`: `LightIdle` / `LightWalking` / `LightRunning` / `LightStrafe*`), crisp 3-hit `R1` combo (`Slash1` → `Slash2` → `SlashUppercut`), lunging thrust `R2` (`Stab1`), and airborne `LightJumpAttack` (`78%` Guard absorb).
  - **Dragonslayer Greatsword**: Cohesive authored 79-track Souls-like `Heavy*` suite (`GroundGS`: `HeavyIdle` / `HeavyWalking` / `HeavyRunning` / `HeavyStrafe*` with outer-shoulder blade clearance `rotation_degrees = (-8, 0, -16)`), heavy `R1` chain (`Heavy1` overhead crush → `Heavy2` wide horizontal cleave), `R2` (`HeavyRelease` charged slam), and airborne `HeavyJumpAttack` (`85%` Guard absorb), with preserved entry momentum & early `cancel_move`.
  - **Live R3 / Camera Attack Aim Tracking**: Every attack, combo chain, spell, and parry tracks the live **R3 / Camera forward direction** (or locked target when locked on) through windup (`can_turn`) so attacks always land where the camera aims.
- **Impact Hit-Stop (1–5 Frames), Mass Pushback Calculator & PSX Blood (`scripts/systems/combat_impact_calculator.gd`, `scripts/vfx/psx_blood_burst.gd`)**:
  - **Dual-Side Hit-Stop**: Every melee hit pauses BOTH player and struck enemy animations/motion for **1–5 frames** @ 30 TPS (Unarmed `1–2f`, Broadsword `2–3f`, Greatsword `3–4f`, `+1f` on Rage/lethal, clamped `1..5f`) with crisp PSX impact micro-shake.
  - **Weight Pushback Rule**: Total attacker mass = `player_base_weight` (`65 kg`) + all equipped armor, weapon, relic, and accessory weights (`InventorySystem.get_equip_load()`). If `attacker_mass > enemy_total_weight` (e.g., Dummy `78 kg`, armored Guard `86 kg`), the struck enemy slides back subtly (*push back tipis*, `~0.18–0.46m` damped over 6 ticks); if `<=`, the enemy stands firmly with **zero pushback**.
  - **PSX Blood Particles**: Every hit spawns a `PsxBloodBurst` featuring nearest-neighbor 8×8 pixel-art crimson spray billboards (`TEXTURE_FILTER_NEAREST`), low-poly tumbling red droplet chunks, and a temporary 16×16 pixel floor splatter quad.
- **Neutral Real-Time Parry**: Active timing window (`8` ticks, not stat-scaled in [[Core Stats]]). Clean parry voids damage, staggers attacker, refunds stamina, and awards major Rage.
- **Visual Readability**: High-contrast unshaded/emissive telegraphs for parry flashes, unparryable cues, arcane bolts, and Rage aura so attacks remain clear under PSX downscaling (see [[VISUAL_STYLE]]).
- **Build Interplay**: Modified by [[Equipment & Inventory]] (6 slots: Armor, Armament, Relic, Accessory) and the [[Path System]] (which can alter core rules like trading parry for burst).
