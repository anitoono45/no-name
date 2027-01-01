extends RefCounted
## props.gd - reusable street/world props built straight into a chunk batch.

const Geo = preload("res://src/core/geo.gd")
const MatLib = preload("res://src/core/mat_lib.gd")
const Util = preload("res://src/core/util.gd")


static func tree(batch, pos: Vector3, scale_v := 1.0, kind := "green") -> void:
	var trunk := batch.geo("trunk", MatLib.m("trunk"))
	var h := 2.6 * scale_v
	trunk.add_cyl(Util.xf(pos), 0.22 * scale_v, 0.15 * scale_v, h, 6, true)
	var leaf_key := "plant"
	if kind == "sakura":
		leaf_key = "sakura"
	elif kind == "pine":
		leaf_key = "pine"
	var leaves = batch.geo(leaf_key, MatLib.m(leaf_key))
	if kind == "pine":
		for i in range(3):
			var y := h + float(i) * 1.3 * scale_v
			leaves.add_cyl(Util.xf(pos + Vector3(0, y, 0)), (1.5 - float(i) * 0.35) * scale_v, 0.05,
				1.8 * scale_v, 7, true)
	else:
		var canopy := h + 0.6 * scale_v
		leaves.add_sphere(Util.xf(pos + Vector3(0, canopy, 0), 0.0, Vector3(1.0, 0.85, 1.0)), 1.6 * scale_v, 8, 6)
		leaves.add_sphere(Util.xf(pos + Vector3(0.9 * scale_v, canopy - 0.5 * scale_v, 0.4 * scale_v)), 1.05 * scale_v, 7, 5)


static func streetlight(batch, pos: Vector3, yaw := 0.0, color_key := "neon_cyan") -> void:
	var metal = batch.geo("metal_dark", MatLib.m("metal_dark"))
	var post := Basis(Vector3.UP, deg_to_rad(yaw))
	metal.add_cyl(Util.xf(pos), 0.14, 0.1, 7.2, 6, true)
	var arm_end := pos + post * Vector3(0, 7.0, 1.4)
	metal.add_beam(pos + Vector3(0, 6.9, 0), arm_end, 0.1, 5)
	var glow = batch.geo(color_key, MatLib.m(color_key), false)
	glow.add_box(Util.xf(arm_end + Vector3(0, -0.18, 0), yaw), Vector3(0.55, 0.16, 1.1))
	batch.add_collider(pos + Vector3(0, 3.6, 0), Vector3(0.4, 7.2, 0.4))


static func bench(batch, pos: Vector3, yaw := 0.0) -> void:
	var wood = batch.geo("wood", MatLib.m("wood"))
	var metal = batch.geo("metal", MatLib.m("metal"))
	var b := Basis(Vector3.UP, deg_to_rad(yaw))
	wood.add_box(Transform3D(b, pos + Vector3(0, 0.45, 0)), Vector3(2.0, 0.12, 0.6))
	wood.add_box(Transform3D(b, pos + Vector3(0, 0.8, -0.24)), Vector3(2.0, 0.5, 0.1))
	for sx in [-0.85, 0.85]:
		metal.add_box(Transform3D(b, pos + b * Vector3(sx, 0.22, 0)), Vector3(0.1, 0.45, 0.5))


static func planter(batch, pos: Vector3) -> void:
	var stone = batch.geo("stone", MatLib.m("stone"))
	stone.add_cyl(Util.xf(pos), 0.8, 0.85, 0.6, 8, true)
	var plant = batch.geo("plant", MatLib.m("plant"))
	plant.add_sphere(Util.xf(pos + Vector3(0, 0.95, 0), 0.0, Vector3(1.0, 0.7, 1.0)), 0.7, 7, 5)


static func holo_billboard(batch, pos: Vector3, yaw: float, width: float, height: float, color_key := "holo_cyan") -> void:
	var frame = batch.geo("metal_dark", MatLib.m("metal_dark"))
	var b := Basis(Vector3.UP, deg_to_rad(yaw))
	frame.add_box(Transform3D(b, pos + Vector3(0, height * 0.5, 0)), Vector3(width + 1.2, height + 1.2, 0.6))
	var holo = batch.geo(color_key, MatLib.m(color_key), false)
	var fwd := b * Vector3(0, 0, 0.42)
	holo.quad(pos + fwd + b * Vector3(-width * 0.5, 0.4, 0), pos + fwd + b * Vector3(width * 0.5, 0.4, 0),
		pos + fwd + b * Vector3(width * 0.5, height - 0.2, 0), pos + fwd + b * Vector3(-width * 0.5, height - 0.2, 0),
		b * Vector3(0, 0, 1), width, height)
	batch.add_collider(pos + Vector3(0, height * 0.5, 0), Vector3(width, height, 0.8), yaw)


