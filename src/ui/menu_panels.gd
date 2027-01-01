extends RefCounted
## menu_panels.gd - settings, character, world map, about and pause menus.

const UIKit = preload("res://src/ui/ui_kit.gd")
const WorldData = preload("res://src/core/world_data.gd")
const MapCanvas = preload("res://src/ui/map_canvas.gd")

const SKIN_TONES := ["#fde3d0", "#f6c9a8", "#e6b088", "#c08858", "#8a5a3b", "#f7e7d3"]
const HAIR_COLORS := ["#2b1a3d", "#5a2e9e", "#b23a8a", "#d94f4f", "#e8e2f2", "#4de3ff"]
const OUTFIT_COLORS := ["#3d3469", "#6b3fa0", "#1f2a44", "#2f6f5e", "#8a2b4a", "#d9d4e8"]
const ACCENT_COLORS := ["#73e6ff", "#c46bff", "#ff7ac6", "#ffd166", "#7cffb2"]


static func _row(title: String, control: Control) -> HBoxContainer:
	var h := UIKit.row(14)
	var l := UIKit.label(title, 20, UIKit.DIM)
	l.custom_minimum_size = Vector2(210, 0)
	h.add_child(l)
	h.add_child(control)
	return h


static func _slider_row(title: String, value: float, min_v: float, max_v: float, step: float, on_change: Callable) -> HBoxContainer:
	var h := UIKit.row(14)
	var l := UIKit.label(title, 20, UIKit.DIM)
	l.custom_minimum_size = Vector2(210, 0)
	h.add_child(l)
	var s := UIKit.slider(value, min_v, max_v, step)
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(s)
	var val := UIKit.label("%d%%" % int(round(value * 100.0)), 18, UIKit.CYAN)
	val.custom_minimum_size = Vector2(64, 0)
	h.add_child(val)
	s.value_changed.connect(func(v: float):
		val.text = "%d%%" % int(round(v * 100.0))
		on_change.call(v)
	)
	return h


static func _toggle_row(title: String, value: bool, on_change: Callable) -> HBoxContainer:
	var h := UIKit.row(14)
	var l := UIKit.label(title, 20, UIKit.DIM)
	l.custom_minimum_size = Vector2(210, 0)
	h.add_child(l)
	var b := UIKit.small_button("ON" if value else "OFF", 18, UIKit.CYAN if value else UIKit.PINK)
	b.toggle_mode = false
	b.pressed.connect(func():
		value = not value
		b.text = "ON" if value else "OFF"
		b.add_theme_color_override("font_color", UIKit.CYAN if value else UIKit.PINK)
		on_change.call(value)
	)
	h.add_child(b)
	return h


