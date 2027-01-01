extends Node3D
## game_world.gd - assembles the live game: world streaming, player, vehicles,
## traffic, citizens, environment, UI and every interaction handler.

const WorldManager = preload("res://src/world/world_manager.gd")
const Interiors = preload("res://src/world/interiors.gd")
const MansionSystem = preload("res://src/systems/mansion_system.gd")
const Player = preload("res://src/actors/player.gd")
const Vehicle = preload("res://src/actors/vehicle.gd")
const Traffic = preload("res://src/actors/traffic.gd")
const NPCManager = preload("res://src/actors/npc_manager.gd")
const EnvSystem = preload("res://src/systems/environment_system.gd")
const HUD = preload("res://src/ui/hud.gd")
const InteractionUI = preload("res://src/ui/interaction_ui.gd")
const WorldData = preload("res://src/core/world_data.gd")
const Util = preload("res://src/core/util.gd")

var world = null
var player = null
var hud = null
var env_sys = null
var traffic = null
var npcs = null
var vehicle = null
var interior_root: Node3D = null
var return_position := Vector3.ZERO
var current_district := ""
var save_timer := 0.0
var transitioning := false
var tutorial_timer := 0.0


func _ready() -> void:
	Hub.game = self
	world = WorldManager.new()
	world.name = "World"
	add_child(world)

	player = Player.new()
	player.name = "Player"
	add_child(player)
	Hub.player = player

	world.setup(player)

	env_sys = EnvSystem.new()
	env_sys.name = "Environment"
	add_child(env_sys)
	env_sys.setup(world, GameState.world_hour)

	traffic = Traffic.new()
	traffic.name = "Traffic"
	add_child(traffic)
	traffic.setup(player)

	npcs = NPCManager.new()
	npcs.name = "Citizens"
	add_child(npcs)
	npcs.setup(player)

	hud = HUD.new()
	hud.name = "HUD"
	add_child(hud)
	Hub.hud = hud
	Hub.world = world
	Hub.register_world(world)
	hud.setup(self)

	AudioSys.play_music(_music_for_district("central"))
	_place_player()
	current_district = str(WorldData.district_at(player.global_position)["id"])
	tutorial_timer = 8.0


func _place_player() -> void:
	var marker := GameState.spawn_marker
	var home := GameState.home_id
	if home == "" and not GameState.owned_properties.is_empty():
		home = GameState.owned_properties[0]
	var spawn_inside := (marker == "mansion" or marker == "") and home != "" and GameState.owns_property(home)
	if spawn_inside:
		var node: Node3D = MansionSystem.build_interior(home)
		add_child(node)
		interior_root = node
		Hub.in_interior = true
		Hub.current_interior = "mansion"
		world.set_zone("interior")
		player.global_position = node.get_meta("spawn")
		player.yaw = 0.0
		var mdef := WorldData.mansion_by_id(home)
		return_position = Vector3(mdef["pos"].x, 1.5, mdef["pos"].z + 40.0)
		hud.show_banner(str(mdef.get("name", "Your Home")), "Wake up and explore your estate")
		GameState.notify("Welcome home, " + str(GameState.char_data["name"]))
		GameState.notify("Use the door to step into the garden, then press F for your flyer")
	else:
		var pos: Vector3 = GameState.spawn_point
		pos.y = world.ground_height(pos) + 1.2
		player.global_position = pos
		var district: Dictionary = WorldData.district_at(pos)
		hud.show_banner(str(district["name"]), str(district["subtitle"]))
	GameState.mark_visited(current_district)


func _fade_out(duration: float) -> void:
	if Hub.boot != null:
		await Hub.boot._fade_out(duration)


func _fade_in(duration: float) -> void:
	if Hub.boot != null:
		await Hub.boot._fade_in(duration)


func get_world() -> Node3D:
	return world


func get_player() -> Node3D:
	return player


func weather_name() -> String:
	return env_sys.weather_label() if env_sys != null else "Clear"


