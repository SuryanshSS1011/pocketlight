class_name Hud
extends CanvasLayer
## In-play overlay, rebuilt around small "lantern glass" cards:
## - top left: the level badge, level name and the current objective
## - top centre: the lantern gauge (ten cells, charge %, recharging/draining state)
## - top right: lantern stars and memory slots for this level, the mini-map, and round
##   Map / Handheld / Pause buttons
## - bottom left: lens and speaker pills (lit while on)
## plus the interaction prompt, toasts, the level and room title cards and the touch pad.

const GLASS := Color(0.055, 0.047, 0.13, 0.84)
const EDGE := Color(0.96, 0.77, 0.42, 0.55)
const CELL_ON := Color("f5c46b")
const CELL_LOW := Color("ef7f63")
const CELL_OFF := Color(1, 1, 1, 0.08)
const GREEN := Color("9ee6a8")
const MEMORY_IDS := ["photograph", "postcard", "song"]

var game: Game
var root := Control.new()
var level_badge: Label
var level_name: Label
var objective: Label
var gauge: Control
var gauge_label: Label
var gauge_state: Label
var star_label: Label
var memory_strip: Control
var minimap: Control
var lens_pill: Control
var speaker_pill: Control
var prompt: Button
var prompt_icon: ControllerIconTexture
var toast_label: Label
var toast_tween: Tween
var card: Control
var card_kicker: Label
var card_label: Label
var touch_knob: Panel
var shown_battery := 100.0
## +1 recharging, -1 draining, 0 steady. Drives the gauge's little arrows.
var trend := 0
var _last_battery := 100.0
var _star_pop := 0.0


## A rounded smoked-glass card with a thin amber edge.
static func glass(radius := 18, edge := EDGE, fill := GLASS) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = edge
	box.set_border_width_all(2)
	box.set_corner_radius_all(radius)
	box.shadow_color = Color(0, 0, 0, 0.35)
	box.shadow_size = 6
	box.shadow_offset = Vector2(0, 3)
	box.anti_aliasing = true
	return box


func _card(rect: Rect2, radius := 18) -> Panel:
	var p := UI.panel(rect, root)
	p.add_theme_stylebox_override("panel", glass(radius))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


func _ready() -> void:
	layer = 2
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	_build_heading()
	_build_gauge()
	_build_collection()
	_build_buttons()
	_build_tools()
	prompt = UI.button("", Rect2(380, 690, 520, 90) if UI.compact else Rect2(430, 704, 420, 55), root, func(): game.interact(), "AccentButton")
	prompt_icon = ControllerIconTexture.new()
	prompt_icon.path = "interact"
	prompt.icon = prompt_icon
	prompt.expand_icon = false
	prompt.add_theme_constant_override("icon_max_width", 34)
	prompt.focus_mode = Control.FOCUS_NONE
	prompt.visible = false
	toast_label = UI.wrapped("", Rect2(230, 620, 820, 68), root, "ToastLabel")
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label.modulate.a = 0.0
	_build_card()
	if DisplayServer.is_touchscreen_available():
		_build_touch()


func _build_heading() -> void:
	var heading := _card(Rect2(24, 18, 450, 84))
	level_badge = UI.label("LEVEL 1", Rect2(14, 13, 92, 28), heading, "", 15)
	level_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	level_badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	level_badge.add_theme_color_override("font_color", UI.NIGHT)
	var pill := glass(14, Color(0, 0, 0, 0), CELL_ON)
	pill.shadow_size = 0
	level_badge.add_theme_stylebox_override("normal", pill)
	level_name = UI.label("", Rect2(116, 6, 320, 40), heading, "HeadingLabel", 25)
	level_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	objective = UI.label("", Rect2(16, 48, 422, 28), heading, "MutedLabel", 16)
	objective.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS


func _build_gauge() -> void:
	var panel := _card(Rect2(490, 18, 300, 84))
	gauge = Control.new()
	gauge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.place(gauge, Rect2(0, 0, 300, 84), panel)
	gauge.draw.connect(_draw_gauge)
	gauge_label = UI.label("", Rect2(214, 8, 74, 36), panel, "HeadingLabel", 24)
	gauge_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	gauge_state = UI.label("", Rect2(60, 50, 230, 26), panel, "MutedLabel", 15)
	panel.tooltip_text = "Lantern charge. Darkness, wisps, splashes and tools drain it; lamplight recharges it."