# ---------------------------------------------------------------------------
# Settings
# ---------------------------------------------------------------------------
static func settings_panel(on_close: Callable) -> Control:
	var body := UIKit.column(8)
	body.add_child(_slider_row("Music", float(GameState.setting("music", 0.7)), 0.0, 1.0, 0.05,
		func(v: float): GameState.set_setting("music", v)))
	body.add_child(_slider_row("Sound FX", float(GameState.setting("sfx", 0.85)), 0.0, 1.0, 0.05,
		func(v: float): GameState.set_setting("sfx", v)))
	body.add_child(UIKit.spacer(6))

	var quality := UIKit.option_button(["LOW", "MEDIUM", "HIGH"], int(GameState.setting("quality", 2)))
	quality.item_selected.connect(func(idx: int):
		GameState.set_setting("quality", idx)
		GameState.notify("Graphics quality: " + ["LOW", "MEDIUM", "HIGH"][idx])
	)
	body.add_child(_row("Graphics quality", quality))

	body.add_child(_toggle_row("Shadows", bool(GameState.setting("shadow", true)),
		func(v: bool): GameState.set_setting("shadow", v)))
	body.add_child(_toggle_row("Dynamic weather", bool(GameState.setting("weather", true)),
		func(v: bool): GameState.set_setting("weather", v)))
	body.add_child(_toggle_row("Show FPS", bool(GameState.setting("show_fps", false)),
		func(v: bool): GameState.set_setting("show_fps", v)))
	body.add_child(_toggle_row("Touch controls", bool(GameState.setting("touch_controls", true)),
		func(v: bool): GameState.set_setting("touch_controls", v)))
	body.add_child(_toggle_row("Left handed touch", bool(GameState.setting("left_handed", false)),
		func(v: bool): GameState.set_setting("left_handed", v)))
	body.add_child(_toggle_row("Invert look", bool(GameState.setting("invert_y", false)),
		func(v: bool): GameState.set_setting("invert_y", v)))

	body.add_child(_slider_row("View distance", float(GameState.setting("view_distance", 780.0)) / 1200.0, 0.3, 1.0, 0.05,
		func(v: float): GameState.set_setting("view_distance", v * 1200.0)))

	body.add_child(UIKit.spacer(8))
	body.add_child(UIKit.hline())
	var info := UIKit.wrapped("Touch: left stick to move, drag the right side to look, ACT/JUMP/RUN/CAR buttons, MAP and MENU in the top right corner. Keyboard: WASD, Space, Shift, E, F, C, M, Esc. Full list in the CONTROLS screen.", 15)
	body.add_child(info)

	return UIKit.overlay("SETTINGS", body, on_close)


# ---------------------------------------------------------------------------
# About
# ---------------------------------------------------------------------------
static func about_panel(on_close: Callable) -> Control:
	var body := UIKit.column(10)
	body.add_child(UIKit.heading("PURPLE GALAXY", 30))
	body.add_child(UIKit.wrapped("An anime-inspired futuristic open world built procedurally in Godot 4. Every district, tower, mansion, vehicle and citizen is generated at runtime and is fully explorable.", 17))
	body.add_child(UIKit.hline())
	body.add_child(UIKit.wrapped("WORLD: Central Megacity, Aoi Heights, Ironworks Zone, Azure Waterfront, Hoshizora Peaks, Stardust Spaceport, Abyss City and Orbital Station Hikari.", 16))
	body.add_child(UIKit.wrapped("FEATURES: aerial traffic simulation, citizen schedules, enterable interiors, automatic doors, elevators, luxury mansions with smart-home controls, property ownership, shopping mall, space elevator, underwater city, dynamic weather and day/night cycle.", 16))
	body.add_child(UIKit.hline())
	body.add_child(UIKit.wrapped("Engine: Godot 4.4 (Mobile renderer)  ·  Build: GitHub Actions Android APK", 15, UIKit.CYAN))
	body.add_child(UIKit.wrapped("Audio: fully procedural soundtrack and effects synthesised at runtime.", 15, UIKit.CYAN))
	return UIKit.overlay("ABOUT", body, on_close)


# ---------------------------------------------------------------------------
# Controls reference
# ---------------------------------------------------------------------------
static func _control_row(action: String, touch: String, keys: String) -> Control:
	var r := UIKit.row(12)
	var a := UIKit.label(action, 17, UIKit.TEXT)
	a.custom_minimum_size = Vector2(230, 26)
	r.add_child(a)
	var t := UIKit.label(touch, 17, UIKit.CYAN)
	t.custom_minimum_size = Vector2(250, 26)
	r.add_child(t)
	var k := UIKit.label(keys, 17, UIKit.GOLD)
	k.custom_minimum_size = Vector2(200, 26)
	r.add_child(k)
	return r


