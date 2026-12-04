class_name Juice
extends RefCounted
## Shared feel helpers: button feedback, pops, shakes. All motion respects reduced motion.

static var reduced_motion := false
## Focus changes made by code (opening a screen) stay silent until this frame.
static var quiet_until_frame := 0


static func attach_button(button: BaseButton) -> void:
	button.resized.connect(func(): button.pivot_offset = button.size / 2.0)
	button.pivot_offset = button.size / 2.0
	var grow := func():
		if button.disabled:
			return
		if Engine.get_process_frames() > quiet_until_frame:
			Sfx.ui(&"hover")
		_scale_to(button, 1.035, 0.12)
	var settle := func(): _scale_to(button, 1.0, 0.16)
	button.mouse_entered.connect(grow)
	button.focus_entered.connect(grow)
	button.mouse_exited.connect(func():
		if not button.has_focus():
			settle.call())
	button.focus_exited.connect(settle)
	button.button_down.connect(func(): _scale_to(button, 0.96, 0.06))
	button.button_up.connect(func(): _scale_to(button, 1.035 if button.has_focus() or button.is_hovered() else 1.0, 0.14))
	button.pressed.connect(func(): Sfx.ui(&"confirm"))


static func _scale_to(node: CanvasItem, amount: float, duration: float) -> void:
	if reduced_motion or not node.is_inside_tree():
		node.scale = Vector2.ONE
		return
	var tween := node.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(node, "scale", Vector2.ONE * amount, duration)


## Fade and lift a freshly opened panel into place.
static func pop_in(node: Control, delay := 0.0) -> void:
	if reduced_motion:
		return
	node.pivot_offset = node.size / 2.0
	node.modulate.a = 0.0
	node.scale = Vector2.ONE * 0.96
	var tween := node.create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(node, "modulate:a", 1.0, 0.22).set_delay(delay)
	tween.tween_property(node, "scale", Vector2.ONE, 0.28).set_delay(delay)


## Brief bounce for a node that just changed (a collected item, a dial turning).
static func punch(node: CanvasItem, amount := 1.15) -> void:
	if reduced_motion or not node.is_inside_tree():
		return
	var base: Vector2 = node.scale
	var tween := node.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(node, "scale", base * amount, 0.08)
	tween.tween_property(node, "scale", base, 0.22)


## Small dust puff at a world position (running, landing).
static func dust(parent: Node, at: Vector2) -> void:
	if reduced_motion:
		return
	var puff := CPUParticles2D.new()
	puff.position = at
	puff.amount = 6
	puff.one_shot = true
	puff.explosiveness = 1.0
	puff.lifetime = 0.45
	puff.direction = Vector2.UP
	puff.spread = 70
	puff.initial_velocity_min = 12
	puff.initial_velocity_max = 34
	puff.gravity = Vector2(0, -10)
	puff.scale_amount_min = 3.0
	puff.scale_amount_max = 6.0
	var fade := Gradient.new()
	fade.colors = PackedColorArray([Color(0.86, 0.78, 0.62, 0.55), Color(0.86, 0.78, 0.62, 0.0)])
	puff.color_ramp = fade
	parent.add_child(puff)
	puff.emitting = true
	puff.finished.connect(puff.queue_free)


## A collected item lifts, grows and fades out.
static func collect(item: Node2D) -> void:
	var source: Sprite2D = item.get("sprite")
	if reduced_motion or source == null or not is_instance_valid(source):
		return
	var ghost := Sprite2D.new()
	ghost.texture = source.texture
	ghost.scale = source.scale
	ghost.offset = source.offset
	ghost.position = item.position
	ghost.z_index = 40
	item.get_parent().add_child(ghost)
	var tween := ghost.create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(ghost, "position:y", item.position.y - 70, 0.55)
	tween.tween_property(ghost, "scale", source.scale * 1.35, 0.55)
	tween.tween_property(ghost, "modulate:a", 0.0, 0.55).set_delay(0.15)
	tween.chain().tween_callback(ghost.queue_free)
