---
tags: [character, boss]
---
# Shard Golem

The first major boss encountered in **ETERNAFALL** — a colossal amalgam of craggy basalt boulders fused around a glowing green heart of raw [[Withershards]] (see [[Combat System]] and [[ARCHITECTURE]]).

## Lore & Story Role
- Guards the final chamber of the [[Wakeshore]] catacomb/experiment dungeon (node `6` in [[World Progression]]).
- **Origin (Failed Villager Experiments)**: Born from the [[Wakeshore]] villagers' reckless, unguarded experiments on fallen [[Withershards]] fragments inside their dug-out catacombs — stone masonry and excavated rock fusing around their concentrated shard core after the settlement collapsed.
- **Chapter 1 Twist**: [[The Island Keeper]] (who refused to touch [[Withershards]] or enter the cursed catacombs) sends [[Eterna]] into the dungeon to retrieve the glowing green stone last seen in the final chamber to unseal the mainland bridge gate — only for the stone to reveal itself as the **living [[Withershards]] heart** animating this stone colossus.
- Exemplifies the rule of [[Witherfeld]]'s anomalous monsters: unnatural creatures are powered by [[Withershards]], and slaying them lets [[Eterna]] claim their essence to imbue into their spirit.
- Defeating it yields the **Golem Heart** required to unseal the mainland bridge to [[Hearthshore]].

## Visual Identity & Scale
- **Silhouette**: Towering `~5x` player bulk (`~6.4m` hunched stone body, `~7.2m` including dorsal crystal spires) built from layered low-poly dark basalt slabs, overhanging knuckle-dragging boulder gauntlets, heavy three-toed legs, recessed stone brow with glowing magenta-violet eyes, and jagged luminous [[Withershards]] erupting along its chest cavity, shoulders, forearms, and knees (see [[VISUAL_STYLE]]).
- **Toughness, Poise & Multi-Parry Stance Break**: `1000 HP`, `650 kg` total mass (`520 kg` stone body + `130 kg` crystal core — immovable against player pushback), `140` Max Poise, and **`parries_to_break = 3`**. Parrying Shard Golem once or twice cracks its stance with brief recoil; landing a **3rd clean Parry** OR depleting its `140` Poise forces the colossus to **kneel (`riposte_open`, `3.5s`)**, exposing a glowing golden chest core for a devastating **`R1` Boss Riposte Critical** (see [[Combat System]]).

## Boss Fight Mode
- Approaching the Shard Golem's arena (`<= 17.5m`) or striking it awakens the construct and enters **Boss Fight Mode**:
  - Locks the player into **In Combat** and opens the minimalist *Elden Ring*-style **Bottom-Center Boss Health Bar** (`Shard Golem` shadowed title on top-left, cumulative damage tally on top-right, sleek 11px deep-crimson bar with golden damage trail and tarnished-iron border).
  - **Proportional Boss Camera Zoom-Out**: Camera pulls back just enough to frame the boss's head flush near the top edge of the viewport based on `boss_scale_ratio` (`5.0x` → `+1.12m` zoom to `~4.47m`, `+2.0°` FOV to `54°`, `+0.16m` anchor height, placing Shard Golem's head at `~6–8%` from top of screen at melee range) and glides back cleanly on defeat or [[Soul Shrine]] reset. Lock-on targets Shard Golem's **chest Withershard core** (`y = +4.05m`).
- **Rewards**: Defeating Shard Golem awards `500` [[Withershards]] and `150` Coins.

## Moveset (4 Slow, Heavy Area Attacks @ 30 TPS)
1. **Jab** *(Default Forward Attack)*: Pulls right boulder fist back, then drives straight forward (`6.2m` reach, `3.5m` lane, `24` dmg).
2. **Ground Smash** *(Delayed Cone AoE)*: Holds both colossal fists high overhead (`42`-tick delayed windup), then slams the earth for a `10.6m`, `±36°` forward cone shockwave (`36` dmg).
3. **Spin** *(Mid-to-Upper Body Sweep)*: Coils and sweeps both outstretched boulder arms `420°` around (`6.5m` radius, `28` dmg). Hits **only middle-to-upper body height (`y = 1.48m..5.30m`)** — standing players (`1.78m`) get smashed, while **crouching (`L3`/`C`, `1.24m`) ducks cleanly underneath** (see [[Controls & Movement]]).
4. **Jump Smash** *(Forward Leap + Landing AoE)*: Coils low, locks onto the player's position, leaps in a high `4.8m` parabolic arc, and crashes down for a `5.2m` radial shockwave (`40` dmg).
