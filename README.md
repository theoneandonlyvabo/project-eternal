<div align="center">

# ETERNAFALL

**A Third-Person Low-Poly PSX Open-World Action RPG**

*A lived-in, otherworldly medieval RPG with Soulslike combat enhancement — built under strict PSX visual constraints, where exploration is unbound and the world's lore earns its weight.*

[![Godot](https://img.shields.io/badge/Godot-4.8-478CBF?logo=godotengine&logoColor=white)](https://godotengine.org/)
[![GDScript](https://img.shields.io/badge/Language-GDScript-355570?logo=godotengine&logoColor=white)](https://docs.godotengine.org/)
[![Renderer](https://img.shields.io/badge/Renderer-GL%20Compatibility-2E7D32)]()
[![Physics](https://img.shields.io/badge/Physics-Jolt-D84315)]()
[![Style](https://img.shields.io/badge/Visual-Low%20Poly%20%7C%20PSX-6A1B9A)]()
[![Status](https://img.shields.io/badge/Status-Active%20Development-yellow)]()

</div>

---

## 🌑 About

Games have been the constant. Long before the code, before the design theory, before knowing what a game loop was — the love was already there.

**ETERNAFALL** evolved across iterations. The earliest attempt tried to chase a heavy 3D pipeline too early and stalled on assets instead of gameplay. The next chapter (`Master` branch) went back to pure Java with zero engine — building a custom loop, renderer, collision, inventory, and dialogue system from scratch to prove the craft and systems thinking.

Now on **`main`**, those foundations move into **Godot 4.8** as a **third-person 3D open-world Action RPG** built with deliberate restraint: **strict low-poly PSX visual constraints**, greybox-first iteration, and a focus on making an indie RPG world that feels genuinely inhabited and alive.

---

## 🌍 What Remains of Witherfeld

> Witherfeld is what remains after godhood stopped being rhetorical. The Crater didn't end anything — it redistributed. Power scattered into shards, and everything that breathes has been reaching for them ever since.
>
> Beyond the storm-lashed shores of **Wakeshore**, **Hearthshore** still smells like a beginning — populated, trading, trying to live. To the north, **Greymore**'s iron authority clashes endlessly against the ancient mountain sorcerers of **Wyrmreach**. At the center rises the spotless white silence of the **Citadel of Solvar**, hiding the lone passage to **Oathspire**. Everywhere in between, common folk kneel before **Soul Shrines** in quiet prayer, whispering of a figure bound to destiny.
>
> *As long as all things persist, humanity will remain.*

---

## 🎮 Design Pillars & Influences

| Reference | What It Contributes |
| :--- | :--- |
| **The Witcher 3 · Skyrim · Fallout: New Vegas** | A lived-in world with relatable NPCs, organic exploration, and a protagonist whose identity is forged through faction favors and builds. |
| **Elden Ring** | Unbound open-world discovery, build flexibility, and memorable encounters — without turning the entire game into a boss rush. |
| **Studio Ghibli (*Howl's Moving Castle*, *Spirited Away*)** | A surreal, magical, distinctly *not-on-Earth* atmosphere layered over dark medieval roots. |
| **Soulslike Combat** | Applied strictly as a **combat enhancement** — deliberate commitment, stamina economy, lock-on, dodge, and neutral real-time parry layered on top of fluid third-person RPG movement. |
| **ULTRAKILL** | Strict low-poly PSX constraints and high-contrast visual readability for combat cues. |

---

## ⚔️ Core Systems

- **Movement vs. Combat Split** — Relaxed, natural third-person RPG exploration movement (`Alt` walk / jog / `Shift` sprint / scroll-zoom shoulder camera) paired with weighty, timing-driven Soulslike combat.
- **4 Tight Core Stats** — `Vitality` (HP & healing), `Endurance` (Defense, Poise, Stamina, Carry Weight), `Strength` (all physical weapon damage), and `Magicka` (Magicka pool, regen & sorcery). Parry remains a neutral, skill-based mechanic; weapon speed lives on weapon types, not stats.
- **Build Variety** — 6 equipment slots (`Head`, `Chest`, `Legs` with set bonuses, `MainHand` Armament across 6 weapon classes, `OffHand` Relic, `Accessory`) combined with the **Path System** and **Faction Favor** rewards (region-specific gear, skills, and world perks without artificial negative lockouts).
- **Dual Economy** — **Withershards** harvested from the dead for power progression, alongside mundane **Coin** for merchants and trade.
- **Soul Shrines** — Lore-integrated checkpoints across Witherfeld tied into local faith, prophecy, and respawn.

---

## 🎨 Visual Constraints (`constraint · low poly · psx style`)

- **Engine & Renderer**: Godot 4.8 on **GL Compatibility** (`gl_compatibility`) + **Jolt Physics** — no Forward+-only dependency bloat.
- **Retro PSX Pipeline (Post-Greybox)**: Downscaled 16:9 3D viewport (`Nearest` filter, anti-aliasing off, crisp native UI), 15-bit color quantization + `4×4` Bayer dithering, `vertex_lighting`, and `64×64`–`128×128` nearest-neighbor textures.
- **Workflow Rule**: Greybox and flat low-poly first while proving core mechanics, combat, and world layout; Blender pipelines and pixel texturing come only after gameplay holds up.

---

## 🗂️ Repository Structure

```text
.
├── assets/                # snake_case models, animations, fonts, shaders, PSX textures, UI art
├── docs/                  # Obsidian Knowledge Vault (design, lore, regions, systems, visual spec)
├── resources/             # Shared Godot resources (eternafall_theme.tres)
├── scenes/
│   ├── entities/          # Bosses, enemies, and NPC scenes (bosses/, enemies/, npcs/)
│   ├── levels/            # Playable & dev levels (wakeshore.tscn, sandbox_gym.tscn)
│   ├── modular/           # Reusable @tool level-building prefabs (architecture, doors, interactables)
│   ├── player/            # Playable Eterna humanoid & third-person RPG camera rig
│   ├── props/             # World props (soul_shrine, timber_cottage, bench, lamp_post)
│   └── ui/                # PS1 HUD, inventory, dialogue, interact prompt, death overlay
├── scripts/               # GDScript modules mirroring scenes/ + systems/, weapons/, vfx/, debug/
└── project.godot          # Godot 4.8 project configuration
```

### Branches
- **`main`** *(Default)* — Current **Godot 4.8 3D** Action RPG reboot + Obsidian design vault (`docs/`).
- **`Master`** — Previous pure-Java 2D top-down RPG prototype (`v0.3.7`, zero dependencies).
- **`Legacy`** / **`feature/battle-flow`** — Archived earlier Java development branches.

---

## ☕ Support

Built solo with passion — proving indie open-world RPGs can carry genuine soul and weight.

<div align="center">

![Saweria](https://saweria.co/widgets/qr?streamKey=aac4bbd7609515e54b33a8977fd19bea)

**[saweria.co/support](https://saweria.co)**

</div>

---

<div align="center">

**Active Development** · Core 3D prototype & Obsidian design vault live · Combat & RPG systems next

</div>
