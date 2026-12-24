class_name Sound
extends Node
## Sound effects, music and vibration, each with its own switch.

## At most this many effects sound together. The rest would only be noise.
const MOST := 8
## What always has to be heard: everything else steps back for it.
const ALARMS := ["nuke_launch", "nuke_hit", "siren", "breach", "win", "lose", "alarm", "shatter", "dome_down", "troopship"]
## Small talk and distant noise: only when it is quiet.
const WHISPERS := ["hammer", "mumble_1", "mumble_2", "mumble_3", "mumble_4", "rifle", "ready"]
## The noise of battle: gets softer when a lot happens at once. With the pause between two of the same, in milliseconds.
const BATTLE := {"cannon": 260, "laser": 260, "laser_heavy": 400, "laser_rift": 400, "rocket": 320, "rocket_fast": 320, "rocket_guided": 320,
	"rocket_heavy": 600, "gunfire": 130, "explosion": 220, "splash": 350, "shield_hit": 250, "incoming": 1100, "electric": 400, "aah_1": 900, "aah_2": 900, "aah_3": 900}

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
## 1 right after an alarm, then slowly back to 0. Pushes music and battle to the background.
var _hush := 0.0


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


func _process(delta: float) -> void:
	_hush = maxf(0.0, _hush - delta * 0.35)
	_music.volume_db = -15.0 - 7.0 * _hush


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
	me._drums.volume_db = linear_to_db(maxf(me._drum_level, 0.001)) - 14.0 - 9.0 * me._hush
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
	if now - _last.get(what, -10000) < BATTLE.get(what, 70):
		return
	var alarm := what in ALARMS
	var playing := _voices.filter(func(v: AudioStreamPlayer) -> bool: return v.playing)
	var busy := playing.size()
	if what in WHISPERS:
		if busy > 2 or _hush > 0.2:
			return
	elif BATTLE.has(what):
		if busy >= MOST - 2:
			return
		volume -= 1.3 * maxi(0, busy - 2) + 9.0 * _hush
	elif busy >= MOST and not alarm:
		return
	_last[what] = now
	if not _streams.has(what):
		_streams[what] = load("res://audio/%s.wav" % what)
	if alarm:
		_hush = 1.0
		for v: AudioStreamPlayer in playing:
			if not v.get_meta("alarm", false):
				v.volume_db -= 9.0
	for v in _voices:
		if not v.playing:
			v.stream = _streams[what]
			v.set_meta("alarm", alarm)
			v.volume_db = volume - 5.0
			v.pitch_scale = randf_range(0.94, 1.06) * pitch * pow(Engine.time_scale, 0.45)
			v.play()
			return
