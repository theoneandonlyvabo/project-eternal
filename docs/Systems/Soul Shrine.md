---
tags: [system, lore, checkpoint, religion]
aliases: [Soul Shrines]
---
# Soul Shrine

Bonfire-style diegetic checkpoints scattered across [[Witherfeld]], tying respawn directly into local religion, prophecy, and [[The Time Loop]].

## Religious & Cultural Lore
- **Place of Worship**: People across [[Witherfeld]] treat Soul Shrines as sacred sites for prayer and devotion — worshipping [[Eterna|Older Eterna]] as their unseen god and saviour.
- **Persecution Under [[Lucian]]**: Communities and locations that worship Soul Shrines are **watched and raided by [[Lucian]]'s military and followers** *(faction names TBD)*, who enforce the [[Citadel of Solvar]]'s false white orthodoxy.
- **The *Lisan al Gaib* Prophecy (*Dune* Vibe)**: Throughout the journey, the player receives glimpses of believers who recognize or suspect [[Eterna]] is the prophesied **Chosen One and saviour** — even while fearing the coming destruction as inevitable destiny.

## Visual Design (*Hokora* Shrine) & Placement Discipline
- Miniature roadside shrine (~`1.38m` tall, roughly `3/4` of [[Eterna]]'s `1.78m` height) resting on a tapered mossy concrete pillar pedestal.
- Weathered dark-timber chamber with sloped overhanging patina roof + ridge beam, housing a central hanging lantern that emits a **breathing glowing green light** and **Minecraft-style `8×8` 4-frame pixel billboard flipbook** green soul wisps (`scenes/props/soul_shrine.tscn`, following [[VISUAL_STYLE]]).
- **Intentional POI Placement Rule**: Never place Soul Shrines randomly or awkwardly in empty mid-road spots. Every Soul Shrine must anchor a natural **Point of Interest (POI) and meaningful checkpoint** — e.g., an awakening/threshold landmark, an abandoned village churchyard or hub cottage, or **directly outside a Boss Fog Gate** before a major boss fight.

## Unlit by Default → Kindle First, Rest Second (30 TPS)
- **Dead / Unlit Default State**: Every [[Soul Shrine]] across [[Witherfeld]] starts **extinguished and dark by default** (no emerald lantern glow, no `PsxLightShaft`, no wisp particles, no beacon plume until kindled).
- **1st Interact — Imbue / Kindle Soul Shrine (Free Energy Ignition)**: Interacting with an unlit shrine plays [[Eterna]]'s shrine-interact channeling animation (free — no HP/Arcane cost), displays **`SHRINE IMBUED`** as the shrine ignites with an emerald burst, lights its permanent breathing lantern & wisps, and registers the active respawn checkpoint (`WorldStateBank` persisted). On [[Wakeshore]], **Central Wakeshore Village (`Village D`) holds the player's very first [[Soul Shrine]]** (no shrines in Spawn Cave or Lakeside); imbuing it **cuts directly into dialogue with [[The Island Keeper|Old Man Halvard]]**, shocked because only a pure soul untouched by corruption or ego can imbue a dead shrine.
- **2nd+ Interact — Rest Ritual (Emerald-Green Fog Veil, `E` / `Y`)**: Interacting with an **already kindled** Soul Shrine performs the *Dark Souls*-style atmospheric rest transition (`42` ticks @ 30 TPS):
  1. **Sit & Fog Engulf (`ticks 0..16`)**: HUD hides while [[Eterna]] sits down before the shrine (`UAL/Sitting_Enter` → `UAL/Sitting_Idle`). A PSX-dithered **emerald-green swirling fog** (`SoulShrineUI` `GreenFogOverlay` + temporary 3D `WorldEnvironment` emerald fog) rolls in from the screen edges until the entire world disappears completely into green mist (`fog_intensity = 1.0`).
  2. **Hidden World Reset (`ticks 16..28`)**: Behind the opaque green fog veil, the shrine is set as the active respawn checkpoint, HP/Stamina/Arcane restore to full, shrine-bound consumables (`Crimson Vial`, `Arcane Draught`, `Lucid Shard`) refill in [[Equipment & Inventory]], combat state clears, and world enemies reset silently.
  3. **Fog Clears (`ticks 28..42`)**: Once [[Eterna]] is seated, the emerald fog dissipates (`fog_intensity → 0.0`), the HUD returns, and the left-side **Soul Shrine Hub Menu** opens while keeping the seated character and shrine visible in frame.
- **Soul Shrine Hub Menu (`SoulShrineUI`)**:
  - **Level Up ([[Withershards]])**: Opens the ascension sub-panel to spend [[Withershards]] (and **`Beating Heart`** for Core Skills) on [[Core Stats]] (`Attack`, `Defense`, `Arcane`) and their intersecting Skill Trees.
  - **Fast Travel (Shrine-to-Shrine — *Dark Souls 3* Waypoint List)**: Warp exclusively between discovered [[Soul Shrine|Soul Shrines]] selected from a **text/waypoint list** (grouped by region/name — **no full interactive overworld map**), reinforcing organic exploration and spatial memory across [[Witherfeld]] (see [[GAME_DESIGN]]).
    - *Lore Basis ("King Crimson" Time-Skip)*: [[Eterna]] physically still travels on foot between shrines; however, by linking to the Soul Shrine and perceiving the **future of the destination** via [[Withershards]], [[Eterna]] skips the intervening act of walking and arrives directly at the outcome.
  - **Walk a Path ([[Path System]])**: Opens the Path communion sub-panel to swear or switch between active Paths directly at the shrine *(hidden on [[Wakeshore]]; unlocks only after leaving the starting island)*.
  - **Open Inventory ([[Equipment & Inventory]])**: Opens `InventoryUI` while remaining seated at the shrine; closing `InventoryUI` returns straight back to the Soul Shrine Hub.
  - **Resume (`Resume` / `Esc` / `B`)**: Closes the Hub menu and plays the full **stand-up animation (`UAL/Sitting_Exit`, `28` ticks)** before returning movement control.
- **Death & Respawn Sequence (`DeathOverlayUI`)**:
  1. Player collapses cleanly onto the ground (`MeleeLib/Die1`).
  2. Screen fades to black while **`Y O U   D I E D`** fades in across a dark crimson band.
  3. After **`YOU DIED`** fades out onto pure black, **[[Eterna|Older Eterna]]**'s unattributed narrator caption fades in (pure text only, never labeled with a speaker name) — e.g., *"Now is not the time to die, arise."*
  4. Behind the black curtain, the player awakens at the **last Soul Shrine** visited (full vitals, refilled flasks, enemies reset) and the screen **fades in from full black with the centered Area Title Banner** (e.g., `WAKESHORE`, *Elden Ring* / *Dark Souls* style) — the same black fade-in + centered location title effect plays on initial spawn, awakening, and entering major areas.
- **Rewind Illusion**: To ordinary people across [[Witherfeld]], **nothing happened**; they have no memory of [[Eterna]] dying.
- **Aware Exceptions**: Only [[Eterna]] and select high-tier/time-attuned figures retain awareness across deaths — including **[[Orion]]**, **his subordinates**, and **[[Drael]]** — enabling reactive dialogue when the player returns.
