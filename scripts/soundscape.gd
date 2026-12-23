class_name Soundscape
extends Node

const WOODS := preload("res://sounds/woods.ogg")
const BROOK := preload("res://sounds/water.ogg")
const PAW := preload("res://sounds/paw.wav")
const LAND := preload("res://sounds/land.wav")
const COLLAR := preload("res://sounds/collar.wav")
const LATCH := preload("res://sounds/latch.wav")
const CLOSE := preload("res://sounds/close.wav")
const CREAK := preload("res://sounds/creak.wav")
const LEAVES := preload("res://sounds/leaves.wav")
const SPLASH := preload("res://sounds/splash.wav")
const CHIME := preload("res://sounds/chime.wav")
const FOREST_LEVEL := -2.0
const UNDERGROUND_LEVEL := -15.0
const STREAM_LEVEL := -6.0
const STRIDE_VARIATION := 0.08
const MIXER_FADE_TIME := 0.12

var _forest: AudioStreamPlayer
var _water: AudioStreamPlayer
var _creak: AudioStreamPlayer
var _clock: RoomClock


func _ready() -> void:
	if AudioServer.get_driver_name() == "Dummy" and not OS.has_feature("movie"):
		set_process(false)

		return

	_forest = _loop(WOODS)
	_water = _loop(BROOK)


func _loop(stream: AudioStreamOggVorbis) -> AudioStreamPlayer:
	var channel := AudioStreamPlayer.new()
	stream.loop = true
	channel.stream = stream
	add_child(channel)
	channel.play()

	return channel


func enter(room: WoodlandRoom) -> void:
	if not _forest:
		return

	_clock = room.clock
	_forest.volume_db = UNDERGROUND_LEVEL if room is Burrow else FOREST_LEVEL
	_water.volume_db = STREAM_LEVEL
	_water.stream_paused = not room is FallenTree
	room.sound.connect(_cue)

	for dog in room.dogs:
		dog.jumped.connect(_play.bind(LEAVES))
		dog.landed.connect(_play.bind(LAND))
		dog.stepped.connect(_step)


func _step() -> void:
	_play(PAW, 1.0 + randf_range(-STRIDE_VARIATION, STRIDE_VARIATION))


func stop_all() -> void:
	for channel: AudioStreamPlayer in get_children():
		channel.stop()

	await get_tree().create_timer(MIXER_FADE_TIME).timeout


func _cue(cue: StringName) -> void:
	match cue:
		&"switch":
			_play(COLLAR)
		&"slow":
			_play(CHIME, 0.65)
		&"ready":
			_play(CHIME)
		&"arrive":
			_play(COLLAR, 0.8)
		&"swing":
			_play(LEAVES, 0.85)
		&"splash":
			_play(SPLASH)
		&"latch":
			_play(LATCH)
		&"shutter":
			_creak = _play(CREAK)
		&"close":
			_play(CLOSE)
		&"reveal":
			_play(CHIME, 1.25)
		&"fetch":
			_play(CHIME, 1.5)
			_play(COLLAR)


func _process(_delta: float) -> void:
	if is_instance_valid(_creak):
		_creak.pitch_scale = RoomClock.RATE if _clock.remaining > 0.0 else 1.0


func _play(clip: AudioStream, pitch := 1.0) -> AudioStreamPlayer:
	var channel := AudioStreamPlayer.new()
	channel.stream = clip
	channel.pitch_scale = pitch
	add_child(channel)
	channel.finished.connect(channel.queue_free)
	channel.play()

	return channel
