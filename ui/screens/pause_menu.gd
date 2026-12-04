class_name PauseMenu
extends Screen


func build() -> void:
	shade()
	var root := UI.panel(Rect2(400, 165, 480, 470), self)
	UI.label("A little breathing room", Rect2(28, 22, 420, 60), root, "TitleLabel", 36)
	UI.label("Your memories are safe.", Rect2(28, 100, 420, 40), root, "BodyLabel")
	var back := UI.button("Continue exploring", Rect2(28, 166, 424, 52), root, func(): game.resume(), "AccentButton")
	UI.button("Settings", Rect2(28, 236, 424, 52), root, func(): game.show_controls(false))
	UI.button("Return home", Rect2(28, 306, 424, 52), root, func(): game.show_title())
	UI.label("Progress saves after every discovery.", Rect2(28, 391, 425, 32), root, "MutedLabel")
	Juice.pop_in(root)
	focus_later(back)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"pause") and not event.is_echo():
		get_viewport().set_input_as_handled()
		game.resume()
		return
	super(event)
