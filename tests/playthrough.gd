extends SceneTree

const SCENE := preload("res://scenes/adventure.tscn")
const DEVICE := 2
const PAD_BUTTONS := {
	KEY_SPACE: JOY_BUTTON_A,
	KEY_TAB: JOY_BUTTON_LEFT_SHOULDER,
	KEY_Q: JOY_BUTTON_X,
	KEY_E: JOY_BUTTON_Y,
	KEY_F: JOY_BUTTON_B,
	KEY_ESCAPE: JOY_BUTTON_START,
	KEY_DOWN: JOY_BUTTON_DPAD_DOWN,
	KEY_ENTER: JOY_BUTTON_A,
}
const TIMEOUT := 5.0
const STOP_TIME := 0.28
const LAND_TIME := 1.0
const CLOCK_TOLERANCE := 0.02

var game: Adventure
var pad := false
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	game = SCENE.instantiate()
	root.add_child(game)
	await _wait(CLOCK_TOLERANCE)
	await _abilities()

	for controller in [false, true]:
		pad = controller
		await _garden()
		await _stream()
		await _burrow()

		if failures:
			break

	if failures == 0:
		print("Chapter passed on keyboard and simulated gamepad. Both dogs fetched the ball.")

	quit(failures)


func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("%s (%s, %s)" % [message, game.room.title, game.player.dog.position])


func _press(key: Key, down := true) -> void:
	var event: InputEvent

	if not pad:
		event = InputEventKey.new()
		event.physical_keycode = key
		event.keycode = key
		event.pressed = down
	elif key in [KEY_D, KEY_SHIFT]:
		event = InputEventJoypadMotion.new()
		event.device = DEVICE
		event.axis = JOY_AXIS_LEFT_X if key == KEY_D else JOY_AXIS_TRIGGER_RIGHT
		event.axis_value = float(down)
	else:
		event = InputEventJoypadButton.new()
		event.device = DEVICE
		event.button_index = PAD_BUTTONS[key]
		event.pressed = down

	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _tap(key: Key) -> void:
	_press(key)
	_press(key, false)


func _wait(seconds: float) -> void:
	for tick in roundi(seconds * Engine.physics_ticks_per_second):
		await physics_frame


func _until(condition: Callable, message: String) -> void:
	for tick in roundi(TIMEOUT * Engine.physics_ticks_per_second):
		if condition.call():
			return

		await physics_frame

	_expect(false, message)


func _run_right() -> void:
	_press(KEY_D)
	_press(KEY_SHIFT)


func _stop() -> void:
	_press(KEY_D, false)
	_press(KEY_SHIFT, false)
	_press(KEY_SPACE, false)
	await _wait(STOP_TIME)


func _reach(x: float) -> void:
	await _until(func(): return game.player.dog.position.x >= x, "Could not reach %s" % x)


func _restart() -> void:
	_tap(KEY_ESCAPE)
	_tap(KEY_DOWN)
	_tap(KEY_ENTER)
	await _wait(CLOCK_TOLERANCE)
	_expect(not game.room.latched and game.room.clock.remaining == 0, "Restart kept puzzle state")
	_expect(game.player.dog == game.room.eve, "Restart lost Eve")


func _abilities() -> void:
	var clock := game.room.clock
	_tap(KEY_Q)
	_press(KEY_SPACE)
	await _wait(0.3)
	var height := game.room.eve.position.y
	_expect(height < Garden.WALL.position.y, "Eve could not clear the low wall")
	_expect(height > Garden.SHELF.position.y, "Eve could reach the high shelf")
	_expect(absf(clock.elapsed - 0.3 * RoomClock.RATE) < CLOCK_TOLERANCE * 2, "Wrong hazard rate")
	_tap(KEY_TAB)
	_expect(game.player.dog.is_eve and game.paw_time > 0.0, "Switched in mid-air")
	_tap(KEY_ESCAPE)
	var remaining := clock.remaining
	await _wait(STOP_TIME)
	_expect(clock.remaining == remaining and game.room.eve.position.y == height, "Pause advanced the room")
	_tap(KEY_ESCAPE)
	await _wait(LAND_TIME)
	_tap(KEY_TAB)
	_expect(not game.player.dog.is_eve and clock.remaining > 0.0, "Switch cancelled slow time")
	await _wait(clock.remaining + CLOCK_TOLERANCE)
	_tap(KEY_TAB)
	_tap(KEY_Q)
	_expect(clock.remaining == 0.0 and clock.cooldown > 0.0, "Recharged too early")
	await _wait(RoomClock.RECHARGE)
	_tap(KEY_Q)
	_expect(clock.remaining == RoomClock.DURATION, "Power did not recharge")
	await _restart()


