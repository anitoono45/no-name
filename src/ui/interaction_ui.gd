extends RefCounted
## interaction_ui.gd - in-world panels: shops, smart home, garage, property,
## staff, security and transit menus.

const UIKit = preload("res://src/ui/ui_kit.gd")
const WorldData = preload("res://src/core/world_data.gd")
const Util = preload("res://src/core/util.gd")

const WALL_COLORS := ["#f2eef7", "#d9c7ff", "#ffe4f2", "#c9f0ff", "#2a2233", "#f6f1e3"]
const FLOOR_COLORS := ["#5a4030", "#3a3a44", "#8a6a4a", "#d8d4e0", "#28313f"]


static func _scroll(body: Control) -> ScrollContainer:
	var s := ScrollContainer.new()
	s.custom_minimum_size = Vector2(660, 420)
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	s.add_child(body)
	return s


### Shop -------------------------------------------------------------------
static func shop_panel(title: String, on_close: Callable) -> Control:
	var body := UIKit.column(8)
	body.custom_minimum_size = Vector2(620, 0)
	body.add_child(UIKit.label("Wallet: " + Util.money(GameState.credits), 20, UIKit.GOLD))
	body.add_child(UIKit.hline())
	for item in WorldData.SHOP_ITEMS:
		var row := UIKit.row(10)
		var name_label := UIKit.label(str(item["name"]), 19, UIKit.TEXT)
		name_label.custom_minimum_size = Vector2(230, 0)
		row.add_child(name_label)
		var desc := UIKit.label(str(item["desc"]), 15, UIKit.DIM)
		desc.custom_minimum_size = Vector2(200, 0)
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.add_child(desc)
		var price := UIKit.label(Util.money(int(item["price"])), 18, UIKit.CYAN)
		price.custom_minimum_size = Vector2(120, 0)
		row.add_child(price)
		var buy := UIKit.small_button("BUY", 17, UIKit.CYAN)
		buy.custom_minimum_size = Vector2(90, 40)
		var item_id := str(item["id"])
		buy.pressed.connect(func():
			if GameState.spend(int(item["price"])):
				GameState.add_item(item_id)
				if str(item["kind"]) == "furniture" or str(item["kind"]) == "decor":
					var prop_id := GameState.home_id
					if prop_id == "":
						prop_id = "sakura"
					var state := GameState.mansion(prop_id)
					var furn: Array = state.get("furniture", [])
					furn.append(item_id)
					GameState.set_mansion_value(prop_id, "furniture", furn)
					GameState.notify("Delivered to your mansion")
				else:
					GameState.notify("Purchased " + str(item["name"]))
				AudioSys.play_sfx("purchase", -6.0)
			else:
				AudioSys.play_sfx("error", -6.0)
		)
		row.add_child(buy)
		body.add_child(row)
	body.add_child(UIKit.hline())
	body.add_child(UIKit.label("Purchased items are placed in your mansion interiors.", 15, UIKit.DIM))
	return UIKit.overlay(title, _scroll(body), on_close)


