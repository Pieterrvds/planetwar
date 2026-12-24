class_name HandymanSheet
extends PanelContainer
## Who is repairing what, how long that takes, and a list of everything that is damaged.

signal repair_pressed(building: Building)
signal rebuild_pressed(building: Building)
signal repair_all_pressed
signal rebuild_all_pressed
signal show_pressed(building: Building)
signal closed

const ROW := 74.0

## Gives the picture of a kind of building.
var picture: Callable

var _title: Label
var _crew: VBoxContainer
var _men: Array[Dictionary] = []
var _hint: Label
var _damage_title: Label
var _all: Button
var _ruins: Button
var _scroll := ScrollContainer.new()
var _list: VBoxContainer
var _rows: Array[Dictionary] = []


func _init() -> void:
	add_theme_stylebox_override("panel", Ui.box(Ui.GLASS, Ui.EDGE, 14, 2, 14))
	var all := Ui.column(self, 10)
	var head := Ui.row(all, 10)
	head.add_child(Icon.new("handyman", 46))
	_title = Ui.label(head, "", 30, Ui.TEXT, true)
	Ui.space(head)
	var x := Ui.button(head, "", 20, closed.emit)
	x.custom_minimum_size = Vector2(62, 54)
	var cross := Icon.new("close", 28)
	x.add_child(cross)
	cross.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_crew = Ui.column(all, 6)
	_hint = Ui.label(all, "", 22, Ui.GOLD)
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var line := Ui.row(all, 8)
	_damage_title = Ui.label(line, "", 25, Ui.TEXT, true)
	_damage_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ruins = Ui.button(line, "", 20, rebuild_all_pressed.emit, Ui.GOLD, Color("4a3510"))
	_ruins.custom_minimum_size = Vector2(176, 58)
	_all = Ui.button(line, "REPAIR ALL", 22, repair_all_pressed.emit, Ui.GREEN, Color("17402a"))
	_all.custom_minimum_size = Vector2(160, 58)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	all.add_child(_scroll)
	_list = Ui.column(_scroll, 6)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL


func refresh(planet: Planet) -> void:
	_refresh_crew(planet)
	var broken := planet.damaged()
	var ruins := broken.filter(func(b: Building) -> bool: return b.ruined)
	var waiting := broken.filter(func(b: Building) -> bool: return planet.can_request(b))
	_damage_title.text = "Everything is in good shape" if broken.is_empty() else "DAMAGED  %d" % broken.size()
	_damage_title.modulate = Ui.GREEN if broken.is_empty() else Color.WHITE
	_all.visible = not waiting.is_empty()
	_ruins.visible = not ruins.is_empty()
	if _ruins.visible:
		var price := planet.rebuild_all_price()
		_ruins.text = "REBUILD ALL %s" % Ui.number(price)
		_ruins.disabled = planet.ore < price
	while _rows.size() < broken.size():
		_rows.append(_make_row(_rows.size()))
	for i in _rows.size():
		_rows[i].box.visible = i < broken.size()
		if i < broken.size():
			_refresh_row(planet, _rows[i], broken[i])
	_scroll.custom_minimum_size.y = minf(broken.size(), 5.5) * (ROW + 6.0)
	_scroll.visible = not broken.is_empty()


# --- The men ---

func _refresh_crew(planet: Planet) -> void:
	var men := planet.handymen
	var free := planet.free_handymen()
	_title.text = "HANDYMEN   %d of %d free" % [free, men.size()] if not men.is_empty() else "NO HANDYMEN"
	while _men.size() < men.size():
		_men.append(_make_man(_men.size()))
	for i in _men.size():
		_men[i].box.visible = i < men.size()
		if i < men.size():
			_refresh_man(_men[i], men[i])
	var huts := planet.count(Balance.Kind.WORKSHOP, false)
	_hint.visible = men.is_empty()
	_hint.text = "Your Handyman Hut is destroyed. Rebuild it first." if huts > 0 else "Build a Handyman Hut, or nobody will repair the damage."


