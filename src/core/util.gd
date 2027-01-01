extends RefCounted
## util.gd - small shared helpers (static only).


static func rng(seed_value: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = seed_value
	return r


static func hash01(x: int, y := 0, z := 0) -> float:
	var h := int(x) * 374761393 + int(y) * 668265263 + int(z) * 2147483647
	h = (h ^ (h >> 13)) * 1274126177
	h = h ^ (h >> 16)
	return float(abs(h) % 100000) / 100000.0


static func dist_xz(a: Vector3, b: Vector3) -> float:
	var dx := a.x - b.x
	var dz := a.z - b.z
	return sqrt(dx * dx + dz * dz)


static func flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z)


static func approach(current: float, target: float, delta_speed: float, delta: float) -> float:
	return move_toward(current, target, delta_speed * delta)


static func money(value: int) -> String:
	var s := str(absi(value))
	var out := ""
	var count := 0
	for i in range(s.length() - 1, -1, -1):
		out = s[i] + out
		count += 1
		if count % 3 == 0 and i > 0:
			out = "," + out
	return ("-" if value < 0 else "") + "Cr " + out


static func clock_string(hour: float) -> String:
	var h := int(fmod(hour, 24.0))
	var mins := int((fmod(hour, 24.0) - float(h)) * 60.0)
	return "%02d:%02d" % [h, mins]


static func xf(pos: Vector3, yaw_deg := 0.0, scale_v := Vector3.ONE) -> Transform3D:
	var b := Basis(Vector3.UP, deg_to_rad(yaw_deg))
	b = Basis(b.x * scale_v.x, b.y * scale_v.y, b.z * scale_v.z)
	return Transform3D(b, pos)


static func rotation_y(yaw_deg: float) -> Basis:
	return Basis(Vector3.UP, deg_to_rad(yaw_deg))


static func label3d(text: String, pos: Vector3, size := 48, color := Color(0.75, 0.95, 1.0)) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.position = pos
	l.font_size = size
	l.pixel_size = 0.01
	l.modulate = color
	l.outline_size = 12
	l.outline_modulate = Color(0.02, 0.01, 0.06, 0.9)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = false
	l.double_sided = true
	return l


static func fade_label(text: String, pos: Vector3, color := Color(0.8, 0.95, 1.0)) -> Label3D:
	var l := label3d(text, pos, 64, color)
	l.transparency = 1.0
	return l


static func pick(random: RandomNumberGenerator, options: Array):
	if options.is_empty():
		return null
	return options[random.randi_range(0, options.size() - 1)]


static func weighted_pick(random: RandomNumberGenerator, options: Array, weights: Array):
	var total := 0.0
	for w in weights:
		total += float(w)
	var roll := random.randf() * total
	var acc := 0.0
	for i in range(options.size()):
		acc += float(weights[i])
		if roll <= acc:
			return options[i]
	return options[options.size() - 1]


static func cubic_bezier(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, t: float) -> Vector3:
	var omt := 1.0 - t
	return p0 * (omt * omt * omt) + p1 * (3.0 * omt * omt * t) + p2 * (3.0 * omt * t * t) + p3 * (t * t * t)


static func quadratic_bezier(p0: Vector3, p1: Vector3, p2: Vector3, t: float) -> Vector3:
	var omt := 1.0 - t
	return p0 * (omt * omt) + p1 * (2.0 * omt * t) + p2 * (t * t)
