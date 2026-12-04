class_name FinaleScreen
extends Screen
## The finale, played after the beacon. The garden at night: a meteor shower falls, then
## every echo, Lantern Star and memory Milo found lights up as a star and the stars join
## into a constellation. Milo writes on the blank page, then the ending card opens.
## Fuller runs make a fuller sky. Skip (button, Esc, gamepad B) goes straight to the card.

## Constellation layout: a lantern shape, in order so the lines trace it.
const POINTS := [
	Vector2(640, 92), Vector2(600, 132), Vector2(680, 132), # handle: memories
	Vector2(548, 190), Vector2(732, 190), Vector2(640, 168), # shoulders: echoes
	Vector2(520, 262), Vector2(760, 262), Vector2(536, 336), Vector2(744, 336),
	Vector2(576, 392), Vector2(704, 392), Vector2(640, 410), Vector2(612, 270),
	Vector2(668, 300), # body: lantern stars
]
const LINES := [[0, 1], [0, 2], [1, 5], [2, 5], [1, 3], [2, 4], [3, 6], [4, 7], [6, 8],
	[7, 9], [8, 10], [9, 11], [10, 12], [11, 12], [5, 13], [13, 14], [14, 12]]
const NOTE := "Same place, next summer."

var _time := 0.0
var _meteors: Array[Dictionary] = []
var _lit: Array[bool] = []
var _shown := 0
var _sky: Control
var _caption: Label
var _note: Label
var _tally: Label
var _continue: Button
var _done := false


func build() -> void:
	_lit = _found_points()
	var night := UI.image(load("res://assets/courtyard.png"), Rect2(0, 0, 1280, 800), self)
	night.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	night.modulate = Color(0.30, 0.32, 0.55)
	# The three friends by the bench, lit by the lantern.
	var friends := [[Art.cast_frame("nia", 3), Rect2(40, 545, 130, 190)], [Art.atlas("milo", Rect2(0, 0, 256, 256)), Rect2(130, 560, 170, 180)], [Art.cast_frame("pip", 3), Rect2(265, 620, 110, 120)]]
	for f in friends:
		var figure := UI.image(f[0], f[1], self)
		figure.modulate = Color(0.62, 0.6, 0.85)
	_sky = Control.new()
	_sky.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sky.draw.connect(_draw_sky)
	add_child(_sky)
	_caption = UI.wrapped("That night, the whole garden comes out to watch the sky.", Rect2(140, 520, 1000, 60), self, "BodyLabel", 26)
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tally = UI.label(_tally_text(), Rect2(140, 440, 1000, 34), self, "GoldLabel", 21)
	_tally.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tally.modulate.a = 0.0
	_note = UI.label("", Rect2(140, 590, 1000, 70), self, "TaglineLabel", 40)
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_continue = UI.button("Continue", Rect2(490, 690, 300, 60), self, _finish, "AccentButton")
	_continue.visible = false
	var skip := UI.button("Skip", Rect2(1100, 30, 150, 50), self, _finish)
	skip.focus_mode = Control.FOCUS_NONE
	if Juice.reduced_motion:
		_shown = POINTS.size()


func _found_points() -> Array[bool]:
	var progress = game.progress
	var lit: Array[bool] = []
	for id in ["postcard", "song", "photograph"]:
		lit.append(id in progress.memories)
	for id in progress.ECHO_IDS:
		lit.append(id in progress.echoes)
	for id in progress.STAR_IDS:
		lit.append(id in progress.stars)
	return lit


func found_count() -> int:
	return _lit.count(true)


func _tally_text() -> String:
	var p = game.progress
	return "%d memories   •   %d of 3 echoes   •   %d of %d lantern stars" % [p.memories.size(), p.echoes.size(), p.stars.size(), p.STAR_IDS.size()]


