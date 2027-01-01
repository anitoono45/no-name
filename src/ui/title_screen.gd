extends Node3D
## title_screen.gd - cinematic animated title screen with a live neon skyline.

const UIKit = preload("res://src/ui/ui_kit.gd")
const MenuPanels = preload("res://src/ui/menu_panels.gd")
const Geo = preload("res://src/core/geo.gd")
const MatLib = preload("res://src/core/mat_lib.gd")
const Util = preload("res://src/core/util.gd")

var camera: Camera3D
var ui_root: Control
var menu_column: VBoxContainer
var cars := []
var time := 0.0
var panels := []


func _ready() -> void:
	_build_environment()
	_build_skyline()
	_build_traffic()
	_build_ui()
	set_process(true)


func _build_environment() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := MatLib.sky_material()
	sky_mat.set_shader_parameter("zenith_color", Color(0.07, 0.03, 0.2))
	sky_mat.set_shader_parameter("horizon_color", Color(0.55, 0.18, 0.52))
	sky_mat.set_shader_parameter("ground_color", Color(0.03, 0.02, 0.08))
	sky_mat.set_shader_parameter("sun_color", Color(1.0, 0.55, 0.75))
	sky_mat.set_shader_parameter("cloud_color", Color(0.95, 0.6, 0.85))
	sky_mat.set_shader_parameter("star_amount", 0.9)
	sky_mat.set_shader_parameter("cloud_amount", 0.55)
	sky_mat.set_shader_parameter("aurora_amount", 0.35)
	sky.sky_material = sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.75
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.05
	env.glow_enabled = MatLib.quality >= 1
	env.glow_intensity = 0.55
	env.glow_strength = 1.0
	env.glow_bloom = 0.2
	env.glow_hdr_threshold = 0.95
	env.fog_enabled = true
	env.fog_light_color = Color(0.32, 0.16, 0.5)
	env.fog_density = 0.0022
	env.fog_sky_affect = 0.35
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.14
	env.adjustment_contrast = 1.06
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.light_color = Color(0.68, 0.55, 1.0)
	sun.light_energy = 0.85
	sun.rotation_degrees = Vector3(-38, 148, 0)
	sun.shadow_enabled = MatLib.quality >= 2
	sun.directional_shadow_max_distance = 320.0
	add_child(sun)

	var fill := DirectionalLight3D.new()
	fill.light_color = Color(0.35, 0.85, 1.0)
	fill.light_energy = 0.35
	fill.rotation_degrees = Vector3(-20, -60, 0)
	add_child(fill)

	camera = Camera3D.new()
	camera.fov = 62.0
	camera.near = 0.5
	camera.far = 3000.0
	camera.position = Vector3(40, 150, 430)
	add_child(camera)
	camera.look_at(Vector3(0, 120, -180), Vector3.UP)
	camera.current = true


