extends Node3D
## world_manager.gd - chunk streaming, environment, POI registry, land/horizon.

const ChunkGen = preload("res://src/world/chunk_gen.gd")
const Batch = preload("res://src/core/batch.gd")
const Geo = preload("res://src/core/geo.gd")
const MatLib = preload("res://src/core/mat_lib.gd")
const Util = preload("res://src/core/util.gd")
const WorldData = preload("res://src/core/world_data.gd")
const Landmarks = preload("res://src/world/landmarks.gd")
const Interiors = preload("res://src/world/interiors.gd")
const Interactable = preload("res://src/world/interactable.gd")
const MansionSystem = preload("res://src/systems/mansion_system.gd")
const Door = preload("res://src/world/door.gd")

var chunks := {}
var load_queue: Array = []
var mansion_sites := {}
var mansion_nodes := {}
var pads: Array = []
var pois: Array = []
var env_node: WorldEnvironment
var env: Environment
var sun: DirectionalLight3D
var fill: DirectionalLight3D
var horizon_root: Node3D
var player = null
var zone := "ground"
var orbital_node: Node3D = null
var underwater_node: Node3D = null
var stream_timer := 0.0
var radius := 3
var horizon_built := false
var loaded_count := 0
var interactables: Array = []


func setup(player_node: Node3D) -> void:
	player = player_node
	_build_environment()
	_build_horizon()
	radius = clampi(int(float(GameState.setting("view_distance", 780.0)) / 256.0) + 1, 2, 6)
	_refresh_streaming(true)


func _build_environment() -> void:
	env_node = WorldEnvironment.new()
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	sky.sky_material = MatLib.sky_material()
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.9
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.0
	env.glow_enabled = true
	env.glow_intensity = 0.5
	env.glow_bloom = 0.15
	env.glow_hdr_threshold = 1.05
	env.fog_enabled = true
	env.fog_light_color = Color(0.4, 0.35, 0.6)
	env.fog_density = 0.0022
	env.fog_sky_affect = 0.3
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.12
	env.adjustment_contrast = 1.04
	env_node.environment = env
	add_child(env_node)

	sun = DirectionalLight3D.new()
	sun.name = "Sun"
	sun.light_energy = 1.2
	sun.light_color = Color(1.0, 0.92, 0.82)
	sun.rotation_degrees = Vector3(-45, 40, 0)
	sun.shadow_enabled = bool(GameState.setting("shadow", true))
	sun.directional_shadow_max_distance = 260.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	add_child(sun)

	fill = DirectionalLight3D.new()
	fill.name = "Fill"
	fill.light_color = Color(0.45, 0.65, 1.0)
	fill.light_energy = 0.25
	fill.rotation_degrees = Vector3(-25, -130, 0)
	add_child(fill)


func _build_horizon() -> void:
	horizon_root = Node3D.new()
	horizon_root.name = "Horizon"
	add_child(horizon_root)
	var batch = Batch.new()
	var rng := Util.rng(918273)
	# Distant silhouettes keep the skyline readable beyond the streaming radius.
	for i in range(240):
		var ang := rng.randf_range(0.0, TAU)
		var dist := rng.randf_range(420.0, 2100.0)
		var x := cos(ang) * dist
		var z := sin(ang) * dist
		var h := rng.randf_range(60.0, 300.0) * (1.0 - dist / 3200.0)
		if h < 25.0:
			continue
		var w := rng.randf_range(26.0, 54.0)
		batch.geo("facade_dark", MatLib.m("facade_dark")).add_box(
			Util.xf(Vector3(x, h * 0.5, z), rng.randf_range(-20.0, 20.0)), Vector3(w, h, w))
		var neon = batch.geo("neon_purple" if rng.randf() < 0.5 else "neon_cyan", MatLib.m("neon_purple"))
		neon.add_box(Util.xf(Vector3(x, h + 2.0, z)), Vector3(w * 1.05, 4.0, w * 1.05))
	batch.flush(horizon_root)
	horizon_built = true


