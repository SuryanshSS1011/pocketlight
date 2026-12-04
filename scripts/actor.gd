extends CharacterBody2D
## Milo: movement from keyboard, gamepad, touch pad or a click-to-walk route.

var game: Node2D
var sprite: AnimatedSprite2D
var direction := 0
var route := PackedVector2Array()
var touch_axis := Vector2.ZERO
var phase := 0.0
var stalled_for := 0.0
var step_distance := 0.0
const STEP_LENGTH := 48.0
const WALK_SPEED := 185.0
const RUN_SPEED := 265.0
const ACCELERATION := 1750.0
const BRAKING := 2550.0

func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	collision_layer = 2
	collision_mask = 1
	var collision := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 13
	collision.shape = circle
	add_child(collision)
	sprite = AnimatedSprite2D.new()
	var atlas: Texture2D = load("res://assets/milo.png")
	var frames := SpriteFrames.new()
	frames.remove_animation("default")
	var cell := Vector2(atlas.get_width()/6.0,atlas.get_height()/4.0)
	for row in range(4):
		frames.add_animation(str(row))
		frames.set_animation_speed(str(row),9)
		for col in range(6):
			var frame := AtlasTexture.new()
			frame.atlas = atlas
			frame.region = Rect2(Vector2(col,row)*cell,cell)
			frames.add_frame(str(row),frame)
	sprite.sprite_frames = frames
	sprite.scale = Vector2.ONE*145.0/cell.y
	sprite.position.y = -58
	add_child(sprite)
	sprite.animation = "0"
	sprite.stop()

func _draw() -> void:
	draw_set_transform(Vector2.ZERO,0,Vector2(1,0.32))
	draw_circle(Vector2.ZERO,23,Color(0.04,0.08,0.13,0.32))
	draw_set_transform(Vector2.ZERO)

func _physics_process(delta: float) -> void:
	if game.mode != "play":
		velocity = Vector2.ZERO
		sprite.stop()
		return
	phase += delta
	var axis := Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	if touch_axis.length_squared() > axis.length_squared():
		axis = touch_axis
	var manual := axis.length() > 0.10
	var speed := RUN_SPEED if Input.is_action_pressed(&"run") else WALK_SPEED
	if manual:
		route.clear()
		game.pending = ""
		stalled_for = 0.0
	elif not route.is_empty():
		while not route.is_empty() and position.distance_to(route[0]) < 7:
			route.remove_at(0)
		if not route.is_empty():
			var remaining := position.distance_to(route[0])
			axis = position.direction_to(route[0])
			if route.size() == 1:
				speed = minf(speed,maxf(45.0,remaining*10.0))
	axis = axis.limit_length()
	var desired := axis*speed
	var rate := BRAKING if desired.length_squared() < velocity.length_squared() or desired.dot(velocity) < 0 else ACCELERATION
	velocity = velocity.move_toward(desired,rate*delta)
	var before := position
	move_and_slide()
	var actual := (position-before)/delta
	if not route.is_empty() and actual.length() < 15:
		stalled_for += delta
		if stalled_for > 0.35:
			route.clear()
			game.pending = ""
			game.toast("That path is blocked. Try another way.")
			stalled_for = 0.0
	else:
		stalled_for = 0.0
	if actual.length() > 13:
		step_distance += actual.length() * delta
		if step_distance >= STEP_LENGTH:
			step_distance = 0.0
			Sfx.play_variant(game.surface_at(position))
			if actual.length() > WALK_SPEED + 20:
				Juice.dust(get_parent(), position + Vector2(0, -2))
		if absf(actual.x) > absf(actual.y)*1.2 or (direction in [1,3] and absf(actual.x) >= absf(actual.y)*0.8):
			direction = 1 if actual.x>0 else 3
		else:
			direction = 0 if actual.y>0 else 2
		var facing := str(direction)
		if sprite.animation != facing or not sprite.is_playing(): sprite.play(facing)
		sprite.speed_scale = clampf(actual.length()/WALK_SPEED,0.55,1.55)
	else:
		sprite.stop()
		sprite.frame = 0
	var base_scale := 145.0/sprite.sprite_frames.get_frame_texture("0",0).get_height()
	sprite.scale.y = base_scale*(1+sin(phase*2)*0.006) if actual.length() <= 13 and not game.reduced_motion else base_scale


## Turn to look at a point (used when Milo starts a conversation or uses something).
func face(point: Vector2) -> void:
	var to := point - position
	if to.length() < 4:
		return
	direction = (1 if to.x > 0 else 3) if absf(to.x) > absf(to.y) else (0 if to.y > 0 else 2)
	sprite.play(str(direction))
	sprite.stop()
	sprite.frame = 0
