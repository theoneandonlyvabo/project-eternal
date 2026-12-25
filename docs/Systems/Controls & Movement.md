---
tags: [system, controls, movement]
---
# Controls & Movement

Third-person RPG exploration movement with analog controller support and smooth transition into [[Combat System]], running on a deterministic **30 TPS** simulation, animation (`callback_mode_process = PHYSICS`), particle (`fixed_fps = 30`), and world-event loop (see [[GAME_DESIGN]] and [[ARCHITECTURE]]).

## Physics & Movement Feel
- **Weighty Jump Gravity**: `jump_velocity = 8.4`, ascending gravity `22.0`, falling gravity `27.0` (~`1.6m` apex, `0.72s` total air time — eliminates floaty balloon feel; `LandHard` triggers only above `-14.5` drop impact).
- **Speeds**: Crouch `1.75 m/s`, Slow Walk (`Alt`) `1.8 m/s`, Default Relaxed Walk `3.2 m/s` (`UAL/Walk_Relaxed`, upright spine & loose arms matching *Endless Reference* `GBkJY86tZRE`), Sprint (`L3`/`Shift`) `6.0 m/s` (`UAL/Sprint` — free Out of Combat, consumes stamina In Combat). Boosted `+12%` while **Rage Unleashed** is active.
- **In-Combat vs. Out-of-Combat `B` Rule**:
  - **In Combat** (triggered when an enemy detects the player in its vision cone for **2.0s**, or is physically struck): single-tap `B` (`C`/`Ctrl`) executes **`MeleeLib/EldenRoll`** immediately with zero delay (**13 i-frames** from tick `0` + **8 recovery frames** = 21 ticks @ 30 TPS, `roll_speed = 7.4`, costs `22` stamina).
  - **Out of Combat** (default exploration, or after staying outside enemy radius & vision cone for **5.0s**, killing alerted mobs, or resting at a [[Soul Shrine]]): single-tap `B` (`C`/`Ctrl`) toggles **Crouch** immediately with zero delay, and exploration actions consume zero stamina.
- **Vault & Ledge Mantle Rule (Ground + Mid-Air, 30 TPS)**:
  - **On Ground**: Jump (`A`/`Space`) + active directional input toward destination (`move_strength > 0.35`, `dot >= 0.65`) gated to **~3/4 player height** (`1.05m–1.45m`, centered on `1.335m`) triggers **`MeleeLib/VaultOver`** (`15` ticks) on thin barriers or **`MeleeLib/LedgeMantle`** (`21` ticks) on solid platforms.
  - **Mid-Air Ledge Grab**: Pressing `B` (`C`/`Ctrl`) or `A`/`Space` while airborne near any climbable ledge ahead (`0.35m–1.65m` above current mid-air feet, `dot >= 0.45`, headroom clear) allows grabbing and mantling/vaulting cleanly onto the ledge.
- **Directional Lock-On Footwork & Multi-Layer Blending** (`scripts/player/player_anim_controller.gd`, inspired by *Elden Ring* `rig.rs` & `Scarlet`):
  - While locked onto a target (and not sprinting), character faces the target and projects movement velocity into character-local 2D coordinates driving phase-synced 8-direction footwork (`Walk`, `Strafe45L/R`, `StrafeL/R`, `RetreatLoop`) with directional strafe speeds (`1.0x` forward, `0.88x` side, `0.78x` backpedal) and directional lock-on rolls (`Roll45L/R`, `RollBarrelL/R`, `EldenRoll`).
  - Upper-body bone-filtered layers (`Spine..Hands`) keep 2H Greatsword grip locked during strafing, blend Guard smoothly (`0.12s`), and allow fluid walk-to-punch / flask / spell transitions without halting movement.

## Camera Framing (*Elden Ring*-Style)
- Centered framing (`shoulder_offset = 0.0`), `default_zoom = 3.35m` (`2.2m–5.5m` scroll zoom), vertical `FOV = 52°` (`56°` sprint), `camera_height = 1.58m` (`1.15m` crouched), initial pitch `-7°` (see [[VISUAL_STYLE]]).

