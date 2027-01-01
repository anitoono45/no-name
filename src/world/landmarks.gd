extends RefCounted
## landmarks.gd - hand-authored signature buildings for the world.

const Geo = preload("res://src/core/geo.gd")
const MatLib = preload("res://src/core/mat_lib.gd")
const Util = preload("res://src/core/util.gd")
const Props = preload("res://src/world/props.gd")
const Buildings = preload("res://src/world/buildings.gd")
const Terrain = preload("res://src/world/terrain.gd")
const WorldData = preload("res://src/core/world_data.gd")


static func build(batch, lm: Dictionary, rng: RandomNumberGenerator) -> void:
	var pos: Vector3 = lm["pos"]
	match str(lm["kind"]):
		"mall":
			_mall(batch, pos, rng)
		"space_elevator":
			_space_elevator(batch, pos, rng)
		"office":
			Buildings.curved_tower(batch, pos, 30.0, 320.0, "facade_violet", rng)
			Buildings.curved_tower(batch, pos + Vector3(62, 0, 24), 18.0, 220.0, "facade_cyan", rng)
			batch.add_poi(pos + Vector3(0, 6, 0), "enter", "Aetheris Tower", {"interior": "office"})
		"university":
			_university(batch, pos, rng)
		"hospital":
			_hospital(batch, pos, rng)
		"stadium":
			_stadium(batch, pos, rng)
		"hotel":
			_hotel(batch, pos, rng)
		"restaurant":
			_restaurant(batch, pos, rng)
		"park":
			Buildings.park_plot(batch, pos, Vector2(120, 110), rng)
			batch.add_poi(pos, "info", "Central Sky Park")
		"factory":
			Buildings.factory(batch, pos, Vector2(90, 64), rng)
			Buildings.factory(batch, pos + Vector3(110, 0, 40), Vector2(60, 44), rng, 90.0)
			batch.add_poi(pos, "enter", "Mecha Works", {"interior": "factory"})
		"lab":
			_lab(batch, pos, rng)
		"warehouse":
			Buildings.warehouse(batch, pos, Vector2(80, 52), rng)
			Props.container(batch, pos + Vector3(50, 0, 34), 15.0)
			Props.container(batch, pos + Vector3(58, 0, 34), 15.0, "metal")
		"spaceport":
			_spaceport(batch, pos, rng)
		"launchpad":
			_launchpad(batch, pos, rng)
		"marina":
			_marina(batch, pos, rng)
		"beach":
			_beach(batch, pos, rng)
		"resort":
			_resort(batch, pos, rng)
		"observatory":
			_observatory(batch, pos, rng)
		"school":
			_school(batch, pos, rng)
		"community":
			Buildings.house(batch, pos, Vector2(34, 24), rng, 0.0, true)
			Buildings.park_plot(batch, pos + Vector3(52, 0, 0), Vector2(52, 44), rng)
		"underwater":
			_underwater(batch, pos, rng)
		"orbital":
			_orbital(batch, pos, rng)
		_:
			Buildings.tower(batch, pos, Vector2(38, 38), 120.0, "facade_cyan", rng)


# ---------------------------------------------------------------------------
static func _mall(batch, pos: Vector3, rng: RandomNumberGenerator) -> void:
	var facade = batch.geo("facade_white", MatLib.m("facade_white"))
	var glass = batch.geo("glass", MatLib.m("glass"), false)
	var metal = batch.geo("metal", MatLib.m("metal_dark"))
	var neon = batch.geo("neon_pink", MatLib.m("neon_pink"), false)
	var w := 130.0
	var d := 96.0
	var h := 30.0
	# main volume with a glass atrium drum
	facade.add_box(Util.xf(pos + Vector3(0, h * 0.5, 0)), Vector3(w, h, d), 1.0, Vector2(0, 0))
	glass.add_box(Util.xf(pos + Vector3(0, h * 0.5, 0)), Vector3(w * 1.005, h * 0.86, d * 1.005))
	metal.add_box(Util.xf(pos + Vector3(0, h + 0.6, 0)), Vector3(w * 1.04, 1.2, d * 1.04))
	neon.add_box(Util.xf(pos + Vector3(0, h + 1.3, 0)), Vector3(w * 1.05, 0.22, d * 1.05))
	# atrium
	glass.add_cyl(Util.xf(pos + Vector3(0, h, 0)), 22.0, 15.0, 16.0, 14, true)
	neon.add_ring(pos + Vector3(0, h + 16.2, 0), 13.0, 15.4, 20)
	# corner turrets
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var corner := pos + Vector3(sx * w * 0.42, 0, sz * d * 0.42)
			facade.add_cyl(Util.xf(corner), 9.0, 6.0, h + 12.0, 10, true)
			neon.add_ring(corner + Vector3(0, h + 12.4, 0), 5.0, 6.2, 12)
	# entrance canopy and doors
	metal.add_box(Util.xf(pos + Vector3(0, 7.0, d * 0.5 + 4.0)), Vector3(30.0, 1.0, 9.0))
	neon.add_box(Util.xf(pos + Vector3(0, 7.6, d * 0.5 + 8.0)), Vector3(30.0, 0.3, 0.4))
	batch.add_door(pos + Vector3(0, 0, d * 0.5 + 0.6), 0.0, 8.0, 5.0, "building", {"interior": "mall"})
	# holo billboards on the facade
	Props.holo_billboard(batch, pos + Vector3(-34, 12, d * 0.5 + 0.8), 0.0, 16.0, 9.0, "holo_pink")
	Props.holo_billboard(batch, pos + Vector3(34, 12, d * 0.5 + 0.8), 0.0, 16.0, 9.0, "holo_cyan")
	Props.screen_billboard(batch, pos + Vector3(w * 0.5 + 0.8, 10, 0), 90.0, 22.0, 12.0)
	batch.add_collider(pos + Vector3(0, h * 0.5, 0), Vector3(w, h, d))
	batch.add_poi(pos + Vector3(0, 0, d * 0.5 + 8.0), "interior", "Nova Galleria", {"interior": "mall"})
	for i in range(8):
		Props.tree(batch, pos + Vector3(rng.randf_range(-60.0, 60.0), 0, d * 0.5 + rng.randf_range(12.0, 22.0)), 1.2, "sakura")


