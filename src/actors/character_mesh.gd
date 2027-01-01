extends RefCounted
## character_mesh.gd - procedural anime-styled character with animated limbs.

const MatLib = preload("res://src/core/mat_lib.gd")
const Geo = preload("res://src/core/geo.gd")
const Util = preload("res://src/core/util.gd")


static func _mat(color: Color, rough := 0.6, metal := 0.05) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	m.metallic = metal
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


static func build(parent: Node3D, data: Dictionary) -> Dictionary:
	var skin: Color = data.get("skin", Color(0.98, 0.85, 0.76))
	var hair: Color = data.get("hair", Color(0.35, 0.18, 0.62))
	var outfit: Color = data.get("outfit", Color(0.24, 0.2, 0.42))
	var accent: Color = data.get("accent", Color(0.45, 0.9, 1.0))
	var style := int(data.get("style", 0))

	var skin_mat := _mat(skin, 0.62)
	var hair_mat := _mat(hair, 0.42, 0.1)
	var cloth_mat := _mat(outfit, 0.75)
	var accent_mat := MatLib._neon(accent, 2.2)
	var boot_mat := _mat(outfit.darkened(0.35), 0.6, 0.2)

	var root := Node3D.new()
	root.name = "Character"
	parent.add_child(root)

	# torso
	var torso := MeshInstance3D.new()
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.24
	capsule.height = 0.72
	torso.mesh = capsule
	torso.material_override = cloth_mat
	torso.position = Vector3(0, 1.16, 0)
	torso.scale = Vector3(1.0, 1.0, 0.72)
	root.add_child(torso)

	# chest neon accent
	var strip := MeshInstance3D.new()
	var strip_mesh := BoxMesh.new()
	strip_mesh.size = Vector3(0.10, 0.42, 0.04)
	strip.mesh = strip_mesh
	strip.material_override = accent_mat
	strip.position = Vector3(0.0, 1.2, 0.19)
	root.add_child(strip)

	# hips
	var hips := MeshInstance3D.new()
	var hips_mesh := CylinderMesh.new()
	hips_mesh.top_radius = 0.22
	hips_mesh.bottom_radius = 0.2
	hips_mesh.height = 0.24
	hips.mesh = hips_mesh
	hips.material_override = cloth_mat
	hips.position = Vector3(0, 0.86, 0)
	root.add_child(hips)

	# head + hair
	var head_pivot := Node3D.new()
	head_pivot.position = Vector3(0, 1.52, 0)
	root.add_child(head_pivot)
	var head := MeshInstance3D.new()
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.19
	head_mesh.height = 0.42
	head.mesh = head_mesh
	head.material_override = skin_mat
	head_pivot.add_child(head)
	var hair_mesh := MeshInstance3D.new()
	var hs := SphereMesh.new()
	hs.radius = 0.205
	hs.height = 0.44
	hair_mesh.mesh = hs
	hair_mesh.material_override = hair_mat
	hair_mesh.position = Vector3(0, 0.035, -0.01)
	hair_mesh.scale = Vector3(1.0, 0.95, 1.05)
	head_pivot.add_child(hair_mesh)
	# anime hair spikes
	for i in range(3):
		var spike := MeshInstance3D.new()
		var sm := CylinderMesh.new()
		sm.top_radius = 0.0
		sm.bottom_radius = 0.07
		sm.height = 0.26
		spike.mesh = sm
		spike.material_override = hair_mat
		spike.position = Vector3(-0.1 + float(i) * 0.1, 0.18, 0.08 - float(i) * 0.03)
		spike.rotation_degrees = Vector3(-24.0, 0.0, -18.0 + float(i) * 18.0)
		head_pivot.add_child(spike)
	# visor / eye glow for style 1+
	if style >= 1:
		var visor := MeshInstance3D.new()
		var vm := BoxMesh.new()
		vm.size = Vector3(0.26, 0.06, 0.03)
		visor.mesh = vm
		visor.material_override = MatLib._neon(accent, 3.0)
		visor.position = Vector3(0, 0.02, 0.17)
		head_pivot.add_child(visor)

	# limbs
	var arm_l := _limb(root, Vector3(-0.3, 1.4, 0), 0.09, 0.62, cloth_mat, skin_mat, boot_mat, -18.0)
	var arm_r := _limb(root, Vector3(0.3, 1.4, 0), 0.09, 0.62, cloth_mat, skin_mat, boot_mat, 18.0)
	var leg_l := _limb(root, Vector3(-0.13, 0.82, 0), 0.11, 0.78, _mat(outfit.darkened(0.15), 0.9), skin_mat, boot_mat, 0.0)
	var leg_r := _limb(root, Vector3(0.13, 0.82, 0), 0.11, 0.78, _mat(outfit.darkened(0.15), 0.9), skin_mat, boot_mat, 0.0)

	# back / style extras
	if style == 2:
		var cape := MeshInstance3D.new()
		var cm := BoxMesh.new()
		cm.size = Vector3(0.46, 0.8, 0.05)
		cape.mesh = cm
		cape.material_override = _mat(outfit.lightened(0.15), 0.85)
		cape.position = Vector3(0, 1.05, -0.2)
		root.add_child(cape)
	elif style == 1:
		var pack := MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = Vector3(0.34, 0.4, 0.16)
		pack.mesh = pm
		pack.material_override = _mat(Color(0.2, 0.22, 0.28), 0.5, 0.6)
		pack.position = Vector3(0, 1.2, -0.24)
		root.add_child(pack)
		var pglow := MeshInstance3D.new()
		var pm2 := BoxMesh.new()
		pm2.size = Vector3(0.06, 0.3, 0.04)
		pglow.mesh = pm2
		pglow.material_override = accent_mat
		pglow.position = Vector3(0.1, 1.2, -0.32)
		root.add_child(pglow)

	var contact_shadow := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 0.42
	disc.bottom_radius = 0.42
	disc.height = 0.02
	contact_shadow.mesh = disc
	var shadow_mat := StandardMaterial3D.new()
	shadow_mat.albedo_color = Color(0.02, 0.01, 0.05, 0.35)
	shadow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shadow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	contact_shadow.material_override = shadow_mat
	contact_shadow.position = Vector3(0, 0.03, 0)
	root.add_child(contact_shadow)

	return {
		"root": root,
		"head": head_pivot,
		"arm_l": arm_l,
		"arm_r": arm_r,
		"leg_l": leg_l,
		"leg_r": leg_r,
		"shadow": contact_shadow,
	}


