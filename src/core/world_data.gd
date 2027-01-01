extends RefCounted
## world_data.gd - static world layout: districts, landmarks, mansion plots,
## and the shared terrain height function used by physics + generation.

const CHUNK_SIZE := 128.0
const CITY_FLOOR := 0.0
const SEA_LEVEL := -1.6
const ORBITAL_HEIGHT := 4200.0
const UNDERWATER_Y := -58.0

const DISTRICTS := [
	{
		"id": "central",
		"name": "Central Megacity",
		"subtitle": "Neon heart of Purple Galaxy",
		"color": Color(0.66, 0.36, 1.0),
		"center": Vector3(0, 0, 0),
		"size": Vector2(1800, 1800),
		"music": "city",
		"ambience": "city_day",
	},
	{
		"id": "residential",
		"name": "Aoi Heights",
		"subtitle": "Luxury residential district",
		"color": Color(0.96, 0.62, 0.85),
		"center": Vector3(1500, 0, -420),
		"size": Vector2(1300, 2000),
		"music": "mansion",
		"ambience": "city_day",
	},
	{
		"id": "industrial",
		"name": "Ironworks Zone",
		"subtitle": "Factories, labs and cargo",
		"color": Color(1.0, 0.68, 0.3),
		"center": Vector3(-1600, 0, 350),
		"size": Vector2(1400, 1900),
		"music": "city",
		"ambience": "city_day",
	},
	{
		"id": "waterfront",
		"name": "Azure Waterfront",
		"subtitle": "Beaches, marinas and ocean bridges",
		"color": Color(0.36, 0.9, 1.0),
		"center": Vector3(0, 0, 1250),
		"size": Vector2(2900, 780),
		"music": "city",
		"ambience": "city_day",
	},
	{
		"id": "mountain",
		"name": "Hoshizora Peaks",
		"subtitle": "Snow peaks, forests and resorts",
		"color": Color(0.72, 0.82, 1.0),
		"center": Vector3(-1200, 0, -1950),
		"size": Vector2(2800, 2100),
		"music": "night",
		"ambience": "wind",
	},
	{
		"id": "spaceport",
		"name": "Stardust Spaceport",
		"subtitle": "Launch pads and orbital terminals",
		"color": Color(0.86, 0.78, 1.0),
		"center": Vector3(1780, 0, 1700),
		"size": Vector2(1500, 1400),
		"music": "space",
		"ambience": "city_day",
	},
	{
		"id": "underwater",
		"name": "Abyss City",
		"subtitle": "Underwater civilisation",
		"color": Color(0.3, 0.95, 0.85),
		"center": Vector3(0, UNDERWATER_Y, 1900),
		"size": Vector2(700, 700),
		"music": "underwater",
		"ambience": "underwater",
	},
	{
		"id": "orbital",
		"name": "Orbital Station Hikari",
		"subtitle": "High orbit over Purple Galaxy",
		"color": Color(0.9, 0.85, 1.0),
		"center": Vector3(0, ORBITAL_HEIGHT, 0),
		"size": Vector2(600, 600),
		"music": "space",
		"ambience": "space",
	},
]

