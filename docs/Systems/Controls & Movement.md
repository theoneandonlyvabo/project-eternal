---
tags: [system, controls, movement]
---
# Controls & Movement

Third-person RPG exploration movement with analog controller support and smooth transition into [[Combat System]], running on a deterministic **30 TPS** simulation, animation (`callback_mode_process = PHYSICS`), particle (`fixed_fps = 30`), and world-event loop (see [[GAME_DESIGN]] and [[ARCHITECTURE]]).

## Physics & Movement Feel
- **Weighty Jump Gravity & 4-Tick Coyote Time**: `jump_velocity = 8.4`, ascending gravity `22.0`, falling gravity `27.0` (~`1.6m` apex, `0.72s` total air time — eliminates floaty balloon feel; `LandHard` triggers only above `-14.5` drop impact) paired with **`4`-tick (`0.133s`) Coyote Time** so jumping off rock rims, bridge planks, and ledges always fires reliably.
- **Speeds & Organic Slope Momentum**: Crouch `1.75 m/s`, Slow Walk (`Alt`) `1.8 m/s`, Default Relaxed Walk `3.2 m/s`, Sprint (**Hold `B` / `Shift`** while moving) `6.0 m/s` — **free (`0` Stamina) Out of Combat** and light `10/s` In Combat, grounded via `ground_accel = 10.5` / `ground_decel = 12.5`. Walkable slopes apply subtle physics nuance (**up to `+11%` downhill glide**, **up to `-8%` uphill weight**), gentle **sprint turn banking (`±5.4°`)**, and terrain-tinted 1-draw-call **PSX traversal dust puffs** (`PsxTraversalDust`) on sprint strides, jump launches, rolls, and landings.
- **Pure *Elden Ring* Dodge / Sprint (`B` / `Shift`), Crouch (`L3` / `C` / `Ctrl`) & Event-Driven Input Buffering**:
  - **Tap `B` / `Shift`** (or release while stationary — transitions to Sprint ONLY when held `>= 8` ticks / `0.267s` with directional movement; latched in `_unhandled_input` with `14`-tick roll buffer that pauses decay during hit-stop): executes **`MeleeLib/EldenRoll`** (or directional lock-on rolls `Roll45L/R`, `RollBarrelL/R`) with **13 i-frames + 8 recovery frames** (`roll_speed = 7.4`, `+8%` momentum carry from Sprint; light `12` Stamina cost with partial-stamina forgiveness `>= 1.0`). Holding `B` / `Shift` through roll recovery seamlessly resumes Sprint without re-triggering the hold delay.
  - **Hold `B` / `Shift`** (`>= 8` ticks / `0.267s` while moving): auto-uncrouches and sprints (`6.0 m/s`).
  - **Click `L3` / `C` / `Ctrl`**: instant **Crouch** toggle anytime on ground.
- **Vault & Ledge Mantle Rule (Ground + Mid-Air, 30 TPS)**:
  - **On Ground**: Jump (`A`/`Space`) + active directional input toward destination (`move_strength > 0.35`, `dot >= 0.65`) gated to **~3/4 player height** (`1.05m–1.45m`, centered on `1.335m`) triggers **`MeleeLib/VaultOver`** (`15` ticks) on thin barriers or **`UAL2/ClimbUp_1m`** (`19` ticks) on solid platforms.
  - **Mid-Air Ledge Grab**: Pressing `B` (`Shift`) or `A`/`Space` while airborne near any climbable ledge ahead (`0.35m–1.65m` above current mid-air feet, `dot >= 0.45`, headroom clear) allows grabbing and mantling/vaulting cleanly onto the ledge.
