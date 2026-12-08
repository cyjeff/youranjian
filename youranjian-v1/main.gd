extends Control
## iPhone 16 landscape canvas; 2D isometric room and floor-space placement.

const FurniturePiece = preload("res://furniture.gd")
const Iso = preload("res://isometric.gd")
const FLOOR := Rect2(0, 0, 900, 650)
const CATALOG := {
	"table": {"name": "木桌", "size": Vector2(276, 204), "stock": 2},
	"chair": {"name": "木椅", "size": Vector2(144, 156), "stock": 4},
	"shelf": {"name": "书架", "size": Vector2(270, 120), "stock": 1},
	"plant": {"name": "盆栽", "size": Vector2(150, 150), "stock": 3},
}
var inventory: Dictionary = {}
var inventory_buttons: Dictionary = {}
var pending_kind: String = ""
var selected: Node2D
var ghost: Node2D
var dragging := false
var drag_origin := Vector2.ZERO
var drag_offset := Vector2.ZERO
var active_touch := -1
var status: Label
var return_button: Button
var cancel_button: Button


func _ready() -> void:
	for kind in CATALOG:
		inventory[kind] = CATALOG[kind]["stock"]
	_build_ui()
	_refresh_ui()
	_message("先从背包选一件家具，再点地板放下。")


func _draw() -> void:
	draw_rect(Rect2(0, 0, 2556, 1179), Color("f4f0e5"))
	var floor_points := Iso.corners(FLOOR)
	for i in floor_points.size():
		floor_points[i] += Iso.ORIGIN
	var rise := Vector2(0, -185)
	draw_colored_polygon(PackedVector2Array([floor_points[0], floor_points[1], floor_points[1] + rise, floor_points[0] + rise]), Color("e5dcc6"))
	draw_colored_polygon(PackedVector2Array([floor_points[3], floor_points[0], floor_points[0] + rise, floor_points[3] + rise]), Color("d6cbb1"))
	draw_colored_polygon(floor_points, Color("d6bc91"))
	for x in range(0, 901, 100):
		draw_line(Iso.to_screen(Vector2(x, 0)), Iso.to_screen(Vector2(x, 650)), Color("bda176"), 3, true)
	for y in range(0, 651, 100):
		draw_line(Iso.to_screen(Vector2(0, y)), Iso.to_screen(Vector2(900, y)), Color("bda176"), 3, true)
	var outline := floor_points.duplicate()
	outline.append(floor_points[0])
	draw_polyline(outline, Color("897453"), 7, true)
	var rug := Iso.corners(Rect2(240, 175, 420, 300))
	for i in rug.size():
		rug[i] += Iso.ORIGIN
	draw_colored_polygon(rug, Color("c0c2a4"))
	rug.append(rug[0])
	draw_polyline(rug, Color("9c9f80"), 5, true)
	# A window follows the right wall's plane.
	var window := PackedVector2Array([
		Iso.to_screen(Vector2(250, 0)) + Vector2(0, -145),
		Iso.to_screen(Vector2(540, 0)) + Vector2(0, -145),
		Iso.to_screen(Vector2(540, 0)) + Vector2(0, -40),
		Iso.to_screen(Vector2(250, 0)) + Vector2(0, -40)])
	draw_colored_polygon(window, Color("a4b5ad"))
	window.append(window[0])
	draw_polyline(window, Color("766a51"), 7, true)


func _build_ui() -> void:
	_label("悠 然 见", Rect2(105, 75, 650, 72), 56, Color("344b41"))
	_label("一室初成 · 慢慢安放喜欢的东西", Rect2(105, 158, 900, 60), 34)
	_label("斜视房间 · 家具可拖动", Rect2(1820, 95, 640, 60), 34)
	var bag := Panel.new()
	bag.position = Vector2(75, 940)
	bag.size = Vector2(2406, 170)
	bag.add_theme_stylebox_override("panel", _style(Color("e9e2d0"), 30))
	bag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bag)
	_label("我的背包", Rect2(110, 985, 220, 60), 40)
	var index := 0
	for kind in CATALOG:
		var button := _button("", Rect2(350 + index * 290, 965, 260, 120))
		button.pressed.connect(_choose_furniture.bind(kind))
		inventory_buttons[kind] = button
		index += 1
	status = _label("", Rect2(110, 880, 2330, 50), 32)
	return_button = _button("收回背包", Rect2(1580, 970, 390, 110))
	return_button.pressed.connect(_return_selected)
	cancel_button = _button("取消选择", Rect2(2010, 970, 390, 110))
	cancel_button.pressed.connect(_cancel_selection)
	_label("摆设交互原型 · 本次摆设暂不保存", Rect2(110, 1120, 2300, 42), 26)


