class_name FallenTree
extends WoodlandRoom

const BACKDROP := preload("res://artwork/woodland/stream.png")
const BRANCH := preload("res://artwork/woodland/branch.png")
const BOUGH := preload("res://artwork/woodland/bough.png")
const LOG := preload("res://artwork/woodland/log.png")
const NEAR := 320.0
const FAR := SIZE.x - NEAR
const WATER_Y := 457.0
const BED := WATER_Y + 14
const CURRENT := 0.82
const PIVOT := Vector2(480, 60)
const HUB := Vector2(538, 124)
const BRANCH_ART := Rect2(-128, -44, 220, 410)
const BRANCH_LENGTH := 292.0
const TIP_RADIUS := 40.0
const SWING := 1.12
const PERIOD := 3.7
const LOG_INSET := 10.0
const LOG_LENGTH := FAR - NEAR - LOG_INSET * 2
const THICKNESS := 32
const DRIFT := 8.0
const LOG_RECT := Rect2(NEAR + LOG_INSET, FLOOR_Y, LOG_LENGTH, THICKNESS)
const LOG_HEIGHT := 72.0
const MOSS := 18.0
const BANK_JUMP_X := NEAR + 40.0
const SPLASH := Color("8cefee")

var angle := 0.0
var tip: Vector2
var log_body: AnimatableBody2D
var swept: Array[TrailDog] = []


func build() -> void:
	title = "The Fallen Tree"
	backdrop(BACKDROP)
	bank(0, NEAR)
	bank(FAR, SIZE.x)
	block(Rect2(NEAR, BED, FAR - NEAR, SIZE.y - BED))
	log_body = block(LOG_RECT, false, true)
	move_scenery(0.0)


func move_scenery(_motion: float) -> void:
	var phase := TAU * clock.elapsed / PERIOD
	var previous := angle
	angle = sin(phase) * SWING
	tip = PIVOT + Vector2.DOWN.rotated(angle) * BRANCH_LENGTH
	log_body.position.x = LOG_RECT.position.x + DRIFT * sin(phase * 2.0)

	if previous * angle <= 0.0 and previous != 0.0:
		sound.emit(&"swing")

	guide = EXIT


func move_dog(dog: TrailDog, delta: float, player: PlayerSlot) -> void:
	if dog not in swept:
		super.move_dog(dog, delta, player)

		return

	var dry := dog.position.y < WATER_Y

	if not dry and dog.position.x <= BANK_JUMP_X and dog.is_on_floor():
		dog.request_jump()

	dog.advance(delta, -CURRENT, false, true)

	if dry and dog.position.y >= WATER_Y:
		burst.emit(Vector2(dog.position.x, WATER_Y), SPLASH)
		sound.emit(&"splash")

	if dog.position.x < NEAR and dog.is_on_floor():
		dog.remove_collision_exception_with(log_body)
		swept.erase(dog)


func check_puzzle(_delta: float) -> void:
	for dog in dogs:
		if dog in swept:
			continue

		var middle := dog.position - Vector2.DOWN * dog.size.y * 0.5
		var closest := Geometry2D.get_closest_point_to_segment(middle, PIVOT, tip)

		if dog.position.x < NEAR or dog.position.x > FAR:
			continue

		if middle.distance_to(closest) < TIP_RADIUS + dog.size.x * 0.5:
			swept.append(dog)
			dog.add_collision_exception_with(log_body)
			dog.rebound()
			burst.emit(middle, GOLD)

	check_exit()


func _draw() -> void:
	draw_exit()
	var plank := Rect2(log_body.position - Vector2(0, MOSS), Vector2(LOG_LENGTH, LOG_HEIGHT))
	draw_texture_rect(LOG, plank, false)
	draw_set_transform(PIVOT, angle)
	draw_texture_rect(BRANCH, BRANCH_ART, false)
	draw_set_transform(Vector2.ZERO)
	draw_texture(BOUGH, PIVOT - HUB)
