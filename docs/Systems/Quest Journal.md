---
tags: [system, rpg, quest]
---
# Quest Journal & Quest Architecture

Event-driven quest architecture and diegetic objective design supporting [[Core Gameplay Loop]], [[Dialogue System]], [[Faction System]], and [[The Time Loop]] (currently prototyped in `scripts/systems/quest_system.gd`).

## Foundational Quest Architecture (Ref: Legend 64 *"Where do Quests ACTUALLY live in games?"* `ixqtlx-IGwE` & Timothy Cain)
Before scaling quests beyond [[Wakeshore]] into [[Hearthshore]] and mainland [[Witherfeld]], every quest must follow a clean separation between **persistent state data** and **active level execution** — avoiding the two classic RPG traps:

### Anti-Patterns to Avoid
1. **Never embed quest logic inside an NPC**: If the NPC is unloaded in another region, leaves on a schedule, or is slain by [[Eterna]] (every NPC in [[Witherfeld]] is killable — see [[Combat System]]), the quest breaks or stalls.
2. **Never hardcode per-quest variables onto `Player`**: Adding bespoke flags/timestamps per NPC, door, or choice directly on `Player` explodes into unmaintainable spaghetti as content scales.

### Target 3-Layer Architecture (`QuestStateBank` + `QuestController` + `QuestStage`)
1. **Persistent State Bank (*Majora's Mask* "Rupee Bank" Principle)**:
   - Scene actors (NPCs, doors, chests, waypoints) are **never** carried across map loads, and inactive regions never tick in the background.
   - Instead, a lightweight persistent `QuestSystem` ("the bank") stores **only serializable quest & stage state data** (`quest_id`, active stage index, per-stage `status`, timestamps, branch flags, dead-NPC fallbacks).
   - Whenever a region loads, `QuestSystem` spawns only the relevant **active quest controller node(s)** into that map and rehydrates them from the saved data — letting quests progress cleanly across region transitions.
2. **Per-Quest Controller Node (`QuestBase` → Child Quest Script)**:
   - A generic `QuestBase` class implements shared stage advancement, dialogue/world hooks, failure/fallback resolution, and reward payout.
   - Each quest inherits `QuestBase` as a physical node spawned inside the active level to orchestrate that map's specific NPCs, doors, chests, triggers, and cutscenes only while needed.
3. **Runtime-Constructed `QuestStage` Objects (Stages, Not Just Checklists)**:
   - Think of quest entries as **world-event stages / beats** (e.g., *NPC patrolling → NPC walks to locked door → Waiting for player key → NPCs converse behind door → Reward handed over*), NOT merely UI checkboxes.
   - Each quest constructs generic `QuestStage` instances at runtime with uniform fields (`stage_id`, `state`, `start_time`, `completion_time`, `outcome_flag`) so adding a 10-stage quest requires **zero new global variables**.
   - **Sentinel Completion Rule**: Time-driven stages (e.g., an NPC walking a path or holding a meeting) can compute `completion_time` deterministically in the future; player-gated stages use a sentinel (`completion_time = -1.0`) so they wait indefinitely for player action without auto-completing.

## World-First Quest Design Principles
- **Diegetic Discovery Over Checklist Hand-Holding**: Quests live primarily in [[Dialogue System|NPC conversations]], spatial landmarks, stone tablets, and physical world state — not glowing Ubisoft checklists. Keep `PlayerHUD` strictly to a minimal, unobtrusive whisper so players intuit goals by listening and observing (see [[GAME_DESIGN]]).
- **Out-of-Order & Sequence-Break Reactivity**: Always handle players acting *before* the "expected" trigger:
  - Unlocking a door or looting a key chest before talking to the quest NPC triggers reactive dialogue (e.g., NPC notices the door is already open).
  - Meeting a downstream NPC early respects world logic (they withhold or alter their response until prerequisite world conditions are met).
- **Real Failure, Alternate Branches & Killable-NPC Resilience**:
  - Refusing to help, withholding a key, missing a window, or **slaying a quest NPC** must cleanly transition the quest into a coherent failed or alternate state (never an infinite softlock).
  - Main progression keys/spells must always have a physical corpse/world fallback (e.g., slaying [[The Island Keeper]] before learning `Conjure Light` drops `Scroll of Conjure Light` on his corpse — see [[Equipment & Inventory]]).
- **Deterministic Time & Schedule Compatibility ([[The Time Loop]] Synergy)**:
  - For scheduled NPC routines (patrol loops, time-windowed meetings, departures), drive positions & stage availability from a deterministic world clock (`state = f(world_time)`), with dynamic start-point bridging between paths and collision-aware departure delays. This makes [[Soul Shrine]] rests, loop resets, and future time-manipulation mechanics behave cleanly without desyncing quests.

## Current Prototype Implementation (`scripts/systems/quest_system.gd`)
- **Non-Intrusive HUD Whisper (`PlayerHUD`)**: Displays only the single currently tracked quest title and active objective progress beneath the Top-Right zone label; auto-advances on completion.
- **Dedicated Journal Page (`InventoryUI` — `J` or `R2` from Inventory)**: Left-edge scrollable list organized into **`Main Quest`**, **`Side Quest`**, and **`Completed`** sections (plus discovered chronicles & regional [[Faction System]] standings below), paired with a full-height **`Mission Detail`** right panel displaying quest narrative, itemized objectives, rewards, and a `Track Quest` toggle.
- **Current Event Hooks (`player.gd`)**: Progresses on hostile defeats (`on_enemy_defeated`), boss kills (`on_boss_defeated`), [[Dialogue System]] conversations (`on_npc_talked`), and [[Soul Shrine]] rests (`on_shrine_rested`).
- **Rewards**: Grants [[Withershards]], Coins, and additive regional [[Faction System]] Favor (e.g., *Trial of the Proving Grounds* → [[Hearthshore]], *Communion of Ash* → [[Wyrmreach]], *The Shattered Colossus* → [[Greymore]]).
- **Chapter 1 [[Wakeshore]] Diegetic Quest Integration (`load_wakeshore_chapter1_quests()` + `on_world_event()` + `on_lore_note_read()`)**: On entering `wakeshore.tscn` (`landscape_only = false`), `QuestSystem` automatically replaces the Sandbox Gym placeholder quests with Chapter 1's minimal diegetic arc (`Beyond the Withered Isle` tracking [[The Island Keeper]] → `Conjure Light` practice → [[Shard Golem]] → Great Bridge Seal → Storm Handover with full sequence-break resilience, plus optional `The Sunken Chapel` and `Echoes of Wakeshore` ledger quests).
- **Next Upgrade Path (Pre-[[Hearthshore]])**: Evolve `QuestSystem` into the 3-layer `QuestStateBank` + `QuestBase` level-controller + runtime `QuestStage` architecture above so multi-NPC, multi-region, and fail-branching mainland quests scale cleanly.
