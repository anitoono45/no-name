extends RefCounted
## geo.gd - procedural vertex accumulator.
##
## Geometry is authored in meters, UVs in meters as well so procedural
## facade shaders tile window grids consistently. All generated materials
## disable back-face culling, so winding order never hides a surface.

var verts := PackedVector3Array()
var norms := PackedVector3Array()
var uvs := PackedVector2Array()


func clear() -> void:
	verts = PackedVector3Array()
	norms = PackedVector3Array()
	uvs = PackedVector2Array()


func is_empty() -> bool:
	return verts.is_empty()


func vertex_count() -> int:
	return verts.size()


func tri(a: Vector3, b: Vector3, c: Vector3, n: Vector3, ua: Vector2, ub: Vector2, uc: Vector2) -> void:
	verts.append(a)
	norms.append(n)
	uvs.append(ua)
	verts.append(b)
	norms.append(n)
	uvs.append(ub)
	verts.append(c)
	norms.append(n)
	uvs.append(uc)


func quad(bl: Vector3, br: Vector3, tr: Vector3, tl: Vector3, n: Vector3,
		span_x: float, span_y: float, uv_off := Vector2.ZERO) -> void:
	var u0 := uv_off
	var u1 := uv_off + Vector2(span_x, 0.0)
	var u2 := uv_off + Vector2(span_x, span_y)
	var u3 := uv_off + Vector2(0.0, span_y)
	tri(bl, br, tr, n, u0, u1, u2)
	tri(bl, tr, tl, n, u0, u2, u3)


## Axis aligned (or transformed) box.
func add_box(xf: Transform3D, size: Vector3, uv_scale := 1.0, uv_off := Vector2.ZERO, skip_bottom := false) -> void:
	var hx := size.x * 0.5
	var hy := size.y * 0.5
	var hz := size.z * 0.5
	var b := xf.basis
	var o := xf.origin
	var sx := size.x * uv_scale
	var sy := size.y * uv_scale
	var sz := size.z * uv_scale

	var n := (b * Vector3(0, 0, 1)).normalized()
	quad(o + b * Vector3(-hx, -hy, hz), o + b * Vector3(hx, -hy, hz), o + b * Vector3(hx, hy, hz), o + b * Vector3(-hx, hy, hz), n, sx, sy, uv_off)

	n = (b * Vector3(0, 0, -1)).normalized()
	quad(o + b * Vector3(hx, -hy, -hz), o + b * Vector3(-hx, -hy, -hz), o + b * Vector3(-hx, hy, -hz), o + b * Vector3(hx, hy, -hz), n, sx, sy, uv_off)

	n = (b * Vector3(1, 0, 0)).normalized()
	quad(o + b * Vector3(hx, -hy, hz), o + b * Vector3(hx, -hy, -hz), o + b * Vector3(hx, hy, -hz), o + b * Vector3(hx, hy, hz), n, sz, sy, uv_off)

	n = (b * Vector3(-1, 0, 0)).normalized()
	quad(o + b * Vector3(-hx, -hy, -hz), o + b * Vector3(-hx, -hy, hz), o + b * Vector3(-hx, hy, hz), o + b * Vector3(-hx, hy, -hz), n, sz, sy, uv_off)

	n = (b * Vector3(0, 1, 0)).normalized()
	quad(o + b * Vector3(-hx, hy, hz), o + b * Vector3(hx, hy, hz), o + b * Vector3(hx, hy, -hz), o + b * Vector3(-hx, hy, -hz), n, sx, sz, uv_off)

	if not skip_bottom:
		n = (b * Vector3(0, -1, 0)).normalized()
		quad(o + b * Vector3(-hx, -hy, -hz), o + b * Vector3(hx, -hy, -hz), o + b * Vector3(hx, -hy, hz), o + b * Vector3(-hx, -hy, hz), n, sx, sz, uv_off)