func _label(value: String, rect: Rect2, font_size: int, color := Color("655e4e")) -> Label:
	var label := Label.new()
	label.text = value
	label.position = rect.position
	label.size = rect.size
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)
	return label


func _style(color: Color, radius: int, border := Color.TRANSPARENT) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(radius)
	style.border_color = border
	style.set_border_width_all(3 if border.a > 0 else 0)
	return style


func _button(value: String, rect: Rect2) -> Button:
	var button := Button.new()
	button.text = value
	button.position = rect.position
	button.size = rect.size
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 36)
	for state in ["normal", "hover", "pressed", "disabled"]:
		var fill := Color("f8f4e9")
		if state == "hover" or state == "pressed":
			fill = Color("d1dbc9")
		button.add_theme_stylebox_override(state, _style(fill, 18, Color("a5ab95")))
	for state in ["font_color", "font_hover_color", "font_pressed_color"]:
		button.add_theme_color_override(state, Color("344b41"))
	button.add_theme_color_override("font_disabled_color", Color("a4a08e"))
	add_child(button)
	return button


func _choose_furniture(kind: String) -> void:
	_cancel_selection()
	if inventory[kind] <= 0:
		return
	pending_kind = kind
	ghost = FurniturePiece.new()
	ghost.configure(kind, CATALOG[kind]["size"])
	ghost.modulate.a = 0.55
	ghost.visible = false
	ghost.z_index = 4095
	add_child(ghost)
	_message("已拿起%s，点地板放下；Esc 可取消。" % CATALOG[kind]["name"])
	_refresh_ui()


func _unhandled_input(event: InputEvent) -> void:
	# Emulated mouse events still reach Control buttons; room gestures use native touch.
	if (event is InputEventMouseButton or event is InputEventMouseMotion) and event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		_cancel_selection()
	elif event is InputEventMouseButton and active_touch == -1:
		if event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
			_cancel_selection()
		elif event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_pointer_down(event.position)
			else:
				_pointer_up(event.position)
	elif event is InputEventMouseMotion and active_touch == -1:
		_pointer_move(event.position)
	elif event is InputEventScreenTouch:
		if event.pressed and not FLOOR.has_point(Iso.to_floor(event.position)) and _piece_at(event.position) == null:
			return
		if event.pressed and active_touch == -1:
			active_touch = event.index
			_pointer_down(event.position)
		elif not event.pressed and active_touch == event.index:
			_pointer_up(event.position)
			active_touch = -1
	elif event is InputEventScreenDrag and event.index == active_touch:
		_pointer_move(event.position)


# Capture drag motion/releases even when the pointer travels over the bag UI.
func _input(event: InputEvent) -> void:
	if (event is InputEventMouseButton or event is InputEventMouseMotion) and event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if not dragging:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		_pointer_up(event.position)
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenTouch and event.index == active_touch and not event.pressed:
		_pointer_up(event.position)
		active_touch = -1
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion or (event is InputEventScreenDrag and event.index == active_touch):
		_pointer_move(event.position)
		get_viewport().set_input_as_handled()


func _pointer_down(point: Vector2) -> void:
	if not pending_kind.is_empty():
		_place_pending(point)
		return
	_set_selected(null)
	var piece := _piece_at(point)
	if piece != null:
		_set_selected(piece)
		dragging = true
		drag_origin = piece.ground_position
		drag_offset = Iso.to_floor(point) - piece.ground_position
		_message("拖动调整位置，或点「收回背包」。")
	_refresh_ui()


