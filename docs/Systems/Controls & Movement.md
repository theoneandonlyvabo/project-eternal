---
tags: [system, controls, movement]
---
# Controls & Movement

Third-person RPG exploration movement with analog controller support and smooth transition into [[Combat System]], running on a deterministic **30 TPS** simulation, animation (`callback_mode_process = PHYSICS`), particle (`fixed_fps = 30`), and world-event loop (see [[GAME_DESIGN]] and [[ARCHITECTURE]]).

## Physics & Movement Feel
- **Weighty Jump Gravity**: `jump_velocity = 8.4`, ascending gravity `22.0`, falling gravity `27.0` (~`1.6m` apex, `0.72s` total air time — eliminates floaty balloon feel; `LandHard` triggers only above `-14.5` drop impact).
- **Speeds**: Crouch `1.75 m/s`, Slow Walk (`Alt`) `1.8 m/s`, Default Relaxed Walk `3.2 m/s` (`UAL/Walk_Relaxed`, upright spine & loose arms matching *Endless Reference* `GBkJY86tZRE`), Sprint (`L3`/`Shift`) `6.0 m/s` (`UAL/Sprint`).
- **Roll Frame Data (30 TPS)**: **13 i-frames** starting immediately from tick `0` of roll start (`ticks 0..12`, `0.433s`) + **8 recovery frames** (`ticks 13..20`, `0.267s`) = **21 total ticks** (`0.700s`), `roll_speed = 7.4` (~`4.15m` distance), playing `MeleeLib/EldenRoll` (forward dive-hop arc into shoulder roll). Exposes `is_invincible()`, `get_roll_tick()`, `get_remaining_iframes()`, and signals `roll_started` / `roll_iframes_ended` / `roll_finished`.
- **Delayed-B Disambiguation**: Single-tap `B` waits `7` ticks (`0.233s` @ 30 TPS) before toggling crouch so double-tap `B` enters `EldenRoll` cleanly without a crouch twitch.
- **Vault & Climb Rule (30 TPS)**: Strictly requires **Jump (`A`/`Space`) + active directional input toward the destination** (`move_strength > 0.35`, `dot >= 0.65`) — pressing Jump alone without directional input always performs a standard jump. Strictly gated to destinations around **3/4 player height** (`1.05m–1.45m`, centered on `1.335m`): thin barriers trigger **`MeleeLib/VaultOver`** (`15` ticks), solid platforms trigger **`MeleeLib/LedgeMantle`** (`21` ticks); anything below or above the threshold falls back to a standard jump.
- **Multi-Frame Blending**: `0.20s` crossfade across locomotion states, `0.14s` into `EldenRoll`, `0.24s` exiting `EldenRoll` back into walk/sprint/idle.

## Camera Framing (*Elden Ring*-Style)
- Centered framing (`shoulder_offset = 0.0`), `default_zoom = 3.35m` (`2.2m–5.5m` scroll zoom), vertical `FOV = 52°` (`56°` sprint), `camera_height = 1.58m` (`1.15m` crouched), initial pitch `-7°` (see [[VISUAL_STYLE]]).

## Controller & Keyboard Bindings
| Input (Controller) | Input (KB/M) | Action | Behavior |
| :--- | :--- | :--- | :--- |
| **Left Stick** | `WASD` / Arrows | `move_*` | Proportional analog deflection (`0.12` radial deadzone), scaling `UAL/Walk_Relaxed` smoothly to stick magnitude. |
| **Right Stick** | Mouse | `camera_*` | Proportional curved analog orbit (`0.12` radial deadzone). |
| **L3** | `Shift` | `sprint` | Controller: toggle sprint while moving (auto-resets on stop). KB: hold sprint (`UAL/Sprint`). |
| **R3** | `Tab` / `MMB` | `lock_on` | Lock onto nearest enemy (`"enemies"` group), or snap camera cleanly behind character facing. |
| **B** *(1x / 2x)* | `C` / `Ctrl` | `crouch` | Single tap (after `7`-tick delay) = toggle crouch (`UAL/Crouch_Idle` & `Crouch_Fwd`); double tap (`≤ 7` ticks) = `MeleeLib/EldenRoll` (**13 i-frames + 8 recovery frames** @ 30 TPS). |
| **A** | `Space` | `jump` | Jump (`UAL/Jump_Start` → `UAL/Jump`), auto-uncrouches. When combined with directional input toward a **~3/4-player-height** (`1.05m–1.45m`) destination, **Vaults** (`VaultOver`) thin barriers or **Climbs** (`LedgeMantle`) ledges; standing jump or heights outside threshold always normal jump. |
| **Y** | `E` | `interact` | Context-sensitive interact/pick up via bottom-center HUD popup (`InteractPromptUI`), auto-switching badge between `E` (KB/M) and `Y` (Controller) with action text (e.g. `Open`, `Close`, `Pick Up`, `Kindle Soul Shrine`). |
| **X** | `R` | `use_item` | Use quick consumable (`MeleeLib/UsePotion`). |
| **R1** | `LMB` | `main_hand_normal` | Normal attack (default unarmed fist combo `UAL/Punch_Jab` → `UAL/Punch_Cross`; weapon movesets when equipped). |
| **R2** | `Q` | `main_hand_power` | Power attack (default unarmed heavy `UAL/Punch_Cross`). |
| **L1** | `RMB` | `offhand_normal` | Offhand normal / hold guard (`MeleeLib/Guarding`). |
| **L2** | `F` | `offhand_secondary` | Offhand secondary / parry (`MeleeLib/GuardParry`). |
| **D-Pad** | — | *(deferred)* | Reserved for quick-slot cycling later. |