func _draw_gauge() -> void:
	var amount := clampf(shown_battery / 100.0, 0.0, 1.0)
	var low := shown_battery <= 25.0
	var tint := CELL_LOW if low else CELL_ON
	var pulse := 1.0
	if low and not game.reduced_motion:
		pulse = 0.6 + sin(game.time * 6.0) * 0.4
	# Lantern glyph: a little cage with a flame whose size follows the charge.
	var c := Vector2(30, 34)
	gauge.draw_circle(c, 20, Color(tint, 0.12 * pulse))
	gauge.draw_rect(Rect2(c + Vector2(-9, -12), Vector2(18, 24)), Color(tint, 0.9), false, 2.0)
	gauge.draw_line(c + Vector2(-5, -16), c + Vector2(5, -16), Color(tint, 0.9), 2.0)
	gauge.draw_arc(c + Vector2(0, -16), 4, PI, TAU, 8, Color(tint, 0.9), 1.6)
	var flame := 3.0 + amount * 6.0
	gauge.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -flame), c + Vector2(flame * 0.55, 3), c + Vector2(0, 7), c + Vector2(-flame * 0.55, 3)]), Color(tint, pulse))
	# Ten cells. Partly full cells fill from the left.
	var cells := 10
	var x0 := 58.0
	var w := 14.0
	for i in cells:
		var rect := Rect2(x0 + i * (w + 1.8), 16, w, 22)
		gauge.draw_rect(rect, CELL_OFF)
		var fill := clampf(amount * cells - i, 0.0, 1.0)
		if fill > 0.0:
			gauge.draw_rect(Rect2(rect.position, Vector2(rect.size.x * fill, rect.size.y)), Color(tint, pulse if low else 1.0))
	# Trend arrows to the left of the state text.
	var a := Vector2(48, 63)
	if trend > 0:
		gauge.draw_colored_polygon(PackedVector2Array([a + Vector2(0, -6), a + Vector2(5, 2), a + Vector2(-5, 2)]), GREEN)
	elif trend < 0:
		gauge.draw_colored_polygon(PackedVector2Array([a + Vector2(0, 6), a + Vector2(5, -2), a + Vector2(-5, -2)]), CELL_LOW)
	else:
		gauge.draw_circle(a, 3, Color(UI.MUTED, 0.7))


func _build_collection() -> void:
	var panel := _card(Rect2(806, 18, 250, 84))
	var star := Control.new()
	star.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.place(star, Rect2(10, 8, 40, 40), panel)
	star.draw.connect(func(): _draw_star(star, Vector2(20, 20), 14.0 * (1.0 + _star_pop * 0.35), CELL_ON))
	star_label = UI.label("", Rect2(50, 8, 90, 40), panel, "HeadingLabel", 24)
	star_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	panel.tooltip_text = "Lantern stars in this level, and the memories Milo carries."
	memory_strip = Control.new()
	memory_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.place(memory_strip, Rect2(138, 8, 104, 40), panel)
	memory_strip.draw.connect(_draw_memories)
	UI.label("stars", Rect2(16, 52, 100, 24), panel, "MutedLabel", 14)
	UI.label("memories", Rect2(144, 52, 100, 24), panel, "MutedLabel", 14)
	UI.rule(Rect2(126, 14, 1, 56), panel, Color(EDGE, 0.35))


static func _draw_star(canvas: CanvasItem, center: Vector2, radius: float, color: Color, filled := true) -> void:
	var points := PackedVector2Array()
	for i in 10:
		var r := radius if i % 2 == 0 else radius * 0.45
		var angle := -PI / 2.0 + i * PI / 5.0
		points.append(center + Vector2(cos(angle), sin(angle)) * r)
	if filled:
		canvas.draw_colored_polygon(points, color)
	else:
		points.append(points[0])
		canvas.draw_polyline(points, color, 1.6, true)


