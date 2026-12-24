class_name Hud
extends CanvasLayer
## Everything drawn on top of the game: planets, stockpiles, clock, buttons, sheets, Lotte and menus.

signal planet_pressed(index: int)
signal main_pressed  # BUILD on your planet, HOME anywhere else
signal shield_pressed
signal fire_pressed
signal auto_pressed
signal map_pressed
signal speed_pressed
signal pause_pressed
signal skip_pressed
signal anywhere_pressed

var overlay := Overlay.new()
var build_sheet := BuildSheet.new()
var building_sheet := BuildingSheet.new()
var menus := Menus.new()
var lotte := Lotte.new()

var _root := Control.new()
var _game := Control.new()
var _chips: Array[Dictionary] = []
var _numbers := {}
var _speed: Button
var _clock: Label
var _clock_bar: ProgressBar
var _skip: Button
var _message: Label
var _message_box: PanelContainer
var _message_time := 0.0
var _actions := {}
var _bottom: HBoxContainer
var _target_panel: PanelContainer
var _target_text: Label


func _ready() -> void:
	var theme := Theme.new()
	theme.default_font = Ui.FONT
	theme.default_font_size = 24
	_root.theme = theme
	for c: Control in [_root, _game, menus]:
		c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_root.add_child(overlay)
	_root.add_child(_game)
	_build_top()
	_build_bottom()
	_game.add_child(lotte)
	for sheet: Control in [build_sheet, building_sheet]:
		_game.add_child(sheet)
		sheet.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		sheet.grow_vertical = Control.GROW_DIRECTION_BEGIN
		sheet.offset_left = 12
		sheet.offset_right = -12
		sheet.offset_bottom = -14
		sheet.hide()
	_root.add_child(menus)
	_keep_clear_of_notch()
	get_viewport().size_changed.connect(_keep_clear_of_notch)


# --- Called by the game ---

func refresh(delta: float, war: War, camera: ViewCamera, speed: int, placing: bool) -> void:
	var p := war.player()
	for i in _chips.size():
		_refresh_chip(_chips[i], war.planets[i], camera, war)
	_numbers.ore.text = "%s  +%s" % [Ui.number(p.ore), _rate(p.ore_rate())]
	_numbers.energy.text = "%s  +%s" % [Ui.number(p.energy), _rate(p.energy_rate())]
	_numbers.soldiers.text = "%d/%d" % [p.soldiers_used(), p.soldiers()]
	_speed.text = "%dx" % speed
	_refresh_clock(war)
	var home := camera.view == ViewCamera.View.PLANET and camera.focus == p
	_label_action("main", "BUILD" if home else "HOME", "build" if home else "home", true)
	var domes := p.count(Balance.Kind.SHIELD)
	var ready := p.ready_domes().size()
	_label_action("shield", "SHIELD" if domes == 0 or ready > 0 else _dome_wait(p), "shield", ready > 0, p.buildings.any(
		func(b: Building) -> bool: return b.dome_up()))
	_label_action("fire", "FIRE", "fire", not p.loaded_weapons().is_empty() and p.target != null)
	_label_action("auto", "AUTO ON" if p.auto_fire else "AUTO OFF", "auto", true, p.auto_fire)
	_label_action("map", "MAP", "map", true, camera.view == ViewCamera.View.MAP)
	var sheet := build_sheet.visible or building_sheet.visible
	_bottom.visible = not sheet
	if build_sheet.visible:
		build_sheet.refresh(p)
	if building_sheet.visible:
		building_sheet.refresh(p)
	var enemy := camera.focus if camera.view == ViewCamera.View.PLANET and camera.focus != p else null
	_target_panel.visible = enemy != null and enemy.in_play()
	if _target_panel.visible:
		_target_text.text = _target_line(p, enemy)
	lotte.lift = _target_panel.size.y + 10.0 if _target_panel.visible else 0.0
	lotte.tick(delta, sheet or placing)
	for s: Control in [build_sheet, building_sheet]:
		# Shrink again when a row disappeared.
		s.offset_top = s.offset_bottom
	_message_time -= delta
	_message_box.modulate.a = clampf(_message_time * 2.0, 0.0, 1.0)
	_message_box.visible = _message_time > 0.0


func say(text: String, color := Ui.TEXT, seconds := 2.8) -> void:
	_message.text = text
	_message.add_theme_color_override("font_color", color)
	_message_time = seconds