static func controls_panel(on_close: Callable) -> Control:
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(700, 420)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var body := UIKit.column(8)
	body.custom_minimum_size = Vector2(680, 0)
	scroll.add_child(body)

	body.add_child(UIKit.heading("TOUCH", 24))
	var header := UIKit.row(12)
	var h1 := UIKit.label("ACTION", 15, UIKit.DIM)
	h1.custom_minimum_size = Vector2(230, 22)
	var h2 := UIKit.label("ON SCREEN", 15, UIKit.DIM)
	h2.custom_minimum_size = Vector2(250, 22)
	var h3 := UIKit.label("KEYBOARD", 15, UIKit.DIM)
	h3.custom_minimum_size = Vector2(200, 22)
	header.add_child(h1)
	header.add_child(h2)
	header.add_child(h3)
	body.add_child(header)
	body.add_child(UIKit.hline())

	body.add_child(_control_row("Move", "left thumb stick", "W A S D"))
	body.add_child(_control_row("Look around", "drag the right side", "mouse / Q E"))
	body.add_child(_control_row("Interact / enter", "ACT", "E"))
	body.add_child(_control_row("Jump", "JUMP", "Space"))
	body.add_child(_control_row("Sprint", "RUN (hold)", "Shift"))
	body.add_child(_control_row("Enter / exit vehicle", "CAR", "F"))
	body.add_child(_control_row("Throttle / steer", "left stick", "W A S D"))
	body.add_child(_control_row("Boost", "BOOST (hold)", "Shift"))
	body.add_child(_control_row("Ascend / descend", "▲ / ▼", "Space / Ctrl"))
	body.add_child(_control_row("Cockpit / chase view", "VIEW", "C"))
	body.add_child(_control_row("World map", "MAP (top right)", "M"))
	body.add_child(_control_row("Pause menu", "MENU (top right)", "Esc"))
	body.add_child(UIKit.spacer(10))
	body.add_child(UIKit.hline())
	body.add_child(UIKit.heading("TIPS", 22))
	body.add_child(UIKit.wrapped("The stick appears wherever your left thumb lands, so you never have to look down. Drag anywhere on the right half of the screen to swing the camera, and tap ACT when the cyan prompt appears above an object.", 16))
	body.add_child(UIKit.wrapped("Touch controls can be hidden in SETTINGS > Touch controls. The layout mirrors automatically for left handed play (SETTINGS > Left handed touch).", 16))
	body.add_child(UIKit.wrapped("In a vehicle the stick becomes throttle and steering, BOOST gives a speed burst and ▲ / ▼ climb or descend. Press CAR again to land and step out.", 16))

	var footer := UIKit.column(8)
	footer.add_child(scroll)
	var close_btn := UIKit.button("GOT IT", 24, UIKit.CYAN)
	close_btn.pressed.connect(on_close)
	footer.add_child(close_btn)
	return UIKit.overlay("CONTROLS", footer, on_close)


# ---------------------------------------------------------------------------
# Character customisation
# ---------------------------------------------------------------------------
static func _color_picker(title: String, colors: Array, current: Color, on_pick: Callable) -> VBoxContainer:
	var v := UIKit.column(6)
	v.add_child(UIKit.label(title, 18, UIKit.DIM))
	var h := UIKit.row(8)
	for hex in colors:
		var col := Color(hex)
		var b := Button.new()
		b.custom_minimum_size = Vector2(46, 46)
		b.add_theme_stylebox_override("normal", UIKit.stylebox(col, Color(1, 1, 1, 0.35), 8, 2))
		b.add_theme_stylebox_override("hover", UIKit.stylebox(col.lightened(0.2), Color.WHITE, 8, 3))
		b.add_theme_stylebox_override("pressed", UIKit.stylebox(col, Color.WHITE, 8, 3))
		if current.is_equal_approx(col):
			b.add_theme_stylebox_override("normal", UIKit.stylebox(col, Color.WHITE, 8, 3))
		b.pressed.connect(func():
			on_pick.call(col)
			AudioSys.play_sfx("blip", -8.0)
		)
		h.add_child(b)
	v.add_child(h)
	return v


