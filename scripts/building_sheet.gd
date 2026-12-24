class_name BuildingSheet
extends PanelContainer
## Everything about one of your buildings: health, repairs, upgrades and, in a lab, research.

signal upgrade_pressed(path: int)
signal repair_pressed
signal rebuild_pressed
signal sell_pressed
signal research_pressed(field: String)
signal closed

var building: Building

var _title: Label
var _state: Label
var _health: ProgressBar
var _health_text: Label
var _repair: Button
var _sell: Button
var _sell_armed := false
var _paths: Array[Dictionary] = []
var _lab: Control
var _fields := {}


func _init() -> void:
	add_theme_stylebox_override("panel", Ui.box(Ui.GLASS, Ui.EDGE, 14, 2, 14))
	var all := Ui.column(self, 10)
	var head := Ui.row(all)
	var names := Ui.column(head, -4)
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title = Ui.label(names, "", 31, Ui.TEXT, true)
	_state = Ui.label(names, "", 21, Ui.DIM)
	var x := Ui.button(head, "", 20, closed.emit)
	x.custom_minimum_size = Vector2(62, 54)
	x.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var cross := Icon.new("close", 28)
	x.add_child(cross)
	cross.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var care := Ui.row(all, 10)
	var life := Ui.column(care, 2)
	life.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	life.alignment = BoxContainer.ALIGNMENT_CENTER
	_health_text = Ui.label(life, "", 21)
	_health = Ui.bar(life, 16, Ui.GREEN)
	_repair = Ui.button(care, "REPAIR", 23, _on_repair, Ui.GREEN, Color("17402a"))
	_repair.custom_minimum_size = Vector2(196, 64)
	_sell = Ui.button(care, "", 21, _on_sell)
	_sell.custom_minimum_size = Vector2(140, 64)

	_lab = Ui.row(all, 8)
	for field: String in Balance.FIELDS:
		var b := Ui.button(_lab, "", 20, func() -> void: research_pressed.emit(field), Ui.BLUE, Color("10304a"))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.y = 84
		_fields[field] = b

	var paths := Ui.row(all, 8)
	for i in 3:
		_paths.append(_path_card(paths, i))


func _path_card(parent: Node, path: int) -> Dictionary:
	var b := Button.new()
	Ui.style(b)
	b.custom_minimum_size = Vector2(0, 254)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.pressed.connect(func() -> void: upgrade_pressed.emit(path))
	parent.add_child(b)
	var box := Ui.column(b, 2)
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 10)
	var title := Ui.centered(Ui.label(box, "", 19, Ui.BLUE))
	var pips := Ui.row(box, 5)
	pips.alignment = BoxContainer.ALIGNMENT_CENTER
	var dots: Array[Panel] = []
	for i in Upgrades.TIERS:
		var dot := Panel.new()
		dot.custom_minimum_size = Vector2(25, 9)
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pips.add_child(dot)
		dots.append(dot)
	var name_label := Ui.centered(Ui.label(box, "", 24, Ui.TEXT, true))
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var text := Ui.centered(Ui.label(box, "", 20, Ui.DIM))
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var price := Ui.row(box, 5)
	price.alignment = BoxContainer.ALIGNMENT_CENTER
	var icon := Icon.new("ore", 24)
	price.add_child(icon)
	var cost := Ui.label(price, "", 24, Ui.TEXT, true)
	return {"button": b, "title": title, "dots": dots, "name": name_label, "text": text, "icon": icon, "cost": cost}


func open(b: Building) -> void:
	building = b
	_sell_armed = false
	show()


func refresh(planet: Planet) -> void:
	if building == null or not is_instance_valid(building) or not building in planet.buildings:
		closed.emit()
		return
	var b := building
	_title.text = b.title()
	_refresh_health(planet, b)
	_lab.visible = b.kind == Balance.Kind.LAB and b.is_active()
	if _lab.visible:
		_refresh_lab(planet)
	for path in 3:
		_refresh_path(planet, b, path)


