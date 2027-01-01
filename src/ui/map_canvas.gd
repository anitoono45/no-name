extends Control
## map_canvas.gd - interactive world map rendering (districts, roads, POIs).

const WorldData = preload("res://src/core/world_data.gd")
const UIKit = preload("res://src/ui/ui_kit.gd")

signal poi_selected(poi: Dictionary)

var zoom := 0.115
var origin := Vector2(0, 0)
var selected: Dictionary = {}
var player_pos := Vector3.ZERO
var show_player := false
var hover_index := -1
var pois: Array = []


func _ready() -> void:
	set_process(false)
	custom_minimum_size = Vector2(900, 520)
	clip_contents = true
	_build_pois()
	mouse_filter = Control.MOUSE_FILTER_STOP


func _build_pois() -> void:
	pois.clear()
	for l in WorldData.LANDMARKS:
		pois.append({"id": l["id"], "name": l["name"], "pos": l["pos"], "kind": l["kind"], "icon": l["icon"], "group": "landmark"})
	for m in WorldData.MANSIONS:
		pois.append({"id": m["id"], "name": m["name"], "pos": m["pos"], "kind": "mansion", "icon": "home", "group": "mansion", "price": m["price"]})
	for d in WorldData.DISTRICTS:
		var id: String = d["id"]
		var pos: Vector3 = d["center"]
		if id == "orbital" or id == "underwater":
			continue
		pois.append({"id": "district_" + id, "name": d["name"], "pos": pos, "kind": "district", "icon": "district", "group": "district"})


func world_to_map(p: Vector3) -> Vector2:
	return origin + Vector2(p.x, p.z) * zoom


func map_to_world(p: Vector2) -> Vector2:
	return (p - origin) / zoom


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	draw_rect(rect, Color(0.02, 0.015, 0.06, 1.0))

	# Ocean
	var ocean_y := world_to_map(Vector3(0, 0, 1560)).y
	draw_rect(Rect2(0, ocean_y, size.x, size.y - ocean_y), Color(0.04, 0.1, 0.24, 1.0))

	# Districts
	for d in WorldData.DISTRICTS:
		if d["id"] in ["underwater", "orbital"]:
			continue
		var center: Vector3 = d["center"]
		var sz: Vector2 = d["size"]
		var c := world_to_map(center)
		var half := sz * 0.5 * zoom
		var r := Rect2(c - half, sz * zoom)
		var col: Color = d["color"]
		draw_rect(r, Color(col.r, col.g, col.b, 0.13))
		draw_rect(r, Color(col.r, col.g, col.b, 0.55), false, 2.0)
		var font := ThemeDB.fallback_font
		draw_string(font, r.position + Vector2(6, 20), str(d["name"]).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(col.r, col.g, col.b, 0.85))

	# Roads (main grid)
	var road_col := Color(0.5, 0.45, 0.7, 0.45)
	for i in range(-4, 5):
		var gx := world_to_map(Vector3(i * 200.0, 0, 0)).x
		draw_line(Vector2(gx, 0), Vector2(gx, size.y), road_col, 2.0)
		var gz := world_to_map(Vector3(0, 0, i * 200.0)).y
		draw_line(Vector2(0, gz), Vector2(size.x, gz), road_col, 2.0)
	# Ring highway
	var ring_center := world_to_map(Vector3.ZERO)
	draw_arc(ring_center, 900.0 * zoom, 0, TAU, 64, Color(0.6, 0.5, 0.9, 0.5), 2.0)
	# Bridge to spaceport
	draw_line(world_to_map(Vector3(900, 0, 300)), world_to_map(Vector3(1700, 0, 1600)), Color(0.9, 0.8, 1.0, 0.4), 3.0)

	# Underwater + orbital markers
	var uw := world_to_map(Vector3(0, 0, 1900)) + Vector2(0, 26)
	draw_circle(uw, 12, Color(0.2, 0.8, 0.9, 0.25))
	draw_circle(uw, 12, Color(0.3, 0.95, 1.0, 0.9), false, 2.0)
	var font2 := ThemeDB.fallback_font
	draw_string(font2, uw + Vector2(16, 5), "ABYSS CITY", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.5, 1.0, 1.0, 0.9))
	var orb := Vector2(size.x - 120, 28)
	draw_circle(orb, 12, Color(0.8, 0.75, 1.0, 0.2))
	draw_circle(orb, 12, Color(0.85, 0.8, 1.0, 0.9), false, 2.0)
	draw_string(font2, orb + Vector2(16, 5), "ORBITAL STATION", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.85, 0.8, 1.0, 0.9))

	# POIs
	for i in range(pois.size()):
		var poi: Dictionary = pois[i]
		var p := world_to_map(poi["pos"])
		var kind: String = poi["kind"]
		var col := UIKit.CYAN
		match kind:
			"mansion":
				col = UIKit.GOLD
			"district":
				col = Color(0.6, 0.6, 0.85)
			"spaceport", "launchpad":
				col = Color(0.95, 0.85, 1.0)
			"underwater":
				col = Color(0.35, 1.0, 0.95)
			"park", "beach", "resort":
				col = Color(0.5, 1.0, 0.6)
			"food":
				col = UIKit.PINK
			_:
				col = UIKit.CYAN
		var radius := 9.0 if kind == "district" else 6.5
		if poi.has("id") and selected.get("id", "") == poi["id"]:
			draw_circle(p, radius + 5.0, Color(col.r, col.g, col.b, 0.28))
			draw_circle(p, radius + 5.0, col, false, 2.0)
		draw_circle(p, radius, Color(col.r, col.g, col.b, 0.85))
		draw_circle(p, radius, Color.WHITE, false, 1.2)
		if kind != "district" or zoom > 0.1:
			draw_string(ThemeDB.fallback_font, p + Vector2(11, 4), str(poi["name"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 12,
				Color(0.9, 0.9, 1.0, 0.82))

	# Player marker
	if show_player:
		var pp := world_to_map(player_pos)
		draw_circle(pp, 9, Color(1.0, 0.9, 0.3, 0.3))
		draw_circle(pp, 5, Color(1.0, 0.95, 0.5, 1.0))
		draw_circle(pp, 14.0 + sin(Time.get_ticks_msec() * 0.004) * 3.0, Color(1.0, 0.9, 0.4, 0.35), false, 2.0)

	# Frame
	draw_rect(rect, Color(0.5, 0.35, 0.85, 0.75), false, 2.0)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_select_at(event.position)
	elif event is InputEventScreenTouch and event.pressed:
		_select_at(event.position)
	elif event is InputEventMouseMotion:
		var idx := _index_at(event.position)
		if idx != hover_index:
			hover_index = idx
			queue_redraw()


func _index_at(pos: Vector2) -> int:
	for i in range(pois.size()):
		var p := world_to_map(pois[i]["pos"])
		if p.distance_to(pos) < 16.0:
			return i
	return -1


func _select_at(pos: Vector2) -> void:
	var idx := _index_at(pos)
	if idx >= 0:
		selected = pois[idx]
		poi_selected.emit(selected)
		AudioSys.play_sfx("blip")
		queue_redraw()


func set_player(pos: Vector3) -> void:
	player_pos = pos
	show_player = true
	queue_redraw()


func focus_district(id: String) -> void:
	var d := WorldData.district_by_id(id)
	var center: Vector3 = d["center"]
	origin = size * 0.5 - Vector2(center.x, center.z) * zoom
	queue_redraw()
