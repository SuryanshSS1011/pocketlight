@tool
class_name LanternStar
extends Node2D
## A floating Lantern Star. It hangs at head height above its ground position, so Milo
## can only grab it mid-jump. A soft shadow on the ground shows where to stand.
##
## - needs_lens: only visible while the lens is on.
## - hidden_until_thump: tucked away (in a tree, under a crate) until Milo lands a jump
##   within thump_radius of the star's ground position, then it pops out.

@export var id: StringName
@export var float_height := 64.0
@export var needs_lens := false
@export var hidden_until_thump := false
@export var thump_radius := 90.0
## Too high for a normal jump: Pip has to give Milo a boost.
@export var needs_boost := false

const GRAB_RADIUS := 38.0

var revealed := true
## Kept in sync by the game so the star can hide itself when it needs the lens.
var lens_on := false
var collected := false
var _time := 0.0
var _pop := 1.0


func _ready() -> void:
	revealed = not hidden_until_thump
	_time = randf() * TAU


func _process(delta: float) -> void:
	_time += delta
	_pop = minf(_pop + delta * 2.2, 1.0)
	queue_redraw()


## Visible to the player right now.
func is_showing(lens_on: bool) -> bool:
	if Engine.is_editor_hint():
		return true
	return visible and revealed and not collected and (lens_on or not needs_lens)


## True when Milo's body is under the star and he is high enough to touch it.
func can_grab(feet: Vector2, height: float) -> bool:
	return feet.distance_to(position) < GRAB_RADIUS and height > float_height - 30.0


## Pop out of hiding with a little arc.
func reveal() -> void:
	if revealed:
		return
	revealed = true
	_pop = 0.0


func current_height() -> float:
	var bob := 0.0 if Juice.reduced_motion else sin(_time * 2.2) * 4.0
	# Ease up from the ground when revealed by a thump.
	var rise := 1.0 - pow(1.0 - _pop, 3.0)
	return float_height * rise + bob


func _draw() -> void:
	if not Engine.is_editor_hint() and (collected or not revealed):
		return
	var alpha := 1.0
	if needs_lens and not Engine.is_editor_hint() and not lens_on:
		return
	var h := current_height()
	var gold := Color("ffd27a")
	# Ground shadow: where to stand.
	draw_set_transform(Vector2.ZERO, 0, Vector2(1, 0.35))
	draw_circle(Vector2.ZERO, 16.0 - h * 0.06, Color(0.05, 0.04, 0.12, 0.28 * alpha))
	draw_circle(Vector2.ZERO, 10.0, Color(gold, 0.10 * alpha))
	draw_set_transform(Vector2.ZERO)
	var c := Vector2(0, -h)
	var pulse := 1.0 if Juice.reduced_motion else 1.0 + sin(_time * 3.1) * 0.08
	draw_circle(c, 36 * pulse, Color(gold, 0.08 * alpha))
	draw_circle(c, 23 * pulse, Color(gold, 0.16 * alpha))
	var points := PackedVector2Array()
	var spin := 0.0 if Juice.reduced_motion else sin(_time * 1.3) * 0.25
	for i in 10:
		var r := 16.0 if i % 2 == 0 else 7.0
		var a := -PI / 2 + i * TAU / 10 + spin
		points.append(c + Vector2(cos(a), sin(a)) * r * pulse)
	draw_colored_polygon(points, Color("fff1c4", alpha))
	points.append(points[0])
	draw_polyline(points, Color("e9a94b", alpha), 1.6, true)
	draw_circle(c + Vector2(-3, -3), 2.2, Color(1, 1, 1, 0.8 * alpha))
	if needs_lens:
		draw_arc(c, 22, 0, TAU, 28, Color("a7e6e0", 0.45 * alpha), 1.4, true)
