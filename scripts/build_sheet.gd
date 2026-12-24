class_name BuildSheet
extends PanelContainer
## The list of everything you can place on your planet.

signal chosen(kind: int)
signal closed

const ORDER := [Balance.Kind.HOUSE, Balance.Kind.MINE, Balance.Kind.SOLAR, Balance.Kind.WIND, Balance.Kind.CANNON,
	Balance.Kind.LASER, Balance.Kind.SHIP, Balance.Kind.SHIELD, Balance.Kind.WORKSHOP, Balance.Kind.BASE, Balance.Kind.LAB, Balance.Kind.REACTOR,
	Balance.Kind.PAD]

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
	grid.columns = 5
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
	b.custom_minimum_size = Vector2(0, 150)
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
	Ui.centered(Ui.label(box, info.name, 19))
	var price := Ui.row(box, 4)
	price.alignment = BoxContainer.ALIGNMENT_CENTER
	price.add_child(Icon.new("ore", 22))
	var cost := Ui.label(price, "", 22, Ui.TEXT, true)
	_cards[kind] = {"button": b, "cost": cost, "picture": picture}
	return b


## The picture of a kind of building, taken when it is first needed.
func picture(kind: int) -> Texture2D:
	if _cards[kind].picture.texture == null:
		_cards[kind].picture.texture = _photo(kind)
	return _cards[kind].picture.texture


func open() -> void:
	show()
	for kind: int in ORDER:
		picture(kind)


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
	if _selected == Balance.Kind.SHIP:
		_info.text += " Fleet: %d of %d." % [planet.count(Balance.Kind.SHIP, false), planet.fleet_limit()]
	if _selected != Balance.Kind.SHIP:
		_info.text += " " + size_text(_selected as Balance.Kind)
	_place.disabled = problem != ""
	_place.text = ("CHOOSE A SPOT AT SEA" if _selected == Balance.Kind.SHIP else "CHOOSE A SPOT") if problem == "" else problem


## How much ground a building takes, compared with a Habitat.
static func size_text(kind: Balance.Kind) -> String:
	var share: float = pow(Balance.BUILDINGS[kind].room / Balance.BUILDINGS[Balance.Kind.HOUSE].room, 2.0)
	if share < 0.8:
		return "Takes very little ground."
	if share < 1.2:
		return "Takes little ground."
	return "Takes the ground of %s Habitats." % ("one and a half" if share < 1.75 else ("two and a half" if share > 2.2 and share < 2.75 else str(roundi(share))))


## A picture of the real 3D model for its button.
func _photo(kind: int) -> ViewportTexture:
	var studio := Photo.new()
	add_child(studio)
	studio.shoot(kind as Balance.Kind, [0, 0, 0])
	return studio.get_texture()
