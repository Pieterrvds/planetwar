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
		"handyman":
			# A head with a hard hat and a spanner.
			draw_circle(Vector2(38, 46), 19, Color("e9c3a0"))
			_shape([14, 42, 18, 24, 38, 12, 58, 24, 62, 42], color)
			_shape([8, 38, 68, 38, 68, 46, 8, 46], color)
			_shape([8, 94, 14, 72, 38, 66, 62, 72, 68, 94], Color("4f82b8"))
			draw_line(Vector2(80, 92), Vector2(80, 44), Color("c9d6e0"), 9)
			draw_arc(Vector2(80, 32), 12, -0.6, PI + 0.6, 16, Color("c9d6e0"), 8, true)
		"nuke":
			draw_circle(Vector2(50, 50), 45, Color("ffd21f"))
			for i in 3:
				var mid := -PI / 2 + PI + TAU * i / 3.0
				var blade := PackedVector2Array()
				for j in 7:
					blade.append(Vector2(50, 50) + Vector2.from_angle(mid - 0.52 + 1.04 * j / 6.0) * 38)
				for j in 7:
					blade.append(Vector2(50, 50) + Vector2.from_angle(mid + 0.52 - 1.04 * j / 6.0) * 14)
				draw_colored_polygon(blade, Color("15161a"))
			draw_circle(Vector2(50, 50), 8, Color("15161a"))
		"raid":
			# The troopship on its legs.
			_shape([50, 4, 66, 24, 70, 62, 30, 62, 34, 24], Color("eef1f3"))
			_shape([50, 4, 66, 24, 34, 24], Color("ff5a4d"))
			draw_circle(Vector2(50, 38), 8, Color("5cc8ff"))
			_shape([30, 50, 14, 82, 24, 82, 34, 64], Color("9fb0bd"))
			_shape([70, 50, 86, 82, 76, 82, 66, 64], Color("9fb0bd"))
			_shape([38, 66, 62, 66, 50, 96], Color("ffa53a"))
		"find":
			draw_arc(Vector2(42, 42), 26, 0, TAU, 28, color, w + 1, true)
			draw_line(Vector2(61, 61), Vector2(88, 88), color, w + 5, true)
			_shape([42, 27, 57, 41, 52, 41, 52, 54, 32, 54, 32, 41, 27, 41], color)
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
