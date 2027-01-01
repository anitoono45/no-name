extends CharacterBody3D
## player.gd - third person anime character controller with touch + keyboard.

const CharacterMesh = preload("res://src/actors/character_mesh.gd")
const TouchState = preload("res://src/ui/touch_state.gd")
const WorldData = preload("res://src/core/world_data.gd")
const Util = preload("res://src/core/util.gd")

signal prompt_updated(text: String)

var speed_walk := 4.4
var speed_run := 7.4
var speed_sprint := 10.6
var jump_speed := 8.6
var gravity_strength := 24.0
var swim_speed := 4.2
var cam_distance := 5.6
var yaw := 0.0
var pitch := 0.3
var camera: Camera3D
var cam_offset := Vector3(0, 1.62, 0)
var char_nodes := {}
var anim_time := 0.0
var in_vehicle := false
var current_vehicle: Node3D = null
var focus: Node = null
var _focus_tick := 0
var prompt := ""
var mouse_look := false
var footstep_timer := 0.0
var in_water := false
var spawn_pos := Vector3.ZERO
var look_sensitivity := 1.0
var jump_cooldown := 0.0


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1
	floor_max_angle = deg_to_rad(52.0)
	floor_snap_length = 0.5
	slide_on_ceiling = true

	var shape := CapsuleShape3D.new()
	shape.radius = 0.34
	shape.height = 1.75
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.position = Vector3(0, 0.9, 0)
	add_child(cs)

	char_nodes = CharacterMesh.build(self, GameState.char_data)
	look_sensitivity = float(GameState.setting("sensitivity", 1.0))

	camera = Camera3D.new()
	camera.name = "PlayerCamera"
	camera.fov = 68.0
	camera.near = 0.15
	camera.far = 4000.0
	camera.top_level = true
	add_child(camera)
	camera.current = true
	spawn_pos = global_position
	_update_camera(0.016, true)
	if DisplayServer.get_name() != "headless":
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
		mouse_look = true


func reset_velocity() -> void:
	velocity = Vector3.ZERO


func set_active(active: bool) -> void:
	set_process(active)
	set_physics_process(active)
	if char_nodes.has("root"):
		char_nodes["root"].visible = active


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and mouse_look and not in_vehicle:
		yaw -= event.relative.x * 0.0032 * look_sensitivity
		pitch += event.relative.y * 0.0026 * look_sensitivity * (-1.0 if bool(GameState.setting("invert_y", false)) else 1.0)
		pitch = clampf(pitch, -0.45, 1.25)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if DisplayServer.get_name() != "headless":
			Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
			mouse_look = true


func _process(delta: float) -> void:
	if in_vehicle:
		return
	var look := TouchState.consume_look()
	if look.length() > 0.01:
		yaw -= look.x * 0.006 * look_sensitivity
		pitch += look.y * 0.005 * look_sensitivity
		pitch = clampf(pitch, -0.45, 1.25)
	if Input.is_action_pressed("camera_left"):
		yaw += delta * 1.9
	if Input.is_action_pressed("camera_right"):
		yaw -= delta * 1.9

	anim_time += delta
	var planar_speed := Vector2(velocity.x, velocity.z).length()
	CharacterMesh.animate(char_nodes, planar_speed, anim_time, not is_on_floor() and not in_water)
	if planar_speed > 1.2 and is_on_floor():
		footstep_timer -= delta
		if footstep_timer <= 0.0:
			footstep_timer = clampf(1.1 - planar_speed * 0.07, 0.24, 1.0)
			AudioSys.play_sfx("footstep", -22.0, randf_range(0.9, 1.15))

	_update_camera(delta, false)
	_update_focus()
	_handle_actions()


func rebuild_character() -> void:
	if char_nodes.has("root") and is_instance_valid(char_nodes["root"]):
		char_nodes["root"].queue_free()
	char_nodes = CharacterMesh.build(self, GameState.char_data)


func _handle_actions() -> void:
	var game = Hub.game
	if game == null or not is_instance_valid(game):
		return
	if TouchState.consume_interact() or Input.is_action_just_pressed("interact"):
		if focus != null and is_instance_valid(focus):
			game.handle_interaction(focus)
		else:
			GameState.notify("Nothing to interact with here")
	if TouchState.consume_vehicle() or Input.is_action_just_pressed("vehicle"):
		game.toggle_vehicle()
	if Input.is_action_just_pressed("map"):
		game.toggle_map()
	if Input.is_action_just_pressed("pause"):
		if Hub.boot != null:
			Hub.boot.toggle_pause()


