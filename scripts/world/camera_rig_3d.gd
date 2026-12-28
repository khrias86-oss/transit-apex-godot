class_name CameraRig3D
extends Node3D

# Unified Mac (Mouse / Trackpad / Keyboard) & iPhone 17 Pro (Multi-Touch) 3D Camera + Atmosphere Controller

signal tile_clicked(tile_pos: Vector2i)
signal drag_moved(tile_pos: Vector2i)
signal drag_ended

@export var camera: Camera3D
@export var sun_light: DirectionalLight3D
@export var world_env: WorldEnvironment

var world: WorldBuilder3D
# 끌기를 시작할 때 묻는다. true를 돌려주면 지도 이동 대신 경로 고치기로 쓴다
var drag_claim: Callable
# 화면 요소 위인지 묻는다
var ui_blocks: Callable
var driving_locked: bool = false

# Smooth Orbit Target State
var target_pos := Vector3(0.0, 1.0, 0.0)
var yaw: float = 0.68
var pitch: float = 0.62 # radians down from horizontal
var distance: float = 42.0

var _target_yaw: float = 0.68
var _target_pitch: float = 0.62
var _target_dist: float = 42.0
var _target_goal := Vector3(0.0, 1.0, 0.0)

# Input Tracking (Mouse + Multi-Touch)
var _touches: Dictionary = {}
var _prev_pinch_dist: float = 0.0
var _prev_pinch_angle: float = 0.0
var _mouse_panning: bool = false
var _mouse_orbiting: bool = false
var _drag_origin_screen := Vector2.ZERO

# Atmosphere Lighting Mode ("day" | "sunset" | "night")
var lighting_mode: String = "day"

func _ready() -> void:
	_apply_lighting_preset("day")

func set_world(wb: WorldBuilder3D) -> void:
	world = wb
	_apply_lighting_preset(lighting_mode)

func cycle_lighting_mode() -> String:
	match lighting_mode:
		"day": lighting_mode = "sunset"
		"sunset": lighting_mode = "night"
		_: lighting_mode = "day"
	_apply_lighting_preset(lighting_mode)
	return lighting_mode

func _apply_lighting_preset(mode: String) -> void:
	if sun_light == null or world_env == null or world_env.environment == null:
		return
	var env: Environment = world_env.environment
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	var sky_mat: PhysicalSkyMaterial = null
	if env.sky and env.sky.sky_material is PhysicalSkyMaterial:
		sky_mat = env.sky.sky_material

	var probe: ReflectionProbe = get_node_or_null("../WorldReflectionProbe")
	match mode:
		"day":
			sun_light.rotation_degrees = Vector3(-42.0, 34.0, 0.0)
			sun_light.light_color = Color("#fff8eb")
			sun_light.light_energy = 2.15
			env.ambient_light_color = Color("#bcd6ee")
			env.ambient_light_energy = 0.85
			env.fog_light_color = Color("#aed4f2")
			env.fog_density = 0.0006
			env.volumetric_fog_density = 0.0020
			env.volumetric_fog_albedo = Color("#dceef9")
			env.glow_intensity = 0.42
			env.glow_hdr_threshold = 1.18
			if sky_mat:
				sky_mat.rayleigh_coefficient = 1.85
				sky_mat.mie_coefficient = 0.0055
				sky_mat.turbidity = 3.8
			if probe:
				probe.intensity = 1.05
				probe.ambient_color = Color("#c8e2f8")
				probe.ambient_color_energy = 0.35
			if world: world.set_night_factor(0.0)
		"sunset":
			sun_light.rotation_degrees = Vector3(-14.0, 65.0, 0.0)
			sun_light.light_color = Color("#ff9c54")
			sun_light.light_energy = 2.15
			env.ambient_light_color = Color("#d8b3a4")
			env.ambient_light_energy = 0.75
			env.fog_light_color = Color("#e09f7d")
			env.fog_density = 0.0012
			env.volumetric_fog_density = 0.0068
			env.volumetric_fog_albedo = Color("#f5b895")
			env.glow_intensity = 0.55
			env.glow_hdr_threshold = 1.12
			if sky_mat:
				sky_mat.rayleigh_coefficient = 2.6
				sky_mat.mie_coefficient = 0.012
				sky_mat.turbidity = 8.5
			if probe:
				probe.intensity = 0.62
				probe.ambient_color = Color("#f5a66c")
				probe.ambient_color_energy = 0.45
			if world: world.set_night_factor(0.45)
		"night":
			sun_light.rotation_degrees = Vector3(-48.0, -35.0, 0.0)
			sun_light.light_color = Color("#7ca8e8")
			sun_light.light_energy = 1.05
			env.ambient_light_color = Color("#6f93cf")
			env.ambient_light_energy = 0.95
			env.fog_light_color = Color("#112038")
			env.fog_density = 0.0010
			env.volumetric_fog_density = 0.0046
			env.volumetric_fog_albedo = Color("#1e3454")
			env.glow_intensity = 0.60
			env.glow_hdr_threshold = 1.10
			if sky_mat:
				sky_mat.rayleigh_coefficient = 0.8
				sky_mat.mie_coefficient = 0.0045
				sky_mat.turbidity = 2.2
			if probe:
				probe.intensity = 0.24
				probe.ambient_color = Color("#162844")
				probe.ambient_color_energy = 0.55
			if world: world.set_night_factor(1.0)

