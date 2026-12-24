---
tags: [system, combat]
---
# Combat System

Soulslike combat enhancement layered on top of comfortable third-person RPG exploration movement (see [[GAME_DESIGN]] and [[ARCHITECTURE]]).

## Core Pillars
- **Movement vs. Combat Split**: Exploring [[Witherfeld]] feels relaxed and fluid like *Skyrim* / *The Witcher 3*; engaging enemies introduces deliberate Soulslike commitment, stamina management, lock-on, dodge, and parry.
- **Neutral Real-Time Parry**: Active timing window (not stat-scaled in [[Core Stats]]). Clean parry voids damage and rewards counter/stagger; missed parry or attempting to parry unparryable attacks punishes heavily.
- **Stamina Economy**: Offense and defense share stamina (governed by [[Core Stats|Endurance]]); overcommitting leaves the player exposed.
- **Visual Readability**: High-contrast unshaded/emissive telegraphs for parry flashes, unparryable cues, and hit sparks so attacks remain clear under PSX downscaling (see [[VISUAL_STYLE]]).
- **Build Interplay**: Modified by [[Equipment & Inventory]] (weapon movesets, armor poise/defense, relics) and the [[Path System]] (which can alter core rules like trading parry for burst).
