---
tags: [character, companion, chapter-1]
aliases: [Stray Kangal, Conjure Dog]
---
# Grim

[[The Island Keeper|Old Man Halvard]]'s loyal **Anatolian Kangal Shepherd Dog** (*Karabaş*) on [[Wakeshore]] — actually a permanent **Conjure Magic** projection (`Conjure Dog`) cast by Halvard to watch the mouth of the Spawn Cave and guide lost strays safely through the woods to Central Wakeshore Village.

## Visual Identity & 3D Asset Pipeline
- **Breed & Proportions**: Authentic FCI No. 331 Anatolian Kangal Shepherd Dog (`assets/models/characters/grim_kangal.glb`, `580` tris, `15`-bone `Skeleton3D`, built deterministically via `tools/rig_grim_kangal_glb.py` from `docs/assets/kangal_refs/golden_retriever_source.glb` reshaped into rectangular guardian proportions — withers `~0.78m`, athletic tucked loin, broad flat skull, blunt rectangular muzzle, high-curled sickle tail, plus an `80`-tri fitted traditional ***çivili tasma*** spiked leather shepherd collar).
- **PS1 Texture Atlas**: `assets/models/characters/kangal_albedo.png` (`128×128` `Nearest`, `24`-color 15-bit RGB555 CLUT, zero baked dither, lossless import `compress/mode=0`, `detect_3d/compress_to=0`, `mipmaps/generate=false`) — photo-sampled from real short double-coat dog fur references (`docs/assets/kangal_refs/fur_fawn_base.jpg`, `fur_sable_back.jpg`, `fur_black_mask.jpg`) with muted *Elden Ring* fawn/wolf-sable coat, feathered charcoal *Karabaş* muzzle mask, dark velvet hanging ears, sculpted golden-amber dark-rimmed eyes, matte obsidian nose pad, trail-muddy paws with dark toe creases, and oiled stitched leather / forged iron collar spikes (see [[VISUAL_STYLE]] & [[ARCHITECTURE]]).
- **Solid & Spectral Variants**: Loaded by `scripts/entities/kangal_dog_mesh.gd` for both physical Grim (`GuideDogNPC`) and [[Eterna]]'s emerald-glowing summoned companion (`ConjuredDog` via `Conjure Dog`).

## Role in Chapter 1
- **Lakeside Overlook Awakening Cut**: Waits asleep outside the Spawn Cave mouth; when [[Eterna]] emerges onto Lakeside Overlook, cuts cleanly into Grim's silent symbol dialogue (`"?"` → `"!!!"`) framed in a terrain-safe medium-wide 3/4 shot (`dist = 2.75m`, `FOV 48°`), then leads [[Eterna]] east past two woodland mini-hordes (cowering nervously until safe) straight to Central Wakeshore Village's unlit [[Soul Shrine]], prompting [[The Island Keeper]] to step out.
- **Companion Spell**: Completing [[The Island Keeper]]'s optional post-[[Shard Golem]] Graveyard liberation quest rewards the `Conjure Dog` spell so Grim's spectral projection can fight alongside [[Eterna]] across [[Hearthshore]] and [[Witherfeld]].
