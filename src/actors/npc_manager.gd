extends Node3D
## npc_manager.gd - keeps a lively population around the player, spawns
## interior staff/customers, and simulates distant citizens cheaply.

const NPC = preload("res://src/actors/npc.gd")
const Util = preload("res://src/core/util.gd")
const WorldData = preload("res://src/core/world_data.gd")

const OUTDOOR_ROLES := ["office", "engineer", "scientist", "doctor", "shopkeeper", "police",
	"delivery", "student", "citizen", "citizen", "shopper", "worker", "traveller"]

var npcs: Array = []
var player: Node3D
var spawn_radius := 190.0
var max_npcs := 22
var interior_root: Node3D = null
var interior_npcs: Array = []
var schedule_timer := 0.0
var population_seed := 1234


func setup(player_node: Node3D) -> void:
	player = player_node
	for i in range(max_npcs):
		_spawn_outdoor(i)
	_fill_interior()


func _spawn_outdoor(index: int) -> void:
	var seed_value := population_seed + index * 977 + int(Time.get_ticks_msec() / 20000)
	var rng := Util.rng(seed_value)
	var npc = NPC.new()
	add_child(npc)
	var base: Vector3 = player.global_position if player != null else Vector3.ZERO
	var angle := rng.randf() * TAU
	var radius := rng.randf_range(20.0, spawn_radius)
	var pos := base + Vector3(cos(angle) * radius, 0, sin(angle) * radius)
	var step := 256.0
	pos.x = round(pos.x / step) * step + (14.0 if rng.randf() < 0.5 else -14.0)
	pos.y = WorldData.terrain_height(pos.x, pos.z)
	npc.position = pos
	var role: String = OUTDOOR_ROLES[rng.randi_range(0, OUTDOOR_ROLES.size() - 1)]
	npc.build(role, seed_value)
	npc.home = pos
	npc.work = pos + Vector3(rng.randf_range(-60.0, 60.0), 0, rng.randf_range(-60.0, 60.0))
	npcs.append(npc)


func _process(delta: float) -> void:
	if player == null or not is_instance_valid(player):
		return
	schedule_timer += delta
	if schedule_timer > 8.0:
		schedule_timer = 0.0
		for npc in npcs:
			if is_instance_valid(npc):
				npc.schedule_hour(Hub.time_hour)
	# recycle distant citizens
	for i in range(npcs.size()):
		var npc = npcs[i]
		if not is_instance_valid(npc):
			continue
		var d: float = npc.position.distance_to(player.global_position)
		npc.visible = d < spawn_radius * 1.2
		if d > spawn_radius * 1.6:
			_recycle(npc, i)


func _recycle(npc, index: int) -> void:
	var rng := Util.rng(population_seed + index * 31 + int(Time.get_ticks_msec() / 30000))
	var base: Vector3 = player.global_position
	var angle := rng.randf() * TAU
	var radius := rng.randf_range(60.0, spawn_radius * 0.9)
	var pos := base + Vector3(cos(angle) * radius, 0, sin(angle) * radius)
	var step := 256.0
	pos.x = round(pos.x / step) * step + (14.0 if rng.randf() < 0.5 else -14.0)
	pos.y = WorldData.terrain_height(pos.x, pos.z)
	npc.position = pos
	npc.home = pos
	npc.state = "walk"
	npc._pick_next()


## Populate the interior currently being visited (staff + customers).
func _fill_interior() -> void:
	clear_interior()
	if not Hub.in_interior:
		return
	var stations := get_tree().get_nodes_in_group("npc_station")
	var index := 0
	for station in stations:
		if not is_instance_valid(station):
			continue
		if index >= 10:
			break
		var role := str(station.get_meta("role", "citizen"))
		var npc = NPC.new()
		add_child(npc)
		npc.interior = true
		npc.wander_radius = 3.5
		npc.position = station.global_position
		npc.home = station.global_position
		npc.build(role, 5000 + index * 137)
		npc.state = "idle"
		npc.wait_time = randf_range(1.0, 4.0)
		interior_npcs.append(npc)
		index += 1


func clear_interior() -> void:
	for npc in interior_npcs:
		if is_instance_valid(npc):
			npc.queue_free()
	interior_npcs.clear()


func clear_all() -> void:
	for npc in npcs:
		if is_instance_valid(npc):
			npc.queue_free()
	npcs.clear()
	clear_interior()


func population_count() -> int:
	return npcs.size() + interior_npcs.size()
