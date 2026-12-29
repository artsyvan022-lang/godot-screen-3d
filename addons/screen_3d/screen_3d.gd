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

@export var double_sided: bool = false:
	set(value):
		double_sided = value
		_rebuild()

@export var interactable: bool = true:
	set(value):
		interactable = value
		if not interactable:
			_is_pressed = false
			_has_last_pos = false
			_active_touch_index = -1
			_using_touch = false

@export_flags_3d_physics var collision_layer: int = 1:
	set(value):
		collision_layer = value
		_rebuild()

var _last_pos_2d := Vector2.ZERO
var _has_last_pos := false
var _is_pressed := false
var _active_touch_index := -1
var _using_touch := false
var _is_rebuilding := false
var _hit_area_this_press := false
var _viewport: SubViewport = null
var _quad: MeshInstance3D = null
var _area: Area3D = null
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
	_area = null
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
	if double_sided:
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_texture = _viewport.get_texture()
	if transparent:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_quad.material_override = mat
	add_child(_quad)

	if Engine.is_editor_hint():
		_is_rebuilding = false
		return

	_area = Area3D.new()
	_area.name = "_AutoArea"
	_area.collision_layer = collision_layer
	_area.collision_mask = 0
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(_screen_size.x, _screen_size.y, 0.01)
	col.shape = box
	_area.add_child(col)
	add_child(_area)

	_area.input_event.connect(func(_cam, event: InputEvent, event_pos: Vector3, _norm, _idx):
		if not interactable or _using_touch or not (event is InputEventMouse):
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

	# Native Mobile Touch Press & Release
	if event is InputEventScreenTouch:
		if event.pressed and _active_touch_index == -1:
			_using_touch = true
			var hit_pos: Variant = _raycast_area(event.position)
			if hit_pos is Vector3:
				_active_touch_index = event.index
				_hit_area_this_press = true
				_send_synthetic_touch_button(true, _world_to_viewport_pos(hit_pos))
			else:
				_hit_area_this_press = false
				_check_outside_tap()
		elif not event.pressed and event.index == _active_touch_index:
			_active_touch_index = -1
			var hit_pos: Variant = _raycast_area(event.position)
			var release_pos := _world_to_viewport_pos(hit_pos) if hit_pos is Vector3 else _last_pos_2d
			_send_synthetic_touch_button(false, release_pos)
			_reset_touch_flag.call_deferred()
		elif not event.pressed and _active_touch_index == -1:
			_reset_touch_flag.call_deferred()
		return

	if event is InputEventScreenDrag and event.index == _active_touch_index and _is_pressed:
		var hit_plane: Variant = _raycast_quad_plane(event.position)
		if hit_plane is Vector3:
			_send_synthetic_touch_motion(_world_to_viewport_pos(hit_plane))
		return

	if _using_touch and event is InputEventMouse:
		return

	if event is InputEventMouseButton and event.pressed:
		_hit_area_this_press = false
		_check_outside_click.call_deferred(event.duplicate())

	if _is_pressed and event is InputEventMouseMotion and _quad:
		var hit: Variant = _raycast_quad_plane(event.position)
		if hit is Vector3:
			_forward_mouse_event(event, _world_to_viewport_pos(hit))
		return

	if _is_pressed and event is InputEventMouseButton and not event.pressed:
		_forward_mouse_event(event, _last_pos_2d)

func _reset_touch_flag() -> void:
	_using_touch = false

func _raycast_area(screen_pos: Vector2) -> Variant:
	var cam := get_viewport().get_camera_3d()
	if not cam or not _area:
		return null
	var from := cam.project_ray_origin(screen_pos)
	var to := from + cam.project_ray_normal(screen_pos) * cam.far
	var query := PhysicsRayQueryParameters3D.create(from, to, collision_layer)
	query.collide_with_areas = true
	query.collide_with_bodies = false
	var result := get_world_3d().direct_space_state.intersect_ray(query)
	if result and result.get("collider") == _area:
		return result["position"]
	return null

func _raycast_quad_plane(screen_pos: Vector2) -> Variant:
	var cam := get_viewport().get_camera_3d()
	if not cam or not _quad:
		return null
	var ray_origin := cam.project_ray_origin(screen_pos)
	var ray_dir := cam.project_ray_normal(screen_pos)
	var quad_plane := Plane(_quad.global_transform.basis.z, _quad.global_position)
	return quad_plane.intersects_ray(ray_origin, ray_dir)

func _check_outside_tap() -> void:
	if _hit_area_this_press or not _viewport:
		return
	_viewport.gui_release_focus()
	_close_popups_outside(Vector2(-1, -1))
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	ev.position = Vector2(-1, -1)
	ev.global_position = Vector2(-1, -1)
	_push_to_viewport(ev)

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

func _send_synthetic_touch_button(pressed: bool, pos_2d: Vector2) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = pressed
	ev.position = pos_2d
	ev.global_position = pos_2d
	_is_pressed = pressed
	if pressed:
		_has_last_pos = false
		_close_popups_outside(pos_2d)
	_last_pos_2d = pos_2d
	_has_last_pos = true
	_push_to_viewport(ev)

func _send_synthetic_touch_motion(pos_2d: Vector2) -> void:
	var ev := InputEventMouseMotion.new()
	ev.button_mask = MOUSE_BUTTON_MASK_LEFT if _is_pressed else 0
	ev.position = pos_2d
	ev.global_position = pos_2d
	ev.relative = (pos_2d - _last_pos_2d) if _has_last_pos else Vector2.ZERO
	_last_pos_2d = pos_2d
	_has_last_pos = true
	_push_to_viewport(ev)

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

func _push_to_viewport(ev: InputEvent) -> void:
	if is_inside_tree() and not is_queued_for_deletion() and _viewport and _viewport.is_inside_tree() and not _viewport.is_queued_for_deletion():
		_viewport.push_input(ev)
