extends RefCounted
## ui_kit.gd - shared UI styling helpers (anime neon interface).

const BG := Color(0.04, 0.02, 0.1, 0.94)
const PANEL := Color(0.07, 0.04, 0.16, 0.9)
const PANEL_LIGHT := Color(0.12, 0.08, 0.24, 0.92)
const ACCENT := Color(0.72, 0.36, 1.0)
const CYAN := Color(0.4, 0.92, 1.0)
const PINK := Color(1.0, 0.45, 0.78)
const TEXT := Color(0.94, 0.93, 1.0)
const DIM := Color(0.66, 0.64, 0.82)
const GOLD := Color(1.0, 0.82, 0.35)
const DANGER := Color(1.0, 0.4, 0.45)


static func stylebox(bg: Color, border: Color, radius := 10, border_width := 2) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_width)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 12
	sb.content_margin_bottom = 12
	return sb


static func label(text: String, size := 20, color := TEXT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("shadow_offset_x", 1)
	l.add_theme_constant_override("shadow_offset_y", 2)
	return l


static func heading(text: String, size := 34) -> Label:
	var l := label(text, size, TEXT)
	l.add_theme_color_override("font_outline_color", ACCENT)
	l.add_theme_constant_override("outline_size", 6)
	return l


static func wrapped(text: String, size := 18, color := DIM, width := 480) -> Label:
	var l := label(text, size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(width, 0)
	return l


static func button(text: String, size := 24, accent := ACCENT) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", size)
	b.add_theme_color_override("font_color", TEXT)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_pressed_color", accent)
	b.add_theme_color_override("font_disabled_color", Color(0.5, 0.48, 0.6))
	b.add_theme_stylebox_override("normal", stylebox(Color(0.09, 0.05, 0.19, 0.72), Color(accent.r, accent.g, accent.b, 0.45), 8, 2))
	b.add_theme_stylebox_override("hover", stylebox(Color(0.18, 0.09, 0.34, 0.9), accent, 8, 2))
	b.add_theme_stylebox_override("pressed", stylebox(Color(0.3, 0.14, 0.5, 0.95), Color.WHITE, 8, 2))
	b.add_theme_stylebox_override("focus", stylebox(Color(0.16, 0.08, 0.3, 0.5), accent, 8, 2))
	b.add_theme_stylebox_override("disabled", stylebox(Color(0.06, 0.05, 0.1, 0.6), Color(0.3, 0.3, 0.4, 0.4), 8, 1))
	b.custom_minimum_size = Vector2(0, 54)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	return b


static func small_button(text: String, size := 18, accent := CYAN) -> Button:
	var b := button(text, size, accent)
	b.custom_minimum_size = Vector2(0, 44)
	return b


static func panel(bg := PANEL, border := Color(0.45, 0.3, 0.75, 0.85), radius := 16) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", stylebox(bg, border, radius, 2))
	return p


static func column(separation := 10) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", separation)
	return v


static func row(separation := 10) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", separation)
	return h


static func spacer(height := 10) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, height)
	return c


static func hline(color := Color(0.5, 0.35, 0.8, 0.6)) -> ColorRect:
	var r := ColorRect.new()
	r.color = color
	r.custom_minimum_size = Vector2(0, 2)
	return r


static func slider(value: float, min_value: float, max_value: float, step := 0.05) -> HSlider:
	var s := HSlider.new()
	s.min_value = min_value
	s.max_value = max_value
	s.step = step
	s.value = value
	s.custom_minimum_size = Vector2(220, 30)
	return s


static func progress(value: float, width := 220, height := 12, fill := CYAN) -> ProgressBar:
	var p := ProgressBar.new()
	p.min_value = 0
	p.max_value = 1
	p.value = clampf(value, 0, 1)
	p.show_percentage = false
	p.custom_minimum_size = Vector2(width, height)
	var bg := stylebox(Color(0.1, 0.08, 0.16, 0.9), Color(0.4, 0.35, 0.55, 0.6), 6, 1)
	var fg := stylebox(fill, fill.lightened(0.2), 6, 1)
	p.add_theme_stylebox_override("background", bg)
	p.add_theme_stylebox_override("fill", fg)
	return p


static func option_button(options: Array, selected := 0) -> OptionButton:
	var o := OptionButton.new()
	for i in range(options.size()):
		o.add_item(str(options[i]), i)
	o.selected = selected
	o.add_theme_font_size_override("font_size", 20)
	o.custom_minimum_size = Vector2(200, 44)
	return o


static func texture_rect(color: Color, size := Vector2(32, 32), radius := 6) -> Panel:
	var p := Panel.new()
	p.custom_minimum_size = size
	p.add_theme_stylebox_override("panel", stylebox(color, color.lightened(0.3), radius, 2))
	return p


## Full screen dimmer that swallows input.
static func dimmer(alpha := 0.75) -> ColorRect:
	var c := ColorRect.new()
	c.color = Color(0.02, 0.01, 0.05, alpha)
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_STOP
	return c


## Overlay panel centred on screen with a title, body and close button.
static func overlay(title: String, body: Control, on_close: Callable) -> Control:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(dimmer(0.82))

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)

	var panel := panel()
	panel.custom_minimum_size = Vector2(720, 0)
	center.add_child(panel)

	var col := column(14)
	panel.add_child(col)
	var head := row(12)
	head.add_child(heading(title, 30))
	var spacer_node := Control.new()
	spacer_node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(spacer_node)
	var close := small_button("CLOSE", 18, PINK)
	close.pressed.connect(func():
		if on_close.is_valid():
			on_close.call()
		if is_instance_valid(root):
			root.queue_free()
	)
	head.add_child(close)
	col.add_child(head)
	col.add_child(hline())
	col.add_child(body)
	return root