### Smart home --------------------------------------------------------------
static func smart_home_panel(prop_id: String, on_close: Callable) -> Control:
	var state := GameState.mansion(prop_id)
	var body := UIKit.column(10)
	var assistant_text := UIKit.label("AURA: Good evening. What would you like me to do?", 17, UIKit.CYAN)
	var rows := UIKit.column(6)

	var lights_row := UIKit.row(10)
	lights_row.add_child(UIKit.label("Main lights", 18, UIKit.DIM))
	var lights_slider := UIKit.slider(float(state.get("lights", 1.0)), 0.0, 1.0, 0.1)
	lights_row.add_child(lights_slider)
	var lights_val := UIKit.label("%d%%" % int(float(state.get("lights", 1.0)) * 100.0), 17, UIKit.CYAN)
	lights_row.add_child(lights_val)
	lights_slider.value_changed.connect(func(v: float):
		lights_val.text = "%d%%" % int(v * 100.0)
		GameState.set_mansion_value(prop_id, "lights", v)
		_apply_lights(v)
	)
	rows.add_child(lights_row)

	for pair in [["curtains", "Curtains"], ["ac", "Air conditioning"], ["music", "Music system"],
			["tv", "Holo television"], ["security", "Security system"], ["garage_open", "Garage doors"],
			["pool_lights", "Pool lighting"], ["garden_lights", "Garden lighting"]]:
		var key := str(pair[0])
		var value := bool(state.get(key, false))
		var row := UIKit.row(10)
		row.add_child(UIKit.label(str(pair[1]), 18, UIKit.DIM))
		var btn := UIKit.small_button("ON" if value else "OFF", 17, UIKit.CYAN if value else UIKit.PINK)
		btn.pressed.connect(func():
			value = not value
			btn.text = "ON" if value else "OFF"
			btn.add_theme_color_override("font_color", UIKit.CYAN if value else UIKit.PINK)
			GameState.set_mansion_value(prop_id, key, value)
			assistant_text.text = "AURA: " + str(pair[1]) + (" enabled." if value else " disabled.")
			AudioSys.play_sfx("blip", -14.0)
			if key == "music":
				if value:
					AudioSys.play_music("mansion")
				else:
					AudioSys.play_music("city")
		)
		row.add_child(btn)
		rows.add_child(row)

	body.add_child(rows)
	body.add_child(UIKit.hline())

	# wall + floor customisation
	body.add_child(UIKit.label("Wall colour", 18, UIKit.DIM))
	var wall_row := UIKit.row(8)
	for hex in WALL_COLORS:
		var col := Color(hex)
		wall_row.add_child(_swatch(col, func():
			GameState.set_mansion_value(prop_id, "wall", hex)
			assistant_text.text = "AURA: Walls repainted."
			GameState.notify("Wall colour updated")
		))
	body.add_child(wall_row)
	body.add_child(UIKit.label("Floor finish", 18, UIKit.DIM))
	var floor_row := UIKit.row(8)
	for hex2 in FLOOR_COLORS:
		var col2 := Color(hex2)
		floor_row.add_child(_swatch(col2, func():
			GameState.set_mansion_value(prop_id, "floor", hex2)
			assistant_text.text = "AURA: Floor finish changed."
		))
	body.add_child(floor_row)

	body.add_child(UIKit.hline())
	var cmd_row := UIKit.row(8)
	var input := LineEdit.new()
	input.placeholder_text = "Tell AURA: lights off / music on / open garage..."
	input.custom_minimum_size = Vector2(420, 44)
	input.add_theme_font_size_override("font_size", 17)
	cmd_row.add_child(input)
	var send := UIKit.small_button("SEND", 17, UIKit.CYAN)
	cmd_row.add_child(send)
	body.add_child(cmd_row)
	body.add_child(assistant_text)

	var handler := func(_text: String):
		var t := input.text.strip_edges().to_lower()
		input.text = ""
		var response := "AURA: I did not understand that command."
		if t.contains("light"):
			var on := not t.contains("off") and not t.contains("dim")
			GameState.set_mansion_value(prop_id, "lights", 1.0 if on else 0.15)
			_apply_lights(1.0 if on else 0.15)
			response = "AURA: " + ("Lights on." if on else "Lights dimmed.")
		elif t.contains("music"):
			var on2 := not t.contains("off") and not t.contains("stop")
			GameState.set_mansion_value(prop_id, "music", on2)
			if on2:
				AudioSys.play_music("mansion")
			response = "AURA: " + ("Playing ambient playlist." if on2 else "Music stopped.")
		elif t.contains("garage"):
			var open := not t.contains("close")
			GameState.set_mansion_value(prop_id, "garage_open", open)
			response = "AURA: Garage doors " + ("opening." if open else "closing.")
		elif t.contains("security") or t.contains("lock"):
			GameState.set_mansion_value(prop_id, "security", true)
			response = "AURA: Security system armed."
		elif t.contains("tv") or t.contains("television"):
			GameState.set_mansion_value(prop_id, "tv", true)
			response = "AURA: Holo television online."
		elif t.contains("pool"):
			GameState.set_mansion_value(prop_id, "pool_lights", true)
			response = "AURA: Pool lighting enabled."
		elif t.contains("curtain"):
			GameState.set_mansion_value(prop_id, "curtains", false)
			response = "AURA: Curtains opened."
		elif t.contains("weather"):
			response = "AURA: The sky is clear with a chance of neon rain."
		elif t.contains("hello") or t.contains("hi"):
			response = "AURA: Hello. Welcome home."
		assistant_text.text = response
		AudioSys.play_sfx("blip", -16.0)
	send.pressed.connect(func(): handler.call(input.text))
	input.text_submitted.connect(handler)

	return UIKit.overlay("SMART HOME  ·  " + _mansion_name(prop_id), body, on_close)


static func _swatch(color: Color, cb: Callable) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(50, 44)
	b.add_theme_stylebox_override("normal", UIKit.stylebox(color, Color(1, 1, 1, 0.4), 8, 2))
	b.add_theme_stylebox_override("hover", UIKit.stylebox(color.lightened(0.2), Color.WHITE, 8, 3))
	b.pressed.connect(func():
		cb.call()
		AudioSys.play_sfx("blip", -14.0)
	)
	return b


