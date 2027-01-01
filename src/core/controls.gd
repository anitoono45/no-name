extends RefCounted
## controls.gd - builds the InputMap at runtime so the project needs no
## hand-written input configuration in project.godot.

const KEYS := {
	"move_forward": [KEY_W, KEY_UP],
	"move_back": [KEY_S, KEY_DOWN],
	"move_left": [KEY_A, KEY_LEFT],
	"move_right": [KEY_D, KEY_RIGHT],
	"jump": [KEY_SPACE],
	"sprint": [KEY_SHIFT],
	"interact": [KEY_E],
	"vehicle": [KEY_F],
	"fly_up": [KEY_SPACE],
	"fly_down": [KEY_CTRL],
	"boost": [KEY_SHIFT],
	"camera_toggle": [KEY_C],
	"camera_left": [KEY_Q],
	"camera_right": [KEY_R],
	"map": [KEY_M],
	"pause": [KEY_ESCAPE],
	"inventory": [KEY_I],
	"toggle_lights": [KEY_L],
	"respawn": [KEY_BACKSPACE],
}


static func setup() -> void:
	for action in KEYS.keys():
		if not InputMap.has_action(action):
			InputMap.add_action(action, 0.2)
		for key in KEYS[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = key
			ev.keycode = 0
			if not _has_event(action, ev):
				InputMap.action_add_event(action, ev)


static func _has_event(action: String, ev: InputEvent) -> bool:
	for existing in InputMap.action_get_events(action):
		if existing is InputEventKey and ev is InputEventKey:
			if existing.physical_keycode == ev.physical_keycode:
				return true
	return false
