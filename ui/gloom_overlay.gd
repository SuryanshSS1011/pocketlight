class_name GloomOverlay
extends CanvasLayer
## Darkness creeping in from the screen edges as the battery runs low, and a faint
## gloom in dark rooms. It tells the player how close they are to losing.

var game: Game
var rect := ColorRect.new()
var material := ShaderMaterial.new()
var strength := 0.0


func _ready() -> void:
	layer = 1
	material.shader = preload("res://shaders/gloom.gdshader")
	rect.material = material
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(rect)


func _process(delta: float) -> void:
	var target := 0.0
	if game.mode in ["play", "dialogue"] and is_instance_valid(game.room):
		var low := clampf((40.0 - game.progress.battery) / 40.0, 0.0, 1.0)
		target = maxf(low, 0.25 if game.room.darkness > 0.0 else 0.0)
	strength = move_toward(strength, target, delta * 0.8)
	rect.visible = strength > 0.001
	material.set_shader_parameter("strength", strength)