func zoom_step(delta_dist: float) -> void:
	_target_dist = clampf(_target_dist + delta_dist, 7.5, 96.0)

func rotate_step(delta_yaw: float) -> void:
	_target_yaw += delta_yaw

func tilt_step() -> void:
	# Toggle between tactical 3D angle and low cinematic valley overlook!
	_target_pitch = 0.34 if _target_pitch > 0.52 else 0.78

func focus_world_pos(wpos: Vector3, dist: float = 28.0) -> void:
	_target_goal = Vector3(wpos.x, maxf(0.8, wpos.y), wpos.z)
	_target_dist = clampf(dist, 7.5, 82.0)

# 두 지점을 화면 좌우에 나란히 놓는다. 아래쪽은 계획 막대가 차지하므로 조금 위로 올린다.
func focus_pair(a: Vector3, b: Vector3) -> void:
	var d: Vector3 = b - a
	var view: Vector2 = get_viewport().get_visible_rect().size
	var tall: bool = view.y > view.x
	# 세로 화면에서는 두 지점을 위아래로 놓는다
	var goal_yaw: float = atan2(-d.z, d.x) + (PI * 0.5 if tall else 0.0)
	_target_yaw += wrapf(goal_yaw - _target_yaw + PI * 0.5, 0.0, PI) - PI * 0.5
	var half: float = tan(deg_to_rad(camera.fov) * 0.5)
	var dist: float = d.length() * 0.75 / (2.0 * half * 0.42) if tall else d.length() / (2.0 * half * view.x / view.y * 0.46)
	focus_world_pos((a + b) * 0.5 + Vector3(sin(_target_yaw), 0.0, cos(_target_yaw)) * dist * 0.10, maxf(dist, 38.0))
	_target_pitch = clampf(lerpf(0.52, 0.92, (_target_dist - 14.0) / 80.0), 0.42, 1.0)


func _process(delta: float) -> void:
	if driving_locked or camera == null:
		return

	# Mac Keyboard Camera Navigation (WASD / Arrow keys + Q/E rotate)
	var move_dir := Vector2.ZERO
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP): move_dir.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN): move_dir.y += 1.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): move_dir.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): move_dir.x += 1.0
	if Input.is_key_pressed(KEY_Q): _target_yaw -= delta * 1.4
	if Input.is_key_pressed(KEY_E): _target_yaw += delta * 1.4

	if move_dir.length_squared() > 0.01:
		var pan_spd: float = delta * (_target_dist * 0.85)
		var fwd := Vector3(-sin(yaw), 0.0, -cos(yaw))
		var right := Vector3(cos(yaw), 0.0, -sin(yaw))
		_target_goal += (right * move_dir.x - fwd * move_dir.y) * pan_spd
		_clamp_target()

	# Smooth 120Hz exponential damping
	var k: float = clampf(delta * 10.5, 0.0, 1.0)
	yaw = lerpf(yaw, _target_yaw, k)
	pitch = lerpf(pitch, _target_pitch, k)
	distance = lerpf(distance, _target_dist, k)
	target_pos = target_pos.lerp(_target_goal, k)

	var horiz: float = cos(pitch) * distance
	var vert: float = sin(pitch) * distance
	var cam_offset := Vector3(sin(yaw) * horiz, vert, cos(yaw) * horiz)
	camera.global_position = target_pos + cam_offset
	camera.look_at(target_pos, Vector3.UP)

func _clamp_target() -> void:
	_target_goal.x = clampf(_target_goal.x, -56.0, 56.0)
	_target_goal.z = clampf(_target_goal.z, -56.0, 56.0)

const TAP_SLOP: float = 10.0
const TWIST_DEAD_ZONE: float = 0.175  # 약 10도. 확대만 하려는 손가락에 화면이 돌지 않게 한다

var _twist: float = 0.0
var _twisting: bool = false
var _moved: bool = false
var _claimed: bool = false
var _pinch_mid := Vector2.ZERO


func _unhandled_input(event: InputEvent) -> void:
	if driving_locked or camera == null:
		return
	if event is InputEventScreenTouch:
		_on_touch(event)
	elif event is InputEventScreenDrag:
		_on_touch_drag(event)
	elif event is InputEventMagnifyGesture:
		_zoom_by(1.0 / maxf(0.5, (event as InputEventMagnifyGesture).factor))
	elif event is InputEventPanGesture:
		_pan_by_screen_delta(-(event as InputEventPanGesture).delta * 14.0)
	elif event.device != InputEvent.DEVICE_ID_EMULATION:  # 터치가 흉내 낸 마우스까지 받으면 한 번 누른 것이 두 번이 된다
		_on_mouse(event)


