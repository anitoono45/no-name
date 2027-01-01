extends Node3D
## npc.gd - citizen with a daily schedule, single merged mesh for performance.

const Geo = preload("res://src/core/geo.gd")
const MatLib = preload("res://src/core/mat_lib.gd")
const Util = preload("res://src/core/util.gd")
const WorldData = preload("res://src/core/world_data.gd")

const ROLES := {
	"office": {"outfit": Color(0.22, 0.24, 0.4), "accent": Color(0.4, 0.9, 1.0)},
	"engineer": {"outfit": Color(0.5, 0.32, 0.16), "accent": Color(1.0, 0.7, 0.25)},
	"scientist": {"outfit": Color(0.9, 0.9, 0.95), "accent": Color(0.4, 1.0, 0.7)},
	"doctor": {"outfit": Color(0.92, 0.94, 1.0), "accent": Color(0.35, 0.95, 1.0)},
	"shopkeeper": {"outfit": Color(0.75, 0.3, 0.5), "accent": Color(1.0, 0.6, 0.85)},
	"police": {"outfit": Color(0.15, 0.2, 0.45), "accent": Color(1.0, 0.3, 0.35)},
	"delivery": {"outfit": Color(0.85, 0.55, 0.15), "accent": Color(1.0, 0.85, 0.3)},
	"student": {"outfit": Color(0.3, 0.45, 0.7), "accent": Color(0.9, 0.6, 1.0)},
	"chef": {"outfit": Color(0.95, 0.95, 0.98), "accent": Color(1.0, 0.75, 0.4)},
	"guard": {"outfit": Color(0.18, 0.18, 0.24), "accent": Color(1.0, 0.4, 0.4)},
	"housekeeper": {"outfit": Color(0.6, 0.6, 0.7), "accent": Color(0.8, 0.9, 1.0)},
	"gardener": {"outfit": Color(0.25, 0.45, 0.28), "accent": Color(0.6, 1.0, 0.6)},
	"maintenance": {"outfit": Color(0.35, 0.35, 0.4), "accent": Color(1.0, 0.6, 0.2)},
	"citizen": {"outfit": Color(0.3, 0.26, 0.45), "accent": Color(0.7, 0.5, 1.0)},
	"diner": {"outfit": Color(0.4, 0.2, 0.3), "accent": Color(1.0, 0.5, 0.7)},
	"shopper": {"outfit": Color(0.45, 0.3, 0.55), "accent": Color(1.0, 0.6, 0.9)},
	"worker": {"outfit": Color(0.25, 0.3, 0.4), "accent": Color(0.5, 0.9, 1.0)},
	"traveller": {"outfit": Color(0.3, 0.35, 0.5), "accent": Color(0.9, 0.8, 1.0)},
	"guest": {"outfit": Color(0.5, 0.35, 0.6), "accent": Color(1.0, 0.8, 0.5)},
	"patient": {"outfit": Color(0.7, 0.75, 0.8), "accent": Color(0.6, 0.9, 1.0)},
	"teacher": {"outfit": Color(0.25, 0.35, 0.5), "accent": Color(1.0, 0.7, 0.4)},
	"resident": {"outfit": Color(0.35, 0.3, 0.45), "accent": Color(0.8, 0.7, 1.0)},
}

var role := "citizen"
var speed := 1.5
var target := Vector3.ZERO
var home := Vector3.ZERO
var work := Vector3.ZERO
var wait_time := 0.0
var anim_time := 0.0
var mesh_instance: MeshInstance3D
var state := "walk"
var interior := false
var wander_radius := 6.0
var facing := 0.0
var bob := 0.0


