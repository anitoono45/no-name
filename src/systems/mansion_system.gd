extends RefCounted
## mansion_system.gd - luxury mansions: exterior estates and fully
## customisable interiors (furniture, colours, smart home, garage, staff).

const Batch = preload("res://src/core/batch.gd")
const Geo = preload("res://src/core/geo.gd")
const MatLib = preload("res://src/core/mat_lib.gd")
const Util = preload("res://src/core/util.gd")
const Props = preload("res://src/world/props.gd")
const InteriorTools = preload("res://src/world/interiors.gd")
const Interactable = preload("res://src/world/interactable.gd")
const WorldData = preload("res://src/core/world_data.gd")
const Door = preload("res://src/world/door.gd")

const ORIGIN := Vector3(30000, 0, 0)


# ---------------------------------------------------------------------------
# Exterior estate (built inside the world chunk)
# ---------------------------------------------------------------------------
static func build(world: Node3D, mdef: Dictionary) -> Node3D:
	var root := Node3D.new()
	root.name = "Mansion_" + str(mdef["id"])
	var pos: Vector3 = mdef["pos"]
	var yaw: float = float(mdef.get("yaw", 0.0))
	if pos.y < 120.0:
		pos.y = WorldData.terrain_height(pos.x, pos.z)
	root.position = pos
	root.rotation_degrees.y = yaw
	world.add_child(root)

	var batch = Batch.new()
	var style := str(mdef["style"])
	var facade_key := "facade_lux"
	var glass_key := "glass"
	var accent_key := "neon_amber"
	var floors := 3
	var w := 30.0
	var d := 22.0
	var floor_h := 4.2
	match style:
		"glass":
			glass_key = "glass"
			accent_key = "neon_cyan"
		"smart":
			w = 34.0
			d = 26.0
			floors = 4
			accent_key = "neon_purple"
		"mountain":
			facade_key = "facade_residential"
			accent_key = "neon_amber"
		"waterfront":
			accent_key = "neon_cyan"
			d = 24.0
		"sky":
			floors = 3
			accent_key = "neon_pink"
		"japanese":
			facade_key = "facade_residential"
			accent_key = "neon_pink"

	var base_y := 0.0
	if pos.y > 1.0:
		base_y = 0.0  # sky mansion already positioned

	# platform for the sky mansion
	if style == "sky":
		var deck = batch.geo("metal_dark", MatLib.m("metal_dark"))
		deck.add_cyl(Util.xf(Vector3.ZERO), 34.0, 30.0, 3.0, 20, true)
		deck.add_cyl(Util.xf(Vector3(0, -3, 0)), 26.0, 6.0, 90.0, 16, true)
		batch.add_collider(Vector3(0, 1.5, 0), Vector3(64, 3, 64))
		Props.landing_pad(batch, Vector3(0, 3.2, 26.0), 12.0, "Sky Landing")

	# garden plot
	var grass = batch.geo("grass", MatLib.m("grass"))
	grass.add_plane(Vector3(0, 0.1, 0), Vector2(74, 64), 0.4)
	var path = batch.geo("plaza", MatLib.m("plaza"))
	path.add_plane(Vector3(0, 0.16, 26.0), Vector2(10, 24), 0.3)
	path.add_plane(Vector3(0, 0.16, 0), Vector2(60, 8), 0.3)

	# main building
	var facade = batch.geo(facade_key, MatLib.m(facade_key))
	var glass = batch.geo(glass_key, MatLib.m(glass_key), false)
	var metal = batch.geo("metal", MatLib.m("metal"))
	var neon = batch.geo(accent_key, MatLib.m(accent_key), false)
	var marble = batch.geo("marble", MatLib.m("marble"))

	for f in range(floors):
		var y := float(f) * floor_h
		var shrink := 1.0 - float(f) * 0.08
		facade.add_box(Util.xf(Vector3(0, y + floor_h * 0.5, 0)), Vector3(w * shrink, floor_h - 0.3, d * shrink), 1.0, Vector2(0, y))
		glass.add_box(Util.xf(Vector3(0, y + floor_h * 0.5, d * shrink * 0.5 + 0.1)), Vector3(w * shrink * 0.86, floor_h * 0.62, 0.2))
		metal.add_box(Util.xf(Vector3(0, y + floor_h + 0.1, 0)), Vector3(w * shrink * 1.08, 0.3, d * shrink * 1.08))
		neon.add_box(Util.xf(Vector3(0, y + floor_h + 0.28, 0)), Vector3(w * shrink * 1.06, 0.1, d * shrink * 1.06))
		batch.add_collider(Vector3(0, y + floor_h * 0.5, 0), Vector3(w * shrink, floor_h, d * shrink))

	# roof terrace
	var top := float(floors) * floor_h
	marble.add_box(Util.xf(Vector3(0, top + 0.2, 0)), Vector3(w * 0.78, 0.4, d * 0.78))
	for i in range(3):
		Props.planter(batch, Vector3(-8.0 + float(i) * 8.0, top + 0.4, d * 0.3))
	Props.landing_pad(batch, Vector3(0, top + 2.6, -d * 0.25), 11.0, str(mdef["name"]) + " Pad")
	Props.antenna(batch, Vector3(w * 0.3, top + 0.4, d * 0.3), 10.0)

	# entrance porch + automatic doors
	marble.add_box(Util.xf(Vector3(0, 3.0, d * 0.5 + 3.0)), Vector3(12.0, 0.4, 7.0))
	for sx in [-1.0, 1.0]:
		marble.add_cyl(Util.xf(Vector3(sx * 4.5, 0, d * 0.5 + 5.5)), 0.4, 0.4, 3.0, 8, true)
	var door_node = Door.new()
	door_node.position = Vector3(0, 1.8, d * 0.5 + 0.3)
	root.add_child(door_node)
	door_node.build(4.6, 3.6)

	# garage door (animated look) + driveway
	var garage = batch.geo("metal_dark", MatLib.m("metal_dark"))
	garage.add_box(Util.xf(Vector3(-w * 0.32, 2.2, d * 0.5 + 0.4)), Vector3(8.0, 4.4, 0.6))
	neon.add_box(Util.xf(Vector3(-w * 0.32, 4.5, d * 0.5 + 0.5)), Vector3(8.4, 0.2, 0.7))

	# swimming pool
	var pool_deck = batch.geo("pool_tile", MatLib.m("pool_tile"))
	pool_deck.add_plane(Vector3(18, 0.18, 10), Vector2(26, 18), 0.3)
	var pool_water = batch.geo("pool", MatLib.m("pool"), false)
	pool_water.add_plane(Vector3(18, 0.24, 10), Vector2(20, 12), 0.3)
	for i in range(4):
		Props.umbrella(batch, Vector3(8.0 + float(i) * 7.0, 0.2, 20.0))

	# garden trees, hedge, gate
	for i in range(8):
		Props.tree(batch, Vector3(-30.0 + float(i) * 8.5, 0.2, 26.0), 1.1, "sakura" if style == "japanese" else "green")
	var hedge = batch.geo("plant", MatLib.m("plant"))
	hedge.add_box(Util.xf(Vector3(0, 0.9, 31.0)), Vector3(70.0, 1.8, 1.4))
	hedge.add_box(Util.xf(Vector3(0, 0.9, -31.0)), Vector3(70.0, 1.8, 1.4))
	hedge.add_box(Util.xf(Vector3(-35.0, 0.9, 0)), Vector3(1.4, 1.8, 62.0))
	hedge.add_box(Util.xf(Vector3(35.0, 0.9, 0)), Vector3(1.4, 1.8, 62.0))
	# gate
	metal.add_box(Util.xf(Vector3(-6.0, 2.4, 30.0)), Vector3(2.0, 4.8, 2.0))
	metal.add_box(Util.xf(Vector3(6.0, 2.4, 30.0)), Vector3(2.0, 4.8, 2.0))
	neon.add_box(Util.xf(Vector3(0, 5.0, 30.0)), Vector3(14.0, 0.3, 0.6))
	var gate_door = Door.new()
	gate_door.position = Vector3(0, 2.2, 30.0)
	root.add_child(gate_door)
	gate_door.build(9.0, 4.2)

	# garden lights
	for i in range(5):
		Props.streetlight(batch, Vector3(-24.0 + float(i) * 12.0, 0.2, 24.0), 0.0, accent_key)

	# cameras and security posts
	for i in range(3):
		var cam_pos := Vector3(-w * 0.5 + float(i) * w * 0.5, 4.6, d * 0.5 + 0.5)
		metal.add_box(Util.xf(cam_pos), Vector3(0.4, 0.4, 0.8))
		neon.add_box(Util.xf(cam_pos + Vector3(0, 0.3, 0.3)), Vector3(0.2, 0.16, 0.2))

	batch.flush(root)
	batch.build_collision(root)

	var owned := GameState.owns_property(str(mdef["id"]))
	var entry = Interactable.new()
	entry.position = Vector3(0, 1.2, d * 0.5 + 5.0)
	entry.setup("Enter Home" if owned else "View Estate", "mansion_door", {"id": str(mdef["id"]), "name": str(mdef["name"])}, "⌂")
	root.add_child(entry)

	var sign = Interactable.new()
	sign.position = Vector3(0, 1.2, 32.0)
	if owned:
		sign.setup(str(mdef["name"]) + " - Your Home", "mansion_info", {"id": str(mdef["id"])}, "★")
	else:
		sign.setup("For Sale: " + str(mdef["name"]), "mansion_buy", {"id": str(mdef["id"])}, "$")
	root.add_child(sign)
	return root