func _make_man(number: int) -> Dictionary:
	var box := Ui.panel(_crew, Color(1, 1, 1, 0.05), Ui.EDGE, 8)
	var line := Ui.row(box, 10)
	var icon := Icon.new("handyman", 40)
	line.add_child(icon)
	var middle := Ui.column(line, 3)
	middle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var text := Ui.label(middle, "", 22)
	var bar := Ui.bar(middle, 9, Color.WHITE)
	var time := Ui.label(line, "", 25, Ui.TEXT, true)
	time.custom_minimum_size.x = 78
	time.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	return {"box": box, "icon": icon, "text": text, "bar": bar, "time": time, "number": number + 1}


func _refresh_man(row: Dictionary, h: Handyman) -> void:
	var busy := h.site != null
	row.bar.visible = busy
	row.time.text = Ui.clock(h.time_left()) if busy else "FREE"
	row.time.modulate = Ui.GOLD if busy else Ui.GREEN
	var tint := Ui.GOLD if busy else Ui.GREEN
	if row.icon.color != tint:
		row.icon.color = tint
		row.icon.queue_redraw()
	if busy:
		row.text.text = "%d  %s the %s" % [row.number, "Repairing" if h.at_work else "Walking to", h.site.title()]
		row.bar.value = h.site.health
		row.bar.modulate = Ui.health_color(h.site.health)
	else:
		row.text.text = "%d  Ready for work" % row.number


# --- The damage ---

func _make_row(i: int) -> Dictionary:
	var box := Button.new()
	Ui.style(box, Ui.EDGE, Color(1, 1, 1, 0.05))
	box.custom_minimum_size.y = ROW
	# Let a finger scroll the list, also when it starts on a row.
	box.mouse_filter = Control.MOUSE_FILTER_PASS
	_list.add_child(box)
	var line := Ui.row(box, 10)
	line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 6)
	var photo := TextureRect.new()
	photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	photo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	photo.custom_minimum_size = Vector2(76, 0)
	photo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_child(photo)
	var middle := Ui.column(line, 4)
	middle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	middle.alignment = BoxContainer.ALIGNMENT_CENTER
	var title := Ui.label(middle, "", 23)
	var bar := Ui.bar(middle, 11, Color.WHITE)
	var button := Ui.button(line, "", 21, func() -> void: _on_row(i, true), Ui.GREEN, Color("17402a"))
	button.custom_minimum_size = Vector2(172, 0)
	button.mouse_filter = Control.MOUSE_FILTER_PASS
	box.pressed.connect(_on_row.bind(i, false))
	return {"box": box, "photo": photo, "title": title, "bar": bar, "button": button, "building": null}


func _on_row(i: int, act: bool) -> void:
	var b: Building = _rows[i].building
	if not is_instance_valid(b):
		return
	if not act:
		show_pressed.emit(b)
	elif b.ruined:
		rebuild_pressed.emit(b)
	else:
		repair_pressed.emit(b)


func _refresh_row(planet: Planet, row: Dictionary, b: Building) -> void:
	if row.building != b:
		row.building = b
		row.photo.texture = picture.call(b.kind) if picture.is_valid() else null
	row.title.text = b.title() if b.ruined else "%s   %d%%" % [b.title(), floori(b.health * 100.0)]
	row.bar.value = b.health
	row.bar.modulate = Ui.health_color(b.health)
	var button: Button = row.button
	button.disabled = true
	if b.ruined:
		button.text = "REBUILD %s" % Ui.number(planet.rebuild_price(b))
		button.disabled = planet.ore < planet.rebuild_price(b)
	elif b.is_ship():
		button.text = "CREW  %s" % Ui.clock(planet.repair_time(b))
	elif planet.being_repaired(b):
		button.text = "BUSY  %s" % Ui.clock(planet.repair_time(b))
	elif planet.handymen.is_empty():
		button.text = "NO HANDYMAN"
	elif b.wanted:
		button.text = "NEXT IN LINE" if planet.place_in_line(b) == 1 else "NUMBER %d IN LINE" % planet.place_in_line(b)
	else:
		button.text = "REPAIR"
		button.disabled = false
