extends RefCounted
## chunk_gen.gd - builds the content of one world chunk.

const Batch = preload("res://src/core/batch.gd")
const Geo = preload("res://src/core/geo.gd")
const MatLib = preload("res://src/core/mat_lib.gd")
const Util = preload("res://src/core/util.gd")
const WorldData = preload("res://src/core/world_data.gd")
const Terrain = preload("res://src/world/terrain.gd")
const Buildings = preload("res://src/world/buildings.gd")
const Landmarks = preload("res://src/world/landmarks.gd")
const Props = preload("res://src/world/props.gd")

const CAR_COLORS := [Color(0.9, 0.9, 0.95), Color(0.35, 0.4, 0.6), Color(0.7, 0.3, 0.5), Color(0.25, 0.25, 0.3)]


static func generate(parent: Node3D, cx: int, cz: int) -> Dictionary:
	var size := WorldData.CHUNK_SIZE
	var origin := Vector2(float(cx) * size, float(cz) * size)
	var center := Vector3(origin.x + size * 0.5, 0.0, origin.y + size * 0.5)
	var district := WorldData.district_at(center)
	var did := str(district["id"])
	var batch = Batch.new()
	var meta := {
		"cx": cx, "cz": cz, "district": did,
		"doors": [], "pads": [], "pois": [], "props": [],
		"walk_points": [],
	}

	var chunk_root := Node3D.new()
	chunk_root.name = "chunk_%d_%d" % [cx, cz]
	chunk_root.position = Vector3.ZERO
	parent.add_child(chunk_root)

	var h := WorldData.terrain_height(center.x, center.z)
	var mountainous := h > 26.0 or (center.z < -880.0 and did == "mountain")
	if mountainous:
		var mesh := Terrain.build_heightfield(cx, cz, size, 8)
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.name = "terrain"
		chunk_root.add_child(mi)
		var body := StaticBody3D.new()
		body.collision_layer = 1
		body.collision_mask = 1
		var cs := CollisionShape3D.new()
		cs.shape = mesh.create_trimesh_shape()
		body.add_child(cs)
		chunk_root.add_child(body)
	else:
		Terrain.build_flat_ground(batch, origin, size, did)

	if center.z > 1380.0:
		Terrain.build_ocean(batch, origin, size)

	Terrain.build_roads(batch, origin, size, did)
	_landmarks(batch, origin, size)
	_lots(batch, origin, size, did, mountainous)
	_street_props(batch, origin, size, did)

	batch.flush(chunk_root)
	batch.build_collision(chunk_root)
	meta["doors"] = batch.doors
	meta["pads"] = batch.pads
	meta["pois"] = batch.pois
	meta["props"] = batch.props
	return meta


static func _landmarks(batch, origin: Vector2, size: float) -> void:
	for lm in WorldData.LANDMARKS:
		var pos: Vector3 = lm["pos"]
		if pos.x >= origin.x and pos.x < origin.x + size and pos.z >= origin.y and pos.z < origin.y + size:
			var rng := Util.rng(int(pos.x) * 31 + int(pos.z) * 17 + 7)
			Landmarks.build(batch, lm, rng)


static func _near_landmark(x: float, z: float, radius: float) -> bool:
	for lm in WorldData.LANDMARKS:
		var pos: Vector3 = lm["pos"]
		if absf(pos.y) > 800.0:
			continue
		if Util.dist_xz(Vector3(x, 0, z), Vector3(pos.x, 0, pos.z)) < radius:
			return true
	return false


static func _near_mansion(x: float, z: float, radius: float) -> bool:
	for m in WorldData.MANSIONS:
		var pos: Vector3 = m["pos"]
		if Util.dist_xz(Vector3(x, 0, z), Vector3(pos.x, 0, pos.z)) < radius:
			return true
	return false


