---
tags: [moc, design]
---
# GAME_DESIGN

## Core Identity
- **Genre**: Third-person 3D Open-World Action RPG with [[Combat System|Soulslike combat enhancement]].
- **Explicit exclusions**: NOT 2D top-down, NOT turn-based (legacy Java draft mechanics retired), NOT a boss-rush game.

## The Grand Idea & Core Experience
- **Primary Experience ("Escape from Reality")**: Living inside [[Witherfeld]] as a character the player builds themselves. NPCs (such as [[Claude]]) feel human and relatable rather than mechanical game props.
- **Why Players Play**: A living world paired with free exploration, deep character building ([[Core Stats]], [[Equipment & Inventory]], [[Path System]]), engaging [[Combat System]], skill progression, and memorable encounters ([[Lucian]], [[Drael]], [[Orion]], [[Eterna|Older Eterna]]).
- **Pacing & Tone — The Middle Ground**:
  - Not relentless high-intensity punishment (pure Souls), and not overly text/dialogue-heavy (*Disco Elysium*).
  - Targets the *Skyrim* / *Elden Ring* sweet spot: constantly engaging exploration, atmosphere, and agency.
- **Where the Fun Lives**:
  - **Build freedom, accessibility, and flexibility**: Wide variety of weapons, skills, and builds (*Baldur's Gate 3*, *Divinity: Original Sin 2*, *Fallout: New Vegas*, *Elden Ring*) inside a unique world ([[Witherfeld]]).
- **Target Audience & Ethos**:
  - Players who love *Skyrim*, *Elden Ring*, *The Witcher 3*, and *Cyberpunk 2077* for their immersive world mood and freedom.
  - Passion-driven indie RPG bridging high-engagement exploration/combat with a deeply lived-in RPG world.

## Reference Pillars
- **Protagonist Philosophy (*Fallout: New Vegas*)**: [[Eterna]] starts as an ordinary person whose build and social identity are forged through the [[Faction System]] (favor-driven gear, skills, and world perks — without branching the main plot) and the [[Path System]].
- **Movement vs. Combat Split**:
  - Exploration movement feels relaxed and fluid like a third-person RPG (implemented in [[ARCHITECTURE]]).
  - [[Combat System]] applies the Soulslike enhancement (weapon weight, attack commitment, comfortable Stamina + Guard Posture, lock-on, dodge, neutral real-time parry, parry-only 2-stage critical riposte).
- **Native Exploration Over Map Hand-Holding (*Dark Souls 3* Waypoint Model)**: Genuine spatial exploration is a core pillar — players learn and memorize [[Witherfeld]]'s geography organically instead of opening an icon-stuffed world map to follow markers. Fast travel uses a *Dark Souls 3*-style [[Soul Shrine]] waypoint name list rather than a full interactive map.
- **Area Arrival / Spawn / Respawn Title Card (*Elden Ring* / *Dark Souls* Style)**: Spawning, awakening, respawning at a [[Soul Shrine]], or entering a major area fades in from full black while displaying the location name prominently centered on screen (e.g. `WAKESHORE`).

## Level Design Rule — Active Playspace Clarity vs. Peripheral Clutter
- **Player-Dedicated Active Areas (Clear, Comfortable, Uncluttered)**: Wherever the player is intended to actively traverse, fight, dodge, platform, or interact — main roads, combat rings, boss arenas, stairways, doorways, [[Soul Shrine]] aprons, and NPC hubs — keep the footing and sightlines **clean, readable, and unobstructed** (clear stone/dirt/flagstone paths, zero tall grass or prop snags obscuring footwork or enemy telegraphs).
- **Non-Primary / Peripheral Areas (Densely Cluttered & Framed)**: Areas that are NOT primary player movement lanes — roadside verges, cliff ledges, ruin perimeters, courtyard margins, and outer wilderness — should be **intentionally cluttered** with dense `16×16` tall swaying grass fields, rocks/boulders, bushes, fallen logs, ruins debris, and drifting mist cards. This creates natural environmental guidance without invisible walls while making [[Witherfeld]] feel lush and overgrown at its edges (see [[VISUAL_STYLE]]).
- **Dungeon Topology & Vibe**: All enclosed dungeons across [[Witherfeld]] follow [[Dungeon Design]] — *Skyrim*-style hushed ancient subterranean mood, *Bleak Falls Barrow* pacing, Jaquaysed non-linear loops, masonry-to-cavern transitions, readable traps/secrets, and 3D overpass/underpass verticality.

## Development Priority
1. Game design, world building ([[WORLD_LORE]]), and core mechanics ([[SYSTEMS]]) first.
2. Greybox / flat low-poly prototypes in Godot ([[ARCHITECTURE]]) before Blender pipelines or pixel texturing ([[VISUAL_STYLE]]).
