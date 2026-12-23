class_name Adventure
extends Node2D

enum Mode { PLAY, PAUSE, COMPLETE }
enum Option { RESUME, RESTART, SOUND, FULLSCREEN, QUIT }

const Action := PlayerSlot.Action
const ROOMS := [
	preload("res://scripts/garden.gd"),
	preload("res://scripts/fallen_tree.gd"),
	preload("res://scripts/burrow.gd"),
]
const FADE_TIME := 0.32
const NOTICE_TIME := 1.5
const PAW_TIME := 0.75
const WAITING_LAYER := 2
const ACTIVE_LAYER := 3

var room: WoodlandRoom
var room_index := 0
var player := PlayerSlot.new()
var mode := Mode.PLAY
var option := Option.RESUME
var fade := 0.0
var switching_rooms := false
var notice := ""
var notice_time := 0.0
var paw_time := 0.0
var muted := false
var _playing := false

@onready var stage: Node2D = $Stage
@onready var sounds: Soundscape = $Soundscape
@onready var fireflies: Fireflies = $Fireflies


func _ready() -> void:
	_fit_window()
	get_tree().auto_accept_quit = false
	get_window().close_requested.connect(_quit)
	Input.joy_connection_changed.connect(_connection_changed)
	enter_room(0)


func _fit_window() -> void:
	var window := get_window()

	if DisplayServer.get_name() == "headless" or window.is_embedded() or window.mode != Window.MODE_WINDOWED:
		return

	var screen := DisplayServer.screen_get_usable_rect(window.current_screen)
	var size := window.get_size_with_decorations()
	window.min_size = window.content_scale_size

	if size.x > screen.size.x or size.y > screen.size.y:
		window.size = window.min_size
		window.move_to_center()


func enter_room(index: int) -> void:
	if room:
		room.free()

	room_index = index
	room = ROOMS[index].new()
	stage.add_child(room)
	sounds.enter(room)
	_select(room.eve)
	fireflies.follow(room, player)
	mode = Mode.PLAY
	switching_rooms = false
	notice_time = 0.0
	paw_time = 0.0
	room.clock.recharged.connect(_ready_again)


func _select(dog: TrailDog) -> void:
	player.dog = dog

	for member in room.dogs:
		member.z_index = ACTIVE_LAYER if member == dog else WAITING_LAYER


func _ready_again() -> void:
	room.burst.emit(room.eve.tag_position, WoodlandRoom.TIME_COLOUR)
	room.sound.emit(&"ready")


func _input(event: InputEvent) -> void:
	var action := player.read(event)
	_playing = _playing or action != Action.NONE or player.direction() != 0.0

	if action != Action.NONE:
		command(action)
		get_viewport().set_input_as_handled()


func command(action: PlayerSlot.Action) -> void:
	if action == Action.FULLSCREEN:
		_toggle_window()

		return

	if mode != Mode.PLAY:
		_menu_input(action)

		return

	if action == Action.PAUSE:
		_pause()

		return

	if switching_rooms:
		return

	match action:
		Action.JUMP:
			player.dog.request_jump()
		Action.SWITCH:
			_swap()
		Action.SLOW:
			_slow()
		Action.TRICK:
			player.dog.give_paw()
		Action.FETCH:
			if room.fetch(player.dog):
				mode = Mode.COMPLETE
				option = Option.RESTART
				player.clear()
			elif room.can_fetch:
				_notify("Come closer to the ball")


func _swap() -> void:
	if not room.eve.is_on_floor() or not room.charlie.is_on_floor():
		paw_time = PAW_TIME

		return

	player.dog.wait_here()
	_select(room.charlie if player.dog.is_eve else room.eve)
	room.sound.emit(&"switch")
	paw_time = 0.0
	notice_time = 0.0


func _slow() -> void:
	if not player.dog.is_eve:
		_notify("Switch to Eve to slow time")

		return

	if room.clock.activate():
		room.sound.emit(&"slow")
		room.burst.emit(room.eve.tag_position, WoodlandRoom.TIME_COLOUR)
	elif room.clock.cooldown > 0.0:
		_notify("Eve is recharging")


func _notify(message: String) -> void:
	notice = message
	notice_time = NOTICE_TIME


func _physics_process(delta: float) -> void:
	if mode == Mode.PAUSE:
		return

	if switching_rooms:
		fade = move_toward(fade, 1.0, delta / FADE_TIME)

		if fade >= 1.0:
			enter_room(room_index + 1)

		return

	fade = move_toward(fade, 0.0, delta / FADE_TIME)
	notice_time = maxf(notice_time - delta, 0.0)
	paw_time = maxf(paw_time - delta, 0.0)
	room.advance(delta, player if mode == Mode.PLAY else null)

	if room.exit_open:
		switching_rooms = true
		room.sound.emit(&"reveal")


func _pause() -> void:
	mode = Mode.PAUSE
	option = Option.RESUME
	player.clear()


func _menu_input(action: PlayerSlot.Action) -> void:
	var complete := mode == Mode.COMPLETE
	var first := Option.RESTART if complete else Option.RESUME

	if action == Action.PAUSE or action == Action.TRICK:
		if not complete:
			mode = Mode.PLAY

		return

	if action in [Action.UP, Action.DOWN]:
		var step := -1 if action == Action.UP else 1
		option = wrapi(option + step, first, Option.size()) as Option

	if action not in [Action.JUMP, Action.CONFIRM]:
		return

	match option:
		Option.RESUME:
			mode = Mode.PLAY
		Option.RESTART:
			player.clear()
			enter_room(0 if complete else room_index)
		Option.SOUND:
			muted = not muted
			AudioServer.set_bus_mute(0, muted)
		Option.FULLSCREEN:
			_toggle_window()
		Option.QUIT:
			_quit()


func _quit() -> void:
	set_physics_process(false)
	set_process_input(false)
	await sounds.stop_all()
	get_tree().quit()


func _toggle_window() -> void:
	var window := get_window()
	window.mode = Window.MODE_WINDOWED if window.mode == Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and _playing and mode == Mode.PLAY:
		_pause()


func _connection_changed(id: int, connected: bool) -> void:
	if not connected and id == player.device:
		player.device = PlayerSlot.KEYBOARD
		player.clear()

		if mode == Mode.PLAY:
			_pause()