static func _space_elevator(batch, pos: Vector3, rng: RandomNumberGenerator) -> void:
	var facade = batch.geo("facade_white", MatLib.m("facade_white"))
	var metal = batch.geo("metal", MatLib.m("metal"))
	var dark = batch.geo("metal_dark", MatLib.m("metal_dark"))
	var glass = batch.geo("glass", MatLib.m("glass"), false)
	var neon = batch.geo("neon_cyan", MatLib.m("neon_cyan"), false)
	var neon2 = batch.geo("neon_purple", MatLib.m("neon_purple"), false)
	# terminal base
	facade.add_cyl(Util.xf(pos), 46.0, 38.0, 22.0, 16, true)
	glass.add_cyl(Util.xf(pos + Vector3(0, 4, 0)), 46.2, 45.0, 12.0, 16, false)
	metal.add_cyl(Util.xf(pos + Vector3(0, 22, 0)), 40.0, 34.0, 3.0, 16, true)
	neon.add_ring(pos + Vector3(0, 22.2, 0), 33.0, 36.0, 24)
	# main tower
	var height := 1000.0
	dark.add_cyl(Util.xf(pos + Vector3(0, 24, 0)), 15.0, 9.0, height, 12, false)
	for i in range(10):
		var y := 24.0 + float(i) * height / 10.0
		var r := lerpf(15.0, 9.0, float(i) / 10.0)
		neon.add_ring(pos + Vector3(0, y, 0), r * 0.95, r * 1.12, 14)
		if i % 3 == 0:
			metal.add_cyl(Util.xf(pos + Vector3(0, y, 0)), r * 2.4, r * 2.4, 1.4, 12, true)
			neon2.add_ring(pos + Vector3(0, y + 1.5, 0), r * 2.0, r * 2.4, 16)
	# support cables
	for i in range(6):
		var a := TAU * float(i) / 6.0
		var foot := pos + Vector3(cos(a) * 74.0, 0, sin(a) * 74.0)
		metal.add_beam(foot, pos + Vector3(0, 24.0 + height * 0.7, 0), 0.9, 5)
		metal.add_cyl(Util.xf(foot), 2.4, 1.6, 26.0, 6, true)
	# entrance
	batch.add_door(pos + Vector3(0, 0, 47.0), 0.0, 10.0, 7.0, "building", {"interior": "elevator_terminal"})
	batch.add_poi(pos + Vector3(0, 0, 56.0), "elevator", "Ascension Spire", {})
	batch.add_collider(pos + Vector3(0, 11, 0), Vector3(92, 22, 92))
	Props.holo_billboard(batch, pos + Vector3(-30, 14, 40), 20.0, 18.0, 10.0, "holo_cyan")
	for i in range(6):
		Props.tree(batch, pos + Vector3(rng.randf_range(-70.0, 70.0), 0, 62.0 + rng.randf_range(0.0, 14.0)), 1.3, "sakura")


static func _university(batch, pos: Vector3, rng: RandomNumberGenerator) -> void:
	var facade = batch.geo("facade_white", MatLib.m("facade_white"))
	var glass = batch.geo("glass", MatLib.m("glass"), false)
	var neon = batch.geo("neon_purple", MatLib.m("neon_purple"), false)
	facade.add_box(Util.xf(pos + Vector3(0, 11, 0)), Vector3(96, 22, 62), 1.0, Vector2(0, 0))
	glass.add_box(Util.xf(pos + Vector3(0, 12, 31.5)), Vector3(80, 12, 0.4))
	facade.add_box(Util.xf(pos + Vector3(0, 32, 0)), Vector3(40, 24, 34), 1.0, Vector2(0, 22))
	neon.add_box(Util.xf(pos + Vector3(0, 44.4, 0)), Vector3(41, 0.4, 35))
	facade.add_pyramid(pos + Vector3(0, 44, 0), Vector2(40, 34), 12.0)
	neon.add_beam(pos + Vector3(-38, 0, 40), pos + Vector3(-38, 22, 40), 0.3, 5)
	batch.add_door(pos + Vector3(0, 0, 31.6), 0.0, 6.0, 4.4, "building", {"interior": "university"})
	batch.add_collider(pos + Vector3(0, 11, 0), Vector3(96, 22, 62))
	batch.add_poi(pos + Vector3(0, 0, 38.0), "interior", "Stellar University", {"interior": "university"})
	for i in range(8):
		Props.tree(batch, pos + Vector3(rng.randf_range(-70.0, 70.0), 0, 46.0 + rng.randf_range(0.0, 24.0)), 1.3, "green")
	for i in range(4):
		Props.bench(batch, pos + Vector3(-40.0 + float(i) * 26.0, 0, 52.0), 0.0)