func _process(delta: float) -> void:
	if player == null or not is_instance_valid(player):
		return
	save_timer += delta
	if save_timer > 150.0:
		save_timer = 0.0
		save_game()
	if tutorial_timer > 0.0:
		tutorial_timer -= delta
		if tutorial_timer <= 0.0:
			GameState.notify("Touch: left stick to move, drag right to look, ACT to interact")
			GameState.notify("Press MENU (top right) for CONTROLS, MAP and SETTINGS")
	var pos: Vector3 = player.global_position
	# keep the player on the orbital deck
	if pos.y > 1000.0 and pos.y < WorldData.ORBITAL_HEIGHT - 200.0:
		player.global_position = Vector3(0, WorldData.ORBITAL_HEIGHT + 1.5, 0)
		player.reset_velocity()
	if Hub.in_interior:
		return
	var district := WorldData.district_at(pos)
	var did := str(district["id"])
	if did != current_district:
		current_district = did
		hud.show_banner(str(district["name"]), str(district["subtitle"]))
		GameState.mark_visited(did)
		AudioSys.play_music(_music_for_district(did))
		AudioSys.play_sfx("arrive", -14.0)


func _music_for_district(did: String) -> String:
	match did:
		"underwater":
			return "underwater"
		"orbital":
			return "space"
		"mountain":
			return "night"
	return "city"


# ---------------------------------------------------------------------------
# Interactions
# ---------------------------------------------------------------------------
func handle_interaction(node) -> void:
	if node == null or not is_instance_valid(node):
		return
	var kind := str(node.kind)
	var data: Dictionary = node.data
	match kind:
		"interior", "enter":
			var ikind := str(data.get("interior", "apartment"))
			if ikind == "":
				ikind = "apartment"
			enter_interior(ikind, str(node.prompt))
		"mansion_door":
			var mid := str(data.get("id", ""))
			if GameState.owns_property(mid):
				enter_interior("mansion:" + mid, str(data.get("name", "Your Home")))
			else:
				open_panel(InteractionUI.property_panel(mid, _close_panel))
		"mansion_buy", "mansion_info":
			open_panel(InteractionUI.property_panel(str(data.get("id", "")), _close_panel))
		"smart_home":
			open_panel(InteractionUI.smart_home_panel(str(data.get("id", GameState.home_id)), _close_panel))
		"garage":
			open_panel(InteractionUI.garage_panel(_close_panel))
		"staff":
			open_panel(InteractionUI.staff_panel(str(data.get("id", "")), _close_panel))
		"security":
			open_panel(InteractionUI.security_panel(str(data.get("id", "")), _close_panel))
		"shop":
			open_panel(InteractionUI.shop_panel("NOVA GALLERIA", _close_panel))
		"info_shop":
			open_panel(InteractionUI.info_panel("INFORMATION", str(data.get("text", node.prompt)), _close_panel))
		"info":
			open_panel(InteractionUI.info_panel(str(node.prompt), "You are standing at " + str(node.prompt) + ".", _close_panel))
		"elevator":
			_open_elevator_menu()
		"elevator_call":
			_call_nearest_elevator()
		"space_elevator", "space_elevator_board":
			ride_space_elevator("orbital")
		"sub":
			_open_sub_menu()
		"exit_interior":
			exit_interior()
		"gate":
			GameState.notify("Gate %d - shuttle departs every 10 minutes" % (int(data.get("gate", 0)) + 1))
		"launch_tour":
			GameState.notify("Launch pad shuttle arriving...")
			AudioSys.play_sfx("arrive", -10.0)
		"elevator_down":
			ride_space_elevator("ground")
		_:
			open_panel(InteractionUI.info_panel(str(node.prompt), "Nothing more to do here right now.", _close_panel))


func open_panel(panel: Control) -> void:
	if hud != null:
		hud.open_panel(panel)


func _close_panel() -> void:
	if hud != null:
		hud.close_panels()


func toggle_map() -> void:
	if hud != null:
		hud.toggle_map()


