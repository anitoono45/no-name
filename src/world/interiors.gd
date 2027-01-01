extends RefCounted
## interiors.gd - fully explorable interiors, generated on demand in a
## dedicated interior zone and entered through automatic doors.

const Batch = preload("res://src/core/batch.gd")
const Geo = preload("res://src/core/geo.gd")
const MatLib = preload("res://src/core/mat_lib.gd")
const Util = preload("res://src/core/util.gd")
const Door = preload("res://src/world/door.gd")
const Elevator = preload("res://src/world/elevator.gd")
const Escalator = preload("res://src/world/escalator.gd")
const Interactable = preload("res://src/world/interactable.gd")
const WorldData = preload("res://src/core/world_data.gd")

const INTERIOR_ORIGIN := Vector3(30000, 0, 0)


static func build(kind: String, ctx := {}) -> Node3D:
	var root := Node3D.new()
	root.name = "Interior_" + kind
	root.position = INTERIOR_ORIGIN
	var batch = Batch.new()
	var spawn := Vector3(0, 0.2, 14)
	match kind:
		"mall":
			spawn = _mall(batch, root)
		"office":
			spawn = _office(batch, root)
		"hotel":
			spawn = _hotel(batch, root)
		"restaurant":
			spawn = _restaurant(batch, root)
		"hospital":
			spawn = _hospital(batch, root)
		"university":
			spawn = _university(batch, root)
		"school":
			spawn = _school(batch, root)
		"factory":
			spawn = _factory(batch, root)
		"lab":
			spawn = _lab(batch, root)
		"spaceport":
			spawn = _spaceport(batch, root)
		"elevator_terminal":
			spawn = _elevator_terminal(batch, root)
		"underwater":
			spawn = _underwater(batch, root)
		"orbital":
			spawn = _orbital(batch, root)
		"resort":
			spawn = _resort(batch, root)
		"observatory":
			spawn = _observatory(batch, root)
		"apartment", "house":
			spawn = _apartment(batch, root)
		_:
			spawn = _apartment(batch, root)
	batch.flush(root)
	batch.build_collision(root)
	root.set_meta("spawn", INTERIOR_ORIGIN + spawn)
	root.set_meta("kind", kind)
	return root


# ---------------------------------------------------------------------------
# Building blocks
# ---------------------------------------------------------------------------
static func _wall(batch, a: Vector3, b: Vector3, height: float, thick := 0.24, key := "wall_white") -> void:
	var mid := (a + b) * 0.5 + Vector3(0, height * 0.5, 0)
	var length := a.distance_to(b)
	if length < 0.05:
		return
	var yaw := rad_to_deg(atan2(b.x - a.x, b.z - a.z))
	var horiz := absf(b.x - a.x) > absf(b.z - a.z)
	var size_v := Vector3(length, height, thick) if horiz else Vector3(thick, height, length)
	batch.geo(key, MatLib.m(key)).add_box(Transform3D(Basis(), mid), size_v)
	batch.add_collider(mid, size_v)


static func _floor_slab(batch, center: Vector3, size_v: Vector3, key := "floor_tile", thick := 0.3) -> void:
	batch.geo(key, MatLib.m(key)).add_box(Util.xf(center + Vector3(0, -thick * 0.5, 0)), Vector3(size_v.x, thick, size_v.z))
	batch.add_collider(center + Vector3(0, -thick * 0.5, 0), Vector3(size_v.x, thick, size_v.z))


static func _ceiling(batch, center: Vector3, size_v: Vector3, key := "ceiling") -> void:
	batch.geo(key, MatLib.m(key)).add_box(Util.xf(center + Vector3(0, size_v.y, 0)), Vector3(size_v.x, 0.3, size_v.z))
	batch.add_collider(center + Vector3(0, size_v.y, 0), Vector3(size_v.x, 0.3, size_v.z))


## Room with a door gap on one side (0=+Z, 1=-Z, 2=+X, 3=-X).
static func _shell(batch, center: Vector3, size_v: Vector3, floor_key := "floor_tile",
		wall_key := "wall_white", door_side := 0, door_w := 5.0, door_h := 3.4, ceil_key := "ceiling") -> void:
	var hx := size_v.x * 0.5
	var hz := size_v.z * 0.5
	var h := size_v.y
	_floor_slab(batch, center, size_v, floor_key)
	_ceiling(batch, center, size_v, ceil_key)
	var base := center
	# +Z / -Z walls
	for side in [0, 1]:
		var z := hz if side == 0 else -hz
		var p0 := base + Vector3(-hx, 0, z)
		var p1 := base + Vector3(hx, 0, z)
		if door_side == side:
			var gap := door_w * 0.5
			_wall(batch, p0, base + Vector3(-gap, 0, z), h, 0.24, wall_key)
			_wall(batch, base + Vector3(gap, 0, z), p1, h, 0.24, wall_key)
			batch.geo(wall_key, MatLib.m(wall_key)).add_box(Util.xf(base + Vector3(0, h - door_h * 0.5, z)),
				Vector3(door_w, h - door_h, 0.24))
		else:
			_wall(batch, p0, p1, h, 0.24, wall_key)
	# +X / -X walls
	for side in [2, 3]:
		var x := hx if side == 2 else -hx
		var q0 := base + Vector3(x, 0, -hz)
		var q1 := base + Vector3(x, 0, hz)
		if door_side == side:
			var gap2 := door_w * 0.5
			_wall(batch, q0, base + Vector3(x, 0, -gap2), h, 0.24, wall_key)
			_wall(batch, base + Vector3(x, 0, gap2), q1, h, 0.24, wall_key)
			batch.geo(wall_key, MatLib.m(wall_key)).add_box(Util.xf(base + Vector3(x, h - door_h * 0.5, 0)),
				Vector3(0.24, h - door_h, door_w))
		else:
			_wall(batch, q0, q1, h, 0.24, wall_key)


