@tool
@icon("icon.svg")
class_name Screen3D
extends Node3D

@export var pixels_per_meter: float = 1000.0:
	set(value):
		pixels_per_meter = maxf(value, 1.0)
		_rebuild()

@export var transparent: bool = true:
	set(value):
		transparent = value
		_rebuild()

@export var shaded: bool = false:
	set(value):
		shaded = value
		_rebuild()

@export var interactable: bool = true:
	set(value):
		interactable = value
		if not interactable:
			_is_pressed = false
			_has_last_pos = false

var _last_pos_2d := Vector2.ZERO
var _has_last_pos := false
var _is_pressed := false
var _is_rebuilding := false
var _hit_area_this_press := false
var _viewport: SubViewport = null
var _quad: MeshInstance3D = null
var _screen_size := Vector2.ZERO

func _ready() -> void:
	_rebuild()

func _notification(what: int) -> void:
	if what == NOTIFICATION_CHILD_ORDER_CHANGED and is_node_ready() and not _is_rebuilding:
		update_configuration_warnings()
		_rebuild()

func _get_configuration_warnings() -> PackedStringArray:
	for child in get_children():
		if child is SubViewport:
			return []
	return ["Screen3D requires a SubViewport child node to render 2D UI."]

func _rebuild() -> void:
	if _is_rebuilding or not is_inside_tree():
		return
	_is_rebuilding = true

	if _viewport and _viewport.size_changed.is_connected(_rebuild):
		_viewport.size_changed.disconnect(_rebuild)

	for child in get_children():
		if child.name.begins_with("_Auto"):
			remove_child(child)
			child.queue_free()

	_viewport = null
	_quad = null
	for child in get_children():
		if child is SubViewport:
			_viewport = child
			break

	if not _viewport:
		_is_rebuilding = false
		return

	if not _viewport.size_changed.is_connected(_rebuild):
		_viewport.size_changed.connect(_rebuild)

	_viewport.transparent_bg = transparent
	_viewport.disable_3d = true
	_viewport.own_world_3d = true
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_viewport.gui_embed_subwindows = true
	_screen_size = Vector2(_viewport.size) / pixels_per_meter

	_quad = MeshInstance3D.new()
	_quad.name = "_AutoQuad"
	var quad_mesh := QuadMesh.new()
	quad_mesh.size = _screen_size
	_quad.mesh = quad_mesh

	var mat := StandardMaterial3D.new()
	if not shaded:
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_texture = _viewport.get_texture()
	if transparent:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_quad.material_override = mat
	add_child(_quad)

	if Engine.is_editor_hint():
		_is_rebuilding = false
		return

	var area := Area3D.new()
	area.name = "_AutoArea"
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(_screen_size.x, _screen_size.y, 0.01)
	col.shape = box
	area.add_child(col)
	add_child(area)

	area.input_event.connect(func(_cam, event: InputEvent, event_pos: Vector3, _norm, _idx):
		if not interactable or not (event is InputEventMouse):
			return
		if event is InputEventMouseButton and event.pressed:
			_hit_area_this_press = true
		if _is_pressed and event is InputEventMouseMotion:
			return
		_forward_mouse_event(event, _world_to_viewport_pos(event_pos))
	)

	_is_rebuilding = false

func _input(event: InputEvent) -> void:
	if Engine.is_editor_hint() or not interactable or not _viewport:
		return

	# Forward keyboard typing when a LineEdit / TextEdit / SpinBox inside Screen3D is focused
	if event is InputEventKey and _viewport.gui_get_focus_owner() != null:
		_push_to_viewport(event.duplicate())
		get_viewport().set_input_as_handled()
		return

	# Track whether a click/tap hits Screen3D or clicks away into the 3D scene
	if event is InputEventMouseButton and event.pressed:
		_hit_area_this_press = false
		_check_outside_click.call_deferred(event.duplicate())

	# Keep dragging sliders/scrollbars smoothly even when cursor/finger leaves the 3D screen
	if _is_pressed and event is InputEventMouseMotion and _quad:
		var cam := get_viewport().get_camera_3d()
		if cam:
			var ray_origin := cam.project_ray_origin(event.position)
			var ray_dir := cam.project_ray_normal(event.position)
			var quad_plane := Plane(_quad.global_basis.z, _quad.global_position)
			var hit: Variant = quad_plane.intersects_ray(ray_origin, ray_dir)
			if hit is Vector3:
				_forward_mouse_event(event, _world_to_viewport_pos(hit))
		return

	# Catch mouse/finger release outside the 3D screen so buttons/sliders never get stuck
	if _is_pressed and event is InputEventMouseButton and not event.pressed:
		_forward_mouse_event(event, _last_pos_2d)

func _check_outside_click(event: InputEventMouseButton) -> void:
	if _hit_area_this_press or not _viewport:
		return
	_viewport.gui_release_focus()
	_close_popups_outside(Vector2(-1, -1))
	event.position = Vector2(-1, -1)
	event.global_position = Vector2(-1, -1)
	_push_to_viewport(event)

func _close_popups_outside(pos_2d: Vector2) -> void:
	if not _viewport:
		return
	for win in _viewport.find_children("*", "Window", true, false):
		if win is Window and win.visible:
			var win_rect := Rect2(win.position, win.size)
			if not win_rect.has_point(pos_2d):
				win.hide()

func _world_to_viewport_pos(world_pos: Vector3) -> Vector2:
	var local_pos := _quad.to_local(world_pos)
	return Vector2(
		(local_pos.x / _screen_size.x + 0.5) * _viewport.size.x,
		(-local_pos.y / _screen_size.y + 0.5) * _viewport.size.y
	)

func _forward_mouse_event(event: InputEventMouse, pos_2d: Vector2) -> void:
	var ev := event.duplicate() as InputEventMouse
	ev.position = pos_2d
	ev.global_position = pos_2d

	if ev is InputEventMouseButton:
		if ev.button_index == MOUSE_BUTTON_LEFT:
			_is_pressed = ev.pressed
		if ev.pressed:
			_has_last_pos = false
			_close_popups_outside(pos_2d)

	if ev is InputEventMouseMotion:
		ev.relative = (pos_2d - _last_pos_2d) if _has_last_pos else Vector2.ZERO

	_last_pos_2d = pos_2d
	_has_last_pos = true

	_push_to_viewport(ev)

func _push_to_viewport(ev: InputEvent) -> void:
	if is_inside_tree() and not is_queued_for_deletion() and _viewport and _viewport.is_inside_tree() and not _viewport.is_queued_for_deletion():
		_viewport.push_input(ev)