static func _limb(parent: Node3D, pivot_pos: Vector3, radius: float, length: float,
		cloth_mat: Material, skin_mat: Material, boot_mat: Material, base_angle: float) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = pivot_pos
	pivot.rotation_degrees = Vector3(0, 0, base_angle)
	parent.add_child(pivot)

	var upper := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius * 0.86
	cm.height = length * 0.62
	upper.mesh = cm
	upper.material_override = cloth_mat
	upper.position = Vector3(0, -length * 0.31, 0)
	pivot.add_child(upper)

	var lower := MeshInstance3D.new()
	var cm2 := CylinderMesh.new()
	cm2.top_radius = radius * 0.82
	cm2.bottom_radius = radius * 0.7
	cm2.height = length * 0.42
	lower.mesh = cm2
	lower.material_override = skin_mat
	lower.position = Vector3(0, -length * 0.78, 0)
	pivot.add_child(lower)

	var boot := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(radius * 1.9, radius * 1.1, radius * 2.6)
	boot.mesh = bm
	boot.material_override = boot_mat
	boot.position = Vector3(0, -length * 0.99, radius * 0.4)
	pivot.add_child(boot)
	return pivot


## Animate limbs. speed is in m/s, t is accumulated animation time.
static func animate(nodes: Dictionary, speed: float, t: float, airborne: bool) -> void:
	if nodes.is_empty():
		return
	var swing := sin(t * 9.0) * clampf(speed / 7.0, 0.0, 1.4)
	var leg_amount := 34.0 * swing
	var arm_amount := 26.0 * swing
	var leg_l: Node3D = nodes["leg_l"]
	var leg_r: Node3D = nodes["leg_r"]
	var arm_l: Node3D = nodes["arm_l"]
	var arm_r: Node3D = nodes["arm_r"]
	var root: Node3D = nodes["root"]
	if airborne:
		leg_l.rotation_degrees.x = -28.0
		leg_r.rotation_degrees.x = 14.0
		arm_l.rotation_degrees.x = -34.0
		arm_r.rotation_degrees.x = -34.0
		root.position.y = 0.0
	else:
		leg_l.rotation_degrees.x = leg_amount
		leg_r.rotation_degrees.x = -leg_amount
		arm_l.rotation_degrees.x = -arm_amount
		arm_r.rotation_degrees.x = arm_amount
		root.position.y = absf(sin(t * 9.0)) * 0.045 * clampf(speed / 7.0, 0.0, 1.0)
	if speed < 0.4 and not airborne:
		var idle := sin(t * 1.7) * 1.6
		leg_l.rotation_degrees.x = 0.0
		leg_r.rotation_degrees.x = 0.0
		arm_l.rotation_degrees.x = idle
		arm_r.rotation_degrees.x = -idle
		root.position.y = sin(t * 1.7) * 0.012