static func _apply_lights(value: float) -> void:
	var root = Hub.world
	if root == null or not is_instance_valid(root):
		return
	for node in root.get_children():
		if node.has_meta("lights"):
			for light in node.get_meta("lights"):
				if is_instance_valid(light):
					light.light_energy = 2.4 * clampf(value, 0.0, 1.2)


### Garage ------------------------------------------------------------------
static func garage_panel(on_close: Callable) -> Control:
	var body := UIKit.column(10)
	body.add_child(UIKit.label("Owned vehicles", 20, UIKit.CYAN))
	var list := UIKit.column(6)
	for i in range(GameState.vehicles.size()):
		var v: Dictionary = GameState.vehicles[i]
		var row := UIKit.row(10)
		var spec := WorldData.vehicle_by_id(str(v.get("model", "skyrider")))
		row.add_child(UIKit.label(str(v.get("name", "Flyer")), 19, UIKit.TEXT))
		var info := UIKit.label("Speed %d  ·  Handling %.2f" % [int(float(spec.get("speed", 60.0)) * 3.6), float(spec.get("handling", 1.0))], 15, UIKit.DIM)
		row.add_child(info)
		var sel := UIKit.small_button("ACTIVE" if i == GameState.active_vehicle else "SELECT", 16, UIKit.CYAN)
		var idx := i
		sel.pressed.connect(func():
			GameState.active_vehicle = idx
			GameState.vehicle_changed.emit()
			GameState.notify("Active vehicle: " + str(GameState.vehicles[idx].get("name", "")))
		)
		row.add_child(sel)
		var paint := UIKit.small_button("PAINT", 16, UIKit.PINK)
		paint.pressed.connect(func(): _paint_dialog(idx))
		row.add_child(paint)
		list.add_child(row)
	body.add_child(list)
	body.add_child(UIKit.hline())
	body.add_child(UIKit.label("Dealership", 20, UIKit.GOLD))
	for spec2 in WorldData.VEHICLES:
		if float(spec2["price"]) <= 0.0:
			continue
		var row2 := UIKit.row(10)
		row2.add_child(UIKit.label(str(spec2["name"]), 19, UIKit.TEXT))
		row2.add_child(UIKit.label(str(spec2["desc"]), 15, UIKit.DIM))
		row2.add_child(UIKit.label(Util.money(int(spec2["price"])), 17, UIKit.CYAN))
		var buy := UIKit.small_button("BUY", 16, UIKit.GOLD)
		var spec_id := str(spec2["id"])
		var spec_name := str(spec2["name"])
		var spec_price := int(spec2["price"])
		buy.pressed.connect(func():
			if GameState.buy_vehicle(spec_id, Color(0.55, 0.3, 0.95), spec_name, spec_price):
				AudioSys.play_sfx("purchase")
				GameState.notify("Press F in the city to summon it")
		)
		row2.add_child(buy)
		body.add_child(row2)
	return UIKit.overlay("VEHICLE GARAGE", _scroll(body), on_close)


static func _paint_dialog(index: int) -> void:
	var parent = Hub.hud
	if parent == null:
		return
	var body := UIKit.column(10)
	for hex in ["#8a4cf0", "#4de3ff", "#ff5fa2", "#ffd166", "#7cffb2", "#f2f2f7"]:
		var col := Color(hex)
		var row := UIKit.row(8)
		row.add_child(_swatch(col, func(): pass))
		var btn := UIKit.small_button("APPLY", 16, UIKit.CYAN)
		btn.pressed.connect(func():
			GameState.set_vehicle_color(index, col)
			GameState.notify("Vehicle repainted")
		)
		row.add_child(btn)
		body.add_child(row)
	parent.add_child(UIKit.overlay("PAINT SHOP", body, func(): pass))


### Property -----------------------------------------------------------------
static func property_panel(prop_id: String, on_close: Callable) -> Control:
	var def := WorldData.mansion_by_id(prop_id)
	var body := UIKit.column(10)
	body.add_child(UIKit.heading(str(def.get("name", "Mansion")), 28))
	body.add_child(UIKit.wrapped(str(def.get("desc", "")), 17))
	body.add_child(UIKit.hline())
	body.add_child(UIKit.wrapped("Multi-floor interior: living room, kitchen, dining, guest bath, indoor garden, master bedroom, walk-in wardrobe, cinema, gym, library, office, observatory and a basement garage with security control centre.", 16))
	var owned := GameState.owns_property(prop_id)
	var price := int(def.get("price", 0))
	if owned:
		body.add_child(UIKit.label("You own this estate.", 20, UIKit.CYAN))
		var set_home := UIKit.button("SET AS HOME", 22, UIKit.CYAN)
		set_home.pressed.connect(func():
			GameState.set_home(prop_id)
			GameState.notify("Home set to " + str(def.get("name", "")))
		)
		body.add_child(set_home)
	else:
		body.add_child(UIKit.label("Price: " + Util.money(price), 22, UIKit.GOLD))
		var buy := UIKit.button("PURCHASE ESTATE", 24, UIKit.GOLD)
		buy.pressed.connect(func():
			if GameState.buy_property(prop_id, price):
				AudioSys.play_sfx("unlock")
				on_close.call()
			else:
				AudioSys.play_sfx("error")
		)
		body.add_child(buy)
	return UIKit.overlay("ESTATE AGENT", body, on_close)