## Cylinder / truncated cone standing on its base at xf.origin (+Y axis).
func add_cyl(xf: Transform3D, r_bottom: float, r_top: float, height: float, segs := 12,
		caps := true, uv_scale := 1.0) -> void:
	var b := xf.basis
	var o := xf.origin
	var segs_i := maxi(segs, 3)
	var slope := (r_bottom - r_top) / maxf(height, 0.001)
	var circumference := TAU * maxf(r_bottom, r_top) * uv_scale
	for i in range(segs_i):
		var a0 := TAU * float(i) / float(segs_i)
		var a1 := TAU * float(i + 1) / float(segs_i)
		var d0 := Vector3(cos(a0), 0.0, sin(a0))
		var d1 := Vector3(cos(a1), 0.0, sin(a1))
		var n0 := (b * (d0 + Vector3(0, slope, 0)).normalized()).normalized()
		var n1 := (b * (d1 + Vector3(0, slope, 0)).normalized()).normalized()
		var p00 := o + b * (d0 * r_bottom)
		var p10 := o + b * (d1 * r_bottom)
		var p01 := o + b * (d0 * r_top + Vector3(0, height, 0))
		var p11 := o + b * (d1 * r_top + Vector3(0, height, 0))
		var u0 := circumference * float(i) / float(segs_i)
		var u1 := circumference * float(i + 1) / float(segs_i)
		var v1 := height * uv_scale
		tri(p00, p10, p11, n0, Vector2(u0, 0), Vector2(u1, 0), Vector2(u1, v1))
		tri(p00, p11, p01, n1, Vector2(u0, 0), Vector2(u1, v1), Vector2(u0, v1))
		if caps:
			var ntop := (b * Vector3(0, 1, 0)).normalized()
			var nbot := (b * Vector3(0, -1, 0)).normalized()
			var ctop := o + b * Vector3(0, height, 0)
			var cbot := o
			tri(ctop, p01, p11, ntop, Vector2(0.5, 0.5), Vector2(0, 0), Vector2(1, 0))
			tri(cbot, p10, p00, nbot, Vector2(0.5, 0.5), Vector2(1, 0), Vector2(0, 0))


## Open tube (no caps) - used for elevator shafts, tunnels, pillars.
func add_tube(xf: Transform3D, radius: float, height: float, segs := 10) -> void:
	add_cyl(xf, radius, radius, height, segs, false)


## Sphere.
func add_sphere(xf: Transform3D, radius: float, segs := 12, rings := 8, uv_scale := 1.0) -> void:
	var b := xf.basis
	var o := xf.origin
	var segs_i := maxi(segs, 3)
	var rings_i := maxi(rings, 2)
	for r in range(rings_i):
		var v0 := float(r) / float(rings_i)
		var v1 := float(r + 1) / float(rings_i)
		var phi0 := PI * v0
		var phi1 := PI * v1
		for s in range(segs_i):
			var u0 := float(s) / float(segs_i)
			var u1 := float(s + 1) / float(segs_i)
			var th0 := TAU * u0
			var th1 := TAU * u1
			var p00 := Vector3(sin(phi0) * cos(th0), cos(phi0), sin(phi0) * sin(th0)) * radius
			var p10 := Vector3(sin(phi0) * cos(th1), cos(phi0), sin(phi0) * sin(th1)) * radius
			var p01 := Vector3(sin(phi1) * cos(th0), cos(phi1), sin(phi1) * sin(th0)) * radius
			var p11 := Vector3(sin(phi1) * cos(th1), cos(phi1), sin(phi1) * sin(th1)) * radius
			var a := o + b * p00
			var bb := o + b * p10
			var c := o + b * p11
			var d := o + b * p01
			var n := (b * p00.normalized()).normalized()
			tri(a, bb, c, n, Vector2(u0, v0) * uv_scale, Vector2(u1, v0) * uv_scale, Vector2(u1, v1) * uv_scale)
			tri(a, c, d, n, Vector2(u0, v0) * uv_scale, Vector2(u1, v1) * uv_scale, Vector2(u0, v1) * uv_scale)


## Flat XZ plane facing +Y.
func add_plane(center: Vector3, size: Vector2, uv_scale := 1.0) -> void:
	var hx := size.x * 0.5
	var hz := size.y * 0.5
	var n := Vector3(0, 1, 0)
	quad(center + Vector3(-hx, 0, hz), center + Vector3(hx, 0, hz), center + Vector3(hx, 0, -hz), center + Vector3(-hx, 0, -hz),
		n, size.x * uv_scale, size.y * uv_scale)


