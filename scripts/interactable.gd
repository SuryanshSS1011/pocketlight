@tool
class_name Interactable
extends Node2D
## Something Milo can walk up to and use. Place these in a room scene's Actors node.
## The game decides what happens from `id`; doors use `target_room` and `target_spawn`.

@export var id: StringName
## Text on the interaction prompt.
@export var prompt := ""
@export_enum("npc", "door", "prop", "memory", "echo", "battery", "puzzle", "secret") var kind := "prop":
	set(value):
		kind = value
		_rebuild()
## Index into the props sheet (see Art.PROP_REGIONS). -1 shows no prop art.
@export_range(-1, 5) var prop_index := -1:
	set(value):
		prop_index = value
		_rebuild()
## For kind "npc": "nia" or "pip".
@export var character := "":
	set(value):
		character = value
		_rebuild()

@export_group("Door")
@export var target_room: StringName
@export var target_spawn: StringName

var sprite: Sprite2D


func _ready() -> void:
	_rebuild()


func _rebuild() -> void:
	if not is_inside_tree():
		return
	if is_instance_valid(sprite):
		sprite.queue_free()
		sprite = null
	var texture: Texture2D
	var height := 0.0
	if kind == "npc" and not character.is_empty():
		texture = Art.cast_frame(character)
		height = 150.0
	elif prop_index >= 0:
		texture = Art.prop(prop_index)
		height = Art.PROP_HEIGHTS[prop_index]
	if texture == null:
		return
	sprite = Sprite2D.new()
	sprite.texture = texture
	sprite.scale = Vector2.ONE * height / texture.get_height()
	sprite.offset.y = -texture.get_height() * (0.41 if kind == "npc" else 0.38)
	add_child(sprite, false, Node.INTERNAL_MODE_FRONT)


func _process(_delta: float) -> void:
	if Engine.is_editor_hint() or not is_instance_valid(sprite) or Juice.reduced_motion:
		return
	var t := Time.get_ticks_msec() / 1000.0 + position.x * 0.01
	if kind in ["memory", "battery"]:
		sprite.position.y = sin(t * 2.4) * 3.0 - 2.0
	elif kind == "npc":
		var base := 150.0 / sprite.texture.get_height()
		sprite.scale = Vector2(base * (1.0 - sin(t * 2.0) * 0.006), base * (1.0 + sin(t * 2.0) * 0.012))


func set_expression(expression: int) -> void:
	if kind == "npc" and is_instance_valid(sprite):
		sprite.texture = Art.cast_frame(character, expression)


## Point the player walks toward to use this.
## Where Milo stands to use this. Characters are approached from the side Milo is on,
## so he stops beside them instead of walking into them.
func approach_point(from := Vector2.INF) -> Vector2:
	if kind == "npc":
		var side := -1.0 if from != Vector2.INF and from.x < position.x else 1.0
		return position + Vector2(side * 92.0, 6)
	return position + Vector2(0, 35)


## Screen-space hit test for clicks and taps.
func hit(point: Vector2) -> bool:
	if kind == "npc":
		return Rect2(position - Vector2(55, 155), Vector2(110, 175)).has_point(point)
	return point.distance_to(hit_center()) < 58


func hit_center() -> Vector2:
	return position - Vector2(0, 67 if kind == "npc" else 38)
