@tool
class_name MusicStone
extends Node2D
## A flat singing stone. Landing a jump on it plays its note (0 low, 1 middle, 2 high).
## Hopping them in the order the lens reveals wakes a star.

@export_range(0, 2) var note := 0

const LAND_RADIUS := 30.0
const COLORS := [Color("8fb7ff"), Color("b6f0c8"), Color("ffd27a")]

var glow := 0.0
## Order number the lens shows above the stone (0 hides it).
var hint := 0
var _time := 0.0


func _process(delta: float) -> void:
	_time += delta
	glow = move_toward(glow, 0.0, delta * 1.6)
	queue_redraw()


func hit(point: Vector2) -> bool:
	return point.distance_to(position) < LAND_RADIUS


func ring() -> void:
	glow = 1.0


func _draw() -> void:
	var tint: Color = COLORS[note]
	var idle := 0.25 + (0.0 if Juice.reduced_motion else sin(_time * 1.7 + note) * 0.06)
	draw_set_transform(Vector2.ZERO, 0, Vector2(1, 0.42))
	draw_circle(Vector2(0, 6), 34, Color(0.04, 0.03, 0.1, 0.35))
	draw_circle(Vector2.ZERO, 31, Color("6f6a7d"))
	draw_circle(Vector2(0, -3), 28, Color("9a94a8"))
	draw_circle(Vector2(-6, -8), 12, Color(1, 1, 1, 0.12))
	draw_arc(Vector2(0, -3), 20, 0, TAU, 32, Color(tint, idle + glow * 0.7), 3.0, true)
	if glow > 0.0:
		draw_circle(Vector2(0, -3), 40 + glow * 18, Color(tint, glow * 0.25))
	draw_set_transform(Vector2.ZERO)
	# A little rune for each pitch: one, two or three dots.
	for i in note + 1:
		draw_circle(Vector2((i - note / 2.0) * 7.0, -2), 2.2, Color(tint, 0.6 + glow * 0.4))
	if hint > 0:
		var font := ThemeDB.fallback_font
		draw_string_outline(font, Vector2(-7, -20), str(hint), HORIZONTAL_ALIGNMENT_LEFT, -1, 24, 5, Color(0.05, 0.04, 0.12, 0.9))
		draw_string(font, Vector2(-7, -20), str(hint), HORIZONTAL_ALIGNMENT_LEFT, -1, 24, tint)