func _garden() -> void:
	_expect(game.room is Garden, "Expected the Garden")
	_tap(KEY_TAB)
	_tap(KEY_F)
	await _wait(STOP_TIME)
	_expect(game.room.charlie.trick > 0.0, "Missing paw trick")
	_run_right()
	await _reach(185)
	_press(KEY_SPACE)
	await _reach(420)
	_press(KEY_SPACE, false)
	await _reach(485)
	_press(KEY_SPACE)
	await _reach(645)
	await _stop()
	_expect(game.room.latched, "Charlie missed the latch")
	var waiting := game.room.charlie.position
	_tap(KEY_TAB)
	await _wait(Garden.OPEN_TIME)
	_expect(game.room.charlie.position.is_equal_approx(waiting), "Waiting dog moved")
	_run_right()
	await _reach(197)
	_press(KEY_SPACE)
	await _reach(404)
	_press(KEY_SPACE, false)
	await _reach(824)
	await _stop()
	_expect(game.room.waiting_at_exit and not game.switching_rooms, "One dog opened the exit")
	_tap(KEY_TAB)
	_run_right()
	await _until(func(): return game.switching_rooms, "Garden exit stayed shut")
	await _stop()
	await _until(func(): return game.room is FallenTree, "Expected the stream")
	await _wait(CLOCK_TOLERANCE)


func _stream() -> void:
	_run_right()
	await _reach(278)
	await _stop()
	await _until(func(): return game.room.clock.elapsed >= 1.16, "Branch did not swing")
	_run_right()
	await _until(func(): return not game.room.swept.is_empty(), "Branch missed Eve")
	await _stop()
	await _until(func(): return game.room.swept.is_empty(), "Eve got stuck in the stream")
	_expect(game.room.eve.position.x < FallenTree.NEAR, "Eve recovered on the wrong side")
	_tap(KEY_TAB)
	_run_right()
	await _reach(272)
	await _stop()
	_tap(KEY_TAB)
	await _until(func(): return absf(fposmod(game.room.clock.elapsed, FallenTree.PERIOD) - 2.3) < CLOCK_TOLERANCE, "No crossing window")
	_tap(KEY_Q)
	_run_right()
	await _reach(805)
	await _stop()
	_tap(KEY_TAB)
	_run_right()
	await _until(func(): return game.switching_rooms, "Both dogs could not cross")
	await _stop()
	await _until(func(): return game.room is Burrow, "Expected the Burrow")
	await _wait(CLOCK_TOLERANCE)


func _burrow() -> void:
	_tap(KEY_TAB)
	_run_right()
	await _reach(400)
	_press(KEY_SPACE)
	await _wait(1.5)
	await _stop()
	_expect(not game.room.latched and game.room.charlie.position.x < Burrow.LEDGE.x, "Bypassed the shutter")
	_tap(KEY_TAB)
	await _until(func(): return absf(fposmod(game.room.clock.elapsed, Burrow.PERIOD) - Burrow.TOP) < CLOCK_TOLERANCE, "Shutter did not open")
	_tap(KEY_Q)
	await _wait(STOP_TIME)
	_tap(KEY_TAB)
	_run_right()
	_press(KEY_SPACE)
	await _reach(703)
	await _stop()
	_expect(game.room.latched and not game.room.can_fetch, "Plate or reunion failed")
	_tap(KEY_E)
	_expect(game.mode == Adventure.Mode.PLAY and not game.room.ball.visible, "Fetched before Eve arrived")
	_tap(KEY_TAB)
	_run_right()
	await _reach(760)
	await _stop()
	await _wait(Burrow.ROLL_TIME)
	_expect(game.room.can_fetch, "Ball did not roll out")

	if pad:
		_tap(KEY_TAB)

	_tap(KEY_E)
	_expect(game.mode == Adventure.Mode.COMPLETE, "Fetch failed")
	_expect(game.player.dog.is_eve != pad, "Wrong dog fetched the ball")
	await _wait(STOP_TIME)
	_expect(game.player.dog.carrying_ball and not game.room.ball.visible, "Missing pickup pose")
	var separation := absf(game.room.eve.position.x - game.room.charlie.position.x)
	_expect(absf(separation - Burrow.SITTING_DISTANCE) < Burrow.STOP_DISTANCE, "Dogs overlap after fetching")
	_tap(KEY_ENTER)
	await _wait(CLOCK_TOLERANCE)
	_expect(game.room is Garden and not game.room.latched, "Replay did not reset the chapter")
