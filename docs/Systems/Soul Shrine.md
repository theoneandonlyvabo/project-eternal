---
tags: [system, lore, checkpoint, religion]
aliases: [Soul Shrines]
---
# Soul Shrine

Bonfire-style diegetic checkpoints scattered across [[Witherfeld]], tying respawn directly into local religion, prophecy, and [[The Time Loop]].

## Religious & Cultural Lore
- **Place of Worship**: People across [[Witherfeld]] treat Soul Shrines as sacred sites for prayer and devotion — worshipping [[Eterna|Older Eterna]] as their unseen god and saviour.
- **The *Lisan al Gaib* Prophecy (*Dune* Vibe)**: Throughout the journey, the player receives glimpses of believers who recognize or suspect [[Eterna]] is the prophesied **Chosen One and saviour** — even while fearing the coming destruction as inevitable destiny.

## Visual Design (*Hokora* Shrine)
- Miniature roadside shrine (~`1.38m` tall, roughly `3/4` of [[Eterna]]'s `1.78m` height) resting on a tapered mossy concrete pillar pedestal.
- Weathered dark-timber chamber with sloped overhanging patina roof + ridge beam, housing a central hanging lantern that emits a **breathing glowing green light** and **Minecraft-style `8×8` 4-frame pixel billboard flipbook** green soul wisps (`scenes/props/soul_shrine.tscn`, following [[VISUAL_STYLE]]).

## Rest, Death & Respawn Mechanics (30 TPS)
- **Kindle & Rest (`E` / `Y`)**: Interacting with a Soul Shrine sets it as the active respawn checkpoint, restores HP/Arcane/Stamina to full, refills shrine-bound consumables (`Crimson Vial`, `Arcane Draught`, `Fury Shard`) in [[Equipment & Inventory]], clears combat state, and resets world enemies.
- **Death & Respawn Sequence (`DeathOverlayUI`)**:
  1. Player collapses cleanly onto the ground (`MeleeLib/Die1`).
  2. Screen fades to black while **`Y O U   D I E D`** fades in across a dark crimson band.
  3. After **`YOU DIED`** fades out onto pure black, **[[Eterna|Older Eterna]]**'s narrator caption fades in — e.g., *"Now is not the time to die, arise."*
  4. Behind the black curtain, the player awakens at the **last Soul Shrine** visited (full vitals, refilled flasks, enemies reset) and the screen fades back into [[Witherfeld]].
- **Rewind Illusion**: To ordinary people across [[Witherfeld]], **nothing happened**; they have no memory of [[Eterna]] dying.
- **Aware Exceptions**: Only [[Eterna]] and select high-tier/time-attuned figures retain awareness across deaths — including **[[Orion]]**, **his subordinates**, and **[[Drael]]** — enabling reactive dialogue when the player returns.
