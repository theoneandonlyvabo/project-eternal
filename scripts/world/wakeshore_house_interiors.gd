extends Object
class_name WakeshoreHouseInteriors

# ETERNAFALL — Handcrafted Interior Loot, Openable Chests & Lore Books for ALL 20 Wakeshore Houses.
# Every spawned book, chest, and pickup is mounted directly under each PsxHouseProp's door-gated
# `Interior` root (`house.get_interior_root()`):
#   - 0 draw calls & 0 OmniLight3Ds while exterior doors are shut (potato-laptop safe!)
#   - Un-interactable through closed doors/walls (`is_visible_in_tree() == false`)
#   - Swaps out the house's static DecorativeInteriorChest cleanly when placing a real ModularTreasureChest
#   - Strictly obeys Wakeshore rural lore (zero grand bookshelves; only grounded personal almanacs,
#     journals, tally ledgers, prayer books, supplies, and early build-variety gear!)

const TREASURE_CHEST_SCENE: PackedScene = preload("res://scenes/modular/interactables/treasure_chest.tscn")
const UNIV_PICKUP_SCENE: PackedScene = preload("res://scenes/modular/interactables/universal_item_pickup.tscn")


static func populate_all_houses(world: Node, on_note_read_cb: Callable = Callable()) -> Dictionary:
	var summary := {
		"houses_populated": 0,
		"books_placed": 0,
		"chests_placed": 0,
		"pickups_placed": 0,
	}
	var poi_root := world.find_child("WakeshorePOIsAndProps", true, false) as Node3D
	if poi_root == null:
		return summary

	var specs := _get_poi_house_specs()
	var wild_cabin_idx := 0

	# Collect houses grouped by immediate POI parent (deterministic WakeshorePoiBuilder creation order)
	for child in poi_root.get_children():
		if not (child is Node3D):
			continue
		var grp := child as Node3D
		if grp.name == "WildernessDiscoveries":
			var wild_specs: Array = specs.get("WildernessDiscoveries", [])
			var wild_houses := _find_houses_recursive(grp)
			for wh in wild_houses:
				var wspec: Dictionary = wild_specs[wild_cabin_idx % wild_specs.size()] as Dictionary
				var tag := "wild_%02d" % wild_cabin_idx
				_apply_house_spec(wh, wspec, tag, on_note_read_cb, summary)
				wild_cabin_idx += 1
			continue

		if not specs.has(grp.name):
			continue
		var group_specs: Array = specs[grp.name] as Array
		var houses := _find_houses_direct(grp)
		for idx in range(houses.size()):
			var h := houses[idx]
			var hspec: Dictionary = group_specs[idx % group_specs.size()] as Dictionary
			var tag := "%s_%02d" % [grp.name.to_lower(), idx]
			_apply_house_spec(h, hspec, tag, on_note_read_cb, summary)

	return summary


static func _find_houses_direct(parent: Node3D) -> Array[PsxHouseProp]:
	var out: Array[PsxHouseProp] = []
	for ch in parent.get_children():
		if ch is PsxHouseProp:
			out.append(ch as PsxHouseProp)
	return out


static func _find_houses_recursive(parent: Node3D) -> Array[PsxHouseProp]:
	var out: Array[PsxHouseProp] = []
	var stack: Array[Node] = [parent]
	while not stack.is_empty():
		var cur: Node = stack.pop_front()
		if cur is PsxHouseProp:
			out.append(cur as PsxHouseProp)
		for ch in cur.get_children():
			stack.append(ch)
	return out


