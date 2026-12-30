#!/usr/bin/env python3
"""Deterministic Knowledge Catalog generator & drift verifier for ETERNAFALL.

Scans `docs/**/*.md` and builds `docs/KNOWLEDGE_CATALOG.md` with:
1. Task -> minimal context routing table (exact files & sections to pull on demand).
2. Complete inventory of every vault note with exact size, line count, context tier,
   and 1-line summary (preserving Obsidian [[wikilinks]] for Graph View).
3. Exact line-range (`L<start>-L<end>`) & KB section map for every HEAVY note (>= 10 KB)
   so agents call `read_file(..., StartLine, EndLine)` instead of loading 30-53 KB files.
4. Compact codebase directory quick map (`scripts/`, `scenes/`, `tests/`, `tools/`).

Usage:
    python3 tools/generate_knowledge_catalog.py          # regenerate docs/KNOWLEDGE_CATALOG.md
    python3 tools/generate_knowledge_catalog.py --check  # exit 1 if catalog is stale
"""

from __future__ import annotations

import argparse
import os
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DOCS_DIR = ROOT / "docs"
CATALOG_PATH = DOCS_DIR / "KNOWLEDGE_CATALOG.md"

HEAVY_BYTES = 10_000
MED_BYTES = 3_500
EXPAND_SECTION_BYTES = 4_500