func _refresh_streaming(force := false) -> void:
	if player == null:
		return
	if zone != "ground":
		return
	var px: float = player.global_position.x
	var pz: float = player.global_position.z
	var ccx := int(floor(px / WorldData.CHUNK_SIZE))
	var ccz := int(floor(pz / WorldData.CHUNK_SIZE))

	var wanted := {}
	for dx in range(-radius, radius + 1):
		for dz in range(-radius, radius + 1):
			var key := "%d_%d" % [ccx + dx, ccz + dz]
			wanted[key] = Vector2(ccx + dx, ccz + dz)

	# unload
	for key in chunks.keys():
		if not wanted.has(key):
			_free_chunk(key)

	# queue builds, nearest first
	var missing := []
	for key in wanted.keys():
		if not chunks.has(key) and not load_queue.has(key):
			missing.append(key)
	missing.sort_custom(func(a, b):
		var pa: Vector2 = wanted[a]
		var pb: Vector2 = wanted[b]
		var da := Vector2(pa.x - ccx, pa.y - ccz).length()
		var db := Vector2(pb.x - ccx, pb.y - ccz).length()
		return da < db
	)
	for key in missing:
		load_queue.append(key)


func _process(delta: float) -> void:
	stream_timer += delta
	if stream_timer > 0.35:
		stream_timer = 0.0
		_refresh_streaming()
		_update_sites()
	if not load_queue.is_empty():
		var budget := 1 if Engine.get_frames_per_second() < 40.0 else 2
		for i in range(budget):
			if load_queue.is_empty():
				break
			var key: String = load_queue.pop_front()
			if chunks.has(key):
				continue
			var parts := key.split("_")
			_build_chunk(int(parts[0]), int(parts[1]), key)


func _build_chunk(cx: int, cz: int, key: String) -> void:
	var node := Node3D.new()
	node.name = "chunk_" + key
	add_child(node)
	var meta: Dictionary = ChunkGen.generate(node, cx, cz)
	chunks[key] = {"node": node, "meta": meta}
	for d in meta["doors"]:
		var dr = Door.new()
		dr.position = d["pos"]
		dr.rotation_degrees.y = float(d["rot_y"])
		node.add_child(dr)
		dr.build(float(d["width"]), float(d["height"]), d.get("locked", false))
	loaded_count += 1
	for pad in meta["pads"]:
		pads.append(pad)
	var spawned := []
	for poi in meta["pois"]:
		pois.append(poi)
		var inode = _spawn_interactable(poi)
		if inode != null:
			spawned.append(inode)
	chunks[key]["interactables"] = spawned
	# mansions located in this chunk are owned by the mansion system
	for mdef in WorldData.MANSIONS:
		var mp: Vector3 = mdef["pos"]
		if int(floor(mp.x / WorldData.CHUNK_SIZE)) == cx and int(floor(mp.z / WorldData.CHUNK_SIZE)) == cz:
			mansion_sites[str(mdef["id"])] = {"pos": mp, "def": mdef, "node": null}


func _free_chunk(key: String) -> void:
	var entry: Dictionary = chunks[key]
	var node: Node3D = entry["node"]
	var meta: Dictionary = entry["meta"]
	for pad in meta["pads"]:
		pads.erase(pad)
	for poi in meta["pois"]:
		pois.erase(poi)
	for inode in entry.get("interactables", []):
		if is_instance_valid(inode):
			interactables.erase(inode)
			inode.queue_free()
	for mdef in WorldData.MANSIONS:
		var mp: Vector3 = mdef["pos"]
		if int(floor(mp.x / WorldData.CHUNK_SIZE)) == int(key.split("_")[0]) and int(floor(mp.z / WorldData.CHUNK_SIZE)) == int(key.split("_")[1]):
			var mid := str(mdef["id"])
			if mansion_nodes.has(mid):
				var mn = mansion_nodes[mid]
				if is_instance_valid(mn):
					mn.queue_free()
				mansion_nodes.erase(mid)
			mansion_sites.erase(mid)
	if is_instance_valid(node):
		node.queue_free()
	chunks.erase(key)


func _spawn_interactable(poi: Dictionary) -> Node3D:
	var kind := str(poi.get("kind", ""))
	if kind in ["info", "district"]:
		return null
	var node = Interactable.new()
	node.position = poi["pos"]
	var prompt := str(poi.get("label", "Use"))
	var icon := "◆"
	match kind:
		"elevator":
			icon = "↑"
			prompt = "Ride Space Elevator"
		"sub":
			icon = "◈"
			prompt = "Abyss Transit"
		"interior":
			icon = "⌂"
			prompt = "Enter " + str(poi.get("label", "Building"))
		"shop":
			icon = "$"
		"property":
			icon = "⌂"
		_:
			icon = "◆"
	node.setup(prompt, kind, poi, icon)
	add_child(node)
	interactables.append(node)
	return node


