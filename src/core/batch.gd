extends RefCounted
## batch.gd - groups procedural geometry by material into as few draw calls
## as possible, and records collision / gameplay metadata for a chunk.

const Geo = preload("res://src/core/geo.gd")

var geos := {}
var mats := {}
var no_shadow := {}
var colliders := []   # Array[Dictionary] {pos, size, rot_y}
var doors := []       # Array[Dictionary] {pos, rot_y, width, height, kind}
var pads := []        # Array[Dictionary] {pos, radius, name}
var pois := []        # Array[Dictionary] {pos, kind, label, data}
var props := []       # Array[Dictionary] {kind, pos, rot_y, data}
var extra_geometry := 0


func geo(key: String, mat: Material, shadows := true) -> Geo:
	var g = geos.get(key)
	if g == null:
		g = Geo.new()
		geos[key] = g
		mats[key] = mat
		no_shadow[key] = not shadows
	return g


func is_empty() -> bool:
	for k in geos.keys():
		if not geos[k].is_empty():
			return false
	return true


func add_collider(pos: Vector3, size: Vector3, rot_y := 0.0) -> void:
	colliders.append({"pos": pos, "size": size, "rot_y": rot_y})


func add_door(pos: Vector3, rot_y: float, width: float, height: float, kind: String, meta := {}) -> void:
	var d := {"pos": pos, "rot_y": rot_y, "width": width, "height": height, "kind": kind}
	d.merge(meta)
	doors.append(d)


func add_pad(pos: Vector3, radius: float, pad_name := "") -> void:
	pads.append({"pos": pos, "radius": radius, "name": pad_name})


func add_poi(pos: Vector3, kind: String, label: String, data := {}) -> void:
	var p := {"pos": pos, "kind": kind, "label": label}
	p.merge(data)
	pois.append(p)


func add_prop(kind: String, pos: Vector3, rot_y := 0.0, data := {}) -> void:
	var p := {"kind": kind, "pos": pos, "rot_y": rot_y}
	p.merge(data)
	props.append(p)


## Commit every accumulated surface as a mesh instance child of `parent`.
func flush(parent: Node3D, visibility_end := 0.0) -> void:
	for key in geos.keys():
		var g = geos[key]
		if g.is_empty():
			continue
		var mi: MeshInstance3D = g.to_instance(mats[key], not bool(no_shadow.get(key, false)), visibility_end)
		if mi == null:
			continue
		mi.name = "geo_" + str(key)
		parent.add_child(mi)
		extra_geometry += 1
	geos.clear()
	mats.clear()
	no_shadow.clear()


## Build a single static body holding all recorded box colliders.
func build_collision(parent: Node3D, layer := 1) -> StaticBody3D:
	if colliders.is_empty():
		return null
	var body := StaticBody3D.new()
	body.name = "Collision"
	body.collision_layer = layer
	body.collision_mask = 1
	for c in colliders:
		var shape := BoxShape3D.new()
		var size: Vector3 = c["size"]
		shape.size = Vector3(maxf(size.x, 0.05), maxf(size.y, 0.05), maxf(size.z, 0.05))
		var cs := CollisionShape3D.new()
		cs.shape = shape
		cs.position = c["pos"]
		cs.rotation.y = c["rot_y"]
		body.add_child(cs)
	parent.add_child(body)
	colliders.clear()
	return body