func _press(at: Vector2) -> void:
	_drag_origin_screen = at
	_moved = false
	var tile: Vector2i = _raycast_tile(at)
	_claimed = drag_claim.is_valid() and tile.x >= 0 and drag_claim.call(tile)


func _drag(at: Vector2, rel: Vector2) -> void:
	if not _moved and at.distance_to(_drag_origin_screen) < TAP_SLOP:
		return
	_moved = true
	if _claimed:
		var tile: Vector2i = _raycast_tile(at)
		if tile.x >= 0:
			drag_moved.emit(tile)
	else:
		_pan_by_screen_delta(rel)


func _lift(at: Vector2) -> void:
	if _claimed:
		drag_ended.emit()
	if not _moved:
		var tile: Vector2i = _raycast_tile(at)
		if tile.x >= 0:
			tile_clicked.emit(tile)
	_claimed = false


func _on_touch(t: InputEventScreenTouch) -> void:
	if t.pressed:
		_touches[t.index] = t.position
		if _touches.size() == 1:
			_press(t.position)
		elif _touches.size() == 2:
			if _claimed:
				drag_ended.emit()
			_claimed = false
			_moved = true
			_twist = 0.0
			_twisting = false
			_read_pinch()
		return
	if _touches.size() == 1 and _touches.has(t.index) and not t.canceled:
		_lift(t.position)
	_touches.erase(t.index)


func _read_pinch() -> void:
	var p: Array = _touches.values()
	_prev_pinch_dist = p[0].distance_to(p[1])
	_prev_pinch_angle = (p[1] - p[0]).angle()
	_pinch_mid = (p[0] + p[1]) * 0.5


func _on_touch_drag(d: InputEventScreenDrag) -> void:
	_touches[d.index] = d.position
	if _touches.size() == 1:
		_drag(d.position, d.relative)
		return
	var old_dist: float = _prev_pinch_dist
	var old_ang: float = _prev_pinch_angle
	var old_mid: Vector2 = _pinch_mid
	_read_pinch()
	if old_dist > 1.0:
		_zoom_by(old_dist / maxf(1.0, _prev_pinch_dist))
	var turn: float = wrapf(_prev_pinch_angle - old_ang, -PI, PI)
	_twist += turn
	if not _twisting and absf(_twist) > TWIST_DEAD_ZONE:
		_twisting = true
	elif _twisting:
		_target_yaw += turn
	_pan_by_screen_delta(_pinch_mid - old_mid)


func _zoom_by(k: float) -> void:
	_target_dist = clampf(_target_dist * k, 12.0, 105.0)
	# 멀어질수록 위에서 내려다본다
	_target_pitch = clampf(lerpf(0.52, 0.92, (_target_dist - 14.0) / 80.0), 0.42, 1.0)


func _on_mouse(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			_zoom_by(0.9)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			_zoom_by(1.1)
		elif mb.button_index == MOUSE_BUTTON_RIGHT or mb.button_index == MOUSE_BUTTON_MIDDLE:
			_mouse_orbiting = mb.pressed
		elif mb.button_index == MOUSE_BUTTON_LEFT:
			_mouse_panning = mb.pressed
			if mb.pressed:
				_press(mb.position)
			else:
				_lift(mb.position)
	elif event is InputEventMouseMotion:
		var mm: InputEventMouseMotion = event
		if _mouse_orbiting:
			_target_yaw -= mm.relative.x * 0.0075
			_target_pitch = clampf(_target_pitch + mm.relative.y * 0.0065, 0.28, 1.32)
		elif _mouse_panning:
			_drag(mm.position, mm.relative)


# 손가락 아래 땅이 손가락을 따라오게 옮긴다
func _pan_by_screen_delta(rel: Vector2) -> void:
	var scale: float = 2.0 * _target_dist * tan(deg_to_rad(camera.fov) * 0.5) / maxf(1.0, get_viewport().get_visible_rect().size.y)
	rel.y /= maxf(0.45, sin(pitch))
	var fwd := Vector3(-sin(yaw), 0.0, -cos(yaw))
	var right := Vector3(cos(yaw), 0.0, -sin(yaw))
	_target_goal -= (right * rel.x - fwd * rel.y) * scale
	_clamp_target()

func _raycast_tile(screen_pos: Vector2) -> Vector2i:
	if camera == null or world == null:
		return Vector2i(-1, -1)
	var from_p: Vector3 = camera.project_ray_origin(screen_pos)
	var dir: Vector3 = camera.project_ray_normal(screen_pos)
	var space := get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(from_p, from_p + dir * 280.0)
	var hit: Dictionary = space.intersect_ray(query)
	if not hit.is_empty():
		return world.world_to_grid(hit["position"])
	# Fallback horizontal plane intersection at y = 0.6
	if absf(dir.y) > 0.001:
		var t: float = (0.6 - from_p.y) / dir.y
		if t > 0.0:
			return world.world_to_grid(from_p + dir * t)
	return Vector2i(-1, -1)
