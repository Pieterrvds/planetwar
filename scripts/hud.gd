class_name Hud
extends CanvasLayer
## Everything drawn on top of the game: health, stockpiles, buttons and menus.

signal build_pressed(kind: int)
signal fire_pressed
signal start_pressed
signal again_pressed

const FONT := preload("res://fonts/LilitaOne-Regular.ttf")
const INK := Color("170d33")
const PANEL := Color(0.09, 0.05, 0.2, 0.82)
const CREAM := Color("fff4dc")
const GOLD := Color("ffcf3f")
const RED := Color("ff5470")
const GREEN := Color("6fdc5a")

var _root := Control.new()
var _game := Control.new()
var _menu := Control.new()
var _bars := {}
var _numbers := {}
var _cards := {}
var _fire: Button
var _fire_count: Label
var _message: Label
var _message_time := 0.0


func _ready() -> void:
	var theme := Theme.new()
	theme.default_font = FONT
	theme.default_font_size = 28
	_root.theme = theme
	for c: Control in [_root, _game, _menu]:
		c.set_anchors_preset(Control.PRESET_FULL_RECT)
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_root.add_child(_game)
	_root.add_child(_menu)
	_build_top()
	_build_bottom()
	_keep_clear_of_notch()
	get_viewport().size_changed.connect(_keep_clear_of_notch)


func _process(delta: float) -> void:
	_message_time -= delta
	_message.modulate.a = clampf(_message_time * 2.0, 0.0, 1.0)


# --- Called by the game ---

func refresh(player: Planet, enemy: Planet, placing: int) -> void:
	_bars.player.value = lerpf(_bars.player.value, player.hp, 0.15)
	_bars.enemy.value = lerpf(_bars.enemy.value, enemy.hp, 0.15)
	_numbers.ore.text = "%d  +%.1f" % [player.ore, player.ore_rate()]
	_numbers.energy.text = "%d  +%.1f" % [player.energy, player.energy_rate()]
	_numbers.people.text = "%d" % player.people.size()
	for kind: int in _cards:
		var card: Dictionary = _cards[kind]
		var ok := player.can_afford(kind)
		card.cost.modulate = Color.WHITE if ok else RED
		card.button.modulate = Color.WHITE if ok or placing == kind else Color(0.62, 0.6, 0.72)
		card.button.add_theme_stylebox_override("normal", card.on if placing == kind else card.off)
		card.button.add_theme_stylebox_override("hover", card.on if placing == kind else card.off)
	var total := player.count(Balance.Kind.CANNON)
	var loaded := player.loaded_cannons().size()
	var ready := loaded > 0 and player.energy >= Balance.SHOT_ENERGY
	_fire.modulate = Color.WHITE if ready else Color(0.55, 0.52, 0.65)
	_fire_count.text = "%d of %d ready" % [loaded, total] if total > 0 else "no cannon"
	if placing >= 0:
		var info: Dictionary = Balance.BUILDINGS[placing]
		say("%s: %s\nTap a yellow ring to build it" % [info.name, info.info], GOLD)


func say(text: String, color := CREAM) -> void:
	_message.text = text
	_message.add_theme_color_override("font_color", color)
	_message_time = 2.6


func show_title() -> void:
	_game.hide()
	_show_menu("PLANET\nWAR", GOLD, "Realities are colliding.\nOnly one planet survives.", "PLAY", start_pressed)


func show_game() -> void:
	_menu.hide()
	_game.show()


func show_end(won: bool) -> void:
	_message_time = 0.0
	await get_tree().create_timer(2.2).timeout
	_game.hide()
	if won:
		_show_menu("YOU\nWIN!", GREEN, "The other reality is gone.\nYours lives on.", "PLAY AGAIN", again_pressed)
	else:
		_show_menu("PLANET\nLOST", RED, "Your reality fell apart.\nThere are plenty more.", "TRY AGAIN", again_pressed)


