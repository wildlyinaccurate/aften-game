class_name DogArt
extends Sprite2D

const EVE := preload("res://artwork/dogs/eve.png")
const CHARLIE := preload("res://artwork/dogs/charlie.png")
const MOTION := preload("res://artwork/dogs/motion.png")
const FETCH := preload("res://artwork/dogs/fetch.png")
const TURN := preload("res://artwork/dogs/turn.png")
const CELL := Vector2i(192, 208)
const COLUMNS := 8
const STAND := 8
const BLINK := 9
const LOOK_UP := 10
const TAKE_OFF := 12
const APEX := 13
const DESCEND := 14
const LAND := 15
const APEX_SPEED := 185.0
const TURN_TO_SIT := 4.5
const TURN_FRAME_TIME := 0.075
const TURN_FRAMES := 4
const TURN_START := TURN_TO_SIT - TURN_FRAMES * TURN_FRAME_TIME
const STAND_BLINK := 1.7
const LOOK_DELAY := 2.8
const BLINK_TIME := 0.12
const REST_CYCLE := 6.0
const REST_RATE := 4.0
const PICK_UP_TIME := 0.24
const HAPPY_BLINK := 1.8
const FETCH_FRAMES := 3
const PAW_EVE := [27, 26, 25, 24, 24, 25, 26, 27]
const PAW_CHARLIE := [12, 13, 14, 14, 14, 13, 15, 8]
const SIT_EVE := [0, 1, 2, 3, 4, 5, 6, 6, 48, 49, 50, 51, 51, 52, 53, 0, 0, 0, 0, 0, 75, 76, 75, 0]
const SIT_CHARLIE := [8, 8, 9, 8, 8, 8, 8, 8, 10, 10, 10, 8, 11, 11, 11, 8, 8, 8, 9, 8, 8, 8, 8, 8]
const SEATED_SCALE := 0.43
const SIDE_SCALE := 0.5
const RUN_SCALE := 0.54
const PAWS := 202
const RUN_PAWS := 174
const SIDE_CENTRE := 6.0
const SIDE_TAG := Vector2(22, -35)
const FRONT_TAG := Vector2(-4, -43)

var tag := Vector2.ZERO


func align_to_floor(angle: float, origin: Vector2) -> void:
	rotation = angle
	position = origin + position.rotated(angle)
	tag = origin + tag.rotated(angle)


func pose(dog: TrailDog, run: bool) -> void:
	var facing_left := dog.facing < 0
	var cycle := int(dog.stride * COLUMNS)
	var pets := EVE if dog.is_eve else CHARLIE
	var frame_index := STAND

	if dog.carrying_ball:
		var blink := fposmod(dog.resting, HAPPY_BLINK) < BLINK_TIME
		var pose_index := 0 if dog.resting < PICK_UP_TIME else (2 if blink else 1)
		var row := 0 if dog.is_eve else FETCH_FRAMES
		_show(FETCH, row + pose_index, false, SEATED_SCALE, PAWS)
		position.x = 0.0
		tag = FRONT_TAG

		return

	if dog.resting >= TURN_START and dog.resting < TURN_TO_SIT:
		var step := int((dog.resting - TURN_START) / TURN_FRAME_TIME)
		var row := 0 if dog.is_eve else TURN_FRAMES
		var progress := float(step) / (TURN_FRAMES - 1)
		_show(TURN, row + step, facing_left and step < TURN_FRAMES - 1, SIDE_SCALE, PAWS)
		_side(dog.facing)
		position.x *= 1.0 - progress
		tag = tag.lerp(FRONT_TAG, progress)

		return

	if dog.resting >= TURN_TO_SIT:
		var frames := SIT_EVE if dog.is_eve else SIT_CHARLIE
		var time := fposmod(dog.resting - TURN_TO_SIT, REST_CYCLE)
		var step := int(time * REST_RATE)

		if dog.trick > 0.0:
			frames = PAW_EVE if dog.is_eve else PAW_CHARLIE
			step = int((1.0 - dog.trick / TrailDog.TRICK_DURATION) * frames.size())

		_show(pets, frames[step], false, SEATED_SCALE, PAWS)
		position.x = 0.0
		tag = FRONT_TAG

		return

	if not dog.is_on_floor():
		frame_index = APEX

		if absf(dog.velocity.y) > APEX_SPEED:
			frame_index = TAKE_OFF if dog.velocity.y < 0 else DESCEND

	elif dog.landing > 0.0:
		frame_index = LAND
	elif not is_zero_approx(dog.velocity.x):
		if run:
			var row := 2 if facing_left else 1
			var index := row * COLUMNS + cycle if dog.is_eve else cycle
			_show(pets, index, facing_left and not dog.is_eve, RUN_SCALE, RUN_PAWS)
			_side(dog.facing)

			return

		frame_index = cycle
	elif dog.resting >= LOOK_DELAY:
		frame_index = LOOK_UP
	elif dog.resting >= STAND_BLINK and dog.resting < STAND_BLINK + BLINK_TIME:
		frame_index = BLINK

	var row_start := 0 if dog.is_eve else COLUMNS * 2
	_show(MOTION, row_start + frame_index, facing_left, SIDE_SCALE, PAWS)
	_side(dog.facing)


func _show(sheet: Texture2D, index: int, left: bool, ratio: float, baseline: int) -> void:
	texture = sheet
	hframes = sheet.get_width() / CELL.x
	vframes = sheet.get_height() / CELL.y
	frame = index
	flip_h = left
	scale = Vector2.ONE * ratio
	position.y = (CELL.y * 0.5 - baseline) * ratio


func _side(direction: int) -> void:
	position.x = -SIDE_CENTRE * direction
	tag = Vector2(SIDE_TAG.x * direction, SIDE_TAG.y)
