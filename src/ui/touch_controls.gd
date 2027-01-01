extends Control
## touch_controls.gd - on-screen stick, camera drag area and action buttons.

const UIKit = preload("res://src/ui/ui_kit.gd")
const TouchState = preload("res://src/ui/touch_state.gd")

var stick_center := Vector2.ZERO
var stick_radius := 86.0
var stick_knob := Vector2.ZERO
var move_index := -1
var look_index := -1
var action_buttons: Array = []
var flying := false
var jump_button: Button
var interact_button: Button
var vehicle_button: Button
var boost_button: Button
var map_button: Button
var lift_button: Button
var sink_button: Button
var left_handed := false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	left_handed = bool(GameState.setting("left_handed", false))
	_build_buttons()
	stick_center = Vector2(150, size.y - 150)
	set_process(true)


func _build_buttons() -> void:
	var size_min := Vector2(78, 78)
	var right := Control.new()
	right.set_anchors_preset(Control.PRESET_FULL_RECT)
	right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(right)

	interact_button = _make_button("E", Vector2(-190, -170), Vector2(104, 104), UIKit.CYAN)
	interact_button.pressed.connect(func(): TouchState.interact = true)
	jump_button = _make_button("JUMP", Vector2(-190, -290), Vector2(88, 88), UIKit.ACCENT)
	jump_button.button_down.connect(func(): TouchState.jump = true)
	vehicle_button = _make_button("CAR", Vector2(-90, -108), Vector2(88, 88), UIKit.PINK)
	vehicle_button.pressed.connect(func(): TouchState.toggle_vehicle = true)
	boost_button = _make_button("BOOST", Vector2(-90, -206), Vector2(74, 74), UIKit.GOLD)
	boost_button.button_down.connect(func(): TouchState.boost = true; TouchState.sprint = true)
	boost_button.button_up.connect(func(): TouchState.boost = false; TouchState.sprint = false)
	map_button = _make_button("MAP", Vector2(-300, -108), Vector2(72, 72), UIKit.CYAN)
	map_button.pressed.connect(func():
		if Hub.game != null and is_instance_valid(Hub.game):
			Hub.game.toggle_map()
	)
	lift_button = _make_button("▲", Vector2(-300, -206), Vector2(64, 64), UIKit.CYAN)
	lift_button.button_down.connect(func(): TouchState.ascend = 1.0)
	lift_button.button_up.connect(func(): TouchState.ascend = 0.0)
	sink_button = _make_button("▼", Vector2(-300, -140), Vector2(64, 64), UIKit.CYAN)
	sink_button.button_down.connect(func(): TouchState.ascend = -1.0)
	sink_button.button_up.connect(func(): TouchState.ascend = 0.0)
	for b in [interact_button, jump_button, vehicle_button, boost_button, map_button, lift_button, sink_button]:
		right.add_child(b)
		action_buttons.append(b)


func _make_button(text: String, offset: Vector2, size_v: Vector2, accent: Color) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", 20)
	b.custom_minimum_size = size_v
	b.size = size_v
	b.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	b.position = Vector2(size.x + offset.x, size.y + offset.y) if size.x > 0 else offset
	b.anchor_left = 1.0
	b.anchor_top = 1.0
	b.anchor_right = 1.0
	b.anchor_bottom = 1.0
	b.offset_left = offset.x
	b.offset_top = offset.y
	b.offset_right = offset.x + size_v.x
	b.offset_bottom = offset.y + size_v.y
	b.add_theme_stylebox_override("normal", UIKit.stylebox(Color(0.08, 0.05, 0.16, 0.62), Color(accent.r, accent.g, accent.b, 0.6), 40, 2))
	b.add_theme_stylebox_override("hover", UIKit.stylebox(Color(0.16, 0.09, 0.3, 0.8), accent, 40, 2))
	b.add_theme_stylebox_override("pressed", UIKit.stylebox(Color(0.3, 0.14, 0.5, 0.9), Color.WHITE, 40, 2))
	b.add_theme_color_override("font_color", Color(0.92, 0.95, 1.0))
	b.mouse_filter = Control.MOUSE_FILTER_STOP
	return b


func _process(_delta: float) -> void:
	if left_handed != bool(GameState.setting("left_handed", false)):
		left_handed = bool(GameState.setting("left_handed", false))
	stick_center = Vector2(size.x - 150.0 if left_handed else 150.0, size.y - 150.0)
	lift_button.visible = flying
	sink_button.visible = flying
	boost_button.visible = flying
	queue_redraw()


func _draw() -> void:
	var base_col := Color(0.1, 0.07, 0.2, 0.45)
	draw_circle(stick_center, stick_radius, base_col)
	draw_circle(stick_center, stick_radius, Color(0.5, 0.4, 0.9, 0.55), false, 2.0)
	var knob := stick_center + stick_knob.limit_length(stick_radius * 0.78)
	draw_circle(knob, 34.0, Color(0.35, 0.75, 1.0, 0.55))
	draw_circle(knob, 34.0, Color(0.7, 0.95, 1.0, 0.85), false, 2.0)
	draw_circle(knob, 12.0, Color(0.9, 0.98, 1.0, 0.9))


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var pos: Vector2 = event.position
		if event.pressed:
			if pos.distance_to(stick_center) < stick_radius * 1.5 and move_index == -1:
				move_index = event.index
				stick_knob = pos - stick_center
			elif look_index == -1:
				look_index = event.index
		else:
			if event.index == move_index:
				move_index = -1
				stick_knob = Vector2.ZERO
				TouchState.move = Vector2.ZERO
			elif event.index == look_index:
				look_index = -1
	elif event is InputEventScreenDrag:
		if event.index == move_index:
			stick_knob = event.position - stick_center
			var dir := stick_knob / (stick_radius * 0.78)
			TouchState.move = Vector2(dir.x, -dir.y).limit_length(1.0)
		elif event.index == look_index:
			TouchState.look += event.relative