func show_game(on: bool) -> void:
	_game.visible = on
	overlay.visible = on


func close_sheets() -> void:
	build_sheet.hide()
	building_sheet.hide()
	overlay.selected = null


func sheet_open() -> bool:
	return build_sheet.visible or building_sheet.visible


# --- Refreshing ---

func _rate(n: float) -> String:
	return Ui.number(n) if n >= 100.0 else "%.1f" % n


func _refresh_chip(chip: Dictionary, p: Planet, camera: ViewCamera, war: War) -> void:
	if not p.arrived:
		chip.name.text = "?"
		chip.share.text = ""
		chip.bar.value = 0.0
		chip.button.disabled = true
		return
	chip.button.disabled = not p.alive()
	chip.name.text = "YOU" if p.index == 0 else String(p.palette.name).to_upper()
	chip.share.text = "%d%%" % ceili(100.0 * p.hp / p.max_hp) if p.alive() else "LOST"
	chip.bar.value = p.hp / p.max_hp
	var here := camera.view == ViewCamera.View.PLANET and camera.focus == p
	var edge := Ui.EDGE
	if war.player().target == p:
		edge = Ui.RED
	if here:
		edge = Ui.BLUE
	if chip.get("edge") != edge:
		chip["edge"] = edge
		Ui.style(chip.button, edge)


func _refresh_clock(war: War) -> void:
	var peace := war.peace_left()
	_skip.visible = peace > 0.0
	if peace > 0.0:
		_clock.text = "TIME TO BUILD   %s" % Ui.clock(peace)
		_clock_bar.value = 1.0 - peace / war.peace_time()
		_clock_bar.modulate = Ui.BLUE
	else:
		var phase := Balance.phase(war.closeness())
		_clock.text = "COLLISION IN  %s   ·   %s" % [Ui.clock(war.time_left()), Balance.PHASES[phase][1]]
		_clock_bar.value = war.closeness()
		_clock_bar.modulate = [Ui.BLUE, Ui.BLUE, Ui.GOLD, Ui.RED][phase]


func _dome_wait(p: Planet) -> String:
	var soonest := INF
	for b in p.buildings:
		if b.kind == Balance.Kind.SHIELD and b.is_active():
			soonest = minf(soonest, b.cooldown)
	return "%d s" % ceili(soonest) if soonest < INF else "SHIELD"


func _target_line(p: Planet, enemy: Planet) -> String:
	var weapons := enemy.count(Balance.Kind.CANNON) + enemy.count(Balance.Kind.LASER)
	var line := "%d buildings, %d weapons, %d domes\n" % [enemy.buildings.size(), weapons, enemy.count(Balance.Kind.SHIELD)]
	if p.target != enemy:
		return line + "Tap a spot to fire here"
	if p.aim == Vector3.ZERO:
		return line + "Firing at anything. Tap a spot to aim"
	for b in enemy.buildings:
		if b.dir.angle_to(p.aim) < 0.1:
			return line + ("Aiming at the ruins of a %s" % b.title() if b.ruined
				else "Aiming at a %s, health %d%%" % [b.title(), ceili(b.health * 100.0)])
	return line + "Aiming at this spot"


# --- Layout ---

