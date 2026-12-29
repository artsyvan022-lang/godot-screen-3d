extends Camera3D

@export var max_tilt_degrees := 12.0
@export var smooth_speed := 6.0

var _base_rotation: Vector3

func _ready() -> void:
	_base_rotation = rotation_degrees

func _process(delta: float) -> void:
	var viewport_size := get_viewport().get_visible_rect().size
	if viewport_size.x <= 0.0 or viewport_size.y <= 0.0:
		return

	var mouse_pos := get_viewport().get_mouse_position()
	var offset := (mouse_pos / viewport_size) * 2.0 - Vector2.ONE

	var target_rot := _base_rotation
	target_rot.x -= offset.y * max_tilt_degrees
	target_rot.y -= offset.x * max_tilt_degrees

	rotation_degrees = rotation_degrees.lerp(target_rot, smooth_speed * delta)
