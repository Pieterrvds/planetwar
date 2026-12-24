class_name Sound
extends Node
## Sound effects, music and vibration, each with its own switch.

static var me: Sound

var effects_on: bool = SaveGame.setting("effects", true)
var music_on: bool = SaveGame.setting("music", true)
var buzz_on: bool = SaveGame.setting("buzz", true)

var _voices: Array[AudioStreamPlayer] = []
var _music := AudioStreamPlayer.new()
var _drums := AudioStreamPlayer.new()
var _drum_level := 0.0
var _streams := {}
var _last := {}


func _ready() -> void:
	me = self
	for i in 18:
		var v := AudioStreamPlayer.new()
		add_child(v)
		_voices.append(v)
	_loop(_music, preload("res://audio/music.wav"))
	_music.volume_db = -15.0
	_loop(_drums, preload("res://audio/drums.wav"))
	_drums.volume_db = -60.0
	apply()


func _loop(player: AudioStreamPlayer, tune: AudioStreamWAV) -> void:
	tune.loop_mode = AudioStreamWAV.LOOP_FORWARD
	tune.loop_end = int(tune.get_length() * tune.mix_rate)
	player.stream = tune
	add_child(player)


## War drums under the music: 0 is silent, 1 is as loud as they get.
static func tension(level: float, delta: float) -> void:
	if me == null:
		return
	me._drum_level = move_toward(me._drum_level, level, delta * 0.25)
	me._drums.volume_db = linear_to_db(maxf(me._drum_level, 0.001)) - 14.0
	var wanted: bool = me.music_on and me._drum_level > 0.01
	if wanted and not me._drums.playing:
		me._drums.play()
	elif not wanted and me._drums.playing:
		me._drums.stop()


func apply() -> void:
	if music_on and not _music.playing:
		_music.play()
	elif not music_on:
		_music.stop()


func toggle(which: String) -> void:
	var now: bool = not get(which + "_on")
	set(which + "_on", now)
	SaveGame.store_setting(which, now)
	apply()


## In slow motion everything sounds deeper.
static func play(what: String, volume := 0.0, pitch := 1.0) -> void:
	if me and me.effects_on:
		me._play(what, volume, pitch)


static func buzz(milliseconds: int) -> void:
	if me and me.buzz_on:
		Input.vibrate_handheld(milliseconds)


func _play(what: String, volume: float, pitch: float) -> void:
	# The same sound many times at once is only noise.
	var now := Time.get_ticks_msec()
	if now - _last.get(what, -1000) < 70:
		return
	_last[what] = now
	if not _streams.has(what):
		_streams[what] = load("res://audio/%s.wav" % what)
	for v in _voices:
		if not v.playing:
			v.stream = _streams[what]
			v.volume_db = volume - 5.0
			v.pitch_scale = randf_range(0.94, 1.06) * pitch * pow(Engine.time_scale, 0.45)
			v.play()
			return
