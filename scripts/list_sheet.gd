class_name ListSheet
extends PanelContainer
## All your buildings in one overview. Tap one and the planet turns to it.

signal chosen(building: Building)
signal closed

const COLUMNS := 4
const CARD := 168.0
const ORDER := BuildSheet.ORDER

var _title: Label
var _scroll := ScrollContainer.new()
var _grid := GridContainer.new()
var _cards: Array[Dictionary] = []
## Buildings that look the same share one picture.
var _photos := {}


func _init() -> void:
	add_theme_stylebox_override("panel", Ui.box(Ui.GLASS, Ui.EDGE, 14, 2, 14))
	var all := Ui.column(self, 10)
	var head := Ui.row(all, 10)
	head.add_child(Icon.new("find", 40))
	_title = Ui.label(head, "", 30, Ui.TEXT, true)
	Ui.space(head)
	var x := Ui.button(head, "", 20, closed.emit)
	x.custom_minimum_size = Vector2(62, 54)
	var cross := Icon.new("close", 28)
	x.add_child(cross)
	cross.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	all.add_child(_scroll)
	_grid.columns = COLUMNS
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid.add_theme_constant_override("h_separation", 8)
	_grid.add_theme_constant_override("v_separation", 8)
	_scroll.add_child(_grid)


func open() -> void:
	_scroll.scroll_vertical = 0
	show()


func refresh(planet: Planet) -> void:
	var list := planet.buildings.duplicate()
	list.sort_custom(func(a: Building, b: Building) -> bool:
		if a.kind != b.kind:
			return ORDER.find(a.kind) < ORDER.find(b.kind)
		return a.best_tier() > b.best_tier() if a.best_tier() != b.best_tier() else planet.buildings.find(a) < planet.buildings.find(b))
	_title.text = "YOUR BUILDINGS  %d" % list.size()
	while _cards.size() < list.size():
		_cards.append(_make_card(_cards.size()))
	for i in _cards.size():
		_cards[i].box.visible = i < list.size()
		if i < list.size():
			_refresh_card(planet, _cards[i], list[i])
	var rows := ceili(list.size() / float(COLUMNS))
	_scroll.custom_minimum_size.y = minf(rows, 3.45) * (CARD + 8.0)


func _make_card(i: int) -> Dictionary:
	var box := Button.new()
	Ui.style(box, Ui.EDGE, Color(1, 1, 1, 0.05))
	box.custom_minimum_size = Vector2(0, CARD)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.mouse_filter = Control.MOUSE_FILTER_PASS
	box.clip_contents = true
	box.pressed.connect(func() -> void:
		if is_instance_valid(_cards[i].building):
			chosen.emit(_cards[i].building))
	_grid.add_child(box)
	var inner := Ui.column(box, 1)
	inner.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 5)
	var photo := TextureRect.new()
	photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	photo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	photo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	photo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.add_child(photo)
	var title := Ui.centered(Ui.label(inner, "", 19))
	title.clip_text = true
	var state := Ui.centered(Ui.label(inner, "", 18, Color.WHITE, true))
	state.clip_text = true
	var bar := Ui.bar(inner, 7, Color.WHITE)
	return {"box": box, "photo": photo, "title": title, "state": state, "bar": bar, "building": null, "look": ""}


func _refresh_card(planet: Planet, card: Dictionary, b: Building) -> void:
	card.building = b
	var look := "%d %s" % [b.kind, b.tiers]
	if card.look != look:
		card.look = look
		if not _photos.has(look):
			var photo := Photo.new(Vector2i(168, 124))
			add_child(photo)
			photo.shoot(b.kind, b.tiers)
			_photos[look] = photo
		card.photo.texture = _photos[look].get_texture()
	card.title.text = b.title()
	var state := describe(planet, b)
	card.state.text = state[0]
	card.state.modulate = state[1]
	card.bar.value = b.health if b.is_built() or b.ruined else b.progress
	card.bar.modulate = Ui.health_color(b.health) if b.is_built() else Ui.BLUE
	card.photo.modulate = Color(0.5, 0.45, 0.45, 0.6) if b.ruined else Color.WHITE
	var edge: Color = state[1] if state[2] else Ui.EDGE
	if card.get("edge") != edge:
		card["edge"] = edge
		Ui.style(card.box, edge, Color(1, 1, 1, 0.05))


## [what it is doing, colour, does it need you].
static func describe(planet: Planet, b: Building) -> Array:
	if b.ruined:
		return ["DESTROYED", Ui.RED, true]
	if not b.is_built():
		return ["%d%%" % int(b.progress * 100.0), Ui.BLUE, false]
	if b.has_missile():
		return ["MISSILE READY", Ui.RED, true]
	if b.warhead >= 0.0:
		return ["MISSILE %d%%" % int(b.warhead * 100.0), Ui.GOLD, false]
	if b.has_craft():
		return ["SHIP READY", Ui.GREEN, true]
	if b.craft >= 0.0:
		return ["SHIP %d%%" % int(b.craft * 100.0), Ui.GOLD, false]
	if b.kind == Balance.Kind.LAB and planet.project == "" and planet.tech.values().min() < Upgrades.TIERS:
		return ["IDLE", Ui.GOLD, true]
	if b.kind == Balance.Kind.LAB and planet.project != "":
		return ["RESEARCHING", Ui.BLUE, false]
	if Balance.is_weapon(b.kind) and not b.manned:
		return ["NO SOLDIERS", Ui.GOLD, true]
	if b.health < 0.6:
		return ["DAMAGED", Ui.GOLD, true]
	if b.best_tier() == 0:
		return ["NEW", Ui.DIM, false]
	return ["%d-%d-%d" % [b.tiers[0], b.tiers[1], b.tiers[2]], Upgrades.COLORS[b.main_path()], false]