func _update_sites() -> void:
	if player == null:
		return
	var ppos: Vector3 = player.global_position
	for mid in mansion_sites.keys():
		var msite: Dictionary = mansion_sites[mid]
		var mpos: Vector3 = msite["pos"]
		var mdist := ppos.distance_to(mpos)
		if mdist < 220.0 and not mansion_nodes.has(mid):
			var node2: Node3D = MansionSystem.build(self, msite["def"])
			if node2 != null:
				mansion_nodes[mid] = node2
		elif mdist > 340.0 and mansion_nodes.has(mid):
			var mn = mansion_nodes[mid]
			if is_instance_valid(mn):
				mn.queue_free()
			mansion_nodes.erase(mid)
	# orbital / space zone switching
	var in_space := ppos.y > 1500.0
	if in_space and zone != "orbital":
		_enter_orbital()
	elif not in_space and zone == "orbital":
		_leave_orbital()


func _enter_orbital() -> void:
	zone = "orbital"
	for key in chunks.keys():
		_free_chunk(key)
	load_queue.clear()
	if orbital_node == null or not is_instance_valid(orbital_node):
		orbital_node = Node3D.new()
		orbital_node.name = "OrbitalZone"
		add_child(orbital_node)
		var batch = Batch.new()
		var rng := Util.rng(4242)
		Landmarks.build(batch, {"kind": "orbital", "pos": Vector3(0, WorldData.ORBITAL_HEIGHT, 0)}, rng)
		# main deck
		batch.geo("metal", MatLib.m("metal")).add_cyl(Util.xf(Vector3(0, WorldData.ORBITAL_HEIGHT - 1.0, 0)), 130.0, 130.0, 1.0, 24, true)
		batch.add_collider(Vector3(0, WorldData.ORBITAL_HEIGHT - 0.5, 0), Vector3(262, 1.0, 262))
		batch.flush(orbital_node)
		batch.build_collision(orbital_node)
		var poi := Interactable.new()
		poi.position = Vector3(0, WorldData.ORBITAL_HEIGHT + 1.0, 30.0)
		poi.setup("Enter Hikari Station", "interior", {"interior": "orbital", "label": "Hikari Station"}, "◆")
		orbital_node.add_child(poi)
		interactables.append(poi)
		var down := Interactable.new()
		down.position = Vector3(20, WorldData.ORBITAL_HEIGHT + 1.0, 30.0)
		down.setup("Space Elevator - Return to Surface", "elevator_down", {}, "↓")
		orbital_node.add_child(down)
		interactables.append(down)


func _leave_orbital() -> void:
	zone = "ground"
	if orbital_node != null and is_instance_valid(orbital_node):
		orbital_node.queue_free()
	orbital_node = null
	_refresh_streaming(true)


## Interior zone control: while inside an interior, world streaming pauses.
func set_zone(new_zone: String) -> void:
	if new_zone == zone:
		return
	zone = new_zone
	if zone != "ground":
		for key in chunks.keys():
			_free_chunk(key)
		load_queue.clear()
	else:
		_refresh_streaming(true)


func ground_height(pos: Vector3) -> float:
	if pos.y > 1500.0:
		return WorldData.ORBITAL_HEIGHT
	var h := WorldData.terrain_height(pos.x, pos.z)
	return h


func nearest_pad(pos: Vector3, max_dist := 400.0) -> Dictionary:
	var best := {}
	var best_d := max_dist
	for pad in pads:
		var d: float = pos.distance_to(pad["pos"])
		if d < best_d:
			best_d = d
			best = pad
	return best


func interactable_near(pos: Vector3, max_dist := 5.0):
	var best = null
	var best_d := max_dist
	for node in interactables:
		if not is_instance_valid(node):
			continue
		var d: float = pos.distance_to(node.global_position)
		if d < best_d:
			best_d = d
			best = node
	return best


func all_pois() -> Array:
	return pois


func teleport_player(pos: Vector3) -> void:
	if player != null:
		player.global_position = pos
		if player.has_method("reset_velocity"):
			player.reset_velocity()
	_refresh_streaming(true)