func _draw_memories() -> void:
	for i in MEMORY_IDS.size():
		var have: bool = MEMORY_IDS[i] in game.progress.memories
		var c := Vector2(16 + i * 34, 20)
		var ink := UI.NIGHT if have else Color(UI.MUTED, 0.55)
		if have:
			memory_strip.draw_circle(c, 14, CELL_ON)
		else:
			memory_strip.draw_arc(c, 13, 0, TAU, 28, Color(UI.MUTED, 0.45), 1.6, true)
		match MEMORY_IDS[i]:
			"photograph":
				memory_strip.draw_rect(Rect2(c + Vector2(-7, -6), Vector2(14, 11)), ink, false, 1.6)
				memory_strip.draw_circle(c + Vector2(0, -1), 2.6, ink)
			"postcard":
				memory_strip.draw_rect(Rect2(c + Vector2(-7, -5), Vector2(14, 10)), ink, false, 1.6)
				memory_strip.draw_polyline(PackedVector2Array([c + Vector2(-7, -5), c + Vector2(0, 1), c + Vector2(7, -5)]), ink, 1.4, true)
			"song":
				memory_strip.draw_circle(c + Vector2(-2, 4), 3, ink)
				memory_strip.draw_line(c + Vector2(1, 4), c + Vector2(1, -7), ink, 1.6)
				memory_strip.draw_line(c + Vector2(1, -7), c + Vector2(6, -4), ink, 1.6)


func _build_buttons() -> void:
	var specs := [
		["map", "Garden map", func(): game.show_device("map")],
		["handheld", "Open the handheld (H / Y)", func(): game.show_device()],
		["pause", "Pause (Esc / Start)", func(): game.show_pause()],
	]
	var size := 70.0 if UI.compact else 56.0
	for i in specs.size():
		var spec: Array = specs[i]
		var b := Button.new()
		b.tooltip_text = spec[1]
		b.focus_mode = Control.FOCUS_NONE
		for state in ["normal", "hover", "pressed", "disabled", "focus"]:
			var box := glass(int(size / 2))
			if state == "hover":
				box.border_color = CELL_ON
			elif state == "pressed":
				box.bg_color = Color(0.2, 0.16, 0.3, 0.95)
			b.add_theme_stylebox_override(state, box)
		b.pressed.connect(spec[2])
		UI.place(b, Rect2((1072 + i * 64) if not UI.compact else (1046 + i * 72), 18, size, size), root)
		Juice.attach_button(b)
		var icon := Control.new()
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UI.place(icon, Rect2(0, 0, size, size), b)
		var kind: String = spec[0]
		icon.draw.connect(func(): _draw_button_icon(icon, kind, Vector2(size, size) / 2.0))
	minimap = Control.new()
	minimap.mouse_filter = Control.MOUSE_FILTER_STOP
	minimap.tooltip_text = "Mini-map: this level’s rooms are lit. Click for the full map."
	var holder := _card(Rect2(1072, 86 if not UI.compact else 96, 184, 76), 14)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.place(minimap, Rect2(0, 0, 184, 76), holder)
	minimap.gui_input.connect(func(event):
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			game.show_device("map"))
	minimap.draw.connect(_draw_minimap)


func _draw_button_icon(icon: Control, kind: String, c: Vector2) -> void:
	var ink := Color("fff0d1")
	match kind:
		"map":
			icon.draw_polyline(PackedVector2Array([c + Vector2(-11, -8), c + Vector2(-4, -11), c + Vector2(4, -8), c + Vector2(11, -11), c + Vector2(11, 8), c + Vector2(4, 11), c + Vector2(-4, 8), c + Vector2(-11, 11), c + Vector2(-11, -8)]), ink, 2.0, true)
			icon.draw_line(c + Vector2(-4, -11), c + Vector2(-4, 8), ink, 1.6, true)
			icon.draw_line(c + Vector2(4, -8), c + Vector2(4, 11), ink, 1.6, true)
		"handheld":
			icon.draw_rect(Rect2(c + Vector2(-10, -12), Vector2(20, 24)), ink, false, 2.0)
			icon.draw_rect(Rect2(c + Vector2(-6, -8), Vector2(12, 9)), Color(CELL_ON, 0.9))
			icon.draw_circle(c + Vector2(-4, 6), 2.2, ink)
			icon.draw_circle(c + Vector2(4, 6), 2.2, ink)
		"pause":
			icon.draw_rect(Rect2(c + Vector2(-7, -9), Vector2(5, 18)), ink)
			icon.draw_rect(Rect2(c + Vector2(2, -9), Vector2(5, 18)), ink)


## Garden schematic: the four rooms as plaques, this level's rooms lit, a pulsing dot on
## the current room, and the Moonpond crossing drawn once it is open.
const MINI_ROOMS := {
	"workshop": Rect2(10, 8, 54, 24),
	"courtyard": Rect2(10, 44, 54, 24),
	"pond": Rect2(72, 26, 44, 24),
	"archive": Rect2(124, 26, 52, 24),
}


