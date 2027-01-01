extends CharacterBody3D
## vehicle.gd - the player's flying car: arcade flight, landing, cockpit view.

const Geo = preload("res://src/core/geo.gd")
const MatLib = preload("res://src/core/mat_lib.gd")
const Util = preload("res://src/core/util.gd")
const TouchState = preload("res://src/ui/touch_state.gd")

signal exited

var model_id := "skyrider"
var body_color := Color(0.55, 0.3, 0.95)
var max_speed := 62.0
var handling := 1.0
var forward_speed := 0.0
var vertical_speed := 0.0
var yaw := 0.0
var visual_pitch := 0.0
var visual_roll := 0.0
var camera: Camera3D
var cockpit_camera: Camera3D
var cam_mode := 0
var cam_orbit := 0.0
var cam_pitch := 0.38
var occupied := false
var landed := true
var throttle := 0.0
var altitude := 0.0
var body_root: Node3D
var headlight_l: MeshInstance3D
var engine_glow: MeshInstance3D
var hover_phase := 0.0
var engine_time := 0.0


func _ready() -> void:
	collision_layer = 4
	collision_mask = 1
	var shape := BoxShape3D.new()
	shape.size = Vector3(2.6, 1.4, 5.6)
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.position = Vector3(0, 0.7, 0)
	add_child(cs)
	set_physics_process(true)


func build(model: String, color: Color) -> void:
	model_id = model
	body_color = color
	var spec: Dictionary = {}
	for v in preload("res://src/core/world_data.gd").VEHICLES:
		if v["id"] == model:
			spec = v
	if spec.is_empty():
		spec = preload("res://src/core/world_data.gd").VEHICLES[0]
	max_speed = float(spec.get("speed", 62.0))
	handling = float(spec.get("handling", 1.0))

	body_root = Node3D.new()
	add_child(body_root)

	var body_mat := MatLib.colored("metal", color)
	var body_geo = Geo.new()
	body_geo.add_box(Util.xf(Vector3(0, 0.6, 0)), Vector3(2.4, 0.7, 5.0))
	body_geo.add_box(Util.xf(Vector3(0, 0.95, -1.4)), Vector3(1.9, 0.4, 2.2))
	body_geo.add_box(Util.xf(Vector3(0, 0.5, -2.9)), Vector3(1.6, 0.45, 1.2))
	body_geo.add_box(Util.xf(Vector3(0, 0.55, 2.6)), Vector3(2.0, 0.5, 0.8))
	for sx in [-1.0, 1.0]:
		body_geo.add_box(Util.xf(Vector3(sx * 1.35, 0.6, 0.4)), Vector3(0.5, 0.28, 2.6))
		body_geo.add_box(Util.xf(Vector3(sx * 1.5, 0.45, 1.6)), Vector3(0.3, 0.2, 0.9))
	var body_inst := body_geo.to_instance(body_mat, true)
	if body_inst != null:
		body_root.add_child(body_inst)

	var glass_geo = Geo.new()
	glass_geo.add_box(Util.xf(Vector3(0, 1.05, -0.6)), Vector3(1.7, 0.55, 1.9))
	var glass_inst := glass_geo.to_instance(MatLib.m("vehicle_glass"), false)
	if glass_inst != null:
		body_root.add_child(glass_inst)

	var glow_geo = Geo.new()
	glow_geo.add_box(Util.xf(Vector3(0, 0.62, 3.02)), Vector3(1.9, 0.16, 0.12))
	glow_geo.add_box(Util.xf(Vector3(0, 0.2, 2.2)), Vector3(2.2, 0.1, 0.6))
	headlight_l = glow_geo.to_instance(MatLib.m("neon_cyan"), false)
	if headlight_l != null:
		body_root.add_child(headlight_l)

	var tail_geo = Geo.new()
	tail_geo.add_box(Util.xf(Vector3(0, 0.7, -3.06)), Vector3(1.8, 0.14, 0.1))
	var tail_inst := tail_geo.to_instance(MatLib.m("neon_pink"), false)
	if tail_inst != null:
		body_root.add_child(tail_inst)

	var thruster_geo = Geo.new()
	for sx in [-1.0, 1.0]:
		thruster_geo.add_cyl(Util.xf(Vector3(sx * 0.85, 0.35, -2.4)), 0.42, 0.32, 0.7, 10, true)
	engine_glow = thruster_geo.to_instance(MatLib.m("neon_purple"), false)
	if engine_glow != null:
		body_root.add_child(engine_glow)

	var light := OmniLight3D.new()
	light.position = Vector3(0, 0.6, 2.4)
	light.light_color = Color(0.5, 0.9, 1.0)
	light.light_energy = 1.4
	light.omni_range = 14.0
	body_root.add_child(light)

	camera = Camera3D.new()
	camera.fov = 72.0
	camera.near = 0.2
	camera.far = 4500.0
	camera.top_level = true
	add_child(camera)

	cockpit_camera = Camera3D.new()
	cockpit_camera.fov = 82.0
	cockpit_camera.near = 0.08
	cockpit_camera.far = 4500.0
	cockpit_camera.position = Vector3(0, 1.15, -0.4)
	add_child(cockpit_camera)

	altitude = global_position.y