### Staff / security --------------------------------------------------------
static func staff_panel(prop_id: String, on_close: Callable) -> Control:
	var body := UIKit.column(8)
	body.add_child(UIKit.wrapped("Your household staff live in the estate and follow their own daily schedules.", 17))
	var staff := [
		["Housekeeper", "Cleans the living room and bedrooms", "07:00 - 15:00"],
		["Chef", "Prepares meals in the kitchen", "09:00 - 21:00"],
		["Security Guard", "Patrols the gate and garden", "20:00 - 06:00"],
		["Gardener", "Maintains the gardens and pool deck", "06:00 - 12:00"],
		["Maintenance Worker", "Inspects the garage and equipment", "10:00 - 18:00"],
	]
	for s in staff:
		var row := UIKit.row(12)
		row.add_child(UIKit.label(str(s[0]), 19, UIKit.TEXT))
		row.add_child(UIKit.label(str(s[1]), 15, UIKit.DIM))
		row.add_child(UIKit.label(str(s[2]), 16, UIKit.CYAN))
		body.add_child(row)
	body.add_child(UIKit.hline())
	body.add_child(UIKit.label("Hire additional staff:", 18, UIKit.DIM))
	for role in ["Housekeeper", "Chef", "Security Guard", "Gardener"]:
		var hire := UIKit.small_button("HIRE " + role.to_upper(), 16, UIKit.ACCENT)
		hire.pressed.connect(func():
			if GameState.spend(1500):
				GameState.notify(role + " hired for your estate")
				AudioSys.play_sfx("purchase")
		)
		body.add_child(hire)
	return UIKit.overlay("STAFF ROSTER", body, on_close)


static func security_panel(prop_id: String, on_close: Callable) -> Control:
	var state := GameState.mansion(prop_id)
	var body := UIKit.column(8)
	body.add_child(UIKit.label("Camera feeds", 20, UIKit.CYAN))
	for i in range(4):
		var row := UIKit.row(10)
		row.add_child(UIKit.label("CAM %02d  ·  %s" % [i + 1, ["Front gate", "Garden", "Garage", "Pool deck"][i]], 17, UIKit.TEXT))
		var status := UIKit.label("ONLINE", 16, UIKit.CYAN)
		row.add_child(status)
		body.add_child(row)
	body.add_child(UIKit.hline())
	var armed := bool(state.get("security", true))
	var btn := UIKit.button("SECURITY: " + ("ARMED" if armed else "DISARMED"), 22, UIKit.CYAN if armed else UIKit.PINK)
	btn.pressed.connect(func():
		armed = not armed
		GameState.set_mansion_value(prop_id, "security", armed)
		btn.text = "SECURITY: " + ("ARMED" if armed else "DISARMED")
		AudioSys.play_sfx("blip")
	)
	body.add_child(btn)
	var gate := UIKit.button("TOGGLE ENTRANCE GATE", 20)
	gate.pressed.connect(func():
		GameState.set_mansion_value(prop_id, "garage_open", not bool(state.get("garage_open", false)))
		GameState.notify("Entrance gate toggled")
	)
	body.add_child(gate)
	return UIKit.overlay("SECURITY CONTROL", body, on_close)


### Info / transit -----------------------------------------------------------
static func info_panel(title: String, text: String, on_close: Callable) -> Control:
	var body := UIKit.column(10)
	body.add_child(UIKit.wrapped(text, 18))
	return UIKit.overlay(title, body, on_close)


static func transit_panel(title: String, options: Array, on_pick: Callable, on_close: Callable) -> Control:
	var body := UIKit.column(10)
	body.add_child(UIKit.wrapped("Select your destination.", 17))
	for opt in options:
		var btn := UIKit.button(str(opt["name"]), 22, UIKit.CYAN)
		var opt_id := str(opt["id"])
		btn.pressed.connect(func():
			on_pick.call(opt_id)
			on_close.call()
		)
		body.add_child(btn)
	return UIKit.overlay(title, body, on_close)


static func _mansion_name(prop_id: String) -> String:
	var def := WorldData.mansion_by_id(prop_id)
	return str(def.get("name", "Mansion"))