static func _window_wall(batch, a: Vector3, b: Vector3, height: float, key := "glass") -> void:
	var mid := (a + b) * 0.5 + Vector3(0, height * 0.5, 0)
	var length := a.distance_to(b)
	var horiz := absf(b.x - a.x) > absf(b.z - a.z)
	var size_v := Vector3(length, height, 0.12) if horiz else Vector3(0.12, height, length)
	batch.geo(key, MatLib.m(key), false).add_box(Transform3D(Basis(), mid), size_v)
	var frame = batch.geo("metal", MatLib.m("metal"))
	var yaw := rad_to_deg(atan2(b.x - a.x, b.z - a.z))
	frame.add_box(Util.xf(mid + Vector3(0, height * 0.5, 0), yaw), Vector3(length, 0.12, 0.18) if horiz else Vector3(0.18, 0.12, length))
	frame.add_box(Util.xf(mid - Vector3(0, height * 0.5 - 0.06, 0), yaw), Vector3(length, 0.12, 0.18) if horiz else Vector3(0.18, 0.12, length))


static func _prop(batch, kind: String, pos: Vector3, yaw := 0.0, scale_v := 1.0) -> void:
	var b := Basis(Vector3.UP, deg_to_rad(yaw))
	match kind:
		"sofa":
			var fab = batch.geo("fabric_blue", MatLib.m("fabric_blue"))
			fab.add_box(Transform3D(b, pos + Vector3(0, 0.35 * scale_v, 0)), Vector3(2.6, 0.5, 1.0) * scale_v)
			fab.add_box(Transform3D(b, pos + b * Vector3(0, 0.8 * scale_v, -0.4) * scale_v), Vector3(2.6, 0.7, 0.3) * scale_v)
			for sx in [-1.2, 1.2]:
				fab.add_box(Transform3D(b, pos + b * Vector3(sx * scale_v, 0.6 * scale_v, 0)), Vector3(0.3, 0.7, 1.0) * scale_v)
			batch.add_collider(pos + Vector3(0, 0.45, 0), Vector3(2.6, 0.9, 1.1) * scale_v, yaw)
		"table":
			var wood = batch.geo("wood", MatLib.m("wood"))
			wood.add_box(Transform3D(b, pos + Vector3(0, 0.75, 0)), Vector3(1.8, 0.1, 1.0) * scale_v)
			for sx in [-0.8, 0.8]:
				for sz in [-0.4, 0.4]:
					wood.add_box(Transform3D(b, pos + b * Vector3(sx, 0.37, sz) * scale_v), Vector3(0.1, 0.75, 0.1) * scale_v)
		"chair":
			var metal = batch.geo("metal", MatLib.m("metal"))
			metal.add_box(Transform3D(b, pos + Vector3(0, 0.45, 0)), Vector3(0.5, 0.08, 0.5))
			metal.add_box(Transform3D(b, pos + b * Vector3(0, 0.75, -0.22)), Vector3(0.5, 0.6, 0.08))
			metal.add_cyl(Util.xf(pos), 0.06, 0.06, 0.45, 5, true)
		"bed":
			var fab2 = batch.geo("fabric_dark", MatLib.m("fabric_dark"))
			fab2.add_box(Transform3D(b, pos + Vector3(0, 0.3, 0)), Vector3(2.2, 0.55, 2.4))
			var sheet = batch.geo("wall_white", MatLib.m("wall_white"))
			sheet.add_box(Transform3D(b, pos + Vector3(0, 0.62, 0.1)), Vector3(2.1, 0.12, 2.0))
			var head = batch.geo("wood", MatLib.m("wood"))
			head.add_box(Transform3D(b, pos + b * Vector3(0, 0.7, -1.25)), Vector3(2.4, 1.4, 0.2))
			batch.add_collider(pos + Vector3(0, 0.5, 0), Vector3(2.2, 1.0, 2.4), yaw)
		"desk":
			var wood2 = batch.geo("wood", MatLib.m("wood"))
			wood2.add_box(Transform3D(b, pos + Vector3(0, 0.75, 0)), Vector3(2.4, 0.1, 1.1))
			wood2.add_box(Transform3D(b, pos + b * Vector3(0, 0.4, 0)), Vector3(0.3, 0.7, 0.9))
			var scr = batch.geo("screen_blue", MatLib.m("screen_blue"), false)
			scr.add_box(Transform3D(b, pos + b * Vector3(0, 1.15, -0.4)), Vector3(1.2, 0.7, 0.06))
			batch.add_collider(pos + Vector3(0, 0.75, 0), Vector3(2.4, 0.9, 1.1), yaw)
		"counter":
			var stone = batch.geo("marble", MatLib.m("marble"))
			stone.add_box(Transform3D(b, pos + Vector3(0, 0.55, 0)), Vector3(4.0, 1.1, 1.0) * scale_v)
			var neon = batch.geo("neon_cyan", MatLib.m("neon_cyan"), false)
			neon.add_box(Transform3D(b, pos + Vector3(0, 1.14, 0)), Vector3(4.0, 0.08, 1.02) * scale_v)
			batch.add_collider(pos + Vector3(0, 0.55, 0), Vector3(4.0, 1.1, 1.0) * scale_v, yaw)
		"shelf":
			var metal2 = batch.geo("metal_dark", MatLib.m("metal_dark"))
			metal2.add_box(Transform3D(b, pos + Vector3(0, 1.1, 0)), Vector3(3.0, 2.2, 0.4) * scale_v)
			for i in range(3):
				var neon2 = batch.geo("neon_purple", MatLib.m("neon_purple"), false)
				neon2.add_box(Transform3D(b, pos + b * Vector3(0, 0.5 + float(i) * 0.65, 0.22) * scale_v), Vector3(2.8, 0.06, 0.06) * scale_v)
			batch.add_collider(pos + Vector3(0, 1.1, 0), Vector3(3.0, 2.2, 0.5) * scale_v, yaw)
		"plant":
			var pot = batch.geo("stone", MatLib.m("stone"))
			pot.add_cyl(Util.xf(pos), 0.42, 0.5, 0.6, 8, true)
			var leaf = batch.geo("plant", MatLib.m("plant"))
			leaf.add_sphere(Util.xf(pos + Vector3(0, 1.15, 0), 0.0, Vector3(1.0, 1.2, 1.0)), 0.7, 7, 5)
		"tree_indoor":
			var pot2 = batch.geo("stone", MatLib.m("stone"))
			pot2.add_cyl(Util.xf(pos), 0.7, 0.8, 0.8, 8, true)
			var trunk = batch.geo("trunk", MatLib.m("trunk"))
			trunk.add_cyl(Util.xf(pos + Vector3(0, 0.8, 0)), 0.22, 0.18, 3.2, 6, true)
			var leaves = batch.geo("plant", MatLib.m("plant"))
			leaves.add_sphere(Util.xf(pos + Vector3(0, 4.4, 0), 0.0, Vector3(1.0, 0.85, 1.0)), 1.8, 8, 6)
			batch.add_collider(pos + Vector3(0, 2.0, 0), Vector3(1.4, 4.0, 1.4))
		"screen":
			var frame = batch.geo("metal_dark", MatLib.m("metal_dark"))
			frame.add_box(Transform3D(b, pos + Vector3(0, 1.7, 0)), Vector3(3.2, 1.9, 0.16))
			var scr2 = batch.geo("screen", MatLib.m("screen"), false)
			scr2.add_box(Transform3D(b, pos + b * Vector3(0, 1.7, 0.1)), Vector3(3.0, 1.7, 0.04))
		"tv":
			var cab = batch.geo("wood", MatLib.m("wood"))
			cab.add_box(Transform3D(b, pos + Vector3(0, 0.35, 0)), Vector3(3.0, 0.7, 0.7))
			var scr3 = batch.geo("screen_blue", MatLib.m("screen_blue"), false)
			scr3.add_box(Transform3D(b, pos + b * Vector3(0, 1.4, 0)), Vector3(2.6, 1.5, 0.08))
		"kitchen":
			var cab2 = batch.geo("wall_white", MatLib.m("wall_white"))
			cab2.add_box(Transform3D(b, pos + Vector3(0, 0.5, 0)), Vector3(4.4, 1.0, 1.0))
			var top = batch.geo("marble", MatLib.m("marble"))
			top.add_box(Transform3D(b, pos + Vector3(0, 1.05, 0)), Vector3(4.4, 0.1, 1.05))
			var burners = batch.geo("metal_dark", MatLib.m("metal_dark"))
			for i in range(2):
				burners.add_cyl(Util.xf(pos + b * Vector3(-1.0 + float(i) * 2.0, 1.12, 0)), 0.28, 0.28, 0.04, 8, true)
			batch.add_collider(pos + Vector3(0, 0.55, 0), Vector3(4.4, 1.1, 1.0), yaw)
		"bath":
			var wc = batch.geo("wall_white", MatLib.m("wall_white"))
			wc.add_box(Transform3D(b, pos + Vector3(0, 0.3, 0)), Vector3(0.5, 0.6, 0.7))
			wc.add_box(Transform3D(b, pos + b * Vector3(0, 0.65, -0.3)), Vector3(0.5, 0.5, 0.2))
			var sink = batch.geo("marble", MatLib.m("marble"))
			sink.add_box(Transform3D(b, pos + b * Vector3(1.4, 0.85, 0)), Vector3(1.4, 0.12, 0.6))
		"lamp":
			var stand = batch.geo("metal", MatLib.m("metal"))
			stand.add_cyl(Util.xf(pos), 0.05, 0.05, 2.2, 5, true)
			var glow = batch.geo("lamp_warm", MatLib.m("lamp_warm"), false)
			glow.add_sphere(Util.xf(pos + Vector3(0, 2.3, 0)), 0.28, 6, 4)
		"bench_seat":
			var fab3 = batch.geo("fabric_red", MatLib.m("fabric_red"))
			fab3.add_box(Transform3D(b, pos + Vector3(0, 0.45, 0)), Vector3(0.6, 0.12, 0.6))
			fab3.add_box(Transform3D(b, pos + b * Vector3(0, 0.85, -0.26)), Vector3(0.6, 0.7, 0.1))
			batch.geo("metal", MatLib.m("metal")).add_cyl(Util.xf(pos), 0.05, 0.05, 0.45, 5, true)
		"cinema_seat":
			var fab4 = batch.geo("fabric_dark", MatLib.m("fabric_dark"))
			fab4.add_box(Transform3D(b, pos + Vector3(0, 0.4, 0)), Vector3(0.7, 0.5, 0.7))
			fab4.add_box(Transform3D(b, pos + b * Vector3(0, 0.85, -0.3)), Vector3(0.7, 0.8, 0.12))
		"machine":
			var body = batch.geo("metal_dark", MatLib.m("metal_dark"))
			body.add_box(Transform3D(b, pos + Vector3(0, 1.2, 0)), Vector3(2.4, 2.4, 2.0) * scale_v)
			var scr4 = batch.geo("screen_blue", MatLib.m("screen_blue"), false)
			scr4.add_box(Transform3D(b, pos + b * Vector3(0, 1.6, 1.02) * scale_v), Vector3(1.8, 1.0, 0.05) * scale_v)
			var strip = batch.geo("neon_amber", MatLib.m("neon_amber"), false)
			strip.add_box(Transform3D(b, pos + b * Vector3(0, 0.4, 1.02) * scale_v), Vector3(2.0, 0.08, 0.05) * scale_v)
			batch.add_collider(pos + Vector3(0, 1.2, 0), Vector3(2.4, 2.4, 2.0) * scale_v, yaw)
		"server_rack":
			var rack = batch.geo("metal_dark", MatLib.m("metal_dark"))
			rack.add_box(Transform3D(b, pos + Vector3(0, 1.1, 0)), Vector3(1.0, 2.2, 0.8))
			var leds = batch.geo("neon_green", MatLib.m("neon_green"), false)
			for i in range(6):
				leds.add_box(Transform3D(b, pos + b * Vector3(0.3, 0.4 + float(i) * 0.3, 0.42)), Vector3(0.1, 0.06, 0.04))
			batch.add_collider(pos + Vector3(0, 1.1, 0), Vector3(1.0, 2.2, 0.8), yaw)
		"aisle_rail":
			batch.geo("metal", MatLib.m("metal")).add_box(Transform3D(b, pos + Vector3(0, 0.55, 0)), Vector3(6.0, 1.1, 0.1))
		"poster":
			batch.geo("holo_pink", MatLib.m("holo_pink"), false).add_box(Transform3D(b, pos + Vector3(0, 2.0, 0)), Vector3(1.6, 2.4, 0.05))