## Horizontal disc facing +Y.
func add_disc(center: Vector3, radius: float, segs := 16) -> void:
	var segs_i := maxi(segs, 3)
	for i in range(segs_i):
		var a0 := TAU * float(i) / float(segs_i)
		var a1 := TAU * float(i + 1) / float(segs_i)
		var p0 := center + Vector3(cos(a0), 0, sin(a0)) * radius
		var p1 := center + Vector3(cos(a1), 0, sin(a1)) * radius
		tri(center, p0, p1, Vector3(0, 1, 0), Vector2(0.5, 0.5), Vector2(cos(a0), sin(a0)) * 0.5 + Vector2(0.5, 0.5), Vector2(cos(a1), sin(a1)) * 0.5 + Vector2(0.5, 0.5))


## Horizontal annulus (landing pad markings, plazas).
func add_ring(center: Vector3, r_in: float, r_out: float, segs := 24) -> void:
	var segs_i := maxi(segs, 3)
	for i in range(segs_i):
		var a0 := TAU * float(i) / float(segs_i)
		var a1 := TAU * float(i + 1) / float(segs_i)
		var d0 := Vector3(cos(a0), 0, sin(a0))
		var d1 := Vector3(cos(a1), 0, sin(a1))
		quad(center + d0 * r_in, center + d0 * r_out, center + d1 * r_out, center + d1 * r_in,
			Vector3(0, 1, 0), r_out - r_in, (d1 - d0).length() * r_out)


## Pyramid roof.
func add_pyramid(center: Vector3, base: Vector2, height: float) -> void:
	var hx := base.x * 0.5
	var hz := base.y * 0.5
	var apex := center + Vector3(0, height, 0)
	var c0 := center + Vector3(-hx, 0, hz)
	var c1 := center + Vector3(hx, 0, hz)
	var c2 := center + Vector3(hx, 0, -hz)
	var c3 := center + Vector3(-hx, 0, -hz)
	var faces := [[c0, c1], [c1, c2], [c2, c3], [c3, c0]]
	for f in faces:
		var a: Vector3 = f[0]
		var b: Vector3 = f[1]
		var n := (b - a).cross(apex - a).normalized()
		tri(a, b, apex, n, Vector2(0, 0), Vector2(base.x, 0), Vector2(base.x * 0.5, height))


## Curved / twisted skyscraper shell. radius varies along height, optional twist.
func add_tower(xf: Transform3D, height: float, sides: int, layers: int,
		r_bottom: float, r_top: float, twist_deg := 0.0, bulge := 0.0, uv_scale := 1.0) -> void:
	var sides_i := maxi(sides, 3)
	var layers_i := maxi(layers, 2)
	for l in range(layers_i):
		var t0 := float(l) / float(layers_i)
		var t1 := float(l + 1) / float(layers_i)
		var r0 := lerpf(r_bottom, r_top, t0) * (1.0 + bulge * sin(PI * t0))
		var r1 := lerpf(r_bottom, r_top, t1) * (1.0 + bulge * sin(PI * t1))
		var y0 := height * t0
		var y1 := height * t1
		var tw0 := deg_to_rad(twist_deg) * t0
		var tw1 := deg_to_rad(twist_deg) * t1
		for s in range(sides_i):
			var a0 := TAU * float(s) / float(sides_i)
			var a1 := TAU * float(s + 1) / float(sides_i)
			var d00 := Vector3(cos(a0 + tw0), 0, sin(a0 + tw0))
			var d01 := Vector3(cos(a1 + tw0), 0, sin(a1 + tw0))
			var d10 := Vector3(cos(a0 + tw1), 0, sin(a0 + tw1))
			var d11 := Vector3(cos(a1 + tw1), 0, sin(a1 + tw1))
			var p00 := xf * (d00 * r0 + Vector3(0, y0, 0))
			var p01 := xf * (d01 * r0 + Vector3(0, y0, 0))
			var p11 := xf * (d11 * r1 + Vector3(0, y1, 0))
			var p10 := xf * (d10 * r1 + Vector3(0, y1, 0))
			var n := ((p00 + p01 + p10 + p11) * 0.25 - xf * Vector3(0, (y0 + y1) * 0.5, 0))
			n = n.normalized()
			var u0 := (TAU * r0 / float(sides_i)) * float(s) * uv_scale
			var u1 := (TAU * r0 / float(sides_i)) * float(s + 1) * uv_scale
			tri(p00, p01, p11, n, Vector2(u0, y0 * uv_scale), Vector2(u1, y0 * uv_scale), Vector2(u1, y1 * uv_scale))
			tri(p00, p11, p10, n, Vector2(u0, y0 * uv_scale), Vector2(u1, y1 * uv_scale), Vector2(u0, y1 * uv_scale))
	# roof and floor caps
	var cap_center_bottom := xf * Vector3(0, 0, 0)
	var cap_center_top := xf * Vector3(0, height, 0)
	add_disc(cap_center_top, r_top, sides_i)
	# flip bottom disc by adding a second disc slightly below with reversed order
	var disc_start := verts.size()
	add_disc(cap_center_bottom - Vector3(0, 0.01, 0), r_bottom, sides_i)
	# reverse the freshly added bottom disc triangles
	var i := disc_start
	while i + 2 < verts.size():
		var va := verts[i]
		var vb := verts[i + 1]
		var ua := uvs[i]
		var ub := uvs[i + 1]
		verts[i] = vb
		verts[i + 1] = va
		uvs[i] = ub
		uvs[i + 1] = ua
		norms[i] = Vector3(0, -1, 0)
		norms[i + 1] = Vector3(0, -1, 0)
		norms[i + 2] = Vector3(0, -1, 0)
		i += 3


