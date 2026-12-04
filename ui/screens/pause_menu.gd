class_name PauseMenu
extends Screen


func build() -> void:
	shade()
	var root := UI.panel(Rect2(400, 110, 480, 580), self)
	UI.label("A little breathing room", Rect2(28, 22, 420, 60), root, "TitleLabel", 36)
	var info := Levels.info(game.progress.level)
	UI.label("Level %d · %s" % [game.progress.level + 1, info.name], Rect2(28, 92, 420, 32), root, "GoldLabel", 20)
	UI.wrapped("Goal: %s." % info.goal, Rect2(28, 124, 424, 50), root, "BodyLabel", 18)
	var back := UI.button("Keep playing", Rect2(28, 186, 424, 52), root, func(): game.resume(), "AccentButton")
	UI.button("Restart level", Rect2(28, 250, 424, 52), root, func(): game.restart_level())
	UI.button("Choose level", Rect2(28, 314, 424, 52), root, func(): game.show_levels())
	UI.button("How to play", Rect2(28, 378, 206, 52), root, func(): game.show_guide())
	UI.button("Settings", Rect2(246, 378, 206, 52), root, func(): game.show_controls(false))
	UI.button("Return home", Rect2(28, 442, 424, 52), root, func(): game.show_title())
	UI.label("Progress saves after every discovery.", Rect2(28, 512, 425, 32), root, "MutedLabel")
	Juice.pop_in(root)
	focus_later(back)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"pause") and not event.is_echo():
		get_viewport().set_input_as_handled()
		game.resume()
		return
	super(event)
