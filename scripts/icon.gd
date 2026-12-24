class_name Icon
extends Control
## Small drawn icons, so the game does not depend on emoji fonts.

var kind := "ore"
var color := Color.WHITE


func _init(which := "ore", size_px := 30.0, tint := Color.WHITE) -> void:
	kind = which
	color = tint
	custom_minimum_size = Vector2(size_px, size_px)
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	draw_set_transform((size - custom_minimum_size) * 0.5, 0.0, custom_minimum_size / 100.0)
	var w := 9.0
	match kind:
		"ore":
			_shape([18, 42, 44, 12, 82, 28, 90, 64, 58, 90, 18, 76], Color("6f879c"))
			_shape([18, 42, 44, 12, 82, 28, 52, 48], Color("b9cbd8"))
			_shape([52, 48, 82, 28, 90, 64, 58, 90], Color("4a5f73"))
		"energy":
			_shape([58, 6, 20, 56, 46, 56, 38, 94, 80, 40, 54, 40], Color("ffc64a"))
		"soldiers":
			draw_circle(Vector2(50, 32), 17, Color("c9a98f"))
			_shape([28, 30, 34, 14, 66, 14, 72, 30], Color("6f8a5c"))
			_shape([22, 92, 28, 60, 50, 52, 72, 60, 78, 92], Color("5a734b"))
		"build":
			_shape([14, 78, 52, 40, 62, 50, 24, 88], color)
			_shape([40, 30, 58, 12, 92, 30, 88, 46, 76, 40, 66, 52], color)
		"shield":
			_line([50, 10, 84, 24, 80, 62, 50, 90, 20, 62, 16, 24, 50, 10], w)
			_shape([50, 26, 70, 34, 67, 58, 50, 74], Color(color, 0.7))
		"fire":
			draw_arc(Vector2(50, 50), 30, 0, TAU, 32, color, w, true)
			for d: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
				draw_line(Vector2(50, 50) + d * 18, Vector2(50, 50) + d * 44, color, w)
		"auto":
			draw_arc(Vector2(50, 50), 32, 0.4, PI - 0.3, 24, color, w, true)
			draw_arc(Vector2(50, 50), 32, PI + 0.4, TAU - 0.3, 24, color, w, true)
			_shape([70, 26, 96, 44, 72, 58], color)
			_shape([30, 74, 4, 56, 28, 42], color)
		"map":
			draw_circle(Vector2(36, 66), 20, color)
			draw_circle(Vector2(72, 28), 12, Color(color, 0.75))
			draw_circle(Vector2(20, 22), 8, Color(color, 0.5))
		"home":
			_shape([50, 12, 92, 50, 80, 50, 80, 86, 20, 86, 20, 50, 8, 50], color)
		"pause":
			_shape([26, 18, 42, 18, 42, 82, 26, 82], color)
			_shape([58, 18, 74, 18, 74, 82, 58, 82], color)
		"close":
			draw_line(Vector2(22, 22), Vector2(78, 78), color, w + 2)
			draw_line(Vector2(78, 22), Vector2(22, 78), color, w + 2)
		"lock":
			_shape([22, 46, 78, 46, 78, 88, 22, 88], color)
			draw_arc(Vector2(50, 46), 19, PI, TAU, 18, color, w, true)


func _shape(xy: Array, tint: Color) -> void:
	draw_colored_polygon(_points(xy), tint)


func _line(xy: Array, width: float) -> void:
	draw_polyline(_points(xy), color, width, true)


func _points(xy: Array) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in range(0, xy.size(), 2):
		points.append(Vector2(xy[i], xy[i + 1]))
	return points
