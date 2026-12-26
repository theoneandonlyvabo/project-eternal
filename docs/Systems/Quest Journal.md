---
tags: [system, rpg, quest]
---
# Quest Journal

Lightweight, event-driven quest & objective tracker supporting [[Core Gameplay Loop]] and [[Faction System]] (`scripts/systems/quest_system.gd`).

## Structure
- **Non-Intrusive HUD Whisper (`PlayerHUD`)**: Displays only the single currently tracked quest title and active objective progress cleanly beneath the Top-Right zone label; automatically advances to the next active quest upon completion.
- **Integrated Journal Tab (`InventoryUI` — `J` or `I` → `QUESTS & FACTIONS`)**: Lists all Active & Completed Quests (click / `A` to pin onto the HUD) alongside all 4 regional [[Faction System]] standings, favor counts, and active perks.
- **Event Hooks (`player.gd`)**: Progresses automatically on hostile enemy defeats (`on_enemy_defeated`), boss kills (`on_boss_defeated`), [[Dialogue System]] story conversations (`on_npc_talked`), and [[Soul Shrine]] rests (`on_shrine_rested`).
- **Rewards**: Completing a quest grants [[Withershards]], Coins, and additive regional [[Faction System]] Favor (e.g. *Trial of the Proving Grounds* → [[Hearthshore]], *Communion of Ash* → [[Dreadcoast]], *The Shattered Colossus* → [[Greymore]]).
