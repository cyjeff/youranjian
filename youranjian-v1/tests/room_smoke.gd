extends SceneTree

const Iso = preload("res://isometric.gd")

var room: Control
var checks := 0


func _initialize() -> void:
	call_deferred("_run")


func check(condition: bool, message: String) -> void:
	if not condition:
		push_error("FAIL: " + message)
		quit(1)
		assert(condition, message)
	checks += 1


func mouse(point: Vector2, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.position = point
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = pressed
	root.push_input(event, true)


func click(point: Vector2) -> void:
	mouse(point, true)
	mouse(point, false)


func touch(point: Vector2, pressed: bool, index: int = 0) -> void:
	var event := InputEventScreenTouch.new()
	event.position = point
	event.index = index
	event.pressed = pressed
	root.push_input(event, true)


func _run() -> void:
	room = load("res://main.tscn").instantiate()
	root.add_child(room)
	await process_frame
	check(root.content_scale_size == Vector2i(2556, 1179), "iPhone 16 canvas")
	check(room.get_node("Furniture").get_child_count() == 0, "empty initial room")
	click(Vector2(480, 1025))
	check(room.pending_kind == "table", "bag button selects table through GUI")
	click(Iso.to_screen(Vector2(450, 300)))
	check(room.inventory.table == 1, "placement decrements stock")
	check(room.get_node("Furniture").get_child_count() == 1, "table added")
	var table: Node2D = room.selected
	click(Vector2(1350, 1025))
	click(Iso.to_screen(Vector2(450, 300)))
	check(room.inventory.plant == 3, "overlap doesn't consume stock")
	click(Iso.to_screen(Vector2.ZERO))
	check(room.inventory.plant == 3, "outside footprint doesn't consume stock")
	click(Iso.to_screen(Vector2(750, 500)))
	check(room.inventory.plant == 2, "valid second furniture placement")
	mouse(Iso.to_screen(Vector2(450, 300)), true)
	mouse(Iso.to_screen(Vector2(300, 420)), false)
	check(table.position.is_equal_approx(Iso.to_screen(Vector2(300, 420))), "drag moves table")
	mouse(table.position, true)
	mouse(Vector2(480, 1025), false)
	check(table.position.is_equal_approx(Iso.to_screen(Vector2(300, 420))), "release over bag restores original position")
	check(not room.dragging, "release over GUI ends drag")
	mouse(table.position, true)
	mouse(Iso.to_screen(Vector2(750, 500)), false)
	check(table.position.is_equal_approx(Iso.to_screen(Vector2(300, 420))), "overlapping drag restores original")
	click(Vector2(1775, 1025))
	check(room.inventory.table == 2, "return button restores stock")
	check(room.get_node("Furniture").get_child_count() == 1, "returned object removed")
	click(Vector2(480, 1025))
	click(Vector2(2200, 1025))
	check(room.pending_kind.is_empty() and room.inventory.table == 2, "cancel conserves stock")
	room.inventory_buttons.chair.emit_signal("pressed")
	touch(Iso.to_screen(Vector2(170, 140)), true)
	touch(Iso.to_screen(Vector2(170, 140)), false)
	check(room.inventory.chair == 3 and room.active_touch == -1, "touch places furniture")
	var chair: Node2D = room.selected
	touch(chair.position, true)
	var drag := InputEventScreenDrag.new()
	drag.index = 0
	drag.position = Iso.to_screen(Vector2(350, 110))
	root.push_input(drag, true)
	touch(Iso.to_screen(Vector2(350, 110)), false)
	check(chair.position.is_equal_approx(Iso.to_screen(Vector2(350, 110))), "touch drag moves furniture")
	room.inventory_buttons.shelf.emit_signal("pressed")
	click(Iso.to_screen(Vector2(700, 100)))
	check(room.inventory.shelf == 0 and room.inventory_buttons.shelf.disabled, "empty stock disables button")
	check(ProjectSettings.get_setting("display/window/handheld/orientation") == 0, "landscape orientation")
	for point in [Vector2.ZERO, Vector2(900, 650), Vector2(246, 371)]:
		check(Iso.to_floor(Iso.to_screen(point)).is_equal_approx(point), "projection round trip")
	var shelf: Node2D = room.selected
	var body_point := shelf.position + Vector2(0, -150)
	check(shelf.hit_test(body_point), "tall furniture body is clickable")
	click(body_point)
	check(room.selected == shelf, "click selects tall shelf by its body")
	check(shelf.z_index == roundi(shelf.position.y), "depth follows floor anchor")
	check(not room._can_place(Vector2(750, 500), Vector2(144, 156)), "floor-space collision remains independent of height")
	# A shelf near the back extends outside the ground diamond; touch must still select it.
	shelf.set_ground_position(Vector2(700, 65))
	body_point = shelf.position + Vector2(0, -170)
	check(not room.FLOOR.has_point(Iso.to_floor(body_point)), "test body lies above floor diamond")
	touch(body_point, true)
	touch(body_point, false)
	check(room.selected == shelf and room.active_touch == -1, "touch picks raised furniture outside ground diamond")

	print("PASS: %d room interaction checks" % checks)
	room.queue_free()
	await process_frame
	quit()
