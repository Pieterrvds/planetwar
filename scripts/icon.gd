class_name Icon
extends Control
## Small drawn icons, so we do not depend on emoji fonts.

@export_enum("ore", "energy", "people") var kind := "ore"


func _init(which := "ore", size_px := 34.0) -> void:
	kind = which
	custom_minimum_size = Vector2(size_px, size_px)
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	draw_set_transform((size - custom_minimum_size) * 0.5, 0.0, custom_minimum_size / 100.0)
	match kind:
		"ore":
			_shape([20, 40, 45, 10, 82, 28, 90, 65, 58, 92, 18, 78], Color("8fb3d9"))
			_shape([20, 40, 45, 10, 82, 28, 52, 48], Color("d3e6fb"))
			_shape([52, 48, 82, 28, 90, 65, 58, 92], Color("6388b5"))
		"energy":
			_shape([58, 4, 18, 56, 46, 56, 38, 96, 82, 40, 54, 40], Color("ffd34d"))
		"people":
			draw_circle(Vector2(50, 27), 21, Color("ffcf9e"))
			_shape([22, 92, 28, 58, 50, 50, 72, 58, 78, 92], Color("ff7a5c"))


func _shape(xy: Array, color: Color) -> void:
	var points := PackedVector2Array()
	for i in range(0, xy.size(), 2):
		points.append(Vector2(xy[i], xy[i + 1]))
	draw_colored_polygon(points, color)