static func screen_billboard(batch, pos: Vector3, yaw: float, width: float, height: float, style := "screen") -> void:
	var frame = batch.geo("metal_dark", MatLib.m("metal_dark"))
	var b := Basis(Vector3.UP, deg_to_rad(yaw))
	frame.add_box(Transform3D(b, pos + Vector3(0, height * 0.5, -0.35)), Vector3(width + 1.4, height + 1.4, 0.5))
	var scr = batch.geo(style, MatLib.m(style), false)
	var fwd := b * Vector3(0, 0, -0.05)
	scr.quad(pos + fwd + b * Vector3(-width * 0.5, 0.3, 0), pos + fwd + b * Vector3(width * 0.5, 0.3, 0),
		pos + fwd + b * Vector3(width * 0.5, height - 0.3, 0), pos + fwd + b * Vector3(-width * 0.5, height - 0.3, 0),
		b * Vector3(0, 0, 1), width, height)
	batch.add_collider(pos + Vector3(0, height * 0.5, -0.35), Vector3(width, height, 0.8), yaw)


static func railing(batch, from: Vector3, to: Vector3, height := 1.1) -> void:
	var metal = batch.geo("metal", MatLib.m("metal"))
	var segments := maxi(int(from.distance_to(to) / 2.5), 1)
	for i in range(segments):
		var t := float(i) / float(segments)
		var p := from.lerp(to, t)
		metal.add_cyl(Util.xf(p), 0.06, 0.06, height, 4, true)
	metal.add_beam(from + Vector3(0, height, 0), to + Vector3(0, height, 0), 0.07, 4)


static func fountain(batch, pos: Vector3, radius := 4.0) -> void:
	var stone = batch.geo("stone", MatLib.m("stone"))
	stone.add_cyl(Util.xf(pos), radius, radius, 0.7, 16, true)
	var water = batch.geo("pool", MatLib.m("pool"), false)
	water.add_disc(pos + Vector3(0, 0.62, 0), radius - 0.4, 16)
	stone.add_cyl(Util.xf(pos + Vector3(0, 0.7, 0)), 0.5, 0.3, 2.4, 8, true)
	var glow = batch.geo("neon_cyan", MatLib.m("neon_cyan"), false)
	glow.add_ring(pos + Vector3(0, 0.72, 0), radius - 0.5, radius - 0.2, 20)
	batch.add_collider(pos + Vector3(0, 0.35, 0), Vector3(radius * 2.0, 0.7, radius * 2.0))


static func landing_pad(batch, pos: Vector3, radius := 8.0, pad_name := "") -> void:
	var deck = batch.geo("metal_dark", MatLib.m("metal_dark"))
	deck.add_cyl(Util.xf(pos), radius, radius, 0.4, 20, true)
	var ring = batch.geo("neon_cyan", MatLib.m("neon_cyan"), false)
	ring.add_ring(pos + Vector3(0, 0.42, 0), radius * 0.62, radius * 0.78, 24)
	ring.add_ring(pos + Vector3(0, 0.42, 0), radius * 0.28, radius * 0.34, 20)
	for i in range(8):
		var a := TAU * float(i) / 8.0
		ring.add_box(Util.xf(pos + Vector3(cos(a) * radius * 0.9, 0.5, sin(a) * radius * 0.9)),
			Vector3(0.7, 0.16, 0.7))
	batch.add_pad(pos + Vector3(0, 0.45, 0), radius, pad_name)
	batch.add_collider(pos + Vector3(0, 0.2, 0), Vector3(radius * 2.0, 0.4, radius * 2.0))


static func antenna(batch, pos: Vector3, height := 12.0) -> void:
	var metal = batch.geo("metal", MatLib.m("metal"))
	metal.add_cyl(Util.xf(pos), 0.22, 0.06, height, 5, true)
	var glow = batch.geo("neon_red", MatLib.m("neon_red"), false)
	glow.add_sphere(Util.xf(pos + Vector3(0, height, 0)), 0.3, 6, 4)


static func container(batch, pos: Vector3, yaw: float, color_key := "metal_dark") -> void:
	var g = batch.geo(color_key, MatLib.m(color_key))
	var b := Basis(Vector3.UP, deg_to_rad(yaw))
	g.add_box(Transform3D(b, pos + Vector3(0, 1.3, 0)), Vector3(6.0, 2.6, 2.5))
	g.add_box(Transform3D(b, pos + Vector3(0, 2.66, 0)), Vector3(6.1, 0.12, 2.6))
	batch.add_collider(pos + Vector3(0, 1.3, 0), Vector3(6.0, 2.6, 2.5), yaw)


static func pipe(batch, from: Vector3, to: Vector3, radius := 0.35) -> void:
	var metal = batch.geo("metal", MatLib.m("metal"))
	metal.add_beam(from, to, radius, 6)


