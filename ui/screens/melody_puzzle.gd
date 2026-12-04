class_name MelodyPuzzle
extends Screen
## The archive pedestal: Nia's song comes back in three growing rounds (3, 4, then 5
## notes). Each round plays the recording, then the player echoes it. A wrong note
## restarts the round and the archive's dark drinks a little of the lantern's charge.

const Progress = preload("res://scripts/progress.gd")
const NAMES := ["Low", "Middle", "High"]
const PITCH := [0.7, 1.0, 1.45]
const COLORS := [Color("8fb7ff"), Color("b6f0c8"), Color("ffd27a")]
var keys: Array[Button] = []
var status: Label
var round_label: Label
var track: Control
var listen: Button
var previewing := false
## Index of the note lit during the recording (-1 when none).
var playing_index := -1


func build() -> void:
	shade()
	game.progress.notes.clear()
	var root := UI.panel(Rect2(205, 95, 870, 610), self)
	UI.label("The archive remembers a song", Rect2(36, 18, 800, 60), root, "TitleLabel", 38)
	UI.wrapped("Listen to the recording, then echo it back. Each round the song grows by a note. Watch the lights or follow the pitch.", Rect2(36, 82, 800, 60), root, "BodyLabel", 20)
	round_label = UI.label("", Rect2(36, 150, 800, 32), root, "GoldLabel", 22)
	round_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	track = Control.new()
	track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.place(track, Rect2(135, 188, 600, 50), root)
	track.draw.connect(_draw_track)
	for i in 3:
		var note := i
		var key := UI.button(NAMES[i], Rect2(75 + i * 245, 256, 225, 130), root, func(): press(note))
		var height := 10.0 + i * 11.0
		UI.rule(Rect2(39, 92 - height, 6, height), key, COLORS[i])
		var shortcut := UI.label(str(i + 1), Rect2(186, 90, 28, 28), key, "MutedLabel")
		shortcut.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		keys.append(key)
	status = UI.label("Press Play recording to hear round 1.", Rect2(36, 405, 800, 40), root, "MutedLabel", 20)
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	listen = UI.button("Play recording", Rect2(75, 470, 350, 58), root, preview, "AccentButton")
	UI.button("Step away", Rect2(445, 470, 350, 58), root, on_back)
	UI.label("Wrong notes cost a little charge.", Rect2(36, 548, 800, 30), root, "MutedLabel", 16).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_update_round()
	Juice.pop_in(root)
	focus_later(listen)


func round_length() -> int:
	return Progress.ROUNDS[game.progress.melody_round]


func _update_round() -> void:
	round_label.text = "Round %d of %d  ·  %d notes" % [game.progress.melody_round + 1, Progress.ROUNDS.size(), round_length()]
	track.queue_redraw()


## One bead per note of this round: filled as the player echoes, lit during playback.
func _draw_track() -> void:
	var count := round_length()
	var spacing := 64.0
	var start := 300.0 - (count - 1) * spacing / 2.0
	for i in count:
		var c := Vector2(start + i * spacing, 25)
		var echoed: bool = i < game.progress.notes.size()
		var lit := i == playing_index
		var tint: Color = COLORS[Progress.SONG[i]] if (echoed or lit) else Color(1, 1, 1, 0.25)
		if lit:
			track.draw_circle(c, 20, Color(tint, 0.25))
		track.draw_circle(c, 13, tint if (echoed or lit) else Color(0, 0, 0, 0.25))
		track.draw_arc(c, 13, 0, TAU, 28, Color(tint, 0.9), 2.0, true)
		if i < count - 1:
			track.draw_line(c + Vector2(15, 0), c + Vector2(spacing - 15, 0), Color(1, 1, 1, 0.15), 2.0)


func _unhandled_input(event: InputEvent) -> void:
	for i in 3:
		if event.is_action_pressed([&"note_low", &"note_middle", &"note_high"][i]):
			get_viewport().set_input_as_handled()
			press(i)
			return
	super(event)


func play_note(note: int) -> void:
	var id: StringName = [&"note_low", &"note_middle", &"note_high"][note]
	if Sfx.stream(id):
		Sfx.play(id)
	else:
		Sfx.play(&"note", PITCH[note])
	Juice.punch(keys[note], 1.06)


func preview() -> void:
	if previewing:
		return
	previewing = true
	game.progress.notes.clear()
	for i in round_length():
		var note: int = Progress.SONG[i]
		var key := keys[note]
		key.modulate = COLORS[note].lightened(0.3)
		key.text = "♪ " + NAMES[note]
		playing_index = i
		track.queue_redraw()
		status.text = "Recording · note %d of %d" % [i + 1, round_length()]
		play_note(note)
		await get_tree().create_timer(0.6).timeout
		if not is_inside_tree():
			return
		key.modulate = Color.WHITE
		key.text = NAMES[note]
	playing_index = -1
	track.queue_redraw()
	previewing = false
	status.text = "Your turn. Echo all %d notes." % round_length()


func press(note: int) -> void:
	if previewing:
		return
	play_note(note)
	var result: int = game.progress.press_note(note)
	track.queue_redraw()
	match result:
		-1:
			if game.melody_miss():
				return
			status.text = "That note slipped. Play the recording and try round %d again." % (game.progress.melody_round + 1)
			_wobble()
		0:
			status.text = "%d of %d notes" % [game.progress.notes.size(), round_length()]
		2:
			Sfx.play(&"echo_found")
			_update_round()
			status.text = "Round cleared! The song grows longer. Play the recording."
			focus_later(listen)
		1:
			game.finish_melody()


func _wobble() -> void:
	if game.reduced_motion:
		return
	var tween := status.create_tween()
	var x := status.position.x
	for offset in [8, -6, 4, 0]:
		tween.tween_property(status, "position:x", x + offset, 0.05)
