extends Node3D
## door.gd - automatic sliding door that opens for the player and NPCs.

const MatLib = preload("res://src/core/mat_lib.gd")

var width := 4.0
var height := 3.0
var travel := 1.0
var open_amount := 0.0
var target := 0.0
var leaf_a: Node3D
var leaf_b: Node3D
var lamp: MeshInstance3D
var trigger_radius := 5.5
var check_timer := 0.0
var locked := false
var is_open := false


func build(w := 4.0, h := 3.0, locked_state := false) -> void:
	width = w
	height = h
	locked = locked_state
	var frame_mat: StandardMaterial3D = MatLib.m("metal_dark")
	var glass_mat: Material = MatLib.m("glass")
	leaf_a = Node3D.new()
	leaf_b = Node3D.new()
	add_child(leaf_a)
	add_child(leaf_b)

	var leaf_mesh := BoxMesh.new()
	leaf_mesh.size = Vector3(width * 0.5, height, 0.16)
	var g1 := MeshInstance3D.new()
	g1.mesh = leaf_mesh
	g1.material_override = glass_mat
	leaf_a.add_child(g1)
	var g2 := MeshInstance3D.new()
	g2.mesh = leaf_mesh
	g2.material_override = glass_mat
	leaf_b.add_child(g2)

	var trim := BoxMesh.new()
	trim.size = Vector3(width * 0.5, 0.12, 0.22)
	for leaf in [leaf_a, leaf_b]:
		var t := MeshInstance3D.new()
		t.mesh = trim
		t.material_override = frame_mat
		t.position = Vector3(0, height * 0.5 - 0.06, 0)
		leaf.add_child(t)
		var t2 := MeshInstance3D.new()
		t2.mesh = trim
		t2.material_override = frame_mat
		t2.position = Vector3(0, -height * 0.5 + 0.06, 0)
		leaf.add_child(t2)

	var lamp_mesh := BoxMesh.new()
	lamp_mesh.size = Vector3(width * 0.92, 0.14, 0.2)
	lamp = MeshInstance3D.new()
	lamp.mesh = lamp_mesh
	lamp.material_override = MatLib.m("neon_cyan")
	lamp.position = Vector3(0, height * 0.5 + 0.18, 0)
	add_child(lamp)

	leaf_a.position = Vector3(-width * 0.25, height * 0.5, 0)
	leaf_b.position = Vector3(width * 0.25, height * 0.5, 0)
	_apply_open()


func _process(delta: float) -> void:
	check_timer -= delta
	if check_timer <= 0.0:
		check_timer = 0.18
		_detect()
	open_amount = move_toward(open_amount, target, delta * 2.6)
	_apply_open()


func _detect() -> void:
	var should_open := false
	var world_pos := global_position
	var p = Hub.player
	if p != null and is_instance_valid(p):
		if p.global_position.distance_to(world_pos) < trigger_radius:
			should_open = true
	if not should_open and p != null and is_instance_valid(p) and p.global_position.distance_to(world_pos) < 70.0:
		for npc in get_tree().get_nodes_in_group("npc"):
			if is_instance_valid(npc) and npc.global_position.distance_to(world_pos) < trigger_radius * 0.8:
				should_open = true
				break
	if locked:
		should_open = false
	target = 1.0 if should_open else 0.0
	is_open = open_amount > 0.75


func _apply_open() -> void:
	if leaf_a == null:
		return
	var slide := open_amount * width * 0.48
	leaf_a.position.x = -width * 0.25 - slide
	leaf_b.position.x = width * 0.25 + slide
	if lamp != null:
		var mat: StandardMaterial3D = MatLib.m("neon_cyan" if is_open else "neon_purple")
		lamp.material_override = mat