static func _stairs(batch, from: Vector3, to: Vector3, width := 2.4, steps := 12) -> void:
	var diff := to - from
	for i in range(steps):
		var t := float(i) / float(steps)
		var t2 := float(i + 1) / float(steps)
		var step_h := diff.y / float(steps)
		var center := from.lerp(to, (t + t2) * 0.5)
		var step_size := Vector3(width, maxf(step_h, 0.2), from.distance_to(to) / float(steps) + 0.02)
		var yaw := rad_to_deg(atan2(diff.x, diff.z))
		if absf(diff.x) > absf(diff.z):
			step_size = Vector3(from.distance_to(to) / float(steps) + 0.02, maxf(step_h, 0.2), width)
		var mat = "metal" if i % 2 == 0 else "metal_dark"
		batch.geo(mat, MatLib.m(mat)).add_box(Util.xf(center + Vector3(0, -maxf(step_h, 0.2) * 0.5, 0), yaw), step_size)
		batch.add_collider(center + Vector3(0, -maxf(step_h, 0.2) * 0.5, 0), step_size, yaw)


static func _auto_door(root: Node3D, pos: Vector3, yaw: float, w := 4.0, h := 3.2) -> void:
	var d = Door.new()
	d.position = pos
	d.rotation_degrees.y = yaw
	root.add_child(d)
	d.build(w, h)


