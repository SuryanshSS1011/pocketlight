class_name LensOverlay
extends CanvasLayer
## Full-screen lantern glow that follows Milo while the lens is on.

var game: Game
var rect := ColorRect.new()
var material := ShaderMaterial.new()
var strength := 0.0


func _ready() -> void:
	layer = 1
	material.shader = preload("res://shaders/lens.gdshader")
	rect.material = material
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(rect)


func _process(delta: float) -> void:
	var target := 1.0 if game.lens_on and game.mode in ["play", "dialogue"] else 0.0
	strength = move_toward(strength, target, delta * 2.5)
	rect.visible = strength > 0.001
	if not rect.visible or not is_instance_valid(game.player):
		return
	var screen := game.get_canvas_transform() * (game.player.global_position - Vector2(0, 50))
	var size := rect.get_viewport_rect().size
	material.set_shader_parameter("center", screen / size)
	material.set_shader_parameter("aspect", size.x / size.y)
	material.set_shader_parameter("strength", strength * (0.75 if game.reduced_motion else 1.0))
	material.set_shader_parameter("time_scale", 0.0 if game.reduced_motion else 1.0)