const LANDMARKS := [
	{"id": "mall", "name": "Nova Galleria", "kind": "mall", "pos": Vector3(-300, 0, 80), "district": "central", "icon": "shop"},
	{"id": "elevator", "name": "Ascension Spire", "kind": "space_elevator", "pos": Vector3(640, 0, 700), "district": "central", "icon": "elevator"},
	{"id": "hq", "name": "Aetheris Tower", "kind": "office", "pos": Vector3(60, 0, 330), "district": "central", "icon": "tower"},
	{"id": "university", "name": "Stellar University", "kind": "university", "pos": Vector3(-470, 0, -430), "district": "central", "icon": "school"},
	{"id": "hospital", "name": "Aurora Medical Center", "kind": "hospital", "pos": Vector3(400, 0, -320), "district": "central", "icon": "hospital"},
	{"id": "stadium", "name": "Holo Arena", "kind": "stadium", "pos": Vector3(-640, 0, 560), "district": "central", "icon": "stadium"},
	{"id": "hotel", "name": "Neon Lotus Hotel", "kind": "hotel", "pos": Vector3(150, 0, -150), "district": "central", "icon": "hotel"},
	{"id": "ramen", "name": "Sakura Ramen", "kind": "restaurant", "pos": Vector3(-150, 0, 40), "district": "central", "icon": "food"},
	{"id": "park", "name": "Central Sky Park", "kind": "park", "pos": Vector3(230, 0, 170), "district": "central", "icon": "park"},
	{"id": "factory", "name": "Mecha Works", "kind": "factory", "pos": Vector3(-1500, 0, 320), "district": "industrial", "icon": "factory"},
	{"id": "lab", "name": "Quantum Labs", "kind": "lab", "pos": Vector3(-1750, 0, -240), "district": "industrial", "icon": "lab"},
	{"id": "warehouse", "name": "Cargo Terminal 9", "kind": "warehouse", "pos": Vector3(-1150, 0, 900), "district": "industrial", "icon": "cargo"},
	{"id": "spaceport", "name": "Stardust Terminal", "kind": "spaceport", "pos": Vector3(1700, 0, 1600), "district": "spaceport", "icon": "rocket"},
	{"id": "launchpad", "name": "Launch Complex A", "kind": "launchpad", "pos": Vector3(2150, 0, 2050), "district": "spaceport", "icon": "rocket"},
	{"id": "marina", "name": "Azure Marina", "kind": "marina", "pos": Vector3(280, 0, 1420), "district": "waterfront", "icon": "boat"},
	{"id": "beach", "name": "Crystal Beach", "kind": "beach", "pos": Vector3(-500, 0, 1300), "district": "waterfront", "icon": "beach"},
	{"id": "resort", "name": "Yuki Onsen Resort", "kind": "resort", "pos": Vector3(-1450, 0, -1750), "district": "mountain", "icon": "resort"},
	{"id": "observatory", "name": "Hoshi Observatory", "kind": "observatory", "pos": Vector3(-980, 0, -1420), "district": "mountain", "icon": "tower"},
	{"id": "school", "name": "Sunrise Academy", "kind": "school", "pos": Vector3(1300, 0, -180), "district": "residential", "icon": "school"},
	{"id": "community", "name": "Aoi Community Centre", "kind": "community", "pos": Vector3(1150, 0, 260), "district": "residential", "icon": "home"},
	{"id": "abyss", "name": "Abyss City Dome", "kind": "underwater", "pos": Vector3(0, UNDERWATER_Y, 1900), "district": "underwater", "icon": "water"},
	{"id": "orbital", "name": "Orbital Station Hikari", "kind": "orbital", "pos": Vector3(0, ORBITAL_HEIGHT, 0), "district": "orbital", "icon": "orbit"},
]

const MANSIONS := [
	{
		"id": "sakura", "name": "Sakura Glass Residence", "style": "glass",
		"pos": Vector3(1250, 0, -650), "yaw": 25.0, "price": 0,
		"district": "residential", "desc": "A modern glass mansion wrapped in cherry garden terraces.",
	},
	{
		"id": "orchid", "name": "Orchid Smart Palace", "style": "smart",
		"pos": Vector3(1680, 0, -520), "yaw": -15.0, "price": 265000,
		"district": "residential", "desc": "Fully automated smart mansion with 5 floors and a sky garage.",
	},
	{
		"id": "hikari", "name": "Hikari Cliff House", "style": "mountain",
		"pos": Vector3(-1310, 0, -1620), "yaw": 40.0, "price": 310000,
		"district": "mountain", "desc": "Mountain luxury mansion with heated onsen terraces.",
	},
	{
		"id": "azure", "name": "Azure Bay Manor", "style": "waterfront",
		"pos": Vector3(760, 0, 1290), "yaw": -110.0, "price": 355000,
		"district": "waterfront", "desc": "Waterfront estate with private beach, marina and pool deck.",
	},
	{
		"id": "zephyr", "name": "Zephyr Sky Villa", "style": "sky",
		"pos": Vector3(520, 240, -700), "yaw": 0.0, "price": 480000,
		"district": "residential", "desc": "Sky mansion floating above Aoi Heights with rooftop pads.",
	},
	{
		"id": "kaze", "name": "Kaze Retreat", "style": "japanese",
		"pos": Vector3(-1720, 0, -2080), "yaw": 10.0, "price": 295000,
		"district": "mountain", "desc": "Futuristic Japanese-inspired mansion with zen gardens.",
	},
]

const SHOP_ITEMS := [
	{"id": "coffee", "name": "Nebula Latte", "price": 120, "kind": "food", "desc": "Warm latte with galaxy foam."},
	{"id": "ramen", "name": "Supernova Ramen", "price": 260, "kind": "food", "desc": "Spicy ramen bowl served in Sakura Ramen."},
	{"id": "sushi", "name": "Holo Sushi Set", "price": 420, "kind": "food", "desc": "Twelve piece holographic presentation set."},
	{"id": "jacket", "name": "Neo-Tokyo Jacket", "price": 1800, "kind": "outfit", "desc": "Limited edition neon jacket."},
	{"id": "drone", "name": "Companion Drone", "price": 2600, "kind": "tech", "desc": "A small hovering companion that follows you."},
	{"id": "sofa", "name": "Cloud Sofa", "price": 2200, "kind": "furniture", "desc": "Floating smart sofa for your mansion."},
	{"id": "piano", "name": "Holo Piano", "price": 3400, "kind": "furniture", "desc": "Self-playing holographic piano."},
	{"id": "aquarium", "name": "Abyss Aquarium", "price": 4100, "kind": "furniture", "desc": "Living aquarium of Abyss City fish."},
	{"id": "painting", "name": "Galaxy Painting", "price": 1500, "kind": "decor", "desc": "Projected nebula artwork."},
	{"id": "plant", "name": "Sky Garden Plant", "price": 340, "kind": "decor", "desc": "Bioluminescent house plant."},
	{"id": "lights", "name": "Aurora Light Strip", "price": 900, "kind": "decor", "desc": "Colour cycling ambient light strip."},
	{"id": "kitchen", "name": "Smart Kitchen Pod", "price": 5600, "kind": "furniture", "desc": "Auto-cooking kitchen module."},
]