- **Directional Lock-On Footwork & Multi-Layer Blending** (`scripts/player/player_anim_controller.gd`, inspired by *Elden Ring* `rig.rs` & `Scarlet`):
  - While locked onto a target (and not sprinting), character faces the target and projects movement velocity into character-local 2D coordinates driving phase-synced 8-direction footwork (`GroundUnarmed`, `GroundSword1H`, `GroundGS`: `Walk`, `Strafe45L/R`, `StrafeL/R`, `RetreatLoop`) with directional strafe speeds (`1.0x` forward, `0.88x` side, `0.78x` backpedal) and directional lock-on rolls (`Roll45L/R`, `RollBarrelL/R`, `EldenRoll`).
  - Upper-body bone-filtered layers (`Spine..Hands`) maintain weapon carry during backpedal (`HeavyIdle` / `LightIdle`), blend Guard smoothly (`0.12s`), and allow fluid walk-to-punch / flask / spell transitions without halting movement.

## Camera Framing (*Elden Ring*-Style)
- Centered resting framing (`shoulder_offset = 0.0`), `default_zoom = 3.35m` (`2.2m–5.5m` scroll zoom), steady vertical `FOV = 52°` (**zero sprint zoom/FOV distortion**), `camera_height = 1.34m` (lower neck / upper chest / shoulder line; `0.94m` crouched), initial pitch `-7°` (see [[VISUAL_STYLE]]).
- **Organic Model Sway / Soft Follow Leash**: Soft damped horizontal camera follow (`camera_follow_speed = 5.2`) bounded by a tight screen-space leash (`±0.45m` lateral, `±0.52m` depth) lets the player model naturally shift slightly left/right and forward/back inside the frame during movement, strafing, and sprinting without zooming the camera, then gently settles back on stop.
- **Dynamic Boss Camera Zoom-Out**: During Boss Fight Mode (e.g. [[Shard Golem]]), the camera pulls back proportionally to `boss_scale_ratio` (`zoom_bonus = (ratio - 1) * 0.28`, `fov_bonus = (ratio - 1) * 0.50°`, `height_bonus = (ratio - 1) * 0.04m`; for `5x` [[Shard Golem]] → `~4.47m` zoom, `54°` FOV, `1.50m` height — framing the boss's head flush near the top of the screen at melee range) and glides back cleanly once the encounter ends.

## Controller & Keyboard Bindings
| Input (Controller) | Input (KB/M) | Action | Behavior |
| :--- | :--- | :--- | :--- |
| **Left Stick** | `WASD` / Arrows | `move_*` | Proportional analog deflection (`0.12` radial deadzone), scaling `UAL/Walk_Relaxed` smoothly to stick magnitude. |
| **Right Stick** | Mouse | `camera_*` | Proportional curved analog orbit (`0.12` radial deadzone). |
| **B** | `Shift` | `sprint` | **Tap** (or stationary release): **Roll** (`EldenRoll` / directional lock-on rolls, 13 i-frames + 8 recovery, `14`-tick event-latched buffer). **Hold** (`>= 0.267s` while moving): **Sprint** (`6.0 m/s`, auto-uncrouches). **Mid-Air**: ledge grab / mantle if climbable ledge is ahead. |
| **L3** | `C` / `Ctrl` | `crouch` | Instant **Crouch** toggle anytime on ground (`1.75 m/s`). |
| **R3** | `Tab` / `MMB` | `lock_on` | Lock onto nearest alive enemy (`"enemies"` group) showing a **white circular reticle** on the enemy's **chest** (`+1.32m` humanoid / `+4.05m` [[Shard Golem]] chest core), or snap camera cleanly behind character facing. While locked on, flicking **Right Stick** (`>= 0.65` deflection with `< 0.30` reset latch & `14`-tick cooldown) or **Mouse** (`>= 140px` horizontal flick + cooldown) switches smoothly to the adjacent target without twitch-switching. |
| **A** | `Space` | `jump` | Jump (`UAL/Jump_Start` → `UAL/Jump`, `8`-tick buffer), auto-uncrouches. On ground with direction toward `1.05m–1.45m` obstacle (or **mid-air** facing climbable ledge `0.35m–1.65m`), **Vaults** (`VaultOver`) or **Climbs** (`LedgeMantle`). |
| **Y** | `E` | `interact` | Context-sensitive interact/pick up via bottom-center HUD popup (`InteractPromptUI`), auto-switching badge between `E` (KB/M) and `Y` (Controller). |
| **X** | `R` | `use_item` | Use active Quick-Belt consumable (`Crimson Vial`, `Arcane Draught`, `Lucid Shard`; plays `MeleeLib/UsePotion`). |
| **R1** | `LMB` | `main_hand_normal` | Normal attack (`14`-tick buffer with unique chain lengths per weapon class & brief post-loop cooldown). Pressing `R1` near a **parried** enemy executes a **Parry-Only Riposte Critical** (`0` Stamina). |
| **R2** | `Q` | `main_hand_power` | Power attack (`14`-tick buffer across melee weapons), OR channels active **Arcane Spell** when wielding a **Magic 1H Wand** or **Magic 2H Staff/Scepter**. |
| **L1** | `RMB` | `offhand_normal` | **When NOT Dual-Wielding**: Hold Guard (`UAL2/Sword_Block_Loop` / `Idle_Shield`; absorbs damage for **Stamina**). **When Dual-Wielding two 1H weapons**: Matched 1H class (`[PAIR]`) executes 4-hit **Paired Powerstance Combo** + mid-air `PairedJumpLight`; mismatched 1H (`[DUAL]`) executes 3-hit **Left-Hand Combo** (or casts active spell if off-hand is `Crater Wand`). |
| **L2** | `F` | `offhand_secondary` | Neutral Real-Time Parry (`UAL2/Shield_OneShot`, `8`-tick buffer; 1 parry opens normal enemies, 3 parries kneel [[Shard Golem]]). Under `Path of the Shattered Edge`, triggers **Shatter Burst** AoE (`UAL2/Shield_Dash`) instead. |
| **D-Pad Up** *(Tap / Hold)* | `1` *(Cast)* / `5` or `T` *(Cycle)* | `cast_arcane` / `cycle_spell` | Cast active Arcane spell (`Wither Bolt` [PROJ], `Crater Nova` [AREA], `Soul Lance` [CAST], `Wither Wisp` [CONJ], `Aegis of Ash` [BUFF]). Hold `D-Pad Up` or press `5`/`T` to cycle spells. |
| **D-Pad Right** | `2` / `H` | `sheathe_weapon` | **Sheathe / Unsheathe** currently equipped weapon(s) (`> medium` grade → **Back**; `<= medium` → **Left Hip**; off-hand 1H weapon → **Right Hip**). |
| **D-Pad Down** | `3` | `cycle_consumable` | Cycle Quick-Belt Consumables (`Crimson Vial` → `Arcane Draught` → `Lucid Shard`). |
| **D-Pad Left** | `4` | `cycle_relic` | Cycle Off-Hand slot across owned Relics AND owned **1H weapons (Dual Wield)** (`InventoryUI` also supports `[X]` / `[RMB]` / `[F]` to equip any owned 1H weapon into Off-Hand). |
| **Start** | `I` | `toggle_inventory` | Open / close [[Equipment & Inventory]] overlay menu. |
| **Select** | `` ` `` *(Backtick)* | *(debug)* | Toggle unified **Debug Mode** (`DebugConsole` autoload, OFF by default): displays live **FPS / 1% Low / Frame-Time Graph**, **Game Clock & Simulation Tick Counter**, **CPU / Physics / Input-to-Physics Latency**, **Engine + Combat Console Log** (press `/` for command bar, `F5` clear, `F7` toggle hitboxes, `F4` dev `-40 HP`), and gates **Enemy Hit Areas & Hitbox/Hurtbox overlays** (player/enemy/boss capsules, attack hitboxes, and [[Shard Golem]] red attack areas) strictly to Debug Mode. |