# Curated ultra-compact 1-line summaries keyed by path relative to repo root.
# Any new note not listed here automatically falls back to its first prose line.
NOTE_SUMMARIES: dict[str, str] = {
    # Core MOCs
    "docs/INDEX.md": "Master Obsidian Graph MOC, active 1-month Chapter 1 scope lock, naming queue & deferred list.",
    "docs/GAME_DESIGN.md": "Core genre identity, middle-ground Soulslike-RPG pillars, reference games, playspace clarity rule.",
    "docs/WORLD_LORE.md": "Narrative spine, writing principle (Deliberate Meaning), and top-level lore/character links.",
    "docs/SYSTEMS.md": "Top-level index of all 14 gameplay system notes.",
    "docs/VISUAL_STYLE.md": "Locked PSX keywords, Gouraud/no-shadow pipeline, texture resolutions, grass, particles, region palettes, HD UI art.",
    "docs/ARCHITECTURE.md": "Godot 4.8 GL Compat + 30 TPS engine settings, full asset/scene/script/test/tool layout & pipeline.",
    # Lore
    "docs/Lore/Witherfeld.md": "World overview, atmosphere, pantheon power structure, region summary & theme anchor.",
    "docs/Lore/The Time Loop.md": "How the loop formed, infinite attempts twist, and open narrative questions.",
    "docs/Lore/Withershards.md": "Reality-enchanting green stones lore, leveling currency role & Beating Heart sub-currency.",
    "docs/Lore/Wither Storm.md": "Perpetual boundary storm surrounding Witherfeld & Legend of the Storm-Born.",
    "docs/Lore/Dragons.md": "Pre-Crater ancient origin of magic and dragon-blood timeline.",
    # Characters
    "docs/Characters/Eterna.md": "Playable amnesiac protagonist vs. Older Eterna (Narrator & true final boss) + writing rules.",
    "docs/Characters/Theron.md": "Theron the Forsworn Blade — first god, folk-leader myth vs. coward truth, 3-node seal.",
    "docs/Characters/Lucian.md": "King of Citadel of Solvar (False Hope / False Shepherd), Morgott-inspired boss identity.",
    "docs/Characters/Drael.md": "Wyrmreach sorcerer leader, preserved dragon-blooded wife's heart, vengeance ideology.",
    "docs/Characters/Orion.md": "Unseen rival until boss battle, corrupted red time / destruction ideology, writing rule.",
    "docs/Characters/Vermillion.md": "Orion's principled right-hand man, early ally trust & moral tragedy arc.",
    "docs/Characters/Claude.md": "Grounded human curator/lorekeeper NPC exemplifying lived-in conversational tone.",
    "docs/Characters/The Island Keeper.md": "Sole NPC on Wakeshore (old shepherd / Theron's Withershard projection), Chapter 1 role & cellar secret.",
    "docs/Characters/Shard Golem.md": "Chapter 1 boss — basalt & Withershard heart colossus, scale, Boss Mode & 4-attack 30 TPS moveset.",
    "docs/Characters/Viscount Mordaunt.md": "Optional vampire boss, Greyhold prisoner reveal & northern Hearthshore questline.",
    # Regions
    "docs/Regions/Wakeshore.md": "Active Chapter 1 vertical slice (1440x928m v3 geography, Zones A-D, 16 POIs, 4 shrines, rewards & storm handover).",
    "docs/Regions/Hearthshore.md": "Mainland fertile heartland, Arc 2 entry beats, optional encounters & borders.",
    "docs/Regions/The Crater.md": "Meteor impact site where power/Withershards originated; central-west exploration landmark.",
    "docs/Regions/Greymore.md": "Central rust-red government/military mainland split by Citadel of Solvar.",
    "docs/Regions/Wyrmreach.md": "Northwest magic-steeped mountain region led by Drael.",
    "docs/Regions/Citadel of Solvar.md": "Center-east pure-white royal kingdom & Lucian's throne room.",
    "docs/Regions/Oathspire.md": "Isolated northeast golden-ochre land of the gods behind Citadel of Solvar.",
    "docs/Regions/Greyhold.md": "Eastern prison island stronghold & notable prisoners (Viscount Mordaunt).",
    "docs/Regions/Greymark.md": "Southeast fractured rust-red warzone island split from Greymore/Greyhold.",
    # Systems
    "docs/Systems/Core Gameplay Loop.md": "Unbound player-driven exploration/combat/upgrade loop & macro progression spine.",
    "docs/Systems/World Progression.md": "Master 34-node geographic progression route across all 6 macro acts (Chapter 1 = nodes 1-7).",
    "docs/Systems/World Design Principles.md": "Small open-world pillars, terrain/water, zero-shadow PSX tricks, organic villages, 30-second density.",
    "docs/Systems/Dungeon Design.md": "Global dungeon vibe, Bleak Falls Barrow pacing, Jaquaysed multi-loop topology & Skyrim/Hammet benchmarks.",
    "docs/Systems/Asset Catalog.md": "All reusable modular .tscn prefabs, copy-paste GDScript recipes, 162 nature / 33 camp / 8 house / 12 ruin / 19 graveyard IDs & texture keys.",
    "docs/Systems/Controls & Movement.md": "30 TPS movement physics, analog curves, Elden Ring camera framing & controller/KB+M bindings.",
    "docs/Systems/Core Stats.md": "3-stat system + intersecting skill trees, learnable magic & Beating Heart upgrade economy.",
    "docs/Systems/Combat System.md": "In-combat cones, Stamina, Acuity, 6 spell types, 12 weapon classes/combos, hit-stop/blood, Parry-Only Riposte, enemies & AI.",
    "docs/Systems/Animation Principles.md": "Mandatory Mixamo-first sourcing, Sakurai 4-phase attack breakdown, ComboLib & 27 calibrated profiles.",
    "docs/Systems/Equipment & Inventory.md": "6 gear slots, blacksmith/merchant economy, dedicated mob/boss/NPC loot pools & 4-corner HUD.",
    "docs/Systems/Path System.md": "3 combat-altering build Paths (Shattered Edge, Iron Sentinel, Crater Conduit) swappable at Soul Shrines.",
    "docs/Systems/Faction System.md": "4 additive faction favor profiles (Hearthshore, Wyrmreach, Greymore, Solvar) without plot lockouts.",
    "docs/Systems/Dialogue System.md": "Two-tier NPC structure: Dedicated Story NPCs vs. Ambient/Minor NPCs.",
    "docs/Systems/Quest Journal.md": "3-layer QuestStateBank + Controller + Stage architecture, world-first principles & prototype notes.",
    "docs/Systems/Soul Shrine.md": "Hokora checkpoint lore, placement discipline & unlit-by-default kindle/rest ritual (30 TPS).",
}