static func _hospital(batch, pos: Vector3, rng: RandomNumberGenerator) -> void:
	var facade = batch.geo("facade_white", MatLib.m("facade_white"))
	var glass = batch.geo("glass", MatLib.m("glass"), false)
	var neon = batch.geo("neon_cyan", MatLib.m("neon_cyan"), false)
	var red = batch.geo("neon_red", MatLib.m("neon_red"), false)
	facade.add_box(Util.xf(pos + Vector3(0, 24, 0)), Vector3(72, 48, 54), 1.0, Vector2(0, 0))
	glass.add_box(Util.xf(pos + Vector3(0, 24, 27.2)), Vector3(60, 40, 0.3))
	facade.add_box(Util.xf(pos + Vector3(0, 58, 0)), Vector3(44, 20, 34), 1.0, Vector2(0, 48))
	neon.add_ring(pos + Vector3(0, 48.3, 0), 24.0, 27.0, 18)
	# medical cross
	red.add_box(Util.xf(pos + Vector3(0, 62, 17.4)), Vector3(12.0, 3.4, 0.5))
	red.add_box(Util.xf(pos + Vector3(0, 62, 17.4)), Vector3(3.4, 12.0, 0.5))
	batch.add_door(pos + Vector3(0, 0, 27.6), 0.0, 7.0, 4.6, "building", {"interior": "hospital"})
	batch.add_collider(pos + Vector3(0, 24, 0), Vector3(72, 48, 54))
	batch.add_poi(pos + Vector3(0, 0, 34.0), "interior", "Aurora Medical Center", {"interior": "hospital"})
	Props.holo_billboard(batch, pos + Vector3(18, 8, 28.5), 0.0, 10.0, 7.0, "holo_cyan")


static func _stadium(batch, pos: Vector3, rng: RandomNumberGenerator) -> void:
	var shell = batch.geo("facade_dark", MatLib.m("facade_dark"))
	var neon = batch.geo("neon_purple", MatLib.m("neon_purple"), false)
	var neon2 = batch.geo("neon_cyan", MatLib.m("neon_cyan"), false)
	var grass = batch.geo("grass", MatLib.m("grass"))
	grass.add_plane(pos + Vector3(0, 0.1, 0), Vector2(90, 60), 1.0)
	# elliptical bowl approximated with segments
	var segs := 28
	var rx := 105.0
	var rz := 74.0
	for i in range(segs):
		var a0 := TAU * float(i) / float(segs)
		var a1 := TAU * float(i + 1) / float(segs)
		var p0 := pos + Vector3(cos(a0) * rx, 0, sin(a0) * rz)
		var p1 := pos + Vector3(cos(a1) * rx, 0, sin(a1) * rz)
		var center0 := pos + Vector3(cos(a0) * (rx - 22.0), 0, sin(a0) * (rz - 18.0))
		var center1 := pos + Vector3(cos(a1) * (rx - 22.0), 0, sin(a1) * (rz - 18.0))
		var n := (p0 - center0).normalized()
		shell.add_box(Util.xf((p0 + center0) * 0.5 + Vector3(0, 13, 0), rad_to_deg(atan2(n.x, n.z))), Vector3(22.0, 26.0, p0.distance_to(p1) + 2.0))
		shell.add_box(Util.xf((p1 + center1) * 0.5 + Vector3(0, 27, 0), rad_to_deg(atan2(n.x, n.z))), Vector3(10.0, 4.0, p0.distance_to(p1) + 2.0))
		neon.add_box(Util.xf(p0 + Vector3(0, 27.0, 0)), Vector3(2.0, 0.4, 2.0))
		neon2.add_box(Util.xf(p0 + Vector3(0, 1.0, 0)), Vector3(1.6, 0.3, p0.distance_to(p1)))
	# floodlights
	for i in range(6):
		var a := TAU * float(i) / 6.0
		var p := pos + Vector3(cos(a) * (rx + 12.0), 0, sin(a) * (rz + 12.0))
		var metal = batch.geo("metal", MatLib.m("metal"))
		metal.add_cyl(Util.xf(p), 1.2, 0.8, 42.0, 6, true)
		var glow = batch.geo("neon_white", MatLib.m("neon_white"), false)
		glow.add_box(Util.xf(p + Vector3(0, 43.0, 0)), Vector3(6.0, 2.0, 3.0))
	batch.add_collider(pos, Vector3(rx * 2.0, 28.0, rz * 2.0))
	batch.add_poi(pos + Vector3(0, 0, rz + 16.0), "info", "Holo Arena")


