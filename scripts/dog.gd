class_name TrailDog
extends CharacterBody2D

signal landed
signal jumped
signal stepped

const WALK_SPEED := 178.0
const RUN_SPEED := 300.0
const GROUND_ACCELERATION := 2400.0
const AIR_ACCELERATION := 1650.0
const GRAVITY := 1720.0
const JUMP_SPEED := 615.0
const HIGH_JUMP_RATIO := 1.5
const RELEASE_GRAVITY := 3.5
const GRACE := 0.1
const STRIDE := 82.0
const RUN_STRIDE := 124.0
const STUN := 0.18
const REBOUND := Vector2(-145, -125)
const TRICK_DURATION := 1.1
const LAND_TIME := 0.075
const SHADOW_RADIUS := 26.0
const SHADOW_HEIGHT := 0.16

var is_eve := false
var facing := 1
var stride := 0.0
var resting := 0.0
var trick := 0.0
var carrying_ball := false
var landing := 0.0
var stagger := 0.0
var tag_position: Vector2:
	get:
		return position + art.tag

var _grace := 0.0
var _queued_jump := 0.0
var _cut_jump := false
var _slope := 0.0
var _base := Vector2.ZERO

@onready var art: DogArt = $Art
@onready var size: Vector2 = $Body.shape.size


func _ready() -> void:
	art.pose(self, false)


func request_jump() -> void:
	_queued_jump = GRACE


func give_paw() -> void:
	if is_on_floor():
		sit()
		trick = TRICK_DURATION + maxf(0.0, DogArt.TURN_TO_SIT - resting)


func sit() -> void:
	velocity.x = 0.0
	resting = maxf(resting, DogArt.TURN_START)


func fetch() -> void:
	wait_here()
	resting = 0.0
	carrying_ball = true


func wait_here() -> void:
	velocity.x = 0.0
	_queued_jump = 0.0


func rebound() -> void:
	stagger = STUN
	velocity = REBOUND
	_grace = 0.0
	trick = 0.0


func advance(delta: float, direction: float, run: bool, held: bool) -> void:
	var grounded := is_on_floor()
	var speed := RUN_SPEED if run else WALK_SPEED
	var acceleration := GROUND_ACCELERATION if grounded else AIR_ACCELERATION
	stagger = maxf(0.0, stagger - delta)
	landing = maxf(0.0, landing - delta)
	trick = maxf(0.0, trick - delta)
	_grace = GRACE if grounded else maxf(0.0, _grace - delta)

	if stagger <= 0.0:
		velocity.x = move_toward(velocity.x, direction * speed, acceleration * delta)

		if direction != 0.0:
			facing = 1 if direction > 0.0 else -1
			trick = 0.0

		if _queued_jump > 0.0 and _grace > 0.0:
			velocity.y = -JUMP_SPEED * (1.0 if is_eve else sqrt(HIGH_JUMP_RATIO))
			_grace = 0.0
			_queued_jump = 0.0
			_cut_jump = false
			trick = 0.0
			jumped.emit()

	_queued_jump = maxf(0.0, _queued_jump - delta)
	_cut_jump = _cut_jump or not held
	velocity.y += GRAVITY * delta * (RELEASE_GRAVITY if velocity.y < 0.0 and _cut_jump else 1.0)
	move_and_slide()

	if not grounded and is_on_floor():
		landing = LAND_TIME
		landed.emit()

	var moving := is_on_floor() and not is_zero_approx(velocity.x)
	resting = resting + delta if is_on_floor() and not moving else 0.0

	if moving:
		var last_half := int(stride * 2)
		stride = fposmod(stride + absf(velocity.x) * delta / (RUN_STRIDE if run else STRIDE), 1.0)

		if last_half != int(stride * 2):
			stepped.emit()

	art.pose(self, run)
	_slope = Vector2.UP.angle_to(get_floor_normal()) if is_on_floor() else 0.0
	_base = Vector2.DOWN * absf(tan(_slope)) * size.x * 0.5
	art.align_to_floor(_slope, _base)
	queue_redraw()


func _draw() -> void:
	if is_on_floor():
		draw_set_transform(_base, _slope, Vector2(1.0, SHADOW_HEIGHT))
		draw_circle(Vector2.ZERO, SHADOW_RADIUS, Color("05142899"))
