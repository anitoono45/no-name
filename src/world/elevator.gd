extends Node3D
## elevator.gd - functional elevator with a cabin that carries the player.

const Geo = preload("res://src/core/geo.gd")
const MatLib = preload("res://src/core/mat_lib.gd")
const Util = preload("res://src/core/util.gd")

var floors: Array = [0.0]
var current_floor := 0
var target_floor := 0
var cabin: AnimatableBody3D
var cabin_doors := []
var moving := false
var speed := 5.0
var door_amount := 0.0
var cabin_size := Vector3(3.2, 3.0, 3.2)
var yaw := 0.0
var shaft_top := 10.0
var label: Label3D
var ride_mode := "loop"


func build(floor_heights: Array, size_v := Vector3(3.2, 3.0, 3.2), base_yaw := 0.0) -> void:
	floors = floor_heights
	floors.sort()
	cabin_size = size_v
	yaw = base_yaw
	shaft_top = float(floors[floors.size() - 1]) - float(floors[0]) + 4.0

	# shaft guide rails
	var rails = Geo.new()
	var shaft_base := Vector3(0, float(floors[0]), 0)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			rails.add_box(Util.xf(shaft_base + Vector3(sx * cabin_size.x * 0.6, shaft_top * 0.5, sz * cabin_size.z * 0.6)),
				Vector3(0.16, shaft_top, 0.16))
	var rail_inst := rails.to_instance(MatLib.m("metal"), false)
	if rail_inst != null:
		add_child(rail_inst)

	# cabin
	cabin = AnimatableBody3D.new()
	cabin.sync_to_physics = true
	cabin.collision_layer = 1
	cabin.collision_mask = 1
	add_child(cabin)
	cabin.position = Vector3(0, float(floors[0]) + 0.05, 0)

	var floor_col := CollisionShape3D.new()
	var fs := BoxShape3D.new()
	fs.size = Vector3(cabin_size.x, 0.2, cabin_size.z)
	floor_col.shape = fs
	floor_col.position = Vector3(0, -0.1, 0)
	cabin.add_child(floor_col)

	var g = Geo.new()
	g.add_box(Util.xf(Vector3(0, -0.08, 0)), Vector3(cabin_size.x, 0.16, cabin_size.z))
	g.add_box(Util.xf(Vector3(0, cabin_size.y - 0.1, 0)), Vector3(cabin_size.x, 0.2, cabin_size.z))
	g.add_box(Util.xf(Vector3(0, cabin_size.y * 0.5, -cabin_size.z * 0.5)), Vector3(cabin_size.x, cabin_size.y, 0.16))
	for sx in [-1.0, 1.0]:
		g.add_box(Util.xf(Vector3(sx * cabin_size.x * 0.5, cabin_size.y * 0.5, 0)), Vector3(0.12, cabin_size.y, cabin_size.z))
	var cabin_inst := g.to_instance(MatLib.m("metal_dark"), false)
	if cabin_inst != null:
		cabin.add_child(cabin_inst)
	var panel = Geo.new()
	panel.add_box(Util.xf(Vector3(0, cabin_size.y * 0.62, -cabin_size.z * 0.5 + 0.12)), Vector3(1.0, 0.5, 0.06))
	var panel_inst := panel.to_instance(MatLib.m("screen_blue"), false)
	if panel_inst != null:
		cabin.add_child(panel_inst)

	# sliding cabin doors
	for i in range(2):
		var leaf := Node3D.new()
		var lg := Geo.new()
		lg.add_box(Util.xf(Vector3.ZERO), Vector3(cabin_size.x * 0.5, cabin_size.y - 0.3, 0.1))
		var li := lg.to_instance(MatLib.m("glass"), false)
		if li != null:
			leaf.add_child(li)
		var trim := Geo.new()
		trim.add_box(Util.xf(Vector3(0, (cabin_size.y - 0.3) * 0.5, 0)), Vector3(cabin_size.x * 0.5, 0.1, 0.14))
		var ti := trim.to_instance(MatLib.m("neon_cyan"), false)
		if ti != null:
			leaf.add_child(ti)
		leaf.position = Vector3((-0.5 if i == 0 else 0.5) * cabin_size.x * 0.5, cabin_size.y * 0.5, cabin_size.z * 0.5)
		cabin.add_child(leaf)
		cabin_doors.append(leaf)

	label = Label3D.new()
	label.text = "LIFT"
	label.font_size = 40
	label.pixel_size = 0.006
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.modulate = Color(0.5, 0.95, 1.0)
	label.position = Vector3(0, cabin_size.y + 0.7, 0)
	cabin.add_child(label)

	# collision walls for the cabin
	for sx in [-1.0, 1.0]:
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(0.2, cabin_size.y, cabin_size.z)
		cs.shape = bs
		cs.position = Vector3(sx * cabin_size.x * 0.5, cabin_size.y * 0.5, 0)
		cabin.add_child(cs)

	var call_area := Area3D.new()
	call_area.name = "ElevatorCall"
	var shape := BoxShape3D.new()
	shape.size = Vector3(cabin_size.x + 1.0, cabin_size.y + 1.0, cabin_size.z + 1.0)
	var cs2 := CollisionShape3D.new()
	cs2.shape = shape
	call_area.add_child(cs2)
	call_area.monitoring = false
	add_child(call_area)

	_place_cabin(0.0)
	add_to_group("elevator")


func call_floor(index: int) -> void:
	var idx := clampi(index, 0, floors.size() - 1)
	if idx == current_floor and not moving:
		return
	target_floor = idx
	moving = true
	AudioSys.play_sfx("elevator", -6.0)


func next_floor() -> void:
	call_floor((current_floor + 1) % floors.size())


func floor_count() -> int:
	return floors.size()


func _process(delta: float) -> void:
	if cabin == null:
		return
	if moving:
		var target_y := float(floors[target_floor]) + 0.05
		var y := move_toward(cabin.position.y, target_y, speed * delta)
		cabin.position.y = y
		door_amount = move_toward(door_amount, 0.0, delta * 3.0)
		if absf(y - target_y) < 0.02:
			cabin.position.y = target_y
			current_floor = target_floor
			moving = false
			AudioSys.play_sfx("land", -10.0)
	else:
		door_amount = move_toward(door_amount, 1.0, delta * 2.0)
	_apply_doors()
	if label != null:
		label.text = "LIFT %dF" % (current_floor + 1)


func _apply_doors() -> void:
	var slide := door_amount * cabin_size.x * 0.48
	for i in range(cabin_doors.size()):
		var leaf: Node3D = cabin_doors[i]
		var base_x := (-0.5 if i == 0 else 0.5) * cabin_size.x * 0.5
		leaf.position.x = base_x + (-slide if i == 0 else slide)
