class_name CircuitPuzzle
extends Screen
## Nia's workbench: turn three copper dials to point at their sockets.

const TARGETS := [1, 2, 1]
var faces: Array[Control] = []
var socket_labels: Array[Label] = []
var status: Label


func build() -> void:
	shade()
	var root := UI.panel(Rect2(240, 150, 800, 500), self)
	UI.label("Nia’s workbench", Rect2(32, 18, 730, 64), root, "TitleLabel")
	UI.label("Turn each copper dial until it points at its socket.", Rect2(32, 87, 736, 46), root, "BodyLabel", 23)
	var first: Button
	for i in 3:
		var index := i
		var cell := UI.button("", Rect2(106 + i * 202, 151, 184, 170), root, func(): rotate_dial(index))
		cell.tooltip_text = "Turn dial %d" % (i + 1)
		if i == 0:
			first = cell
		faces.append(UIArt.dial(cell, Vector2(92, 62), func(): return game.progress.circuit[index], TARGETS[i], func(): return game.progress.circuit[index] == TARGETS[index]))
		var socket := UI.label("", Rect2(12, 113, 160, 34), cell, "GoldLabel", 21)
		socket.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		socket_labels.append(socket)
	status = UI.label("", Rect2(32, 333, 736, 43), root, "MutedLabel", 21)
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_update_status()
	UI.button("Leave workbench", Rect2(240, 408, 320, 62), root, on_back)
	Juice.pop_in(root)
	focus_later(first)


func aligned() -> int:
	var count := 0
	for i in 3:
		if game.progress.circuit[i] == TARGETS[i]:
			count += 1
	return count


func rotate_dial(index: int) -> void:
	var solved: bool = game.progress.rotate(index)
	Sfx.play(&"dial_turn", 0.9 + index * 0.1)
	for face in faces:
		face.queue_redraw()
	Juice.punch(faces[index], 1.12)
	if solved:
		game.finish_circuit()
	else:
		_update_status()


func _update_status() -> void:
	status.text = "%d of 3 dials aligned." % aligned()
	for i in socket_labels.size():
		var done: bool = game.progress.circuit[i] == TARGETS[i]
		socket_labels[i].text = "Aligned" if done else ["Aim right", "Aim down", "Aim right"][i]
		socket_labels[i].theme_type_variation = &"BodyLabel" if done else &"GoldLabel"
