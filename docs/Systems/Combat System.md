---
tags: [system, combat]
---
# Combat System

Soulslike combat enhancement layered on top of comfortable third-person RPG exploration movement (see [[GAME_DESIGN]] and [[ARCHITECTURE]]).

## Core Pillars
- **In-Combat vs. Out-of-Combat Split (Enemy Vision Cone Detection)**: Exploring [[Witherfeld]] starts **Out of Combat** (`B` / `C` / `Ctrl` toggles crouch immediately; zero stamina cost). Swinging or punching in empty air does **not** trigger combat. Every world mob projects a forward **vision cone** (`11.5m`, `±52°`, LOS-checked, visible on ground & minimap):
  - Staying inside an enemy's vision cone for **2.0 seconds** (`60` ticks @ 30 TPS) fills its `?` awareness gauge into **`! DETECTED`** (physically striking a mob also alerts it immediately), switching the player into **In Combat** (`B` = instant **EldenRoll** with 13 i-frames + 8 recovery frames, Stamina economy ON).
  - Leaving all alerted enemies' combat radius (`12m`) and vision cone for **5.0 seconds** (`150` ticks) — or defeating all alerted enemies / resting at a [[Soul Shrine]] — drops aggro and returns the player to **Out of Combat**.
- **Stamina Economy (In Combat Only)**: Out of Combat exploration consumes **zero stamina** (*Elden Ring*-style free sprint/jump/climb). While **In Combat**, actions share stamina governed by [[Core Stats|Endurance]] (`36/s` base regen after `18`-tick delay):
  - Sprint (`16/s`), Roll (`22`), Unarmed `R1`/`R2` (`12`/`20`), Dragonslayer `R1`/`R2`/`Jump` (`24`/`36`/`26`), Parry (`12`, refunds `+16` on clean parry), Guard Block (`22`; holding guard slows regen to `28%`).
  - Depleting stamina triggers **Exhausted** (`34`-tick delay) and **Guard Break** stagger (`24` ticks) if broken while blocking.
- **Rage Bar & Stat Enhancement**: Combat actions build **Rage** (`0–100%`) — melee hits (`+12` to `+28`), clean parry (`+30`), i-frame dodge (`+10`), damage taken (`+14`), blocking (`+8`), or **Fury Shard** consumable (`+50`). Decays slowly (`5/s`) only when Out of Combat. Reaching **100%** triggers **Rage Unleashed** (`12s` base duration, slightly extended by sustained hits), enhancing core stats:
  - **`+35%`** physical & arcane damage, **`+50%`** stamina regen, **`-25%`** stamina costs, **`-20%`** incoming damage taken, **`+12%`** movement speed, and **`+20`** Poise.
- **Arcane Pool & Casting**: Governed by [[Core Stats|Magicka]] (slow passive regen + **Arcane Draught** refill). `1` / `D-Pad Up` casts the slotted arcane spell (e.g. **Wither Bolt**, `20` Arcane).
- **Default Unarmed & Colossal Greatsword Movesets (*Elden Ring* Reference — `Scarlet` & `ELDEN-RING-Combat-Rewrite`)**:
  - **Multi-Layer `AnimationTree` Blending** (`scripts/player/player_anim_controller.gd`): phase-synced 2D directional locomotion `BlendSpace2D` (`Idle`, `Walk`, `Sprint`, `StrafeL/R`, `Strafe45L/R`, `RetreatLoop`) layered beneath upper-body bone-filtered (`Spine`..`Hands`) `GSCarryBlend`, `GuardBlend` (`0.12s`), and `UpperOneShot`, followed by smooth full-body cross-fade `FullOneShot`.
  - **Fluid Unarmed Punches & Consumables**: Unarmed `R1`/`R2` (`UAL/Punch_Jab` → `UAL/Punch_Cross`), Guard (`L1`), Arcane cast (`1`), and Potion (`R`/`X`) blend onto the upper body over live directional footwork so the player transitions fluidly from walking into striking without braking to a dead stop.
  - **Colossal Greatsword & Micro Hit-Stop**: Picking up the two-handed **Dragonslayer Greatsword** switches locomotion to over-shoulder 2H carry (`GroundGS` + upper-body `GSCarryBlend` during directional strafe) and heavy striking (`R1` `GS_Heavy1` → `GS_Heavy2`, `R2` `GS_HeavySlam`, airborne `GS_JumpAttack`) with preserved entry momentum, early move-cancel (`cancel_move`), and `2`-tick (~`67ms`) micro hit-stop on impact.
  - **Live R3 / Camera Attack Aim Tracking**: Every attack, combo chain, spell, and parry tracks the live **R3 / Camera forward direction** (or locked target when locked on) through windup (`can_turn`) so attacks always land where the camera aims.
- **Neutral Real-Time Parry**: Active timing window (`8` ticks, not stat-scaled in [[Core Stats]]). Clean parry voids damage, staggers attacker, refunds stamina, and awards major Rage.
- **Visual Readability**: High-contrast unshaded/emissive telegraphs for parry flashes, unparryable cues, arcane bolts, and Rage aura so attacks remain clear under PSX downscaling (see [[VISUAL_STYLE]]).
- **Build Interplay**: Modified by [[Equipment & Inventory]] (6 slots: Armor, Armament, Relic, Accessory) and the [[Path System]] (which can alter core rules like trading parry for burst).