func _piece_at(point: Vector2) -> Node2D:
	var pieces := $Furniture.get_children()
	pieces.sort_custom(func(a, b): return a.z_index > b.z_index)
	for piece in pieces:
		if piece.hit_test(point):
			return piece
	return null


func _pointer_move(point: Vector2) -> void:
	if dragging and is_instance_valid(selected):
		selected.set_ground_position(Iso.to_floor(point) - drag_offset)
		selected.invalid = not _can_place(selected.ground_position, selected.dimensions, selected)
		selected.queue_redraw()
	elif is_instance_valid(ghost):
		ghost.set_ground_position(Iso.to_floor(point))
		ghost.z_index = 4095
		ghost.visible = FLOOR.has_point(Iso.to_floor(point))
		ghost.invalid = not _can_place(Iso.to_floor(point), ghost.dimensions)
		ghost.queue_redraw()


func _pointer_up(point: Vector2) -> void:
	if not dragging or not is_instance_valid(selected):
		return
	_pointer_move(point)
	dragging = false
	if not _can_place(selected.ground_position, selected.dimensions, selected):
		selected.set_ground_position(drag_origin)
		_message("这里放不下，已回到原位。")
	else:
		_message("安放好了。还可以继续拖动，或从背包添置。")
	selected.invalid = false
	selected.queue_redraw()


func _place_pending(screen_point: Vector2) -> void:
	var point := Iso.to_floor(screen_point)
	var dimensions: Vector2 = CATALOG[pending_kind]["size"]
	if not _can_place(point, dimensions):
		_message("请放在地板内，并避开其他家具。")
		return
	var kind := pending_kind
	var piece := FurniturePiece.new()
	piece.configure(kind, dimensions)
	piece.set_ground_position(point)
	$Furniture.add_child(piece)
	inventory[kind] -= 1
	_clear_ghost()
	_set_selected(piece)
	_refresh_ui()
	_message("%s已放好。拖动它试试吧。" % CATALOG[kind]["name"])


func _can_place(point: Vector2, dimensions: Vector2, except: Node2D = null) -> bool:
	var rect := Rect2(point - dimensions / 2.0, dimensions)
	if not FLOOR.encloses(rect):
		return false
	for piece in $Furniture.get_children():
		if piece != except and rect.grow(12).intersects(piece.footprint()):
			return false
	return true


func _set_selected(piece: Node2D) -> void:
	if is_instance_valid(selected):
		selected.highlighted = false
		selected.queue_redraw()
	selected = piece
	if is_instance_valid(selected):
		selected.highlighted = true
		selected.queue_redraw()


func _clear_ghost() -> void:
	if is_instance_valid(ghost):
		ghost.queue_free()
	ghost = null
	pending_kind = ""


func _cancel_selection() -> void:
	if dragging and is_instance_valid(selected):
		selected.set_ground_position(drag_origin)
		selected.invalid = false
	dragging = false
	active_touch = -1
	_clear_ghost()
	_set_selected(null)
	_refresh_ui()
	_message("从背包选家具；点屋里的家具可移动或收回。")


func _return_selected() -> void:
	if not is_instance_valid(selected):
		return
	var piece := selected
	inventory[piece.kind] += 1
	_set_selected(null)
	$Furniture.remove_child(piece)
	piece.queue_free()
	_refresh_ui()
	_message("已收回背包，可以换个地方重新放。")


func _refresh_ui() -> void:
	for kind in inventory_buttons:
		var prefix := "· " if kind == pending_kind else ""
		inventory_buttons[kind].text = "%s%s\n× %d" % [prefix, CATALOG[kind]["name"], inventory[kind]]
		inventory_buttons[kind].disabled = inventory[kind] == 0
	return_button.disabled = not is_instance_valid(selected)
	cancel_button.disabled = pending_kind.is_empty() and not is_instance_valid(selected)


func _message(value: String) -> void:
	if is_instance_valid(status):
		status.text = value