static func _lots(batch, origin: Vector2, size: float, did: String, mountainous: bool) -> void:
	var lot := 64.0
	var count := int(size / lot)
	for lx in range(count):
		for lz in range(count):
			var wx := origin.x + (float(lx) + 0.5) * lot
			var wz := origin.y + (float(lz) + 0.5) * lot
			if Terrain.near_road(wx, wz, 24.0):
				continue
			if _near_landmark(wx, wz, 78.0):
				continue
			if _near_mansion(wx, wz, 62.0):
				continue
			if WorldData.is_water(wx, wz):
				continue
			if wz > 1420.0:
				continue
			var ground := WorldData.terrain_height(wx, wz)
			if ground > 60.0 and did != "mountain":
				continue
			var rng := Util.rng(int(wx) * 73856093 ^ int(wz) * 19349663)
			var base := Vector3(wx, ground, wz)
			var roll := rng.randf()

			if mountainous or did == "mountain":
				_mountain_lot(batch, base, rng, ground)
				continue

			match did:
				"central":
					var centrality := clampf(1.0 - Vector2(wx, wz).length() / 900.0, 0.0, 1.0)
					if roll < 0.58:
						var hp := lerpf(70.0, 330.0, pow(centrality, 0.8)) * rng.randf_range(0.75, 1.25)
						Buildings.tower(batch, base, Vector2(rng.randf_range(34.0, 52.0), rng.randf_range(34.0, 52.0)),
							hp, Buildings.FACADES[rng.randi_range(0, Buildings.FACADES.size() - 1)], rng,
							rng.randf_range(-4.0, 4.0), "office")
					elif roll < 0.72:
						Buildings.curved_tower(batch, base, rng.randf_range(18.0, 30.0),
							lerpf(90.0, 300.0, centrality) * rng.randf_range(0.8, 1.2),
							Buildings.FACADES[rng.randi_range(0, 5)], rng)
					elif roll < 0.86:
						Buildings.plaza_plot(batch, base, Vector2(lot * 0.85, lot * 0.85), rng)
					else:
						Buildings.park_plot(batch, base, Vector2(lot * 0.9, lot * 0.9), rng)
				"residential":
					if roll < 0.34:
						Buildings.apartment(batch, base, Vector2(rng.randf_range(24.0, 42.0), rng.randf_range(20.0, 32.0)),
							rng.randf_range(14.0, 34.0), rng, rng.randf_range(-8.0, 8.0))
					elif roll < 0.74:
						Buildings.house(batch, base, Vector2(rng.randf_range(16.0, 26.0), rng.randf_range(14.0, 22.0)), rng,
							rng.randf_range(-12.0, 12.0), rng.randf() < 0.3)
					elif roll < 0.9:
						Buildings.park_plot(batch, base, Vector2(lot * 0.85, lot * 0.85), rng)
					else:
						Buildings.plaza_plot(batch, base, Vector2(lot * 0.8, lot * 0.8), rng)
				"industrial":
					if roll < 0.42:
						Buildings.factory(batch, base, Vector2(rng.randf_range(44.0, 62.0), rng.randf_range(34.0, 50.0)), rng,
							rng.randf_range(-6.0, 6.0))
					elif roll < 0.82:
						Buildings.warehouse(batch, base, Vector2(rng.randf_range(40.0, 58.0), rng.randf_range(30.0, 44.0)), rng,
							rng.randf_range(-6.0, 6.0))
					else:
						for i in range(2):
							Props.container(batch, base + Vector3(rng.randf_range(-14.0, 14.0), 0, rng.randf_range(-14.0, 14.0)),
								rng.randf_range(0.0, 180.0), "metal_dark" if rng.randf() < 0.5 else "metal")
				"waterfront":
					if roll < 0.22:
						Buildings.tower(batch, base, Vector2(rng.randf_range(28.0, 40.0), rng.randf_range(26.0, 38.0)),
							rng.randf_range(60.0, 160.0), "facade_rose", rng, 0.0, "hotel")
					elif roll < 0.45:
						Buildings.house(batch, base, Vector2(rng.randf_range(18.0, 28.0), rng.randf_range(16.0, 24.0)), rng,
							rng.randf_range(-15.0, 15.0), rng.randf() < 0.5)
					elif roll < 0.7:
						Buildings.park_plot(batch, base, Vector2(lot * 0.85, lot * 0.85), rng)
					else:
						for i in range(3):
							Props.tree(batch, base + Vector3(rng.randf_range(-18.0, 18.0), 0, rng.randf_range(-18.0, 18.0)),
								1.4, "pine")
						Props.umbrella(batch, base + Vector3(4.0, 0, 4.0))
				"spaceport":
					if roll < 0.38:
						Buildings.warehouse(batch, base, Vector2(rng.randf_range(42.0, 60.0), rng.randf_range(32.0, 46.0)), rng,
							rng.randf_range(-6.0, 6.0))
					elif roll < 0.58:
						Buildings.factory(batch, base, Vector2(rng.randf_range(40.0, 56.0), rng.randf_range(30.0, 44.0)), rng,
							rng.randf_range(-8.0, 8.0))
					elif roll < 0.8:
						Buildings.plaza_plot(batch, base, Vector2(lot * 0.9, lot * 0.9), rng)
					else:
						Props.landing_pad(batch, base, 14.0, "")
						Props.streetlight(batch, base + Vector3(-18, 0, 0), 0.0)
				_:
					Buildings.plaza_plot(batch, base, Vector2(lot * 0.8, lot * 0.8), rng)


