class_name Menus
extends Control
## Title, new game, pause and end screens.

signal start_pressed(length: int, difficulty: int)
signal continue_pressed
signal resume_pressed
signal quit_pressed
signal title_pressed

var _length := 1
var _difficulty := 1


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func close() -> void:
	Ui.clear(self)
	hide()


func _page(dark: float) -> VBoxContainer:
	Ui.clear(self)
	show()
	var shade := ColorRect.new()
	shade.color = Color(0.01, 0.015, 0.03, dark)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# Wide enough for every screen.
	shade.offset_left = -4000
	shade.offset_right = 4000
	add_child(shade)
	var page := Ui.column(self, 16)
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	page.offset_left = 50
	page.offset_right = -50
	page.offset_top = 90
	page.offset_bottom = -70
	return page


func _heading(page: Node, words: String, size: int, color := Ui.TEXT) -> Label:
	var l := Ui.centered(Ui.label(page, words, size, color, true))
	l.add_theme_constant_override("line_spacing", -70)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("shadow_offset_y", 4)
	return l


func _text(page: Node, words: String, size := 27, color := Ui.DIM) -> Label:
	var l := Ui.centered(Ui.label(page, words, size, color))
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func _big(page: Node, words: String, action: Callable, main := false) -> Button:
	var b := Ui.button(page, words, 34, func() -> void:
		Sound.play("click")
		action.call(), Ui.BLUE if main else Ui.EDGE, Color("12405c") if main else Ui.GLASS)
	b.custom_minimum_size.y = 96
	return b


func title() -> void:
	var page := _page(0.0)
	_heading(page, "PLANET\nWAR", 138)
	_text(page, "Realities are colliding.\nOnly one planet survives.", 29, Ui.TEXT)
	Ui.space(page)
	var saved := SaveGame.read()
	if not saved.is_empty():
		var info: Dictionary = Balance.LENGTHS[int(saved.length)]
		var left: float = (info.peace + info.minutes) * 60.0 - saved.elapsed
		_big(page, "CONTINUE  ·  %s left" % Ui.clock(maxf(left, 0.0)), continue_pressed.emit, true)
	_big(page, "NEW GAME", setup, saved.is_empty())


func setup() -> void:
	var page := _page(0.45)
	_heading(page, "NEW GAME", 64)
	Ui.space(page)
	_text(page, "Time until the planets collide")
	_choice(page, Balance.LENGTHS, _length, func(i: int) -> void: _length = i)
	_text(page, "Strength of your enemies").custom_minimum_size.y = 70
	_choice(page, Balance.DIFFICULTIES, _difficulty, func(i: int) -> void: _difficulty = i)
	_text(page, "Your match is saved automatically.\nStop whenever you like and continue tomorrow.", 24).custom_minimum_size.y = 110
	Ui.space(page)
	if SaveGame.exists():
		_text(page, "This replaces your saved match.", 24, Ui.GOLD)
	_big(page, "START", func() -> void: start_pressed.emit(_length, _difficulty), true)
	_big(page, "BACK", title)


func _choice(page: Node, options: Array, now: int, pick: Callable) -> void:
	var line := Ui.row(page, 10)
	var buttons: Array[Button] = []
	for i in options.size():
		var words: String = options[i].name
		if options[i].has("text"):
			words += "\n" + options[i].text
		var b := Ui.button(line, words, 27, func() -> void:
			Sound.play("click")
			pick.call(i)
			for j in buttons.size():
				_mark(buttons[j], j == i))
		b.custom_minimum_size.y = 104
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		buttons.append(b)
		_mark(b, i == now)


func _mark(b: Button, on: bool) -> void:
	Ui.style(b, Ui.GOLD if on else Ui.EDGE, Color("3a2f12") if on else Ui.GLASS)


func pause() -> void:
	var page := _page(0.72)
	_heading(page, "PAUSED", 72)
	_text(page, "Your match has been saved.")
	Ui.space(page)
	for which: Array in [["effects", "Sound"], ["music", "Music"], ["buzz", "Vibration"]]:
		var b := Ui.button(page, "", 30, Callable())
		b.custom_minimum_size.y = 80
		var update := func() -> void: b.text = "%s: %s" % [which[1], "on" if Sound.me.get(which[0] + "_on") else "off"]
		update.call()
		b.pressed.connect(func() -> void:
			Sound.me.toggle(which[0])
			Sound.play("click")
			Sound.buzz(40)
			update.call())
	Ui.space(page)
	_big(page, "RESUME", resume_pressed.emit, true)
	_big(page, "SAVE AND QUIT", quit_pressed.emit)


func end(won: bool, collided: bool, minutes: int) -> void:
	var page := _page(0.35)
	_heading(page, "YOUR\nPLANET\nSURVIVES" if won else "PLANET\nLOST", 100, Ui.GREEN if won else Ui.RED)
	if collided:
		_text(page, "The realities crashed together. Yours was the strongest." if won
			else "The realities crashed together. Another planet was stronger.", 29, Ui.TEXT)
	else:
		_text(page, "Every other reality is gone." if won else "Your reality fell apart. There are plenty more.", 29, Ui.TEXT)
	_text(page, "The match lasted %d minutes." % minutes)
	Ui.space(page)
	_big(page, "NEW GAME", setup, true)
	_big(page, "MAIN MENU", title_pressed.emit)
