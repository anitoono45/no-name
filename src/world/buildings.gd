extends RefCounted
## buildings.gd - procedural architecture. Every function writes into a
## chunk batch and registers colliders, doors and landing pads.

const Geo = preload("res://src/core/geo.gd")
const MatLib = preload("res://src/core/mat_lib.gd")
const Util = preload("res://src/core/util.gd")
const Props = preload("res://src/world/props.gd")

const FACADES := ["facade_violet", "facade_cyan", "facade_white", "facade_dark", "facade_rose", "facade_teal"]


static func _neon_key(rng: RandomNumberGenerator) -> String:
	return ["neon_cyan", "neon_purple", "neon_pink", "neon_blue"][rng.randi_range(0, 3)]


static func _interior_name(kind: String, rng: RandomNumberGenerator) -> String:
	match kind:
		"office":
			return ["Aetheris Tower", "Nexus Business Park", "Cloudline Offices"][rng.randi_range(0, 2)]
		"commercial":
			return ["Nova Galleria Annex", "Lumen Shopping Deck", "Prism Arcade"][rng.randi_range(0, 2)]
		"apartment":
			return ["Sakura Heights", "Riverside Residences", "Neon Court Apartments"][rng.randi_range(0, 2)]
		"house":
			return "Residence"
		"factory":
			return ["Mecha Works Plant", "Orbital Foundry", "Kurogane Fabrication"][rng.randi_range(0, 2)]
		"mall":
			return "Nova Galleria"
		_:
			return "Building Lobby"


