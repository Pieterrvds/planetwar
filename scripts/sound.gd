class_name Sound
extends Node
## Sound effects, music and vibration, each with its own switch.

static var me: Sound

var effects_on: bool = SaveGame.setting("effects", true)
var music_on: bool = SaveGame.setting("music", true)
var buzz_on: bool = SaveGame.setting("buzz", true)

var _voices: Array[AudioStreamPlayer] = []
var _music := AudioStreamPlayer.new()
var _streams := {}
var _last := {}


func _ready() -> void:
	me = self
	for i in 10:
		var v := AudioStreamPlayer.new()
		add_child(v)
		_voices.append(v)
	var tune: AudioStreamWAV = preload("res://audio/music.wav")
	tune.loop_mode = AudioStreamWAV.LOOP_FORWARD
	tune.loop_end = int(tune.get_length() * tune.mix_rate)
	_music.stream = tune
	_music.volume_db = -15.0
	add_child(_music)
	apply()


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


static func play(what: String, volume := 0.0) -> void:
	if me and me.effects_on:
		me._play(what, volume)


static func buzz(milliseconds: int) -> void:
	if me and me.buzz_on:
		Input.vibrate_handheld(milliseconds)


func _play(what: String, volume: float) -> void:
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
			v.pitch_scale = randf_range(0.94, 1.06)
			v.play()
			return