static func _elevator(root: Node3D, pos: Vector3, floors: Array, yaw := 0.0) -> Node3D:
	var e = Elevator.new()
	e.position = pos
	e.rotation_degrees.y = yaw
	root.add_child(e)
	e.build(floors, Vector3(3.2, 3.0, 3.2), yaw)
	return e


static func _escalator(root: Node3D, from: Vector3, to: Vector3) -> void:
	var esc := Escalator.new()
	root.add_child(esc)
	esc.build(from, to)


static func _interact(root: Node3D, pos: Vector3, prompt: String, kind: String, data := {}, icon := "◆") -> void:
	var node = Interactable.new()
	node.position = pos
	node.setup(prompt, kind, data, icon)
	root.add_child(node)


static func _npc_station(root: Node3D, pos: Vector3, role: String) -> void:
	var node := Node3D.new()
	node.position = pos
	node.add_to_group("npc_station")
	node.set_meta("role", role)
	root.add_child(node)


static func _exit_door(batch, root: Node3D, pos: Vector3, yaw := 0.0) -> void:
	_auto_door(root, pos + Vector3(0, 1.6, 0), yaw, 4.2, 3.2)
	_interact(root, pos + Vector3(0, 0, 2.2), "Exit to City", "exit_interior", {}, "↩")


# ---------------------------------------------------------------------------
# Interiors
# ---------------------------------------------------------------------------
static func _mall(batch, root: Node3D) -> Vector3:
	var w := 120.0
	var d := 86.0
	var floor_h := 6.0
	var atrium := Vector2(40, 26)
	# ground floor lobby
	_shell(batch, Vector3(0, 0, 0), Vector3(w, floor_h, d), "floor_tile", "wall_cream", 0, 12.0, 4.4)
	for floor_i in range(1, 5):
		var y := float(floor_i) * floor_h
		# slabs around the atrium
		_floor_slab(batch, Vector3(0, y, -(d * 0.5 - (d - atrium.y) * 0.25)), Vector3(w, 0.3, (d - atrium.y) * 0.5), "floor_tile")
		_floor_slab(batch, Vector3(0, y, (d * 0.5 - (d - atrium.y) * 0.25)), Vector3(w, 0.3, (d - atrium.y) * 0.5), "floor_tile")
		_floor_slab(batch, Vector3(-(w * 0.5 - (w - atrium.x) * 0.25), y, 0), Vector3((w - atrium.x) * 0.5, 0.3, atrium.y), "floor_tile")
		_floor_slab(batch, Vector3((w * 0.5 - (w - atrium.x) * 0.25), y, 0), Vector3((w - atrium.x) * 0.5, 0.3, atrium.y), "floor_tile")
		_ceiling(batch, Vector3(0, y, 0), Vector3(w, floor_h, d))
		_window_wall(batch, Vector3(-w * 0.5, y, -d * 0.5), Vector3(w * 0.5, y, -d * 0.5), floor_h - 0.4)
		_window_wall(batch, Vector3(w * 0.5, y, 0), Vector3(w * 0.5, y, d * 0.5), floor_h - 0.4)
		# shops along both long walls
		for i in range(5):
			var sx := -44.0 + float(i) * 22.0
			var z := -d * 0.5 + 4.0
			_prop(batch, "counter", Vector3(sx, y + 0.3, z + 3.0), 180.0, 0.8)
			_prop(batch, "shelf", Vector3(sx, y + 0.3, z + 0.6), 0.0, 0.8)
			_prop(batch, "poster", Vector3(sx, y + 0.3, z + 0.4), 180.0)
			_interact(root, Vector3(sx, y + 0.6, z + 5.0), ["Nova Boutique", "Tech Nexus", "Holo Cafe", "Sakura Sweets", "Neon Threads"][i] + " (%dF)" % (floor_i + 1),
				"shop", {"shop": i, "floor": floor_i}, "$")
			_npc_station(root, Vector3(sx, y + 0.4, z + 7.0), "shopkeeper")
			var sz_side := d * 0.5 - 4.0
			_prop(batch, "counter", Vector3(sx, y + 0.3, sz_side - 3.0), 0.0, 0.8)
			_prop(batch, "poster", Vector3(sx, y + 0.3, sz_side - 0.4), 0.0)
			_interact(root, Vector3(sx, y + 0.6, sz_side - 5.0), ["Restaurant Lotus", "Karaoke Box", "Book Galaxy", "Pet Nebula", "Game Zone"][i] + " (%dF)" % (floor_i + 1),
				"shop", {"shop": i + 5, "floor": floor_i}, "$")
		# atrium planters and seats
		for i in range(3):
			_prop(batch, "tree_indoor", Vector3(-atrium.x * 0.5 - 3.0, y + 0.3, -8.0 + float(i) * 8.0))
			_prop(batch, "tree_indoor", Vector3(atrium.x * 0.5 + 3.0, y + 0.3, -8.0 + float(i) * 8.0))
		_prop(batch, "bench_seat", Vector3(-6.0, y + 0.3, atrium.y * 0.5 + 2.0))
		_prop(batch, "bench_seat", Vector3(6.0, y + 0.3, atrium.y * 0.5 + 2.0))
		# escalators through the atrium
		_escalator(root, Vector3(-14.0, y + 0.4, -4.0), Vector3(-14.0, y + floor_h + 0.4, 6.0))
		_escalator(root, Vector3(14.0, y + 0.4, 6.0), Vector3(14.0, y + floor_h + 0.4, -4.0))

	# ground floor extras
	_prop(batch, "counter", Vector3(0, 0.3, -d * 0.5 + 10.0), 0.0, 1.4)
	_interact(root, Vector3(0, 0.8, -d * 0.5 + 12.0), "Information Desk", "info_shop", {"text": "Nova Galleria - 5 floors of shops, restaurants and a cinema."}, "i")
	for i in range(4):
		_prop(batch, "tree_indoor", Vector3(-30.0 + float(i) * 20.0, 0.3, 0.0))
	# ground floor restaurant corner
	for i in range(4):
		_prop(batch, "table", Vector3(-40.0 + float(i) * 8.0, 0.3, 20.0))
		_prop(batch, "chair", Vector3(-41.5 + float(i) * 8.0, 0.3, 20.0), 90.0)
		_prop(batch, "chair", Vector3(-38.5 + float(i) * 8.0, 0.3, 20.0), -90.0)
		_interact(root, Vector3(-40.0 + float(i) * 8.0, 0.6, 22.0), "Dine In", "shop", {"shop": 10}, "$")
	# cinema on top floor
	var top_y := 4.0 * floor_h
	for i in range(8):
		for j in range(3):
			_prop(batch, "cinema_seat", Vector3(-12.0 + float(j) * 2.0, top_y + 0.3 + float(i) * 0.35, -20.0 + float(i) * 2.6))
	_prop(batch, "screen", Vector3(0, top_y + 0.6, -30.0))
	# elevator shaft
	_elevator(root, Vector3(w * 0.5 - 8.0, 0.0, -d * 0.5 + 8.0), [0.0, floor_h, floor_h * 2.0, floor_h * 3.0, floor_h * 4.0, floor_h * 5.0], 0.0)
	# roof glass
	_window_wall(batch, Vector3(-w * 0.5, 5.0 * floor_h, -d * 0.5), Vector3(w * 0.5, 5.0 * floor_h, -d * 0.5), 0.3)
	_exit_door(batch, root, Vector3(0, 0, d * 0.5))
	for i in range(6):
		_npc_station(root, Vector3(-40.0 + float(i) * 16.0, 0.4, 30.0), "shopper")
	return Vector3(0, 0.4, d * 0.5 - 8.0)


