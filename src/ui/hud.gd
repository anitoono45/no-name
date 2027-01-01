extends CanvasLayer
## hud.gd - gameplay interface: status, minimap, prompts, touch controls, panels.

const UIKit = preload("res://src/ui/ui_kit.gd")
const Minimap = preload("res://src/ui/minimap.gd")
const TouchControls = preload("res://src/ui/touch_controls.gd")
const MenuPanels = preload("res://src/ui/menu_panels.gd")
const WorldData = preload("res://src/core/world_data.gd")
const Util = preload("res://src/core/util.gd")

var game = null
var world = null
var player = null
var minimap
var touch
var root: Control
var overlay_root: Control
var district_label: Label
var time_label: Label
var weather_label: Label
var credits_label: Label
var prompt_label: Label
var vehicle_box: PanelContainer
var speed_label: Label
var alt_label: Label
var banner: Label
var banner_sub: Label
var banner_timer := 0.0
var refresh_timer := 0.0
var map_open := false
var current_panel: Control = null
var flying := false
var zone_label: Label


func setup(game_node: Node) -> void:
	game = game_node
	layer = 10
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# --- status panel (top left) -----------------------------------------
	var status := UIKit.panel(Color(0.05, 0.03, 0.12, 0.72), Color(0.5, 0.35, 0.85, 0.7), 12)
	status.position = Vector2(16, 14)
	status.custom_minimum_size = Vector2(300, 0)
	root.add_child(status)
	var col := UIKit.column(2)
	status.add_child(col)
	district_label = UIKit.label("Central Megacity", 24, UIKit.TEXT)
	col.add_child(district_label)
	zone_label = UIKit.label("", 14, UIKit.DIM)
	col.add_child(zone_label)
	var row := UIKit.row(14)
	time_label = UIKit.label("08:00", 18, UIKit.CYAN)
	weather_label = UIKit.label("Clear", 18, UIKit.PINK)
	row.add_child(time_label)
	row.add_child(weather_label)
	col.add_child(row)
	credits_label = UIKit.label("Cr 45,000", 18, UIKit.GOLD)
	col.add_child(credits_label)

	# --- minimap (top right) ---------------------------------------------
	minimap = Minimap.new()
	minimap.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	minimap.position = Vector2(-206, 14)
	minimap.size = Vector2(190, 190)
	root.add_child(minimap)

	# --- prompt (bottom centre) ------------------------------------------
	prompt_label = UIKit.label("", 22, UIKit.CYAN)
	prompt_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	prompt_label.position = Vector2(-260, -112)
	prompt_label.custom_minimum_size = Vector2(520, 30)
	prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(prompt_label)

	# --- vehicle instruments ---------------------------------------------
	vehicle_box = UIKit.panel(Color(0.05, 0.03, 0.12, 0.72), Color(0.35, 0.85, 1.0, 0.7), 12)
	vehicle_box.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	vehicle_box.position = Vector2(-150, -170)
	vehicle_box.custom_minimum_size = Vector2(300, 0)
	vehicle_box.visible = false
	root.add_child(vehicle_box)
	var vcol := UIKit.column(2)
	vehicle_box.add_child(vcol)
	speed_label = UIKit.label("0 km/h", 24, UIKit.CYAN)
	alt_label = UIKit.label("ALT 0 m", 16, UIKit.DIM)
	vcol.add_child(speed_label)
	vcol.add_child(alt_label)

	# --- banner -----------------------------------------------------------
	banner = UIKit.label("", 46, Color(1, 0.95, 1))
	banner.set_anchors_preset(Control.PRESET_CENTER_TOP)
	banner.position = Vector2(-360, 130)
	banner.custom_minimum_size = Vector2(720, 50)
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.add_theme_constant_override("outline_size", 10)
	banner.add_theme_color_override("font_outline_color", Color(0.3, 0.1, 0.5))
	banner.modulate.a = 0.0
	root.add_child(banner)
	banner_sub = UIKit.label("", 18, UIKit.CYAN)
	banner_sub.set_anchors_preset(Control.PRESET_CENTER_TOP)
	banner_sub.position = Vector2(-360, 186)
	banner_sub.custom_minimum_size = Vector2(720, 30)
	banner_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner_sub.modulate.a = 0.0
	root.add_child(banner_sub)

	# --- touch controls ---------------------------------------------------
	touch = TouchControls.new()
	touch.visible = bool(GameState.setting("touch_controls", true))
	root.add_child(touch)
	GameState.setting_changed.connect(func(key: String, value):
		if key == "touch_controls" and touch != null:
			touch.visible = bool(value)
	)

	# --- overlay root for panels/map -------------------------------------
	overlay_root = Control.new()
	overlay_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(overlay_root)

	# --- quick action buttons (top right, under the minimap) -------------
	var map_btn := UIKit.small_button("MAP", 18)
	map_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	map_btn.position = Vector2(-206, 214)
	map_btn.custom_minimum_size = Vector2(92, 46)
	map_btn.size = Vector2(92, 46)
	map_btn.pressed.connect(func():
		if game != null and is_instance_valid(game):
			game.toggle_map()
	)
	root.add_child(map_btn)
	var menu_btn := UIKit.small_button("MENU", 18, UIKit.PINK)
	menu_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	menu_btn.position = Vector2(-104, 214)
	menu_btn.custom_minimum_size = Vector2(92, 46)
	menu_btn.size = Vector2(92, 46)
	menu_btn.pressed.connect(func():
		if Hub.boot != null:
			Hub.boot.toggle_pause()
	)
	root.add_child(menu_btn)

	if game != null and game.has_method("get_world"):
		world = game.get_world()
	if game != null and game.has_method("get_player"):
		player = game.get_player()
	minimap.player = player
	minimap.world = world
	if player != null and player.has_signal("prompt_updated"):
		player.prompt_updated.connect(_on_prompt)
	GameState.credits_changed.connect(func(_v: int): _refresh())


