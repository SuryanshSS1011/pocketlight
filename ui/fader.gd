class_name Fader
extends CanvasLayer
## Full-screen fade used between rooms.

var curtain := ColorRect.new()


func _ready() -> void:
	layer = 20
	curtain.color = Color("081522")
	curtain.modulate.a = 0.0
	curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	curtain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(curtain)


func fade_out(duration := 0.28) -> void:
	curtain.mouse_filter = Control.MOUSE_FILTER_STOP
	var tween := create_tween()
	tween.tween_property(curtain, "modulate:a", 1.0, duration)
	await tween.finished


func fade_in(duration := 0.36) -> void:
	var tween := create_tween()
	tween.tween_property(curtain, "modulate:a", 0.0, duration)
	await tween.finished
	curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