static func _office(batch, root: Node3D) -> Vector3:
	var h := 5.0
	_shell(batch, Vector3(0, 0, 0), Vector3(60, h, 44), "floor_tile", "wall_dark", 0, 8.0, 4.2)
	_window_wall(batch, Vector3(-30, 0, -22), Vector3(30, 0, -22), h - 0.6)
	_window_wall(batch, Vector3(30, 0, -22), Vector3(30, 0, 22), h - 0.6)
	_prop(batch, "counter", Vector3(0, 0.3, 12), 180.0, 1.2)
	_interact(root, Vector3(0, 0.8, 14), "Reception", "info_shop", {"text": "Aetheris Tower - corporate floors 1 to 40."}, "i")
	for i in range(3):
		for j in range(4):
			_prop(batch, "desk", Vector3(-18.0 + float(i) * 16.0, 0.3, -14.0 + float(j) * 8.0))
			_prop(batch, "chair", Vector3(-18.0 + float(i) * 16.0, 0.3, -12.6 + float(j) * 8.0), 180.0)
			_npc_station(root, Vector3(-18.0 + float(i) * 16.0, 0.4, -12.6 + float(j) * 8.0), "worker")
	_prop(batch, "screen", Vector3(-26, 0.3, 0))
	_prop(batch, "tree_indoor", Vector3(24, 0.3, 14))
	_prop(batch, "sofa", Vector3(18, 0.3, 12), 180.0)
	_elevator(root, Vector3(-24.0, 0.0, 14.0), [0.0, 4.6, 9.2], 0.0)
	_interact(root, Vector3(-24.0, 0.8, 17.0), "Lift to Upper Floors", "elevator_call", {"index": 0}, "↑")
	_exit_door(batch, root, Vector3(0, 0, 22))
	return Vector3(0, 0.4, 16)


static func _hotel(batch, root: Node3D) -> Vector3:
	_shell(batch, Vector3(0, 0, 0), Vector3(56, 5.2, 40), "floor_tile", "wall_cream", 0, 8.0, 4.4)
	_window_wall(batch, Vector3(-28, 0, -20), Vector3(28, 0, -20), 4.6)
	_prop(batch, "counter", Vector3(-8, 0.3, 10), 180.0, 1.4)
	_interact(root, Vector3(-8, 0.8, 13), "Check In", "info_shop", {"text": "Neon Lotus Hotel - suite floors above."}, "i")
	_prop(batch, "sofa", Vector3(10, 0.3, 10), 180.0)
	_prop(batch, "table", Vector3(10, 0.3, 6))
	for i in range(4):
		_prop(batch, "plant", Vector3(-20.0 + float(i) * 12.0, 0.3, -14.0))
		_npc_station(root, Vector3(-20.0 + float(i) * 12.0, 0.4, 6.0), "guest")
	# upper floor with rooms
	_floor_slab(batch, Vector3(0, 5.2, 0), Vector3(56, 0.4, 40), "floor_wood")
	_ceiling(batch, Vector3(0, 5.2, 0), Vector3(56, 4.6, 40))
	_window_wall(batch, Vector3(-28, 5.2, -20), Vector3(28, 5.2, -20), 4.2)
	for i in range(4):
		var rx := -21.0 + float(i) * 14.0
		_wall(batch, Vector3(rx - 6.0, 5.2, -20), Vector3(rx - 6.0, 5.2, 20), 4.6, 0.24, "wall_cream")
		_prop(batch, "bed", Vector3(rx, 5.5, -8.0))
		_prop(batch, "lamp", Vector3(rx - 2.5, 5.5, -10.0))
		_prop(batch, "tv", Vector3(rx, 5.5, 2.0))
		_npc_station(root, Vector3(rx, 5.6, 6.0), "guest")
	_stairs(batch, Vector3(-24.0, 0.3, 14.0), Vector3(-24.0, 5.2, 2.0), 3.0, 12)
	_elevator(root, Vector3(24.0, 0.0, 12.0), [0.0, 4.8], 0.0)
	_exit_door(batch, root, Vector3(0, 0, 20))
	return Vector3(0, 0.4, 15)