func _draw_minimap() -> void:
	var progress = game.progress
	var rooms: Array = Levels.info(progress.level).rooms
	var font := ThemeDB.fallback_font
	var line := Color(UI.MUTED, 0.35)
	minimap.draw_line(MINI_ROOMS.workshop.get_center(), MINI_ROOMS.courtyard.get_center(), line, 2)
	minimap.draw_line(MINI_ROOMS.courtyard.get_center(), MINI_ROOMS.pond.get_center(), line, 2)
	minimap.draw_line(MINI_ROOMS.pond.get_center(), MINI_ROOMS.archive.get_center(), CELL_ON if progress.bridge else Color(line, 0.15), 2)
	for id in MINI_ROOMS:
		var rect: Rect2 = MINI_ROOMS[id]
		var active: bool = id in rooms
		var here: bool = String(game.room_id) == id
		var fill := Color(CELL_ON, 0.9) if here else (Color(0.3, 0.25, 0.45, 0.95) if active else Color(0.15, 0.13, 0.22, 0.9))
		minimap.draw_rect(rect, fill)
		minimap.draw_rect(rect, Color(CELL_ON, 0.8) if active else Color(1, 1, 1, 0.12), false, 1.2)
		var text: String = {"workshop": "Shop", "courtyard": "Garden", "pond": "Pond", "archive": "Archive"}[id]
		minimap.draw_string(font, rect.position + Vector2(0, 16), text, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 11, UI.NIGHT if here else (Color("fff0d1") if active else Color(1, 1, 1, 0.3)))
		if here and not game.reduced_motion:
			minimap.draw_arc(rect.get_center(), rect.size.x * 0.6 + sin(game.time * 4.0) * 2.0, 0, TAU, 32, Color(CELL_ON, 0.35), 1.5, true)


func _build_tools() -> void:
	var x := 210.0 if DisplayServer.is_touchscreen_available() else 24.0
	lens_pill = _tool_pill(Rect2(x, 736, 138, 44), "Lens", "L")
	speaker_pill = _tool_pill(Rect2(x + 150, 736, 160, 44), "Speaker", "M")


func _tool_pill(rect: Rect2, title: String, key: String) -> Control:
	var pill := Button.new()
	pill.focus_mode = Control.FOCUS_NONE
	pill.tooltip_text = "%s (%s)" % [title, key]
	pill.set_meta("title", title)
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		pill.add_theme_stylebox_override(state, glass(22))
	pill.pressed.connect(func(): game.toggle_lens() if title == "Lens" else game.toggle_speaker())
	UI.place(pill, rect, root)
	var icon := Control.new()
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.place(icon, Rect2(0, 0, rect.size.x, rect.size.y), pill)
	icon.draw.connect(func():
		var on: bool = game.lens_on if title == "Lens" else game.speaker_on
		var ink := UI.NIGHT if on else Color("fff0d1")
		if on:
			var box := glass(20, Color(0, 0, 0, 0), CELL_ON)
			box.shadow_size = 0
			icon.draw_style_box(box, Rect2(3, 3, rect.size.x - 6, rect.size.y - 6))
		var c := Vector2(24, rect.size.y / 2.0)
		if title == "Lens":
			icon.draw_arc(c + Vector2(-2, -2), 7, 0, TAU, 24, ink, 2.0, true)
			icon.draw_line(c + Vector2(3, 3), c + Vector2(9, 9), ink, 2.0, true)
		else:
			icon.draw_colored_polygon(PackedVector2Array([c + Vector2(-8, -4), c + Vector2(-4, -4), c + Vector2(2, -8), c + Vector2(2, 8), c + Vector2(-4, 4), c + Vector2(-8, 4)]), ink)
			for r in [5, 9]:
				icon.draw_arc(c + Vector2(2, 0), r, -0.8, 0.8, 10, ink, 1.5, true)
		var font := ThemeDB.fallback_font
		icon.draw_string(font, Vector2(42, rect.size.y / 2.0 + 6), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, ink)
		var key_x := rect.size.x - 30
		icon.draw_rect(Rect2(key_x, rect.size.y / 2.0 - 10, 20, 20), Color(ink, 0.6), false, 1.2)
		icon.draw_string(font, Vector2(key_x, rect.size.y / 2.0 + 5), key, HORIZONTAL_ALIGNMENT_CENTER, 20, 13, ink))
	return pill


