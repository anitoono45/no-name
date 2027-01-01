extends Control
## touch_controls.gd - mobile control layer: dynamic left-thumb stick, right
## side drag-to-look, and a labelled action cluster. Works with touch screens
## and (through input emulation) with the mouse, so it can be tested anywhere.

const UIKit = preload("res://src/ui/ui_kit.gd")
const TouchState = preload("res://src/ui/touch_state.gd")

# Stick
var stick_rest := Vector2.ZERO       # where the idle stick is drawn
var stick_center := Vector2.ZERO     # where the active stick lives
var stick_radius := 92.0
var stick_knob := Vector2.ZERO
var move_index := -1
var move_origin := Vector2.ZERO

# Look
var look_index := -1
var look_used := false
var look_hint := 1.0                 # fades out once the player has looked

# Buttons
var act_btn: Button
var jump_btn: Button
var run_btn: Button
var vehicle_btn: Button
var boost_btn: Button
var up_btn: Button
var down_btn: Button
var view_btn: Button
var buttons: Array = []

var flying := false
var left_handed := false
var _layout_size := Vector2.ZERO


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	left_handed = bool(GameState.setting("left_handed", false))
	_build()
	_layout()
	set_process(true)


func _build() -> void:
	act_btn = _make_button("ACT", UIKit.CYAN, 108)
	act_btn.pressed.connect(func(): TouchState.interact = true)

	jump_btn = _make_button("JUMP", Color(0.55, 0.95, 0.65), 100)
	jump_btn.button_down.connect(func(): TouchState.jump = true)

	run_btn = _make_button("RUN", UIKit.GOLD, 92)
	run_btn.button_down.connect(func(): TouchState.sprint = true)
	run_btn.button_up.connect(func(): TouchState.sprint = false)
	run_btn.button_pressed.connect(func(): TouchState.sprint = false)

	vehicle_btn = _make_button("CAR", UIKit.PINK, 100)
	vehicle_btn.pressed.connect(func(): TouchState.toggle_vehicle = true)

	boost_btn = _make_button("BOOST", UIKit.GOLD, 88)
	boost_btn.button_down.connect(func(): TouchState.boost = true)
	boost_btn.button_up.connect(func(): TouchState.boost = false)

	up_btn = _make_button("▲", UIKit.CYAN, 78)
	up_btn.button_down.connect(func(): TouchState.ascend = 1.0)
	up_btn.button_up.connect(func(): TouchState.ascend = 0.0)

	down_btn = _make_button("▼", UIKit.CYAN, 78)
	down_btn.button_down.connect(func(): TouchState.ascend = -1.0)
	down_btn.button_up.connect(func(): TouchState.ascend = 0.0)

	view_btn = _make_button("VIEW", UIKit.ACCENT, 84)
	view_btn.pressed.connect(func():
		if Hub.vehicle != null and is_instance_valid(Hub.vehicle):
			Hub.vehicle.toggle_cam()
	)

	for b in [act_btn, jump_btn, run_btn, vehicle_btn, boost_btn, up_btn, down_btn, view_btn]:
		b.visible = true
		buttons.append(b)


func _make_button(text: String, accent: Color, diameter: float) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", maxi(17, int(diameter * 0.24)))
	b.add_theme_color_override("font_color", Color(0.93, 0.96, 1.0))
	b.add_theme_color_override("font_pressed_color", Color.WHITE)
	b.add_theme_stylebox_override("normal", UIKit.stylebox(Color(0.09, 0.05, 0.18, 0.55), Color(accent.r, accent.g, accent.b, 0.75), diameter * 0.5, 2))
	b.add_theme_stylebox_override("hover", UIKit.stylebox(Color(0.17, 0.09, 0.3, 0.7), accent, diameter * 0.5, 3))
	b.add_theme_stylebox_override("pressed", UIKit.stylebox(Color(0.32, 0.15, 0.52, 0.85), Color.WHITE, diameter * 0.5, 3))
	b.custom_minimum_size = Vector2(diameter, diameter)
	b.size = Vector2(diameter, diameter)
	b.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(b)
	return b