static func _hotel(batch, pos: Vector3, rng: RandomNumberGenerator) -> void:
	var facade = batch.geo("facade_rose", MatLib.m("facade_rose"))
	var glass = batch.geo("glass", MatLib.m("glass"), false)
	var neon = batch.geo("neon_pink", MatLib.m("neon_pink"), false)
	var h := 190.0
	facade.add_box(Util.xf(pos + Vector3(0, h * 0.5, 0)), Vector3(58, h, 44), 1.0, Vector2(0, 0))
	glass.add_box(Util.xf(pos + Vector3(0, h * 0.5, 22.2)), Vector3(48, h * 0.94, 0.4))
	for i in range(9):
		var y := 14.0 + float(i) * 19.0
		neon.add_box(Util.xf(pos + Vector3(0, y, 0)), Vector3(60, 0.3, 46))
	facade.add_box(Util.xf(pos + Vector3(0, h + 6, 0)), Vector3(40, 12, 32), 1.0, Vector2(0, h))
	neon.add_ring(pos + Vector3(0, h + 12.4, 0), 12.0, 15.0, 16)
	facade.add_pyramid(pos + Vector3(0, h + 12, 0), Vector2(30, 24), 10.0)
	batch.add_door(pos + Vector3(0, 0, 22.6), 0.0, 7.0, 4.6, "building", {"interior": "hotel"})
	batch.add_collider(pos + Vector3(0, h * 0.5, 0), Vector3(58, h, 44))
	batch.add_poi(pos + Vector3(0, 0, 30.0), "interior", "Neon Lotus Hotel", {"interior": "hotel"})
	Props.holo_billboard(batch, pos + Vector3(0, 26, 23.0), 0.0, 20.0, 12.0, "holo_pink")


static func _restaurant(batch, pos: Vector3, rng: RandomNumberGenerator) -> void:
	var facade = batch.geo("facade_residential", MatLib.m("facade_residential"))
	var glass = batch.geo("glass", MatLib.m("glass"), false)
	var neon = batch.geo("neon_amber", MatLib.m("neon_amber"), false)
	var wood = batch.geo("wood", MatLib.m("wood"))
	facade.add_box(Util.xf(pos + Vector3(0, 3.6, 0)), Vector3(26, 7.2, 20), 1.0, Vector2(0, 0))
	glass.add_box(Util.xf(pos + Vector3(0, 4.0, 10.2)), Vector3(20, 4.0, 0.3))
	facade.add_box(Util.xf(pos + Vector3(0, 7.8, 0)), Vector3(28, 1.2, 22))
	neon.add_box(Util.xf(pos + Vector3(0, 8.6, 10.6)), Vector3(22, 0.5, 0.4))
	neon.add_box(Util.xf(pos + Vector3(0, 6.2, 10.4)), Vector3(9, 0.3, 0.3))
	# outdoor terrace
	for i in range(4):
		wood.add_cyl(Util.xf(pos + Vector3(-9.0 + float(i) * 6.0, 0, 16.0)), 0.9, 0.9, 0.75, 8, true)
	Props.holo_billboard(batch, pos + Vector3(13.5, 0, 6), 90.0, 8.0, 5.0, "holo_gold")
	batch.add_door(pos + Vector3(0, 0, 10.4), 0.0, 4.0, 3.4, "building", {"interior": "restaurant"})
	batch.add_collider(pos + Vector3(0, 3.6, 0), Vector3(26, 7.2, 20))
	batch.add_poi(pos + Vector3(0, 0, 16.0), "interior", "Sakura Ramen", {"interior": "restaurant"})


static func _lab(batch, pos: Vector3, rng: RandomNumberGenerator) -> void:
	var facade = batch.geo("facade_teal", MatLib.m("facade_teal"))
	var glass = batch.geo("glass_dome", MatLib.m("glass_dome"), false)
	var neon = batch.geo("neon_green", MatLib.m("neon_green"), false)
	facade.add_cyl(Util.xf(pos), 34.0, 30.0, 26.0, 16, true)
	glass.add_sphere(Util.xf(pos + Vector3(0, 26, 0), 0.0, Vector3(1.0, 0.7, 1.0)), 30.0, 16, 10)
	neon.add_ring(pos + Vector3(0, 26.2, 0), 28.0, 31.0, 22)
	facade.add_box(Util.xf(pos + Vector3(48, 9, 16)), Vector3(40, 18, 40), 1.0, Vector2(0, 0))
	neon.add_box(Util.xf(pos + Vector3(48, 18.4, 16)), Vector3(41, 0.4, 41))
	batch.add_door(pos + Vector3(0, 0, 34.0), 0.0, 5.0, 4.0, "building", {"interior": "lab"})
	batch.add_collider(pos + Vector3(0, 13, 0), Vector3(66, 26, 66))
	batch.add_poi(pos + Vector3(0, 0, 40.0), "interior", "Quantum Labs", {"interior": "lab"})
	Props.pipe(batch, pos + Vector3(-20, 2, 26), pos + Vector3(20, 2, 26), 0.4)