def kb_str(n_bytes: int) -> str:
    return f"{n_bytes / 1024:.1f} KB"


def tier_badge(n_bytes: int) -> str:
    if n_bytes >= HEAVY_BYTES:
        return "`HEAVY`"
    if n_bytes >= MED_BYTES:
        return "`MED`"
    return "`TINY`"


def wikilink(rel_path: str) -> str:
    stem = Path(rel_path).stem
    return f"[[{stem}]]"


def fallback_summary(text: str) -> str:
    in_fm = False
    for idx, raw in enumerate(text.splitlines()):
        s = raw.strip()
        if idx == 0 and s == "---":
            in_fm = True
            continue
        if in_fm:
            if s == "---":
                in_fm = False
            continue
        if not s or s.startswith("#"):
            continue
        clean = re.sub(r"\s+", " ", s)
        return (clean[:135] + "...") if len(clean) > 138 else clean
    return "Vault note."


def parse_sections(lines: list[str]) -> list[dict]:
    """Parse markdown ## and ### headings outside fenced code blocks with exact line ranges."""
    raw_headings: list[tuple[int, int, str]] = []
    in_fence = False
    for idx, line in enumerate(lines, 1):
        stripped = line.strip()
        if stripped.startswith("```"):
            in_fence = not in_fence
            continue
        if in_fence:
            continue
        m = re.match(r"^(#{2,3})\s+(.+)$", stripped)
        if m:
            level = len(m.group(1))
            title = m.group(2).strip()
            raw_headings.append((idx, level, title))

    total_lines = len(lines)
    # Build hierarchical ## sections with optional ### children.
    h2_sections: list[dict] = []
    for i, (line_no, level, title) in enumerate(raw_headings):
        if level == 2:
            # Ends right before next ## heading or EOF.
            end_line = total_lines
            for j in range(i + 1, len(raw_headings)):
                if raw_headings[j][1] == 2:
                    end_line = raw_headings[j][0] - 1
                    break
            section_bytes = sum(len(lines[k - 1].encode("utf-8")) for k in range(line_no, end_line + 1))
            h2_sections.append(
                {
                    "start": line_no,
                    "end": end_line,
                    "title": title,
                    "bytes": section_bytes,
                    "children": [],
                }
            )
        elif level == 3 and h2_sections:
            # Ends right before next ## or ### heading or EOF.
            end_line = total_lines
            if i + 1 < len(raw_headings):
                end_line = raw_headings[i + 1][0] - 1
            section_bytes = sum(len(lines[k - 1].encode("utf-8")) for k in range(line_no, end_line + 1))
            h2_sections[-1]["children"].append(
                {
                    "start": line_no,
                    "end": end_line,
                    "title": title,
                    "bytes": section_bytes,
                }
            )
    return h2_sections


def clean_heading(title: str) -> str:
    # Keep headings readable and compact in tables.
    title = re.sub(r"\s+", " ", title).strip()
    return title.replace("|", "\\|")


def collect_notes() -> list[dict]:
    notes: list[dict] = []
    for p in sorted(DOCS_DIR.rglob("*.md")):
        if p == CATALOG_PATH:
            continue
        rel = p.relative_to(ROOT).as_posix()
        raw_text = p.read_text(encoding="utf-8")
        lines = raw_text.splitlines(keepends=True)
        n_bytes = p.stat().st_size
        parts = p.relative_to(DOCS_DIR).parts
        category = parts[0] if len(parts) > 1 else "Core MOCs"
        notes.append(
            {
                "rel": rel,
                "path": p,
                "category": category,
                "bytes": n_bytes,
                "lines": len(lines),
                "summary": NOTE_SUMMARIES.get(rel, fallback_summary(raw_text)),
                "sections": parse_sections(lines) if n_bytes >= HEAVY_BYTES else [],
            }
        )
    return notes


