extends RefCounted
## mat_lib.gd - shared material cache. Materials must be shared between
## batches so that chunk geometry collapses into very few draw calls.

const FACADE_SHADER = preload("res://shaders/facade.gdshader")
const GLASS_SHADER = preload("res://shaders/glass.gdshader")
const HOLO_SHADER = preload("res://shaders/holo.gdshader")
const WATER_SHADER = preload("res://shaders/water.gdshader")
const ROAD_SHADER = preload("res://shaders/road.gdshader")
const SCREEN_SHADER = preload("res://shaders/screen.gdshader")
const SKY_SHADER = preload("res://shaders/sky_anime.gdshader")

static var _cache := {}
static var _night_materials := []
static var _water_materials := []
static var _sky_material: ShaderMaterial = null
static var night := 0.0
static var wetness := 0.2
static var quality := 2


static func _store(key: String, mat: Material) -> Material:
	_cache[key] = mat
	return mat


static func _std(color: Color, rough := 0.8, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	m.metallic = metal
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


static func _neon(color: Color, energy := 2.6) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = energy * (0.7 + 0.3 * float(quality) / 2.0)
	m.roughness = 0.35
	m.metallic = 0.0
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.disable_receive_shadows = true
	return m


static func _alpha(color: Color, alpha := 0.4, rough := 0.1) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(color.r, color.g, color.b, alpha)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = rough
	m.metallic = 0.3
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


static func _facade(base: Color, window: Color, accent: Color, lit := 0.45, uv_off := Vector2.ZERO,
		seed_var := 0.0, spacing := 26.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = FACADE_SHADER
	m.set_shader_parameter("base_color", base)
	m.set_shader_parameter("window_color", window)
	m.set_shader_parameter("accent_color", accent)
	m.set_shader_parameter("lit_ratio", lit)
	m.set_shader_parameter("seed_variation", seed_var)
	m.set_shader_parameter("accent_spacing", spacing)
	m.set_shader_parameter("night", night)
	_night_materials.append(m)
	return m


static func make_shader_material(shader: Shader) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader
	return m


static func m(key: String) -> Material:
	var cached = _cache.get(key)
	if cached != null:
		return cached

	match key:
		# --- Building facades -------------------------------------------------
		"facade_violet":
			return _store(key, _facade(Color(0.34, 0.3, 0.48), Color(0.62, 0.86, 1.0), Color(0.68, 0.3, 1.0)))
		"facade_cyan":
			return _store(key, _facade(Color(0.3, 0.42, 0.52), Color(0.45, 0.95, 1.0), Color(0.25, 0.85, 1.0), 0.5, Vector2.ZERO, 1.0, 22.0))
		"facade_white":
			return _store(key, _facade(Color(0.74, 0.74, 0.82), Color(0.78, 0.92, 1.0), Color(0.55, 0.42, 1.0), 0.4, Vector2.ZERO, 2.0, 30.0))
		"facade_dark":
			return _store(key, _facade(Color(0.16, 0.16, 0.22), Color(0.55, 0.78, 1.0), Color(0.9, 0.32, 0.9), 0.55, Vector2.ZERO, 3.0, 18.0))
		"facade_rose":
			return _store(key, _facade(Color(0.62, 0.44, 0.58), Color(1.0, 0.74, 0.92), Color(1.0, 0.42, 0.72), 0.6, Vector2.ZERO, 4.0, 24.0))
		"facade_teal":
			return _store(key, _facade(Color(0.22, 0.36, 0.42), Color(0.45, 1.0, 0.92), Color(0.2, 1.0, 0.8), 0.5, Vector2.ZERO, 5.0, 20.0))
		"facade_industrial":
			return _store(key, _facade(Color(0.3, 0.28, 0.32), Color(1.0, 0.72, 0.35), Color(1.0, 0.55, 0.2), 0.35, Vector2.ZERO, 6.0, 34.0))
		"facade_residential":
			return _store(key, _facade(Color(0.66, 0.6, 0.66), Color(1.0, 0.86, 0.66), Color(0.72, 0.5, 1.0), 0.55, Vector2.ZERO, 7.0, 16.0))
		"facade_lux":
			return _store(key, _facade(Color(0.8, 0.78, 0.86), Color(1.0, 0.95, 0.82), Color(1.0, 0.75, 0.3), 0.5, Vector2.ZERO, 8.0, 14.0))

		# --- Grounds ---------------------------------------------------------
		"asphalt":
			var road := ShaderMaterial.new()
			road.shader = ROAD_SHADER
			road.set_shader_parameter("night", night)
			road.set_shader_parameter("wetness", wetness)
			_night_materials.append(road)
			return _store(key, road)
		"sidewalk":
			return _store(key, _std(Color(0.34, 0.34, 0.4), 0.92))
		"concrete":
			return _store(key, _std(Color(0.5, 0.5, 0.56), 0.88))
		"concrete_dark":
			return _store(key, _std(Color(0.28, 0.28, 0.33), 0.9))
		"terrain_vcol":
			var vm := StandardMaterial3D.new()
			vm.albedo_color = Color.WHITE
			vm.vertex_color_use_as_albedo = true
			vm.roughness = 0.92
			vm.cull_mode = BaseMaterial3D.CULL_DISABLED
			return _store(key, vm)
		"plaza":
			return _store(key, _std(Color(0.44, 0.42, 0.5), 0.55, 0.15))
		"grass":
			return _store(key, _std(Color(0.16, 0.38, 0.24), 0.95))
		"dark_grass":
			return _store(key, _std(Color(0.1, 0.26, 0.16), 0.95))
		"sand":
			return _store(key, _std(Color(0.78, 0.68, 0.52), 0.95))
		"rock":
			return _store(key, _std(Color(0.35, 0.33, 0.36), 0.95))
		"snow":
			return _store(key, _std(Color(0.92, 0.94, 1.0), 0.7))
		"dirt":
			return _store(key, _std(Color(0.32, 0.26, 0.2), 0.95))
		"marble":
			return _store(key, _std(Color(0.86, 0.84, 0.9), 0.25, 0.2))
		"pool_tile":
			return _store(key, _std(Color(0.5, 0.8, 0.95), 0.3, 0.1))

		# --- Water -----------------------------------------------------------
		"ocean", "pool", "water":
			var wm := ShaderMaterial.new()
			wm.shader = WATER_SHADER
			if key == "pool":
				wm.set_shader_parameter("deep_color", Color(0.05, 0.3, 0.45))
				wm.set_shader_parameter("shallow_color", Color(0.25, 0.75, 0.9))
				wm.set_shader_parameter("wave_height", 0.08)
				wm.set_shader_parameter("wave_scale", 0.5)
			_water_materials.append(wm)
			return _store(key, wm)

		# --- Glass -----------------------------------------------------------
		"glass":
			var g := ShaderMaterial.new()
			g.shader = GLASS_SHADER
			return _store(key, g)
		"glass_tinted":
			var g2 := ShaderMaterial.new()
			g2.shader = GLASS_SHADER
			g2.set_shader_parameter("tint", Color(0.55, 0.35, 0.9))
			g2.set_shader_parameter("opacity", 0.35)
			return _store(key, g2)
		"glass_dome":
			var g3 := ShaderMaterial.new()
			g3.shader = GLASS_SHADER
			g3.set_shader_parameter("tint", Color(0.4, 0.85, 1.0))
			g3.set_shader_parameter("opacity", 0.18)
			g3.set_shader_parameter("reflectivity", 0.9)
			return _store(key, g3)

		# --- Metals ----------------------------------------------------------
		"metal":
			return _store(key, _std(Color(0.62, 0.64, 0.72), 0.32, 0.85))
		"metal_dark":
			return _store(key, _std(Color(0.24, 0.24, 0.3), 0.4, 0.8))
		"metal_gold":
			return _store(key, _std(Color(0.9, 0.72, 0.35), 0.25, 0.9))
		"chrome":
			return _store(key, _std(Color(0.85, 0.87, 0.95), 0.1, 1.0))
		"black":
			return _store(key, _std(Color(0.04, 0.04, 0.06), 0.6))

		# --- Neon ------------------------------------------------------------
		"neon_purple":
			return _store(key, _neon(Color(0.68, 0.28, 1.0), 3.0))
		"neon_cyan":
			return _store(key, _neon(Color(0.35, 0.92, 1.0), 2.8))
		"neon_pink":
			return _store(key, _neon(Color(1.0, 0.35, 0.75), 2.8))
		"neon_amber":
			return _store(key, _neon(Color(1.0, 0.66, 0.25), 2.4))
		"neon_white":
			return _store(key, _neon(Color(1.0, 0.98, 0.94), 2.6))
		"neon_green":
			return _store(key, _neon(Color(0.35, 1.0, 0.6), 2.4))
		"neon_red":
			return _store(key, _neon(Color(1.0, 0.25, 0.25), 2.6))
		"neon_blue":
			return _store(key, _neon(Color(0.3, 0.5, 1.0), 2.8))

		# --- Holograms -------------------------------------------------------
		"holo_cyan", "holo_purple", "holo_pink", "holo_gold":
			var hm := ShaderMaterial.new()
			hm.shader = HOLO_SHADER
			match key:
				"holo_cyan":
					hm.set_shader_parameter("holo_color", Color(0.35, 0.9, 1.0))
					hm.set_shader_parameter("holo_color_b", Color(0.6, 0.4, 1.0))
				"holo_purple":
					hm.set_shader_parameter("holo_color", Color(0.7, 0.35, 1.0))
					hm.set_shader_parameter("holo_color_b", Color(1.0, 0.4, 0.85))
				"holo_pink":
					hm.set_shader_parameter("holo_color", Color(1.0, 0.45, 0.8))
					hm.set_shader_parameter("holo_color_b", Color(1.0, 0.8, 0.5))
				"holo_gold":
					hm.set_shader_parameter("holo_color", Color(1.0, 0.8, 0.35))
					hm.set_shader_parameter("holo_color_b", Color(1.0, 0.55, 0.2))
			hm.set_shader_parameter("intensity", 1.8 + float(quality) * 0.4)
			return _store(key, hm)

		# --- Screens ---------------------------------------------------------
		"screen", "screen_blue", "screen_dark":
			var sm := ShaderMaterial.new()
			sm.shader = SCREEN_SHADER
			match key:
				"screen_blue":
					sm.set_shader_parameter("screen_color", Color(0.35, 0.8, 1.0))
					sm.set_shader_parameter("screen_color_b", Color(0.55, 0.3, 1.0))
				"screen_dark":
					sm.set_shader_parameter("screen_color", Color(0.1, 0.18, 0.35))
					sm.set_shader_parameter("screen_color_b", Color(0.3, 0.1, 0.45))
					sm.set_shader_parameter("intensity", 0.6)
				_:
					sm.set_shader_parameter("screen_color", Color(0.85, 0.5, 1.0))
					sm.set_shader_parameter("screen_color_b", Color(0.35, 0.9, 1.0))
			return _store(key, sm)

		# --- Interior --------------------------------------------------------
		"wall_white":
			return _store(key, _std(Color(0.88, 0.88, 0.92), 0.7))
		"wall_cream":
			return _store(key, _std(Color(0.92, 0.88, 0.82), 0.75))
		"wall_dark":
			return _store(key, _std(Color(0.18, 0.18, 0.24), 0.6))
		"wall_purple":
			return _store(key, _std(Color(0.36, 0.26, 0.5), 0.65))
		"wall_glass_panel":
			return _store(key, _alpha(Color(0.55, 0.8, 1.0), 0.22))
		"floor_wood":
			return _store(key, _std(Color(0.42, 0.28, 0.18), 0.5))
		"floor_tile":
			return _store(key, _std(Color(0.78, 0.78, 0.84), 0.18, 0.2))
		"floor_carpet":
			return _store(key, _std(Color(0.24, 0.16, 0.3), 0.95))
		"ceiling":
			return _store(key, _std(Color(0.8, 0.8, 0.86), 0.8))
		"fabric_blue":
			return _store(key, _std(Color(0.2, 0.28, 0.5), 0.9))
		"fabric_dark":
			return _store(key, _std(Color(0.12, 0.1, 0.16), 0.9))
		"fabric_red":
			return _store(key, _std(Color(0.5, 0.12, 0.2), 0.9))
		"wood":
			return _store(key, _std(Color(0.5, 0.34, 0.2), 0.55))
		"plant":
			return _store(key, _std(Color(0.2, 0.5, 0.28), 0.85))
		"sakura":
			return _store(key, _std(Color(1.0, 0.62, 0.8), 0.85))
		"pine":
			return _store(key, _std(Color(0.11, 0.3, 0.19), 0.9))
		"trunk":
			return _store(key, _std(Color(0.32, 0.22, 0.14), 0.9))
		"stone":
			return _store(key, _std(Color(0.55, 0.55, 0.6), 0.85))
		"lamp_warm":
			return _store(key, _neon(Color(1.0, 0.86, 0.62), 1.8))
		"lamp_cool":
			return _store(key, _neon(Color(0.72, 0.88, 1.0), 1.8))
		"vehicle_glass":
			return _store(key, _alpha(Color(0.3, 0.55, 0.75), 0.5, 0.05))

	return _store(key, _std(Color(0.7, 0.7, 0.75), 0.7))


static func neon_for(color: Color, energy := 2.6) -> StandardMaterial3D:
	return _neon(color, energy)


static func colored(key: String, color: Color) -> StandardMaterial3D:
	var base := m(key)
	if base is StandardMaterial3D:
		var dup: StandardMaterial3D = base.duplicate()
		dup.albedo_color = color
		return dup
	return _std(color, 0.4, 0.5)


static func set_night(t: float) -> void:
	night = clampf(t, 0.0, 1.0)
	for mat in _night_materials:
		if is_instance_valid(mat):
			mat.set_shader_parameter("night", night)


static func set_wetness(w: float) -> void:
	wetness = clampf(w, 0.0, 1.0)
	var road = _cache.get("asphalt")
	if road is ShaderMaterial:
		road.set_shader_parameter("wetness", wetness)


static func clear_cache() -> void:
	_cache.clear()
	_night_materials.clear()
	_water_materials.clear()
	_sky_material = null


static func sky_material() -> ShaderMaterial:
	if _sky_material == null:
		_sky_material = ShaderMaterial.new()
		_sky_material.shader = SKY_SHADER
	return _sky_material