func _physics_process(delta: float) -> void:
	if not occupied:
		return
	var throttle_in := 0.0
	var steer := 0.0
	var lift := 0.0
	if Input.is_action_pressed("move_forward"):
		throttle_in += 1.0
	if Input.is_action_pressed("move_back"):
		throttle_in -= 1.0
	if Input.is_action_pressed("move_left"):
		steer -= 1.0
	if Input.is_action_pressed("move_right"):
		steer += 1.0
	if Input.is_action_pressed("fly_up"):
		lift += 1.0
	if Input.is_action_pressed("fly_down"):
		lift -= 1.0
	if absf(TouchState.move.y) > 0.15:
		throttle_in = -TouchState.move.y
	if absf(TouchState.move.x) > 0.15:
		steer = TouchState.move.x
	lift += TouchState.ascend

	var boost := Input.is_action_pressed("boost") or TouchState.boost
	throttle = move_toward(throttle, throttle_in, delta * 2.4)
	var target_speed := throttle * max_speed * (1.45 if boost else 1.0)
	forward_speed = move_toward(forward_speed, target_speed, delta * 26.0 * handling * (2.0 if throttle_in == 0.0 else 1.0))

	yaw -= steer * delta * 1.35 * handling
	visual_roll = lerp_angle(visual_roll, -steer * 0.42, delta * 4.0)
	visual_pitch = lerp_angle(visual_pitch, -throttle * 0.08 + lift * 0.1, delta * 3.0)

	# Vertical control with ground avoidance
	var ground_dist := _ground_distance()
	var auto_hover := 2.4
	if lift > 0.1:
		vertical_speed = move_toward(vertical_speed, 16.0 * lift, delta * 30.0)
	elif lift < -0.1:
		vertical_speed = move_toward(vertical_speed, 14.0 * lift, delta * 30.0)
	else:
		vertical_speed = move_toward(vertical_speed, 0.0, delta * 18.0)
	if ground_dist < auto_hover and vertical_speed < 0.0:
		vertical_speed = 0.0
		global_position.y = maxf(global_position.y, global_position.y - ground_dist + auto_hover)

	landed = ground_dist < auto_hover + 0.35 and absf(forward_speed) < 3.0

	var forward := Vector3(-sin(yaw), 0.0, -cos(yaw))
	velocity = forward * forward_speed + Vector3(0, vertical_speed, 0)
	move_and_slide()
	altitude = global_position.y

	if body_root != null:
		body_root.rotation.z = visual_roll
		body_root.rotation.x = visual_pitch
		engine_time += delta
		body_root.position.y = sin(engine_time * 3.0) * 0.03
		if engine_glow != null:
			var intensity := clampf(absf(forward_speed) / maxf(max_speed, 1.0), 0.15, 1.6)
			engine_glow.scale = Vector3(1.0, 1.0, 0.6 + intensity)
	AudioSys.engine_active(true, clampf(absf(forward_speed) / maxf(max_speed, 1.0), 0.0, 1.0))
	_update_camera(delta)


func _ground_distance() -> float:
	var space := get_world_3d().direct_space_state
	if space == null:
		return 100.0
	var from := global_position + Vector3(0, 0.6, 0)
	var q := PhysicsRayQueryParameters3D.create(from, from + Vector3(0, -60, 0), 1)
	q.exclude = [get_rid()]
	var hit := space.intersect_ray(q)
	if hit.has("position"):
		return from.y - float((hit["position"] as Vector3).y)
	return 100.0


func _update_camera(delta: float) -> void:
	if camera == null:
		return
	if cam_mode == 1:
		cockpit_camera.current = true
		cockpit_camera.rotation = Vector3(visual_pitch, yaw, visual_roll)
		return
	cockpit_camera.current = false
	camera.current = true
	var target := global_position + Vector3(0, 2.0, 0)
	var cam_angle: float = yaw + cam_orbit
	var back := Vector3(sin(cam_angle) * cos(cam_pitch), sin(cam_pitch), cos(cam_angle) * cos(cam_pitch)).normalized()
	var desired := target + back * 9.5
	var space := get_world_3d().direct_space_state
	if space != null:
		var q := PhysicsRayQueryParameters3D.create(target, desired, 1)
		q.exclude = [get_rid()]
		var hit := space.intersect_ray(q)
		if hit.has("position"):
			desired = (hit["position"] as Vector3) + (target - (hit["position"] as Vector3)).normalized() * 0.6
	camera.global_position = camera.global_position.lerp(desired, clampf(delta * 5.0, 0.0, 1.0))
	camera.look_at(target, Vector3.UP)


func _process(delta: float) -> void:
	if not occupied:
		return
	if Input.is_action_just_pressed("camera_toggle"):
		toggle_cam()
	if Input.is_action_just_pressed("exit_vehicle") or TouchState.consume_vehicle():
		request_exit()
	var look := TouchState.consume_look()
	if look.length() > 0.01:
		cam_orbit -= look.x * 0.005
		cam_pitch = clampf(cam_pitch + look.y * 0.0035, 0.02, 1.15)
	else:
		cam_orbit = lerpf(cam_orbit, 0.0, clampf(delta * 1.4, 0.0, 1.0))


func toggle_cam() -> void:
	cam_mode = 1 - cam_mode
	AudioSys.play_sfx("blip", -18.0, 1.1 if cam_mode == 1 else 0.9)


func request_exit() -> void:
	var game = Hub.game
	if game != null and is_instance_valid(game):
		game.exit_vehicle()
	else:
		exited.emit()


func enter() -> void:
	occupied = true
	set_physics_process(true)
	camera.current = cam_mode == 0
	AudioSys.play_sfx("takeoff", -8.0)


func leave() -> void:
	occupied = false
	set_physics_process(false)
	AudioSys.engine_active(false)


func speed_kmh() -> float:
	return absf(forward_speed) * 3.6


func altitude_agl() -> float:
	return _ground_distance()