static func _spaceport(batch, pos: Vector3, rng: RandomNumberGenerator) -> void:
	var facade = batch.geo("facade_white", MatLib.m("facade_white"))
	var glass = batch.geo("glass", MatLib.m("glass"), false)
	var metal = batch.geo("metal", MatLib.m("metal_dark"))
	var neon = batch.geo("neon_cyan", MatLib.m("neon_cyan"), false)
	var w := 150.0
	var d := 84.0
	var h := 26.0
	facade.add_box(Util.xf(pos + Vector3(0, h * 0.5, 0)), Vector3(w, h, d), 1.0, Vector2(0, 0))
	# barrel vault roof
	for i in range(9):
		var t := float(i) / 8.0
		var y := h + sin(t * PI) * 16.0
		metal.add_box(Util.xf(pos + Vector3(-w * 0.5 + t * w, y, 0)), Vector3(w / 8.0 + 0.6, 0.8, d * 1.04))
	glass.add_box(Util.xf(pos + Vector3(0, h * 0.5 + 2, d * 0.5 + 0.3)), Vector3(w * 0.7, h * 0.7, 0.4))
	neon.add_box(Util.xf(pos + Vector3(0, h + 1.0, d * 0.52)), Vector3(w * 0.98, 0.3, 0.4))
	# control tower
	facade.add_cyl(Util.xf(pos + Vector3(-w * 0.62, 0, -d * 0.7)), 9.0, 6.0, 62.0, 10, true)
	glass.add_cyl(Util.xf(pos + Vector3(-w * 0.62, 58, -d * 0.7)), 12.0, 12.0, 10.0, 12, true)
	neon.add_ring(pos + Vector3(-w * 0.62, 68.4, -d * 0.7), 11.0, 12.4, 14)
	# hangars
	Buildings.warehouse(batch, pos + Vector3(w * 0.62, 0, -d * 0.6), Vector2(56, 42), rng, 0.0)
	Buildings.warehouse(batch, pos + Vector3(w * 0.62 + 62, 0, -d * 0.6), Vector2(50, 38), rng, 0.0)
	batch.add_door(pos + Vector3(0, 0, d * 0.5 + 0.5), 0.0, 12.0, 8.0, "building", {"interior": "spaceport"})
	batch.add_collider(pos + Vector3(0, h * 0.5, 0), Vector3(w, h, d))
	batch.add_poi(pos + Vector3(0, 0, d * 0.5 + 12.0), "interior", "Stardust Terminal", {"interior": "spaceport"})
	Props.holo_billboard(batch, pos + Vector3(-30, 12, d * 0.5 + 1.0), 0.0, 16.0, 9.0, "holo_cyan")
	Props.holo_billboard(batch, pos + Vector3(30, 12, d * 0.5 + 1.0), 0.0, 16.0, 9.0, "holo_purple")


static func _launchpad(batch, pos: Vector3, rng: RandomNumberGenerator) -> void:
	var concrete = batch.geo("concrete", MatLib.m("concrete"))
	var metal = batch.geo("metal", MatLib.m("metal_dark"))
	var neon = batch.geo("neon_amber", MatLib.m("neon_amber"), false)
	var white = batch.geo("neon_white", MatLib.m("neon_white"), false)
	concrete.add_cyl(Util.xf(pos), 46.0, 46.0, 2.0, 24, true)
	neon.add_ring(pos + Vector3(0, 2.1, 0), 30.0, 34.0, 28)
	neon.add_ring(pos + Vector3(0, 2.1, 0), 12.0, 15.0, 20)
	# rocket
	var rb := Vector3(0, 2, 0)
	white.add_cyl(Util.xf(pos + rb), 5.0, 5.0, 52.0, 12, true)
	white.add_cyl(Util.xf(pos + rb + Vector3(0, 52, 0)), 5.0, 0.4, 12.0, 12, true)
	metal.add_cyl(Util.xf(pos + rb + Vector3(0, -3.0, 0)), 6.4, 5.0, 6.0, 12, true)
	for i in range(4):
		var a := TAU * float(i) / 4.0
		metal.add_box(Util.xf(pos + rb + Vector3(cos(a) * 5.4, 6.0, sin(a) * 5.4)), Vector3(0.5, 12.0, 3.0))
	neon.add_box(Util.xf(pos + rb + Vector3(0, 34.0, 0)), Vector3(10.4, 0.6, 10.4))
	# gantry
	metal.add_box(Util.xf(pos + Vector3(16, 26, 0)), Vector3(3.0, 52.0, 3.0))
	metal.add_box(Util.xf(pos + Vector3(9, 46, 0)), Vector3(16.0, 2.0, 3.0))
	neon.add_beam(pos + Vector3(16, 4, 0), pos + Vector3(16, 52, 0), 0.25, 5)
	batch.add_collider(pos + Vector3(0, 1, 0), Vector3(92, 2, 92))
	batch.add_poi(pos + Vector3(0, 0, 60.0), "info", "Launch Complex A")