## Extrude a convex 2D polygon (XZ) along +Y. poly points are local XZ.
func add_prism(xf: Transform3D, poly: PackedVector2Array, height: float, uv_scale := 1.0) -> void:
	var count := poly.size()
	if count < 3:
		return
	var top_n := (xf.basis * Vector3(0, 1, 0)).normalized()
	for i in range(count):
		var a := poly[i]
		var b := poly[(i + 1) % count]
		var pa0 := xf * Vector3(a.x, 0, a.y)
		var pb0 := xf * Vector3(b.x, 0, b.y)
		var pa1 := xf * Vector3(a.x, height, a.y)
		var pb1 := xf * Vector3(b.x, height, b.y)
		var n := ((pb0 - pa0).cross(Vector3(0, 1, 0))).normalized()
		n = (xf.basis * n).normalized()
		var w := a.distance_to(b) * uv_scale
		quad(pa0, pb0, pb1, pa1, n, w, height * uv_scale)
	# top fan from centroid
	var centroid := Vector2.ZERO
	for i in range(count):
		centroid += poly[i]
	centroid /= float(count)
	var ctop := xf * Vector3(centroid.x, height, centroid.y)
	for i in range(count):
		var a := poly[i]
		var b := poly[(i + 1) % count]
		var pa := xf * Vector3(a.x, height, a.y)
		var pb := xf * Vector3(b.x, height, b.y)
		tri(ctop, pa, pb, top_n, Vector2(centroid.x * uv_scale, centroid.y * uv_scale),
			Vector2(a.x * uv_scale, a.y * uv_scale), Vector2(b.x * uv_scale, b.y * uv_scale))


## Beam / pipe between two points.
func add_beam(from: Vector3, to: Vector3, radius: float, segs := 6) -> void:
	var dir := to - from
	var len := dir.length()
	if len < 0.001:
		return
	var up := Vector3.UP if absf(dir.normalized().dot(Vector3.UP)) < 0.95 else Vector3.RIGHT
	var basis := Basis.looking_at(dir.normalized(), up)
	var xf := Transform3D(basis, from)
	add_cyl(xf, radius, radius, len, segs, true)


func commit(mat: Material) -> ArrayMesh:
	if verts.is_empty():
		return null
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, mat)
	return mesh


func to_instance(mat: Material, cast_shadow := true, visibility_end := 0.0) -> MeshInstance3D:
	var mesh := commit(mat)
	if mesh == null:
		return null
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	if not cast_shadow:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if visibility_end > 0.0:
		mi.visibility_range_end = visibility_end
		mi.visibility_range_end_margin = visibility_end * 0.1
		mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	return mi
