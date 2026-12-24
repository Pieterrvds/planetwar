class_name Overlay
extends Control
## Drawn over the 3D view: health bars, the target marker, names on the map and floating numbers.

var camera: ViewCamera
var war: War
var selected: Building
var pulse := 0.0
## The raid that is being planned, or null.
var plan: RaidSheet
var _paper := StyleBoxFlat.new()

var _floats: Array[Dictionary] = []
## What the little people say: who, words, age.
var _bubbles: Array[Dictionary] = []


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func pop(at: Vector2, words: String, color: Color) -> void:
	_floats.append({"at": at, "text": words, "color": color, "age": 0.0})


## A speech bubble above someone's head. Nobody talks twice at once.
func say(who: Person, words: String) -> void:
	if _bubbles.size() < 4 and not _bubbles.any(func(b: Dictionary) -> bool: return is_instance_valid(b.who) and b.who == who):
		_bubbles.append({"who": who, "text": words, "age": 0.0})


func _draw_bubbles(planet: Planet) -> void:
	for b in _bubbles:
		if not is_instance_valid(b.who) or b.who.get_parent() != planet or not faces_us(planet, b.who.global_position):
			continue
		var up: Vector3 = (b.who.global_position - planet.global_position).normalized()
		var at := camera.unproject_position(b.who.global_position + up * 0.2)
		var size := int(clampf(190.0 / camera.zoom, 17.0, 30.0))
		var wide := Ui.BOLD.get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x + size * 0.9
		var grow := minf(1.0, b.age * 7.0)
		var fade := clampf((1.7 - b.age) * 3.0, 0.0, 1.0)
		var box := Rect2(at + Vector2(-wide * 0.5, -size * 2.1) * grow, Vector2(wide, size * 1.5) * grow)
		var paper := Color(1, 1, 1, 0.93 * fade)
		_paper.bg_color = paper
		_paper.set_corner_radius_all(int(size * 0.6))
		draw_style_box(_paper, box)
		draw_colored_polygon(PackedVector2Array([at + Vector2(-size * 0.3, -size * 0.62) * grow, at + Vector2(size * 0.3, -size * 0.62) * grow, at]), paper)
		draw_string(Ui.BOLD, box.position + Vector2(size * 0.45, size * 1.1) * grow, b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, int(size * grow) + 1, Color(0.1, 0.12, 0.2, fade))


func _process(delta: float) -> void:
	pulse += delta
	for b in _bubbles.duplicate():
		b.age += delta
		if b.age > 1.7:
			_bubbles.erase(b)
	for f in _floats.duplicate():
		f.age += delta
		if f.age > 1.5:
			_floats.erase(f)
	queue_redraw()


## Is this spot on the side of the planet that faces us?
func faces_us(planet: Planet, at: Vector3, margin := 0.1) -> bool:
	return (at - planet.global_position).normalized().dot((camera.global_position - at).normalized()) > margin


func _draw() -> void:
	if war == null or camera == null or war.planets.is_empty():
		return
	if camera.view == ViewCamera.View.PLANET and camera.focus != null and camera.focus.in_play():
		_draw_domes(camera.focus)
		_draw_selected(camera.focus)
		_draw_health(camera.focus)
		_draw_bubbles(camera.focus)
	if camera.view == ViewCamera.View.MAP:
		_draw_names()
	if camera.view != ViewCamera.View.CINEMA:
		_draw_target()
		_draw_asteroids()
		_draw_nukes()
		_draw_raids()
	for f in _floats:
		var fade := clampf(3.0 - f.age * 2.0, 0.0, 1.0)
		_write(f.at + Vector2(0, -70.0 * f.age), f.text, 34, Color(f.color, fade))