static func _marina(batch, pos: Vector3, rng: RandomNumberGenerator) -> void:
	var wood = batch.geo("wood", MatLib.m("wood"))
	var metal = batch.geo("metal", MatLib.m("metal_dark"))
	var neon = batch.geo("neon_cyan", MatLib.m("neon_cyan"), false)
	# quay
	var concrete = batch.geo("concrete", MatLib.m("concrete"))
	concrete.add_plane(pos + Vector3(0, 0.2, 0), Vector2(220, 40), 0.2)
	neon.add_box(Util.xf(pos + Vector3(0, 0.34, 20)), Vector3(220, 0.12, 0.4))
	# piers
	for i in range(4):
		var px := pos.x - 70.0 + float(i) * 46.0
		wood.add_box(Util.xf(Vector3(px, 0.5, pos.z + 56.0)), Vector3(7.0, 0.4, 72.0))
		for j in range(3):
			metal.add_cyl(Util.xf(Vector3(px - 3.0, -6.0, pos.z + 26.0 + float(j) * 24.0)), 0.5, 0.5, 7.0, 5, true)
		Props.boat(batch, Vector3(px + 8.0, 0.6, pos.z + 60.0), 0.0, 1.0)
		Props.boat(batch, Vector3(px - 8.0, 0.6, pos.z + 84.0), 180.0, 0.85)
	# harbour office
	Buildings.house(batch, pos + Vector3(-86, 0, -10), Vector2(20, 16), rng, 90.0, true)
	# sub elevator to Abyss City
	metal.add_cyl(Util.xf(pos + Vector3(88, 0, -8)), 9.0, 9.0, 14.0, 12, true)
	neon.add_ring(pos + Vector3(88, 14.2, -8), 8.0, 9.4, 16)
	batch.add_poi(pos + Vector3(88, 0, 4), "sub", "Abyss Sub Elevator", {})
	Props.tree(batch, pos + Vector3(-40, 0, -12), 1.4, "green")
	Props.tree(batch, pos + Vector3(-56, 0, -18), 1.2, "green")


static func _beach(batch, pos: Vector3, rng: RandomNumberGenerator) -> void:
	var sand = batch.geo("sand", MatLib.m("sand"))
	sand.add_plane(pos, Vector2(260, 120), 0.15)
	for i in range(10):
		Props.umbrella(batch, pos + Vector3(rng.randf_range(-110.0, 110.0), 0, rng.randf_range(-30.0, 30.0)))
	for i in range(6):
		Props.tree(batch, pos + Vector3(rng.randf_range(-110.0, 110.0), 0, rng.randf_range(-50.0, -20.0)), 1.6, "pine")
	# lifeguard tower
	var wood = batch.geo("wood", MatLib.m("wood"))
	wood.add_box(Util.xf(pos + Vector3(0, 3.0, 0)), Vector3(6.0, 0.4, 6.0))
	for sx in [-2.5, 2.5]:
		for sz in [-2.5, 2.5]:
			wood.add_cyl(Util.xf(pos + Vector3(sx, 0, sz)), 0.25, 0.25, 3.0, 5, true)
	wood.add_box(Util.xf(pos + Vector3(0, 4.6, 0)), Vector3(3.4, 2.8, 3.4))
	var neon = batch.geo("neon_pink", MatLib.m("neon_pink"), false)
	neon.add_box(Util.xf(pos + Vector3(0, 6.2, 0)), Vector3(3.6, 0.3, 3.6))


static func _resort(batch, pos: Vector3, rng: RandomNumberGenerator) -> void:
	var base_y := WorldData.terrain_height(pos.x, pos.z)
	var base := Vector3(pos.x, base_y, pos.z)
	var wood = batch.geo("wood", MatLib.m("wood"))
	var facade = batch.geo("facade_residential", MatLib.m("facade_residential"))
	var glass = batch.geo("glass", MatLib.m("glass"), false)
	var neon = batch.geo("neon_amber", MatLib.m("neon_amber"), false)
	# terrace platform
	wood.add_plane(base, Vector2(120, 90), 0.4)
	facade.add_box(Util.xf(base + Vector3(0, 6, 0)), Vector3(64, 12, 34), 1.0, Vector2(0, 0))
	facade.add_box(Util.xf(base + Vector3(0, 15, 0)), Vector3(52, 6, 28))
	facade.add_pyramid(base + Vector3(0, 18, 0), Vector2(58, 32), 9.0)
	glass.add_box(Util.xf(base + Vector3(0, 6.5, 17.2)), Vector3(50, 7.0, 0.3))
	neon.add_box(Util.xf(base + Vector3(0, 18.2, 16.6)), Vector3(40, 0.4, 0.3))
	# onsen pool
	var pool = batch.geo("pool", MatLib.m("pool"), false)
	pool.add_plane(base + Vector3(46, 0.6, 20), Vector2(30, 22), 0.4)
	var stone = batch.geo("stone", MatLib.m("stone"))
	stone.add_box(Util.xf(base + Vector3(46, 0.4, 9.4)), Vector3(30, 1.0, 1.6))
	stone.add_box(Util.xf(base + Vector3(46, 0.4, 30.6)), Vector3(30, 1.0, 1.6))
	batch.add_door(base + Vector3(0, 0, 17.4), 0.0, 5.0, 4.0, "building", {"interior": "resort"})
	batch.add_collider(base + Vector3(0, 6, 0), Vector3(64, 12, 34))
	batch.add_poi(base + Vector3(0, 0, 24.0), "interior", "Yuki Onsen Resort", {"interior": "resort"})
	for i in range(10):
		Props.tree(batch, base + Vector3(rng.randf_range(-55.0, 55.0), 0, rng.randf_range(-40.0, -20.0)), 1.4, "pine")