static func tower(batch, base: Vector3, footprint: Vector2, height: float, mat_key: String,
		rng: RandomNumberGenerator, yaw := 0.0, interior_kind := "") -> void:
	var facade = batch.geo(mat_key, MatLib.m(mat_key))
	var glass = batch.geo("glass", MatLib.m("glass"), false)
	var neon = batch.geo(_neon_key(rng), MatLib.m(_neon_key(rng)), false)
	var metal = batch.geo("metal_dark", MatLib.m("metal_dark"))
	var w := footprint.x
	var d := footprint.y
	var podium_h := clampf(height * 0.1, 7.0, 16.0)

	facade.add_box(Util.xf(base + Vector3(0, podium_h * 0.5, 0), yaw), Vector3(w * 1.22, podium_h, d * 1.22), 1.0, Vector2(0, 0))
	glass.add_box(Util.xf(base + Vector3(0, 2.6, 0), yaw), Vector3(w * 1.24, 5.2, d * 1.24))
	# podium canopy
	metal.add_box(Util.xf(base + Vector3(0, podium_h + 0.4, 0), yaw), Vector3(w * 1.34, 0.8, d * 1.34))
	neon.add_box(Util.xf(base + Vector3(0, podium_h + 0.85, 0), yaw), Vector3(w * 1.36, 0.2, d * 1.36))

	var segments := 2 + rng.randi_range(0, 2)
	var y := podium_h
	var cw := w
	var cd := d
	var seg_h := (height - podium_h) / float(segments)
	for i in range(segments):
		facade.add_box(Util.xf(base + Vector3(0, y + seg_h * 0.5, 0), yaw), Vector3(cw, seg_h, cd), 1.0, Vector2(0, y))
		metal.add_box(Util.xf(base + Vector3(0, y + seg_h + 0.25, 0), yaw), Vector3(cw * 1.04, 0.5, cd * 1.04))
		# Two glowing corner strips per segment.
		var corn_a := Vector3(cw * 0.5, y + seg_h * 0.5, cd * 0.5)
		var corn_b := Vector3(-cw * 0.5, y + seg_h * 0.5, cd * 0.5)
		neon.add_box(Util.xf(base + corn_a, yaw), Vector3(0.34, seg_h, 0.34))
		neon.add_box(Util.xf(base + corn_b, yaw), Vector3(0.34, seg_h, 0.34))
		batch.add_collider(base + Vector3(0, y + seg_h * 0.5, 0), Vector3(cw, seg_h, cd), yaw)
		y += seg_h
		cw *= rng.randf_range(0.78, 0.92)
		cd *= rng.randf_range(0.78, 0.92)

	# Crown
	var top_y := base.y + height
	if rng.randf() < 0.45:
		facade.add_pyramid(base + Vector3(0, height, 0), Vector2(cw, cd), rng.randf_range(8.0, 26.0))
	var neon_ring = batch.geo("neon_white", MatLib.m("neon_white"), false)
	neon_ring.add_ring(base + Vector3(0, height + 0.35, 0), maxf(cw, cd) * 0.3, maxf(cw, cd) * 0.36, 18)
	metal.add_box(Util.xf(base + Vector3(0, height + 0.1, 0), yaw), Vector3(cw * 1.02, 0.3, cd * 1.02))
	Props.antenna(batch, base + Vector3(cw * 0.25, height, cd * 0.25), rng.randf_range(6.0, 18.0))

	# Rooftop garden / pad
	var roof_top := base + Vector3(0, height, 0)
	if rng.randf() < 0.4 and height > 60.0:
		Props.landing_pad(batch, roof_top + Vector3(0, 0.4, 0), minf(cw, cd) * 0.42, "")
	if rng.randf() < 0.5:
		for i in range(3):
			var off := Vector3(rng.randf_range(-cw * 0.3, cw * 0.3), 0.5, rng.randf_range(-cd * 0.3, cd * 0.3))
			Props.planter(batch, roof_top + off)

	# Ground entrance (facing +Z)
	var front := Util.rotation_y(yaw) * Vector3(0, 0, d * 0.615)
	var door_pos := base + front
	metal.add_box(Util.xf(door_pos + Vector3(0, 2.6, 0), yaw), Vector3(6.0, 5.2, 0.6))
	neon.add_box(Util.xf(door_pos + Vector3(0, 5.3, 0), yaw), Vector3(6.4, 0.24, 0.8))
	batch.add_door(door_pos, yaw, 3.6, 3.4, "building", {"interior": interior_kind, "height": height})
	if interior_kind != "":
		var kind_key := interior_kind
		if kind_key == "office" and rng.randf() < 0.35:
			kind_key = "commercial"
		batch.add_poi(door_pos + Vector3(0, 1.2, 0), "interior", _interior_name(kind_key, rng), {"interior": kind_key})
		if kind_key == "commercial" and rng.randf() < 0.5:
			batch.add_poi(door_pos + Vector3(2.6, 1.2, 0), "shop", "Shop", {})
	batch.add_collider(base + Vector3(0, podium_h * 0.5, 0), Vector3(w * 1.22, podium_h, d * 1.22), yaw)


static func curved_tower(batch, base: Vector3, radius: float, height: float, mat_key: String,
		rng: RandomNumberGenerator) -> void:
	var facade = batch.geo(mat_key, MatLib.m(mat_key))
	var glass = batch.geo("glass", MatLib.m("glass"), false)
	var neon = batch.geo(_neon_key(rng), MatLib.m(_neon_key(rng)), false)
	facade.add_tower(Transform3D(Basis(), base), height, 8, 8, radius, radius * rng.randf_range(0.35, 0.6),
		rng.randf_range(-40.0, 40.0), 0.1, 1.0)
	glass.add_cyl(Util.xf(base), radius * 1.02, radius * 1.02, minf(height * 0.12, 14.0), 8, false)
	neon.add_ring(base + Vector3(0, height * 0.5, 0), radius * 0.92, radius * 0.96, 18)
	neon.add_ring(base + Vector3(0, height + 0.4, 0), radius * 0.42, radius * 0.5, 16)
	var roof := base + Vector3(0, height, 0)
	Props.landing_pad(batch, roof + Vector3(0, 0.3, 0), radius * 0.4, "")
	batch.add_collider(base + Vector3(0, height * 0.5, 0), Vector3(radius * 1.8, height, radius * 1.8))
	var front := Vector3(0, 0, radius * 0.95)
	batch.add_door(base + front, 0.0, 3.4, 3.2, "building", {"interior": "office"})
	batch.add_poi(base + front + Vector3(0, 1.2, 0), "interior", _interior_name("office", rng), {"interior": "office"})


