class_name BuildSheet
extends PanelContainer
## The list of everything you can place on your planet.

signal chosen(kind: int)
signal closed

const ORDER := [Balance.Kind.HOUSE, Balance.Kind.MINE, Balance.Kind.SOLAR, Balance.Kind.WIND, Balance.Kind.CANNON,
	Balance.Kind.LASER, Balance.Kind.SHIELD, Balance.Kind.WORKSHOP, Balance.Kind.BASE, Balance.Kind.LAB, Balance.Kind.REACTOR]

var _cards := {}
var _info: Label
var _selected := -1
var _place: Button


func _init() -> void:
	add_theme_stylebox_override("panel", Ui.box(Ui.GLASS, Ui.EDGE, 14, 2, 14))
	var all := Ui.column(self, 10)
	var head := Ui.row(all)
	Ui.label(head, "BUILD", 30, Ui.TEXT, true)
	Ui.space(head)
	var x := Ui.button(head, "", 20, closed.emit)
	x.custom_minimum_size = Vector2(62, 54)
	_center(x, Icon.new("close", 28))
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	all.add_child(grid)
	for kind: int in ORDER:
		grid.add_child(_card(kind))
	_info = Ui.label(all, "", 23, Ui.DIM)
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info.custom_minimum_size.y = 62
	_place = Ui.button(all, "CHOOSE A SPOT", 28, func() -> void: chosen.emit(_selected), Ui.BLUE, Color("12405c"))
	_place.custom_minimum_size.y = 74


func _center(button: Button, icon: Control) -> void:
	button.add_child(icon)
	icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _card(kind: int) -> Button:
	var info: Dictionary = Balance.BUILDINGS[kind]
	var b := Button.new()
	Ui.style(b)
	b.custom_minimum_size = Vector2(0, 158)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.pressed.connect(func() -> void:
		Sound.play("click")
		_selected = kind)
	var box := Ui.column(b, 0)
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 4)
	var picture := TextureRect.new()
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.size_flags_vertical = Control.SIZE_EXPAND_FILL
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(picture)
	Ui.centered(Ui.label(box, info.name, 20))
	var price := Ui.row(box, 4)
	price.alignment = BoxContainer.ALIGNMENT_CENTER
	price.add_child(Icon.new("ore", 22))
	var cost := Ui.label(price, "", 22, Ui.TEXT, true)
	_cards[kind] = {"button": b, "cost": cost, "picture": picture}
	return b


func open() -> void:
	show()
	if _cards[ORDER[0]].picture.texture == null:
		for kind: int in ORDER:
			_cards[kind].picture.texture = _photo(kind)


func refresh(planet: Planet) -> void:
	if _selected < 0:
		_selected = Balance.Kind.MINE
	for kind: int in _cards:
		var card: Dictionary = _cards[kind]
		var cost := planet.building_cost(kind)
		card.cost.text = str(cost)
		card.cost.modulate = Color.WHITE if planet.ore >= cost else Ui.RED
		card.button.modulate = Color.WHITE if planet.build_problem(kind) == "" else Color(1, 1, 1, 0.62)
		var edge := Ui.BLUE if kind == _selected else Ui.EDGE
		if card.get("edge") != edge:
			card.edge = edge
			Ui.style(card.button, edge, Color("0d2a3d") if kind == _selected else Ui.GLASS)
	var problem := planet.build_problem(_selected)
	_info.text = Balance.BUILDINGS[_selected].info
	_place.disabled = problem != ""
	_place.text = "CHOOSE A SPOT" if problem == "" else problem


## Takes one picture of the real 3D model to use on its button.
func _photo(kind: int) -> ViewportTexture:
	var studio := SubViewport.new()
	studio.size = Vector2i(224, 176)
	studio.own_world_3d = true
	studio.transparent_bg = true
	studio.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(studio)
	var model := MeshInstance3D.new()
	var tiers := [0, 0, 0]
	model.mesh = Models.building(kind, tiers, 0)
	studio.add_child(model)
	var part := MeshInstance3D.new()
	if Balance.is_weapon(kind):
		part.mesh = Models.turret(kind, tiers, 0)
		part.rotation.y = deg_to_rad(-70)
		model.add_child(part)
	elif kind == Balance.Kind.WIND:
		part.mesh = Models.rotor(tiers, 0)
		part.position = Vector3(0, Models.wind_height(tiers) + 0.03, 0.08)
		part.rotation.z = 0.4
		model.add_child(part)
	model.rotation.y = deg_to_rad(28)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, 40, 0)
	sun.light_energy = 1.7
	studio.add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 26
	studio.add_child(cam)
	var tall := 0.42 if kind == Balance.Kind.WIND else 0.22
	cam.position = Vector3(0, 1.45, 2.5) * (1.12 if kind == Balance.Kind.WIND else 1.0)
	cam.basis = Basis.looking_at(Vector3(0, tall, 0) - cam.position)
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.75, 0.83, 1.0)
	env.ambient_light_energy = 0.7
	cam.environment = env
	return studio.get_texture()
