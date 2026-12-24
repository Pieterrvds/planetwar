class_name Lotte
extends Control
## The scientist who saw the breach coming. Pops up at the lower right with advice
## that fits what is going on on your planet.

const TYPE_SPEED := 42.0

## What she already said once. Saved with the match.
var told := {}

## Keeps her above other panels.
var lift := 0.0

var _queue: Array[String] = []
var _bubble: PanelContainer
var _text: Label
var _face := TextureRect.new()
var _time := 0.0
var _show_time := 0.0
var _talking := false
var _slide := 0.0
var _wait := 6.0
var _quiet := preload("res://textures/lotte_quiet.svg")
var _talk := preload("res://textures/lotte_talk.svg")
var _blink := preload("res://textures/lotte_blink.svg")


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_face.texture = _quiet
	_face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_face.anchor_left = 1
	_face.anchor_right = 1
	_face.anchor_top = 1
	_face.anchor_bottom = 1
	_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bubble = Ui.panel(self, Color("eef4f8"), Color("5cc8ff"), 16)
	_bubble.anchor_left = 0
	_bubble.anchor_right = 1
	_bubble.anchor_top = 1
	_bubble.anchor_bottom = 1
	_bubble.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_bubble.gui_input.connect(_on_bubble_input)
	add_child(_face)
	var box := Ui.column(_bubble, 0)
	Ui.label(box, "LOTTE", 20, Color("1c7fb5"), true)
	_text = Ui.label(box, "", 25, Color("14222e"))
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size.y = 66
	hide()


func say(words: String) -> void:
	if words not in _queue:
		_queue.append(words)


## Says something only the first time.
func once(key: String, words: String) -> bool:
	if told.has(key):
		return false
	told[key] = true
	say(words)
	return true


func busy() -> bool:
	return _talking or not _queue.is_empty()


func hush() -> void:
	_queue.clear()
	_talking = false


func tick(delta: float, covered: bool) -> void:
	_time += delta
	if not _talking and not _queue.is_empty() and _slide <= 0.0 and not covered:
		_text.text = _queue.pop_front()
		_talking = true
		_time = 0.0
		_show_time = 3.0 + _text.text.length() * 0.062
		_text.visible_characters = 0
		Sound.play("talk")
		Sound.buzz(140)
	if _talking and covered:
		# She makes room at once, and says it again later if you could not read it yet.
		if _time * TYPE_SPEED < _text.text.length() + 25:
			_queue.push_front(_text.text)
		_talking = false
	if covered:
		_slide = 0.0
	if _talking and _time > _show_time:
		_talking = false
	_slide = move_toward(_slide, 1.0 if _talking else 0.0, delta * 4.5)
	visible = _slide > 0.0
	if not visible:
		return
	var letters := int(_time * TYPE_SPEED)
	_text.visible_characters = letters
	if letters < _text.text.length():
		_face.texture = _talk if int(_time * 9.0) % 2 == 0 else _quiet
	else:
		_face.texture = _blink if fmod(_time, 2.7) < 0.13 else _quiet
	var ease_in := 1.0 - pow(1.0 - _slide, 3.0)
	var side := 250.0 * (1.0 - ease_in)
	_face.offset_left = -218 + side
	_face.offset_right = -4 + side
	_face.offset_top = -386 - lift
	_face.offset_bottom = -152 - lift
	_bubble.offset_left = 20
	_bubble.offset_right = -196
	_bubble.offset_bottom = -170 - lift
	_bubble.modulate.a = ease_in


func _on_bubble_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		_talking = false


# --- What she notices ---

func watch(delta: float, war: War) -> void:
	_wait -= delta
	if _wait > 0.0 or busy():
		return
	_wait = 2.0
	var p := war.player()
	if war.peace_left() > 0.0:
		_prepare(p, war.peace_left())
	else:
		_advise(p, war)


func _prepare(p: Planet, left: float) -> void:
	if once("hello", "Hi, I'm Lotte. My instruments show a tear in reality forming, very close to us. We have to get ready, quickly!"):
		return
	if p.count(Balance.Kind.MINE, false) == 0:
		if once("mine", "Tap BUILD and start with a Mine. Without ore we can't do anything."):
			return
	elif p.count(Balance.Kind.SOLAR, false) + p.count(Balance.Kind.WIND, false) == 0:
		if once("solar", "Good! Now energy. Build Solar Arrays or Wind Turbines, as many as you can."):
			return
	elif p.count(Balance.Kind.CANNON, false) + p.count(Balance.Kind.LASER, false) == 0:
		if once("cannon", "We need a Cannon before the tear opens. Whatever comes through won't be friendly."):
			return
	elif p.count(Balance.Kind.SHIELD, false) == 0:
		if once("shield", "A Shield Dome protects everything close to it. Put it in the middle of your buildings."):
			return
	elif once("upgrade", "Tap any building to upgrade it. Every building has three paths, but you can only go deep in one."):
		return
	if left < 45.0:
		once("soon", "The readings are off the scale! The tear opens any moment now. Hold on to something!")