static func _restaurant(batch, root: Node3D) -> Vector3:
	_shell(batch, Vector3(0, 0, 0), Vector3(32, 4.6, 26), "floor_wood", "wall_cream", 0, 6.0, 4.0)
	_window_wall(batch, Vector3(-16, 0, -13), Vector3(16, 0, -13), 4.0)
	_prop(batch, "counter", Vector3(0, 0.3, -8.0), 0.0, 1.6)
	_prop(batch, "kitchen", Vector3(0, 0.3, -12.0), 0.0, 1.2)
	_interact(root, Vector3(0, 0.8, -5.0), "Order Ramen", "shop", {"shop": 10}, "$")
	for i in range(3):
		for j in range(2):
			var pos := Vector3(-10.0 + float(i) * 10.0, 0.3, -1.0 + float(j) * 9.0)
			_prop(batch, "table", pos)
			_prop(batch, "chair", pos + Vector3(-1.6, 0, 0), 90.0)
			_prop(batch, "chair", pos + Vector3(1.6, 0, 0), -90.0)
			_interact(root, pos + Vector3(0, 0.6, 1.2), "Sit and Eat", "shop", {"shop": 10}, "$")
			_npc_station(root, pos + Vector3(0, 0.4, -1.6), "diner")
	_prop(batch, "poster", Vector3(-14, 0.3, 12))
	_npc_station(root, Vector3(0, 0.4, -10.0), "chef")
	_exit_door(batch, root, Vector3(0, 0, 13))
	return Vector3(0, 0.4, 10)


static func _hospital(batch, root: Node3D) -> Vector3:
	_shell(batch, Vector3(0, 0, 0), Vector3(64, 5.0, 44), "floor_tile", "wall_white", 0, 9.0, 4.4)
	_window_wall(batch, Vector3(-32, 0, -22), Vector3(32, 0, -22), 4.4)
	_prop(batch, "counter", Vector3(-10, 0.3, 14), 180.0, 1.4)
	_interact(root, Vector3(-10, 0.8, 17), "Reception", "info_shop", {"text": "Aurora Medical Center - emergency and outpatient care."}, "i")
	for i in range(3):
		_wall(batch, Vector3(-24.0 + float(i) * 16.0, 0, -22), Vector3(-24.0 + float(i) * 16.0, 0, -4), 5.0, 0.24, "wall_white")
		_prop(batch, "bed", Vector3(-16.0 + float(i) * 16.0, 0.3, -16.0))
		_prop(batch, "screen", Vector3(-16.0 + float(i) * 16.0, 0.3, -20.0))
		_npc_station(root, Vector3(-16.0 + float(i) * 16.0, 0.4, -8.0), "doctor")
	for i in range(4):
		_prop(batch, "bench_seat", Vector3(-16.0 + float(i) * 10.0, 0.3, 6.0))
		_npc_station(root, Vector3(-16.0 + float(i) * 10.0, 0.4, 2.0), "patient")
	_elevator(root, Vector3(26.0, 0.0, 14.0), [0.0, 4.6], 0.0)
	_exit_door(batch, root, Vector3(0, 0, 22))
	return Vector3(0, 0.4, 16)


static func _university(batch, root: Node3D) -> Vector3:
	_shell(batch, Vector3(0, 0, 0), Vector3(70, 6.0, 50), "floor_tile", "wall_cream", 0, 10.0, 4.6)
	_window_wall(batch, Vector3(-35, 0, -25), Vector3(35, 0, -25), 5.4)
	# lecture hall rows
	for i in range(6):
		var z := -18.0 + float(i) * 3.2
		for j in range(8):
			_prop(batch, "bench_seat", Vector3(-14.0 + float(j) * 4.0, 0.3 + float(i) * 0.28, z))
		_npc_station(root, Vector3(-14.0 + float(i % 6) * 5.0, 0.4, z - 1.0), "student")
	_prop(batch, "screen", Vector3(0, 0.3, -24.0))
	_interact(root, Vector3(0, 0.8, -22.0), "Lecture Screen", "info_shop", {"text": "Stellar University - orbital engineering lecture in progress."}, "i")
	for i in range(3):
		_prop(batch, "shelf", Vector3(24.0, 0.3, -10.0 + float(i) * 8.0), 90.0)
	_npc_station(root, Vector3(20.0, 0.4, 0.0), "student")
	_npc_station(root, Vector3(-24.0, 0.4, 4.0), "teacher")
	_exit_door(batch, root, Vector3(0, 0, 25))
	return Vector3(0, 0.4, 18)


static func _school(batch, root: Node3D) -> Vector3:
	_shell(batch, Vector3(0, 0, 0), Vector3(50, 4.4, 34), "floor_wood", "wall_cream", 0, 8.0, 4.0)
	_window_wall(batch, Vector3(-25, 0, -17), Vector3(25, 0, -17), 3.8)
	for i in range(4):
		_prop(batch, "desk", Vector3(-14.0 + float(i) * 9.0, 0.3, -6.0), 180.0)
		_prop(batch, "chair", Vector3(-14.0 + float(i) * 9.0, 0.3, -3.0), 0.0)
		_npc_station(root, Vector3(-14.0 + float(i) * 9.0, 0.4, -2.0), "student")
	_prop(batch, "screen", Vector3(0, 0.3, -16.0))
	_npc_station(root, Vector3(0, 0.4, -12.0), "teacher")
	_exit_door(batch, root, Vector3(0, 0, 17))
	return Vector3(0, 0.4, 12)