func _open_elevator_menu() -> void:
	var options := [
		{"id": "orbital", "name": "Orbital Station Hikari  ·  4200 m"},
		{"id": "terminal", "name": "Ascension Spire Terminal"},
		{"id": "ground", "name": "Return to the city"},
	]
	open_panel(InteractionUI.transit_panel("ASCENSION SPIRE", options, func(choice: String):
		match choice:
			"orbital":
				ride_space_elevator("orbital")
			"terminal":
				enter_interior("elevator_terminal", "Ascension Spire Terminal")
			_:
				enter_interior("elevator_terminal", "Ascension Spire Terminal")
	, _close_panel))


func _open_sub_menu() -> void:
	var options := [
		{"id": "abyss", "name": "Abyss City  ·  -58 m"},
		{"id": "marina", "name": "Azure Marina surface"},
	]
	open_panel(InteractionUI.transit_panel("ABYSS TRANSIT", options, func(choice: String):
		if choice == "abyss":
			travel_underwater()
		else:
			exit_interior()
	, _close_panel))


func travel_underwater() -> void:
	GameState.notify("Descending to Abyss City...")
	enter_interior("underwater", "Abyss City Dome")


func _call_nearest_elevator() -> void:
	var best = null
	var best_d := 40.0
	for e in get_tree().get_nodes_in_group("elevator"):
		if not is_instance_valid(e):
			continue
		var d: float = player.global_position.distance_to(e.global_position)
		if d < best_d:
			best_d = d
			best = e
	if best != null:
		best.next_floor()
		GameState.notify("Lift moving to floor %d" % (best.target_floor + 1))
	else:
		GameState.notify("No lift nearby")


# ---------------------------------------------------------------------------
# Interiors
# ---------------------------------------------------------------------------
func enter_interior(kind: String, label: String) -> void:
	if transitioning or Hub.in_interior:
		return
	transitioning = true
	return_position = player.global_position + Vector3(0, 0.4, 0)
	await _fade_out(0.3)
	var node: Node3D = null
	if kind.begins_with("mansion:"):
		var mid := kind.split(":")[1]
		node = MansionSystem.build_interior(mid)
	else:
		node = Interiors.build(kind)
	if node == null:
		transitioning = false
		await _fade_in(0.3)
		return
	add_child(node)
	interior_root = node
	Hub.in_interior = true
	Hub.current_interior = kind
	world.set_zone("interior")
	if traffic != null:
		traffic.visible = false
	if npcs != null:
		npcs.clear_all()
		npcs._fill_interior()
	player.global_position = node.get_meta("spawn")
	player.yaw = 0.0
	player.reset_velocity()
	if hud != null:
		hud.show_banner(label, "Interior")
	await _fade_in(0.45)
	AudioSys.play_sfx("door", -10.0)
	transitioning = false


func exit_interior() -> void:
	if transitioning:
		return
	transitioning = true
	await _fade_out(0.3)
	if interior_root != null and is_instance_valid(interior_root):
		interior_root.queue_free()
	interior_root = null
	Hub.in_interior = false
	Hub.current_interior = ""
	world.set_zone("ground")
	if traffic != null:
		traffic.visible = true
	if npcs != null:
		npcs.clear_interior()
	player.global_position = return_position
	var ground: float = world.ground_height(return_position)
	if ground > 0.0 and return_position.y < ground:
		player.global_position.y = ground + 1.2
	player.reset_velocity()
	await _fade_in(0.4)
	AudioSys.play_sfx("door", -10.0)
	transitioning = false


# ---------------------------------------------------------------------------
# Vehicles
# ---------------------------------------------------------------------------
func spawn_vehicle(at_position: Vector3) -> Node3D:
	var data := GameState.current_vehicle()
	var v = Vehicle.new()
	add_child(v)
	v.global_position = at_position
	v.build(str(data.get("model", "skyrider")), GameState.vehicle_color(GameState.active_vehicle))
	v.add_to_group("player_vehicle")
	Hub.vehicle = v
	return v


func summon_vehicle() -> Node3D:
	var pos: Vector3 = player.global_position
	var ground: float = world.ground_height(pos)
	var spawn_y: float = maxf(pos.y + 3.0, ground + 3.0) if not Hub.in_interior else ground + 3.0
	var target := Vector3(pos.x + 5.0, spawn_y, pos.z + 5.0)
	var v := spawn_vehicle(target)
	GameState.notify(str(GameState.current_vehicle().get("name", "Flyer")) + " summoned")
	return v


