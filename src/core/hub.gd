extends Node
## hub.gd - service locator so decoupled systems can find each other.
## (autoload singleton)

var boot: Node = null
var game: Node = null
var world: Node3D = null
var player: Node3D = null
var hud: CanvasLayer = null
var vehicle: Node3D = null
var time_hour := 8.0
var in_interior := false
var current_interior := ""
var paused := false

signal world_loaded()


func register_world(node: Node3D) -> void:
	world = node
	world_loaded.emit()


func clear_world() -> void:
	world = null
	game = null
	player = null
	hud = null
	vehicle = null
	in_interior = false
	current_interior = ""


func notify(text: String) -> void:
	GameState.notified.emit(text)


func play(sfx: String, volume := 0.0) -> void:
	AudioSys.play_sfx(sfx, volume)