func _process(delta: float) -> void:
	_time += delta
	# Meteor shower for the first few seconds, then a few stragglers.
	var rate := 7.0 if _time < 5.0 else 1.2
	if not Juice.reduced_motion and randf() < rate * delta:
		_meteors.append({"pos": Vector2(randf_range(200, 1400), randf_range(-40, 160)), "life": 0.0, "speed": randf_range(520, 820)})
	for m in _meteors:
		m.life += delta
		m.pos += Vector2(-0.62, 0.78) * m.speed * delta
	_meteors = _meteors.filter(func(m): return m.life < 1.3)
	# Constellation points light one by one after the shower starts.
	if _time > 3.0 and _shown < POINTS.size():
		var target := int((_time - 3.0) / 0.22) + 1
		while _shown < mini(target, POINTS.size()):
			if _lit[_shown]:
				Sfx.play(&"star")
			_shown += 1
	if _time > 3.0:
		_tally.modulate.a = minf(_tally.modulate.a + delta, 1.0)
	if _time > 7.0 and _caption.text.begins_with("That night"):
		_caption.text = "Milo opens his old sketchbook to the blank page he left, and writes:"
	if _time > 8.0:
		var letters := clampi(int((_time - 8.0) * 14.0), 0, NOTE.length())
		_note.text = "“" + NOTE.substr(0, letters) + ("”" if letters == NOTE.length() else "")
		if letters == NOTE.length() and not _continue.visible:
			_continue.visible = true
			_continue.grab_focus()
	_sky.queue_redraw()


func _draw_sky() -> void:
	# Sky deepening toward the top.
	_sky.draw_rect(Rect2(0, 0, 1280, 800), Color(0.04, 0.03, 0.12, 0.35))
	var top := PackedColorArray([Color(0.05, 0.04, 0.16, 0.85), Color(0.05, 0.04, 0.16, 0.85), Color(0.1, 0.08, 0.25, 0.0), Color(0.1, 0.08, 0.25, 0.0)])
	_sky.draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(1280, 0), Vector2(1280, 480), Vector2(0, 480)]), top)
	# Background twinkle.
	for i in 70:
		var p := Vector2(fmod(i * 197.3, 1280.0), fmod(i * 83.7, 430.0))
		var tw := 0.5 + 0.5 * sin(_time * 1.7 + i)
		_sky.draw_circle(p, 1.2, Color(1, 0.96, 0.85, 0.25 + 0.35 * tw))
	for m in _meteors:
		var fade: float = 1.0 - m.life / 1.3
		var tail: Vector2 = m.pos - Vector2(-0.62, 0.78) * 170.0
		_sky.draw_line(tail, m.pos, Color(1, 0.9, 0.7, 0.0), 3.0, true)
		_sky.draw_line(tail.lerp(m.pos, 0.5), m.pos, Color(1, 0.92, 0.75, 0.8 * fade), 2.6, true)
		_sky.draw_circle(m.pos, 2.6, Color(1, 0.97, 0.88, fade))
	# Constellation lines between lit, shown points.
	for pair in LINES:
		var a: int = pair[0]
		var b: int = pair[1]
		if a < _shown and b < _shown and _lit[a] and _lit[b]:
			_sky.draw_line(POINTS[a], POINTS[b], Color(0.96, 0.77, 0.42, 0.55), 2.0, true)
	for i in _shown:
		var p: Vector2 = POINTS[i]
		if _lit[i]:
			var glow := 1.0 + 0.12 * sin(_time * 3.0 + i)
			_sky.draw_circle(p, 16 * glow, Color(1, 0.82, 0.48, 0.14))
			_sky.draw_circle(p, 5.5, Color("fff1c4"))
		else:
			_sky.draw_arc(p, 4.0, 0, TAU, 12, Color(0.8, 0.78, 0.95, 0.35), 1.2, true)


func _finish() -> void:
	if _done:
		return
	_done = true
	game.show_ending_card()


func on_back() -> void:
	_finish()
