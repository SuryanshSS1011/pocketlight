@tool
class_name ShadowWisp
extends Node2D
## A drifting knot of gloom that patrols a loop. Touching one drains the handheld and
## knocks Milo back; jumping over one is safe. The lens's light makes nearby wisps shrink
## and stall. Wisps fade for good once their room's light is restored (gone_when_flag).

@export var patrol: PackedVector2Array = PackedVector2Array([Vector2(-80, 0), Vector2(80, 0)])
@export var speed := 55.0
@export var gone_when_flag := ""

const TOUCH_RADIUS := 34.0
const SAFE_HEIGHT := 26.0
const LENS_REACH := 170.0
const DRAIN := 15.0

var origin := Vector2.ZERO
var cowed := 0.0  # 0..1, how much the lens is holding this wisp back
var fading := 0.0  # 0..1 once its room is lit
var _target := 0
var _time := 0.0


func _ready() -> void:
	origin = position
	_time = randf() * TAU


## Advance along the patrol. Called by the game each frame while playing.
func step(delta: float, milo: Vector2, lens_on: bool) -> void:
	_time += delta
	var near_lens := lens_on and milo.distance_to(position) < LENS_REACH
	cowed = move_toward(cowed, 1.0 if near_lens else 0.0, delta * 3.0)
	if patrol.is_empty():
		return
	var goal := origin + patrol[_target]
	var pace := speed * (1.0 - cowed * 0.8)
	position = position.move_toward(goal, pace * delta)
	if position.distance_to(goal) < 2.0:
		_target = (_target + 1) % patrol.size()


func is_active() -> bool:
	return visible and fading <= 0.0


## Milo is touching it on the ground (not jumping over, not shielded by the lens).
func touches(milo: Vector2, height: float) -> bool:
	return is_active() and cowed < 0.6 and height < SAFE_HEIGHT and milo.distance_to(position) < TOUCH_RADIUS


func dissolve() -> void:
	if fading <= 0.0:
		fading = 0.001


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		queue_redraw()
		return
	if fading > 0.0:
		fading = minf(fading + delta * 0.8, 1.0)
		if fading >= 1.0:
			visible = false
	queue_redraw()


func _draw() -> void:
	var t := _time if not Engine.is_editor_hint() else 0.0
	var alpha := (1.0 - fading) * (1.0 - cowed * 0.45)
	var size := 1.0 - cowed * 0.35 + (0.0 if Juice.reduced_motion else sin(t * 3.0) * 0.05)
	# Ground shadow so the hit area reads clearly.
	draw_set_transform(Vector2.ZERO, 0, Vector2(1, 0.35))
	draw_circle(Vector2.ZERO, 30 * size, Color(0.08, 0.02, 0.15, 0.35 * alpha))
	draw_set_transform(Vector2.ZERO)
	var c := Vector2(0, -26 - (0.0 if Juice.reduced_motion else sin(t * 2.0) * 4.0))
	for i in 6:
		var a := t * (0.8 + i * 0.13) + i * 1.7
		var off := Vector2(cos(a), sin(a * 1.3)) * (9.0 + i * 1.5) * size
		draw_circle(c + off, (20.0 - i * 1.6) * size, Color(0.13, 0.07, 0.24, 0.32 * alpha))
	# A faint violet rim so wisps read against dark water and grass.
	draw_circle(c, 27 * size, Color(0.55, 0.42, 0.95, 0.10 * alpha))
	draw_arc(c, 21 * size, 0, TAU, 32, Color(0.62, 0.5, 1.0, 0.35 * alpha), 1.5, true)
	draw_circle(c, 17 * size, Color(0.07, 0.03, 0.14, 0.85 * alpha))
	# Soft eyes: curious rather than scary.
	var blink := 1.0 if fmod(t, 4.0) > 0.12 else 0.15
	for side in [-1.0, 1.0]:
		var eye := c + Vector2(side * 6.0, -2.0) * size
		draw_set_transform(eye, 0, Vector2(1, blink))
		draw_circle(Vector2.ZERO, 3.2 * size, Color(0.75, 0.68, 1.0, 0.95 * alpha))
		draw_set_transform(Vector2.ZERO)
	if Engine.is_editor_hint():
		var points := PackedVector2Array()
		for p in patrol:
			points.append(p)
		if points.size() > 1:
			points.append(points[0])
			draw_polyline(points, Color(0.7, 0.5, 1.0, 0.6), 2.0)
