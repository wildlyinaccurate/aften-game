class_name Burrow
extends WoodlandRoom

const BACKDROP := preload("res://artwork/woodland/burrow.png")
const SHUTTER := preload("res://artwork/woodland/shutter.png")
const RAMP := preload("res://artwork/woodland/ramp.png")
const NEST := preload("res://artwork/woodland/nest.png")
const BALL := preload("res://artwork/woodland/ball.png")
const LEDGE := Vector2(480, 272)
const WIDTH := 160.0
const FAR_SIDE := LEDGE.x + WIDTH
const LIFT := 128.0
const PERIOD := 3.6
const REST := 1.5
const RISE := 0.14
const HOLD := 0.26
const FALL := 0.5
const TOP := REST + RISE
const DROP := TOP + HOLD
const CLOSED := DROP + FALL
const DOOR_HEIGHT := 156.0
const CHAIN_X := [LEDGE.x + 20, FAR_SIDE - 24]
const LINK_SPACING := 14
const LINK_SIZE := Vector2(8, 12)
const LINK_EDGE := Color("110f22")
const LINK_METAL := Color("926333")
const LINK_GLEAM := Color("ddac5b")
const OVERHANG := 8.0
const PENETRATION := 4.0
const PAW := Vector2(718, LEDGE.y)
const FOOT := Vector2(272, FLOOR_Y)
const RAMP_TIME := 0.34
const RAMP_THICKNESS := 16.0
const RAMP_HEIGHT := 36.0
const RAMP_LIP := 4.0
const NEST_AT := Vector2(884, LEDGE.y)
const NEST_SIZE := Vector2(134, 84)
const BALL_RADIUS := 14.0
const ROLL_TIME := 1.4
const ROLL_END := Vector2(772, LEDGE.y - BALL_RADIUS)
const ROLL_START := NEST_AT - Vector2(0, 30)
const BOUNCE := 42.0
const FETCH_DISTANCE := 66.0
const BALL_LAYER := 4
const SITTING_DISTANCE := 62.0
const STOP_DISTANCE := 2.0

var clearance := 0.0
var ramp: StaticBody2D
var deployed := 0.0
var ball_time := 0.0
var ball := Sprite2D.new()
var fetched_by: TrailDog
var companion_x := 0.0
var _phase := 0.0


func build() -> void:
	title = "The Burrow"
	backdrop(BACKDROP)
	bank(0, LEDGE.x)
	bank(LEDGE.x, SIZE.x, LEDGE.y)
	block(Rect2(LEDGE.x, LEDGE.y, SIZE.x - LEDGE.x, SIZE.y - LEDGE.y))
	plate = PAW
	ramp = block(Rect2(FOOT, Vector2(FOOT.distance_to(LEDGE), RAMP_THICKNESS)), true)
	ramp.rotation = FOOT.angle_to_point(LEDGE)
	ramp.collision_layer = 0
	ball.texture = BALL
	ball.scale = Vector2.ONE * BALL_RADIUS * 2.0 / BALL.get_size()
	ball.z_index = BALL_LAYER
	ball.visible = false
	add_child(ball)
	guide = LEDGE


func move_scenery(motion: float) -> void:
	if latched:
		clearance = move_toward(clearance, LIFT, LIFT * motion / RISE)

		return

	var previous := _phase
	_phase = fposmod(clock.elapsed, PERIOD)

	if previous < REST and _phase >= REST:
		sound.emit(&"shutter")

	if previous < CLOSED and _phase >= CLOSED:
		sound.emit(&"close")

	clearance = LIFT * minf(
		clampf((_phase - REST) / RISE, 0.0, 1.0),
		clampf((CLOSED - _phase) / FALL, 0.0, 1.0)
	)


func move_dog(dog: TrailDog, delta: float, player: PlayerSlot) -> void:
	if not fetched_by or dog == fetched_by:
		super.move_dog(dog, delta, player)

		return

	var distance := companion_x - dog.position.x
	var walk := signf(distance)

	if absf(distance) < STOP_DISTANCE:
		dog.sit()
		walk = 0.0

	dog.advance(delta, walk, false, false)