# ---------------------------------------------------------------------------
# Interior (built in the interior zone when the player enters)
# ---------------------------------------------------------------------------
static func build_interior(prop_id: String) -> Node3D:
	var def := WorldData.mansion_by_id(prop_id)
	if def.is_empty():
		def = WorldData.MANSIONS[0]
	var state := GameState.mansion(prop_id)
	var root := Node3D.new()
	root.name = "MansionInterior_" + prop_id
	root.position = ORIGIN
	var batch = Batch.new()

	var wall_key := "wall_white"
	var floor_key := "floor_wood"
	var furniture: Array = state.get("furniture", [])
	var lights_on := float(state.get("lights", 1.0)) > 0.35

	var floor_h := 4.4
	var w := 34.0
	var d := 26.0

	# ---- ground floor -----------------------------------------------------
	InteriorTools._shell(batch, Vector3(0, 0, 0), Vector3(w, floor_h, d), floor_key, wall_key, 0, 6.0, 3.8)
	InteriorTools._window_wall(batch, Vector3(-w * 0.5, 0, -d * 0.5), Vector3(w * 0.5, 0, -d * 0.5), floor_h - 0.6)
	InteriorTools._window_wall(batch, Vector3(w * 0.5, 0, -d * 0.5), Vector3(w * 0.5, 0, d * 0.5), floor_h - 0.6)
	# living room
	InteriorTools._prop(batch, "sofa", Vector3(-8, 0.3, 2), 0.0)
	InteriorTools._prop(batch, "table", Vector3(-8, 0.3, 6.0))
	InteriorTools._prop(batch, "tv", Vector3(-8, 0.3, -8.0), 180.0)
	InteriorTools._prop(batch, "plant", Vector3(-14, 0.3, 2))
	InteriorTools._prop(batch, "tree_indoor", Vector3(14, 0.3, 2))
	# kitchen + dining
	InteriorTools._prop(batch, "kitchen", Vector3(6, 0.3, -10.0), 0.0, 1.1)
	InteriorTools._prop(batch, "counter", Vector3(12, 0.3, -4.0), 90.0, 0.7)
	for i in range(4):
		InteriorTools._prop(batch, "chair", Vector3(2.0 + float(i) * 3.0, 0.3, 2.0), 0.0)
	InteriorTools._prop(batch, "table", Vector3(6.0, 0.3, 2.0), 0.0, 1.2)
	# reception + guest bath
	InteriorTools._prop(batch, "counter", Vector3(-w * 0.5 + 6.0, 0.3, 8.0), 90.0, 0.8)
	InteriorTools._prop(batch, "bath", Vector3(w * 0.5 - 4.0, 0.3, 8.0), 180.0)
	InteriorTools._wall(batch, Vector3(w * 0.5 - 8.0, 0, 4.0), Vector3(w * 0.5, 0, 4.0), floor_h, 0.24, wall_key)
	# indoor garden
	InteriorTools._prop(batch, "tree_indoor", Vector3(0, 0.3, 8.0))
	InteriorTools._prop(batch, "plant", Vector3(2.6, 0.3, 8.0))

	# ---- first floor ------------------------------------------------------
	var y1 := floor_h
	InteriorTools._floor_slab(batch, Vector3(0, y1, 0), Vector3(w, 0.4, d), "floor_wood")
	InteriorTools._ceiling(batch, Vector3(0, y1, 0), Vector3(w, floor_h, d))
	InteriorTools._window_wall(batch, Vector3(-w * 0.5, y1, -d * 0.5), Vector3(w * 0.5, y1, -d * 0.5), floor_h - 0.6)
	# master bedroom
	InteriorTools._wall(batch, Vector3(-4.0, y1, -d * 0.5), Vector3(-4.0, y1, 4.0), floor_h, 0.24, wall_key)
	InteriorTools._prop(batch, "bed", Vector3(-12.0, y1 + 0.3, -6.0))
	InteriorTools._prop(batch, "lamp", Vector3(-15.0, y1 + 0.3, -8.0))
	InteriorTools._prop(batch, "shelf", Vector3(-16.0, y1 + 0.3, 0.0), 90.0, 0.8)
	# second bedroom
	InteriorTools._prop(batch, "bed", Vector3(6.0, y1 + 0.3, -8.0))
	InteriorTools._prop(batch, "bath", Vector3(14.0, y1 + 0.3, -8.0))
	# relaxation room / balcony
	InteriorTools._prop(batch, "sofa", Vector3(6.0, y1 + 0.3, 6.0), 180.0)
	InteriorTools._prop(batch, "plant", Vector3(-2.0, y1 + 0.3, 10.0))
	batch.geo("marble", MatLib.m("marble")).add_box(Util.xf(Vector3(0, y1 + 0.1, d * 0.5 + 3.0)), Vector3(14.0, 0.4, 6.0))
	batch.add_collider(Vector3(0, y1 + 0.1, d * 0.5 + 3.0), Vector3(14.0, 0.4, 6.0))
	InteriorTools._prop(batch, "bench_seat", Vector3(0, y1 + 0.4, d * 0.5 + 4.0))
	# stairs and elevator
	InteriorTools._stairs(batch, Vector3(-w * 0.5 + 6.0, 0.3, 6.0), Vector3(-w * 0.5 + 6.0, y1, -4.0), 2.6, 14)

	# ---- second floor: cinema, gym, library, office, observatory ---------
	var y2 := floor_h * 2.0
	InteriorTools._floor_slab(batch, Vector3(0, y2, 0), Vector3(w, 0.4, d), "floor_carpet")
	InteriorTools._ceiling(batch, Vector3(0, y2, 0), Vector3(w, floor_h, d))
	InteriorTools._window_wall(batch, Vector3(-w * 0.5, y2, -d * 0.5), Vector3(w * 0.5, y2, -d * 0.5), floor_h - 0.6)
	# cinema
	for i in range(4):
		for j in range(2):
			InteriorTools._prop(batch, "cinema_seat", Vector3(-12.0 + float(j) * 2.2, y2 + 0.3 + float(i) * 0.4, -10.0 + float(i) * 2.4))
	InteriorTools._prop(batch, "screen", Vector3(-11.0, y2 + 0.6, -13.0))
	# gym
	InteriorTools._prop(batch, "machine", Vector3(10.0, y2 + 0.3, -8.0), 0.0, 0.7)
	InteriorTools._prop(batch, "machine", Vector3(14.0, y2 + 0.3, -2.0), 90.0, 0.7)
	# library + office
	InteriorTools._prop(batch, "shelf", Vector3(-6.0, y2 + 0.3, 6.0), 180.0)
	InteriorTools._prop(batch, "shelf", Vector3(-2.0, y2 + 0.3, 6.0), 180.0)
	InteriorTools._prop(batch, "desk", Vector3(8.0, y2 + 0.3, 6.0), 180.0)
	InteriorTools._prop(batch, "screen", Vector3(8.0, y2 + 0.3, 9.0), 180.0)
	# observatory skylight
	batch.geo("glass_dome", MatLib.m("glass_dome"), false).add_sphere(
		Util.xf(Vector3(0, y2 + floor_h, 0), 0.0, Vector3(1.0, 0.5, 1.0)), 7.0, 14, 8)
	InteriorTools._stairs(batch, Vector3(-w * 0.5 + 6.0, y1 + 0.3, 6.0), Vector3(-w * 0.5 + 6.0, y2, -4.0), 2.6, 14)

	# ---- basement garage -------------------------------------------------
	var yb := -4.4
	InteriorTools._floor_slab(batch, Vector3(0, yb, 0), Vector3(w + 8.0, 0.5, d + 6.0), "concrete_dark")
	InteriorTools._ceiling(batch, Vector3(0, yb, 0), Vector3(w + 8.0, 4.4, d + 6.0), "concrete_dark")
	for sx in [-1.0, 1.0]:
		InteriorTools._wall(batch, Vector3(sx * (w + 8.0) * 0.5, yb, -(d + 6.0) * 0.5),
			Vector3(sx * (w + 8.0) * 0.5, yb, (d + 6.0) * 0.5), 4.4, 0.3, "concrete_dark")
	InteriorTools._wall(batch, Vector3(-(w + 8.0) * 0.5, yb, -(d + 6.0) * 0.5),
		Vector3((w + 8.0) * 0.5, yb, -(d + 6.0) * 0.5), 4.4, 0.3, "concrete_dark")
	# vehicle display pads
	var vehicles: Array = GameState.vehicles
	for i in range(mini(vehicles.size() + 1, 4)):
		var pad_x := -14.0 + float(i) * 10.0
		batch.geo("neon_cyan", MatLib.m("neon_cyan"), false).add_ring(
			Vector3(pad_x, yb + 0.06, 4.0), 3.6, 4.2, 20)
		if i < vehicles.size():
			var col := Color(str(vehicles[i].get("color", "8a4cf0")))
			_garage_car(batch, Vector3(pad_x, yb + 0.1, 4.0), col)
	# storage + security room
	InteriorTools._prop(batch, "server_rack", Vector3(12.0, yb + 0.3, -8.0))
	InteriorTools._prop(batch, "server_rack", Vector3(15.0, yb + 0.3, -8.0))
	InteriorTools._prop(batch, "shelf", Vector3(-12.0, yb + 0.3, -8.0), 180.0)
	InteriorTools._prop(batch, "machine", Vector3(4.0, yb + 0.3, -8.0), 180.0, 0.7)

	# elevator connecting every floor
	InteriorTools._elevator(root, Vector3(w * 0.5 - 4.0, yb, 8.0),
		[yb, yb + 4.4, yb + 4.4 + floor_h, yb + 4.4 + floor_h * 2.0], 0.0)

	# ---- interactive systems --------------------------------------------
	var panel_pos := Vector3(-w * 0.5 + 2.0, 0.0, 10.0)
	InteriorTools._prop(batch, "screen", Vector3(-w * 0.5 + 2.5, 0.6, 10.0), 90.0)
	var panel = Interactable.new()
	panel.position = panel_pos + Vector3(1.2, 1.0, 0)
	panel.setup("Smart Home Panel", "smart_home", {"id": prop_id}, "⌂")
	root.add_child(panel)

	var garage_panel = Interactable.new()
	garage_panel.position = Vector3(-6.0, yb + 1.2, 10.0)
	garage_panel.setup("Vehicle Garage Station", "garage", {"id": prop_id}, "◈")
	root.add_child(garage_panel)

	var staff_panel = Interactable.new()
	staff_panel.position = Vector3(0.0, 0.0, 0.0) + Vector3(0, 1.2, 6.0)
	staff_panel.setup("Staff Roster", "staff", {"id": prop_id}, "☺")
	root.add_child(staff_panel)

	var lpanel = Interactable.new()
	lpanel.position = Vector3(6.0, yb + 1.2, -6.0)
	lpanel.setup("Security Control Centre", "security", {"id": prop_id}, "◉")
	root.add_child(lpanel)

	var exit_node = Interactable.new()
	exit_node.position = Vector3(0, 1.0, d * 0.5 + 2.0)
	exit_node.setup("Exit to Garden", "exit_interior", {"spawn": "mansion"}, "↩")
	root.add_child(exit_node)

	# lights (toggled by the smart home system)
	var light_nodes: Array = []
	var light_spots := [
		Vector3(0, 3.6, 0), Vector3(-8, y1 + 3.6, 0), Vector3(8, y1 + 3.6, 0),
		Vector3(0, y2 + 3.6, 0), Vector3(0, yb + 3.6, 0),
	]
	for spot in light_spots:
		var light := OmniLight3D.new()
		light.position = spot
		light.light_color = Color(1.0, 0.92, 0.82)
		light.light_energy = 2.2 if lights_on else 0.0
		light.omni_range = 18.0
		light.shadow_enabled = false
		root.add_child(light)
		light_nodes.append(light)
	root.set_meta("lights", light_nodes)

	# staff NPC stations
	for role in ["housekeeper", "chef", "guard", "gardener", "maintenance"]:
		var station := Node3D.new()
		match role:
			"chef":
				station.position = Vector3(6.0, 0.3, -8.0)
			"housekeeper":
				station.position = Vector3(-6.0, 0.3, 4.0)
			"guard":
				station.position = Vector3(w * 0.5 - 6.0, 0.3, 8.0)
			"gardener":
				station.position = Vector3(-2.0, 0.4, d * 0.5 + 3.0)
			_:
				station.position = Vector3(10.0, yb + 0.4, -8.0)
		station.add_to_group("npc_station")
		station.set_meta("role", role)
		station.set_meta("mansion", prop_id)
		root.add_child(station)

	# purchased furniture from the shop
	for item_id in furniture:
		var item := WorldData.item_by_id(str(item_id))
		if item.is_empty():
			continue
		var spot2 := Vector3(-12.0 + float(furniture.find(item_id) % 5) * 6.0, 0.3, -4.0 + float(int(furniture.find(item_id) / 5)) * 5.0)
		match str(item.get("kind", "")):
			"furniture":
				InteriorTools._prop(batch, "sofa" if item_id == "sofa" else "machine", spot2)
			"decor":
				InteriorTools._prop(batch, "plant", spot2)

	batch.flush(root)
	batch.build_collision(root)
	root.set_meta("spawn", ORIGIN + Vector3(0, 0.4, d * 0.5 - 4.0))
	root.set_meta("kind", "mansion")
	root.set_meta("property", prop_id)
	return root