func build(npc_role: String, seed_value: int) -> void:
	role = npc_role
	var rng := Util.rng(seed_value)
	var spec: Dictionary = ROLES.get(role, ROLES["citizen"])
	var outfit: Color = spec["outfit"]
	var accent: Color = spec["accent"]
	if rng.randf() < 0.4:
		outfit = outfit.lerp(Color(rng.randf(), rng.randf(), rng.randf()), 0.35)

	var g = Geo.new()
	# torso
	g.add_cyl(Util.xf(Vector3(0, 0.95, 0)), 0.23, 0.2, 0.62, 8, true)
	# legs
	g.add_cyl(Util.xf(Vector3(-0.11, 0.0, 0)), 0.09, 0.08, 0.86, 6, true)
	g.add_cyl(Util.xf(Vector3(0.11, 0.0, 0)), 0.09, 0.08, 0.86, 6, true)
	# head
	g.add_sphere(Util.xf(Vector3(0, 1.62, 0)), 0.18, 8, 6)
	# hair
	g.add_sphere(Util.xf(Vector3(0, 1.66, -0.02), 0.0, Vector3(1.0, 0.9, 1.05)), 0.19, 8, 5)
	# arms
	g.add_cyl(Util.xf(Vector3(-0.3, 0.72, 0)), 0.07, 0.06, 0.6, 5, true)
	g.add_cyl(Util.xf(Vector3(0.3, 0.72, 0)), 0.07, 0.06, 0.6, 5, true)
	# neon collar
	g.add_box(Util.xf(Vector3(0, 1.28, 0)), Vector3(0.42, 0.05, 0.28))

	var mat := StandardMaterial3D.new()
	mat.albedo_color = outfit
	mat.roughness = 0.75
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.emission_enabled = true
	mat.emission = accent * 0.22
	mat.emission_energy_multiplier = 1.4
	mesh_instance = g.to_instance(mat, false)
	add_child(mesh_instance)
	add_to_group("npc")

	speed = rng.randf_range(1.1, 1.9)
	bob = rng.randf_range(0.0, TAU)
	home = position
	work = position + Vector3(rng.randf_range(-40.0, 40.0), 0, rng.randf_range(-40.0, 40.0))


func set_target_point(p: Vector3) -> void:
	target = p
	state = "walk"


func schedule_hour(hour: float) -> void:
	# Daily routine: work during office hours, home at night, leisure between.
	if interior:
		return
	if hour >= 7.0 and hour < 9.0:
		if state == "idle":
			state = "walk"
			target = work
	elif hour >= 9.0 and hour < 17.0:
		if state == "idle" and wait_time <= 0.0:
			wait_time = randf_range(6.0, 24.0)
	elif hour >= 17.0 and hour < 21.0:
		if state == "idle":
			state = "walk"
			target = home + Vector3(randf_range(-16.0, 16.0), 0, randf_range(-16.0, 16.0))
	else:
		if state == "idle":
			state = "walk"
			target = home


func _process(delta: float) -> void:
	anim_time += delta
	if state == "walk":
		var to := target - position
		to.y = 0.0
		var dist := to.length()
		if dist < 0.8:
			state = "idle"
			wait_time = randf_range(1.5, 6.0)
			_pick_next()
		else:
			var dir := to / dist
			position += dir * speed * delta
			position.y = WorldData.terrain_height(position.x, position.z) + (0.0 if not interior else 0.0)
			var target_angle := atan2(dir.x, dir.z)
			facing = lerp_angle(facing, target_angle, delta * 6.0)
			rotation.y = facing
			if mesh_instance != null:
				mesh_instance.position.y = absf(sin(anim_time * 7.0)) * 0.05
				mesh_instance.rotation_degrees.x = sin(anim_time * 7.0) * 3.0
	else:
		wait_time -= delta
		if mesh_instance != null:
			mesh_instance.position.y = sin(anim_time * 1.6) * 0.02
			mesh_instance.rotation_degrees.x = 0.0
		if wait_time <= 0.0:
			_pick_next()
			state = "walk"


func _pick_next() -> void:
	if interior:
		var offset := Vector3(randf_range(-wander_radius, wander_radius), 0, randf_range(-wander_radius, wander_radius))
		target = home + offset
		return
	var angle := randf() * TAU
	var radius := randf_range(12.0, 48.0)
	target = position + Vector3(cos(angle) * radius, 0, sin(angle) * radius)
	# snap the destination to the walkable sidewalk grid
	var step := 256.0
	var nearest_x: float = round(target.x / step) * step
	var nearest_z: float = round(target.z / step) * step
	if absf(target.x - nearest_x) < absf(target.z - nearest_z):
		target.x = nearest_x + (14.0 if randf() < 0.5 else -14.0)
	else:
		target.z = nearest_z + (14.0 if randf() < 0.5 else -14.0)
	target.y = WorldData.terrain_height(target.x, target.z)