# --- Layout ---

func _build_top() -> void:
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	box.offset_left = 20
	box.offset_right = -20
	box.offset_top = 18
	box.add_theme_constant_override("separation", 12)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_game.add_child(box)

	var health := _row(box, 14)
	_bars.player = _health_bar(health, "YOU", GREEN, false)
	_bars.enemy = _health_bar(health, "ENEMY", RED, true)

	var stock := _row(box, 10)
	for kind: String in ["ore", "energy", "people"]:
		var pill := PanelContainer.new()
		pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pill.size_flags_stretch_ratio = 0.6 if kind == "people" else 1.0
		pill.add_theme_stylebox_override("panel", _style(PANEL, 24, 0, INK, 14, 6))
		stock.add_child(pill)
		var line := _row(pill, 8)
		line.add_child(Icon.new(kind))
		_numbers[kind] = _label(line, "0", 27, CREAM)

	_message = _label(box, "", 30, CREAM)
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func _build_bottom() -> void:
	var line := _row(_game, 12)
	line.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	line.offset_left = 20
	line.offset_right = -20
	line.offset_top = -212
	line.offset_bottom = -22
	line.grow_vertical = Control.GROW_DIRECTION_BEGIN
	for kind: int in Balance.BUILDINGS:
		line.add_child(_build_card(kind))

	_fire = Button.new()
	_fire.custom_minimum_size = Vector2(190, 190)
	_fire.size_flags_horizontal = Control.SIZE_SHRINK_END
	_fire.focus_mode = Control.FOCUS_NONE
	_style_button(_fire, RED, 95)
	_fire.pressed.connect(fire_pressed.emit)
	line.add_child(_fire)
	var words := VBoxContainer.new()
	words.set_anchors_preset(Control.PRESET_FULL_RECT)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_theme_constant_override("separation", -2)
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fire.add_child(words)
	_label(words, "FIRE", 54, CREAM).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_fire_count = _label(words, "", 22, CREAM)
	_fire_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _build_card(kind: int) -> Button:
	var info: Dictionary = Balance.BUILDINGS[kind]
	var button := Button.new()
	button.custom_minimum_size = Vector2(0, 190)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.focus_mode = Control.FOCUS_NONE
	var off := _style(Color("33246b"), 26, 5, Color("5a45a8"))
	var on := _style(Color("5b3fb8"), 26, 7, GOLD)
	for s in ["normal", "hover", "pressed"]:
		button.add_theme_stylebox_override(s, on if s == "pressed" else off)
	button.pressed.connect(func() -> void: build_pressed.emit(kind))

	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.offset_top = 8
	box.offset_bottom = -10
	box.add_theme_constant_override("separation", 0)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(box)
	var picture := TextureRect.new()
	picture.texture = _photo(kind)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.size_flags_vertical = Control.SIZE_EXPAND_FILL
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(picture)
	_label(box, info.name, 25, CREAM).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var price := _row(box, 6)
	price.alignment = BoxContainer.ALIGNMENT_CENTER
	price.add_child(Icon.new("ore", 26))
	var cost := _label(price, str(info.cost), 26, CREAM)
	_cards[kind] = {"button": button, "cost": cost, "on": on, "off": off}
	return button


## Takes one picture of the real 3D model to use on its button.
func _photo(kind: int) -> ViewportTexture:
	var studio := SubViewport.new()
	studio.size = Vector2i(256, 256)
	studio.own_world_3d = true
	studio.transparent_bg = true
	studio.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(studio)
	var model := MeshInstance3D.new()
	model.mesh = Models.building(kind, Reality.EARTH)
	studio.add_child(model)
	if kind == Balance.Kind.CANNON:
		var turret := MeshInstance3D.new()
		turret.mesh = Models.cannon_turret(Reality.EARTH)
		turret.rotation.y = deg_to_rad(-70)
		model.add_child(turret)
	model.rotation.y = deg_to_rad(28)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 35, 0)
	studio.add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 30
	studio.add_child(cam)
	cam.position = Vector3(0, 1.5, 2.6)
	cam.basis = Basis.looking_at(Vector3(0, 0.3, 0) - cam.position)
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.8, 0.78, 1.0)
	env.ambient_light_energy = 0.6
	cam.environment = env
	return studio.get_texture()