func _build_card() -> void:
	card = Control.new()
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.place(card, Rect2(0, 270, 1280, 160), root)
	card_kicker = UI.label("", Rect2(0, 0, 1280, 36), card, "GoldLabel", 24)
	card_kicker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card_label = UI.label("", Rect2(0, 30, 1280, 90), card, "DisplayLabel", 64)
	card_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card_label.add_theme_color_override("font_shadow_color", Color(UI.NIGHT, 0.8))
	card_label.add_theme_constant_override("shadow_outline_size", 12)
	card_kicker.add_theme_color_override("font_shadow_color", Color(UI.NIGHT, 0.8))
	card_kicker.add_theme_constant_override("shadow_outline_size", 8)
	UI.rule(Rect2(490, 126, 300, 2), card, Color(UI.GOLD, 0.8))
	card.modulate.a = 0.0


func _build_touch() -> void:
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
		var battery: float = game.progress.battery
		var change := battery - _last_battery
		_last_battery = battery
		if game.mode == "play":
			if game.light_state == "lamp" and battery < 100.0:
				trend = 1
			elif change < -0.0001 or game.light_state == "dark":
				trend = -1
			else:
				trend = 0
		shown_battery = move_toward(shown_battery, battery, delta * 60.0)
		_star_pop = move_toward(_star_pop, 0.0, delta * 2.5)
		gauge.queue_redraw()
		minimap.queue_redraw()
		lens_pill.get_child(0).queue_redraw()
		speaker_pill.get_child(0).queue_redraw()
	if is_instance_valid(touch_knob) and game.player:
		touch_knob.position = Vector2(48, 48) + game.player.touch_axis * 39


## Lantern stars of the current level: [found, total].
func level_stars() -> Array[int]:
	var ids: Array = Levels.info(game.progress.level).stars
	var found := 0
	for id in ids:
		if id in game.progress.stars:
			found += 1
	return [found, ids.size()]


func refresh() -> void:
	if not is_instance_valid(level_name):
		return
	var progress = game.progress
	var info := Levels.info(progress.level)
	level_badge.text = "LEVEL %d" % (progress.level + 1)
	level_name.text = game.ROOM_NAMES[String(game.room_id)] if info.rooms.size() > 1 else String(info.name)
	objective.text = "•  " + game.current_objective()
	gauge_label.text = "%d%%" % ceili(progress.battery)
	gauge_label.add_theme_color_override("font_color", CELL_LOW if progress.battery <= 25 else Color("fff0d1"))
	var tools: Array[String] = []
	if game.lens_on: tools.append("lens")
	if game.speaker_on: tools.append("speaker")
	var state: String = {"lamp": "Recharging in lamplight", "dark": "Darkness drains the light"}.get(game.light_state, "Steady")
	if not tools.is_empty() and game.light_state != "lamp":
		state = "Draining · " + " + ".join(tools) + " on"
	gauge_state.text = state
	gauge_state.add_theme_color_override("font_color", GREEN if trend > 0 else (Color("f2b39f") if trend < 0 else UI.MUTED))
	var stars := level_stars()
	star_label.text = "%d/%d" % stars
	memory_strip.queue_redraw()
	lens_pill.visible = progress.lens
	speaker_pill.visible = progress.speaker
	if speaker_pill.visible and not lens_pill.visible:
		speaker_pill.position.x = lens_pill.position.x
	var show_prompt: bool = game.mode == "play" and not String(game.nearest).is_empty() and game.entities.has(String(game.nearest))
	if show_prompt and not prompt.visible:
		Juice.pop_in(prompt)
	prompt.visible = show_prompt
	if show_prompt:
		prompt.text = game.entities[String(game.nearest)].prompt


## Little celebration on the star counter when one is caught.
func star_caught() -> void:
	_star_pop = 1.0
	Juice.punch(star_label, 1.25)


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


func _show_card(kicker: String, title: String, hold := 1.2) -> void:
	card_kicker.text = kicker
	card_label.text = title
	var tween := create_tween()
	card.modulate.a = 0.0
	tween.tween_property(card, "modulate:a", 1.0, 0.4).set_delay(0.15)
	tween.tween_interval(hold)
	tween.tween_property(card, "modulate:a", 0.0, 0.7)


func show_room_card(title: String) -> void:
	_show_card("", title)


func show_level_card(index: int) -> void:
	_show_card("Level %d of %d" % [index + 1, Levels.count()], String(Levels.info(index).name), 1.8)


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
