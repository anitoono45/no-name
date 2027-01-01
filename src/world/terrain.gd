extends RefCounted
## terrain.gd - ground, roads, ocean and mountain heightfields per chunk.

const Geo = preload("res://src/core/geo.gd")
const MatLib = preload("res://src/core/mat_lib.gd")
const Util = preload("res://src/core/util.gd")
const WorldData = preload("res://src/core/world_data.gd")

const ROAD_SPACING := 256.0
const ROAD_WIDTH := 24.0
const SIDEWALK := 7.0


static func ground_key(district_id: String) -> String:
	match district_id:
		"residential":
			return "grass"
		"industrial":
			return "concrete_dark"
		"waterfront":
			return "sand"
		"spaceport":
			return "concrete"
		"mountain":
			return "rock"
		_:
			return "concrete"


## Flat city ground plate.
static func build_flat_ground(batch, origin: Vector2, size_v: float, district_id: String) -> void:
	var key := ground_key(district_id)
	var g = batch.geo(key, MatLib.m(key))
	var center := Vector3(origin.x + size_v * 0.5, 0, origin.y + size_v * 0.5)
	g.add_plane(center, Vector2(size_v, size_v), 0.25)
	batch.add_collider(Vector3(center.x, -0.6, center.z), Vector3(size_v, 1.2, size_v))


## Roads every ROAD_SPACING meters with sidewalks and glowing lane markings.
static func build_roads(batch, origin: Vector2, size_v: float, district_id: String) -> void:
	if district_id == "mountain":
		return
	var asphalt = batch.geo("asphalt", MatLib.m("asphalt"))
	var walk = batch.geo("sidewalk", MatLib.m("sidewalk"), false)
	var lane = batch.geo("neon_cyan", MatLib.m("neon_cyan"), false)

	var x_start := origin.x
	var z_start := origin.y
	# Vertical roads (running along Z)
	var first_v := int(floor(x_start / ROAD_SPACING))
	var last_v := int(floor((x_start + size_v) / ROAD_SPACING))
	for i in range(first_v, last_v + 1):
		var x := float(i) * ROAD_SPACING
		if int(floor(x / size_v)) != int(round(x_start / size_v)):
			continue
		var center_z := z_start + size_v * 0.5
		asphalt.add_plane(Vector3(x, 0.02, center_z), Vector2(ROAD_WIDTH, size_v), 0.12)
		walk.add_plane(Vector3(x - ROAD_WIDTH * 0.5 - SIDEWALK * 0.5, 0.14, center_z), Vector2(SIDEWALK, size_v), 0.25)
		walk.add_plane(Vector3(x + ROAD_WIDTH * 0.5 + SIDEWALK * 0.5, 0.14, center_z), Vector2(SIDEWALK, size_v), 0.25)
		for dz in range(-2, 3):
			var pz := center_z + float(dz) * 26.0
			lane.add_box(Util.xf(Vector3(x, 0.06, pz)), Vector3(0.28, 0.02, 12.0))

	# Horizontal roads (running along X)
	var first_h := int(floor(z_start / ROAD_SPACING))
	var last_h := int(floor((z_start + size_v) / ROAD_SPACING))
	for i in range(first_h, last_h + 1):
		var z := float(i) * ROAD_SPACING
		if int(floor(z / size_v)) != int(round(z_start / size_v)):
			continue
		var center_x := x_start + size_v * 0.5
		asphalt.add_plane(Vector3(center_x, 0.03, z), Vector2(size_v, ROAD_WIDTH), 0.12)
		walk.add_plane(Vector3(center_x, 0.15, z - ROAD_WIDTH * 0.5 - SIDEWALK * 0.5), Vector2(size_v, SIDEWALK), 0.25)
		walk.add_plane(Vector3(center_x, 0.15, z + ROAD_WIDTH * 0.5 + SIDEWALK * 0.5), Vector2(size_v, SIDEWALK), 0.25)
		for dx in range(-2, 3):
			var px := center_x + float(dx) * 26.0
			lane.add_box(Util.xf(Vector3(px, 0.07, z)), Vector3(12.0, 0.02, 0.28))


static func near_road(x: float, z: float, margin := 0.0) -> bool:
	var dx := absf(x - round(x / ROAD_SPACING) * ROAD_SPACING)
	var dz := absf(z - round(z / ROAD_SPACING) * ROAD_SPACING)
	return dx < (ROAD_WIDTH * 0.5 + SIDEWALK + margin) or dz < (ROAD_WIDTH * 0.5 + SIDEWALK + margin)


