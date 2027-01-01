extends Node
## environment_system.gd - day/night cycle, weather, fog, sky and ambience.

const MatLib = preload("res://src/core/mat_lib.gd")
const WorldData = preload("res://src/core/world_data.gd")
const Util = preload("res://src/core/util.gd")

const SECONDS_PER_DAY := 1500.0

var world: Node3D
var hour := 8.0
var time_scale := 1.0
var weather := "clear"
var weather_timer := 90.0
var weather_enabled := true
var rain: GPUParticles3D
var rain_material: StandardMaterial3D
var lightning := 0.0
var wind_time := 0.0
var last_ambience := ""
var region := "central"


func setup(world_node: Node3D, start_hour := 8.0) -> void:
	world = world_node
	hour = start_hour
	weather_enabled = bool(GameState.setting("weather", true))
	_build_rain()
	_apply(0.016)


func _build_rain() -> void:
	rain = GPUParticles3D.new()
	rain.amount = 900 if int(GameState.setting("quality", 2)) >= 2 else 380
	rain.lifetime = 1.1
	rain.emitting = false
	rain.visibility_aabb = AABB(Vector3(-60, -40, -60), Vector3(120, 80, 120))
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0.15, -1.0, 0.05)
	pm.spread = 6.0
	pm.initial_velocity_min = 26.0
	pm.initial_velocity_max = 34.0
	pm.gravity = Vector3(0, -18, 0)
	pm.scale_min = 0.6
	pm.scale_max = 1.3
	var quad := QuadMesh.new()
	quad.size = Vector2(0.06, 0.9)
	rain_material = StandardMaterial3D.new()
	rain_material.albedo_color = Color(0.7, 0.85, 1.0, 0.5)
	rain_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rain_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rain_material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	quad.material = rain_material
	rain.process_material = pm
	rain.draw_pass_1 = quad
	add_child(rain)


func _process(delta: float) -> void:
	var world_speed := SECONDS_PER_DAY / 24.0
	hour = fmod(hour + delta * time_scale / world_speed, 24.0)
	if hour < 0.0:
		hour += 24.0
	Hub.time_hour = hour
	wind_time += delta
	_update_weather(delta)
	_apply(delta)


func _update_weather(delta: float) -> void:
	weather_timer -= delta
	var p = Hub.player
	if p != null and is_instance_valid(p):
		if p.global_position.y > 1500.0:
			region = "space"
		elif p.global_position.y < -20.0:
			region = "underwater"
		else:
			region = str(WorldData.district_at(p.global_position)["id"])
	if not weather_enabled:
		if weather != "clear":
			weather = "clear"
			_apply_weather_visuals()
		return
	if weather_timer <= 0.0:
		weather_timer = randf_range(70.0, 190.0)
		var options := ["clear", "clear", "cloudy", "rain", "storm", "fog"]
		if region == "mountain":
			options = ["snow", "snow", "clear", "cloudy", "fog", "storm"]
		elif region == "waterfront":
			options = ["clear", "clear", "cloudy", "rain", "fog"]
		elif region == "space" or region == "underwater":
			options = ["clear"]
		weather = options[randi() % options.size()]
		_apply_weather_visuals()
		if weather in ["rain", "storm"]:
			GameState.notify("Weather: " + weather.capitalize())
		if weather == "snow":
			GameState.notify("Snowfall over Hoshizora Peaks")
	if weather == "storm":
		lightning = maxf(0.0, lightning - delta * 2.4)
		if randf() < delta * 0.22:
			lightning = 1.0
			if Hub.player != null:
				AudioSys.play_sfx("land", -18.0, 0.5)
	elif lightning > 0.0:
		lightning = maxf(0.0, lightning - delta * 3.0)


func _apply_weather_visuals() -> void:
	if world == null or not is_instance_valid(world):
		return
	var env: Environment = world.env
	if env == null:
		return
	var wet := 0.15
	match weather:
		"clear":
			env.fog_density = 0.0018
			rain.emitting = false
		"cloudy":
			env.fog_density = 0.0032
			rain.emitting = false
			wet = 0.3
		"rain":
			env.fog_density = 0.006
			rain.emitting = true
			wet = 0.85
		"storm":
			env.fog_density = 0.0085
			rain.emitting = true
			wet = 1.0
		"snow":
			env.fog_density = 0.0075
			rain.emitting = true
			if rain_material != null:
				rain_material.albedo_color = Color(0.95, 0.97, 1.0, 0.75)
			wet = 0.25
		"fog":
			env.fog_density = 0.0135
			rain.emitting = false
			wet = 0.4
	if weather != "snow" and rain_material != null:
		rain_material.albedo_color = Color(0.7, 0.85, 1.0, 0.5)
	MatLib.set_wetness(wet)


func _key(keys: Array, h: float) -> Color:
	var prev_h: float = keys[keys.size() - 1][0] - 24.0
	var prev_c: Color = keys[keys.size() - 1][1]
	for i in range(keys.size()):
		var kh: float = keys[i][0]
		var kc: Color = keys[i][1]
		var hh := h if h >= prev_h else h + 24.0
		if hh >= prev_h and hh <= kh:
			var f := (hh - prev_h) / maxf(kh - prev_h, 0.0001)
			return prev_c.lerp(kc, clampf(f, 0.0, 1.0))
		prev_h = kh
		prev_c = kc
	return keys[0][1]


func _num_key(keys: Array, h: float) -> float:
	var prev_h: float = float(keys[keys.size() - 1][0]) - 24.0
	var prev_v: float = keys[keys.size() - 1][1]
	for i in range(keys.size()):
		var kh: float = keys[i][0]
		var kv: float = keys[i][1]
		var hh := h if h >= prev_h else h + 24.0
		if hh >= prev_h and hh <= kh:
			var f := (hh - prev_h) / maxf(kh - prev_h, 0.0001)
			return lerpf(prev_v, kv, clampf(f, 0.0, 1.0))
		prev_h = kh
		prev_v = kv
	return float(keys[0][1])


