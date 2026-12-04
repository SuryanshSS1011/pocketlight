class_name CameraRig
extends Node2D
## Phantom Camera setup. A wide camera frames the whole room; during conversations a
## second camera eases in on the speakers, clamped so it never shows past the art.

const ROOM_SIZE := Vector2(1280, 800)

var camera := Camera2D.new()
var wide: PhantomCamera2D
var focus_cam: PhantomCamera2D
var shake_amount := 0.0
var reduced_motion := false


func _ready() -> void:
	camera.position = ROOM_SIZE / 2.0
	add_child(camera)
	camera.add_child(PhantomCameraHost.new())
	wide = _pcam(10, Vector2.ONE)
	wide.position = ROOM_SIZE / 2.0
	focus_cam = _pcam(0, Vector2.ONE * 1.12)
	focus_cam.position = ROOM_SIZE / 2.0
	camera.make_current()


func _pcam(priority: int, zoom: Vector2) -> PhantomCamera2D:
	var pcam := PhantomCamera2D.new()
	var tween := PhantomCameraTween.new()
	tween.duration = 0.7
	tween.transition = PhantomCameraTween.TransitionType.CUBIC
	tween.ease = PhantomCameraTween.EaseType.EASE_IN_OUT
	pcam.tween_resource = tween
	pcam.zoom = zoom
	if priority != 0:
		pcam.priority = priority
	pcam.limit_left = 0
	pcam.limit_top = 0
	pcam.limit_right = int(ROOM_SIZE.x)
	pcam.limit_bottom = int(ROOM_SIZE.y)
	add_child(pcam)
	return pcam


## Ease in on a point of interest (usually between Milo and whoever is talking).
func focus(point: Vector2) -> void:
	if reduced_motion:
		return
	var half := ROOM_SIZE / focus_cam.zoom / 2.0
	# Bias upward so the dialogue box doesn't cover the speakers.
	point += Vector2(0, 110)
	focus_cam.position = point.clamp(half, ROOM_SIZE - half)
	if focus_cam.priority != 20:
		focus_cam.priority = 20


## Where a world point will appear on screen once the camera settles.
func settled_screen_point(world: Vector2) -> Vector2:
	var cam := focus_cam if focus_cam.priority == 20 else wide
	return (world - cam.position) * cam.zoom + ROOM_SIZE / 2.0


func release() -> void:
	if focus_cam.priority != 0:
		focus_cam.priority = 0


## Snap back to the wide shot without easing (room changes).
func reset() -> void:
	release()
	camera.position = ROOM_SIZE / 2.0
	camera.zoom = Vector2.ONE


func shake(amount: float) -> void:
	if not reduced_motion:
		shake_amount = maxf(shake_amount, amount)


func _process(delta: float) -> void:
	if shake_amount > 0.05:
		camera.offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * shake_amount
		shake_amount = move_toward(shake_amount, 0.0, delta * 24.0)
	elif camera.offset != Vector2.ZERO:
		camera.offset = Vector2.ZERO
		shake_amount = 0.0
