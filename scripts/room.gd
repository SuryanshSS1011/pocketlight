@tool
class_name Room
extends Node2D
## A single-screen location. Layout lives in the scene:
## - Background: the painted room art.
## - Obstacles: StaticBody2D nodes with rectangle shapes. Milo collides with them and
##   click-to-walk paths route around them.
## - Actors: y-sorted Interactables and decoration. Milo is added here at runtime.
## - Spawns: Marker2D nodes named for where Milo arrives from ("from_workshop").
##
## Nodes with the `requires_flag` metadata only appear once that progress flag is true.
## Obstacles with the `open_when_flag` metadata stop blocking once that flag is true.
## Obstacles with `low = true` (water, a bench) block walking but can be jumped over; their
## `surface` metadata ("water" or "stone") decides what happens if Milo lands in one.

## Physics layer for low obstacles. Milo ignores it while airborne.
const LOW_LAYER := 4

const CELL := 20
const GRID := Vector2i(64, 40)

@export var room_id: StringName
@export var display_name := ""
## Battery percent lost per second outside lamplight. 0 for safe rooms.
@export var darkness := 0.0
## Story flag that lights the room for good (no more darkness drain), e.g. "repaired".
@export var lit_by_flag := ""

@onready var actors: Node2D = $Actors
@onready var spawns: Node2D = $Spawns


func interactables() -> Array[Interactable]:
	var found: Array[Interactable] = []
	for child in actors.get_children():
		if child is Interactable and child.visible:
			found.append(child)
	return found


func find_interactable(id: StringName) -> Interactable:
	for child in actors.get_children():
		if child is Interactable and child.id == id:
			return child
	return null


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	for body in $Obstacles.get_children():
		if body is StaticBody2D and body.get_meta("low", false):
			body.collision_layer = LOW_LAYER


func lamps() -> Array[LampLight]:
	var found: Array[LampLight] = []
	for child in actors.get_children():
		if child is LampLight and child.visible:
			found.append(child)
	return found


func wisps() -> Array[ShadowWisp]:
	var found: Array[ShadowWisp] = []
	for child in actors.get_children():
		if child is ShadowWisp:
			found.append(child)
	return found


## Darkness drain right now, given story progress.
func darkness_for(state: Object) -> float:
	if lit_by_flag != "" and state != null and bool(state.get(lit_by_flag)):
		return 0.0
	return darkness


func in_lamplight(point: Vector2) -> bool:
	for lamp in lamps():
		if lamp.covers(point):
			return true
	return false


func music_stones() -> Array[MusicStone]:
	var found: Array[MusicStone] = []
	for child in actors.get_children():
		if child is MusicStone:
			found.append(child)
	return found


func stars() -> Array[LanternStar]:
	var found: Array[LanternStar] = []
	for child in actors.get_children():
		if child is LanternStar:
			found.append(child)
	return found


## The low obstacle (if any) containing a ground point, as [surface, rect].
func low_obstacle_at(point: Vector2, state: Object = null) -> Array:
	for body in $Obstacles.get_children():
		if not body is StaticBody2D or not body.get_meta("low", false) or _is_open(body, state):
			continue
		for shape in body.get_children():
			if shape is CollisionShape2D and shape.shape is RectangleShape2D and not shape.disabled:
				var size: Vector2 = shape.shape.size
				var rect := Rect2(body.position + shape.position - size / 2.0, size)
				if rect.has_point(point):
					return [String(body.get_meta("surface", "stone")), rect]
	return []


func spawn_point(spawn_name: StringName) -> Vector2:
	var marker := spawns.get_node_or_null(NodePath(spawn_name)) as Node2D
	if marker == null:
		marker = spawns.get_node_or_null(^"default") as Node2D
	return marker.position if marker else Vector2(640, 600)


## Show and enable nodes according to story flags (e.g. the pond bridge).
func apply_flags(state: Object) -> void:
	for node in find_children("*", "", true, false):
		if node.has_meta("requires_flag"):
			var on := bool(state.get(node.get_meta("requires_flag")))
			node.visible = on
			node.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED
		if node is ShadowWisp and node.gone_when_flag != "" and bool(state.get(node.gone_when_flag)):
			node.visible = false
		if node.has_meta("open_when_flag") and node is StaticBody2D:
			var open := _is_open(node, state)
			for shape in node.get_children():
				if shape is CollisionShape2D:
					shape.disabled = open


func _is_open(body: Node, state: Object) -> bool:
	return state != null and body.has_meta("open_when_flag") and bool(state.get(body.get_meta("open_when_flag")))


func obstacle_rects(state: Object = null) -> Array[Rect2]:
	var rects: Array[Rect2] = []
	for body in $Obstacles.get_children():
		if not body is StaticBody2D or _is_open(body, state):
			continue
		for shape in body.get_children():
			if shape is CollisionShape2D and shape.shape is RectangleShape2D:
				var size: Vector2 = shape.shape.size
				rects.append(Rect2(body.position + shape.position - size / 2.0, size))
	return rects


## Grid used for click-to-walk routes. Cells near obstacles are solid.
func build_navigation(state: Object = null) -> AStarGrid2D:
	var nav := AStarGrid2D.new()
	nav.region = Rect2i(Vector2i.ZERO, GRID)
	nav.cell_size = Vector2(CELL, CELL)
	nav.offset = Vector2(CELL, CELL) / 2.0
	nav.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	nav.update()
	var rects := obstacle_rects(state)
	for x in GRID.x:
		for y in GRID.y:
			var point := Vector2(x * CELL + CELL / 2.0, y * CELL + CELL / 2.0)
			for bounds in rects:
				if bounds.grow(12).has_point(point):
					nav.set_point_solid(Vector2i(x, y), true)
					break
	return nav