static func _character_body(include_name: bool) -> VBoxContainer:
	var body := UIKit.column(12)
	if include_name:
		var name_row := UIKit.row(12)
		name_row.add_child(UIKit.label("Name", 20, UIKit.DIM))
		var edit := LineEdit.new()
		edit.text = str(GameState.char_data["name"])
		edit.custom_minimum_size = Vector2(260, 44)
		edit.add_theme_font_size_override("font_size", 20)
		edit.text_changed.connect(func(t: String): GameState.char_data["name"] = t)
		name_row.add_child(edit)
		body.add_child(name_row)

	body.add_child(_color_picker("SKIN", SKIN_TONES, GameState.char_data["skin"],
		func(c: Color): GameState.char_data["skin"] = c))
	body.add_child(_color_picker("HAIR", HAIR_COLORS, GameState.char_data["hair"],
		func(c: Color): GameState.char_data["hair"] = c))
	body.add_child(_color_picker("OUTFIT", OUTFIT_COLORS, GameState.char_data["outfit"],
		func(c: Color): GameState.char_data["outfit"] = c))
	body.add_child(_color_picker("NEON ACCENT", ACCENT_COLORS, GameState.char_data["accent"],
		func(c: Color): GameState.char_data["accent"] = c))

	var styles := UIKit.row(12)
	styles.add_child(UIKit.label("Style", 20, UIKit.DIM))
	for i in range(3):
		var b := UIKit.small_button(["STREET", "PILOT", "NOBLE"][i], 17, UIKit.ACCENT)
		b.pressed.connect(func():
			GameState.char_data["style"] = i
			GameState.notify("Outfit style: " + ["Street", "Pilot", "Noble"][i])
		)
		styles.add_child(b)
	body.add_child(styles)
	return body


static func character_editor(on_close: Callable, on_done := Callable()) -> Control:
	var body := _character_body(true)
	body.add_child(UIKit.hline())
	var save := UIKit.button("SAVE APPEARANCE", 22)
	save.pressed.connect(func():
		GameState.notify("Appearance saved")
		GameState.save_settings()
		if on_done.is_valid():
			on_done.call()
		else:
			on_close.call()
	)
	body.add_child(save)
	return UIKit.overlay("CHARACTER", body, on_close)


static func character_creator(_unused, on_begin: Callable) -> Control:
	var body := _character_body(true)
	body.add_child(UIKit.hline())
	body.add_child(UIKit.wrapped("You wake up in your private mansion in Aoi Heights. Take the garage elevator, fly across the neon megacity and explore the world.", 16))
	var begin := UIKit.button("BEGIN ADVENTURE", 26, UIKit.CYAN)
	begin.pressed.connect(func():
		var setup := {
			"name": GameState.char_data["name"],
			"skin": GameState.char_data["skin"],
			"hair": GameState.char_data["hair"],
			"outfit": GameState.char_data["outfit"],
			"accent": GameState.char_data["accent"],
			"style": GameState.char_data["style"],
		}
		AudioSys.play_sfx("unlock")
		on_begin.call(setup)
	)
	body.add_child(begin)
	return UIKit.overlay("CREATE YOUR CHARACTER", body, func(): pass)