static func _apply_house_spec(
	house: PsxHouseProp,
	spec: Dictionary,
	tag: String,
	on_note_read_cb: Callable,
	summary: Dictionary
) -> void:
	var intr := house.get_interior_root()
	if intr == null or not is_instance_valid(intr):
		return
	var slots := house.get_interior_slots()
	var placed_any := false

	# 1. Optional Physical Lore Book / Journal / Tally Ledger
	var book_v: Variant = spec.get("book", null)
	if book_v is Dictionary:
		var bd := book_v as Dictionary
		var slot_name := str(bd.get("slot", "table"))
		var anchor: Dictionary = slots.get(slot_name, slots.get("table", {"pos": Vector3.ZERO, "yaw": 0.0})) as Dictionary
		var note := LoreNotePickup.new()
		note.name = "HouseLore_" + str(bd.get("id", tag))
		note.note_id = str(bd.get("id", "house_lore_" + tag))
		note.note_title = str(bd.get("title", "Weathered Journal"))
		note.author_subtitle = str(bd.get("subtitle", ""))
		note.note_body = str(bd.get("body", ""))
		note.visual_style = str(bd.get("style", "book"))
		note.book_color = bd.get("color", Color(0.42, 0.22, 0.16)) as Color
		note.enable_glint_light = false # Zero extra OmniLight3D cost indoors!
		note.show_glint_beacon = true
		note.interact_range = 2.6
		note.position = anchor["pos"] as Vector3
		note.rotation.y = float(anchor["yaw"])
		note.build_visuals()
		if on_note_read_cb.is_valid():
			note.note_read.connect(on_note_read_cb)
		intr.add_child(note)
		summary["books_placed"] = int(summary["books_placed"]) + 1
		placed_any = true

	# 2. Optional Real Openable ModularTreasureChest (cleanly replaces static DecorativeInteriorChest!)
	var chest_v: Variant = spec.get("chest", null)
	if chest_v is Dictionary:
		var cd := chest_v as Dictionary
		var cspot := house.claim_decorative_chest_slot()
		var chest := TREASURE_CHEST_SCENE.instantiate() as ModularTreasureChest
		chest.name = "HouseChest_" + tag
		chest.state_key = "wakeshore_house_chest_" + tag
		chest.loot_name = str(cd.get("label", "Hidden Stash"))
		chest.loot_item_id = str(cd.get("item_id", "crimson_vial"))
		chest.bonus_item_id = str(cd.get("bonus_item_id", ""))
		chest.bonus_item_amount = int(cd.get("bonus_item_amount", 1))
		chest.bonus_withershards = int(cd.get("shards", 25))
		chest.bonus_coins = int(cd.get("coins", 20))
		chest.use_glow_light = false # Keep abandoned interiors 0-OmniLight3D pure PSX!
		chest.show_glint_beacon = true
		chest.interact_range = 2.6
		chest.position = cspot["pos"] as Vector3
		chest.rotation.y = float(cspot["yaw"])
		intr.add_child(chest)
		summary["chests_placed"] = int(summary["chests_placed"]) + 1
		placed_any = true

	# 3. Optional Grounded Tabletop / Floor Stash Pickups
	var pickups_v: Variant = spec.get("pickups", [])
	if pickups_v is Array:
		var p_idx := 0
		for pv in (pickups_v as Array):
			if not (pv is Dictionary):
				continue
			var pd := pv as Dictionary
			var pslot := str(pd.get("slot", "floor_stash"))
			var anchor: Dictionary = slots.get(pslot, slots.get("floor_stash", {"pos": Vector3.ZERO, "yaw": 0.0})) as Dictionary
			var pk := UNIV_PICKUP_SCENE.instantiate() as UniversalItemPickup
			pk.name = "HousePickup_%s_%d" % [tag, p_idx]
			var preset := str(pd.get("preset", "custom"))
			pk.item_preset = preset
			if preset == "custom":
				pk.custom_item_id = str(pd.get("item_id", "tarnished_coin_pouch"))
			pk.display_name_override = str(pd.get("label", ""))
			pk.state_key = "wakeshore_house_pk_%s_%d" % [tag, p_idx]
			pk.grant_amount = int(pd.get("amount", 1))
			pk.grant_withershards = int(pd.get("shards", 0))
			pk.grant_coins = int(pd.get("coins", 0))
			pk.grounded_rest = true
			pk.show_glint_beacon = true
			pk.interact_range = 2.5
			pk.position = anchor["pos"] as Vector3
			pk.rotation.y = float(anchor["yaw"])
			intr.add_child(pk)
			summary["pickups_placed"] = int(summary["pickups_placed"]) + 1
			p_idx += 1
			placed_any = true

	if placed_any:
		summary["houses_populated"] = int(summary["houses_populated"]) + 1
		house.set_meta("has_interior_discovery", true)


