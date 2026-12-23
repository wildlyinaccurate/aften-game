class_name Fireflies
extends Node2D

const GOLD := WoodlandRoom.GOLD
const MINT := WoodlandRoom.TIME_COLOUR
const LIGHT_RADIUS := 160
const LIGHT_POWER := 0.48
const FLIES := 28
const TRAIL := 9
const TWINKLE := 2.2
const GLIDE := 0.35
const BURST_DURATION := 0.68
const SPARKS := 14
const SPREAD := 72.0
const WAVE_HEIGHT := 3.0
const RIPPLE_COUNT := 14
const TAG_RADIUS := 11.0
const SEGMENTS := 36
const MARKER_HEIGHT := 99.0
const MARKER_BOB := 3.0
const MARKER_ROWS := 5
const SKY := Color("061228")
const WATER := Color("0f79939c")
const FOAM := Color("92f6f5aa")
const TIME_WASH := Color("2099bc25")

var _room: WoodlandRoom
var _player: PlayerSlot
var _light := PointLight2D.new()
var _halo := GradientTexture2D.new()
var _sparks: Array[Spark] = []


class Spark:
	var at: Vector2
	var colour: Color
	var born: float


func _ready() -> void:
	_halo.fill = GradientTexture2D.FILL_RADIAL
	_halo.fill_from = Vector2.ONE * 0.5
	_halo.fill_to = Vector2(0.5, 0.0)
	_halo.width = LIGHT_RADIUS
	_halo.height = LIGHT_RADIUS
	_halo.gradient = Gradient.new()
	_halo.gradient.offsets = PackedFloat32Array([0.0, 0.22, 0.54, 1.0])
	_halo.gradient.colors = PackedColorArray([
		Color.WHITE, Color("ffffff86"), Color("ffffff26"), Color("ffffff00"),
	])
	_light.texture = _halo
	_light.energy = LIGHT_POWER
	add_child(_light)


func follow(room: WoodlandRoom, player: PlayerSlot) -> void:
	_room = room
	_player = player
	_sparks.clear()
	room.burst.connect(_burst)


func _burst(at: Vector2, colour: Color) -> void:
	var spark := Spark.new()
	spark.at = at
	spark.colour = colour
	spark.born = _room.age
	_sparks.append(spark)


func _process(_delta: float) -> void:
	var target := _room.guide - Vector2(0, 40)
	var glow := GOLD

	if _room is FallenTree:
		target = _room.tip
		glow = MINT

	if _room is Burrow and not _room.latched:
		target = Burrow.LEDGE + Vector2(Burrow.WIDTH * 0.5, -_room.clearance - Burrow.DOOR_HEIGHT * 0.5)
		glow = MINT

	_light.position = target
	_light.color = glow

	while not _sparks.is_empty() and _room.age - _sparks.front().born > BURST_DURATION:
		_sparks.pop_front()

	queue_redraw()


func _draw() -> void:
	if _room is FallenTree:
		_stream()

	if _room.clock.remaining > 0.0 and not _player.dog.carrying_ball:
		_time_ring()

	_fireflies()
	_bursts()

	if not _player.dog.carrying_ball:
		_marker()


func _glow(at: Vector2, diameter: float, tint: Color) -> void:
	var extent := Vector2.ONE * diameter
	draw_texture_rect(_halo, Rect2(at - extent * 0.5, extent), false, tint)


func _fly(at: Vector2, pulse: float, bright: bool) -> void:
	var centre := at.round()
	var size := 3.0 if bright else 2.0
	_glow(centre, size * 10.0, Color(GOLD, pulse * 0.56))
	draw_rect(Rect2(centre, Vector2.ONE * size), Color("fff4a9", pulse))

	if bright and pulse > 0.9:
		draw_rect(Rect2(centre.x + 1.0, centre.y - 2.0, 1, 7), Color("fffecb"))
		draw_rect(Rect2(centre.x - 2.0, centre.y + 1.0, 7, 1), Color("fffecb"))


