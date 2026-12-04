class_name CircuitPuzzle
extends Screen
## Nia's workbench: a 4x3 grid of copper wire tiles. Click a tile to turn it a quarter.
## Power flows from the battery on the left through every tile whose wires meet, and the
## lantern on the right lights once a path reaches it. Powered wires glow, so the player
## can always see how far the current gets.

const Progress = preload("res://scripts/progress.gd")
const TILE := 108.0
const GAP := 8.0
const COPPER := Color("b9785a")
const COPPER_DARK := Color("5b3a33")
const LIVE := Color("ffd27a")

var tiles: Array[Button] = []
var faces: Array[Control] = []
var status: Label
var ends: Control
var solved := false
var grid_origin := Vector2(242, 150)


func build() -> void:
	shade()
	var root := UI.panel(Rect2(170, 70, 940, 660), self)
	UI.label("Nia’s workbench", Rect2(36, 18, 860, 60), root, "TitleLabel")
	UI.wrapped("Turn the copper tiles so the current can travel from the battery to the lantern. Glowing wires already carry power.", Rect2(36, 80, 860, 60), root, "BodyLabel", 20)
	ends = Control.new()
	ends.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.place(ends, Rect2(0, 0, 940, 660), root)
	ends.draw.connect(_draw_ends)
	var first: Button
	for i in Progress.WIRE_TYPES.size():
		var index := i
		var cell := Vector2i(i % Progress.GRID_W, i / Progress.GRID_W)
		var rect := Rect2(grid_origin + Vector2(cell) * (TILE + GAP), Vector2(TILE, TILE))
		var tile := UI.button("", rect, root, func(): rotate_tile(index))
		tile.custom_minimum_size = rect.size
		tile.size = rect.size
		tile.tooltip_text = "Turn tile %d" % (i + 1)
		var face := Control.new()
		face.mouse_filter = Control.MOUSE_FILTER_IGNORE
		face.pivot_offset = rect.size / 2.0
		UI.place(face, Rect2(Vector2.ZERO, rect.size), tile)
		face.draw.connect(func(): _draw_tile(face, index))
		tiles.append(tile)
		faces.append(face)
		if first == null:
			first = tile
	status = UI.label("", Rect2(36, 520, 868, 36), root, "MutedLabel", 20)
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UI.button("Leave workbench", Rect2(310, 570, 320, 58), root, on_back)
	_update_status()
	Juice.pop_in(root)
	focus_later(first)


func rotate_tile(index: int) -> void:
	if solved:
		return
	var closed: bool = game.progress.rotate_wire(index)
	Sfx.play(&"dial_turn", 0.9 + (index % 4) * 0.08)
	if not game.reduced_motion:
		faces[index].rotation = -PI / 2.0
		faces[index].create_tween().tween_property(faces[index], "rotation", 0.0, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_redraw()
	if closed:
		solved = true
		status.text = "The lantern flickers on!"
		if game.test_mode:
			game.finish_circuit()
			return
		Sfx.play(&"lens_on")
		await get_tree().create_timer(0.8).timeout
		if is_inside_tree():
			game.finish_circuit()
	else:
		_update_status()


func _redraw() -> void:
	for face in faces:
		face.queue_redraw()
	ends.queue_redraw()


func _update_status() -> void:
	var lit := game.progress.powered_wires().count(true)
	status.text = "No power yet. Start from the battery on the left." if lit == 0 else "Power reaches %d of %d tiles." % [lit, Progress.WIRE_TYPES.size()]


func _draw_tile(face: Control, index: int) -> void:
	var c := Vector2(TILE, TILE) / 2.0
	var open: int = game.progress.wire_openings(index)
	var live: bool = game.progress.powered_wires()[index]
	var ink := LIVE if live else COPPER
	face.draw_circle(c, TILE * 0.38, Color(0, 0, 0, 0.18))
	var dirs := {Progress.N: Vector2.UP, Progress.E: Vector2.RIGHT, Progress.S: Vector2.DOWN, Progress.W: Vector2.LEFT}
	for bit in dirs:
		if open & bit:
			var end: Vector2 = c + dirs[bit] * (TILE / 2.0 - 4)
			if live:
				face.draw_line(c, end, Color(LIVE, 0.25), 18, true)
			face.draw_line(c, end, COPPER_DARK, 12, true)
			face.draw_line(c, end, ink, 7, true)
	face.draw_circle(c, 9, COPPER_DARK)
	face.draw_circle(c, 6, ink)


## Battery on the left of the first row, lantern on the right of the last row.
func _draw_ends() -> void:
	var source := grid_origin + Vector2(-56, TILE / 2.0)
	var sink := grid_origin + Vector2(Progress.GRID_W * (TILE + GAP) - GAP + 56, (Progress.GRID_H - 1) * (TILE + GAP) + TILE / 2.0)
	var powered := game.progress.powered_wires()
	var lit_last: bool = game.progress.circuit_closed()
	# Battery
	ends.draw_line(source, source + Vector2(56, 0), LIVE if powered[0] else COPPER, 7, true)
	ends.draw_rect(Rect2(source + Vector2(-26, -34), Vector2(40, 68)), Color("3c3350"))
	ends.draw_rect(Rect2(source + Vector2(-26, -34), Vector2(40, 68)), COPPER, false, 2)
	ends.draw_rect(Rect2(source + Vector2(-14, -42), Vector2(16, 8)), COPPER)
	ends.draw_rect(Rect2(source + Vector2(-20, -4), Vector2(28, 32)), LIVE)
	# Lantern
	ends.draw_line(sink + Vector2(-56, 0), sink, LIVE if lit_last else COPPER, 7, true)
	if lit_last:
		for i in 4:
			ends.draw_circle(sink + Vector2(22, 0), 40 - i * 8, Color(LIVE, 0.12))
	ends.draw_circle(sink + Vector2(22, 0), 20, LIVE if lit_last else Color("3c3350"))
	ends.draw_arc(sink + Vector2(22, 0), 20, 0, TAU, 32, COPPER, 2, true)
	ends.draw_rect(Rect2(sink + Vector2(12, 18), Vector2(20, 10)), COPPER)
