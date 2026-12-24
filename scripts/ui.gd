class_name Ui
extends RefCounted
## Shared look of all buttons, panels and texts.

const FONT := preload("res://fonts/SairaSemiCondensed-SemiBold.ttf")
const BOLD := preload("res://fonts/SairaSemiCondensed-Bold.ttf")

const GLASS := Color(0.035, 0.055, 0.085, 0.88)
const EDGE := Color(0.42, 0.56, 0.68, 0.35)
const TEXT := Color("e8eef3")
const DIM := Color("8d9dab")
const BLUE := Color("5cc8ff")
const GOLD := Color("ffc64a")
const RED := Color("ff5a4d")
const GREEN := Color("6fd68a")


static func box(fill := GLASS, edge := EDGE, radius := 10, border := 2, pad := 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.set_corner_radius_all(radius)
	s.set_border_width_all(border)
	s.border_color = edge
	s.set_content_margin_all(pad)
	return s


static func style(button: Button, edge := EDGE, fill := GLASS, radius := 10) -> void:
	var down := box(fill.lightened(0.14), edge.lightened(0.25), radius)
	for state in ["normal", "hover", "disabled"]:
		button.add_theme_stylebox_override(state, box(fill, edge, radius))
	button.add_theme_stylebox_override("pressed", down)
	button.focus_mode = Control.FOCUS_NONE


static func button(parent: Node, words: String, size: int, pressed: Callable, edge := EDGE, fill := GLASS) -> Button:
	var b := Button.new()
	b.text = words
	b.add_theme_font_size_override("font_size", size)
	b.add_theme_font_override("font", BOLD)
	for state in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(state, TEXT)
	b.add_theme_color_override("font_disabled_color", Color(DIM, 0.6))
	style(b, edge, fill)
	if pressed.is_valid():
		b.pressed.connect(pressed)
	parent.add_child(b)
	return b


static func label(parent: Node, words: String, size: int, color := TEXT, bold := false) -> Label:
	var l := Label.new()
	l.text = words
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if bold:
		l.add_theme_font_override("font", BOLD)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l


static func centered(l: Label) -> Label:
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l


static func row(parent: Node, gap := 8) -> HBoxContainer:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", gap)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(r)
	return r


static func column(parent: Node, gap := 6) -> VBoxContainer:
	var c := VBoxContainer.new()
	c.add_theme_constant_override("separation", gap)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(c)
	return c


static func panel(parent: Node, fill := GLASS, edge := EDGE, pad := 10) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", box(fill, edge, 10, 2, pad))
	parent.add_child(p)
	return p


static func bar(parent: Node, height: float, color: Color) -> ProgressBar:
	var b := ProgressBar.new()
	b.max_value = 1.0
	b.step = 0.0001
	b.show_percentage = false
	b.custom_minimum_size = Vector2(0, height)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_theme_stylebox_override("background", box(Color(0, 0, 0, 0.55), EDGE, 3, 0))
	b.add_theme_stylebox_override("fill", box(color, color, 3, 0))
	parent.add_child(b)
	return b


static func space(parent: Node) -> Control:
	var c := Control.new()
	c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(c)
	return c


static func clear(node: Node) -> void:
	for c in node.get_children():
		node.remove_child(c)
		c.queue_free()


static func health_color(share: float) -> Color:
	return RED.lerp(GOLD, share * 2.0) if share < 0.5 else GOLD.lerp(GREEN, share * 2.0 - 1.0)


static func clock(seconds: float) -> String:
	var s := int(ceil(seconds))
	if s >= 3600:
		return "%d:%02d:%02d" % [s / 3600, s / 60 % 60, s % 60]
	return "%d:%02d" % [s / 60, s % 60]


static func number(n: float) -> String:
	if n >= 100000.0:
		return "%dk" % int(n / 1000.0)
	if n >= 10000.0:
		return "%.1fk" % (n / 1000.0)
	return str(int(n))