def build_catalog(notes: list[dict]) -> str:
    total_notes = len(notes)
    total_bytes = sum(n["bytes"] for n in notes)
    heavy_notes = sorted([n for n in notes if n["bytes"] >= HEAVY_BYTES], key=lambda x: -x["bytes"])
    heavy_bytes = sum(n["bytes"] for n in heavy_notes)

    out: list[str] = []
    out.append("---")
    out.append("tags: [moc, catalog, index]")
    out.append("---")
    out.append("# ETERNAFALL — Knowledge Catalog (On-Demand Context Router)")
    out.append("")
    out.append(
        "> **Context Discipline**: Read **this file first** instead of opening multiple vault docs. "
        f"The vault holds **{total_notes} notes ({kb_str(total_bytes)})**, of which **{len(heavy_notes)} `HEAVY` notes "
        f"make up {kb_str(heavy_bytes)} ({heavy_bytes * 100 // total_bytes}%)**. "
        "Target **< 12–15 KB** of vault context per prompt: pull only the `TINY`/`MED` notes or exact `L<start>-L<end>` sections needed."
    )
    out.append("> Regenerate after editing vault docs: `python3 tools/generate_knowledge_catalog.py` (verify with `--check`).")
    out.append("")

    # Section 1: Task -> Context Routing Table
    out.append("## 1. Task → Context Routing (Pull Only What You Need)")
    out.append("")
    out.append("| Task / Domain | Minimal Knowledge to Read First | Skip Unless Explicitly Needed |")
    out.append("|---|---|---|")
    routing_rows = [
        ("Wakeshore world / geography / POIs / Zone A–D", "[[Wakeshore]] **specific section only** (see §3)", "Other regions, Lore, full `Asset Catalog`"),
        ("Placing or authoring 3D modular assets", "[[Asset Catalog]] `§0–§1` (rules & recipes) + **only the 1 pack section needed**", "Other asset packs, full `VISUAL_STYLE`"),
        ("PSX shaders / textures / grass / particles / UI look", "[[VISUAL_STYLE]] **specific section only** (see §3)", "Lore, Regions, Combat"),
        ("World-building rules / terrain / villages / fog", "[[World Design Principles]] **specific section only** (see §3)", "Non-Wakeshore regions, Combat"),
        ("Dungeons / catacombs / traps / puzzles", "[[Dungeon Design]] **specific section only** + [[Wakeshore]] `Zone C`", "Overworld villages, Lore"),
        ("Combat / Stamina / Acuity / Parry / Riposte / Weapons / Spells", "[[Combat System]] **specific `###` subsection only** (see §3)", "Full `Combat System`, Lore, Regions"),
        ("Enemy AI / Damage Types / Boss moveset", "[[Combat System]] `Enemy Roster` / `World-Space AI` + [[Shard Golem]] (if boss)", "Weapon combos, Visual style"),
        ("Character / combat animations & Mixamo timing", "[[Animation Principles]] (9.0 KB) + `AGENTS.md` animation rule", "Full `Combat System`, `ARCHITECTURE`"),
        ("Movement / camera / 30 TPS physics / bindings", "[[Controls & Movement]] (9.4 KB)", "`ARCHITECTURE`, `Combat System`"),
        ("Gear slots / inventory / loot / blacksmith / shops / HUD", "[[Equipment & Inventory]] (9.2 KB)", "Full `ARCHITECTURE`, `VISUAL_STYLE`"),
        ("Stats / skill trees / Paths / Factions / Soul Shrines", "Only the 1 target note: [[Core Stats]] · [[Path System]] · [[Faction System]] · [[Soul Shrine]]", "Other system notes"),
        ("Quests / NPC dialogue / world state", "[[Quest Journal]] (6.6 KB) and/or [[Dialogue System]] (3.0 KB)", "Combat, Visual style"),
        ("Lore / story / characters / future regions", "Only the 1–2 exact atomic notes from §2 (most are `0.6–4.3 KB`)", "All `HEAVY` technical/system notes"),
        ("Finding scripts, scenes, tests, or generator tools", "Use §4 Codebase Quick Map below; read [[ARCHITECTURE]] **only target `###` block**", "Full `ARCHITECTURE.md` (34 KB)"),
    ]
    for task, pull, skip in routing_rows:
        out.append(f"| {task} | {pull} | {skip} |")
    out.append("")

    # Section 2: Complete Knowledge Inventory
    out.append("## 2. Complete Vault Inventory (All Knowledge Nodes)")
    out.append("")
    out.append("Tiers: `TINY` (<3.5 KB, read whole freely) · `MED` (3.5–10 KB, read when directly on-topic) · `HEAVY` (>=10 KB, **read by §3 line range only**).")
    out.append("")

    cat_order = ["Core MOCs", "Systems", "Regions", "Characters", "Lore"]
    extra_cats = sorted({n["category"] for n in notes} - set(cat_order))
    for cat in cat_order + extra_cats:
        cat_notes = [n for n in notes if n["category"] == cat]
        if not cat_notes:
            continue
        cat_kb = kb_str(sum(n["bytes"] for n in cat_notes))
        out.append(f"### {cat} ({len(cat_notes)} notes · {cat_kb})")
        out.append("| Note | Path | Size | Tier | Knowledge Summary |")
        out.append("|---|---|---:|---|---|")
        for n in cat_notes:
            out.append(
                f"| {wikilink(n['rel'])} | `{n['rel']}` | {kb_str(n['bytes'])} ({n['lines']}L) | "
                f"{tier_badge(n['bytes'])} | {n['summary']} |"
            )
        out.append("")

    # Section 3: Exact Line-Range Index for HEAVY Notes
    out.append("## 3. Heavy Notes — Exact Section Line-Range Index (`StartLine`–`EndLine`)")
    out.append("")
    out.append(
        "Use `read_file(Path, StartLine, EndLine)` with the ranges below instead of reading any `HEAVY` file in full."
    )
    out.append("")

    for n in heavy_notes:
        out.append(f"### {wikilink(n['rel'])} — `{n['rel']}` ({kb_str(n['bytes'])}, {n['lines']} lines)")
        out.append("| Lines | Size | Section |")
        out.append("|---|---:|---|")
        raw_lines = n["path"].read_text(encoding="utf-8").splitlines(keepends=True)
        for sec in n["sections"]:
            title = clean_heading(sec["title"])
            if sec["bytes"] >= EXPAND_SECTION_BYTES and sec["children"]:
                first_child_start = sec["children"][0]["start"]
                intro_end = first_child_start - 1
                intro_bytes = sum(len(raw_lines[k - 1].encode("utf-8")) for k in range(sec["start"], intro_end + 1)) if intro_end >= sec["start"] else 0
                if intro_bytes >= 250:
                    out.append(f"| `L{sec['start']}–L{intro_end}` | {kb_str(intro_bytes)} | **{title}** *(intro)* |")
                else:
                    out.append(f"| `L{sec['start']}–L{sec['end']}` | {kb_str(sec['bytes'])} | **{title}** *(pick subsection below)* |")
                for ch in sec["children"]:
                    out.append(f"| `L{ch['start']}–L{ch['end']}` | {kb_str(ch['bytes'])} | ↳ {clean_heading(ch['title'])} |")
            else:
                out.append(f"| `L{sec['start']}–L{sec['end']}` | {kb_str(sec['bytes'])} | {title} |")
        out.append("")

    # Section 4: Codebase Quick Map
    out.append("## 4. Codebase & Tooling Quick Map (Skip Full `ARCHITECTURE.md`)")
    out.append("")
    out.append("| Directory | Contents |")
    out.append("|---|---|")
    code_rows = [
        ("`scripts/player/`", "`player.gd`, `player_anim_controller.gd`, `two_hand_grip_modifier.gd`"),
        ("`scripts/entities/`", "`enemy_base.gd`, `npc_base.gd`, `shard_golem_boss.gd`, `shard_golem_builder.gd`, conjured spells"),
        ("`scripts/systems/`", "`inventory_system.gd`, `combat_impact_calculator.gd`, `psx_render_pipeline.gd`, `quest_system.gd`, `faction_system.gd`, `path_system.gd`, `world_state_bank.gd`, `delta_save_manager.gd`, `loot_table.gd`"),
        ("`scripts/weapons/`", "`weapon_mesh_builder.gd`, `broadsword_builder.gd`, `dragonslayer_builder.gd`, `spell_system.gd`, `arcane_bolt.gd`"),
        ("`scripts/world/`", "`wakeshore.gd`, `wakeshore_poi_builder.gd`, `wakeshore_barrow_builder.gd`, `wakeshore_house_interiors.gd`, `world_stream_optimizer.gd`, `soul_shrine.gd`, dungeon modules & interactables"),
        ("`scripts/modular/`", "Libraries & `@tool` props for `nature_builders/`, `camp_builders/`, `house_builders/`, `ruin_builders/`, `graveyard_builders/`, `ModularStairs`"),
        ("`scripts/vfx/` & `assets/shaders/`", "`psx_texture_palette.gd`, `psx_grass_patch.gd`, `weapon_slash_trail.gd`, `psx_blood_*`, `psx_beacon_plume.gd`, `psx_blob_shadow.gd`, PSX `.gdshader`s"),
        ("`scripts/ui/` & `scenes/ui/`", "`player_hud.gd`, `inventory_ui.gd`, `dialogue_ui.gd`, `soul_shrine_ui.gd`, `pause_menu_ui.gd`, `area_title_overlay.gd`, `medieval_ui_style.gd`"),
        ("`scripts/debug/`", "`debug_console.gd` (`DebugConsole` autoload, backtick `` ` ``) & `hitbox_debug.gd`"),
        ("`scenes/`", "`levels/` (`wakeshore.tscn`, `sandbox_gym.tscn`, `*_asset_showcase.tscn`), `player/`, `entities/`, `modular/`, `props/`, `ui/`"),
        ("`tests/`", "Headless Godot verification suites (`test_wakeshore_world.gd`, `test_combat_mechanics.gd`, `test_ui_layout.gd`, `test_ai_and_loot.gd`, `test_*_pack.gd`, `test_gods_tears_systems.gd`, `test_debug_console.gd`)"),
        ("`tools/`", "Headless scene/texture/UI generators, GLB riggers, Wakeshore sculpt/capture scripts, and `generate_knowledge_catalog.py`"),
    ]
    for d, desc in code_rows:
        out.append(f"| {d} | {desc} |")
    out.append("")

    return "\n".join(out)