static func apartment(batch, base: Vector3, footprint: Vector2, height: float, rng: RandomNumberGenerator, yaw := 0.0) -> void:
	var facade = batch.geo("facade_residential", MatLib.m("facade_residential"))
	var metal = batch.geo("metal", MatLib.m("metal"))
	var neon = batch.geo("neon_amber", MatLib.m("neon_amber"), false)
	var w := footprint.x
	var d := footprint.y
	facade.add_box(Util.xf(base + Vector3(0, height * 0.5, 0), yaw), Vector3(w, height, d), 1.0, Vector2(0, 0))
	var floors := int(height / 3.6)
	for f in range(1, mini(floors, 12)):
		var fy := float(f) * 3.6
		metal.add_box(Util.xf(base + Vector3(0, fy, 0), yaw), Vector3(w * 1.06, 0.22, d * 1.06))
		neon.add_box(Util.xf(base + Vector3(0, fy - 0.16, 0), yaw), Vector3(w * 1.07, 0.08, d * 1.07))
		if rng.randf() < 0.5:
			var side := 1.0 if rng.randf() < 0.5 else -1.0
			var b := Util.rotation_y(yaw)
			metal.add_box(Transform3D(b, base + b * Vector3(side * w * 0.55, fy + 0.7, rng.randf_range(-d * 0.3, d * 0.3))), Vector3(1.6, 0.16, 2.6))
	metal.add_box(Util.xf(base + Vector3(0, height + 0.3, 0), yaw), Vector3(w * 1.08, 0.6, d * 1.08))
	for i in range(2):
		Props.tree(batch, base + Util.rotation_y(yaw) * Vector3(-w * 0.6 + float(i) * 1.8, 0, d * 0.62), 1.1, "sakura")
	batch.add_collider(base + Vector3(0, height * 0.5, 0), Vector3(w, height, d), yaw)
	var front := Util.rotation_y(yaw) * Vector3(0, 0, d * 0.5 + 0.4)
	batch.add_door(base + front, yaw, 2.4, 2.6, "building", {"interior": "apartment"})
	batch.add_poi(base + front + Vector3(0, 1.2, 0), "interior", _interior_name("apartment", rng), {"interior": "apartment"})


static func house(batch, base: Vector3, footprint: Vector2, rng: RandomNumberGenerator, yaw := 0.0, luxury := false) -> void:
	var key := "facade_lux" if luxury else "facade_residential"
	var facade = batch.geo(key, MatLib.m(key))
	var glass = batch.geo("glass", MatLib.m("glass"), false)
	var metal = batch.geo("metal_dark", MatLib.m("metal_dark"))
	var glow = batch.geo("neon_amber" if luxury else "neon_cyan", MatLib.m("neon_amber" if luxury else "neon_cyan"), false)
	var w := footprint.x
	var d := footprint.y
	var floors := 2 if luxury else 1 + rng.randi_range(0, 1)
	var fh := 3.4
	facade.add_box(Util.xf(base + Vector3(0, fh * 0.5, 0), yaw), Vector3(w, fh, d), 1.0, Vector2(0, 0))
	glass.add_box(Util.xf(base + Vector3(0, fh * 0.6, d * 0.47), yaw), Vector3(w * 0.72, fh * 0.55, 0.2))
	if floors > 1:
		facade.add_box(Util.xf(base + Vector3(0, fh * 1.5, 0), yaw), Vector3(w * 0.86, fh, d * 0.86), 1.0, Vector2(0, fh))
		glass.add_box(Util.xf(base + Vector3(0, fh * 1.6, d * 0.41), yaw), Vector3(w * 0.6, fh * 0.55, 0.2))
	facade.add_pyramid(base + Vector3(0, fh * float(floors), 0), Vector2(w * 1.06, d * 1.06), rng.randf_range(1.8, 3.4))
	# floating balcony slab
	metal.add_box(Util.xf(base + Vector3(0, fh * float(floors) - 0.2, d * 0.5), yaw), Vector3(w * 0.9, 0.25, 2.4))
	glow.add_box(Util.xf(base + Vector3(0, 0.16, d * 0.52), yaw), Vector3(w * 0.8, 0.12, 0.12))
	# garden
	for i in range(2 + rng.randi_range(0, 2)):
		Props.tree(batch, base + Util.rotation_y(yaw) * Vector3(rng.randf_range(-w, w), 0, -d * 0.7 - rng.randf_range(1.0, 4.0)),
			0.9 + rng.randf() * 0.5, "sakura" if rng.randf() < 0.6 else "green")
	batch.add_collider(base + Vector3(0, fh * float(floors) * 0.5, 0), Vector3(w, fh * float(floors), d), yaw)
	var front := Util.rotation_y(yaw) * Vector3(0, 0, d * 0.5 + 0.3)
	batch.add_door(base + front, yaw, 2.2, 2.6, "building", {"interior": "house"})
	batch.add_poi(base + front + Vector3(0, 1.2, 0), "interior", "Residence", {"interior": "house"})