func _advise(p: Planet, war: War) -> void:
	for i in range(1, war.planets.size()):
		# Every world has its own trick. She tells you once.
		if war.planets[i].in_play() and once("warn%d" % i, war.planets[i].palette.warning):
			return
	var enemy := war.planets[1]
	if once("target", "Tap %s to fly there. Then tap the spot you want our weapons to hit." % enemy.palette.name):
		return
	if p.ready_domes().size() > 0 and war.incoming(p) >= 3 and p.energy > 30.0:
		if once("dome", "Shots are coming in! Tap SHIELD now to raise the domes. Too fast? Slow down time with the speed button at the top."):
			return
	for b in p.buildings:
		if b.ruined and once("ruin", "We lost the %s. Tap the ruin to rebuild it, it keeps its upgrades." % b.title()):
			return
		if b.is_built() and b.health < 0.6 and not b.ruined:
			if once("repair", "The %s is damaged. Tap the handyman button at the top to see all damage and send him there." % b.title()):
				return
	if p.handymen.is_empty():
		var huts := p.buildings.filter(func(b: Building) -> bool: return b.kind == Balance.Kind.WORKSHOP)
		if huts.is_empty():
			if once("no_hut", "We have no handyman. Build a Handyman Hut, or nobody will repair the damage."):
				return
		elif huts.all(func(b: Building) -> bool: return b.ruined):
			if once("hut_ruined", "The Handyman Hut is destroyed. Tap the ruin and rebuild it, or nobody will repair the damage."):
				return
	if p.count(Balance.Kind.LAB, false) == 0 and war.closeness() > 0.05:
		if once("lab", "Please build me a Lab! With research we can unlock tier 3 and higher."):
			return
	if p.count(Balance.Kind.LAB) > 0 and p.project == "" and p.tech.values().min() < 5:
		if once("research%d" % p.tech.values().max(), "The Lab is idle. Tap it and choose what I should research."):
			return
	if p.energy < 5.0 and once("energy%d" % int(war.closeness() * 5.0),
			"Our energy is running out. Solar Arrays, Wind Turbines or a Reactor would help."):
		return
	if not war.asteroids.is_empty() and once("asteroid", "An asteroid! Tap it for ore, or swipe it towards the enemy."):
		return
	if war.closeness() > 0.03 and p.count(Balance.Kind.SHIP, false) == 0 and p.build_problem(Balance.Kind.SHIP) == "":
		if once("ship", "We have a whole ocean! Build a Warship. It keeps sailing, so it is much harder to hit than a Cannon."):
			return
	for b in p.buildings:
		if b.kind == Balance.Kind.SHIELD and b.is_active() and b.tiers[2] == 0 and war.closeness() > 0.06:
			if once("radius", "Our Shield Dome can grow. The blue Radius path makes it cover more buildings. Tap the dome to see the circle."):
				return
	if not p.ready_missiles().is_empty() and once("nuke_ready",
			"The nuclear missile is ready. Choose your target first, then tap LAUNCH. It flies slowly, but nothing hits harder."):
		return
	if p.nuclear and once("nuke_base", "I know how to build it! Tap a Military Base with Weapons Factory tier 3. It has a silo for the missile."):
		return
	if p.launch_pad() == null:
		if war.closeness() > 0.05 and p.build_problem(Balance.Kind.PAD) == "" and once("pad",
				"We can go to them! Build a Launch Pad and its troopship takes our soldiers to another planet, to sabotage a building or steal ore."):
			return
	elif p.launch_pad().has_craft() and once("ship_ready",
			"The troopship is ready. Tap the Launch Pad to plan a raid. A target far from a Military Base is the easiest."):
		return
	if war.closeness() > 0.12 and p.tech.weapons >= 3 and p.count(Balance.Kind.LAB) > 0 and once("nuke_plan",
			"There is one weapon stronger than all others. Bring my Lab to Ballistics tier 3 and I can start the nuclear program."):
		return
	if war.closeness() > 0.08 and not war.planets[2].arrived:
		if once("second", "I'm picking up another tear. A second planet is coming. Get your shields up!"):
			return
	if p.hp < p.max_hp * 0.4 and once("weak", "Our planet is badly hurt. Crater Fillers in a Habitat or Repair Drones on Solar can heal it."):
		return
	if war.closeness() > 0.6 and once("close", "The planets are getting very close now. Every hit does more damage, for us and for them."):
		return
