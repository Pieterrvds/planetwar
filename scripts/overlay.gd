class_name Overlay
extends Control
## Drawn over the 3D view: health bars, the target marker, names on the map and floating numbers.

var camera: ViewCamera
var war: War
var selected: Building
var pulse := 0.0

var _floats: Array[Dictionary] = []


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func pop(at: Vector2, words: String, color: Color) -> void:
	_floats.append({"at": at, "text": words, "color": color, "age": 0.0})


func _process(delta: float) -> void:
	pulse += delta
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
		_draw_health(camera.focus)
	if camera.view == ViewCamera.View.MAP:
		_draw_names()
	if camera.view != ViewCamera.View.CINEMA:
		_draw_target()
		_draw_asteroids()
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
		var top := b.global_position + (planet.global_basis * b.dir).normalized() * 0.42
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
