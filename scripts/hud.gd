extends Node2D

const FONT := preload("res://artwork/font/Jersey10-Regular.ttf")
const GOLD := WoodlandRoom.GOLD
const MINT := WoodlandRoom.TIME_COLOUR
const WHITE := Color("fff8df")
const INK := Color("070f22")
const NIGHT := Color("08172ee6")
const MUTED := Color("a7bec9")
const SHADE := Color("02091d9a")
const DUSK := Color("02091d24")
const EVE_FACE := Rect2(42, 0, 90, 99)
const CHARLIE_FACE := Rect2(46, 210, 94, 104)
const FOCUS := Vector2(45, 45)
const CENTRE := WoodlandRoom.SIZE.x * 0.5
const ROOM_X := 855.0
const BAR_HEIGHT := 65.0
const KEYS_Y := 504.0
const KEYS_GAP := 22.0
const KEY_HEIGHT := 25.0
const KEY_PAD := 12.0
const FONT_SIZE := 22
const PORTRAIT_RADIUS := 24.0
const OPTION_STEP := 43
const PANEL_WIDTH := 382
const PANEL_HEIGHT := 358
const PANEL_Y := 86
const EVE_TINT := Color("ff9eac")
const CHARLIE_TINT := Color("abe4ff")

@onready var game: Adventure = $"../.."


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if not game.room:
		return

	if game.mode == Adventure.Mode.PLAY:
		_status()
		_keys()
		_notifications()
	else:
		_menu()

	if game.fade > 0.0 and game.mode == Adventure.Mode.PLAY:
		draw_rect(Rect2(Vector2.ZERO, WoodlandRoom.SIZE), Color(INK, game.fade))


func _width(text: String, size: int) -> float:
	return ceilf(FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x)


func _text(text: String, at: Vector2, size := FONT_SIZE, colour := WHITE, centred := true) -> void:
	var baseline := at + Vector2(0, (FONT.get_ascent(size) - FONT.get_descent(size)) * 0.5)

	if centred:
		baseline.x -= _width(text, size) * 0.5

	baseline = baseline.round()
	draw_string_outline(FONT, baseline, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 4, INK)
	draw_string(FONT, baseline, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, colour)


func _gem(at: Vector2, radius: float, shade: Color) -> void:
	var outline := PackedVector2Array([
		at + Vector2.UP * radius, at + Vector2.RIGHT * radius,
		at + Vector2.DOWN * radius, at + Vector2.LEFT * radius,
	])
	draw_colored_polygon(outline, shade)


func _status() -> void:
	var dog := game.player.dog
	var clock := game.room.clock
	var tint := EVE_TINT if dog.is_eve else CHARLIE_TINT
	draw_circle(FOCUS, PORTRAIT_RADIUS + 4, INK)
	draw_circle(FOCUS, PORTRAIT_RADIUS + 2, tint)
	draw_circle(FOCUS, PORTRAIT_RADIUS, NIGHT)
	var face := EVE_FACE if dog.is_eve else CHARLIE_FACE
	var atlas := DogArt.EVE if dog.is_eve else DogArt.CHARLIE
	draw_texture_rect_region(atlas, Rect2(FOCUS - Vector2(20, 24), Vector2(40, 44)), face)
	_text(dog.name, Vector2(83, 32), 32, WHITE, false)
	var power := "Slow time" if dog.is_eve else "High jump"

	if clock.remaining > 0.0:
		power = "Slow  %.1fs" % clock.remaining
		tint = MINT
	elif dog.is_eve and clock.cooldown > 0.0:
		power = "Ready in %ds" % ceili(clock.cooldown)
		tint = MUTED

	_text(power, Vector2(83, 56), FONT_SIZE, tint, false)
	_text(game.room.title, Vector2(ROOM_X, 33), 30)

	for i in Adventure.ROOMS.size():
		var at := Vector2(ROOM_X + (i - 1) * 24, 59)
		_gem(at, 8, INK)
		_gem(at, 6, GOLD if i <= game.room_index else MUTED)

		if i > game.room_index:
			_gem(at, 4, INK)


