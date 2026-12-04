@tool
class_name LampLight
extends Node2D
## A lamp's pool of light. Standing in it recharges the handheld and keeps shadow wisps
## away. Place one on each painted lantern in a room scene.

@export var radius := 120.0
## Battery percent per second while Milo stands in the light.
@export var recharge := 8.0

var _time := 0.0


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func covers(point: Vector2) -> bool:
	return point.distance_to(position) < radius


func _draw() -> void:
	var flicker := 1.0 if Juice.reduced_motion else 1.0 + sin(_time * 2.3) * 0.04 + sin(_time * 5.1) * 0.02
	draw_set_transform(Vector2.ZERO, 0, Vector2(1, 0.55))
	for i in 4:
		draw_circle(Vector2.ZERO, radius * flicker * (1.0 - i * 0.2), Color(1.0, 0.78, 0.42, 0.035))
	draw_set_transform(Vector2.ZERO)