const VEHICLES := [
	{"id": "skyrider", "name": "Skyrider Mk II", "price": 0, "speed": 62.0, "handling": 1.0, "desc": "Balanced civilian flyer."},
	{"id": "aether", "name": "Aether GT", "price": 42000, "speed": 84.0, "handling": 0.85, "desc": "Twin-turbine sport flyer."},
	{"id": "kaze", "name": "Kaze Sport", "price": 68000, "speed": 98.0, "handling": 0.7, "desc": "Anime racing hero machine."},
	{"id": "titan", "name": "Titan Hauler", "price": 31000, "speed": 48.0, "handling": 0.6, "desc": "Heavy cargo lifter with huge hold."},
	{"id": "lotus", "name": "Lotus Lux", "price": 96000, "speed": 74.0, "handling": 1.15, "desc": "Hand-polished luxury cruiser."},
]


static func district_by_id(id: String) -> Dictionary:
	for d in DISTRICTS:
		if d["id"] == id:
			return d
	return DISTRICTS[0]


static func district_at(pos: Vector3) -> Dictionary:
	if pos.y > 1000.0:
		return district_by_id("orbital")
	if pos.y < -20.0 and pos.z > 1500.0:
		return district_by_id("underwater")
	var best: Dictionary = DISTRICTS[1]
	var best_score := INF
	for d in DISTRICTS:
		if d["id"] in ["underwater", "orbital"]:
			continue
		var center: Vector3 = d["center"]
		var size: Vector2 = d["size"]
		var dx := absf(pos.x - center.x) / (size.x * 0.5)
		var dz := absf(pos.z - center.z) / (size.y * 0.5)
		var score := maxf(dx, dz)
		if score < best_score:
			best_score = score
			best = d
	return best


static func landmark_by_id(id: String) -> Dictionary:
	for l in LANDMARKS:
		if l["id"] == id:
			return l
	return {}


static func mansion_by_id(id: String) -> Dictionary:
	for m in MANSIONS:
		if m["id"] == id:
			return m
	return {}


static func item_by_id(id: String) -> Dictionary:
	for i in SHOP_ITEMS:
		if i["id"] == id:
			return i
	return {}


static func vehicle_by_id(id: String) -> Dictionary:
	for v in VEHICLES:
		if v["id"] == id:
			return v
	return VEHICLES[0]


## Ground height for any world position (city is flat, mountains rise).
static func terrain_height(x: float, z: float) -> float:
	var h := 0.0
	# Hoshizora Peaks
	if z < -850.0:
		var dx := (x + 1150.0) / 1150.0
		var dz := (z + 1950.0) / 1050.0
		var d := sqrt(dx * dx + dz * dz)
		var falloff := clampf(1.0 - d, 0.0, 1.0)
		if falloff > 0.0:
			h += pow(falloff, 1.75) * 430.0
			h += sin(x * 0.011) * cos(z * 0.009) * 26.0 * falloff
			h += sin(x * 0.04 + z * 0.02) * 7.0 * falloff
	# Ocean basin south of the waterfront
	if z > 1450.0:
		var t := clampf((z - 1450.0) / 260.0, 0.0, 1.0)
		var deep := clampf((z - 1550.0) / 500.0, 0.0, 1.0)
		h -= t * 3.0
		h -= deep * 78.0
		if absf(x) > 1500.0:
			h += minf((absf(x) - 1500.0) * 0.05, 40.0)
	# Flatten the underwater city plateau
	if z > 1700.0 and z < 2150.0 and absf(x) < 420.0:
		h = minf(h, UNDERWATER_Y - 22.0)
	# Spaceport plateau stays flat
	if x > 1050.0 and z > 1000.0 and z < 1600.0:
		h = maxf(h, 0.0)
		if z > 1450.0:
			h = 0.0
	return h


static func is_water(x: float, z: float) -> bool:
	return z > 1520.0 and terrain_height(x, z) < SEA_LEVEL


static func district_center(id: String) -> Vector3:
	return district_by_id(id)["center"]
