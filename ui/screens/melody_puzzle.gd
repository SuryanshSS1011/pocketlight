class_name MelodyPuzzle
extends Screen
## The archive pedestal: listen to (or watch) three notes, then repeat them.

const NAMES := ["Low", "Middle", "High"]
const PITCH := [0.7, 1.0, 1.45]
const MELODY: Array = preload("res://scripts/progress.gd").MELODY
var keys: Array[Button] = []
var status: Label
var previewing := false


func build() -> void:
	shade()
	game.progress.notes.clear()
	var root := UI.panel(Rect2(225, 135, 830, 530), self)
	UI.label("The archive remembers a song.", Rect2(32, 20, 760, 60), root, "TitleLabel", 39)
	UI.wrapped("Play the recording, then repeat the notes in order.\nWatch the lights or listen for each pitch.", Rect2(32, 105, 760, 85), root, "BodyLabel", 22)
	for i in 3:
		var note := i
		var key := UI.button(NAMES[i], Rect2(65 + i * 240, 198, 220, 123), root, func(): press(note))
		var height := 10.0 + i * 11.0
		UI.rule(Rect2(39, 88 - height, 5, height), key, UI.GOLD)
		var shortcut := UI.label(str(i + 1), Rect2(182, 84, 28, 28), key, "MutedLabel")
		shortcut.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		keys.append(key)
	status = UI.label("The recording is ready.", Rect2(32, 347, 760, 45), root, "MutedLabel", 21)
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var listen := UI.button("Play recording", Rect2(65, 426, 330, 52), root, preview)
	UI.button("Step away", Rect2(433, 426, 330, 52), root, on_back)
	Juice.pop_in(root)
	focus_later(listen)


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
	for i in MELODY.size():
		var note: int = MELODY[i]
		var key := keys[note]
		key.modulate = Color("f8df94")
		key.text = "♪ " + NAMES[note]
		status.text = "Recording · %d of 3" % (i + 1)
		play_note(note)
		await get_tree().create_timer(0.65).timeout
		if not is_inside_tree():
			return
		key.modulate = Color.WHITE
		key.text = NAMES[note]
	previewing = false
	status.text = "Your turn. Repeat the three notes."


func press(note: int) -> void:
	if previewing:
		return
	play_note(note)
	var result: int = game.progress.press_note(note)
	if result < 0:
		status.text = "That note didn’t match. Play the recording or try again."
		_wobble()
	elif result == 0:
		status.text = "The melody is taking shape: %d / 3 notes" % game.progress.notes.size()
	else:
		game.finish_melody()


func _wobble() -> void:
	if game.reduced_motion:
		return
	var tween := status.create_tween()
	var x := status.position.x
	for offset in [8, -6, 4, 0]:
		tween.tween_property(status, "position:x", x + offset, 0.05)
