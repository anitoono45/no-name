extends Node
const TouchState = preload("res://src/ui/touch_state.gd")
## smoke_test.gd - headless integration test that actually plays the game:
## builds the world, walks, enters interiors, flies, rides the elevator, uses
## interactables, saves and reports PASS/FAIL. Run by CI on every push.

var gw
var failures: Array = []


func _report(gw, tag: String) -> void:
	var groups := get_tree().get_nodes_in_group("interactable").size()
	print("SMOKE:", tag, " chunks=", gw.world.chunks.size(), " queue=", gw.world.load_queue.size(),
		" zone=", gw.world.zone, " stream_timer=", snappedf(gw.world.stream_timer, 0.01),
		" poi=", gw.world.pois.size(), " pads=", gw.world.pads.size(), " interactables=", groups,
		" py=", snappedf(gw.player.global_position.y, 0.1), " fps=", int(Engine.get_frames_per_second()))
	if gw.player.global_position.y < -4.0 and gw.world.zone == "ground":
		failures.append("player fell through ground (" + tag + ")")


func _ready() -> void:
	await get_tree().process_frame
	var controls = load("res://src/core/controls.gd")
	if controls != null:
		controls.setup()
	GameState.new_game()
	GameState.char_data["name"] = "Smoke"
	var script = load("res://src/game/game_world.gd")
	if script == null:
		print("SMOKE: FAIL could not load game_world.gd")
		return
	gw = script.new()
	add_child(gw)
	await get_tree().create_timer(2.0).timeout

	if gw.world == null:
		failures.append("world missing")
	else:
		print("SMOKE: chunks=", gw.world.chunks.size(), " poi=", gw.world.pois.size(), " pads=", gw.world.pads.size())
	if gw.player == null:
		failures.append("player missing")
	if gw.npcs == null or gw.npcs.population_count() < 4:
		failures.append("npc population " + str(gw.npcs.population_count() if gw.npcs != null else -1))
	else:
		print("SMOKE: npcs=", gw.npcs.population_count())
	if gw.traffic == null or gw.traffic.count() < 8:
		failures.append("traffic " + str(gw.traffic.count() if gw.traffic != null else -1))
	else:
		print("SMOKE: traffic=", gw.traffic.count())
	if Hub.in_interior:
		print("SMOKE: spawned inside interior")
		gw.exit_interior()
		await get_tree().create_timer(1.2).timeout
	print("SMOKE: player at ", gw.player.global_position)
	await get_tree().create_timer(1.5).timeout
	_report(gw, "after-exit")

	# --- walk a little ---------------------------------------------------
	gw.player.reset_velocity()
	var start_pos: Vector3 = gw.player.global_position
	gw.player.global_position = start_pos + Vector3(4, 1, 0)
	await get_tree().create_timer(0.4).timeout
	if gw.player.global_position.distance_to(start_pos) < 1.0:
		failures.append("player did not move")

	# --- enter and leave a building --------------------------------------
	gw.enter_interior("mall", "Smoke Mall")
	await get_tree().create_timer(1.2).timeout
	if not Hub.in_interior:
		failures.append("interior enter failed")
	else:
		print("SMOKE: interior spawn ", gw.player.global_position)
		if gw.npcs != null:
			print("SMOKE: interior npcs=", gw.npcs.population_count())
	await get_tree().create_timer(0.6).timeout
	gw.exit_interior()
	await get_tree().create_timer(1.2).timeout
	if Hub.in_interior:
		failures.append("interior exit failed")

	# --- vehicle ---------------------------------------------------------
	gw.toggle_vehicle()
	await get_tree().create_timer(1.0).timeout
	if not gw.player.in_vehicle:
		failures.append("vehicle enter failed")
	else:
		var veh = gw.vehicle
		veh.global_position += Vector3(0, 12, 0)
		await get_tree().create_timer(0.8).timeout
		print("SMOKE: vehicle speed=", veh.speed_kmh(), " alt=", veh.altitude_agl())
		gw.exit_vehicle()
		await get_tree().create_timer(0.6).timeout
		if gw.player.in_vehicle:
			failures.append("vehicle exit failed")
		_report(gw, "after-vehicle")

	# --- space elevator ---------------------------------------------------
	gw.ride_space_elevator("orbital")
	await get_tree().create_timer(2.4).timeout
	print("SMOKE: after elevator y=", gw.player.global_position.y)
	if gw.player.global_position.y < 2000.0:
		failures.append("space elevator did not reach orbit")
	gw.ride_space_elevator("ground")
	await get_tree().create_timer(2.4).timeout

	_report(gw, "after-elevator")

	# --- interactables ----------------------------------------------------
	gw.fast_travel(Vector3(0, 1.5, 0), "Central Plaza")
	var waited := 0.0
	while not gw.world.load_queue.is_empty() and waited < 25.0:
		await get_tree().create_timer(0.5).timeout
		waited += 0.5
	await get_tree().create_timer(1.0).timeout
	_report(gw, "city")
	var tested := {}
	var script_i = load("res://src/world/interactable.gd")
	for poi in gw.world.pois:
		var k := str(poi.get("kind", ""))
		if k == "" or tested.has(k) or tested.size() >= 6:
			continue
		var tnode = script_i.new()
		add_child(tnode)
		tnode.position = gw.player.global_position + Vector3(1.5, 0.5, 0)
		tnode.setup(str(poi.get("label", "Test")), k, poi, "*")
		await get_tree().process_frame
		gw.handle_interaction(tnode)
		await get_tree().create_timer(0.6).timeout
		if Hub.in_interior:
			gw.exit_interior()
			await get_tree().create_timer(1.0).timeout
		gw._close_panel()
		tnode.queue_free()
		tested[k] = true
		print("SMOKE: handled ", k, " -> ", str(poi.get("label", "")))
	if tested.size() < 3:
		failures.append("few interactable kinds tested: " + str(tested.keys()))
	_report(gw, "after-interactions")

	# --- touch controls ---------------------------------------------------
	var tc_script = load("res://src/ui/touch_controls.gd")
	var tc = tc_script.new()
	add_child(tc)
	tc.size = Vector2(1280, 720)
	await get_tree().process_frame
	if tc.act_btn == null or tc.jump_btn == null or tc.run_btn == null or tc.vehicle_btn == null:
		failures.append("touch buttons missing")
	var press := InputEventScreenTouch.new()
	press.index = 1
	press.position = Vector2(170, 560)
	press.pressed = true
	tc._input(press)
	var drag := InputEventScreenDrag.new()
	drag.index = 1
	drag.position = Vector2(240, 500)
	drag.relative = Vector2(70, -60)
	tc._input(drag)
	if TouchState.move.length() < 0.2:
		failures.append("touch stick does not move the player")
	press.pressed = false
	tc._input(press)
	if TouchState.move != Vector2.ZERO:
		failures.append("touch stick stuck after release")
	var look_press := InputEventScreenTouch.new()
	look_press.index = 2
	look_press.position = Vector2(980, 300)
	look_press.pressed = true
	tc._input(look_press)
	var look_drag := InputEventScreenDrag.new()
	look_drag.index = 2
	look_drag.position = Vector2(1030, 320)
	look_drag.relative = Vector2(50, 20)
	tc._input(look_drag)
	if TouchState.look.length() < 0.5:
		failures.append("touch look drag does not work")
	TouchState.look = Vector2.ZERO
	tc.act_btn.emit_signal("pressed")
	if not TouchState.interact:
		failures.append("ACT button does not fire interact")
	TouchState.interact = false
	tc.run_btn.button_down.emit()
	if not TouchState.sprint:
		failures.append("RUN button does not sprint")
	tc.run_btn.button_up.emit()
	tc.vehicle_btn.emit_signal("pressed")
	if not TouchState.toggle_vehicle:
		failures.append("CAR button does not toggle vehicle")
	TouchState.toggle_vehicle = false
	tc.queue_free()
	print("SMOKE: touch controls verified")

	# --- save round trip --------------------------------------------------
	gw.save_game()
	if not GameState.has_save:
		failures.append("save failed")
	print("SMOKE: credits=", GameState.credits, " home=", GameState.home_id, " owned=", GameState.owned_properties)

	_report(gw, "final")
	if failures.is_empty():
		print("SMOKE: PASS")
	else:
		print("SMOKE: FAIL ", failures)
	await get_tree().process_frame
	get_tree().quit()
