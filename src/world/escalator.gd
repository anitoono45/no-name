extends Node3D
## escalator.gd - moving stair platform that carries characters.

const Geo = preload("res://src/core/geo.gd")
const MatLib = preload("res://src/core/mat_lib.gd")
const Util = preload("res://src/core/util.gd")

var start := Vector3.ZERO
var finish := Vector3.ZERO
var belt: AnimatableBody3D
var belt_offset := 0.0
var speed := 2.2
var width := 2.6
var steps: Array = []
var running := true


func build(from: Vector3, to: Vector3, step_count := 12) -> void:
	start = from
	finish = to
	var length := start.distance_to(finish)
	if length < 0.5:
		return
	var dir := (finish - start) / length
	var yaw := rad_to_deg(atan2(dir.x, dir.z))
	var pitch := rad_to_deg(asin(clampf(dir.y, -1.0, 1.0)))

	# side balustrades
	var g = Geo.new()
	var mid := (start + finish) * 0.5
	var b := Basis(Vector3.UP, deg_to_rad(yaw)) * Basis(Vector3.RIGHT, -deg_to_rad(pitch))
	for sx in [-1.0, 1.0]:
		g.add_box(Transform3D(b, mid + Basis(Vector3.UP, deg_to_rad(yaw)) * Vector3(sx * width * 0.55, 0.5, 0)),
			Vector3(0.14, 1.0, length))
	var inst := g.to_instance(MatLib.m("metal"), false)
	if inst != null:
		add_child(inst)
	var neon = Geo.new()
	neon.add_box(Transform3D(b, mid + Vector3(0, 1.05, 0)), Vector3(width * 1.2, 0.12, length))
	var neon_inst := neon.to_instance(MatLib.m("neon_cyan"), false)
	if neon_inst != null:
		add_child(neon_inst)

	# static ramp collider (walkable) so nobody falls through
	var ramp := StaticBody3D.new()
	ramp.collision_layer = 1
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(width, 0.3, length * 1.02)
	cs.shape = bs
	cs.transform = Transform3D(b, mid)
	ramp.add_child(cs)
	add_child(ramp)

	# moving belt
	belt = AnimatableBody3D.new()
	belt.sync_to_physics = false
	belt.collision_layer = 1
	belt.collision_mask = 1
	var belt_cs := CollisionShape3D.new()
	var belt_shape := BoxShape3D.new()
	belt_shape.size = Vector3(width * 0.95, 0.24, minf(length * 0.45, 6.0))
	belt_cs.shape = belt_shape
	belt.add_child(belt_cs)
	var belt_geo = Geo.new()
	belt_geo.add_box(Util.xf(Vector3.ZERO), Vector3(width * 0.95, 0.22, minf(length * 0.45, 6.0)))
	var belt_inst := belt_geo.to_instance(MatLib.m("metal_dark"), false)
	if belt_inst != null:
		belt.add_child(belt_inst)
	var led = Geo.new()
	for i in range(6):
		led.add_box(Util.xf(Vector3(0, 0.14, -minf(length * 0.45, 6.0) * 0.5 + float(i) * 1.0)), Vector3(width * 0.9, 0.03, 0.16))
	var led_inst := led.to_instance(MatLib.m("neon_cyan"), false)
	if led_inst != null:
		belt.add_child(led_inst)
	add_child(belt)
	belt.position = start + Vector3(0, 0.55, 0)


func _process(delta: float) -> void:
	if belt == null or not running:
		return
	var length := start.distance_to(finish)
	var dir := (finish - start) / maxf(length, 0.001)
	belt_offset = fmod(belt_offset + delta * speed, maxf(length, 1.0))
	var travel_span := maxf(length - 6.0, 1.0)
	var t := fmod(belt_offset, travel_span) / travel_span
	belt.position = start + dir * (t * travel_span) + Vector3(0, 0.55, 0)