def main() -> int:
    parser = argparse.ArgumentParser(description="Generate or verify docs/KNOWLEDGE_CATALOG.md")
    parser.add_argument("--check", action="store_true", help="Exit 1 if docs/KNOWLEDGE_CATALOG.md is missing or out of date.")
    args = parser.parse_args()

    notes = collect_notes()
    rendered = build_catalog(notes)

    if args.check:
        if not CATALOG_PATH.exists():
            print("STALE: docs/KNOWLEDGE_CATALOG.md does not exist. Run: python3 tools/generate_knowledge_catalog.py", file=sys.stderr)
            return 1
        current = CATALOG_PATH.read_text(encoding="utf-8")
        if current != rendered:
            print("STALE: docs/KNOWLEDGE_CATALOG.md is out of sync with docs/. Run: python3 tools/generate_knowledge_catalog.py", file=sys.stderr)
            return 1
        print(f"OK: docs/KNOWLEDGE_CATALOG.md is up to date ({len(notes)} notes, {kb_str(len(rendered.encode('utf-8')))}).")
        return 0

    CATALOG_PATH.write_text(rendered, encoding="utf-8")
    out_bytes = len(rendered.encode("utf-8"))
    out_lines = rendered.count("\n")
    print(f"Generated {CATALOG_PATH.relative_to(ROOT)} ({len(notes)} notes indexed, {out_lines} lines, {kb_str(out_bytes)}).")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
