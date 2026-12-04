class_name DialogueBalloon
extends Screen
## Portrait dialogue box driven by Dialogue Manager. Text types out letter by letter;
## interact / accept skips typing, then advances. Back skips the conversation.

const DialogueLabelScene := preload("res://addons/dialogue_manager/nodes/dialogue_label/dialogue_label.tscn")
const NAMES := {"Milo": "milo", "Nia": "nia", "Pip": "pip"}

var resource: Resource
var states: Array = []
var line: DialogueLine
var box: Panel
var portrait: TextureRect
var nameplate: Label
var text_label: DialogueLabel
var next_button: Button
var waiting := false
var _blip_count := 0
## Set before opening when the speakers stand low on screen, so the box doesn't hide them.
var at_top := false


func build() -> void:
	var box_y := 36.0 if at_top else 485.0
	box = UI.panel(Rect2(112, box_y, 1056, 270), self, "PaperPanel")
	UI.panel(Rect2(0, 0, 222, 270), box, "PlumPanel")
	portrait = UI.image(null, Rect2(14, -22, 196, 280), box)
	nameplate = UI.label("", Rect2(252, 17, 600, 46), box, "InkHeadingLabel")
	nameplate.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	UI.rule(Rect2(253, 66, 765, 1), box, Color("bfa888"))
	text_label = DialogueLabelScene.instantiate()
	text_label.skip_action = &""
	text_label.seconds_per_step = 0.018
	text_label.add_theme_color_override("default_color", UI.INK)
	text_label.add_theme_font_size_override("normal_font_size", 28 if UI.compact else 25)
	text_label.add_theme_font_override("normal_font", get_theme_default_font())
	UI.place(text_label, Rect2(252, 77, 764, 111), box)
	text_label.spoke.connect(_on_spoke)
	next_button = UI.button("Continue", Rect2(788, 187, 230, 58), box, advance)
	var skip := UI.button("Skip", Rect2(252, 195, 120, 46), box, finish)
	skip.tooltip_text = "Skip this conversation (Esc / B)"
	if not game.reduced_motion:
		box.position.y += -40 if at_top else 40
		box.modulate.a = 0.0
		var tween := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tween.tween_property(box, "position:y", box_y, 0.25)
		tween.tween_property(box, "modulate:a", 1.0, 0.2)
	focus_later(next_button)


func start(dialogue: Resource, cue: String, extra_states: Array) -> void:
	resource = dialogue
	states = extra_states
	_show(await Engine.get_singleton("DialogueManager").get_next_dialogue_line(resource, cue, states))


func _show(next_line: DialogueLine) -> void:
	if not is_inside_tree():
		return
	if next_line == null:
		_end()
		return
	line = next_line
	waiting = false
	var who: String = NAMES.get(line.character, "milo")
	var happy: bool = who != "milo" and game.progress.delivered
	portrait.texture = Art.portrait(who, 3 if happy else 0)
	nameplate.text = line.character
	next_button.text = "…"
	text_label.dialogue_line = line
	if game.test_mode or game.reduced_motion:
		text_label.text = line.text
		text_label.visible_ratio = 1.0
	else:
		Juice.punch(portrait, 1.04)
		text_label.type_out()
		await text_label.finished_typing
	waiting = true
	next_button.text = "Continue"


func advance() -> void:
	if line == null:
		return
	if not waiting and text_label.is_typing:
		text_label.skip_typing()
		return
	waiting = false
	_show(await Engine.get_singleton("DialogueManager").get_next_dialogue_line(resource, line.next_id, states))


## Close the conversation immediately.
func finish() -> void:
	line = null
	_end()


func _end() -> void:
	if game.mode == "dialogue" and game.screen == self:
		game.resume()


func _on_spoke(letter: String, _index: int, _speed: float) -> void:
	if letter.strip_edges().is_empty():
		return
	_blip_count += 1
	if _blip_count % 3 == 0:
		Sfx.ui(&"blip", randf_range(0.92, 1.08))


func _unhandled_input(event: InputEvent) -> void:
	if (event.is_action_pressed(&"interact") or event.is_action_pressed(&"ui_accept")) and not event.is_echo():
		get_viewport().set_input_as_handled()
		advance()
		return
	super(event)


func on_back() -> void:
	finish()