## Controller & Keyboard Bindings
| Input (Controller) | Input (KB/M) | Action | Behavior |
| :--- | :--- | :--- | :--- |
| **Left Stick** | `WASD` / Arrows | `move_*` | Proportional analog deflection (`0.12` radial deadzone), scaling `UAL/Walk_Relaxed` smoothly to stick magnitude. |
| **Right Stick** | Mouse | `camera_*` | Proportional curved analog orbit (`0.12` radial deadzone). |
| **L3** | `Shift` | `sprint` | Controller: toggle sprint while moving (auto-resets on stop/exhaustion). KB: hold sprint (`UAL/Sprint`). Free Out of Combat; drains stamina In Combat. |
| **R3** | `Tab` / `MMB` | `lock_on` | Lock onto nearest alive enemy (`"enemies"` group) showing a **white circular reticle** on the enemy's torso, or snap camera cleanly behind character facing. While locked on, flicking **Right Stick** (`>= 0.65` deflection with `< 0.30` reset latch & `14`-tick cooldown) or **Mouse** (`>= 140px` horizontal flick + cooldown) switches smoothly to the adjacent target without twitch-switching. |
| **B** | `C` / `Ctrl` | `crouch` | **In Combat**: instant `MeleeLib/EldenRoll` (**13 i-frames + 8 recovery**). **Out of Combat**: instant Crouch toggle. **Mid-Air**: ledge grab / mantle if climbable ledge is ahead. |
| **A** | `Space` | `jump` | Jump (`UAL/Jump_Start` → `UAL/Jump`), auto-uncrouches. On ground with direction toward `1.05m–1.45m` obstacle (or **mid-air** facing climbable ledge `0.35m–1.65m`), **Vaults** (`VaultOver`) or **Climbs** (`LedgeMantle`). |
| **Y** | `E` | `interact` | Context-sensitive interact/pick up via bottom-center HUD popup (`InteractPromptUI`), auto-switching badge between `E` (KB/M) and `Y` (Controller). |
| **X** | `R` | `use_item` | Use active Quick-Belt consumable (`Crimson Vial`, `Arcane Draught`, `Fury Shard`; plays `MeleeLib/UsePotion`). |
| **R1** | `LMB` | `main_hand_normal` | Normal attack (default unarmed fist combo or Dragonslayer 2H cleave combo; consumes stamina, enters In Combat). |
| **R2** | `Q` | `main_hand_power` | Power attack (unarmed heavy or Dragonslayer overhead slam; consumes stamina, enters In Combat). |
| **L1** | `RMB` | `offhand_normal` | Hold Guard (`MeleeLib/Guarding`; absorbs incoming damage for stamina, triggers Guard Break at 0 stamina). |
| **L2** | `F` | `offhand_secondary` | Neutral Real-Time Parry (`MeleeLib/GuardParry`; clean parry refunds stamina + grants major Rage). |
| **D-Pad Up** | `1` | `cast_arcane` | Cast slotted Arcane spell (**Wither Bolt**, consumes Arcane). |
| **D-Pad Right** | `2` | `cycle_weapon` | Cycle owned Main-Hand Armaments (`Dragonslayer Greatsword` ↔ `Unarmed`). |
| **D-Pad Down** | `3` | `cycle_consumable` | Cycle Quick-Belt Consumables (`Crimson Vial` → `Arcane Draught` → `Fury Shard`). |
| **D-Pad Left** | `4` | `cycle_relic` | Cycle owned Off-Hand Relics (`Iron Shrine Relic` ↔ `None`). |
| **Start** | `I` | `toggle_inventory` | Open / close [[Equipment & Inventory]] overlay menu. |
| **Select** | `F3` / `F4` | *(debug)* | `F3` / `Select`: toggle hitbox/hurtbox debug overlay. `F4`: dev self-damage (`-40 HP`) for testing [[Soul Shrine]] death/respawn loop. |
