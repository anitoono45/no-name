extends Node
## boot.gd - application root: input setup, screen switching, fades and toasts.

const Controls = preload("res://src/core/controls.gd")
const TitleScreen = preload("res://src/ui/title_screen.gd")
const GameWorld = preload("res://src/game/game_world.gd")
const UIKit = preload("res://src/ui/ui_kit.gd")
const MenuPanels = preload("res://src/ui/menu_panels.gd")
const MatLib = preload("res://src/core/mat_lib.gd")

static var instance: Node = null

var screen_holder: Node
var overlay: CanvasLayer
var fade: ColorRect
var toasts: VBoxContainer
var fps_label: Label
var current_screen = null
var game = null
var pause_overlay: Control = null
var busy := false


func _ready() -> void:
	instance = self
	Controls.setup()
	Hub.boot = self
	DisplayServer.screen_set_keep_on(true)

	screen_holder = Node.new()
	screen_holder.name = "ScreenHolder"
	add_child(screen_holder)

	overlay = CanvasLayer.new()
	overlay.layer = 90
	add_child(overlay)

	fade = ColorRect.new()
	fade.color = Color(0.02, 0.01, 0.05, 0.0)
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(fade)

	toasts = VBoxContainer.new()
	toasts.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	toasts.position = Vector2(-360, 90)
	toasts.custom_minimum_size = Vector2(340, 0)
	toasts.add_theme_constant_override("separation", 8)
	toasts.alignment = BoxContainer.ALIGNMENT_END
	overlay.add_child(toasts)

	fps_label = UIKit.label("", 16, UIKit.CYAN)
	fps_label.position = Vector2(12, 8)
	overlay.add_child(fps_label)

	GameState.notified.connect(_on_notified)
	GameState.settings_changed.connect(_apply_graphics)

	_apply_graphics()
	show_title()


func _apply_graphics() -> void:
	var quality := int(GameState.setting("quality", 2))
	RenderingServer.directional_shadow_atlas_set_size(2048 if quality >= 2 else 1024, true)
	RenderingServer.set_default_clear_color(Color(0.02, 0.01, 0.06))
	MatLib.quality = quality
	if fps_label:
		fps_label.visible = bool(GameState.setting("show_fps", false))


func _process(_delta: float) -> void:
	if fps_label and fps_label.visible:
		fps_label.text = "%d FPS" % Engine.get_frames_per_second()


func _on_notified(text: String) -> void:
	if toasts == null:
		return
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UIKit.stylebox(Color(0.09, 0.05, 0.2, 0.92), UIKit.CYAN, 8, 1))
	var l := UIKit.label(text, 18, UIKit.TEXT)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(320, 0)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	panel.add_child(l)
	toasts.add_child(panel)
	panel.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(panel, "modulate:a", 1.0, 0.2)
	tw.tween_interval(3.4)
	tw.tween_property(panel, "modulate:a", 0.0, 0.6)
	tw.tween_callback(panel.queue_free)
	while toasts.get_child_count() > 5:
		toasts.get_child(0).queue_free()


func _clear_screen() -> void:
	if current_screen != null and is_instance_valid(current_screen):
		current_screen.queue_free()
	current_screen = null
	game = null
	Hub.clear_world()


func show_title() -> void:
	_clear_screen()
	Hub.in_interior = false
	AudioSys.play_music("title")
	AudioSys.set_ambience("city_night")
	var t := TitleScreen.new()
	t.name = "TitleScreen"
	screen_holder.add_child(t)
	current_screen = t


func start_game(load_existing: bool) -> void:
	if busy:
		return
	busy = true
	await _fade_out(0.55)
	_clear_screen()
	if load_existing:
		GameState.load_game()
	var g := GameWorld.new()
	g.name = "GameWorld"
	screen_holder.add_child(g)
	current_screen = g
	game = g
	await get_tree().process_frame
	await _fade_in(0.8)
	busy = false


func quit_to_title() -> void:
	if busy:
		return
	busy = true
	await _fade_out(0.5)
	if game != null and is_instance_valid(game):
		game.save_and_exit()
	_clear_screen()
	show_title()
	await _fade_in(0.6)
	busy = false


func _fade_out(duration := 0.5) -> void:
	fade.mouse_filter = Control.MOUSE_FILTER_STOP
	var tw := create_tween()
	tw.tween_property(fade, "color:a", 1.0, duration)
	await tw.finished


func _fade_in(duration := 0.6) -> void:
	var tw := create_tween()
	tw.tween_property(fade, "color:a", 0.0, duration)
	await tw.finished
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE


func flash(color := Color(1, 1, 1, 0.75), duration := 0.5) -> void:
	fade.color = color
	var tw := create_tween()
	tw.tween_property(fade, "color:a", 0.0, duration)


func toggle_pause() -> void:
	if game == null or not is_instance_valid(game):
		return
	if pause_overlay != null and is_instance_valid(pause_overlay):
		close_pause()
		return
	var char_cb := Callable()
	var map_cb := Callable()
	if game != null and is_instance_valid(game):
		char_cb = func():
			close_pause()
			if overlay == null:
				return
			var holder := Control.new()
			overlay.add_child(holder)
			holder.add_child(MenuPanels.character_editor(func():
				holder.queue_free()
				if game != null and is_instance_valid(game) and game.player != null:
					game.player.rebuild_character()
			))
		map_cb = func():
			close_pause()
			if game != null and is_instance_valid(game):
				game.toggle_map()
	var ctrl_cb := func():
		close_pause()
		if overlay == null:
			return
		var ctl_holder := Control.new()
		overlay.add_child(ctl_holder)
		ctl_holder.add_child(MenuPanels.controls_panel(func(): ctl_holder.queue_free()))
	pause_overlay = MenuPanels.pause_menu(close_pause, save_game_cb, quit_to_title, char_cb, map_cb, ctrl_cb)
	overlay.add_child(pause_overlay)
	get_tree().paused = true
	Hub.paused = true


func close_pause() -> void:
	if pause_overlay != null and is_instance_valid(pause_overlay):
		pause_overlay.queue_free()
	pause_overlay = null
	get_tree().paused = false
	Hub.paused = false


func save_game_cb() -> void:
	if game != null and is_instance_valid(game):
		game.save_game()
		GameState.notify("Progress saved")


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if pause_overlay != null and is_instance_valid(pause_overlay):
			close_pause()
		elif game != null:
			toggle_pause()
		elif busy:
			return
		else:
			get_tree().quit()
