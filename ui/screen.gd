class_name Screen
extends Control
## Base for full-screen overlays (menus, puzzles, the handheld). The game opens one at a
## time with Game.open_screen(); play is paused while a screen is up.

var game: Game


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


## Override to lay out the screen. Called once after `game` is set.
func build() -> void:
	pass


## Called for the "back" action (Escape / gamepad B). Default returns to play.
func on_back() -> void:
	game.resume()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"back") and not event.is_echo():
		get_viewport().set_input_as_handled()
		Sfx.ui(&"back")
		on_back()


## Add a dimmed backdrop. Most screens call this first.
func shade(alpha := 0.66) -> void:
	var backdrop := ColorRect.new()
	backdrop.color = Color(0.025, 0.045, 0.065, alpha)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)


func focus_later(control: Control) -> void:
	Juice.quiet_until_frame = Engine.get_process_frames() + 3
	var id := control.get_instance_id()
	(func():
		var target := instance_from_id(id) as Control
		if target and target.is_inside_tree() and target.is_visible_in_tree():
			target.grab_focus()).call_deferred()
