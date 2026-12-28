class_name CameraRig3D
extends Node3D

# Unified Mac (Mouse / Trackpad / Keyboard) & iPhone 17 Pro (Multi-Touch) 3D Camera + Atmosphere Controller

signal tile_hovered(tile_pos: Vector2i)
signal tile_clicked(tile_pos: Vector2i)
signal tile_drag_start(tile_pos: Vector2i)
signal tile_drag_move(tile_pos: Vector2i)
signal tile_drag_end(tile_pos: Vector2i)

@export var camera: Camera3D
@export var sun_light: DirectionalLight3D
@export var world_env: WorldEnvironment

var world: WorldBuilder3D
var build_drag_enabled: bool = false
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
var _is_build_dragging: bool = false
var _drag_origin_screen := Vector2.ZERO
var _last_drag_tile := Vector2i(-1, -1)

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
	var sky_mat: PhysicalSkyMaterial = null
	if env.sky and env.sky.sky_material is PhysicalSkyMaterial:
		sky_mat = env.sky.sky_material

	var probe: ReflectionProbe = get_node_or_null("../WorldReflectionProbe")
	match mode:
		"day":
			sun_light.rotation_degrees = Vector3(-42.0, 34.0, 0.0)
			sun_light.light_color = Color("#fff8eb")
			sun_light.light_energy = 2.15
			env.ambient_light_energy = 0.58
			env.fog_light_color = Color("#aed4f2")
			env.fog_density = 0.0016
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
			env.ambient_light_energy = 0.42
			env.fog_light_color = Color("#e09f7d")
			env.fog_density = 0.0036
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
			sun_light.light_energy = 0.68
			env.ambient_light_energy = 0.32
			env.fog_light_color = Color("#112038")
			env.fog_density = 0.0032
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

func _unhandled_input(event: InputEvent) -> void:
	if driving_locked or camera == null:
		return

	# ===== iPhone 17 Pro Multi-Touch Controls =====
	if event is InputEventScreenTouch:
		var st: InputEventScreenTouch = event
		if st.pressed:
			_touches[st.index] = st.position
			if _touches.size() == 1:
				_drag_origin_screen = st.position
				if build_drag_enabled:
					var tile := _raycast_tile(st.position)
					if tile.x >= 0:
						_is_build_dragging = true
						_last_drag_tile = tile
						tile_drag_start.emit(tile)
			elif _touches.size() == 2:
				_is_build_dragging = false
				var pts := _touches.values()
				_prev_pinch_dist = pts[0].distance_to(pts[1])
				_prev_pinch_angle = (pts[1] - pts[0]).angle()
		else:
			if _touches.size() == 1 and _touches.has(st.index):
				if _is_build_dragging:
					var end_t := _raycast_tile(st.position)
					tile_drag_end.emit(end_t if end_t.x >= 0 else _last_drag_tile)
					_is_build_dragging = false
				elif st.position.distance_to(_drag_origin_screen) < 16.0:
					var tap_tile := _raycast_tile(st.position)
					if tap_tile.x >= 0:
						tile_clicked.emit(tap_tile)
			_touches.erase(st.index)
		return

	if event is InputEventScreenDrag:
		var sd: InputEventScreenDrag = event
		_touches[sd.index] = sd.position
		if _touches.size() == 1:
			if _is_build_dragging:
				var dtile := _raycast_tile(sd.position)
				if dtile.x >= 0 and dtile != _last_drag_tile:
					_last_drag_tile = dtile
					tile_drag_move.emit(dtile)
			else:
				_pan_by_screen_delta(sd.relative)
		elif _touches.size() >= 2:
			var pts := _touches.values()
			var cur_dist: float = pts[0].distance_to(pts[1])
			var cur_ang: float = (pts[1] - pts[0]).angle()
			if _prev_pinch_dist > 1.0:
				_target_dist = clampf(_target_dist * (_prev_pinch_dist / maxf(1.0, cur_dist)), 12.0, 96.0)
			var ang_diff: float = wrapf(cur_ang - _prev_pinch_angle, -PI, PI)
			_target_yaw -= ang_diff * 1.15
			_prev_pinch_dist = cur_dist
			_prev_pinch_angle = cur_ang
		return

	# ===== Mac Mouse & Trackpad Controls =====
	if event is InputEventMagnifyGesture:
		var mg: InputEventMagnifyGesture = event
		_target_dist = clampf(_target_dist / maxf(0.5, mg.factor), 12.0, 96.0)
		return

	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			zoom_step(-4.2)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			zoom_step(4.2)
		elif mb.button_index == MOUSE_BUTTON_RIGHT or mb.button_index == MOUSE_BUTTON_MIDDLE:
			_mouse_orbiting = mb.pressed
		elif mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_drag_origin_screen = mb.position
				if Input.is_key_pressed(KEY_SHIFT):
					_mouse_orbiting = true
				elif build_drag_enabled:
					var tile := _raycast_tile(mb.position)
					if tile.x >= 0:
						_is_build_dragging = true
						_last_drag_tile = tile
						tile_drag_start.emit(tile)
				else:
					_mouse_panning = true
			else:
				if _is_build_dragging:
					var end_tile := _raycast_tile(mb.position)
					tile_drag_end.emit(end_tile if end_tile.x >= 0 else _last_drag_tile)
					_is_build_dragging = false
				elif _mouse_panning and mb.position.distance_to(_drag_origin_screen) < 9.0:
					var click_tile := _raycast_tile(mb.position)
					if click_tile.x >= 0:
						tile_clicked.emit(click_tile)
				_mouse_panning = false
				_mouse_orbiting = false

	elif event is InputEventMouseMotion:
		var mm: InputEventMouseMotion = event
		if _mouse_orbiting:
			_target_yaw -= mm.relative.x * 0.0075
			_target_pitch = clampf(_target_pitch + mm.relative.y * 0.0065, 0.22, 1.32)
		elif _is_build_dragging:
			var dtile := _raycast_tile(mm.position)
			if dtile.x >= 0 and dtile != _last_drag_tile:
				_last_drag_tile = dtile
				tile_drag_move.emit(dtile)
		elif _mouse_panning:
			_pan_by_screen_delta(mm.relative)
		else:
			var htile := _raycast_tile(mm.position)
			if htile.x >= 0:
				tile_hovered.emit(htile)

func _pan_by_screen_delta(rel: Vector2) -> void:
	var scale: float = _target_dist * 0.0018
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