func _build_skyline() -> void:
	var batch_geos := {}
	var rng := Util.rng(20270101)

	# Megatowers in the centre of the shot.
	var megas := [
		{"pos": Vector3(-40, 0, -280), "h": 430.0, "w": 62.0, "style": "facade_violet", "twist": 26.0},
		{"pos": Vector3(150, 0, -420), "h": 340.0, "w": 54.0, "style": "facade_cyan", "twist": -18.0},
		{"pos": Vector3(-230, 0, -380), "h": 300.0, "w": 48.0, "style": "facade_dark", "twist": 12.0},
		{"pos": Vector3(60, 0, -600), "h": 500.0, "w": 70.0, "style": "facade_white", "twist": 40.0},
	]

	for mega in megas:
		var g: Geo = batch_geos.get(mega["style"])
		if g == null:
			g = Geo.new()
			batch_geos[mega["style"]] = g
		var base: Vector3 = mega["pos"]
		var h: float = mega["h"]
		var w: float = mega["w"]
		g.add_tower(Transform3D(Basis(), base), h, 8, 10, w * 0.5, w * 0.32, float(mega["twist"]), 0.12, 1.0)

	# Mid-rise skyline.
	var neon_geo := Geo.new()
	var holo_geo := Geo.new()
	var ground_geo := Geo.new()
	ground_geo.add_plane(Vector3(0, -1, -200), Vector2(2400, 2400))

	for i in range(64):
		var ang := rng.randf_range(-1.35, 1.35)
		var radius := rng.randf_range(320.0, 1150.0)
		var x := sin(ang) * radius
		var z := -260.0 - cos(ang) * radius * 0.85
		var style_key := "facade_violet"
		var roll := rng.randf()
		if roll < 0.25:
			style_key = "facade_cyan"
		elif roll < 0.45:
			style_key = "facade_dark"
		elif roll < 0.62:
			style_key = "facade_rose"
		elif roll < 0.8:
			style_key = "facade_white"
		else:
			style_key = "facade_teal"
		var g2: Geo = batch_geos.get(style_key)
		if g2 == null:
			g2 = Geo.new()
			batch_geos[style_key] = g2
		var height := rng.randf_range(70.0, 320.0)
		var width := rng.randf_range(22.0, 58.0)
		var depth := rng.randf_range(22.0, 58.0)
		var yaw := rng.randf_range(-25.0, 25.0)
		var shaped := rng.randf() < 0.35
		if shaped:
			g2.add_tower(Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), Vector3(x, 0, z)), height, 7, 6,
				width * 0.55, width * 0.4, rng.randf_range(-22.0, 22.0), 0.08, 1.0)
		else:
			g2.add_box(Util.xf(Vector3(x, height * 0.5, z), yaw), Vector3(width, height, depth))
		# neon crown
		var crown := Geo.new()
		crown.add_box(Util.xf(Vector3(x, height + 1.5, z), yaw), Vector3(width * 1.04, 3.0, depth * 1.04))
		_merge_geo(neon_geo, crown)
		# rooftop landing ring
		if rng.randf() < 0.4:
			var pad := Geo.new()
			pad.add_ring(Vector3(x, height + 3.2, z), width * 0.32, width * 0.42, 16)
			_merge_geo(neon_geo, pad)
		# holographic billboard
		if rng.randf() < 0.3:
			var holo := Geo.new()
			var hb := height * rng.randf_range(0.4, 0.7)
			var dir := Basis(Vector3.UP, deg_to_rad(yaw))
			holo.quad(dir * Vector3(-width * 0.6, hb - 22.0, depth * 0.52) + Vector3(x, 0, z),
				dir * Vector3(width * 0.6, hb - 22.0, depth * 0.52) + Vector3(x, 0, z),
				dir * Vector3(width * 0.6, hb + 14.0, depth * 0.52) + Vector3(x, 0, z),
				dir * Vector3(-width * 0.6, hb + 14.0, depth * 0.52) + Vector3(x, 0, z),
				dir * Vector3(0, 0, 1), width * 1.2, 36.0)
			_merge_geo(holo_geo, holo)

	var holder := Node3D.new()
	holder.name = "Skyline"
	add_child(holder)
	for key in batch_geos.keys():
		var g3: Geo = batch_geos[key]
		var inst: MeshInstance3D = g3.to_instance(MatLib.m(key), false)
		if inst != null:
			holder.add_child(inst)
	var neon_inst := neon_geo.to_instance(MatLib.m("neon_purple"), false)
	if neon_inst != null:
		holder.add_child(neon_inst)
	var holo_inst := holo_geo.to_instance(MatLib.m("holo_cyan"), false)
	if holo_inst != null:
		holder.add_child(holo_inst)
	var ground_inst := ground_geo.to_instance(MatLib.m("asphalt"), false)
	if ground_inst != null:
		holder.add_child(ground_inst)

	var glow_light := OmniLight3D.new()
	glow_light.position = Vector3(0, 90, -320)
	glow_light.light_color = Color(0.7, 0.4, 1.0)
	glow_light.light_energy = 3.0
	glow_light.omni_range = 700.0
	holder.add_child(glow_light)


func _merge_geo(target: Geo, source: Geo) -> void:
	var count := source.verts.size()
	for i in range(count):
		target.verts.append(source.verts[i])
		target.norms.append(source.norms[i])
		target.uvs.append(source.uvs[i])