static func _observatory(batch, pos: Vector3, rng: RandomNumberGenerator) -> void:
	var base_y := WorldData.terrain_height(pos.x, pos.z)
	var base := Vector3(pos.x, base_y, pos.z)
	var metal = batch.geo("metal", MatLib.m("metal_dark"))
	var facade = batch.geo("facade_white", MatLib.m("facade_white"))
	var glass = batch.geo("glass_dome", MatLib.m("glass_dome"), false)
	var neon = batch.geo("neon_cyan", MatLib.m("neon_cyan"), false)
	facade.add_cyl(Util.xf(base), 16.0, 12.0, 40.0, 10, true)
	glass.add_sphere(Util.xf(base + Vector3(0, 40, 0), 0.0, Vector3(1.0, 0.8, 1.0)), 14.0, 14, 8)
	metal.add_ring(base + Vector3(0, 40.2, 0), 13.0, 15.0, 16)
	neon.add_ring(base + Vector3(0, 12.0, 0), 13.0, 14.4, 14)
	neon.add_ring(base + Vector3(0, 26.0, 0), 12.2, 13.4, 14)
	batch.add_door(base + Vector3(0, 0, 16.4), 0.0, 4.0, 3.6, "building", {"interior": "observatory"})
	batch.add_collider(base + Vector3(0, 20, 0), Vector3(32, 40, 32))
	batch.add_poi(base + Vector3(0, 0, 22.0), "interior", "Hoshi Observatory", {"interior": "observatory"})
	batch.add_pad(base + Vector3(0, 0.2, 30.0), 10.0, "Observatory Pad")


static func _school(batch, pos: Vector3, rng: RandomNumberGenerator) -> void:
	var facade = batch.geo("facade_white", MatLib.m("facade_white"))
	var glass = batch.geo("glass", MatLib.m("glass"), false)
	var neon = batch.geo("neon_cyan", MatLib.m("neon_cyan"), false)
	facade.add_box(Util.xf(pos + Vector3(0, 7, 0)), Vector3(70, 14, 44), 1.0, Vector2(0, 0))
	facade.add_box(Util.xf(pos + Vector3(0, 18, 0)), Vector3(54, 8, 34), 1.0, Vector2(0, 14))
	glass.add_box(Util.xf(pos + Vector3(0, 7.5, 22.2)), Vector3(60, 9, 0.3))
	neon.add_box(Util.xf(pos + Vector3(0, 14.3, 0)), Vector3(72, 0.3, 46))
	facade.add_pyramid(pos + Vector3(0, 22, 0), Vector2(54, 34), 8.0)
	batch.add_door(pos + Vector3(0, 0, 22.6), 0.0, 6.0, 4.2, "building", {"interior": "school"})
	batch.add_collider(pos + Vector3(0, 7, 0), Vector3(70, 14, 44))
	batch.add_poi(pos + Vector3(0, 0, 28.0), "interior", "Sunrise Academy", {"interior": "school"})
	# sports field
	var grass = batch.geo("grass", MatLib.m("grass"))
	grass.add_plane(pos + Vector3(66, 0.1, 10), Vector2(60, 40), 1.0)
	for i in range(5):
		Props.tree(batch, pos + Vector3(-40.0 + float(i) * 20.0, 0, 30.0), 1.1, "sakura")