func _refresh_health(planet: Planet, b: Building) -> void:
	_health.value = b.health
	_health.modulate = Ui.health_color(b.health)
	_health_text.text = "Health %d / %d" % [ceili(b.health * b.max_hp()), roundi(b.max_hp())]
	_sell.text = "Sure?" if _sell_armed else "Sell +%s" % Ui.number(planet.sell_price(b))
	_sell.disabled = not b.is_built() and not b.ruined
	_repair.disabled = false
	if b.ruined:
		_state.text = "Destroyed. Rebuild it and it keeps its upgrades"
		_repair.text = "REBUILD %s" % Ui.number(planet.rebuild_price(b))
		_repair.disabled = planet.ore < planet.rebuild_price(b)
	elif not b.is_built():
		_state.text = "Under construction, %d%%" % int(b.progress * 100)
		_repair.text = "BUILDING..."
		_repair.disabled = true
	else:
		_state.text = _describe(planet, b)
		if b.health >= 0.995:
			_repair.text = "UNDAMAGED"
			_repair.disabled = true
		elif planet.handymen.is_empty():
			_repair.text = "NO HANDYMAN"
			_repair.disabled = true
		elif planet.being_repaired(b):
			_repair.text = "HANDYMAN BUSY"
			_repair.disabled = true
		elif b.wanted:
			_repair.text = "ON THE WAY"
			_repair.disabled = true
		else:
			_repair.text = "REPAIR"


func _describe(planet: Planet, b: Building) -> String:
	var s := b.stats
	match b.kind:
		Balance.Kind.HOUSE: return "%d people live here" % s.people
		Balance.Kind.LAB: return "%.1f science per second" % s.science
		Balance.Kind.BASE: return "%d soldiers. In use: %d of %d" % [s.soldiers, planet.soldiers_used(), planet.soldiers()]
		Balance.Kind.MINE: return "%.1f ore per second" % s.ore
		Balance.Kind.SOLAR, Balance.Kind.WIND, Balance.Kind.REACTOR: return "%.1f energy per second" % s.energy
		Balance.Kind.SHIELD: return "Absorbs %s for %d s" % [Ui.number(s.strength), s.time]
		Balance.Kind.WORKSHOP: return "%d handyman, repairs %d per second" % [s.men, s.fix]
	if not b.manned:
		return "No soldiers to operate it"
	return "%s damage every %.1f s for %s energy" % [
		Ui.number(s.damage * s.shots * (1.0 + planet.totals.damage_share)), s.reload * (1.0 - planet.totals.reload_cut),
		Ui.number(ceilf(planet.shot_energy(b)))]


func _refresh_lab(planet: Planet) -> void:
	for field: String in _fields:
		var button: Button = _fields[field]
		var title: String = Balance.FIELDS[field]
		var time := planet.research_time(field)
		var speed: float = maxf(planet.totals.science, 0.01)
		if planet.project == field:
			button.text = "%s tier %d\n%s left" % [title, planet.tech[field] + 1, Ui.clock(planet.project_left / speed)]
		elif time <= 0.0:
			button.text = "%s\ncomplete" % title
		else:
			button.text = "Research %s\ntier %d, %s" % [title.to_lower(), planet.tech[field] + 1, Ui.clock(time / speed)]
		button.disabled = planet.project != "" or time <= 0.0


func _refresh_path(planet: Planet, b: Building, path: int) -> void:
	var card := _paths[path]
	var next := Upgrades.next(b.kind, b.tiers, path)
	var problem := planet.upgrade_problem(b, path)
	var closed_off := Upgrades.blocked(b.tiers, path) != ""
	card.title.text = Upgrades.path_name(b.kind, path)
	for i in Upgrades.TIERS:
		var color := Ui.GOLD if i < b.tiers[path] else Color(1, 1, 1, 0.14)
		if card.dots[i].get_meta("tint", Color.BLACK) != color:
			card.dots[i].set_meta("tint", color)
			card.dots[i].add_theme_stylebox_override("panel", Ui.box(color, color, 3, 0))
	card.name.text = next[0]
	card.text.text = next[1]
	card.icon.visible = not closed_off and problem != "Needs research"
	if closed_off:
		card.cost.text = problem if b.is_active() else ""
	elif problem == "Needs research":
		card.cost.text = "Research first"
	elif problem == "Maximum reached":
		card.icon.hide()
		card.cost.text = "Maximum"
	else:
		card.cost.text = Ui.number(planet.upgrade_cost(b, path))
	card.cost.modulate = Ui.RED if problem == "Not enough ore" else (Color.WHITE if problem == "" else Ui.DIM)
	card.button.modulate = Color.WHITE if problem in ["", "Not enough ore"] else Color(1, 1, 1, 0.55)
	var edge := Ui.GOLD if problem == "" else Ui.EDGE
	if card.get("edge") != edge:
		card["edge"] = edge
		Ui.style(card.button, edge)


func _on_repair() -> void:
	if building.ruined:
		rebuild_pressed.emit()
	else:
		repair_pressed.emit()


func _on_sell() -> void:
	# Ask once more, a wrong tap should not cost you a building.
	if _sell_armed:
		sell_pressed.emit()
	_sell_armed = not _sell_armed
