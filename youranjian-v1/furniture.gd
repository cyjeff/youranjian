extends Node2D
## Painted 2D volumes; floor coordinates drive collision, projected coordinates draw.
const Iso = preload("res://isometric.gd")
var kind := "table"
var dimensions := Vector2(276, 204)
var ground_position := Vector2.ZERO
var highlighted := false
var invalid := false
const INK := Color("65523e")
const WOOD := Color("af8455")


func configure(value: String, footprint_size: Vector2) -> void:
	kind = value
	dimensions = footprint_size
	queue_redraw()


func set_ground_position(point: Vector2) -> void:
	ground_position = point
	position = Iso.to_screen(point)
	# The ground anchor, not the top of a tall object, controls front/back order.
	z_index = roundi(position.y)


func footprint() -> Rect2:
	return Rect2(ground_position - dimensions / 2.0, dimensions)


func visual_height() -> float:
	return {"table": 100.0, "chair": 132.0, "shelf": 200.0, "plant": 145.0}[kind]


func hit_test(point: Vector2) -> bool:
	var rect := Rect2(-dimensions / 2.0, dimensions)
	var points := Iso.corners(rect)
	points.append_array(Iso.corners(rect, visual_height()))
	return Geometry2D.is_point_in_polygon(point - position, Geometry2D.convex_hull(points))


func _polygon(points: PackedVector2Array, color: Color) -> void:
	draw_colored_polygon(points, color)
	var outline := points.duplicate()
	outline.append(points[0])
	draw_polyline(outline, INK, 3, true)


func _box(rect: Rect2, bottom: float, top: float, color: Color) -> void:
	var lower := Iso.corners(rect, bottom)
	var upper := Iso.corners(rect, top)
	_polygon(PackedVector2Array([lower[1], lower[2], upper[2], upper[1]]), color.darkened(0.24))
	_polygon(PackedVector2Array([lower[2], lower[3], upper[3], upper[2]]), color.darkened(0.12))
	_polygon(upper, color)


func _draw() -> void:
	var rect := Rect2(-dimensions / 2.0, dimensions)
	var shadow := Iso.corners(rect.grow(8))
	for i in shadow.size():
		shadow[i] += Vector2(10, 8)
	draw_colored_polygon(shadow, Color(0.2, 0.17, 0.12, 0.14))
	match kind:
		"table":
			for corner in [rect.position, Vector2(rect.end.x - 18, rect.position.y), rect.end - Vector2(18, 18), Vector2(rect.position.x, rect.end.y - 18)]:
				_box(Rect2(corner, Vector2(18, 18)), 0, 88, WOOD.darkened(0.1))
			_box(rect, 88, 100, WOOD)
			_box(Rect2(-55, -34, 110, 68), 100, 106, Color("70583e"))
			draw_circle(Iso.project(Vector2(20, 0)) + Vector2(0, -116), 18, Color("dfd6bd"))
			draw_circle(Iso.project(Vector2(20, 0)) + Vector2(0, -118), 10, Color("819680"))
		"chair":
			for corner in [rect.position, Vector2(rect.end.x - 14, rect.position.y), rect.end - Vector2(14, 14), Vector2(rect.position.x, rect.end.y - 14)]:
				_box(Rect2(corner, Vector2(14, 14)), 0, 55, WOOD)
			_box(rect, 55, 68, WOOD)
			_box(Rect2(rect.position, Vector2(dimensions.x, 20)), 68, 132, Color("997348"))
		"shelf":
			_box(rect, 0, 200, WOOD)
			# The visible front is the +y face; books and shelf boards share its projection.
			for level in [20, 85, 150]:
				for i in range(8):
					var x: float = rect.position.x + 14 + i * 30
					_box(Rect2(x, rect.end.y - 17, 21, 14), level, level + 44, [Color("687f73"), Color("b9b38e"), Color("9c6c57")][i % 3])
				_box(Rect2(rect.position.x, rect.end.y - 20, dimensions.x, 24), level - 5, level, WOOD)
		"plant":
			_box(Rect2(-40, -40, 80, 80), 0, 65, Color("a47659"))
			draw_line(Vector2(0, -60), Vector2(0, -120), Color("586c46"), 9)
			for offset in [Vector2(-33, -100), Vector2(32, -105), Vector2(-12, -133), Vector2(15, -80)]:
				draw_circle(offset, 30, Color("73876a"))
			draw_circle(Vector2(0, -115), 28, Color("93a17b"))
	if highlighted or invalid:
		var outline := Iso.corners(rect.grow(8))
		outline.append(outline[0])
		draw_polyline(outline, Color("be6555") if invalid else Color("416f61"), 6, true)