static func _underwater(batch, pos: Vector3, rng: RandomNumberGenerator) -> void:
	var dome = batch.geo("glass_dome", MatLib.m("glass_dome"), false)
	var frame = batch.geo("metal", MatLib.m("metal"))
	var neon = batch.geo("neon_cyan", MatLib.m("neon_cyan"), false)
	var floor_mat = batch.geo("plaza", MatLib.m("plaza"))
	# main dome
	floor_mat.add_disc(pos, 62.0, 32)
	dome.add_sphere(Util.xf(pos + Vector3(0, 2, 0), 0.0, Vector3(1.0, 0.82, 1.0)), 62.0, 24, 14)
	for i in range(5):
		var y := 2.0 + float(i) * 12.0
		var r := sqrt(maxf(62.0 * 62.0 - pow((y - 2.0) / 0.82, 2.0), 1.0))
		neon.add_ring(pos + Vector3(0, y, 0), r - 1.0, r, 32)
	# support struts
	for i in range(8):
		var a := TAU * float(i) / 8.0
		frame.add_beam(pos + Vector3(cos(a) * 60.0, 0, sin(a) * 60.0), pos + Vector3(cos(a) * 8.0, 50.0, sin(a) * 8.0), 0.8, 5)
	# inner buildings
	for i in range(6):
		var a2 := TAU * float(i) / 6.0
		var bp := pos + Vector3(cos(a2) * 34.0, 0, sin(a2) * 34.0)
		frame.add_cyl(Util.xf(bp), 9.0, 7.0, 26.0, 8, true)
		neon.add_ring(bp + Vector3(0, 26.4, 0), 6.4, 7.4, 12)
	# tunnels
	for i in range(2):
		var a3 := PI * 0.5 + float(i) * PI
		var dir := Vector3(cos(a3), 0, sin(a3))
		frame.add_cyl(Util.xf(pos + dir * 88.0 + Vector3(0, 12, 0)), 10.0, 10.0, 60.0, 10, false)
		var b := Basis.looking_at(dir, Vector3.UP)
		var tube := Transform3D(b, pos + dir * 92.0)
		frame.add_box(tube.translated(Vector3(0, 12, 0)), Vector3(6.0, 6.0, 40.0))
		neon.add_ring(pos + dir * 92.0 + Vector3(0, 12, 0), 9.0, 10.6, 14)
	# entrance shaft to the surface
	frame.add_cyl(Util.xf(pos + Vector3(0, 0, 40)), 7.0, 7.0, 70.0, 10, false)
	neon.add_ring(pos + Vector3(0, 0, 40), 6.0, 7.4, 14)
	batch.add_poi(pos + Vector3(0, 0, 46.0), "sub", "Abyss City Dome", {})
	batch.add_poi(pos + Vector3(0, 0, 0), "interior", "Abyss Research Dome", {"interior": "underwater"})
	batch.add_collider(pos + Vector3(0, 10, 0), Vector3(120, 20, 120))


static func _orbital(batch, pos: Vector3, rng: RandomNumberGenerator) -> void:
	var hull = batch.geo("metal", MatLib.m("metal"))
	var dark = batch.geo("metal_dark", MatLib.m("metal_dark"))
	var neon = batch.geo("neon_cyan", MatLib.m("neon_cyan"), false)
	var white = batch.geo("facade_white", MatLib.m("facade_white"))
	# central hub
	hull.add_cyl(Util.xf(pos), 26.0, 26.0, 30.0, 16, true)
	white.add_cyl(Util.xf(pos + Vector3(0, 30, 0)), 16.0, 12.0, 18.0, 12, true)
	neon.add_ring(pos + Vector3(0, 30.2, 0), 24.0, 26.4, 20)
	# ring
	var ring_r := 96.0
	var segs := 40
	for i in range(segs):
		var a0 := TAU * float(i) / float(segs)
		var a1 := TAU * float(i + 1) / float(segs)
		var p0 := pos + Vector3(cos(a0) * ring_r, 0, sin(a0) * ring_r)
		var p1 := pos + Vector3(cos(a1) * ring_r, 0, sin(a1) * ring_r)
		var mid := (p0 + p1) * 0.5
		var yaw := rad_to_deg(atan2((p1 - p0).x, (p1 - p0).z))
		hull.add_box(Util.xf(mid, yaw), Vector3(16.0, 12.0, p0.distance_to(p1) * 1.1))
		if i % 4 == 0:
			white.add_cyl(Util.xf(mid + Vector3(0, 6, 0)), 7.0, 5.0, 14.0, 8, true)
			neon.add_ring(mid + Vector3(0, 20.2, 0), 6.0, 7.4, 12)
			dark.add_box(Util.xf(mid + Vector3(0, -9, 0)), Vector3(10.0, 6.0, 10.0))
	# spokes
	for i in range(4):
		var a := TAU * float(i) / 4.0
		var spoke_end := pos + Vector3(cos(a) * ring_r, 0, sin(a) * ring_r)
		hull.add_beam(pos + Vector3(cos(a) * 22.0, 0, sin(a) * 22.0), spoke_end, 3.4, 8)
	# solar arrays
	for i in range(2):
		var side := -1.0 if i == 0 else 1.0
		var panel_pos := pos + Vector3(side * 150.0, 24.0, 0)
		dark.add_box(Util.xf(panel_pos), Vector3(70.0, 0.6, 34.0))
		neon.add_box(Util.xf(panel_pos + Vector3(0, 0.5, 0)), Vector3(70.0, 0.2, 2.0))
		hull.add_beam(pos + Vector3(side * 26.0, 24.0, 0), panel_pos, 1.6, 6)
	# docking arms and landing pads
	for i in range(3):
		var a2 := TAU * float(i) / 3.0 + 0.4
		var pad_pos := pos + Vector3(cos(a2) * 130.0, -10.0, sin(a2) * 130.0)
		Props.landing_pad(batch, pad_pos, 16.0, "")
		hull.add_beam(pos + Vector3(cos(a2) * 20.0, -6.0, sin(a2) * 20.0), pad_pos + Vector3(0, 1.0, 0), 2.2, 6)
	# interior access door
	batch.add_poi(pos + Vector3(0, 0, 30.0), "interior", "Orbital Station Hikari", {"interior": "orbital"})
	batch.add_collider(pos, Vector3(60, 40, 60))
