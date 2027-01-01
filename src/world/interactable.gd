extends Area3D
## interactable.gd - world point the player can use (doors, panels, terminals).

var prompt := "Use"
var kind := ""
var data := {}
var radius := 4.0
var label: Label3D


func setup(prompt_text: String, kind_id: String, data_dict: Dictionary, icon_text := "") -> void:
	prompt = prompt_text
	kind = kind_id
	data = data_dict
	collision_layer = 0
	collision_mask = 0
	monitoring = false
	monitorable = false
	var shape := SphereShape3D.new()
	shape.radius = radius
	var cs := CollisionShape3D.new()
	cs.shape = shape
	add_child(cs)
	label = Label3D.new()
	label.text = (icon_text if icon_text != "" else "◆") + " " + prompt_text
	label.font_size = 40
	label.pixel_size = 0.004
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.modulate = Color(0.75, 0.95, 1.0)
	label.outline_size = 14
	label.outline_modulate = Color(0.02, 0.0, 0.08, 0.85)
	label.position = Vector3(0, 2.2, 0)
	add_child(label)
	add_to_group("interactable")


func set_label_visible(v: bool) -> void:
	if label != null:
		label.visible = v
