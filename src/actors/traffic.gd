extends Node3D
## traffic.gd - aerial traffic simulation. Vehicles follow illuminated lanes,
## keep their distance from the car ahead, and occasionally dock at pads.

const Geo = preload("res://src/core/geo.gd")
const MatLib = preload("res://src/core/mat_lib.gd")
const Util = preload("res://src/core/util.gd")
const WorldData = preload("res://src/core/world_data.gd")

const LANE_HEIGHTS := [5.5, 14.0, 42.0, 68.0, 96.0, 132.0, 170.0]
const LANE_SPACING := 256.0

var vehicles: Array = []
var lanes: Array = []
var player: Node3D
var max_vehicles := 34
var spawn_radius := 420.0
var recycle_timer := 0.0
var mesh_body: ArrayMesh
var mesh_lights: ArrayMesh
var mat_body: StandardMaterial3D
var mat_lights: MeshInstance3D


func setup(player_node: Node3D) -> void:
	player = player_node
	_build_meshes()
	_build_lanes()
	for i in range(max_vehicles):
		_spawn_vehicle(i)


func _build_meshes() -> void:
	var body = Geo.new()
	body.add_box(Util.xf(Vector3(0, 0, 0)), Vector3(2.2, 0.7, 4.8))
	body.add_box(Util.xf(Vector3(0, 0.35, -0.6)), Vector3(1.7, 0.45, 2.0))
	body.add_box(Util.xf(Vector3(0, 0.05, 2.4)), Vector3(1.8, 0.4, 0.6))
	mesh_body = body.commit(MatLib.m("metal_dark"))
	var lights = Geo.new()
	lights.add_box(Util.xf(Vector3(0, 0.05, -2.42)), Vector3(1.8, 0.14, 0.1))
	lights.add_box(Util.xf(Vector3(0, 0.3, 2.55)), Vector3(1.6, 0.14, 0.1))
	mesh_lights = lights.commit(MatLib.m("neon_cyan"))


func _build_lanes() -> void:
	lanes.clear()
	var idx := 0
	for i in range(-4, 5):
		for h in LANE_HEIGHTS:
			var z := float(i) * LANE_SPACING
			lanes.append({"dir": Vector3(1, 0, 0), "y": h, "offset": z, "axis": 0, "index": idx})
			lanes.append({"dir": Vector3(-1, 0, 0), "y": h + 4.0, "offset": z + 20.0, "axis": 0, "index": idx + 1})
			idx += 2
	for i in range(-4, 5):
		for h in LANE_HEIGHTS:
			var x := float(i) * LANE_SPACING
			lanes.append({"dir": Vector3(0, 0, 1), "y": h + 2.0, "offset": x, "axis": 1, "index": idx})
			lanes.append({"dir": Vector3(0, 0, -1), "y": h + 6.0, "offset": x + 20.0, "axis": 1, "index": idx + 1})
			idx += 2


func _spawn_vehicle(slot: int) -> void:
	var rng := Util.rng(slot * 7717 + Time.get_ticks_msec() / 4000)
	var lane: Dictionary = lanes[rng.randi_range(0, lanes.size() - 1)]
	var node := Node3D.new()
	var body := MeshInstance3D.new()
	body.mesh = mesh_body
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(body)
	var light := MeshInstance3D.new()
	light.mesh = mesh_lights
	light.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(light)
	add_child(node)
	var along := rng.randf_range(-420.0, 420.0)
	var entry := {
		"node": node,
		"lane": lane,
		"along": along,
		"speed": rng.randf_range(22.0, 40.0),
		"base_speed": rng.randf_range(22.0, 40.0),
		"dock_timer": 0.0,
		"docking": false,
		"local_y": 0.0,
	}
	vehicles.append(entry)
	_position_vehicle(entry)


func _position_vehicle(v: Dictionary) -> void:
	var lane: Dictionary = v["lane"]
	var dir: Vector3 = lane["dir"]
	var axis: int = lane["axis"]
	var offset: float = lane["offset"]
	var along: float = v["along"]
	var pos := Vector3.ZERO
	if axis == 0:
		pos = Vector3(along, float(lane["y"]) + float(v["local_y"]), offset)
	else:
		pos = Vector3(offset, float(lane["y"]) + float(v["local_y"]), along)
	var node: Node3D = v["node"]
	node.position = pos
	var yaw := rad_to_deg(atan2(dir.x, dir.z))
	node.rotation_degrees = Vector3(0, yaw, 0)


func _process(delta: float) -> void:
	if player == null or not is_instance_valid(player):
		return
	var ppos: Vector3 = player.global_position
	var min_gap := 22.0
	for i in range(vehicles.size()):
		var v: Dictionary = vehicles[i]
		var lane: Dictionary = v["lane"]
		var speed: float = v["speed"]
		# keep distance from the vehicle ahead on the same lane
		for j in range(vehicles.size()):
			if i == j:
				continue
			var o: Dictionary = vehicles[j]
			if o["lane"] != lane:
				continue
			var gap: float = (o["along"] - v["along"]) * (1.0 if lane["dir"].x + lane["dir"].z > 0.0 else -1.0)
			if gap > 0.0 and gap < min_gap:
				speed = minf(speed, maxf(float(o["speed"]) - 4.0, 4.0))
		speed = move_toward(speed, float(v["base_speed"]), delta * 8.0)
		v["speed"] = speed
		v["along"] = float(v["along"]) + speed * delta
		if float(v["along"]) > 480.0:
			v["along"] = -480.0
		elif float(v["along"]) < -480.0:
			v["along"] = 480.0
		# occasional docking manoeuvre toward a landing pad
		if not v["docking"] and randf() < 0.0025:
			v["docking"] = true
			v["dock_timer"] = 0.0
		if v["docking"]:
			v["dock_timer"] = float(v["dock_timer"]) + delta
			var t: float = float(v["dock_timer"])
			if t < 2.0:
				v["local_y"] = lerpf(float(v["local_y"]), -24.0, delta * 1.4)
			elif t < 4.0:
				v["local_y"] = lerpf(float(v["local_y"]), -26.0, delta * 2.0)
			else:
				v["local_y"] = lerpf(float(v["local_y"]), 0.0, delta * 1.6)
				if t > 7.0:
					v["docking"] = false
					v["local_y"] = 0.0
		else:
			v["local_y"] = lerpf(float(v["local_y"]), 0.0, delta * 2.0)
		_position_vehicle(v)
		# recycle far vehicles around the player
		var node: Node3D = v["node"]
		var d: float = node.position.distance_to(ppos)
		if d > spawn_radius * 1.6:
			var lane2: Dictionary = lanes[randi() % lanes.size()]
			v["lane"] = lane2
			var axis2: int = lane2["axis"]
			if axis2 == 0:
				v["along"] = ppos.x + randf_range(-380.0, 380.0)
			else:
				v["along"] = ppos.z + randf_range(-380.0, 380.0)
			v["speed"] = randf_range(22.0, 40.0)
			_position_vehicle(v)
		node.visible = d < spawn_radius * 1.35


func count() -> int:
	return vehicles.size()