static func _garage_car(batch, pos: Vector3, color: Color) -> void:
	var mat := MatLib.colored("metal", color)
	var g = batch.geo("garage_car_" + color.to_html(false), mat)
	g.add_box(Util.xf(pos + Vector3(0, 0.7, 0)), Vector3(2.6, 0.8, 5.4))
	g.add_box(Util.xf(pos + Vector3(0, 1.35, 0.4)), Vector3(2.0, 0.7, 2.6))
	g.add_box(Util.xf(pos + Vector3(0, 1.05, -3.1)), Vector3(1.4, 0.22, 1.2))
	var glass = batch.geo("vehicle_glass", MatLib.m("vehicle_glass"), false)
	glass.add_box(Util.xf(pos + Vector3(0, 1.5, 0.4)), Vector3(2.05, 0.5, 2.2))
	var glow = batch.geo("neon_cyan", MatLib.m("neon_cyan"), false)
	glow.add_box(Util.xf(pos + Vector3(0, 0.55, 2.72)), Vector3(2.2, 0.14, 0.1))
	glow.add_box(Util.xf(pos + Vector3(0.8, 0.5, -2.0)), Vector3(0.14, 0.14, 1.2))
	glow.add_box(Util.xf(pos + Vector3(-0.8, 0.5, -2.0)), Vector3(0.14, 0.14, 1.2))