func check_puzzle(delta: float) -> void:
	if fetched_by:
		return

	if not latched:
		for dog in dogs:
			_guard_shutter(dog)

		check_plate()
		guide = plate if charlie.position.x > LEDGE.x else LEDGE

	if latched:
		if deployed < 1.0:
			deployed = minf(1.0, deployed + delta / RAMP_TIME)

			if deployed == 1.0:
				ramp.collision_layer = 1

		guide = FOOT if eve.position.y > LEDGE.y + SURFACE_TOLERANCE else PAW

		if ball_time > 0.0 or (_arrived(eve) and _arrived(charlie)):
			_roll_ball(delta)


func _guard_shutter(dog: TrailDog) -> void:
	var left := LEDGE.x - dog.size.x * 0.5 - OVERHANG
	var right := FAR_SIDE + dog.size.x * 0.5

	if dog.position.x <= left or dog.position.x >= right:
		return

	if dog.position.y - dog.size.y >= LEDGE.y - clearance:
		return

	if dog.position.x > right - PENETRATION and dog.velocity.x < 0.0:
		dog.position.x = right
		dog.velocity.x = 0.0

		return

	var caught := dog.position.x - left > OVERHANG + PENETRATION
	dog.position.x = left
	dog.velocity.x = minf(0.0, dog.velocity.x)

	if caught:
		dog.rebound()
		burst.emit(dog.position, TIME_COLOUR)


func _arrived(dog: TrailDog) -> bool:
	return dog.is_on_floor() and dog.position.x >= FAR_SIDE


func _roll_ball(delta: float) -> void:
	if ball_time == 0.0:
		ball.visible = true
		sound.emit(&"reveal")
		burst.emit(ROLL_START, GOLD)

	ball_time = minf(ROLL_TIME, ball_time + delta)
	var progress := ball_time / ROLL_TIME
	ball.position = ROLL_START.lerp(ROLL_END, ease(progress, 0.6))
	ball.position.y -= BOUNCE * absf(sin(progress * PI * 2.0)) * (1.0 - progress)
	ball.rotation = -TAU * progress
	guide = ball.position
	can_fetch = ball_time == ROLL_TIME


func fetch(dog: TrailDog) -> bool:
	if not can_fetch or not _arrived(dog) or dog.position.distance_to(ball.position) > FETCH_DISTANCE:
		return false

	fetched_by = dog
	var companion := charlie if dog.is_eve else eve
	var side := -1 if companion.position.x <= dog.position.x else 1
	companion_x = dog.position.x + SITTING_DISTANCE * side
	can_fetch = false
	ball.visible = false
	dog.fetch()
	guide = dog.position
	burst.emit(dog.position, GOLD)
	sound.emit(&"fetch")

	return true


func _draw_shutter() -> void:
	var top := roundf(LEDGE.y - clearance - DOOR_HEIGHT)

	for x in CHAIN_X:
		for y in range(int(top) + LINK_SPACING, -LINK_SPACING, -LINK_SPACING):
			var link := Rect2(Vector2(x, y) - LINK_SIZE * 0.5, LINK_SIZE)
			draw_rect(link.grow(1), LINK_EDGE, false, 3)
			draw_rect(link, LINK_METAL, false, 2)
			draw_rect(Rect2(link.position, Vector2(2, 6)), LINK_GLEAM)
			draw_rect(Rect2(x - 2, y - 10, 4, 7), LINK_EDGE)
			draw_rect(Rect2(x - 1, y - 10, 2, 6), LINK_GLEAM)

	draw_texture_rect(SHUTTER, Rect2(LEDGE.x - OVERHANG, top, WIDTH + OVERHANG, DOOR_HEIGHT), false)


func _draw() -> void:
	_draw_shutter()
	draw_plate()
	draw_texture_rect(NEST, Rect2(NEST_AT - NEST_SIZE * Vector2(0.5, 0.9), NEST_SIZE), false)

	if deployed > 0.0:
		var tilt := lerpf(-PI * 0.5, ramp.rotation, ease(deployed, 0.3))
		draw_set_transform(LEDGE, tilt)
		var length := FOOT.distance_to(LEDGE)
		draw_texture_rect(RAMP, Rect2(-length, -RAMP_LIP, length, RAMP_HEIGHT), false)
		draw_set_transform(Vector2.ZERO)