## Mountain / ocean floor heightfield with vertex colours and collision.
static func build_heightfield(cx: int, cz: int, size_v: float, res: int) -> ArrayMesh:
	var cells := maxi(res, 2)
	var step := size_v / float(cells)
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var colors := PackedColorArray()
	var uvs := PackedVector2Array()
	var base_x := float(cx) * size_v
	var base_z := float(cz) * size_v

	for iz in range(cells + 1):
		for ix in range(cells + 1):
			var wx := base_x + float(ix) * step
			var wz := base_z + float(iz) * step
			var h := WorldData.terrain_height(wx, wz)
			verts.append(Vector3(wx, h, wz))
			var hx := WorldData.terrain_height(wx + step, wz) - WorldData.terrain_height(wx - step, wz)
			var hz := WorldData.terrain_height(wx, wz + step) - WorldData.terrain_height(wx, wz - step)
			norms.append(Vector3(-hx, 2.0 * step, -hz).normalized())
			uvs.append(Vector2(wx, wz) * 0.05)
			colors.append(_terrain_color(h, -hx, -hz))

	var indices := PackedInt32Array()
	for iz in range(cells):
		for ix in range(cells):
			var i00 := iz * (cells + 1) + ix
			var i10 := i00 + 1
			var i01 := i00 + (cells + 1)
			var i11 := i01 + 1
			indices.append_array(PackedInt32Array([i00, i01, i10, i10, i01, i11]))

	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, MatLib.m("terrain_vcol"))
	return mesh


static func _terrain_color(h: float, slope_x: float, slope_z: float) -> Color:
	var slope := sqrt(slope_x * slope_x + slope_z * slope_z)
	var grass := Color(0.16, 0.34, 0.22)
	var rock := Color(0.32, 0.3, 0.34)
	var snow := Color(0.93, 0.95, 1.0)
	var sand := Color(0.74, 0.66, 0.5)
	var deep := Color(0.1, 0.14, 0.2)
	if h < -6.0:
		return deep.lerp(sand, clampf((h + 60.0) / 60.0, 0.0, 1.0))
	if h < 2.5:
		return sand.lerp(grass, clampf(h / 2.5, 0.0, 1.0))
	var col := grass
	if h > 210.0:
		col = snow
	elif h > 120.0:
		col = grass.lerp(rock, 0.5)
	if slope > 1.4:
		col = col.lerp(rock, 0.65)
	if h > 260.0:
		col = col.lerp(snow, clampf((h - 260.0) / 120.0, 0.0, 1.0))
	return col


## Ocean surface + seabed for the waterfront.
static func build_ocean(batch, origin: Vector2, size_v: float) -> void:
	var water = batch.geo("ocean", MatLib.m("ocean"), false)
	water.add_plane(Vector3(origin.x + size_v * 0.5, WorldData.SEA_LEVEL, origin.y + size_v * 0.5),
		Vector2(size_v, size_v), 0.02)


## Elevated highway segment (bridges over water and between districts).
static func build_highway(batch, from: Vector3, to: Vector3, width := 26.0) -> void:
	var asphalt = batch.geo("asphalt", MatLib.m("asphalt"))
	var metal = batch.geo("metal", MatLib.m("metal_dark"))
	var neon = batch.geo("neon_purple", MatLib.m("neon_purple"), false)
	var length := from.distance_to(to)
	if length < 1.0:
		return
	var dir := (to - from).normalized()
	var yaw := rad_to_deg(atan2(dir.x, dir.z))
	asphalt.add_box(Util.xf((from + to) * 0.5, yaw), Vector3(width, 1.2, length), 0.12)
	neon.add_box(Util.xf((from + to) * 0.5 + Vector3(0, -0.1, 0), yaw), Vector3(width * 1.02, 0.2, length))
	var pillars := maxi(int(length / 42.0), 1)
	for i in range(pillars):
		var t := (float(i) + 0.5) / float(pillars)
		var p := from.lerp(to, t)
		metal.add_box(Util.xf(Vector3(p.x, p.y * 0.5 - 0.6, p.z), yaw), Vector3(3.2, maxf(p.y, 1.0), 3.2))
	batch.add_collider((from + to) * 0.5, Vector3(width, 1.2, length), yaw)
