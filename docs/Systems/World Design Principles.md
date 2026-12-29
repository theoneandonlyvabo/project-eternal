---
tags: [system, world-design, visual-style]
---
# World Design Principles

Locked world-building, spatial layout, retro atmosphere, and level-architecture guidelines governing [[Wakeshore]] and all subsequent regions of [[Witherfeld]]. Synthesized from *Coding Quests* open-world terrain engineering, *God's Tears Devlog 00* scalable RPG tooling, and *Legend 64* N64/PS1 retro environment design.

## Locked Structural Decisions
1. **Static Sea Level (No Dynamic Tide)**: Ocean water remains fixed at `y = 0.0` across [[Wakeshore]] so Chapter 1 pacing stays tight with zero time-gating or waiting for tides. Deep ocean/fjord water (`y < -0.65m`) causes instant death.
2. **Hybrid Seamless Overworld + Non-Euclidean Dungeon Transitions**:
   - **Overworld Settlement Interiors (100% Seamless)**: All thatched village houses, barns, and the Hidden Abandoned Church on [[Wakeshore]] are physically enterable without fade cuts.
   - **Subterranean Dungeons & Ritual Thresholds (Fade / Camera-Cut Transitions)**: Major underground complexes like the **Catacombs** beneath Hilltop Abbey (and optionally the Awakening Shrine) use brief fade-to-black / door camera cuts so underground architecture can be vast, labyrinthine, and pitch-black without colliding with outer island terrain.
3. **100% Manual Souls-Like Camera**: Camera pitch and framing stay strictly under player control (no automatic slope-tilt or cliff-edge auto-panning), aligned with [[Controls & Movement]] and [[Combat System]].

## Terrain, Water & Natural Landscape Rules
- **Playable Multi-Tier Plateaus + Craggy Cliff Rims**: Prioritize flat-to-gently-rolling playable plateaus (`~60%+` of land area) linked by meandering, asymmetric S-curved footpaths and staggered Y-forks — never ruler-straight roads, never symmetric `+` crossroads, and never uniform slope-only hills.
- **Concave U-Shaped Water Containment**: Every river, fjord, bay, and cove must sit inside a genuine concave U-shaped land profile (`3.2m–3.8m` riverbeds carved below flanking dry banks along matched Catmull-Rom splines) so water meshes stay strictly contained beneath both banks with zero floating edges or spillover.
- **3-Scale Untamed Texture Blending**: Break up layer seams using multi-scale PSX-snapped noise so wild grass reclaims neglected road edges, bare loam/stone pokes organically through meadows, and steep cliffs use crisp single-axis projection (zero muddy triplanar ghosting).
- **Dressed Cliffs & Coastal Silhouettes**: Never leave sheer cliffs flat or empty — embed jagged modular `CliffFaceButtresses`, cluster fallen angular `CliffBaseTalus` boulders at cliff feet and shores, and frame key bays/fjords with monumental `CoastalSeaArch` silhouettes.
- **Rule-Based Multi-Species Forests & Star Canopies**: Space trees via grid light-competition cells with soft probabilistic forest-edge thinning, 3-tier LODs (`3D -> Simple 3D -> 2D Crossed Billboard`), and **angular *Deku Tree*-style star-shaped foliage canopies** (avoiding smooth spherical tree blobs).

## Retro PSX/N64 Atmosphere & Zero-Dynamic-Shadow Tricks
*(Aligned with [[VISUAL_STYLE]] Pure PSX constraints — `SHADING_MODE_PER_VERTEX`, `shadow_enabled = false`, `TEXTURE_FILTER_NEAREST`.)*
- **Squashed Rotating Storm Skybox + Camera-Facing PSX Lightning Planes**: Compress storm cloud projection vertically and swirl layers slowly so looming storm-cloud tops and eerie breaks dominate the skyline, paired with horizon-hopping camera-facing jagged emerald lightning bolt planes (`StormLightningBolt`) and sky/sun material flashes (zero expensive dynamic point lights).
- **Vertex-Paint Fog & Cave-Throat Darkening**: Bake dark vertex colors (`COLOR.b`) directly into cave mouths (**Sea Cave Cove**), deep fjord recesses, and unlit Catacomb corridors to swallow depths in shadow, and invert vertex brightness at doorways leading back outside to pull the player's eye naturally toward daylight.
- **Vertex-Painted Lantern Masks & Flattened Shadow Meshes**: Fake localized glow for **`Conjure Light`**, **`Wither Lantern`**, [[Soul Shrine]] flames, and interior hearths via vertex-color/alpha-mask flicker rather than real-time shadows; cast dramatic retro interior shadows with flattened dark shadow geometry underneath key props and altars.
- **Regional Color Contrast & High-Contrast Critical Accents**: Keep pastoral ruins drab, weathered, and desaturated (olive-khaki, slate, peat-umber) so cursed shrines, emerald [[Withershards]] chains, and warm lanterns cut cleanly through the gloom as natural beacons.