static func _mountain_lot(batch, base: Vector3, rng: RandomNumberGenerator, ground: float) -> void:
	if ground > 300.0:
		if rng.randf() < 0.35:
			Props.rock(batch, base, rng.randf_range(1.2, 2.6), ground > 240.0)
		return
	if rng.randf() < 0.25 and ground < 120.0:
		Buildings.house(batch, base, Vector2(rng.randf_range(14.0, 22.0), rng.randf_range(12.0, 18.0)), rng,
			rng.randf_range(-20.0, 20.0), rng.randf() < 0.4)
		return
	var trees := rng.randi_range(2, 5)
	for i in range(trees):
		var off := Vector3(rng.randf_range(-24.0, 24.0), 0, rng.randf_range(-24.0, 24.0))
		var tp := base + off
		tp.y = WorldData.terrain_height(tp.x, tp.z)
		if WorldData.terrain_height(tp.x, tp.z) < 240.0:
			Props.tree(batch, tp, rng.randf_range(1.0, 1.8), "pine" if ground < 200.0 else "green")
	if rng.randf() < 0.3:
		var rp := base + Vector3(rng.randf_range(-10.0, 10.0), 0, rng.randf_range(-10.0, 10.0))
		Props.rock(batch, rp, rng.randf_range(1.0, 2.2), ground > 240.0)


static func _street_props(batch, origin: Vector2, size: float, did: String) -> void:
	var rng := Util.rng(int(origin.x) * 13 + int(origin.y) * 7 + 3)
	# Lamps along the road lines inside this chunk.
	var road_step := Terrain.ROAD_SPACING
	var offset := Terrain.ROAD_WIDTH * 0.5 + Terrain.SIDEWALK * 0.6
	var first_v := int(ceil(origin.x / road_step))
	var last_v := int(floor((origin.x + size) / road_step))
	for i in range(first_v, last_v + 1):
		var x := float(i) * road_step
		var z := origin.y + 16.0
		while z < origin.y + size:
			Props.streetlight(batch, Vector3(x - offset, 0.2, z), 90.0,
				"neon_cyan" if rng.randf() < 0.6 else "neon_purple")
			z += 46.0
	var first_h := int(ceil(origin.y / road_step))
	var last_h := int(floor((origin.y + size) / road_step))
	for i in range(first_h, last_h + 1):
		var z := float(i) * road_step
		var x := origin.x + 16.0
		while x < origin.x + size:
			Props.streetlight(batch, Vector3(x, 0.2, z + offset), 0.0,
				"neon_cyan" if rng.randf() < 0.6 else "neon_pink")
			x += 46.0
	# Occasional street furniture and signage.
	if did != "mountain":
		for i in range(2):
			var px := origin.x + rng.randf_range(20.0, size - 20.0)
			var pz := origin.y + rng.randf_range(20.0, size - 20.0)
			if Terrain.near_road(px, pz, 4.0) and not WorldData.is_water(px, pz):
				var kind := rng.randi_range(0, 3)
				match kind:
					0:
						Props.bench(batch, Vector3(px, 0.2, pz), rng.randf_range(0.0, 360.0))
					1:
						Props.planter(batch, Vector3(px, 0.2, pz))
					2:
						Props.holo_billboard(batch, Vector3(px, 0.2, pz), rng.randf_range(0.0, 360.0),
							rng.randf_range(5.0, 9.0), rng.randf_range(5.0, 9.0),
							["holo_cyan", "holo_pink", "holo_purple", "holo_gold"][rng.randi_range(0, 3)])
					_:
						Props.railing(batch, Vector3(px - 3.0, 0.2, pz), Vector3(px + 3.0, 0.2, pz), 1.0)
		# parked cars along the kerb
		if rng.randf() < 0.5:
			var car_col: Color = CAR_COLORS[rng.randi_range(0, CAR_COLORS.size() - 1)]
			var px2 := origin.x + rng.randf_range(30.0, size - 30.0)
			var pz2 := origin.y + rng.randf_range(30.0, size - 30.0)
			if Terrain.near_road(px2, pz2, 0.0) and not WorldData.is_water(px2, pz2):
				Props.parked_car(batch, Vector3(px2, 0.2, pz2), rng.randf_range(0.0, 360.0), car_col)