func _on_prompt(text: String) -> void:
	if prompt_label == null:
		return
	if text == "":
		prompt_label.text = ""
	else:
		prompt_label.text = "[E] " + text


func show_banner(title: String, subtitle := "") -> void:
	banner.text = title
	banner_sub.text = subtitle
	banner.modulate.a = 1.0
	banner_sub.modulate.a = 1.0
	banner_timer = 3.4


func set_flying(value: bool) -> void:
	flying = value
	if vehicle_box != null:
		vehicle_box.visible = value
	if touch != null:
		touch.flying = value
	if value and prompt_label != null:
		prompt_label.text = "[F] Land and exit vehicle"


func _refresh() -> void:
	if district_label == null:
		return
	credits_label.text = Util.money(GameState.credits)
	time_label.text = Util.clock_string(Hub.time_hour)
	if game != null and is_instance_valid(game) and game.has_method("weather_name"):
		weather_label.text = str(game.weather_name())


func _process(delta: float) -> void:
	if banner_timer > 0.0:
		banner_timer -= delta
		if banner_timer < 1.0:
			banner.modulate.a = maxf(0.0, banner_timer)
			banner_sub.modulate.a = maxf(0.0, banner_timer)
	refresh_timer -= delta
	if refresh_timer <= 0.0:
		refresh_timer = 0.25
		_refresh()
		_update_district()
	if minimap != null and player != null and is_instance_valid(player):
		minimap.player = player
		minimap.world = world
		if flying and Hub.vehicle != null and is_instance_valid(Hub.vehicle):
			minimap.yaw = Hub.vehicle.yaw
			if speed_label != null:
				speed_label.text = "%d km/h" % int(Hub.vehicle.speed_kmh())
				alt_label.text = "ALT %d m  ·  AGL %d m" % [int(Hub.vehicle.global_position.y), int(Hub.vehicle.altitude_agl())]
		else:
			minimap.yaw = player.yaw


func _update_district() -> void:
	if player == null or not is_instance_valid(player):
		return
	var pos: Vector3 = player.global_position
	var district := WorldData.district_at(pos)
	var name := str(district["name"])
	if Hub.in_interior:
		name = "Interior"
	if district_label.text != name:
		district_label.text = name
	if zone_label != null:
		zone_label.text = "%d m altitude  ·  %s" % [int(pos.y), str(district["subtitle"])]


func open_panel(panel: Control) -> void:
	close_panels()
	current_panel = panel
	overlay_root.add_child(panel)
	overlay_root.mouse_filter = Control.MOUSE_FILTER_STOP
	if touch != null:
		touch.visible = false


func close_panels() -> void:
	if current_panel != null and is_instance_valid(current_panel):
		current_panel.queue_free()
	current_panel = null
	if overlay_root != null:
		overlay_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if touch != null:
		touch.visible = true
	map_open = false


func toggle_map() -> void:
	if map_open:
		close_panels()
		return
	var pos := Vector3.ZERO
	if player != null and is_instance_valid(player):
		pos = player.global_position
	var panel: Control = MenuPanels.world_map(close_panels, func(p: Vector3, label: String):
		if game != null and is_instance_valid(game):
			game.fast_travel(p, label)
	, pos, true)
	open_panel(panel)
	map_open = true


func has_panel() -> bool:
	return current_panel != null and is_instance_valid(current_panel)