func _layout() -> void:
	if size.x < 60.0 or size.y < 60.0:
		return
	_layout_size = size
	var w := size.x
	var h := size.y
	var margin := 34.0
	stick_rest = Vector2(178.0 if not left_handed else w - 178.0, h - 168.0)
	if move_index == -1:
		stick_center = stick_rest
		stick_knob = Vector2.ZERO
	var side := -1.0 if not left_handed else 1.0   # -1 = cluster on the right
	var base := Vector2(w - margin, h - margin) if not left_handed else Vector2(margin, h - margin)
	_place(act_btn, base + Vector2(116.0 * side, -116.0))
	_place(jump_btn, base + Vector2(36.0 * side, -212.0))
	_place(run_btn, base + Vector2(-52.0 * side, -70.0))
	_place(vehicle_btn, base + Vector2(36.0 * side, -56.0))
	_place(boost_btn, base + Vector2(120.0 * side, -206.0))
	_place(up_btn, base + Vector2(212.0 * side, -120.0))
	_place(down_btn, base + Vector2(212.0 * side, -36.0))
	_place(view_btn, base + Vector2(-40.0 * side, -160.0))


func _place(b: Button, center: Vector2) -> void:
	if b == null:
		return
	var d: float = b.custom_minimum_size.x
	b.size = Vector2(d, d)
	b.position = center - Vector2(d, d) * 0.5


func _process(delta: float) -> void:
	if left_handed != bool(GameState.setting("left_handed", false)):
		left_handed = bool(GameState.setting("left_handed", false))
		_layout_size = Vector2.ZERO
	if _layout_size != size:
		_layout()
	boost_btn.visible = flying
	up_btn.visible = flying
	down_btn.visible = flying
	view_btn.visible = flying
	if look_used and look_hint > 0.0:
		look_hint = maxf(0.0, look_hint - delta * 1.6)
	queue_redraw()


func _draw() -> void:
	var font := get_theme_default_font()
	# --- movement stick ---------------------------------------------------
	var held := move_index != -1
	var ring := Color(0.55, 0.45, 0.95, 0.75 if held else 0.45)
	var fill := Color(0.09, 0.06, 0.18, 0.5 if held else 0.32)
	draw_circle(stick_center, stick_radius, fill)
	draw_circle(stick_center, stick_radius, ring, false, 3.0)
	draw_circle(stick_center, stick_radius * 0.62, Color(0.5, 0.4, 0.9, 0.22), false, 2.0)
	var knob := stick_center + stick_knob.limit_length(stick_radius * 0.78)
	draw_circle(knob, 38.0, Color(0.32, 0.72, 1.0, 0.55 if held else 0.42))
	draw_circle(knob, 38.0, Color(0.72, 0.95, 1.0, 0.9), false, 2.5)
	draw_circle(knob, 13.0, Color(0.92, 0.98, 1.0, 0.92))
	if font != null:
		draw_string(font, stick_center + Vector2(-26, stick_radius + 30.0), "MOVE",
			HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.75, 0.85, 1.0, 0.75))
	# --- look hint --------------------------------------------------------
	if look_hint > 0.01:
		var w := size.x
		var cx := w * 0.72 if not left_handed else w * 0.28
		var cy := size.y * 0.42
		var col := Color(0.75, 0.9, 1.0, 0.55 * look_hint)
		draw_circle(Vector2(cx, cy), 54.0, Color(0.1, 0.07, 0.2, 0.25 * look_hint))
		draw_circle(Vector2(cx, cy), 54.0, col, false, 2.0)
		draw_line(Vector2(cx - 26, cy), Vector2(cx + 26, cy), col, 3.0)
		draw_line(Vector2(cx, cy - 26), Vector2(cx, cy + 26), col, 3.0)
		if font != null:
			draw_string(font, Vector2(cx - 46, cy + 86), "DRAG TO LOOK",
				HORIZONTAL_ALIGNMENT_LEFT, -1, 17, col)


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var pos: Vector2 = event.position
		if event.pressed:
			var move_zone_left := not left_handed
			var in_move_zone := (pos.x < size.x * 0.45) if move_zone_left else (pos.x > size.x * 0.55)
			if in_move_zone and move_index == -1 and pos.y > size.y * 0.25:
				move_index = event.index
				move_origin = pos
				stick_center = pos
				stick_knob = Vector2.ZERO
			elif look_index == -1:
				look_index = event.index
				look_used = true
		else:
			if event.index == move_index:
				move_index = -1
				stick_knob = Vector2.ZERO
				stick_center = stick_rest
				TouchState.move = Vector2.ZERO
			elif event.index == look_index:
				look_index = -1
	elif event is InputEventScreenDrag:
		if event.index == move_index:
			stick_knob = event.position - move_origin
			var dir := stick_knob / (stick_radius * 0.78)
			TouchState.move = Vector2(dir.x, -dir.y).limit_length(1.0)
			look_used = true
		elif event.index == look_index:
			TouchState.look += event.relative
			look_used = true
