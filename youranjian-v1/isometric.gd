extends RefCounted
## A 2:1-style dimetric view: 45-degree ground rotation with a shallow elevation.
## Gameplay uses unprojected floor coordinates; drawing uses canvas coordinates.
const ORIGIN := Vector2(1110, 300)
const AXIS := Vector2(0.95, 0.37)

static func project(point: Vector2) -> Vector2:
	return Vector2((point.x - point.y) * AXIS.x, (point.x + point.y) * AXIS.y)

static func to_screen(point: Vector2) -> Vector2:
	return ORIGIN + project(point)

static func to_floor(point: Vector2) -> Vector2:
	var local := point - ORIGIN
	return Vector2((local.x / AXIS.x + local.y / AXIS.y) / 2.0,
		(local.y / AXIS.y - local.x / AXIS.x) / 2.0)

static func corners(rect: Rect2, height: float = 0.0) -> PackedVector2Array:
	var lift := Vector2(0, -height)
	return PackedVector2Array([
		project(rect.position) + lift,
		project(Vector2(rect.end.x, rect.position.y)) + lift,
		project(rect.end) + lift,
		project(Vector2(rect.position.x, rect.end.y)) + lift,
	])