var _zenith_keys := [
	[0.0, Color(0.02, 0.02, 0.09)], [4.5, Color(0.05, 0.05, 0.16)],
	[6.5, Color(0.3, 0.22, 0.5)], [12.0, Color(0.24, 0.44, 0.85)],
	[17.0, Color(0.36, 0.24, 0.6)], [19.5, Color(0.08, 0.05, 0.22)],
	[24.0, Color(0.02, 0.02, 0.09)],
]
var _horizon_keys := [
	[0.0, Color(0.07, 0.05, 0.16)], [4.5, Color(0.16, 0.1, 0.26)],
	[6.3, Color(0.95, 0.5, 0.5)], [8.0, Color(0.75, 0.8, 0.95)],
	[12.0, Color(0.62, 0.84, 1.0)], [17.5, Color(0.95, 0.6, 0.42)],
	[19.0, Color(0.8, 0.3, 0.45)], [20.5, Color(0.16, 0.08, 0.24)],
	[24.0, Color(0.07, 0.05, 0.16)],
]
var _sun_energy_keys := [
	[0.0, 0.05], [5.0, 0.08], [6.4, 0.55], [8.0, 1.1], [12.0, 1.45],
	[16.0, 1.2], [18.0, 0.6], [19.4, 0.1], [21.0, 0.05], [24.0, 0.05],
]


func _apply(_delta: float) -> void:
	if world == null or not is_instance_valid(world):
		return
	var env: Environment = world.env
	var sun: DirectionalLight3D = world.sun
	if env == null or sun == null:
		return

	var daylight := clampf(_num_key(_sun_energy_keys, hour) / 1.45, 0.0, 1.0)
	var night := 1.0 - daylight
	MatLib.set_night(night)

	var sky_mat := MatLib.sky_material()
	if region == "space":
		sky_mat.set_shader_parameter("zenith_color", Color(0.0, 0.0, 0.03))
		sky_mat.set_shader_parameter("horizon_color", Color(0.02, 0.01, 0.06))
		sky_mat.set_shader_parameter("star_amount", 1.0)
		sky_mat.set_shader_parameter("cloud_amount", 0.0)
		sky_mat.set_shader_parameter("sun_energy", 1.6)
		env.fog_density = 0.0002
		env.ambient_light_energy = 0.35
	else:
		sky_mat.set_shader_parameter("zenith_color", _key(_zenith_keys, hour))
		sky_mat.set_shader_parameter("horizon_color", _key(_horizon_keys, hour))
		sky_mat.set_shader_parameter("ground_color", Color(0.03, 0.02, 0.08))
		sky_mat.set_shader_parameter("star_amount", clampf(night * 1.25, 0.0, 1.0))
		var cloud := 0.45
		if weather in ["cloudy", "rain", "storm", "snow", "fog"]:
			cloud = 0.85
		sky_mat.set_shader_parameter("cloud_amount", cloud)
		sky_mat.set_shader_parameter("cloud_speed", 0.01 + wind_time * 0.0)
		sky_mat.set_shader_parameter("aurora_amount", clampf(night * 0.6, 0.0, 1.0) if region == "mountain" else 0.0)
		env.ambient_light_energy = lerpf(0.35, 1.0, daylight)
		env.fog_light_color = _key(_horizon_keys, hour).lerp(Color(0.2, 0.15, 0.35), 0.4)

	if region == "underwater":
		env.fog_density = 0.022
		env.fog_light_color = Color(0.05, 0.25, 0.35)
		env.ambient_light_energy = 0.45

	# Sun / moon
	var sun_energy := _num_key(_sun_energy_keys, hour)
	if region == "space":
		sun_energy = 1.8
	var sun_angle := (hour / 24.0) * 360.0 - 90.0
	sun.rotation_degrees = Vector3(-sun_angle * 0.85, 35.0 + hour * 3.0, 0.0)
	sun.light_energy = sun_energy + lightning * 2.4
	sun.light_color = Color(1.0, 0.93, 0.82).lerp(Color(0.45, 0.55, 1.0), night)
	sky_mat.set_shader_parameter("sun_color", sun.light_color)
	sky_mat.set_shader_parameter("sun_energy", clampf(sun_energy, 0.05, 1.6))
	if world.fill != null:
		world.fill.light_energy = lerpf(0.1, 0.32, daylight)
		world.fill.light_color = Color(0.4, 0.6, 1.0).lerp(Color(0.6, 0.4, 1.0), night)

	# Rain follows the player.
	if rain != null:
		var p = Hub.player
		if p != null and is_instance_valid(p):
			rain.global_position = p.global_position + Vector3(0, 34, 0)
		rain.emitting = weather in ["rain", "storm", "snow"]

	# Ambience / music per region and time of day.
	var amb := "city_day"
	if region == "space":
		amb = "space"
	elif region == "underwater":
		amb = "underwater"
	elif region == "mountain":
		amb = "wind"
	elif weather in ["rain", "storm"]:
		amb = "rain"
	elif darkness(night):
		amb = "city_night"
	if amb != last_ambience:
		last_ambience = amb
		AudioSys.set_ambience(amb)


func darkness(night_factor: float) -> bool:
	return night_factor > 0.55


func weather_label() -> String:
	match weather:
		"clear":
			return "Clear"
		"cloudy":
			return "Cloudy"
		"rain":
			return "Rain"
		"storm":
			return "Thunderstorm"
		"snow":
			return "Snow"
		"fog":
			return "Fog"
	return "Clear"