static func _factory(batch, root: Node3D) -> Vector3:
	_shell(batch, Vector3(0, 0, 0), Vector3(80, 10.0, 56), "concrete_dark", "metal_dark", 0, 10.0, 5.0, "metal_dark")
	for i in range(5):
		_prop(batch, "machine", Vector3(-28.0 + float(i) * 14.0, 0.3, -8.0))
		_npc_station(root, Vector3(-28.0 + float(i) * 14.0, 0.4, -2.0), "engineer")
		_prop(batch, "machine", Vector3(-28.0 + float(i) * 14.0, 0.3, 14.0), 180.0, 1.2)
	# conveyor
	batch.geo("metal", MatLib.m("metal")).add_box(Util.xf(Vector3(0, 1.2, 22.0)), Vector3(60.0, 0.4, 2.0))
	batch.add_collider(Vector3(0, 1.2, 22.0), Vector3(60.0, 0.4, 2.0))
	# catwalk
	batch.geo("metal_dark", MatLib.m("metal_dark")).add_box(Util.xf(Vector3(0, 6.0, -24.0)), Vector3(70.0, 0.4, 4.0))
	batch.add_collider(Vector3(0, 6.0, -24.0), Vector3(70.0, 0.4, 4.0))
	_stairs(batch, Vector3(-32.0, 0.3, -18.0), Vector3(-32.0, 6.0, -24.0), 2.6, 12)
	_prop(batch, "server_rack", Vector3(34.0, 0.3, -20.0))
	_exit_door(batch, root, Vector3(0, 0, 28))
	return Vector3(0, 0.4, 22)


static func _lab(batch, root: Node3D) -> Vector3:
	_shell(batch, Vector3(0, 0, 0), Vector3(48, 5.4, 36), "floor_tile", "wall_white", 0, 8.0, 4.2)
	_window_wall(batch, Vector3(-24, 0, -18), Vector3(24, 0, -18), 4.6)
	for i in range(4):
		_prop(batch, "server_rack", Vector3(-16.0 + float(i) * 5.0, 0.3, -10.0))
		_npc_station(root, Vector3(-16.0 + float(i) * 5.0, 0.4, -6.0), "scientist")
	for i in range(2):
		_prop(batch, "machine", Vector3(12.0, 0.3, -6.0 + float(i) * 12.0), 0.0, 0.8)
	# holo sample tanks
	var glass = batch.geo("glass_dome", MatLib.m("glass_dome"), false)
	for i in range(3):
		glass.add_cyl(Util.xf(Vector3(-6.0 + float(i) * 6.0, 0.3, 6.0)), 1.6, 1.6, 3.2, 10, true)
		batch.add_collider(Vector3(-6.0 + float(i) * 6.0, 1.9, 6.0), Vector3(3.2, 3.2, 3.2))
	_interact(root, Vector3(0, 0.8, 2.0), "Research Console", "info_shop", {"text": "Quantum Labs - research into zero-point cells."}, "i")
	_exit_door(batch, root, Vector3(0, 0, 18))
	return Vector3(0, 0.4, 13)


static func _spaceport(batch, root: Node3D) -> Vector3:
	_shell(batch, Vector3(0, 0, 0), Vector3(110, 9.0, 70), "floor_tile", "wall_white", 0, 14.0, 6.0)
	_window_wall(batch, Vector3(-55, 0, -35), Vector3(55, 0, -35), 7.6)
	# check-in desks
	for i in range(6):
		_prop(batch, "counter", Vector3(-40.0 + float(i) * 16.0, 0.3, -24.0), 180.0, 0.9)
		_interact(root, Vector3(-40.0 + float(i) * 16.0, 0.8, -20.0), "Check In", "gate", {"gate": i}, "✦")
		_npc_station(root, Vector3(-40.0 + float(i) * 16.0, 0.4, -26.0), "worker")
	# departure board
	var board = batch.geo("screen", MatLib.m("screen"), false)
	board.add_box(Util.xf(Vector3(0, 5.4, -34.4)), Vector3(40.0, 4.0, 0.1))
	# waiting area
	for i in range(5):
		for j in range(3):
			_prop(batch, "bench_seat", Vector3(-24.0 + float(i) * 12.0, 0.3, -6.0 + float(j) * 3.0))
		_npc_station(root, Vector3(-24.0 + float(i) * 12.0, 0.4, 4.0), "traveller")
	# gates to the launch pads
	for i in range(3):
		var gx := -30.0 + float(i) * 30.0
		_auto_door(root, Vector3(gx, 1.6, 34.0), 0.0, 5.0, 4.0)
		_interact(root, Vector3(gx, 0.6, 32.0), "Launch Pad Shuttle", "launch_tour", {"gate": i}, "✦")
	_prop(batch, "tree_indoor", Vector3(44.0, 0.4, 22.0))
	_prop(batch, "tree_indoor", Vector3(-44.0, 0.4, 22.0))
	_exit_door(batch, root, Vector3(0, 0, 35))
	return Vector3(0, 0.4, 28)


static func _elevator_terminal(batch, root: Node3D) -> Vector3:
	_shell(batch, Vector3(0, 0, 0), Vector3(54, 12.0, 44), "marble", "wall_white", 0, 10.0, 5.0)
	_window_wall(batch, Vector3(-27, 0, -22), Vector3(27, 0, -22), 11.0)
	_prop(batch, "counter", Vector3(-14, 0.3, 14), 180.0, 1.2)
	_interact(root, Vector3(-14, 0.8, 17), "Orbital Transit Ticket", "space_elevator", {}, "↑")
	_interact(root, Vector3(14, 0.8, 17), "Board Ascension Cabin", "space_elevator_board", {}, "↑")
	_prop(batch, "bench_seat", Vector3(-18.0, 0.3, 4.0))
	_prop(batch, "bench_seat", Vector3(-18.0, 0.3, 8.0))
	_prop(batch, "bench_seat", Vector3(-18.0, 0.3, 12.0))
	# cabin viewing platform
	var glass = batch.geo("glass", MatLib.m("glass"), false)
	glass.add_box(Util.xf(Vector3(6, 6.0, -6)), Vector3(14.0, 11.0, 10.0))
	batch.add_collider(Vector3(6, 6.0, -6), Vector3(14.0, 11.0, 10.0))
	for i in range(4):
		_npc_station(root, Vector3(-10.0 + float(i) * 8.0, 0.4, 8.0), "traveller")
	_exit_door(batch, root, Vector3(0, 0, 22))
	return Vector3(0, 0.4, 16)