func toggle_vehicle() -> void:
	if Hub.in_interior:
		GameState.notify("Vehicles can only be used outside")
		return
	if player.in_vehicle:
		exit_vehicle()
		return
	var best: Node3D = null
	var best_d := 60.0
	for node in get_tree().get_nodes_in_group("player_vehicle"):
		if not is_instance_valid(node):
			continue
		var d: float = player.global_position.distance_to(node.global_position)
		if d < best_d:
			best_d = d
			best = node
	if best == null:
		best = summon_vehicle()
	enter_vehicle(best)


func enter_vehicle(v: Node3D) -> void:
	if v == null or not is_instance_valid(v):
		return
	vehicle = v
	Hub.vehicle = v
	v.enter()
	player.set_vehicle_mode(v)
	player.global_position = v.global_position
	v.camera.current = true
	if hud != null:
		hud.set_flying(true)
	AudioSys.play_sfx("takeoff", -8.0)
	GameState.stats["flights"] = float(GameState.stats.get("flights", 0.0)) + 1.0


func exit_vehicle() -> void:
	if vehicle != null and is_instance_valid(vehicle):
		vehicle.leave()
		var exit_pos: Vector3 = vehicle.global_position + Vector3(2.6, 1.6, 2.6)
		exit_pos.y = vehicle.global_position.y + 1.6
		player.global_position = exit_pos
	player.set_vehicle_mode(null)
	if player.camera != null:
		player.camera.current = true
	if hud != null:
		hud.set_flying(false)
	AudioSys.play_sfx("land", -8.0)
	AudioSys.engine_active(false)


func fast_travel(pos: Vector3, label: String) -> void:
	if transitioning:
		return
	transitioning = true
	await _fade_out(0.4)
	if Hub.in_interior:
		if interior_root != null and is_instance_valid(interior_root):
			interior_root.queue_free()
		interior_root = null
		Hub.in_interior = false
		world.set_zone("ground")
		if traffic != null:
			traffic.visible = true
		if npcs != null:
			npcs.clear_interior()
	var target := pos
	target.y = world.ground_height(pos) + 1.4
	player.global_position = target
	player.reset_velocity()
	GameState.notify("Arrived at " + label)
	await get_tree().process_frame
	await _fade_in(0.5)
	AudioSys.play_sfx("arrive", -10.0)
	transitioning = false


func ride_space_elevator(destination: String) -> void:
	if transitioning:
		return
	transitioning = true
	AudioSys.play_sfx("elevator", -4.0)
	await _fade_out(0.9)
	if destination == "orbital":
		player.global_position = Vector3(0, WorldData.ORBITAL_HEIGHT + 2.0, 24.0)
		player.yaw = 0.0
		if hud != null:
			hud.show_banner("ORBITAL STATION HIKARI", "High orbit · 4200 m above Purple Galaxy")
		AudioSys.play_music("space")
	else:
		var lm := WorldData.landmark_by_id("elevator")
		var base: Vector3 = lm["pos"]
		player.global_position = Vector3(base.x, 1.6, base.z + 62.0)
		player.yaw = 180.0
		if hud != null:
			hud.show_banner("ASCENSION SPIRE", "Ground terminal · Central Megacity")
		AudioSys.play_music("city")
	player.reset_velocity()
	if destination != "orbital":
		world.set_zone("ground")
	await get_tree().process_frame
	await _fade_in(0.9)
	AudioSys.play_sfx("arrive", -6.0)
	transitioning = false


# ---------------------------------------------------------------------------
# Persistence
# ---------------------------------------------------------------------------
func save_game() -> void:
	var marker := "mansion" if Hub.in_interior and Hub.current_interior == "mansion" else ""
	var pos: Vector3 = player.global_position
	if Hub.in_interior and interior_root != null and is_instance_valid(interior_root):
		pos = return_position
	GameState.world_hour = env_sys.hour if env_sys != null else GameState.world_hour
	GameState.save_game(pos, marker)


func save_and_exit() -> void:
	save_game()
	AudioSys.engine_active(false)
	Hub.clear_world()
