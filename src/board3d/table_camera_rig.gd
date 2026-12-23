class_name TableCameraRig
extends Node3D

var camera: Camera3D

var _target_pos: Vector3 = Vector3(0.0, 0.0, 0.35)
var _current_pos: Vector3 = Vector3(0.0, 0.0, 0.35)
var _target_distance: float = 24.5
var _current_distance: float = 24.5

const MIN_DISTANCE: float = 8.0
const MAX_DISTANCE: float = 38.0
const PAN_LIMIT_X: float = 11.5
const PAN_LIMIT_Z: float = 6.5

var _dragging: bool = false
var _last_mouse: Vector2 = Vector2.ZERO

func _ready() -> void:
	camera = Camera3D.new()
	camera.fov = 45.0
	camera.near = 0.2
	camera.far = 140.0
	add_child(camera)
	reset_view()
	_current_pos = _target_pos
	_current_distance = _target_distance
	_apply_camera_transform()

func reset_view() -> void:
	_target_pos = Vector3(0.0, 0.0, 0.35)
	var vp := get_viewport()
	var aspect := 16.0 / 9.0
	if vp != null:
		var sz := vp.get_visible_rect().size
		if sz.y > 0.0:
			aspect = sz.x / sz.y
	# Em janelas mais estreitas (ex.: tiling WM), afasta automaticamente para caber os 6 continentes
	var aspect_scale := clampf((16.0 / 9.0) / maxf(0.85, aspect), 1.0, 1.48)
	_target_distance = clampf(23.5 * aspect_scale, MIN_DISTANCE, MAX_DISTANCE)

func focus_soft(world_pos: Vector3) -> void:
	# Deslocamento suave apenas se o alvo estiver longe do centro atual
	var desired := Vector3(
		clampf(world_pos.x * 0.55, -PAN_LIMIT_X * 0.7, PAN_LIMIT_X * 0.7),
		0.0,
		clampf(world_pos.z * 0.55, -PAN_LIMIT_Z * 0.7, PAN_LIMIT_Z * 0.7)
	)
	_target_pos = _target_pos.lerp(desired, 0.5)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			_target_distance = clampf(_target_distance - 1.35, MIN_DISTANCE, MAX_DISTANCE)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			_target_distance = clampf(_target_distance + 1.35, MIN_DISTANCE, MAX_DISTANCE)
		elif mb.button_index == MOUSE_BUTTON_RIGHT or mb.button_index == MOUSE_BUTTON_MIDDLE:
			_dragging = mb.pressed
			_last_mouse = mb.position
	elif event is InputEventMouseMotion and _dragging:
		var mm := event as InputEventMouseMotion
		var delta := mm.position - _last_mouse
		_last_mouse = mm.position
		var pan_scale := _current_distance * 0.0014
		_target_pos.x = clampf(_target_pos.x - delta.x * pan_scale, -PAN_LIMIT_X, PAN_LIMIT_X)
		_target_pos.z = clampf(_target_pos.z - delta.y * pan_scale, -PAN_LIMIT_Z, PAN_LIMIT_Z)
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_R:
			reset_view()

func _process(delta: float) -> void:
	var move := Vector2.ZERO
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		move.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		move.y += 1.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		move.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		move.x += 1.0

	if move != Vector2.ZERO:
		var speed := _current_distance * 0.72 * delta
		_target_pos.x = clampf(_target_pos.x + move.x * speed, -PAN_LIMIT_X, PAN_LIMIT_X)
		_target_pos.z = clampf(_target_pos.z + move.y * speed, -PAN_LIMIT_Z, PAN_LIMIT_Z)

	var t := clampf(delta * 9.5, 0.0, 1.0)
	_current_pos = _current_pos.lerp(_target_pos, t)
	_current_distance = lerpf(_current_distance, _target_distance, t)
	_apply_camera_transform()

func _apply_camera_transform() -> void:
	if camera == null:
		return
	# Inclinação suave: mais inclinada no zoom perto (46°) e mais aberta de longe (64°)
	var zoom_ratio := inverse_lerp(MIN_DISTANCE, MAX_DISTANCE, _current_distance)
	var pitch_deg := lerpf(46.0, 64.0, zoom_ratio)
	var pitch_rad := deg_to_rad(pitch_deg)
	var offset := Vector3(0.0, sin(pitch_rad) * _current_distance, cos(pitch_rad) * _current_distance)
	camera.global_position = _current_pos + offset
	camera.look_at(_current_pos, Vector3.UP)

func pick_territory(screen_pos: Vector2) -> String:
	if camera == null or not is_inside_tree():
		return ""
	var origin := camera.project_ray_origin(screen_pos)
	var dir := camera.project_ray_normal(screen_pos)
	var query := PhysicsRayQueryParameters3D.create(origin, origin + dir * 100.0)
	query.collide_with_bodies = true
	query.collide_with_areas = false
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		var collider = hit["collider"]
		if collider is Object and collider.has_meta("territory_id"):
			return str(collider.get_meta("territory_id"))
	return ""
