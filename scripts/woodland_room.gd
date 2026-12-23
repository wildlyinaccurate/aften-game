class_name WoodlandRoom
extends Node2D

signal sound(cue: StringName)
signal burst(at: Vector2, colour: Color)

const SIZE := Vector2(960, 540)
const FLOOR_Y := 416.0
const ENTRY_EVE := Vector2(164, FLOOR_Y)
const ENTRY_CHARLIE := Vector2(69, FLOOR_Y)
const BOUNDARY := 36.0
const MARGIN := 32.0
const EXIT := Vector2(864, FLOOR_Y)
const EXIT_RADIUS := 64.0
const GOLD := Color("ffdf72")
const TIME_COLOUR := Color("76fff3")
const DOG := preload("res://scenes/dog.tscn")
const ARCH := preload("res://artwork/woodland/arch.png")
const PLATE := preload("res://artwork/woodland/plate.png")
const LANTERN := preload("res://artwork/woodland/lantern.png")
const BANK := preload("res://artwork/woodland/bank.png")
const ROOTS := preload("res://artwork/woodland/roots.png")
const TILE := Vector2i(32, 112)
const TURF_Y := 32
const EARTH_DEPTH := 38.0
const SWITCH_RADIUS := 31.0
const SURFACE_TOLERANCE := 3.0
const ARCH_SIZE := Vector2(150, 146)
const LAMP_SIZE := Vector2(28, 45)
const PLATE_SIZE := Vector2(68, 28)
const PLATE_DEPTH := 7.0

var title: String
var clock := RoomClock.new()
var age := 0.0
var eve: TrailDog
var charlie: TrailDog
var dogs: Array[TrailDog] = []
var latched := false
var guide: Vector2
var plate: Vector2
var exit_open := false
var waiting_at_exit := false
var can_fetch := false
var _terrain := TileMapLayer.new()


func _ready() -> void:
	_build_terrain()
	build()
	_boundary(MARGIN - BOUNDARY)
	_boundary(SIZE.x - MARGIN)
	eve = _spawn(true, ENTRY_EVE)
	charlie = _spawn(false, ENTRY_CHARLIE)
	charlie.resting = DogArt.TURN_TO_SIT


func _spawn(is_eve: bool, at: Vector2) -> TrailDog:
	var dog: TrailDog = DOG.instantiate()
	dog.is_eve = is_eve
	dog.name = "Eve" if is_eve else "Charlie"
	dog.position = at
	add_child(dog)
	dogs.append(dog)

	return dog


func _boundary(x: float) -> void:
	block(Rect2(x, 0.0, BOUNDARY, SIZE.y))


func _build_terrain() -> void:
	var tiles := TileSet.new()
	tiles.tile_size = TILE
	tiles.add_physics_layer()
	var atlas := TileSetAtlasSource.new()
	atlas.texture = BANK
	atlas.texture_region_size = TILE
	tiles.add_source(atlas)
	var corner := Vector2(TILE) * 0.5
	var top := TURF_Y - corner.y
	var points := PackedVector2Array([
		Vector2(-corner.x, top), Vector2(corner.x, top), corner, Vector2(-corner.x, corner.y),
	])

	for column in int(SIZE.x / TILE.x):
		var coords := Vector2i(column, 0)
		atlas.create_tile(coords)
		var tile := atlas.get_tile_data(coords, 0)
		tile.add_collision_polygon(0)
		tile.set_collision_polygon_points(0, 0, points)

	_terrain.tile_set = tiles
	_terrain.z_index = -1
	_terrain.position.y = FLOOR_Y - TURF_Y
	add_child(_terrain)


func bank(left: float, right: float, height := FLOOR_Y) -> void:
	var layer := _terrain

	if height != FLOOR_Y:
		layer = TileMapLayer.new()
		layer.tile_set = _terrain.tile_set
		layer.z_index = _terrain.z_index
		layer.position.y = height - TURF_Y
		add_child(layer)

	for column in range(roundi(left / TILE.x), roundi(right / TILE.x)):
		layer.set_cell(Vector2i(column, 0), 0, Vector2i(column, 0))

	var earth := Sprite2D.new()
	earth.texture = ROOTS
	earth.centered = false
	earth.position = Vector2(left, height + EARTH_DEPTH)
	earth.region_enabled = true
	earth.region_rect = Rect2(left, 0, right - left, SIZE.y - earth.position.y)
	earth.z_index = -2
	add_child(earth)


func backdrop(image: Texture2D) -> void:
	var scene := Sprite2D.new()
	scene.texture = image
	scene.centered = false
	scene.scale = SIZE / image.get_size()
	scene.z_index = -5
	add_child(scene)


func block(rect: Rect2, one_way := false, moving := false) -> StaticBody2D:
	var body := AnimatableBody2D.new() if moving else StaticBody2D.new()
	var collision := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = rect.size
	collision.shape = shape
	collision.one_way_collision = one_way
	collision.position = rect.size * 0.5
	body.position = rect.position
	body.add_child(collision)
	add_child(body)

	return body


func advance(delta: float, player: PlayerSlot) -> void:
	age += delta
	var motion := clock.advance(delta)
	move_scenery(motion)

	for dog in dogs:
		move_dog(dog, delta, player)

	check_puzzle(delta)
	queue_redraw()


func move_dog(dog: TrailDog, delta: float, player: PlayerSlot) -> void:
	if player and dog == player.dog:
		dog.advance(delta, player.direction(), player.running(), player.holding_jump())
	else:
		dog.advance(delta, 0.0, false, false)


func check_exit() -> void:
	var arrived := 0

	for dog in dogs:
		if at_exit(dog):
			arrived += 1

	if arrived == 1 and not waiting_at_exit:
		sound.emit(&"arrive")

	waiting_at_exit = arrived == 1
	exit_open = arrived == dogs.size()


func at_exit(dog: TrailDog) -> bool:
	return dog.is_on_floor() and dog.position.distance_to(EXIT) <= EXIT_RADIUS


func check_plate() -> void:
	if latched:
		return

	for dog in dogs:
		if dog.is_on_floor() and absf(dog.position.y - plate.y) < SURFACE_TOLERANCE and absf(dog.position.x - plate.x) < SWITCH_RADIUS:
			latched = true
			burst.emit(plate, GOLD)
			sound.emit(&"latch")

			return


func draw_exit() -> void:
	var arch := Rect2(EXIT - Vector2(ARCH_SIZE.x * 0.5, ARCH_SIZE.y - PLATE_DEPTH), ARCH_SIZE)
	draw_texture_rect(ARCH, arch, false)
	var lamp := EXIT - Vector2(0, ARCH_SIZE.y)

	if waiting_at_exit:
		draw_texture_rect(LANTERN, Rect2(lamp - LAMP_SIZE * 0.5, LAMP_SIZE), false)


func draw_plate() -> void:
	var corner := plate - Vector2(PLATE_SIZE.x * 0.5, PLATE_SIZE.y * 0.5)
	var depression := PLATE_DEPTH if latched else 0.0
	draw_texture_rect(PLATE, Rect2(corner + Vector2.DOWN * depression, PLATE_SIZE), false)


func build() -> void:
	pass


func move_scenery(_motion: float) -> void:
	pass


func check_puzzle(_delta: float) -> void:
	pass


func fetch(_dog: TrailDog) -> bool:
	return false
