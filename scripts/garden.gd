class_name Garden
extends WoodlandRoom

const BACKDROP := preload("res://artwork/woodland/garden.png")
const MASONRY := preload("res://artwork/woodland/masonry.png")
const GATE := preload("res://artwork/woodland/gate.png")
const COLLAR := preload("res://artwork/woodland/collar.png")
const WALL := Rect2(232, 352, 80, FLOOR_Y - 352)
const SHELF := Rect2(572, 272, 184, 36)
const LOCK := Vector2(664, SHELF.position.y)
const GATE_SIZE := Vector2(112, FLOOR_Y - SHELF.end.y)
const GATE_RECT := Rect2(LOCK.x - GATE_SIZE.x * 0.5, SHELF.end.y, GATE_SIZE.x, GATE_SIZE.y)
const POST_WIDTH := 36.0
const POST_SHADE := Color("8babc2")
const OPEN_TIME := 0.52
const WALL_STONES := Rect2(0, 0, 158, 178)
const SHELF_STONES := Rect2(1080, 0, 636, 178)
const WALL_ART := Rect2(WALL.position - Vector2(0, 22), WALL.size + Vector2(0, 26))
const SHELF_ART := Rect2(SHELF.position - Vector2(0, 12), SHELF.size + Vector2(0, 16))
const COLLAR_SIZE := Vector2(40, 32)
const COLLAR_HEIGHT := 52.0
const FLOAT_RATE := 2.5
const BOB := 4.0

var gate: CollisionShape2D
var opening := 0.0


func build() -> void:
	title = "The Garden"
	backdrop(BACKDROP)
	bank(0, SIZE.x)
	block(WALL)
	block(SHELF, true)
	plate = LOCK
	gate = block(GATE_RECT).get_child(0)
	guide = plate


func move_scenery(motion: float) -> void:
	if not latched or gate.disabled:
		return

	opening = minf(1.0, opening + motion / OPEN_TIME)

	if opening == 1.0:
		gate.disabled = true

		return

	var height := GATE_SIZE.y * (1.0 - opening)
	gate.shape.size.y = height
	gate.position.y = height * 0.5


func check_puzzle(_delta: float) -> void:
	check_plate()
	guide = EXIT if latched else plate

	if latched:
		check_exit()


func _draw() -> void:
	draw_exit()
	draw_texture_rect_region(MASONRY, WALL_ART, WALL_STONES)
	var scale_x := GATE_SIZE.x / GATE.get_width()

	for x in [0.0, GATE.get_width() - POST_WIDTH]:
		var post := Rect2(x, 0.0, POST_WIDTH, GATE.get_height())
		var target := Rect2(GATE_RECT.position + Vector2.RIGHT * x * scale_x, Vector2(POST_WIDTH * scale_x, GATE_SIZE.y))
		draw_texture_rect_region(GATE, target, post, POST_SHADE)

	if opening < 1.0:
		var shown := 1.0 - opening
		var width := GATE.get_width() - POST_WIDTH * 2
		var region := Rect2(POST_WIDTH, GATE.get_height() * opening, width, GATE.get_height() * shown)
		var start := GATE_RECT.position + Vector2.RIGHT * POST_WIDTH * scale_x
		draw_texture_rect_region(GATE, Rect2(start, Vector2(width * scale_x, GATE_SIZE.y * shown)), region)

	draw_texture_rect_region(MASONRY, SHELF_ART, SHELF_STONES)
	draw_plate()

	if not latched:
		var collar := plate - Vector2(0.0, COLLAR_HEIGHT + BOB * sin(age * FLOAT_RATE))
		draw_texture_rect(COLLAR, Rect2(collar - COLLAR_SIZE * 0.5, COLLAR_SIZE), false)