# ---------------------------------------------------------------------------
# World map
# ---------------------------------------------------------------------------
static func world_map(on_close: Callable, on_travel: Callable, player_pos := Vector3(0, 0, 0), show_player := false) -> Control:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(UIKit.dimmer(0.85))

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 28)
	margin.add_theme_constant_override("margin_right", 28)
	margin.add_theme_constant_override("margin_top", 22)
	margin.add_theme_constant_override("margin_bottom", 22)
	root.add_child(margin)

	var outer := UIKit.column(10)
	margin.add_child(outer)

	var header := UIKit.row(12)
	header.add_child(UIKit.heading("WORLD MAP", 32))
	var grow := Control.new()
	grow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(grow)
	var close_btn := UIKit.small_button("CLOSE", 18, UIKit.PINK)
	close_btn.pressed.connect(on_close)
	header.add_child(close_btn)
	outer.add_child(header)

	var canvas := MapCanvas.new()
	canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	outer.add_child(canvas)
	if show_player:
		canvas.set_player(player_pos)
	else:
		canvas.focus_district("central")

	var info := UIKit.label("Tap a marker to inspect it.", 17, UIKit.DIM)
	outer.add_child(info)

	var actions := UIKit.row(10)
	var travel := UIKit.button("SET DESTINATION", 20, UIKit.CYAN)
	travel.disabled = true
	actions.add_child(travel)
	var district_btn := UIKit.button("CENTER CITY", 20, UIKit.ACCENT)
	district_btn.pressed.connect(func():
		canvas.focus_district("central")
		canvas.queue_redraw()
	)
	actions.add_child(district_btn)
	var legend := UIKit.label("Gold = mansions · Cyan = landmarks · Blue = ocean", 15, UIKit.DIM)
	actions.add_child(legend)
	outer.add_child(actions)

	canvas.poi_selected.connect(func(poi: Dictionary):
		var kind: String = poi.get("kind", "")
		info.text = "%s  ·  %s" % [str(poi.get("name", "")), kind.to_upper()]
		travel.disabled = kind == "district"
		travel.text = "FAST TRAVEL" if kind != "mansion" else "TRAVEL TO ESTATE"
	)
	travel.pressed.connect(func():
		var poi := canvas.selected
		if poi.is_empty():
			return
		var pos: Vector3 = poi["pos"]
		on_travel.call(pos, str(poi["name"]))
		on_close.call()
	)
	return root


# ---------------------------------------------------------------------------
# Pause
# ---------------------------------------------------------------------------
static func pause_menu(on_resume: Callable, on_save: Callable, on_quit: Callable,
		on_character := Callable(), on_map := Callable(), on_controls := Callable()) -> Control:
	var body := UIKit.column(10)
	body.add_child(UIKit.label("Purple Galaxy is paused.", 19, UIKit.DIM))
	var resume := UIKit.button("RESUME", 24, UIKit.CYAN)
	resume.pressed.connect(on_resume)
	body.add_child(resume)
	var save := UIKit.button("SAVE GAME", 22)
	save.pressed.connect(func():
		on_save.call()
		on_resume.call()
	)
	body.add_child(save)
	if on_character.is_valid():
		var char_btn := UIKit.button("CHARACTER", 22, UIKit.CYAN)
		char_btn.pressed.connect(on_character)
		body.add_child(char_btn)
	if on_map.is_valid():
		var map_btn := UIKit.button("WORLD MAP", 22, UIKit.CYAN)
		map_btn.pressed.connect(on_map)
		body.add_child(map_btn)
	if on_controls.is_valid():
		var ctrl_btn := UIKit.button("CONTROLS", 22, UIKit.ACCENT)
		ctrl_btn.pressed.connect(on_controls)
		body.add_child(ctrl_btn)
	var settings := UIKit.button("SETTINGS", 22)
	var holder := Control.new()
	body.add_child(settings)
	body.add_child(holder)
	settings.pressed.connect(func():
		holder.add_child(settings_panel(Callable()))
	)
	var quit := UIKit.button("MAIN MENU", 22, UIKit.PINK)
	quit.pressed.connect(func():
		on_resume.call()
		on_quit.call()
	)
	body.add_child(quit)

	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.process_mode = Node.PROCESS_MODE_ALWAYS
	root.add_child(UIKit.dimmer(0.7))
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)
	var panel := UIKit.panel()
	panel.custom_minimum_size = Vector2(420, 0)
	center.add_child(panel)
	var col := UIKit.column(12)
	panel.add_child(col)
	col.add_child(UIKit.heading("PAUSED", 30))
	col.add_child(body)
	return root
