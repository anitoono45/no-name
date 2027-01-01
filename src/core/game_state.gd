extends Node
## game_state.gd - persistent player/world state (autoload singleton).

signal credits_changed(value: int)
signal notified(text: String)
signal inventory_changed()
signal settings_changed()
signal vehicle_changed()
signal property_changed()

const SAVE_PATH := "user://purple_galaxy_save.json"
const SAVE_VERSION := 3

var credits := 45000
var char_data := {
	"name": "Akira",
	"skin": Color(0.98, 0.82, 0.74),
	"hair": Color(0.35, 0.18, 0.62),
	"outfit": Color(0.24, 0.2, 0.42),
	"accent": Color(0.45, 0.9, 1.0),
	"style": 0,
}
var vehicles := []
var active_vehicle := 0
var owned_properties := []
var home_id := ""
var mansion_state := {}
var inventory := {}
var visited := []
var stats := {"flights": 0, "distance": 0.0, "play_time": 0.0, "visits": 0}
var world_hour := 18.5
var spawn_point := Vector3(1180, 1.2, -620)
var spawn_marker := "mansion"
var has_save := false
var settings := {
	"quality": 2,
	"music": 0.7,
	"sfx": 0.85,
	"invert_y": false,
	"sensitivity": 1.0,
	"show_fps": false,
	"shadow": true,
	"view_distance": 540.0,
	"left_handed": false,
	"touch_controls": true,
	"weather": true,
}
var pending_load := {}
signal setting_changed(key: String, value: Variant)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	load_settings()
	_detect_save()
	if vehicles.is_empty():
		vehicles.append(_new_vehicle_data("skyrider", Color(0.55, 0.3, 0.95), "Skyrider Mk II"))


func _new_vehicle_data(model: String, color: Color, vname: String) -> Dictionary:
	return {
		"id": "veh_%d" % Time.get_ticks_usec(),
		"model": model,
		"color": color.to_html(false),
		"name": vname,
	}


# ---------------------------------------------------------------------------
# Credits / economy
# ---------------------------------------------------------------------------
func add_credits(amount: int) -> void:
	credits = maxi(0, credits + amount)
	credits_changed.emit(credits)


func can_afford(amount: int) -> bool:
	return credits >= amount


func spend(amount: int) -> bool:
	if credits < amount:
		notify("Not enough credits (need %s)" % Util.money(amount))
		return false
	credits -= amount
	credits_changed.emit(credits)
	return true


func notify(text: String) -> void:
	notified.emit(text)


# ---------------------------------------------------------------------------
# Inventory
# ---------------------------------------------------------------------------
func add_item(item_id: String, count := 1) -> void:
	inventory[item_id] = int(inventory.get(item_id, 0)) + count
	inventory_changed.emit()


func item_count(item_id: String) -> int:
	return int(inventory.get(item_id, 0))


# ---------------------------------------------------------------------------
# Vehicles
# ---------------------------------------------------------------------------
func current_vehicle() -> Dictionary:
	if vehicles.is_empty():
		vehicles.append(_new_vehicle_data("skyrider", Color(0.55, 0.3, 0.95), "Skyrider Mk II"))
	active_vehicle = clampi(active_vehicle, 0, vehicles.size() - 1)
	return vehicles[active_vehicle]


func buy_vehicle(model: String, color: Color, vname: String, price: int) -> bool:
	if not spend(price):
		return false
	vehicles.append(_new_vehicle_data(model, color, vname))
	active_vehicle = vehicles.size() - 1
	vehicle_changed.emit()
	notify("%s added to your garage" % vname)
	return true


func set_vehicle_color(index: int, color: Color) -> void:
	if index >= 0 and index < vehicles.size():
		vehicles[index]["color"] = color.to_html(false)
		vehicle_changed.emit()


func vehicle_color(index: int) -> Color:
	if index >= 0 and index < vehicles.size():
		return Color(vehicles[index].get("color", "8a4cf0"))
	return Color(0.55, 0.3, 0.95)


# ---------------------------------------------------------------------------
# Properties / mansions
# ---------------------------------------------------------------------------
func owns_property(prop_id: String) -> bool:
	return owned_properties.has(prop_id)


func buy_property(prop_id: String, price: int) -> bool:
	if owns_property(prop_id):
		return false
	if not spend(price):
		return false
	owned_properties.append(prop_id)
	if home_id == "":
		home_id = prop_id
	property_changed.emit()
	notify("Property purchased! Access it from the World Map")
	return true


func set_home(prop_id: String) -> void:
	if not owns_property(prop_id):
		return
	home_id = prop_id
	property_changed.emit()
	notify("Home location updated")


func mansion(prop_id: String) -> Dictionary:
	if not mansion_state.has(prop_id):
		mansion_state[prop_id] = {
			"wall": "#f2eef7",
			"floor": "#5a4030",
			"lights": 1.0,
			"furniture": [],
			"curtains": true,
			"music": false,
			"security": true,
			"garage_open": false,
			"pool_lights": false,
			"garden_lights": true,
			"ac": true,
			"tv": false,
		}
	return mansion_state[prop_id]


