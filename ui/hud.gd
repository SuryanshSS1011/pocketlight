class_name Hud
extends CanvasLayer
## In-play overlay: room and objective, battery, tool status, the interaction prompt,
## toasts, the room title card and the touch movement pad.

var game: Game
var root := Control.new()
var room_label: Label
var objective: Label
var battery_icon: Control
var battery_label: Label
var tool_status: Label
var prompt: Button
var prompt_icon: ControllerIconTexture
var toast_label: Label
var toast_tween: Tween
var card: Control
var card_label: Label
var touch_knob: Panel
var shown_battery := 100.0


func _ready() -> void:
	layer = 2
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	var heading := UI.panel(Rect2(24, 20, 565, 96), root)
	room_label = UI.label("", Rect2(18, 4, 525, 42), heading, "HeadingLabel")
	objective = UI.label("", Rect2(18, 51, 525, 35), heading, "MutedLabel")
	var status := UI.panel(Rect2(900, 20, 356, 108), root)
	battery_icon = UIArt.battery(status, Vector2(15, 21), func(): return shown_battery, UI.MUTED, UI.GOLD)
	battery_label = UI.label("", Rect2(57, 10, 65, 41), status, "GoldLabel", 22)
	battery_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	tool_status = UI.label("", Rect2(16, 70, 326, 26), status, "MutedLabel", 16)
	tool_status.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var handheld := UI.button("Handheld", Rect2(1107, 28, 134, 55), root, func(): game.show_device())
	handheld.tooltip_text = "Open the handheld (H / Y)"
	var pause := UI.button("Pause", Rect2(1134, 140, 122, 54) if UI.compact else Rect2(1151, 138, 105, 48), root, func(): game.show_pause())
	pause.tooltip_text = "Pause (Esc / Start)"
	prompt = UI.button("", Rect2(380, 690, 520, 90) if UI.compact else Rect2(430, 704, 420, 55), root, func(): game.interact(), "AccentButton")
	prompt_icon = ControllerIconTexture.new()
	prompt_icon.path = "interact"
	prompt.icon = prompt_icon
	prompt.expand_icon = false
	prompt.add_theme_constant_override("icon_max_width", 34)
	prompt.visible = false
	# HUD buttons never hold focus, so Space always jumps instead of pressing the last button clicked.
	for b in [handheld, pause, prompt]:
		b.focus_mode = Control.FOCUS_NONE
	toast_label = UI.wrapped("", Rect2(230, 620, 820, 68), root, "ToastLabel")
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label.modulate.a = 0.0
	card = Control.new()
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.place(card, Rect2(0, 300, 1280, 120), root)
	card_label = UI.label("", Rect2(0, 0, 1280, 90), card, "DisplayLabel", 64)
	card_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card_label.add_theme_color_override("font_shadow_color", Color(UI.NIGHT, 0.8))
	card_label.add_theme_constant_override("shadow_outline_size", 12)
	UI.rule(Rect2(490, 96, 300, 2), card, Color(UI.GOLD, 0.8))
	card.modulate.a = 0.0
	if DisplayServer.is_touchscreen_available():
		var pad := UI.panel(Rect2(40, 610, 150, 150), root, "PlumPanel")
		pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pad.modulate.a = 0.75
		var ring := (pad.get_theme_stylebox("panel") as StyleBoxFlat).duplicate()
		ring.set_corner_radius_all(75)
		pad.add_theme_stylebox_override("panel", ring)
		touch_knob = UI.panel(Rect2(48, 48, 54, 54), pad, "PlumPanel")
		var knob := ring.duplicate()
		knob.bg_color = Color("716780")
		knob.set_corner_radius_all(27)
		touch_knob.add_theme_stylebox_override("panel", knob)
		touch_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var jump := UI.button("Jump", Rect2(1110, 560, 130, 100), root, func(): game.player.jump())
		jump.focus_mode = Control.FOCUS_NONE


func _process(delta: float) -> void:
	if game and game.progress:
		shown_battery = move_toward(shown_battery, game.progress.battery, delta * 60.0)
		var low: bool = game.progress.battery <= 25
		battery_label.modulate.a = 1.0 if not low or game.reduced_motion else 0.65 + sin(game.time * 6.0) * 0.35
		battery_icon.queue_redraw()
	if is_instance_valid(touch_knob) and game.player:
		touch_knob.position = Vector2(48, 48) + game.player.touch_axis * 39


func refresh() -> void:
	if not is_instance_valid(room_label):
		return
	var progress = game.progress
	room_label.text = game.ROOM_NAMES[String(game.room_id)]
	battery_label.text = "%d%%" % ceili(progress.battery)
	battery_label.add_theme_color_override("font_color", Color("ef9e7f") if progress.battery <= 25 else UI.GOLD)
	var lens: bool = game.lens_on
	var speaker: bool = game.speaker_on
	var tools := "Lens + speaker on" if lens and speaker else ("Lens on" if lens else ("Speaker on" if speaker else ""))
	var light: String = {"lamp": "In lamplight: recharging", "dark": "Darkness drains the light"}.get(game.light_state, "Power steady")
	tool_status.text = light if tools.is_empty() else "%s  ·  %s" % [tools, light.get_slice(":", 0)]
	objective.text = game.current_objective()
	var show_prompt: bool = game.mode == "play" and not String(game.nearest).is_empty() and game.entities.has(String(game.nearest))
	if show_prompt and not prompt.visible:
		Juice.pop_in(prompt)
	prompt.visible = show_prompt
	if show_prompt:
		prompt.text = game.entities[String(game.nearest)].prompt


func toast(text: String) -> void:
	toast_label.text = text
	if toast_tween:
		toast_tween.kill()
	toast_tween = create_tween()
	toast_label.position.y = 632 if not game.reduced_motion else 620
	toast_tween.set_parallel().tween_property(toast_label, "modulate:a", 1.0, 0.18)
	toast_tween.tween_property(toast_label, "position:y", 620.0, 0.25).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	toast_tween.chain().tween_interval(4.5)
	toast_tween.chain().tween_property(toast_label, "modulate:a", 0.0, 0.6)


func show_room_card(title: String) -> void:
	card_label.text = title
	var tween := create_tween()
	card.modulate.a = 0.0
	tween.tween_property(card, "modulate:a", 1.0, 0.4).set_delay(0.15)
	tween.tween_interval(1.2)
	tween.tween_property(card, "modulate:a", 0.0, 0.7)


func shake(amount: float) -> void:
	game.camera_rig.shake(amount)


## Sparkle burst at a world position (pickups, discoveries).
func burst(at: Vector2, tint := Color("fff3c4")) -> void:
	if game.reduced_motion:
		return
	var particles := CPUParticles2D.new()
	particles.position = at
	particles.amount = 26
	particles.one_shot = true
	particles.explosiveness = 0.9
	particles.lifetime = 0.9
	particles.direction = Vector2.UP
	particles.spread = 180
	particles.initial_velocity_min = 60
	particles.initial_velocity_max = 170
	particles.gravity = Vector2(0, 160)
	particles.scale_amount_min = 2.0
	particles.scale_amount_max = 4.5
	var fade := Gradient.new()
	fade.colors = PackedColorArray([tint, Color(tint, 0.0)])
	particles.color_ramp = fade
	particles.z_index = 50
	game.add_child(particles)
	particles.emitting = true
	particles.finished.connect(particles.queue_free)
