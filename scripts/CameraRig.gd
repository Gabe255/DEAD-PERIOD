class_name CameraRig
extends Node3D
## Third-person orbit camera: mouse / right stick, spring arm so it doesn't
## clip into hills or trees, frames the lock-on target, and shakes on impact.

var target: Node3D
var yaw := 0.0
var pitch := -0.32
var cam: Camera3D
var _arm: SpringArm3D
var _shake := 0.0
const SENS := 0.0032
const PAD_SENS := 2.6


func _ready() -> void:
	add_to_group("camera")
	_arm = SpringArm3D.new()
	_arm.spring_length = 5.2
	_arm.margin = 0.3
	_arm.collision_mask = 1
	var sph := SphereShape3D.new(); sph.radius = 0.25
	_arm.shape = sph
	add_child(_arm)
	cam = Camera3D.new()
	cam.fov = 62.0
	cam.far = 600.0
	_arm.add_child(cam)
	cam.current = true


func forward() -> Vector3:
	return Vector3(-sin(yaw), 0, -cos(yaw))


func touch_look(rel: Vector2) -> void:
	yaw -= rel.x * 0.006
	pitch = clampf(pitch - rel.y * 0.005, -1.1, 0.35)


func shake(amount: float) -> void:
	_shake = maxf(_shake, amount)


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		yaw -= e.relative.x * SENS
		pitch = clampf(pitch - e.relative.y * SENS, -1.1, 0.35)


func _process(delta: float) -> void:
	if target == null:
		return
	var pad := Input.get_vector("cam_left", "cam_right", "cam_up", "cam_down")
	yaw -= pad.x * PAD_SENS * delta
	pitch = clampf(pitch - pad.y * PAD_SENS * 0.7 * delta, -1.1, 0.35)
	var lock: Node3D = target.get("lock_target")
	var focus := target.global_position + Vector3(0, 1.55, 0)
	if lock and is_instance_valid(lock):
		var d := lock.global_position - target.global_position
		var want := atan2(-d.x, -d.z)
		yaw = lerp_angle(yaw, want, 1.0 - exp(-6.0 * delta))
		pitch = lerpf(pitch, -0.38, 1.0 - exp(-4.0 * delta))
		focus = focus.lerp(lock.global_position + Vector3(0, 1.0, 0), 0.25)
	global_position = global_position.lerp(focus, 1.0 - exp(-14.0 * delta))
	rotation = Vector3(pitch, yaw, 0)
	# shoulder offset + shake
	_shake = maxf(_shake - delta * 1.6, 0.0)
	var s := _shake * _shake
	cam.h_offset = 0.55 + randf_range(-s, s)
	cam.v_offset = randf_range(-s, s)