func _update_focus() -> void:
	_focus_tick += 1
	if _focus_tick % 4 != 0:
		return
	var best: Node = null
	var best_d := 5.2
	var list := get_tree().get_nodes_in_group("interactable")
	for node in list:
		if not is_instance_valid(node):
			continue
		var d := global_position.distance_to(node.global_position)
		if d < best_d:
			best_d = d
			best = node
	if best != focus:
		focus = best
		prompt = "" if best == null else str(best.prompt)
		prompt_updated.emit(prompt)
		AudioSys.play_sfx("blip", -26.0, 1.4)
	for node in list:
		if is_instance_valid(node) and node.has_method("set_label_visible"):
			node.set_label_visible(node == focus)


func _physics_process(delta: float) -> void:
	if in_vehicle:
		return
	jump_cooldown = maxf(0.0, jump_cooldown - delta)

	in_water = global_position.y < WorldData.SEA_LEVEL - 0.4 and WorldData.is_water(global_position.x, global_position.z)

	var input := Vector2.ZERO
	if Input.is_action_pressed("move_forward"):
		input.y += 1.0
	if Input.is_action_pressed("move_back"):
		input.y -= 1.0
	if Input.is_action_pressed("move_left"):
		input.x -= 1.0
	if Input.is_action_pressed("move_right"):
		input.x += 1.0
	if TouchState.move.length() > 0.12:
		input += TouchState.move
	input = input.limit_length(1.0)

	var forward := Vector3(-sin(yaw), 0.0, -cos(yaw))
	var right := forward.cross(Vector3.UP)
	var dir := (forward * input.y + right * input.x)
	if dir.length() > 1.0:
		dir = dir.normalized()

	var sprinting := Input.is_action_pressed("sprint") or TouchState.sprint
	var target_speed := speed_walk
	if sprinting:
		target_speed = speed_sprint
	elif dir.length() > 0.65:
		target_speed = speed_run
	if in_water:
		target_speed = swim_speed

	var accel := 16.0 if is_on_floor() or in_water else 6.0
	var target_vel := dir * target_speed
	velocity.x = move_toward(velocity.x, target_vel.x, accel * delta * 2.4)
	velocity.z = move_toward(velocity.z, target_vel.z, accel * delta * 2.4)

	if in_water:
		velocity.y = move_toward(velocity.y, 0.0, 12.0 * delta)
		if Input.is_action_pressed("jump") or TouchState.jump:
			velocity.y = 4.0
		elif Input.is_action_pressed("fly_down"):
			velocity.y = -4.0
	else:
		if not is_on_floor():
			velocity.y -= gravity_strength * delta
		elif Input.is_action_just_pressed("jump") or TouchState.consume_jump():
			if jump_cooldown <= 0.0:
				velocity.y = jump_speed
				jump_cooldown = 0.25
				AudioSys.play_sfx("jump", -16.0)

	move_and_slide()

	# Face movement direction
	if dir.length() > 0.2 and char_nodes.has("root"):
		var target_angle := atan2(dir.x, dir.z)
		var root: Node3D = char_nodes["root"]
		root.rotation.y = lerp_angle(root.rotation.y, target_angle, delta * 12.0)

	# Safety net: never fall out of the world.
	if global_position.y < -220.0:
		global_position = spawn_pos
		reset_velocity()


func _update_camera(delta: float, instant: bool) -> void:
	if camera == null:
		return
	var target_pos := global_position + cam_offset
	var cp := cos(pitch)
	var sp := sin(pitch)
	var back := Vector3(sin(yaw) * cp, sp, cos(yaw) * cp)
	var desired := target_pos + back * cam_distance
	var space := get_world_3d().direct_space_state
	if space != null:
		var q := PhysicsRayQueryParameters3D.create(target_pos, desired, 1)
		q.exclude = [get_rid()]
		var hit := space.intersect_ray(q)
		if hit.has("position"):
			var hit_pos: Vector3 = hit["position"]
			var dir_to := (hit_pos - target_pos).normalized()
			desired = hit_pos - dir_to * 0.35
	var lerp_speed := 1.0 if instant else clampf(delta * 12.0, 0.0, 1.0)
	camera.global_position = camera.global_position.lerp(desired, lerp_speed)
	if instant:
		camera.global_position = desired
	camera.look_at(target_pos + Vector3(0, 0.2, 0), Vector3.UP)


func set_vehicle_mode(veh: Node3D) -> void:
	in_vehicle = veh != null
	current_vehicle = veh
	if char_nodes.has("root"):
		char_nodes["root"].visible = not in_vehicle
	if in_vehicle:
		collision_layer = 0
		collision_mask = 0
	else:
		collision_layer = 2
		collision_mask = 1


func camera_position() -> Vector3:
	return camera.global_position if camera != null else global_position


func face_angle(angle_deg: float) -> void:
	yaw = deg_to_rad(angle_deg)