## Spatial Composition, Dungeons & Quest Integration
- **The 30-Second World Density Rule (No Dead Stretches)**: Walking across any navigable road or playable open-world area for **30 seconds without encountering an authored prop, micro-vignette, landmark, or POI is a world-building failure** and must be filled. Calibrated to [[Controls & Movement]] (`walk_speed = 3.2 m/s` → `30s = 96m`; `sprint_speed = 6.0 m/s` → `180m`):
  - **Primary Roads & Trails**: Maximum gap between consecutive authored beats (signposts, waystones, abandoned carts, cold campfires, guard barricades, ruins, bridges, or POIs) **`<= 85m`** (`<= 26.5s` walk; target `60–75m`), placed cleanly off the trail shoulder so dirt paths stay unobstructed.
  - **Navigable Wilderness Plateaus (`slope <= 25°`, `y >= 2.5m`)**: Maximum distance from any playable point to the nearest authored prop, discovery vignette, landmark, or POI **`<= 96m`** (`<= 30s` walk). Keep vignettes small, weathered, and sparse (cold hunter campfires, waystone cairns, broken pillar stumps, forgotten supply caches, lone woodcutter cabins) so regions preserve their **70% untamed wilderness** feel without ever feeling empty.
  - **Automated Verification**: Every open-world scene test suite (e.g. `tests/test_wakeshore_world.gd`) MUST run a headless **30-Second Dead-Zone Audit** sampling all roads and playable terrain cells and fail if any dead zone exceeds these bounds.
- **One Looming Landmark per Zone (*Clock Tower* Rule)**: Anchor every island/district around one unmistakable elevated silhouette (**Hilltop Abbey** on [[Wakeshore]]) visible from spawn and low valleys for native orientation without a GPS minimap.
- **Anti-Clutter Focus & Standardized Blockout Scale**: Establish a single standardized door/player scale early, lock full inter-room connectivity in greybox before polishing any single room, and prune decorative clutter that steals focus from a district's single focal icon.
- **Functional Lower Ecology → Surreal Depths**: Ground surface settlements in believable daily-life circulation (gardens, barns, workshops, excavation lifts) before descending into oppressive subterranean ruins.
- **Interconnected Loops, Cross-Sightlines & Hidden Back-Routes**: Preview locked balconies, upper walkways, and interior chambers early; wire loops with vertical `ShortcutDropLadder` drops, `WorldStateObject` one-way gates, and narrow cliffside service/smuggler ledges beneath overhangs.
- **Threshold Corridors, Light Shafts & Hero Scale Unease**: Insert short tension-building corridors before major reveals/boss gates (never open main doors straight onto a boss), break monotonous stone halls with ceiling skylights/light shafts, and keep ritual chambers structurally restrained so 1–2 slightly oversized (`1.5×–2×`) hero props create subtle psychological dread.
- **Handcrafted Dungeons Over Radial Proc-Gen**: Always handcraft [[Dungeon Design]] layouts (with optional socketed props/traps and orientation-marked floor modules) so corridors never self-collide on turns.
- **Spatial Quest Signposting & Safe Inspection**: Tie NPC hints directly to visible nearby anchors backed by `WorldStateBank`, pause nearby enemies during lore-note/door transitions, and gate lock-on & enemy hurtboxes behind wall/pillar Line-of-Sight (LOS) checks.

## Related Notes
- [[Wakeshore]] · [[VISUAL_STYLE]] · [[Dungeon Design]] · [[World Progression]] · [[Core Gameplay Loop]] · [[Soul Shrine]]
