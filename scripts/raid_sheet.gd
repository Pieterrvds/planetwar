class_name RaidSheet
extends PanelContainer
## Plans a raid while you look at the enemy planet: what to do, how many soldiers, which building and where to land.

signal launch_pressed
signal closed

var foe: Planet
var job := Raid.Job.SABOTAGE
var goal: Building
var landing := Vector3.ZERO

var _title: Label
var _jobs: Array[Button] = []
var _crew_text: Label
var _slider := HSlider.new()
var _info: Label
var _go: Button


func _init() -> void:
	add_theme_stylebox_override("panel", Ui.box(Ui.GLASS, Ui.EDGE, 14, 2, 14))
	var all := Ui.column(self, 10)
	var head := Ui.row(all, 10)
	head.add_child(Icon.new("raid", 44))
	_title = Ui.label(head, "", 30, Ui.TEXT, true)
	Ui.space(head)
	var x := Ui.button(head, "", 20, closed.emit)
	x.custom_minimum_size = Vector2(62, 54)
	var cross := Icon.new("close", 28)
	x.add_child(cross)
	cross.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var jobs := Ui.row(all, 8)
	for i in 2:
		var b := Ui.button(jobs, ["SABOTAGE\nbreaks the building", "STEAL ORE\nas much as they can carry"][i], 21, func() -> void:
			Sound.play("click")
			job = i as Raid.Job)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.y = 76
		_jobs.append(b)

	var crew := Ui.row(all, 12)
	crew.add_child(Icon.new("soldiers", 40))
	_crew_text = Ui.label(crew, "", 24, Ui.TEXT, true)
	_crew_text.custom_minimum_size.x = 142
	_slider.min_value = Balance.RAID.fewest
	_slider.step = 1
	_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_slider.custom_minimum_size.y = 60
	_slider.focus_mode = Control.FOCUS_NONE
	var track := Ui.box(Color(0, 0, 0, 0.55), Ui.EDGE, 8, 2)
	track.content_margin_top = 9
	track.content_margin_bottom = 9
	_slider.add_theme_stylebox_override("slider", track)
	for area in ["grabber_area", "grabber_area_highlight"]:
		var full := Ui.box(Ui.GREEN.darkened(0.3), Ui.GREEN, 8, 2)
		full.content_margin_top = 9
		full.content_margin_bottom = 9
		_slider.add_theme_stylebox_override(area, full)
	for knob in ["grabber", "grabber_highlight", "grabber_disabled"]:
		_slider.add_theme_icon_override(knob, _knob())
	_slider.add_theme_constant_override("center_grabber", 0)
	crew.add_child(_slider)

	_info = Ui.label(all, "", 22, Ui.TEXT)
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info.custom_minimum_size.y = 108
	_go = Ui.button(all, "", 28, launch_pressed.emit, Ui.RED, Color("4a1712"))
	_go.custom_minimum_size.y = 76


static func _knob() -> ImageTexture:
	const SIZE := 46
	var image := Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	for x in SIZE:
		for y in SIZE:
			var far := Vector2(x + 0.5, y + 0.5).distance_to(Vector2.ONE * SIZE * 0.5)
			image.set_pixel(x, y, Color(Ui.TEXT if far > 17.0 else Ui.GREEN, clampf(22.5 - far, 0.0, 1.0)))
	return ImageTexture.create_from_image(image)


func open(target: Planet, seats: int) -> void:
	if foe != target:
		foe = target
		goal = null
		landing = Vector3.ZERO
	_slider.max_value = maxi(seats, int(_slider.min_value) + 1)
	_slider.value = seats
	show()


func crew() -> int:
	return int(_slider.value)


## Aims at this building and looks for a good place to land, on the side that you see best.
## Returns why not, or "".
func choose(b: Building, near_side := Vector3.ZERO) -> String:
	if b.is_ship():
		return "Soldiers cannot walk on water"
	if b.ruined or not b.is_built():
		return "Choose a building that works"
	var spot := foe.landing_near(b.dir if near_side == Vector3.ZERO else Planet.beside(b.dir, near_side, 0.24), b.dir)
	if spot == Vector3.ZERO:
		return "There is no place to land near it"
	goal = b
	landing = spot
	return ""


func refresh(war: War) -> void:
	var me := war.player()
	if goal != null and (not is_instance_valid(goal) or not goal in foe.buildings or not goal.is_active()):
		goal = null
	_title.text = "RAID ON %s" % String(foe.palette.name).to_upper()
	for i in 2:
		var on := i == job
		if _jobs[i].get_meta("on", not on) != on:
			_jobs[i].set_meta("on", on)
			Ui.style(_jobs[i], Ui.GOLD if on else Ui.EDGE, Color("4d3a0c") if on else Ui.GLASS)
	var seats := me.raid_seats()
	if seats >= _slider.min_value + 1:
		_slider.max_value = seats
	_slider.editable = seats > _slider.min_value
	_crew_text.text = "%d of %d" % [crew(), seats]
	var words := "Tap a building on this planet to choose the target."
	if goal != null:
		words = "Target: %s. About %d defenders." % [goal.title(), foe.guards(landing).size()]
		if job == Raid.Job.STEAL:
			var pad := me.launch_pad()
			words += " Your soldiers can carry %s ore." % Ui.number(crew() * Raid.haul(me, foe, pad.stats.carry if pad else 1.0))
		words += " Tap the ground to land somewhere else."
	var idle := ceili(maxi(0, me.soldiers_used() - (me.soldiers() - crew())) / float(Balance.CREW))
	if idle > 0:
		words += " %d of your weapons will have no crew." % idle
	_info.text = words
	var problem := war.raid_problem(me, foe, crew())
	if problem == "" and goal == null:
		problem = "Choose a target"
	_go.disabled = problem != ""
	_go.text = "LAUNCH THE RAID" if problem == "" else problem