static func factory(batch, base: Vector3, footprint: Vector2, rng: RandomNumberGenerator, yaw := 0.0) -> void:
	var facade = batch.geo("facade_industrial", MatLib.m("facade_industrial"))
	var metal = batch.geo("metal_dark", MatLib.m("metal_dark"))
	var neon = batch.geo("neon_amber", MatLib.m("neon_amber"), false)
	var w := footprint.x
	var d := footprint.y
	var h := rng.randf_range(14.0, 26.0)
	facade.add_box(Util.xf(base + Vector3(0, h * 0.5, 0), yaw), Vector3(w, h, d))
	metal.add_box(Util.xf(base + Vector3(0, h + 0.4, 0), yaw), Vector3(w * 1.04, 0.8, d * 1.04))
	neon.add_box(Util.xf(base + Vector3(0, h + 0.9, 0), yaw), Vector3(w * 1.02, 0.2, d * 1.02))
	for i in range(2):
		var cx := base + Util.rotation_y(yaw) * Vector3(rng.randf_range(-w * 0.3, w * 0.3), 0, rng.randf_range(-d * 0.3, d * 0.3))
		var chim_h := rng.randf_range(18.0, 34.0)
		metal.add_cyl(Util.xf(cx + Vector3(0, h, 0)), 2.6, 1.9, chim_h, 10, true)
		neon.add_ring(cx + Vector3(0, h + chim_h, 0), 1.4, 2.0, 12)
	Props.pipe(batch, base + Vector3(-w * 0.4, 2.0, d * 0.55), base + Vector3(w * 0.4, 2.0, d * 0.55), 0.5)
	batch.add_collider(base + Vector3(0, h * 0.5, 0), Vector3(w, h, d), yaw)
	var front := Util.rotation_y(yaw) * Vector3(0, 0, d * 0.5 + 0.4)
	batch.add_door(base + front, yaw, 6.0, 5.0, "building", {"interior": "factory"})
	batch.add_poi(base + front + Vector3(0, 1.4, 0), "interior", _interior_name("factory", rng), {"interior": "factory"})
	Props.container(batch, base + Util.rotation_y(yaw) * Vector3(w * 0.7, 0, -d * 0.6), yaw + 12.0, "metal_dark")


static func warehouse(batch, base: Vector3, footprint: Vector2, rng: RandomNumberGenerator, yaw := 0.0) -> void:
	var wall = batch.geo("metal_dark", MatLib.m("metal_dark"))
	var roof = batch.geo("metal", MatLib.m("metal"))
	var w := footprint.x
	var d := footprint.y
	var h := 12.0
	wall.add_box(Util.xf(base + Vector3(0, h * 0.5, 0), yaw), Vector3(w, h, d))
	roof.add_cyl(Util.xf(base + Vector3(0, h, 0), yaw), d * 0.5, d * 0.5, 0.6, 8, true)
	for i in range(3):
		Props.container(batch, base + Util.rotation_y(yaw) * Vector3(-w * 0.35 + float(i) * 4.5, 0, d * 0.7), yaw)
	batch.add_collider(base + Vector3(0, h * 0.5, 0), Vector3(w, h, d), yaw)
	batch.add_door(base + Util.rotation_y(yaw) * Vector3(0, 0, d * 0.5 + 0.5), yaw, 7.0, 6.0, "garage", {})
	batch.add_poi(base + Util.rotation_y(yaw) * Vector3(0, 1.4, d * 0.5 + 1.2), "interior", "Warehouse Bay", {"interior": "factory"})


