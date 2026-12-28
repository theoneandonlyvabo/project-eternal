@tool
extends Object
class_name PsxHouseLibrary

# ETERNAFALL — 8 Unique Low-Poly PSX Medieval House Library
# Facade over PsxHousesRural (4) + PsxHousesTown (4) with complete resident/environment lore profiles
# and door-gated interior culling metadata.

const Rural := preload("res://scripts/modular/house_builders/psx_houses_rural.gd")
const Town := preload("res://scripts/modular/house_builders/psx_houses_town.gd")
const Kit := preload("res://scripts/modular/house_builders/psx_house_kit.gd")

const HOUSE_ORDER: Array[String] = [
	"house_woodcutter_cabin",
	"house_stilt_lakehouse",
	"house_stone_hearth_cottage",
	"house_nordic_longhouse",
	"house_raised_daub_homestead",
	"house_colonnade_thatch_hall",
	"house_chimney_plaster_cottage",
	"house_archway_bridge_manor",
]

static var _catalog_cache: Dictionary = {}


static func get_catalog() -> Dictionary:
	if not _catalog_cache.is_empty():
		return _catalog_cache
	_catalog_cache = {
		"house_woodcutter_cabin": {
			"title": "Weathered Timber Cabin",
			"category": "rural",
			"stories": 1,
			"footprint_xz": Vector2(12.2, 9.6),
			"height_y": 6.5,
			"ref_family": "Old House (#1, #4, #34)",
			"occupation": "Penebang kayu, pemburu, peramu hutan",
			"personality": "Penyendiri, pragmatis, keras kepala, hemat kata",
			"wealth": "Miskin – pas-pasan (hidup dari hasil hutan, nol barang mewah & nol buku)",
			"environment_fit": "Pinggir hutan lebat & perbatasan liar Wakeshore / Hearthshore",
			"vibe_summary": "Gubuk kayu tua penuh bau getah dan asap tungku; semua benda di luar-dalam ada demi bertahan hidup.",
		},
		"house_stilt_lakehouse": {
			"title": "Pier & Stilt Boathouse",
			"category": "rural",
			"stories": 1,
			"footprint_xz": Vector2(13.6, 13.0),
			"height_y": 7.5,
			"ref_family": "Old Lake House (#3, #9, #29-#33)",
			"occupation": "Nelayan, tukang perahu, penyelundup pesisir",
			"personality": "Sabar, waspada terhadap orang asing, terbiasa kerja sendiri di air",
			"wealth": "Pas-pasan – menengah bawah (punya dermaga & gudang kargo kecil, hidup sederhana)",
			"environment_fit": "Tepi danau, muara sungai, dermaga fjord Wakeshore & pesisir Hearthshore",
			"vibe_summary": "Rumah panggung kayu basah berlumut di atas tiang pancang dengan bau garam, tali tambat, dan tong ikan.",
		},
		"house_stone_hearth_cottage": {
			"title": "Stone-Corner Thatch Cottage",
			"category": "rural",
			"stories": 1,
			"footprint_xz": Vector2(11.6, 8.6),
			"height_y": 6.5,
			"ref_family": "Medieval House (#13, #22-#24)",
			"occupation": "Penggembala ternak, petani subsisten",
			"personality": "Tabah, religius-tradisional, curiga pada kekuasaan luar",
			"wealth": "Miskin – sederhana (batu sudut untuk tahan badai, interior seadanya tanpa rak buku)",
			"environment_fit": "Desa pastoral berangin di Wakeshore & pedalaman ladang Hearthshore",
			"vibe_summary": "Rumah jerami rendah berpondasi batu kokoh dan kandang miring samping — hangat oleh perapian, dibuat tahan badai.",
		},
		"house_nordic_longhouse": {
			"title": "Sweeping-Thatch Timber Longhouse",
			"category": "rural",
			"stories": 1,
			"footprint_xz": Vector2(13.8, 12.6),
			"height_y": 7.4,
			"ref_family": "Medieval House (#11, #12)",
			"occupation": "Tetua klan, pemburu gunung, prajurit penjaga batas utara",
			"personality": "Tangguh, komunal, protektif, tahan cuaca ekstrem",
			"wealth": "Menengah (kaya pasokan musim dingin, ternak & senjata, bukan emas kota)",
			"environment_fit": "Lereng dingin, lembah berbatu, dan pegunungan Wyrmreach / utara",
			"vibe_summary": "Rumah panjang kayu gelap beratap jerami melandai ke tanah dengan perapian tengah & meja komunal.",
		},
		"house_raised_daub_homestead": {
			"title": "Raised Wattle-and-Daub Homestead",
			"category": "town",
			"stories": 1,
			"footprint_xz": Vector2(12.8, 11.4),
			"height_y": 7.6,
			"ref_family": "Medieval House (#6, #8, #27, #28)",
			"occupation": "Petani mapan, penyamak kulit, perajin desa",
			"personality": "Pekerja keras, teliti, hangat tapi protektif pada harta keluarga",
			"wealth": "Menengah (rumah bentuk-L terpisah antara ruang tinggal & bengkel kerja + gerobak sendiri)",
			"environment_fit": "Lembah basah/bertingkat Hearthshore & desa utama Wakeshore",
			"vibe_summary": "Rumah panggung plester tanah liat di atas pilar batu & kisi kolong, penuh jemuran kain, kulit, dan hasil panen.",
		},
		"house_colonnade_thatch_hall": {
			"title": "Two-Story Thatch & Colonnade House",
			"category": "town",
			"stories": 2,
			"footprint_xz": Vector2(13.6, 11.4),
			"height_y": 10.6,
			"ref_family": "Medieval House (#5, #7, #18-#21, #25, #26)",
			"occupation": "Pedagang desa, tabib/apoteker, pemilik kedai kecil",
			"personality": "Ramah, cermat membaca situasi, oportunis namun dibutuhkan warga",
			"wealth": "Menengah-atas desa (Lt.1 toko/kolonade dagang, Lt.2 hunian pribadi lengkap buku catatan)",
			"environment_fit": "Persimpangan jalan utama & pasar kecil Hearthshore / pinggiran Greymore",
			"vibe_summary": "Rumah 2 lantai half-timber beratap jerami tebal dengan tangga luar ke balkon — sibuk di bawah, privat di atas.",
		},
		"house_chimney_plaster_cottage": {
			"title": "Cobble-Plinth Plaster & Chimney Home",
			"category": "town",
			"stories": 1,
			"footprint_xz": Vector2(12.2, 10.6),
			"height_y": 8.6,
			"ref_family": "Medieval House (#14-#17)",
			"occupation": "Perajin kota, juru tulis, warga sipil mapan",
			"personality": "Tertib, rapi, hati-hati, patuh aturan tapi cemas pada politik kerajaan",
			"wealth": "Menengah-mapan (pondasi batu bulat rapi, cerobong besar, rak buku & kamar tidur terpisah)",
			"environment_fit": "Pemukiman kota teratur di Hearthshore & distrik sipil Greymore",
			"vibe_summary": "Rumah kota berplester putih dengan grid kayu tertata, pagar piket, dan perapian besar yang rapi.",
		},
		"house_archway_bridge_manor": {
			"title": "Twin-Wing Townhouse with Bridge Archway",
			"category": "town",
			"stories": 2,
			"footprint_xz": Vector2(21.4, 10.8),
			"height_y": 11.4,
			"ref_family": "Medieval House (#2, #10, #35)",
			"occupation": "Saudagar besar, kepala serikat, pejabat lokal, bangsawan minor",
			"personality": "Ambisius, terstruktur, menjaga gengsi dan kendali atas distrik sekitar",
			"wealth": "Kaya / elit kota (2 sayap + menara gable + jembatan lorong lantai 2 + gerobak dagang & ruang jaga)",
			"environment_fit": "Pusat perdagangan Hearthshore, distrik administratif Greymore, jalan menuju Citadel of Solvar",
			"vibe_summary": "Kediaman elit berwibawa yang mengangkangi jalur gerobak dengan jembatan lantai 2, aula rapat, dan kamar kanopi.",
		},
	}
	return _catalog_cache


static func get_all_house_ids() -> Array[String]:
	return HOUSE_ORDER.duplicate()


static func get_house_meta(house_id: String) -> Dictionary:
	var cat := get_catalog()
	if cat.has(house_id):
		return cat[house_id] as Dictionary
	return {}


static func clear_caches() -> void:
	Kit.clear_cache()
	_catalog_cache.clear()


static func build_house_into(
	parent: Node3D,
	house_id: String,
	occupancy_state: String = "lived_in",
	enable_lights: bool = true
) -> Dictionary:
	var ext := Node3D.new()
	ext.name = "Exterior"
	parent.add_child(ext)

	var intr := Node3D.new()
	intr.name = "Interior"
	parent.add_child(intr)

	var abandoned := (occupancy_state == "abandoned")
	var meta := get_house_meta(house_id)
	var cat := str(meta.get("category", "rural"))
	var result: Dictionary
	if cat == "town":
		result = Town.build(house_id, ext, intr, abandoned, enable_lights)
	else:
		result = Rural.build(house_id, ext, intr, abandoned, enable_lights)

	return {
		"exterior": ext,
		"interior": intr,
		"doors": result.get("doors", []),
		"interior_bounds": result.get("interior_bounds", []),
	}
