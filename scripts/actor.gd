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
## Jump: a quick hop. Milo stays on the ground plane for collisions; only his height changes.
const JUMP_SPEED := 520.0
const GRAVITY := 1900.0
const JUMP_BUFFER := 0.12
var height := 0.0
var vertical_speed := 0.0
var squash := Vector2.ONE
var _jump_queued_for := 0.0
## Where the current jump started, so a bad landing (in water) can return Milo there.
var takeoff := Vector2.ZERO
## Seconds of safety after a shadow wisp hit (Milo blinks).
var hurt_for := 0.0
## Seconds left on Pip's boost: the next jump goes much higher.
var boost_for := 0.0
const BOOST := 1.5

var _squash_tween: Tween

func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	collision_layer = 2
	collision_mask = 1 | Room.LOW_LAYER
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
	# The shadow stays on the ground and shrinks and fades as Milo rises.
	var lift := clampf(height / 70.0, 0.0, 1.0)
	draw_set_transform(Vector2.ZERO,0,Vector2(1.0 - lift * 0.35,0.32 * (1.0 - lift * 0.35)))
	draw_circle(Vector2.ZERO,23,Color(0.04,0.08,0.13,0.38 - lift * 0.1))
	draw_set_transform(Vector2.ZERO)

func _physics_process(delta: float) -> void:
	if game.mode != "play":
		velocity = Vector2.ZERO
		sprite.stop()
		return
	phase += delta
	_update_jump(delta)
	boost_for = maxf(boost_for - delta, 0.0)
	if hurt_for > 0.0:
		hurt_for = maxf(hurt_for - delta, 0.0)
		sprite.modulate.a = 0.45 if fmod(hurt_for, 0.2) < 0.1 and hurt_for > 0.0 else 1.0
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
	if is_airborne():
		# Hold a stride frame in the air, but still turn with the steering.
		if actual.length() > 13:
			_update_facing(actual)
		sprite.pause()
	elif actual.length() > 13:
		step_distance += actual.length() * delta
		if step_distance >= STEP_LENGTH:
			step_distance = 0.0
			Sfx.play_variant(game.surface_at(position))
			if actual.length() > WALK_SPEED + 20:
				Juice.dust(get_parent(), position + Vector2(0, -2))
		_update_facing(actual)
		if not sprite.is_playing(): sprite.play(str(direction))
		sprite.speed_scale = clampf(actual.length()/WALK_SPEED,0.55,1.55)
	else:
		sprite.stop()
		sprite.frame = 0
	var base_scale := 145.0/sprite.sprite_frames.get_frame_texture("0",0).get_height()
	var breathe := 1.0 + sin(phase*2)*0.006 if actual.length() <= 13 and not game.reduced_motion and not is_airborne() else 1.0
	sprite.scale = Vector2(base_scale * squash.x, base_scale * breathe * squash.y)
	sprite.position.y = -58 - height


func _update_facing(actual: Vector2) -> void:
	if absf(actual.x) > absf(actual.y)*1.2 or (direction in [1,3] and absf(actual.x) >= absf(actual.y)*0.8):
		direction = 1 if actual.x>0 else 3
	else:
		direction = 0 if actual.y>0 else 2
	if sprite.animation != str(direction):
		var frame := sprite.frame
		sprite.animation = str(direction)
		sprite.frame = frame


## Shoved away from a shadow wisp, with a moment of safety.
func knock_back(away: Vector2) -> void:
	var dir := away.normalized() if away.length() > 1.0 else Vector2.DOWN
	velocity = dir * 420.0
	route.clear()
	game.pending = &""
	hurt_for = 1.2
	_set_squash(Vector2(1.2, 0.82), 0.3)


func is_airborne() -> bool:
	return height > 0.0 or vertical_speed > 0.0


## Hop. A press just before landing is remembered so quick repeated jumps feel responsive.
func jump() -> void:
	if game.mode != "play":
		return
	if is_airborne():
		_jump_queued_for = JUMP_BUFFER
		return
	vertical_speed = JUMP_SPEED * (BOOST if boost_for > 0.0 else 1.0)
	if boost_for > 0.0:
		boost_for = 0.0
		game.boost_used()
	_jump_queued_for = 0.0
	takeoff = position
	Sfx.play(&"jump", randf_range(0.95, 1.06), -6.0)
	_set_squash(Vector2(0.86, 1.16), 0.16)


func _update_jump(delta: float) -> void:
	_jump_queued_for = maxf(_jump_queued_for - delta, 0.0)
	if not is_airborne():
		return
	vertical_speed -= GRAVITY * delta
	height += vertical_speed * delta
	# In the air Milo sails over low obstacles; _land() decides if he came down in one.
	collision_mask = 1
	queue_redraw()
	if height <= 0.0:
		height = 0.0
		vertical_speed = 0.0
		queue_redraw()
		_land()


func _land() -> void:
	collision_mask = 1 | Room.LOW_LAYER
	var hazard: Array = game.room.low_obstacle_at(position, game.progress) if game.room else []
	if not hazard.is_empty():
		game.bad_landing(String(hazard[0]), position)
		position = takeoff
		velocity = Vector2.ZERO
		route.clear()
		_jump_queued_for = 0.0
		_set_squash(Vector2(1.1, 0.9), 0.25)
		return
	game.player_landed(position)
	Sfx.play_variant(game.surface_at(position), 0.06, -3.0)
	Juice.dust(get_parent(), position + Vector2(-10, -2))
	Juice.dust(get_parent(), position + Vector2(10, -2))
	_set_squash(Vector2(1.18, 0.84), 0.2)
	if _jump_queued_for > 0.0:
		jump.call_deferred()


func _set_squash(peak: Vector2, back_after: float) -> void:
	if game.reduced_motion:
		return
	if _squash_tween:
		_squash_tween.kill()
	squash = peak
	_squash_tween = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_squash_tween.tween_property(self, "squash", Vector2.ONE, back_after)


## Turn to look at a point (used when Milo starts a conversation or uses something).
func face(point: Vector2) -> void:
	var to := point - position
	if to.length() < 4:
		return
	direction = (1 if to.x > 0 else 3) if absf(to.x) > absf(to.y) else (0 if to.y > 0 else 2)
	sprite.play(str(direction))
	sprite.stop()
	sprite.frame = 0
