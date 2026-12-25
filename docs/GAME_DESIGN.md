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
  - [[Combat System]] applies the Soulslike enhancement (weapon weight, attack commitment, Guard Posture, lock-on, dodge, neutral real-time parry, 2-stage critical riposte — no stamina bar).

## Development Priority
1. Game design, world building ([[WORLD_LORE]]), and core mechanics ([[SYSTEMS]]) first.
2. Greybox / flat low-poly prototypes in Godot ([[ARCHITECTURE]]) before Blender pipelines or pixel texturing ([[VISUAL_STYLE]]).