static func _underwater(batch, root: Node3D) -> Vector3:
	var dome = batch.geo("metal", MatLib.m("metal_dark"))
	var glass = batch.geo("glass_dome", MatLib.m("glass_dome"), false)
	var neon = batch.geo("neon_cyan", MatLib.m("neon_cyan"), false)
	# interior floor
	_floor_slab(batch, Vector3(0, 0, 0), Vector3(90.0, 0.0, 90.0), "floor_tile")
	dome.add_sphere(Util.xf(Vector3(0, 0, 0), 0.0, Vector3(1.0, 0.75, 1.0)), 44.0, 22, 12)
	glass.add_sphere(Util.xf(Vector3(0, 0, 0), 0.0, Vector3(1.0, 0.75, 1.0)), 43.0, 22, 12)
	for i in range(4):
		var y := 4.0 + float(i) * 8.0
		neon.add_ring(Vector3(0, y, 0), 40.0 - float(i) * 3.0, 41.0 - float(i) * 3.0, 30)
	# research labs and housing inside
	for i in range(5):
		var a := TAU * float(i) / 5.0
		var p := Vector3(cos(a) * 24.0, 0, sin(a) * 24.0)
		_prop(batch, "machine", p, rad_to_deg(a), 0.9)
		_npc_station(root, p + Vector3(0, 0.0, 3.0), "scientist")
	_interact(root, Vector3(0, 0.8, -10.0), "Abyss Observation Terminal", "info_shop", {"text": "Abyss City - 4000 citizens live beneath the sea."}, "i")
	for i in range(4):
		_prop(batch, "bench_seat", Vector3(-10.0 + float(i) * 7.0, 0.3, 12.0))
		_prop(batch, "tree_indoor", Vector3(-16.0 + float(i) * 10.0, 0.3, -18.0))
	_interact(root, Vector3(0, 0.8, 24.0), "Return to Marina", "exit_interior", {}, "↩")
	return Vector3(0, 0.4, 18)


static func _orbital(batch, root: Node3D) -> Vector3:
	_shell(batch, Vector3(0, 0, 0), Vector3(80, 8.0, 50), "floor_tile", "metal_dark", 0, 10.0, 5.0)
	# panoramic viewport
	var glass = batch.geo("glass", MatLib.m("glass"), false)
	glass.add_box(Util.xf(Vector3(0, 4.0, -25.0)), Vector3(64.0, 6.0, 0.3))
	var neon = batch.geo("neon_cyan", MatLib.m("neon_cyan"), false)
	neon.add_box(Util.xf(Vector3(0, 7.2, -24.8)), Vector3(64.0, 0.2, 0.4))
	# command consoles
	for i in range(6):
		_prop(batch, "server_rack", Vector3(-30.0 + float(i) * 12.0, 0.3, -20.0))
		_npc_station(root, Vector3(-30.0 + float(i) * 12.0, 0.4, -16.0), "scientist")
	_prop(batch, "screen", Vector3(0, 0.3, 20.0))
	_interact(root, Vector3(0, 0.8, 16.0), "Station Command Console", "info_shop", {"text": "Orbital Station Hikari - high orbit, 4200 km above Purple Galaxy."}, "i")
	for i in range(4):
		_prop(batch, "sofa", Vector3(-18.0 + float(i) * 12.0, 0.3, 6.0), 0.0)
		_npc_station(root, Vector3(-18.0 + float(i) * 12.0, 0.4, 10.0), "guest")
	_interact(root, Vector3(0, 0.8, 24.0), "Return to Space Elevator", "exit_interior", {}, "↩")
	return Vector3(0, 0.4, 18)


static func _resort(batch, root: Node3D) -> Vector3:
	_shell(batch, Vector3(0, 0, 0), Vector3(46, 5.0, 32), "floor_wood", "wall_cream", 0, 7.0, 4.2)
	_window_wall(batch, Vector3(-23, 0, -16), Vector3(23, 0, -16), 4.4)
	for i in range(3):
		_prop(batch, "bed", Vector3(-14.0 + float(i) * 14.0, 0.3, -8.0))
		_npc_station(root, Vector3(-14.0 + float(i) * 14.0, 0.4, -3.0), "guest")
	_prop(batch, "kitchen", Vector3(0, 0.3, 12.0), 180.0)
	_interact(root, Vector3(0, 0.8, 14.0), "Onsen Information", "info_shop", {"text": "Yuki Onsen Resort - outdoor hot spring open all night."}, "i")
	_npc_station(root, Vector3(14.0, 0.4, 8.0), "chef")
	_exit_door(batch, root, Vector3(0, 0, 16))
	return Vector3(0, 0.4, 11)


static func _observatory(batch, root: Node3D) -> Vector3:
	_shell(batch, Vector3(0, 0, 0), Vector3(30, 6.0, 30), "floor_tile", "wall_dark", 0, 6.0, 4.0)
	_prop(batch, "machine", Vector3(0, 0.3, -6.0), 0.0, 1.4)
	var glass = batch.geo("glass_dome", MatLib.m("glass_dome"), false)
	glass.add_sphere(Util.xf(Vector3(0, 12.0, 0), 0.0, Vector3(1.0, 0.7, 1.0)), 13.0, 16, 10)
	_interact(root, Vector3(0, 0.8, -2.0), "Telescope Console", "info_shop", {"text": "Hoshi Observatory - the clearest view of the Purple Galaxy."}, "i")
	_npc_station(root, Vector3(6.0, 0.4, 0.0), "scientist")
	_exit_door(batch, root, Vector3(0, 0, 15))
	return Vector3(0, 0.4, 10)


static func _apartment(batch, root: Node3D) -> Vector3:
	_shell(batch, Vector3(0, 0, 0), Vector3(20, 3.4, 16), "floor_wood", "wall_cream", 0, 4.0, 3.2)
	_window_wall(batch, Vector3(-10, 0, -8), Vector3(10, 0, -8), 2.6)
	_prop(batch, "sofa", Vector3(-4, 0.3, 0), 0.0)
	_prop(batch, "tv", Vector3(-4, 0.3, 6.4), 180.0)
	_prop(batch, "bed", Vector3(6, 0.3, -4.0))
	_prop(batch, "kitchen", Vector3(4, 0.3, 6.0), 180.0, 0.7)
	_prop(batch, "plant", Vector3(-8, 0.3, 5.0))
	_npc_station(root, Vector3(0, 0.4, 3.0), "resident")
	_exit_door(batch, root, Vector3(0, 0, 8))
	return Vector3(0, 0.4, 5)
