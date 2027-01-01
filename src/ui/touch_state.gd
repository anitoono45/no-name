extends RefCounted
## touch_state.gd - shared input state written by the touch HUD and read by
## the player + camera (static, no autoload needed).

static var move := Vector2.ZERO
static var look := Vector2.ZERO
static var jump := false
static var sprint := false
static var interact := false
static var toggle_vehicle := false
static var boost := false
static var ascend := 0.0
static var look_active := false


static func reset() -> void:
	move = Vector2.ZERO
	look = Vector2.ZERO
	jump = false
	sprint = false
	interact = false
	toggle_vehicle = false
	boost = false
	ascend = 0.0
	look_active = false


static func consume_jump() -> bool:
	var v := jump
	jump = false
	return v


static func consume_interact() -> bool:
	var v := interact
	interact = false
	return v


static func consume_vehicle() -> bool:
	var v := toggle_vehicle
	toggle_vehicle = false
	return v


static func consume_look() -> Vector2:
	var v := look
	look = Vector2.ZERO
	return v