func _keycap(text: String, at: Vector2, glow: bool) -> float:
	var width := maxf(KEY_HEIGHT, _width(text, FONT_SIZE) + KEY_PAD)
	var rect := Rect2(at - Vector2(0, KEY_HEIGHT * 0.5), Vector2(width, KEY_HEIGHT))
	draw_rect(rect.grow(2), INK)
	draw_rect(rect, GOLD if glow else MUTED)
	draw_rect(rect.grow(-2), Color("233248"))
	_text(text, rect.get_center(), FONT_SIZE, GOLD if glow else WHITE)

	return width


func _keys() -> void:
	var pad := game.player.device != PlayerSlot.KEYBOARD
	var names := ["LS", "RT", "A", "LB", "X", "B", "Menu"] if pad else ["A D", "Shift", "Space", "Tab", "Q", "F", "Esc"]
	var actions := ["Move", "Run", "Jump", "Switch", "Slow time", "Paw", "Pause"]
	var fetch := game.room.can_fetch
	var switch := game.room.waiting_at_exit and game.room.at_exit(game.player.dog)

	if pad and game.player.steam_deck:
		names[1] = "R2"
		names[3] = "L1"

	if fetch:
		names[5] = "Y" if pad else "E"
		actions[5] = "Fetch"

	var width := KEYS_GAP * (names.size() - 1)

	for i in names.size():
		width += maxf(KEY_HEIGHT, _width(names[i], FONT_SIZE) + KEY_PAD)
		width += _width(actions[i], FONT_SIZE) + 8

	var x := roundf(CENTRE - width * 0.5)
	draw_rect(Rect2(0, WoodlandRoom.SIZE.y - BAR_HEIGHT, WoodlandRoom.SIZE.x, BAR_HEIGHT), Color("060f20aa"))

	for i in names.size():
		var active: bool = (fetch and i == 5) or (switch and i == 3)
		x += _keycap(names[i], Vector2(x, KEYS_Y), active) + 8
		_text(actions[i], Vector2(x, KEYS_Y), FONT_SIZE, GOLD if active else WHITE, false)
		x += _width(actions[i], FONT_SIZE) + KEYS_GAP


func _notifications() -> void:
	if game.notice_time > 0.0:
		_text(game.notice, Vector2(CENTRE, 451), 24, GOLD)
	elif game.paw_time > 0.0:
		var at := game.player.dog.position - Vector2(0, 117)
		_paw(at, GOLD)
	elif game.room.can_fetch:
		_text("Fetch the ball", Vector2(CENTRE, 451), 25, GOLD)


func _paw(at: Vector2, colour: Color) -> void:
	draw_circle(at, 7, INK)
	draw_circle(at, 5, colour)

	for offset in [Vector2(-9, -4), Vector2(-4, -10), Vector2(4, -10), Vector2(9, -4)]:
		draw_circle(at + offset, 4, INK)
		draw_circle(at + offset, 3, colour)


func _menu() -> void:
	var complete := game.mode == Adventure.Mode.COMPLETE
	var heading := "%s found the ball!" % game.player.dog.name if complete else "Paused"
	var pad := game.player.device != PlayerSlot.KEYBOARD
	var restart := "Play again" if complete else "Restart room"
	var volume := "Sound off" if game.muted else "Sound on"
	var screen := "Windowed" if get_window().mode == Window.MODE_FULLSCREEN else "Full screen"
	var options := ["Resume", restart, volume, screen, "Quit"]
	var x := 280.0 if complete else CENTRE
	var panel := Rect2(x - PANEL_WIDTH * 0.5, PANEL_Y, PANEL_WIDTH, PANEL_HEIGHT)

	draw_rect(Rect2(Vector2.ZERO, WoodlandRoom.SIZE), DUSK if complete else SHADE)
	draw_rect(panel.grow(5), INK)
	draw_rect(panel.grow(2), GOLD)
	draw_rect(panel, NIGHT)
	_text(heading, Vector2(x, 139), 42, GOLD)

	for i in range(int(complete), options.size()):
		var y := 195.0 + (i - 0.5 * float(complete)) * OPTION_STEP
		var selected: bool = i == game.option

		if selected:
			draw_rect(Rect2(x - 151, y - 18, 302, 37), Color("264453"))
			_gem(Vector2(x - 134, y), 6, GOLD)
			_gem(Vector2(x + 134, y), 6, GOLD)

		_text(options[i], Vector2(x, y), 30, GOLD if selected else WHITE)

	var controls := "D-pad   Select      A   Confirm" if pad else "W / S   Select      Enter   Confirm"
	_text(controls, Vector2(x, 414), FONT_SIZE, MUTED)