func _write(at: Vector2, words: String, size: int, color: Color) -> void:
	var font := Ui.BOLD
	var width := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	at.x -= width * 0.5
	draw_string_outline(font, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 8, Color(0, 0, 0, color.a * 0.75))
	draw_string(font, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


func _draw_health(planet: Planet) -> void:
	for b in planet.buildings:
		if b != selected and (b.health >= 0.995 or not b.is_built()) and not b.ruined:
			continue
		var top := b.global_position + (planet.global_basis * b.dir).normalized() * (0.17 + b.room() * 2.5)
		if not faces_us(planet, b.global_position):
			continue
		var at := camera.unproject_position(top)
		var wide := clampf(520.0 / camera.zoom, 34.0, 96.0) * (1.25 if b == selected else 1.0)
		var frame := Rect2(at - Vector2(wide * 0.5, 0), Vector2(wide, 9))
		draw_rect(frame.grow(2), Color(0, 0, 0, 0.7))
		if b.ruined:
			draw_rect(frame, Color(Ui.RED, 0.35 + 0.25 * sin(pulse * 5.0)))
		else:
			frame.size.x *= b.health
			draw_rect(frame, Ui.health_color(b.health))
			if planet.being_repaired(b) and planet == war.player():
				_write(at + Vector2(0, -8), Ui.clock(planet.repair_time(b)), 21, Ui.GREEN)
			elif b.wanted:
				_write(at + Vector2(0, -8), "...", 21, Ui.GREEN)


## The ground a selected Shield Dome protects, and how much more the next upgrade would cover.
func _draw_domes(planet: Planet) -> void:
	if selected == null or not is_instance_valid(selected) or selected.kind != Balance.Kind.SHIELD or not selected in planet.buildings:
		return
	var now := selected.dome_angle()
	_draw_circle_on(planet, selected.dir, now, Color(Ui.TEXT, 0.95), 4.0, false)
	if Upgrades.blocked(selected.tiers, 2) == "":
		var tiers: Array = selected.tiers.duplicate()
		tiers[2] += 1
		var then := Building.dome_size(Upgrades.stats(selected.kind, tiers))
		if then > now + 0.001:
			_draw_circle_on(planet, selected.dir, then, Upgrades.COLORS[2], 4.0, true)


func _draw_circle_on(planet: Planet, dir: Vector3, angle: float, color: Color, width: float, dashed: bool) -> void:
	var side := dir.cross(Vector3.RIGHT if absf(dir.x) < 0.9 else Vector3.UP).normalized()
	var edge := dir.rotated(side, angle)
	var last := Vector2.INF
	for i in 97:
		var way := edge.rotated(dir, TAU * i / 96.0)
		var at := planet.to_global(way * (Balance.PLANET_RADIUS + 0.12))
		if not faces_us(planet, at, 0.02) or camera.is_position_behind(at):
			last = Vector2.INF
			continue
		var spot := camera.unproject_position(at)
		if last != Vector2.INF and not (dashed and i % 4 < 2):
			draw_line(last, spot, Color(0, 0, 0, 0.45), width + 3.0, true)
			draw_line(last, spot, color, width, true)
		last = spot


func _draw_names() -> void:
	for p in war.planets:
		if not p.in_play():
			continue
		var at := camera.unproject_position(p.global_position)
		var edge := camera.unproject_position(p.global_position + camera.basis.y * 3.6)
		var top := at + Vector2(0, edge.y - at.y - 26)
		_write(top, "YOU" if p.index == 0 else String(p.palette.name).to_upper(), 27, Ui.TEXT)
		var frame := Rect2(top + Vector2(-60, 9), Vector2(120, 8))
		draw_rect(frame.grow(2), Color(0, 0, 0, 0.7))
		frame.size.x *= p.hp / p.max_hp
		draw_rect(frame, Ui.health_color(p.hp / p.max_hp))


func _draw_target() -> void:
	var p := war.player().target
	if p == null or not p.in_play():
		return
	var at := p.global_position
	var radius := 0.0
	if camera.is_position_behind(at):
		return
	if p.aim_marker_visible(war.player().aim) and camera.view == ViewCamera.View.PLANET and camera.focus == p:
		at = p.to_global(war.player().aim * (Balance.PLANET_RADIUS + 0.12))
		if not faces_us(p, at, 0.0):
			return
		radius = 34.0
	elif camera.view == ViewCamera.View.PLANET and camera.focus == p:
		return
	else:
		var middle := camera.unproject_position(at)
		if camera.view == ViewCamera.View.PLANET:
			# Behind the planet we are standing at? Then there is nothing to mark.
			var here := camera.unproject_position(camera.focus.global_position)
			var edge := camera.unproject_position(camera.focus.global_position + camera.basis.x * 3.0).distance_to(here)
			if middle.distance_to(here) < edge * 1.05:
				return
		radius = camera.unproject_position(at + camera.basis.x * 3.5).distance_to(middle)
	var c := camera.unproject_position(at)
	var turn := pulse * 0.6
	for i in 4:
		draw_arc(c, radius, turn + i * PI / 2 + 0.25, turn + (i + 1) * PI / 2 - 0.25, 12, Color(Ui.RED, 0.85), 3.0, true)
	if radius < 40.0:
		draw_circle(c, 4, Ui.RED)


## Everybody can see a nuclear missile coming, with the seconds that are left.
func _draw_nukes() -> void:
	for s in war.shots:
		if not s.is_nuke() or camera.is_position_behind(s.global_position):
			continue
		var c := camera.unproject_position(s.global_position)
		var r := maxf(26.0, camera.unproject_position(s.global_position + camera.basis.x * 0.7).distance_to(c))
		var danger := s.target == war.player()
		var color := Color(Ui.RED if danger else Color("ffd21f"), 0.65 + 0.35 * sin(pulse * 8.0))
		for i in 3:
			draw_arc(c, r, pulse + TAU * i / 3.0, pulse + TAU * i / 3.0 + 1.4, 12, color, 4.0, true)
		_write(c + Vector2(0, r + 30), Ui.clock(s.seconds_left()), 28, Ui.RED if danger else Color("ffd21f"))


## Troopships in the sky and soldiers on the ground, with what is left of them.
func _draw_raids() -> void:
	var here := camera.focus if camera.view == ViewCamera.View.PLANET else null
	for r in war.raids:
		if r.over:
			continue
		var ours := r.home == war.player()
		var color := Ui.BLUE if ours else (Ui.RED if r.foe == war.player() else Ui.GOLD)
		if r.flying():
			if camera.is_position_behind(r.global_position) or _hidden(r.global_position):
				continue
			var c := camera.unproject_position(r.global_position)
			var size := maxf(30.0, camera.unproject_position(r.global_position + camera.basis.x * 0.45).distance_to(c))
			for i in 3:
				draw_arc(c, size, -pulse + TAU * i / 3.0, -pulse + TAU * i / 3.0 + 1.3, 12, Color(color, 0.9), 3.5, true)
			_bar(c + Vector2(0, size + 12), 84.0, r.hp / r.max_hp, Ui.health_color(r.hp / r.max_hp))
			_write(c + Vector2(0, size + 46), "%d soldiers  %s" % [r.crew, Ui.clock(r.seconds_left())], 23, color)
		elif r.foe == here:
			var ship := here.to_global(r.landing * (Balance.PLANET_RADIUS + 0.45))
			if faces_us(here, ship, 0.05):
				_write(camera.unproject_position(ship) + Vector2(0, -26), "%d against %d" % [r.on_ground(), r.defenders()], 26, color)
			if is_instance_valid(r.goal) and not r.done and faces_us(here, r.goal.global_position, 0.05):
				var at := camera.unproject_position(r.goal.global_position + (here.global_basis * r.goal.dir).normalized() * 0.35)
				_bar(at, 90.0, r.charge, Ui.GOLD)
				_write(at + Vector2(0, -8), "SABOTAGE" if r.job == Raid.Job.SABOTAGE else "STEALING", 21, Ui.GOLD)
	if plan != null and plan.visible and here == plan.foe and is_instance_valid(plan.goal):
		_draw_plan(here)


## Is a planet in the way?
func _hidden(at: Vector3) -> bool:
	for p in war.planets:
		if p.in_play() and not Geometry3D.segment_intersects_sphere(at, camera.global_position, p.global_position, Balance.PLANET_RADIUS * 0.98).is_empty():
			return true
	return false


func _bar(at: Vector2, wide: float, share: float, color: Color) -> void:
	var frame := Rect2(at - Vector2(wide * 0.5, 0), Vector2(wide, 9))
	draw_rect(frame.grow(2), Color(0, 0, 0, 0.7))
	frame.size.x *= clampf(share, 0.0, 1.0)
	draw_rect(frame, color)


## Where the ship lands, the way the soldiers walk and what they go for.
func _draw_plan(planet: Planet) -> void:
	for i in 13:
		var at := planet.to_global(plan.landing.slerp(plan.goal.dir, i / 12.0) * (Balance.PLANET_RADIUS + 0.12))
		if faces_us(planet, at, 0.02):
			draw_circle(camera.unproject_position(at), 5.5, Color(0, 0, 0, 0.6))
			draw_circle(camera.unproject_position(at), 4.0 + 1.5 * maxf(0.0, sin(pulse * 6.0 - i * 0.7)), Ui.GOLD)
	for spot: Array in [[plan.landing, "LANDING", Ui.GREEN], [plan.goal.dir, "TARGET", Ui.RED]]:
		var at := planet.to_global(spot[0] * (Balance.PLANET_RADIUS + 0.12))
		if not faces_us(planet, at, 0.02):
			continue
		var c := camera.unproject_position(at)
		var r := clampf(300.0 / camera.zoom, 22.0, 56.0) * (1.0 + 0.08 * sin(pulse * 5.0))
		for i in 4:
			draw_arc(c, r, pulse + i * PI / 2 + 0.2, pulse + (i + 1) * PI / 2 - 0.2, 12, spot[2], 4.0, true)
		_write(c + Vector2(0, r + 24 if spot[1] == "TARGET" else -r - 10), spot[1], 23, spot[2])


## A bright ring and a name, so you see at once which building you picked.
func _draw_selected(planet: Planet) -> void:
	if selected == null or not is_instance_valid(selected) or not selected in planet.buildings or not faces_us(planet, selected.global_position):
		return
	var c := camera.unproject_position(selected.global_position)
	var r := clampf(640.0 / camera.zoom, 40.0, 120.0) * (1.0 + 0.06 * sin(pulse * 5.0))
	for i in 4:
		draw_arc(c, r, pulse * 0.8 + i * PI / 2 + 0.2, pulse * 0.8 + (i + 1) * PI / 2 - 0.2, 14, Ui.TEXT, 4.0, true)
	_write(c + Vector2(0, r + 26), selected.title(), 25, Ui.TEXT)


func _draw_asteroids() -> void:
	for a in war.asteroids:
		if camera.is_position_behind(a.global_position):
			continue
		var c := camera.unproject_position(a.global_position)
		var r := camera.unproject_position(a.global_position + camera.basis.x * 0.7).distance_to(c)
		for i in 4:
			var d := Vector2(1 if i & 1 else -1, 1 if i & 2 else -1)
			var corner := c + d * r
			draw_line(corner, corner - Vector2(d.x * r * 0.4, 0), Color(Ui.GOLD, 0.9), 2.5)
			draw_line(corner, corner - Vector2(0, d.y * r * 0.4), Color(Ui.GOLD, 0.9), 2.5)