static func park_plot(batch, base: Vector3, size_v: Vector2, rng: RandomNumberGenerator) -> void:
	var grass = batch.geo("grass", MatLib.m("grass"))
	grass.add_plane(base, size_v, 1.0)
	var path = batch.geo("sidewalk", MatLib.m("sidewalk"))
	path.add_plane(base, Vector2(size_v.x * 1.02, 4.0), 1.0)
	for i in range(6 + rng.randi_range(0, 6)):
		var p := base + Vector3(rng.randf_range(-size_v.x * 0.45, size_v.x * 0.45), 0, rng.randf_range(-size_v.y * 0.45, size_v.y * 0.45))
		Props.tree(batch, p, rng.randf_range(0.9, 1.5), "sakura" if rng.randf() < 0.45 else "green")
	for i in range(3):
		Props.bench(batch, base + Vector3(rng.randf_range(-size_v.x * 0.4, size_v.x * 0.4), 0, rng.randf_range(-size_v.y * 0.4, size_v.y * 0.4)), rng.randf_range(0.0, 360.0))
	Props.fountain(batch, base, 3.4)
	Props.streetlight(batch, base + Vector3(size_v.x * 0.4, 0, size_v.y * 0.4), 0.0)
	Props.streetlight(batch, base + Vector3(-size_v.x * 0.4, 0, -size_v.y * 0.4), 180.0)


static func plaza_plot(batch, base: Vector3, size_v: Vector2, rng: RandomNumberGenerator) -> void:
	var plaza = batch.geo("plaza", MatLib.m("plaza"))
	plaza.add_plane(base, size_v, 1.0)
	var neon = batch.geo("neon_purple", MatLib.m("neon_purple"), false)
	neon.add_ring(base + Vector3(0, 0.06, 0), 4.0, 4.6, 24)
	Props.holo_arch(batch, base + Vector3(0, 0, size_v.y * 0.3), 0.0, minf(size_v.x * 0.5, 18.0), 9.0)
	for i in range(3):
		Props.bench(batch, base + Vector3(rng.randf_range(-8.0, 8.0), 0, rng.randf_range(-6.0, 6.0)), rng.randf_range(0.0, 360.0))
	Props.holo_billboard(batch, base + Vector3(size_v.x * 0.35, 0, -size_v.y * 0.2), 180.0, 8.0, 12.0, "holo_pink")


static func sky_bridge(batch, from: Vector3, to: Vector3, width := 4.0, height := 1.2) -> void:
	var deck = batch.geo("metal", MatLib.m("metal"))
	var glass = batch.geo("glass", MatLib.m("glass"), false)
	var neon = batch.geo("neon_cyan", MatLib.m("neon_cyan"), false)
	var length := from.distance_to(to)
	if length < 1.0:
		return
	var dir := (to - from).normalized()
	var yaw := rad_to_deg(atan2(dir.x, dir.z))
	deck.add_box(Util.xf((from + to) * 0.5 + Vector3(0, height * 0.5, 0), yaw), Vector3(width, height, length))
	glass.add_box(Util.xf((from + to) * 0.5 + Vector3(0, height + 0.7, 0), yaw), Vector3(width * 0.9, 1.4, length))
	neon.add_box(Util.xf((from + to) * 0.5 + Vector3(0, height * 0.1, 0), yaw), Vector3(width * 1.02, 0.12, length))
	batch.add_collider((from + to) * 0.5 + Vector3(0, height * 0.5, 0), Vector3(width, height, length), yaw)
