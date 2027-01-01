extends Control
## minimap.gd - live minimap with roads, POIs, traffic pads and player heading.

const UIKit = preload("res://src/ui/ui_kit.gd")
const WorldData = preload("res://src/core/world_data.gd")

var player = null
var world = null
var yaw := 0.0
var map_range := 260.0
var blink := 0.0


func _ready() -> void:
	custom_minimum_size = Vector2(190, 190)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	blink += delta
	queue_redraw()


func _draw() -> void:
	var center := size * 0.5
	var radius := minf(size.x, size.y) * 0.5 - 2.0
	draw_circle(center, radius, Color(0.03, 0.02, 0.08, 0.82))
	var scale_factor := radius / map_range
	if player != null and is_instance_valid(player):
		var ppos: Vector3 = player.global_position
		# roads
		var road_col := Color(0.5, 0.45, 0.75, 0.5)
		var step := 256.0
		var start_i := int(floor((ppos.x - map_range) / step))
		var end_i := int(ceil((ppos.x + map_range) / step))
		for i in range(start_i, end_i + 1):
			var rel_x := float(i) * step - ppos.x
			draw_line(center + _rot(Vector2(rel_x, -map_range) * scale_factor), center + _rot(Vector2(rel_x, map_range) * scale_factor), road_col, 2.0)
		var start_j := int(floor((ppos.z - map_range) / step))
		var end_j := int(ceil((ppos.z + map_range) / step))
		for j in range(start_j, end_j + 1):
			var rel2 := float(j) * step - ppos.z
			draw_line(center + _rot(Vector2(-map_range, rel2) * scale_factor), center + _rot(Vector2(map_range, rel2) * scale_factor), road_col, 2.0)
		# water
		if ppos.z + map_range > 1500.0:
			var water_top := center + _rot(Vector2(-map_range, 1520.0 - ppos.z) * scale_factor)
			draw_line(water_top, center + _rot(Vector2(map_range, 1520.0 - ppos.z) * scale_factor), Color(0.2, 0.6, 0.9, 0.6), 3.0)
		# POIs
		if world != null and is_instance_valid(world):
			for poi in world.pois:
				var pos: Vector3 = poi["pos"]
				var rel3 := Vector2(pos.x - ppos.x, pos.z - ppos.z)
				if rel3.length() > map_range:
					continue
				var screen := center + _rot(rel3 * scale_factor)
				var col := UIKit.CYAN
				match str(poi.get("kind", "")):
					"elevator":
						col = UIKit.GOLD
					"sub":
						col = Color(0.35, 1.0, 0.95)
					"interior":
						col = UIKit.PINK
					_:
						col = UIKit.CYAN
				draw_circle(screen, 3.2, col)
			for pad in world.pads:
				var pos2: Vector3 = pad["pos"]
				var rel4 := Vector2(pos2.x - ppos.x, pos2.z - ppos.z)
				if rel4.length() > map_range:
					continue
				var sp := center + _rot(rel4 * scale_factor)
				draw_circle(sp, 4.0, Color(0.4, 1.0, 1.0, 0.55), false, 1.4)
		# player arrow
		var fwd := _rot(Vector2(0, -1) * 9.0)
		var left := _rot(Vector2(-6, 6))
		var right := _rot(Vector2(6, 6))
		draw_colored_polygon(PackedVector2Array([center + fwd, center + left, center + right]), Color(1.0, 0.95, 0.55))
	# ring
	draw_circle(center, radius, Color(0.55, 0.4, 0.95, 0.9), false, 2.0)
	draw_circle(center, radius * 0.72 + sin(blink * 2.0) * 1.2, Color(0.4, 0.85, 1.0, 0.12), false, 1.0)
	# north marker
	var north := center + _rot(Vector2(0, -radius + 8.0))
	draw_circle(north, 4.0, Color(1.0, 0.4, 0.5))


func _rot(v: Vector2) -> Vector2:
	# Rotate the map so the player's facing is always up.
	return v.rotated(-yaw)