func _fireflies() -> void:
	var time := _room.age
	var drift := time * GLIDE

	for i in FLIES:
		var centre := Vector2((i * 317) % 930 + 16, (i * 143) % 289 + 95)
		var flutter := Vector2(cos(drift + i) * 19.0, sin(drift * 1.6 + i * 4) * 12.0)
		var pulse := 0.52 + 0.48 * sin(time * TWINKLE + i * 11)
		_fly(centre + flutter, pulse, false)

	var start := Vector2(maxf(_room.guide.x - 234.0, 80.0), WoodlandRoom.FLOOR_Y - 48.0)
	var end := _room.guide - Vector2(0, 47)

	for i in TRAIL:
		var t := fposmod(float(i) / TRAIL + time * 0.11, 1.0)
		var path := start.lerp(end, t)
		path.y -= sin(t * PI) * 54.0
		path += Vector2(6.0 * sin(i + time), 9.0 * sin(time * TWINKLE + i * 3))
		_fly(path, sin(t * PI), true)

	if _room is Burrow:
		for i in TRAIL:
			var orbit := Vector2(38, 21) * Vector2.from_angle(time + TAU * i / TRAIL)
			_fly(Burrow.ROLL_START + orbit, 0.7 + sin(i + time) * 0.3, true)

	elif _room.waiting_at_exit:
		_glow(WoodlandRoom.EXIT - Vector2(0, WoodlandRoom.ARCH_SIZE.y), 90.0, Color(GOLD, 0.6))


func _bursts() -> void:
	for spark in _sparks:
		var t := (_room.age - spark.born) / BURST_DURATION

		for i in SPARKS:
			var angle := TAU * float(i) / SPARKS
			var point := spark.at + Vector2.from_angle(angle) * SPREAD * ease(t, 0.5)
			point.y -= SPREAD * t * (1.0 - t)
			var shade := Color(spark.colour, 1.0 - t)
			_glow(point, 18.0, shade)
			draw_rect(Rect2(point.round(), Vector2(3, 3)), shade)


func _marker() -> void:
	var dog := _player.dog
	var height := MARKER_HEIGHT + sin(_room.age * TWINKLE) * MARKER_BOB
	var tip := (dog.position - Vector2(0.0, height)).round()
	_glow(tip, 36.0, Color(GOLD, 0.5))

	for border in [true, false]:
		for row in MARKER_ROWS:
			var length := (MARKER_ROWS - row) * 4 - 2
			var rect := Rect2(tip.x - length * 0.5, tip.y + row * 2, length, 2)
			draw_rect(rect.grow(2) if border else rect, SKY if border else GOLD)


func _time_ring() -> void:
	var fraction := _room.clock.remaining / RoomClock.DURATION
	var at := _room.eve.tag_position
	var start := -PI * 0.5
	draw_rect(Rect2(Vector2.ZERO, WoodlandRoom.SIZE), TIME_WASH)
	_glow(at, LIGHT_RADIUS, Color(MINT, 0.4))
	draw_arc(at, TAG_RADIUS, 0, TAU, SEGMENTS, Color(SKY, 0.6), 4)
	draw_arc(at, TAG_RADIUS, start, start + TAU * fraction, SEGMENTS, MINT, 2)
	_glow(_light.position, LIGHT_RADIUS, Color(MINT, 0.35))


func _stream() -> void:
	var width := FallenTree.FAR - FallenTree.NEAR
	draw_rect(Rect2(FallenTree.NEAR, FallenTree.WATER_Y, width, WoodlandRoom.SIZE.y - FallenTree.WATER_Y), WATER)

	for i in RIPPLE_COUNT:
		var x := fposmod(i * 101.0 - _room.age * 38.0, width)
		var y := FallenTree.WATER_Y + sin(i + _room.age * TWINKLE) * WAVE_HEIGHT + (i % 4) * 8.0
		var length := minf(width - x, 8 + i % 5 * 4)
		draw_rect(Rect2(FallenTree.NEAR + x, y, length, 2), FOAM)