func set_mansion_value(prop_id: String, key: String, value) -> void:
	var data := mansion(prop_id)
	data[key] = value
	mansion_state[prop_id] = data
	property_changed.emit()


# ---------------------------------------------------------------------------
# Settings
# ---------------------------------------------------------------------------
func set_setting(key: String, value) -> void:
	settings[key] = value
	setting_changed.emit(key, value)
	if key in ["music", "sfx"]:
		AudioSys.apply_settings(settings)
	if key in ["quality", "shadow", "view_distance"]:
		settings_changed.emit()
	save_settings()


func setting(key: String, fallback = null):
	return settings.get(key, fallback)


func load_settings() -> void:
	if not FileAccess.file_exists("user://pg_settings.json"):
		return
	var f := FileAccess.open("user://pg_settings.json", FileAccess.READ)
	if f == null:
		return
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) == TYPE_DICTIONARY:
		for k in parsed.keys():
			settings[k] = parsed[k]


func save_settings() -> void:
	var f := FileAccess.open("user://pg_settings.json", FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(settings, "  "))
	f.close()


# ---------------------------------------------------------------------------
# Save / load game
# ---------------------------------------------------------------------------
func _detect_save() -> void:
	has_save = FileAccess.file_exists(SAVE_PATH)


func save_game(player_pos: Vector3 = Vector3.ZERO, marker := "") -> void:
	var payload := {
		"version": SAVE_VERSION,
		"credits": credits,
		"char": {
			"name": char_data["name"],
			"skin": char_data["skin"].to_html(false),
			"hair": char_data["hair"].to_html(false),
			"outfit": char_data["outfit"].to_html(false),
			"accent": char_data["accent"].to_html(false),
			"style": char_data["style"],
		},
		"vehicles": vehicles,
		"active_vehicle": active_vehicle,
		"owned_properties": owned_properties,
		"home_id": home_id,
		"mansion_state": mansion_state,
		"inventory": inventory,
		"visited": visited,
		"stats": stats,
		"world_hour": world_hour,
		"pos": [player_pos.x, player_pos.y, player_pos.z],
		"marker": marker,
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		notify("Could not write save file")
		return
	f.store_string(JSON.stringify(payload))
	f.close()
	has_save = true


func load_game() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		return false
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return false
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	pending_load = parsed

	credits = int(parsed.get("credits", credits))
	var ch: Dictionary = parsed.get("char", {})
	char_data["name"] = str(ch.get("name", char_data["name"]))
	char_data["skin"] = Color(str(ch.get("skin", "fdfbf7")))
	char_data["hair"] = Color(str(ch.get("hair", "#5a2e9e")))
	char_data["outfit"] = Color(str(ch.get("outfit", "#3d3469")))
	char_data["accent"] = Color(str(ch.get("accent", "#73e6ff")))
	char_data["style"] = int(ch.get("style", 0))
	vehicles = parsed.get("vehicles", vehicles)
	active_vehicle = int(parsed.get("active_vehicle", 0))
	owned_properties = parsed.get("owned_properties", [])
	home_id = str(parsed.get("home_id", ""))
	mansion_state = parsed.get("mansion_state", {})
	inventory = parsed.get("inventory", {})
	visited = parsed.get("visited", [])
	stats = parsed.get("stats", stats)
	world_hour = float(parsed.get("world_hour", world_hour))
	var pos: Array = parsed.get("pos", [1180, 1.2, -620])
	if pos.size() >= 3:
		spawn_point = Vector3(float(pos[0]), float(pos[1]) + 0.2, float(pos[2]))
	spawn_marker = str(parsed.get("marker", ""))
	credits_changed.emit(credits)
	inventory_changed.emit()
	vehicle_changed.emit()
	property_changed.emit()
	return true


func new_game(char_setup := {}) -> void:
	credits = 45000
	if not char_setup.is_empty():
		for k in char_setup.keys():
			char_data[k] = char_setup[k]
	vehicles = [_new_vehicle_data("skyrider", Color(0.55, 0.3, 0.95), "Skyrider Mk II")]
	active_vehicle = 0
	owned_properties = ["sakura"]
	home_id = "sakura"
	mansion_state = {}
	inventory = {"coffee": 1}
	visited = []
	stats = {"flights": 0, "distance": 0.0, "play_time": 0.0, "visits": 0}
	world_hour = 7.4
	spawn_point = Vector3(1250, 1.2, -600)
	spawn_marker = "mansion"
	credits_changed.emit(credits)


func delete_save() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	has_save = false


func mark_visited(district_id: String) -> void:
	if not visited.has(district_id):
		visited.append(district_id)


const Util = preload("res://src/core/util.gd")