static func rock(batch, pos: Vector3, scale_v := 1.0, snowy := false) -> void:
	var key := "snow" if snowy else "rock"
	var g = batch.geo(key, MatLib.m(key))
	g.add_sphere(Util.xf(pos, 0.0, Vector3(1.4, 0.8, 1.2)), 1.4 * scale_v, 6, 4)
	g.add_sphere(Util.xf(pos + Vector3(1.0, -0.2, 0.6) * scale_v, 0.0, Vector3(1.0, 0.7, 1.0)), 0.9 * scale_v, 5, 4)


static func sakura_petal_cloud(batch, pos: Vector3) -> void:
	var g = batch.geo("sakura", MatLib.m("sakura"), false)
	for i in range(3):
		g.add_sphere(Util.xf(pos + Vector3(float(i) * 0.6, float(i) * 0.4, 0)), 0.5, 5, 4)


static func boat(batch, pos: Vector3, yaw := 0.0, scale_v := 1.0) -> void:
	var hull = batch.geo("neon_white", MatLib.m("neon_white"), false)
	var b := Basis(Vector3.UP, deg_to_rad(yaw))
	hull.add_box(Transform3D(b, pos), Vector3(3.2, 1.0, 8.5) * scale_v)
	hull.add_box(Transform3D(b, pos + b * Vector3(0, 0.9, 1.0) * scale_v), Vector3(2.4, 1.2, 3.2) * scale_v)
	var glow = batch.geo("neon_cyan", MatLib.m("neon_cyan"), false)
	glow.add_box(Transform3D(b, pos + b * Vector3(0, 0.5, -4.2) * scale_v), Vector3(1.6, 0.3, 0.3) * scale_v)


static func umbrella(batch, pos: Vector3) -> void:
	var pole = batch.geo("metal", MatLib.m("metal"))
	pole.add_cyl(Util.xf(pos), 0.08, 0.08, 2.4, 5, true)
	var top = batch.geo("neon_pink", MatLib.m("neon_pink"), false)
	top.add_cyl(Util.xf(pos + Vector3(0, 2.2, 0)), 1.6, 0.1, 0.5, 8, true)


static func holo_arch(batch, pos: Vector3, yaw: float, width := 14.0, height := 8.0, color_key := "holo_purple") -> void:
	var frame = batch.geo("metal_dark", MatLib.m("metal_dark"))
	var b := Basis(Vector3.UP, deg_to_rad(yaw))
	frame.add_box(Transform3D(b, pos + b * Vector3(-width * 0.5, height * 0.5, 0)), Vector3(1.0, height, 1.0))
	frame.add_box(Transform3D(b, pos + b * Vector3(width * 0.5, height * 0.5, 0)), Vector3(1.0, height, 1.0))
	frame.add_box(Transform3D(b, pos + Vector3(0, height, 0)), Vector3(width + 1.0, 1.0, 1.0))
	var holo = batch.geo(color_key, MatLib.m(color_key), false)
	holo.quad(pos + b * Vector3(-width * 0.5 + 0.6, 0.4, 0), pos + b * Vector3(width * 0.5 - 0.6, 0.4, 0),
		pos + b * Vector3(width * 0.5 - 0.6, height - 0.6, 0), pos + b * Vector3(-width * 0.5 + 0.6, height - 0.6, 0),
		b * Vector3(0, 0, 1), width, height)


static func parked_car(batch, pos: Vector3, yaw: float, color: Color) -> void:
	var body_mat := MatLib.colored("metal", color)
	var g = batch.geo("car_" + color.to_html(false), body_mat)
	var b := Basis(Vector3.UP, deg_to_rad(yaw))
	g.add_box(Transform3D(b, pos + Vector3(0, 0.75, 0)), Vector3(2.1, 0.85, 4.6))
	g.add_box(Transform3D(b, pos + b * Vector3(0, 1.35, 0.2)), Vector3(1.8, 0.6, 2.2))
	var glass = batch.geo("vehicle_glass", MatLib.m("vehicle_glass"), false)
	glass.add_box(Transform3D(b, pos + b * Vector3(0, 1.4, 0.2)), Vector3(1.75, 0.42, 2.0))
	var glow = batch.geo("neon_cyan", MatLib.m("neon_cyan"), false)
	glow.add_box(Transform3D(b, pos + b * Vector3(0, 0.7, -2.32)), Vector3(1.4, 0.22, 0.12))
	batch.add_collider(pos + Vector3(0, 0.8, 0), Vector3(2.1, 1.6, 4.6), yaw)


static func neon_strip(batch, from: Vector3, to: Vector3, color_key := "neon_purple", thickness := 0.18) -> void:
	var g = batch.geo(color_key, MatLib.m(color_key), false)
	g.add_beam(from, to, thickness, 4)
