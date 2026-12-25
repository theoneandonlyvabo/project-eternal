---
tags: [system, combat]
---
# Combat System

Soulslike combat enhancement layered on top of comfortable third-person RPG exploration movement (see [[GAME_DESIGN]] and [[ARCHITECTURE]]).

## Core Pillars
- **In-Combat vs. Out-of-Combat Split**: Exploring [[Witherfeld]] starts **Out of Combat** (where `B` / `C` / `Ctrl` toggles crouch immediately). Engaging enemies (enemy aggro, `R3` lock-on, attacking, blocking/parrying, taking damage, or active Rage) switches to **In Combat**, where single-tap `B` / `C` / `Ctrl` executes an instant **EldenRoll** (**13 i-frames** from tick 0 + **8 recovery frames** = 21 ticks @ 30 TPS, zero input delay). Combat times out back to Exploring after `7.0s` (`210` ticks) without threat, or immediately on [[Soul Shrine]] rest.
- **Stamina Economy (In Combat Only)**: Out of Combat exploration consumes **zero stamina** (*Elden Ring*-style free sprint/jump/climb). While **In Combat**, actions share stamina governed by [[Core Stats|Endurance]] (`36/s` base regen after `18`-tick delay):
  - Sprint (`16/s`), Roll (`22`), Unarmed `R1`/`R2` (`12`/`20`), Dragonslayer `R1`/`R2`/`Jump` (`24`/`36`/`26`), Parry (`12`, refunds `+16` on clean parry), Guard Block (`22`; holding guard slows regen to `28%`).
  - Depleting stamina triggers **Exhausted** (`34`-tick delay) and **Guard Break** stagger (`24` ticks) if broken while blocking.
- **Rage Bar & Stat Enhancement**: Combat actions build **Rage** (`0–100%`) — melee hits (`+12` to `+28`), clean parry (`+30`), i-frame dodge (`+10`), damage taken (`+14`), blocking (`+8`), or **Fury Shard** consumable (`+50`). Decays slowly (`5/s`) only when Out of Combat. Reaching **100%** triggers **Rage Unleashed** (`12s` base duration, slightly extended by sustained hits), enhancing core stats:
  - **`+35%`** physical & arcane damage, **`+50%`** stamina regen, **`-25%`** stamina costs, **`-20%`** incoming damage taken, **`+12%`** movement speed, and **`+20`** Poise.
- **Arcane Pool & Casting**: Governed by [[Core Stats|Magicka]] (slow passive regen + **Arcane Draught** refill). `1` / `D-Pad Up` casts the slotted arcane spell (e.g. **Wither Bolt**, `20` Arcane).
- **Default Unarmed & Colossal Greatsword Movesets**: Unarmed `R1`/`R2` defaults to fist attacks (`UAL/Punch_Jab` → `UAL/Punch_Cross`). Picking up the two-handed **Dragonslayer Greatsword** switches locomotion to over-shoulder 2H carry (`MeleeLib/GS_Idle`, `GS_Walk`, `GS_Run`) and heavy striking (*Elden Ring* Greatsword `ix8Md6GVx9Q` reference): `R1` 2-hit diagonal cleave combo (`GS_Heavy1` → `GS_Heavy2`), `R2` overhead earth-crushing slam (`GS_HeavySlam`), and airborne `GS_JumpAttack`, driving multi-frame active blade hitboxes at 30 TPS.
- **Neutral Real-Time Parry**: Active timing window (`8` ticks, not stat-scaled in [[Core Stats]]). Clean parry voids damage, staggers attacker, refunds stamina, and awards major Rage.
- **Visual Readability**: High-contrast unshaded/emissive telegraphs for parry flashes, unparryable cues, arcane bolts, and Rage aura so attacks remain clear under PSX downscaling (see [[VISUAL_STYLE]]).
- **Build Interplay**: Modified by [[Equipment & Inventory]] (6 slots: Armor, Armament, Relic, Accessory) and the [[Path System]] (which can alter core rules like trading parry for burst).