func _show_menu(title: String, color: Color, text: String, action: String, pressed: Signal) -> void:
	for c in _menu.get_children():
		c.queue_free()
	_menu.show()
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.offset_top = 90
	box.offset_bottom = -80
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_menu.add_child(box)
	var head := _label(box, title, 150, color)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head.add_theme_constant_override("outline_size", 34)
	head.add_theme_constant_override("line_spacing", -34)
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(gap)
	var line := _label(box, text, 36, CREAM)
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	line.add_theme_constant_override("outline_size", 14)
	var space := Control.new()
	space.custom_minimum_size.y = 26
	box.add_child(space)
	var button := Button.new()
	button.text = action
	button.custom_minimum_size = Vector2(400, 120)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 54)
	_style_button(button, Color("f2a81d"), 40)
	for s in ["font_color", "font_hover_color", "font_pressed_color"]:
		button.add_theme_color_override(s, CREAM)
	button.pressed.connect(pressed.emit)
	box.add_child(button)


## Phones have notches and rounded corners. Stay out of them.
func _keep_clear_of_notch() -> void:
	if not OS.has_feature("mobile") or OS.has_feature("web"):
		return
	var screen := Vector2(DisplayServer.window_get_size())
	var safe := DisplayServer.get_display_safe_area()
	var factor := _root.get_viewport_rect().size.y / screen.y
	_root.offset_top = safe.position.y * factor
	_root.offset_bottom = -(screen.y - safe.end.y) * factor


# --- Building blocks ---

func _row(parent: Node, gap: int) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", gap)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(row)
	return row


func _label(parent: Node, text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", INK)
	l.add_theme_constant_override("outline_size", 8)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l


func _health_bar(parent: Node, title: String, color: Color, mirrored: bool) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.max_value = Balance.PLANET_HP
	bar.value = Balance.PLANET_HP
	bar.step = 0.01
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 50)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if mirrored:
		bar.fill_mode = ProgressBar.FILL_END_TO_BEGIN
	bar.add_theme_stylebox_override("background", _style(PANEL, 18, 5, INK))
	bar.add_theme_stylebox_override("fill", _style(color, 18, 5, INK))
	parent.add_child(bar)
	var name_label := _label(bar, title, 26, CREAM)
	name_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	name_label.offset_left = 18
	name_label.offset_right = -18
	name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if mirrored else HORIZONTAL_ALIGNMENT_LEFT
	return bar


func _style(fill: Color, radius: int, border := 0, edge := INK, pad_x := 0, pad_y := 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.set_corner_radius_all(radius)
	s.set_border_width_all(border)
	s.border_color = edge
	s.content_margin_left = pad_x
	s.content_margin_right = pad_x
	s.content_margin_top = pad_y
	s.content_margin_bottom = pad_y
	return s


## Chunky toy-like button with a thick lower edge.
func _style_button(button: Button, color: Color, radius: int) -> void:
	var up := _style(color, radius, 5, color.lightened(0.3))
	up.border_width_bottom = 14
	up.border_color = color.darkened(0.4)
	var down := up.duplicate() as StyleBoxFlat
	down.bg_color = color.darkened(0.15)
	down.border_width_bottom = 5
	button.add_theme_stylebox_override("normal", up)
	button.add_theme_stylebox_override("hover", up)
	button.add_theme_stylebox_override("pressed", down)
	button.add_theme_color_override("font_outline_color", INK)
	button.add_theme_constant_override("outline_size", 10)