func _build_top() -> void:
	var box := Ui.column(_game, 8)
	box.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	box.offset_left = 14
	box.offset_right = -14
	box.offset_top = 14

	var planets := Ui.row(box, 8)
	for i in Reality.ALL.size():
		var b := Button.new()
		Ui.style(b)
		b.custom_minimum_size.y = 62
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func() -> void: planet_pressed.emit(i))
		planets.add_child(b)
		var inner := Ui.column(b, 3)
		inner.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 8)
		var line := Ui.row(inner, 4)
		var name_label := Ui.label(line, "", 23, Reality.ALL[i].accent, true)
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var share := Ui.label(line, "", 23)
		var health := Ui.bar(inner, 9, Reality.ALL[i].accent)
		_chips.append({"button": b, "name": name_label, "share": share, "bar": health})

	var stock := Ui.row(box, 8)
	for kind: String in ["ore", "energy", "soldiers"]:
		var pill := Ui.panel(stock, Ui.GLASS, Ui.EDGE, 6)
		pill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pill.size_flags_stretch_ratio = 0.62 if kind == "soldiers" else 1.0
		pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var line := Ui.row(pill, 6)
		line.add_child(Icon.new(kind, 28))
		_numbers[kind] = Ui.label(line, "0", 23)
	_speed = Ui.button(stock, "1x", 25, speed_pressed.emit)
	_speed.custom_minimum_size = Vector2(62, 54)
	var pause := Ui.button(stock, "", 25, pause_pressed.emit)
	pause.custom_minimum_size = Vector2(62, 54)
	var bars := Icon.new("pause", 30)
	pause.add_child(bars)
	bars.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var time := Ui.panel(box, Ui.GLASS, Ui.EDGE, 6)
	time.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var line := Ui.row(time, 10)
	var middle := Ui.column(line, 3)
	middle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	middle.alignment = BoxContainer.ALIGNMENT_CENTER
	_clock = Ui.centered(Ui.label(middle, "", 22))
	_clock_bar = Ui.bar(middle, 7, Color.WHITE)
	_skip = Ui.button(line, "I'M READY", 21, skip_pressed.emit, Ui.BLUE, Color("12405c"))
	_skip.custom_minimum_size = Vector2(130, 50)

	_message_box = Ui.panel(box, Color(0.02, 0.03, 0.05, 0.82), Color(0, 0, 0, 0), 9)
	_message_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_message_box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_message = Ui.centered(Ui.label(_message_box, "", 25))


func _build_bottom() -> void:
	_bottom = Ui.row(_game, 8)
	_bottom.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_bottom.offset_left = 14
	_bottom.offset_right = -14
	_bottom.offset_top = -138
	_bottom.offset_bottom = -18
	_action("main", main_pressed, Ui.BLUE, Color("12405c"))
	_action("shield", shield_pressed, Ui.EDGE, Ui.GLASS)
	_action("fire", fire_pressed, Ui.RED, Color("4a1712"))
	_action("auto", auto_pressed, Ui.EDGE, Ui.GLASS)
	_action("map", map_pressed, Ui.EDGE, Ui.GLASS)

	_target_panel = Ui.panel(_game, Ui.GLASS, Ui.RED, 12)
	_target_panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_target_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_target_panel.offset_left = 14
	_target_panel.offset_right = -14
	_target_panel.offset_bottom = -150
	var line := Ui.row(_target_panel, 10)
	_target_text = Ui.label(line, "", 23)
	_target_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var anywhere := Ui.button(line, "FIRE\nANYWHERE", 21, anywhere_pressed.emit, Ui.RED, Color("4a1712"))
	anywhere.custom_minimum_size = Vector2(150, 70)


func _action(key: String, pressed: Signal, edge: Color, fill: Color) -> void:
	var b := Button.new()
	Ui.style(b, edge, fill, 14)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.pressed.connect(pressed.emit)
	_bottom.add_child(b)
	var box := Ui.column(b, 4)
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	var icon := Icon.new("map", 52)
	box.add_child(icon)
	var label := Ui.centered(Ui.label(box, "", 22, Ui.TEXT, true))
	_actions[key] = {"button": b, "icon": icon, "label": label}


func _label_action(key: String, text: String, icon: String, usable: bool, lit := false) -> void:
	var a: Dictionary = _actions[key]
	a.label.text = text
	a.button.modulate = Color.WHITE if usable or lit else Color(1, 1, 1, 0.5)
	var color := Ui.GREEN if lit else Ui.TEXT
	if a.icon.kind != icon or a.icon.color != color:
		a.icon.kind = icon
		a.icon.color = color
		a.icon.queue_redraw()


## Phones have notches and rounded corners. Stay out of them.
func _keep_clear_of_notch() -> void:
	# On a wide screen the buttons stay together in the middle.
	var spare := maxf(0.0, (_root.get_viewport_rect().size.x - 860.0) * 0.5)
	for c: Control in [_game, menus]:
		c.offset_left = spare
		c.offset_right = -spare
	if not OS.has_feature("mobile") or OS.has_feature("web"):
		return
	var screen := Vector2(DisplayServer.window_get_size())
	var safe := DisplayServer.get_display_safe_area()
	var factor := _root.get_viewport_rect().size.y / screen.y
	_root.offset_top = safe.position.y * factor
	_root.offset_bottom = -(screen.y - safe.end.y) * factor