static func _get_poi_house_specs() -> Dictionary:
	return {
		# =====================================================================
		# VILLAGE D — CENTRAL HUB (1 lived_in Shepherd Cottage + 3 abandoned)
		# =====================================================================
		"POI_VillageD_CentralHub": [
			# 0. The Island Keeper's LONE lived_in Stone Hearth Cottage (subtly hints at hidden cellar!)
			{
				"book": {
					"id": "wakeshore_book_keeper_almanac",
					"title": "Old Shepherd's Flock Almanac",
					"subtitle": "The Island Keeper · Village D Cottage",
					"style": "book",
					"color": Color(0.24, 0.36, 0.25),
					"slot": "table",
					"body": "Year 45 since the sky broke. The pastures stay green, though no lambs have bleated here since the neighbors marched uphill with green shards clenched in their teeth. Theron walked bareheaded among folk like us—he never asked for stone towers or gilded seals. Note to self: the rear pine floorboard behind this table still sticks; keep the cellar trapdoor shut until someone worthy of its flame steps off the southern islet.",
				},
				"pickups": [
					{"slot": "side_table", "preset": "custom", "item_id": "traveler_ration", "label": "Shepherd's Hearth Rations", "coins": 10},
				],
			},
			# 1. Abandoned Raised Daub Homestead (Tannery & Village Elder's Home -> 4-God Puzzle Lore + Drifter Coat!)
			{
				"book": {
					"id": "wakeshore_book_abbey_charter",
					"title": "Abbey Quarry Charter & Four-Sign Draft",
					"subtitle": "Elder Halden's Ledger · Village D",
					"style": "ledger",
					"color": Color(0.46, 0.24, 0.18),
					"slot": "table",
					"body": "The visions grow louder every time a miner chews a green shard—an emerald storm erasing every outer isle. Against the old shepherd's warnings, we sealed the deep Catacomb Sanctum behind the Four-God Lock so mainland spies cannot claim our work: First, Lucian's Crossed Eye of false hope; second, Drael's Dragon-Bolt; third, Orion's Iron Flame; fourth, the Hourglass of the Unseen.",
				},
				"chest": {"label": "Witherfeld Drifter Coat", "item_id": "drifter_coat", "shards": 30, "coins": 25},
				"pickups": [
					{"slot": "side_table", "preset": "custom", "item_id": "wither_leather", "label": "Cured Tannery Leather", "amount": 2, "shards": 10},
				],
			},
			# 2. Abandoned South Shepherd Cottage
			{
				"chest": {"label": "Crimson Vial", "item_id": "crimson_vial", "bonus_item_id": "dry_herb_bundle", "bonus_item_amount": 2, "shards": 25, "coins": 20},
				"pickups": [
					{"slot": "table", "preset": "coin_pouch", "label": "Hearth-Shelf Coin Pouch", "coins": 24},
				],
			},
			# 3. Abandoned North Woodcutter Cabin
			{
				"book": {
					"id": "wakeshore_book_woodcutter_tally",
					"title": "Woodcutter's Green-Fever Tally",
					"subtitle": "Tor's Workbench Journal · Village D",
					"style": "journal",
					"color": Color(0.36, 0.26, 0.18),
					"slot": "table",
					"body": "Cut forty pine beams for Mine C before the quarrymen stopped paying in coin and started offering glowing green slivers instead. Half the fellows who swallowed them haven't slept in a week—they stare north at the storm horizon muttering about a stone giant waking in the pit. I'm locking my wedges in the side shed and heading for the coast.",
				},
				"pickups": [
					{"slot": "floor_stash", "preset": "custom", "item_id": "rusted_iron_scrap", "label": "Timber Iron Wedges", "shards": 15, "coins": 16},
				],
			},
		],

		# =====================================================================
		# VILLAGE E — GRAVEKEEPER HAMLET (Inside the Locked Southern Graveyard!)
		# =====================================================================
		"POI_VillageE_GravekeeperHamlet": [
			# 0. Stone Hearth Cottage -> Diegetic clue to Grand Ruined Gothic Chapel & Ancient Steel Sword!
			{
				"book": {
					"id": "wakeshore_book_chapel_sketchbook",
					"title": "Gravekeeper's Chapel Ledger",
					"subtitle": "Maren of Wakeshore · Gravekeeper Hamlet",
					"style": "book",
					"color": Color(0.50, 0.34, 0.20),
					"slot": "table",
					"body": "Before the cemetery iron gate was padlocked and its key carried northwest to Village B, we laid our last clean pre-Crater blade upon the high altar inside the Grand Ruined Chapel. The vaulted nave stands empty and silent—yet anyone who dares lift that steel wakes the Wraiths sleeping in its broken arches.",
				},
				"pickups": [
					{"slot": "side_table", "preset": "custom", "item_id": "traveler_ration", "label": "Salted Shore Rations", "coins": 15},
				],
			},
			# 1. Raised Daub Homestead -> Early build-variety Iron Dagger + Crimson Vial!
			{
				"chest": {"label": "Iron Dagger", "item_id": "iron_dagger", "shards": 25, "coins": 22},
				"pickups": [
					{"slot": "side_table", "preset": "crimson_vial", "label": "Apothecary's Crimson Vial"},
				],
			},
			# 2. Stilt Lakehouse -> Ferryman's Tide Tally
			{
				"book": {
					"id": "wakeshore_book_ferryman_tally",
					"title": "Last Ferryman's Tide Tally",
					"subtitle": "Orrin's Harbor Ledger · Village E",
					"style": "ledger",
					"color": Color(0.24, 0.32, 0.38),
					"slot": "table",
					"body": "Three fishing skiffs cleared the reef for Hearthshore before emerald lightning split the sea arches. The white-cloaked customs cutters out of Solvar saw our signal fires and turned back toward the mainland. Let Lucian's priests preach hope from behind their walls—out here only stout timber and iron keep the dark off your back.",
				},
				"pickups": [
					{"slot": "floor_stash", "preset": "coin_pouch", "label": "Ferryman's Fare Pouch", "coins": 28},
				],
			},
		],

		# =====================================================================
		# VILLAGE A — SW COASTAL SHEPHERD HAMLET (3 abandoned houses)
		# =====================================================================
		"POI_VillageA_SW": [
			# 0. Stilt Lakehouse -> Weathered Pilgrim Hood + Arcane Draught
			{
				"chest": {"label": "Weathered Pilgrim Hood", "item_id": "weathered_hood", "shards": 30, "coins": 28},
				"pickups": [
					{"slot": "table", "preset": "arcane_draught", "label": "Distilled Crater-Dew"},
				],
			},
			# 1. Stone Hearth Cottage -> Folk Prayer Book about Theron & Withershards
			{
				"book": {
					"id": "wakeshore_book_mother_prayers",
					"title": "Mother's Folded Prayer Book",
					"subtitle": "Sera of the West Pasture · Village A",
					"style": "journal",
					"color": Color(0.42, 0.24, 0.30),
					"slot": "table",
					"body": "Our fathers prayed to Theron because he walked these hills without tax-men or iron chains. Now the elders whisper that the green sky-stones show the future if you hold them close to the heart. I hid my silver locket by the hearth and took the children east—no prophecy is worth losing your own mind to green mist.",
				},
				"pickups": [
					{"slot": "floor_stash", "preset": "custom", "item_id": "silver_locket", "label": "Tarnished Family Locket", "shards": 20},
				],
			},
			# 2. Woodcutter Cabin -> Early Withered Falchion!
			{
				"chest": {"label": "Withered Falchion", "item_id": "curved_falchion", "shards": 35, "coins": 25},
				"pickups": [
					{"slot": "floor_stash", "preset": "custom", "item_id": "wither_leather", "label": "Cured Hound Hide", "shards": 12},
				],
			},
		],

		# =====================================================================
		# VILLAGE B — NW BAY FISHING & LOGGING VILLAGE (4 abandoned houses)
		# =====================================================================
		"POI_VillageB_NWBay": [
			# 0. West Stilt Lakehouse -> Diegetic hint to Sea Cave Cove Smuggler Chest!
			{
				"book": {
					"id": "wakeshore_book_smuggler_manifest",
					"title": "Smuggler's Sea-Cave Manifest",
					"subtitle": "Kaelen's Pier Ledger · Village B",
					"style": "ledger",
					"color": Color(0.20, 0.34, 0.34),
					"slot": "table",
					"body": "Moved the last dry chest of Hearthshore coin and Lucid Shards under the northern cliff arch at Sea Cave Cove before the bay froze over with fog. Watch the wet jetty if you go back for it—a drifting Wraith claimed the landing after our deckhand dropped a live Withershard into the tide.",
				},
				"pickups": [
					{"slot": "side_table", "preset": "custom", "item_id": "merchant_ledger_pouch", "label": "Smuggler's Coin Purse", "coins": 30},
				],
			},
			# 1. North Stilt Lakehouse -> Crater Wand for early Arcane builds!
			{
				"chest": {"label": "Crater Wand", "item_id": "crater_wand", "shards": 40, "coins": 30},
			},
			# 2. South Stone Hearth Cottage -> Lucid Shard + Coastal Sage
			{
				"pickups": [
					{"slot": "table", "preset": "lucid_shard", "label": "Shepherd's Lucid Shard", "shards": 25},
					{"slot": "floor_stash", "preset": "custom", "item_id": "dry_herb_bundle", "label": "Bundle of Coastal Sage", "amount": 2, "coins": 18},
				],
			},
			# 3. East Woodcutter Cabin -> Ashen Vow Band accessory!
			{
				"chest": {"label": "Ashen Vow Band", "item_id": "ashen_band", "shards": 35, "coins": 25},
			},
		],

		# =====================================================================
		# VILLAGE C — NORTHERN PENINSULA CROSSING (3 abandoned houses)
		# =====================================================================
		"POI_VillageC_NorthPen": [
			# 0. Nordic Longhouse -> Mainland lore (Drael vs Greymore) + Ashen Iron Greaves!
			{
				"book": {
					"id": "wakeshore_book_northern_chronicle",
					"title": "Northern Hunter's Storm Chronicle",
					"subtitle": "Varn of the North Cape · Village C",
					"style": "book",
					"color": Color(0.48, 0.18, 0.16),
					"slot": "table",
					"body": "The last merchant ship out of Hearthshore brought grim word from the mainland: Greymore's iron regiments are massing against Drael's sorcerers in the northern crags of Wyrmreach, while Solvar's white banner tightens its grip over every Soul Shrine. Out here at the edge of the sea, our war is simpler—the Wither Storm ate three outer islets this winter, and the high Great Bridge north of Mine B is our only way off.",
				},
				"chest": {"label": "Ashen Iron Greaves", "item_id": "iron_greaves", "shards": 45, "coins": 40},
			},
			# 1. North Jetty Stilt Lakehouse
			{
				"pickups": [
					{"slot": "table", "preset": "arcane_draught", "label": "Storm-Brewed Draught", "shards": 22},
					{"slot": "floor_stash", "preset": "coin_pouch", "label": "Pier Toll Pouch", "coins": 32},
				],
			},
			# 2. Crossing Shepherd Cottage
			{
				"chest": {"label": "Crimson Vial", "item_id": "crimson_vial", "bonus_item_id": "lucid_shard", "bonus_item_amount": 1, "shards": 30, "coins": 25},
			},
		],

		# =====================================================================
		# FORT — NE COASTAL PALISADE GARRISON (1 Nordic Longhouse Barracks)
		# =====================================================================
		"POI_Fort_NECoast": [
			{
				"book": {
					"id": "wakeshore_book_fort_muster",
					"title": "Quartermaster's Muster & Seal Report",
					"subtitle": "Warden Corvus · NE Coastal Fort",
					"style": "ledger",
					"color": Color(0.28, 0.28, 0.32),
					"slot": "table",
					"body": "Garrison strength: zero. The night the Quarry Abbey's stone construct stirred in the deep vault, ghostly emerald chains lashed themselves across the northern Great Bridge above Mine B—sealing Wakeshore shut. Our reserve talisman chest still sits across the western rope bridge on Lookout A for anyone mad enough to stay and break the heart below the Abbey.",
				},
				"chest": {"label": "Knight's Longsword", "item_id": "knight_longsword", "shards": 60, "coins": 55},
				"pickups": [
					{"slot": "floor_stash", "preset": "custom", "item_id": "forged_ingot", "label": "Garrison Forged Ingot", "coins": 25},
				],
			},
		],

		# =====================================================================
		# WILDERNESS DISCOVERIES (2 Rare Deep-Wilderness Woodcutter Cabins!)
		# =====================================================================
		"WildernessDiscoveries": [
			# Wild Cabin 0 -> Eerie Withershard projection foreshadowing + Ancient Shrine Sigil!
			{
				"book": {
					"id": "wakeshore_book_hermit_shards",
					"title": "Hermit's Crater-Glass Notebook",
					"subtitle": "Unnamed Woodsman · Deep Wilds",
					"style": "journal",
					"color": Color(0.26, 0.36, 0.26),
					"slot": "table",
					"body": "Everyone thinks Withershards are magic fuel, yet magic can be learned from ink alone. The green stones are echoes—remnants left when a living thing dies and refuses to let go. Once, I saw a shepherd's vow cling so fiercely to a green splinter that the dead man kept tending his hearth without ever knowing his own bones lay cold.",
				},
				"chest": {"label": "Ancient Shrine Sigil", "item_id": "shrine_sigil", "shards": 50, "coins": 40},
			},
			# Wild Cabin 1 -> Subtle Orion & Vermillion red-time foreshadowing + Cavalry Saber!
			{
				"book": {
					"id": "wakeshore_book_trapper_red_sky",
					"title": "Trapper's Red-Sky Journal",
					"subtitle": "Outer Ridge Trapper · Deep Wilds",
					"style": "journal",
					"color": Color(0.48, 0.22, 0.16),
					"slot": "table",
					"body": "Before the green storm swallowed the eastern straits, I watched a seam of bruised red light hang motionless above the mainland horizon for three whole hours—neither sun nor lightning, as though time itself stalled over the Crater. Sailors swore a conqueror in crimson marches from the fractured isles. If you cross the Great Bridge, keep steel sharp and eyes open.",
				},
				"chest": {"label": "Cavalry Saber", "item_id": "duelist_saber", "shards": 45, "coins": 38},
				"pickups": [
					{"slot": "floor_stash", "preset": "custom", "item_id": "traveler_ration", "label": "Trapper's Dried Rations", "coins": 14},
				],
			},
		],
	}