func _build_traffic() -> void:
	var rng := Util.rng(777)
	for i in range(34):
		var node := Node3D.new()
		var body := Geo.new()
		body.add_box(Util.xf(Vector3.ZERO), Vector3(4.2, 1.3, 8.0))
		var body_instance := body.to_instance(MatLib.m("metal_dark"), false)
		if body_instance != null:
			node.add_child(body_instance)
		var tail := Geo.new()
		tail.add_box(Util.xf(Vector3(0, 0.1, 4.2)), Vector3(3.6, 0.45, 0.5))
		var tail_inst := tail.to_instance(MatLib.m("neon_pink"), false)
		if tail_inst != null:
			node.add_child(tail_inst)
		var nose := Geo.new()
		nose.add_box(Util.xf(Vector3(0, 0.1, -4.2)), Vector3(3.0, 0.4, 0.5))
		var nose_inst := nose.to_instance(MatLib.m("neon_cyan"), false)
		if nose_inst != null:
			node.add_child(nose_inst)
		var lane_y := rng.randf_range(35.0, 220.0)
		var z := rng.randf_range(-900.0, 60.0)
		node.position = Vector3(rng.randf_range(-620.0, 620.0), lane_y, z)
		node.rotation_degrees.y = 0.0 if rng.randf() < 0.5 else 180.0
		add_child(node)
		cars.append({
			"node": node,
			"speed": rng.randf_range(26.0, 58.0) * (1.0 if node.rotation_degrees.y == 0.0 else -1.0),
			"bob": rng.randf_range(0.4, 1.6),
			"phase": rng.randf_range(0.0, TAU),
		})


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)

	ui_root = Control.new()
	ui_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(ui_root)

	# Left dark gradient strip so the menu text stays readable.
	var strip := ColorRect.new()
	strip.color = Color(0.03, 0.015, 0.07, 0.55)
	strip.position = Vector2(0, 0)
	strip.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	strip.custom_minimum_size = Vector2(470, 0)
	strip.size = Vector2(470, 720)
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_root.add_child(strip)

	var col := VBoxContainer.new()
	col.position = Vector2(56, 54)
	col.custom_minimum_size = Vector2(380, 0)
	col.add_theme_constant_override("separation", 6)
	ui_root.add_child(col)

	var logo := UIKit.label("PURPLE", 76, Color(0.95, 0.9, 1.0))
	logo.add_theme_color_override("font_outline_color", Color(0.55, 0.2, 1.0, 1.0))
	logo.add_theme_constant_override("outline_size", 14)
	col.add_child(logo)

	var logo2 := UIKit.label("GALAXY", 76, Color(0.7, 0.95, 1.0))
	logo2.add_theme_color_override("font_outline_color", Color(0.15, 0.5, 1.0, 1.0))
	logo2.add_theme_constant_override("outline_size", 14)
	col.add_child(logo2)

	var sub := UIKit.label("ANIME  ·  FUTURISTIC  ·  OPEN WORLD", 16, Color(0.72, 0.68, 0.95))
	col.add_child(sub)
	col.add_child(UIKit.spacer(26))

	menu_column = VBoxContainer.new()
	menu_column.add_theme_constant_override("separation", 8)
	menu_column.custom_minimum_size = Vector2(330, 0)
	col.add_child(menu_column)

	_add_menu_button("NEW GAME", _on_new_game)
	_add_menu_button("CONTINUE", _on_continue, GameState.has_save)
	_add_menu_button("CHARACTER", _on_character)
	_add_menu_button("WORLD MAP", _on_map)
	_add_menu_button("CONTROLS", _on_controls)
	_add_menu_button("SETTINGS", _on_settings)
	_add_menu_button("ABOUT", _on_about)
	_add_menu_button("EXIT", _on_exit)

	var footer := UIKit.label("v1.0.0  ·  Built with Godot 4  ·  Touch or keyboard", 14, Color(0.55, 0.52, 0.72))
	footer.position = Vector2(56, 660)
	ui_root.add_child(footer)

	var badge := UIKit.label("PURPLE GALAXY", 18, Color(0.55, 0.9, 1.0))
	badge.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	badge.position = Vector2(-260, -46)
	ui_root.add_child(badge)


func _add_menu_button(text: String, cb: Callable, enabled := true) -> void:
	var b := UIKit.button(text, 26)
	b.custom_minimum_size = Vector2(330, 52)
	b.disabled = not enabled
	b.pressed.connect(cb)
	menu_column.add_child(b)
	b.pressed.connect(func(): AudioSys.play_sfx("blip"))
	b.mouse_entered.connect(func(): AudioSys.play_sfx("click", -12.0))


func _open_panel(panel: Control) -> void:
	ui_root.add_child(panel)
	panels.append(panel)


func _close_panels() -> void:
	for p in panels:
		if is_instance_valid(p):
			p.queue_free()
	panels.clear()


func _on_new_game() -> void:
	_close_panels()
	_open_panel(MenuPanels.character_creator(null, func(setup: Dictionary):
		GameState.new_game(setup)
		_begin_game(false)
	))


func _on_continue() -> void:
	if not GameState.has_save:
		GameState.notify("No saved game yet")
		return
	_begin_game(true)


func _on_character() -> void:
	_close_panels()
	_open_panel(MenuPanels.character_editor(_close_panels))


func _on_map() -> void:
	_close_panels()
	_open_panel(MenuPanels.world_map(_close_panels, _travel_to))


func _on_settings() -> void:
	_close_panels()
	_open_panel(MenuPanels.settings_panel(_close_panels))


func _on_controls() -> void:
	_close_panels()
	_open_panel(MenuPanels.controls_panel(_close_panels))


func _on_about() -> void:
	_close_panels()
	_open_panel(MenuPanels.about_panel(_close_panels))


func _on_exit() -> void:
	GameState.save_settings()
	get_tree().quit()


func _travel_to(pos: Vector3, label: String) -> void:
	GameState.spawn_point = pos + Vector3(0, 1.5, 0)
	GameState.spawn_marker = label
	GameState.notify("Destination set: " + label)
	_close_panels()


func _begin_game(load_existing: bool) -> void:
	AudioSys.play_sfx("unlock")
	if Hub.boot != null:
		Hub.boot.start_game(load_existing)


func _process(delta: float) -> void:
	time += delta
	if camera != null:
		var t := time * 0.06
		camera.position = Vector3(40.0 + sin(t) * 46.0, 150.0 + sin(t * 1.7) * 9.0, 430.0 + cos(t) * 26.0)
		camera.look_at(Vector3(0, 118, -190), Vector3.UP)
	for car in cars:
		var node: Node3D = car["node"]
		node.position.x += float(car["speed"]) * delta
		if node.position.x > 700.0:
			node.position.x = -700.0
		elif node.position.x < -700.0:
			node.position.x = 700.0
		node.position.y += sin(time * float(car["bob"]) + float(car["phase"])) * delta * 2.2
