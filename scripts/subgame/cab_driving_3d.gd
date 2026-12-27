class_name CabDriving3D
extends DrivingSubGameBase

# Real 1st-Person 3D Foreground Cab Driving Sub-Game
# Features physical 3D cockpit interior (windshield pillars, dashboard, animated
# 3D throttle & brake levers, glowing speedometer dial) riding the real 3D route!

var _curve: Curve3D
var _camera: Camera3D
var _cab_root: Node3D
var _throttle_lever: Node3D
var _brake_lever: Node3D
var _speed_needle: Node3D

var _distance_m: float = 0.0
var _total_len: float = 10.0
var _speed_mps: float = 0.0
var _max_kmh: float = 140.0
var _throttle: float = 0.35
var _brake: float = 0.0
var _direction: float = 1.0
var _horn_timer: float = 0.0

var _elapsed: float = 0.0
var _safe_ticks: int = 0
var _total_ticks: int = 0
var _distance_driven: float = 0.0

func get_plugin_id() -> String:
	return "transit_apex_3d_cab_v1"

func start_session(vehicle: Dictionary, route: Dictionary, curve: Curve3D, camera: Camera3D) -> void:
	super.start_session(vehicle, route, curve, camera)
	_curve = curve
	_camera = camera
	_total_len = maxf(6.0, curve.get_baked_length())
	_distance_m = 0.5
	_direction = 1.0
	_speed_mps = 1.5
	_throttle = 0.40
	_brake = 0.0
	_elapsed = 0.0
	_safe_ticks = 0
	_total_ticks = 0
	_distance_driven = 0.0

	var spec: Dictionary = GameData.get_vehicle_spec(vehicle["spec_id"])
	_max_kmh = float(spec.get("max_kmh", 140))

	_build_3d_cockpit_interior()

func _build_3d_cockpit_interior() -> void:
	_destroy_cockpit()
	if _camera == null:
		return

	_cab_root = Node3D.new()
	_cab_root.name = "Physical3DCabInterior"
	_camera.add_child(_cab_root)

	var dash_mat := StandardMaterial3D.new()
	dash_mat.albedo_color = Color("#1e2430")
	dash_mat.roughness = 0.62
	dash_mat.metallic = 0.35

	var trim_mat := StandardMaterial3D.new()
	trim_mat.albedo_color = Color("#475569")
	trim_mat.roughness = 0.32
	trim_mat.metallic = 0.78

	var red_grip := StandardMaterial3D.new()
	red_grip.albedo_color = Color("#dc2626")
	red_grip.roughness = 0.4

	var cyan_grip := StandardMaterial3D.new()
	cyan_grip.albedo_color = Color("#0ea5e9")
	cyan_grip.roughness = 0.35

	var glow_screen := StandardMaterial3D.new()
	glow_screen.albedo_color = Color("#0f172a")
	glow_screen.emission_enabled = true
	glow_screen.emission = Color("#0284c7")
	glow_screen.emission_energy_multiplier = 0.9

	var needle_mat := StandardMaterial3D.new()
	needle_mat.albedo_color = Color("#fb923c")
	needle_mat.emission_enabled = true
	needle_mat.emission = Color("#f97316")
	needle_mat.emission_energy_multiplier = 2.6

	# Lower Dashboard Console
	_part(_cab_root, Vector3(1.45, 0.24, 0.42), Vector3(0.0, -0.38, -0.62), dash_mat)
	# Angled Upper Instrument Hood
	var hood := _part(_cab_root, Vector3(0.76, 0.12, 0.26), Vector3(0.0, -0.24, -0.66), dash_mat)
	hood.rotation.x = 0.28
	# Central Digital Telemetry Screen
	var scr := _part(_cab_root, Vector3(0.28, 0.14, 0.02), Vector3(0.0, -0.25, -0.53), glow_screen)
	scr.rotation.x = -0.35

	# Windshield Structural Side Pillars + Top Sunvisor Frame (framing the photorealistic 3D landscape!)
	var left_p := _part(_cab_root, Vector3(0.065, 0.95, 0.07), Vector3(-0.66, 0.10, -0.68), dash_mat)
	left_p.rotation.z = -0.14
	var right_p := _part(_cab_root, Vector3(0.065, 0.95, 0.07), Vector3(0.66, 0.10, -0.68), dash_mat)
	right_p.rotation.z = 0.14
	_part(_cab_root, Vector3(1.38, 0.08, 0.12), Vector3(0.0, 0.52, -0.66), dash_mat)

	# Animated 3D Throttle Lever (Left)
	_throttle_lever = Node3D.new()
	_throttle_lever.position = Vector3(-0.34, -0.26, -0.56)
	_cab_root.add_child(_throttle_lever)
	_part(_throttle_lever, Vector3(0.024, 0.16, 0.024), Vector3(0.0, 0.08, 0.0), trim_mat)
	_part(_throttle_lever, Vector3(0.09, 0.032, 0.036), Vector3(0.0, 0.16, 0.0), cyan_grip)

	# Animated 3D Air-Brake Lever (Right)
	_brake_lever = Node3D.new()
	_brake_lever.position = Vector3(0.34, -0.26, -0.56)
	_cab_root.add_child(_brake_lever)
	_part(_brake_lever, Vector3(0.024, 0.16, 0.024), Vector3(0.0, 0.08, 0.0), trim_mat)
	_part(_brake_lever, Vector3(0.09, 0.032, 0.036), Vector3(0.0, 0.16, 0.0), red_grip)

	# Animated 3D Speedometer Dial Needle
	_speed_needle = Node3D.new()
	_speed_needle.position = Vector3(-0.18, -0.25, -0.52)
	_cab_root.add_child(_speed_needle)
	_part(_speed_needle, Vector3(0.012, 0.065, 0.01), Vector3(0.0, 0.025, 0.0), needle_mat)

func _part(parent: Node3D, sz: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.position = pos
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi

func _destroy_cockpit() -> void:
	if is_instance_valid(_cab_root):
		_cab_root.queue_free()
	_cab_root = null

func set_throttle(val: float) -> void:
	_throttle = clampf(val, 0.0, 1.0)
	if _throttle > 0.05:
		_brake = 0.0

func set_brake(val: float) -> void:
	_brake = clampf(val, 0.0, 1.0)
	if _brake > 0.05:
		_throttle = 0.0

func trigger_horn() -> void:
	_horn_timer = 0.45

func _process(delta: float) -> void:
	if not is_active or _curve == null or _camera == null:
		return

	# Keyboard driving shortcuts for Mac users (W/Up = Throttle, S/Down = Brake, Space = Horn)
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		_throttle = clampf(_throttle + delta * 0.85, 0.0, 1.0)
		_brake = 0.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		_brake = clampf(_brake + delta * 1.2, 0.0, 1.0)
		_throttle = maxf(0.0, _throttle - delta * 1.4)
	if Input.is_key_pressed(KEY_SPACE):
		trigger_horn()

	_elapsed += delta
	_horn_timer = maxf(0.0, _horn_timer - delta)

	# Compute realistic track slope grade
	var p_now: Vector3 = _curve.sample_baked(_distance_m)
	var p_next: Vector3 = _curve.sample_baked(clampf(_distance_m + 0.8 * _direction, 0.0, _total_len))
	var delta_p: Vector3 = p_next - p_now
	var grade: float = clampf(delta_p.y / maxf(0.25, delta_p.length()), -0.35, 0.35)

	# Longitudinal physics: Traction - Drag - Braking - Gravity Grade
	var max_world_mps: float = clampf(_max_kmh / 18.0, 3.8, 16.0)
	var accel: float = (_throttle * 4.6) - (_brake * 7.8) - (grade * 5.2) - (_speed_mps * 0.16)
	_speed_mps = clampf(_speed_mps + accel * delta, 0.0, max_world_mps)

	var step_d: float = _speed_mps * delta
	_distance_m += step_d * _direction
	_distance_driven += step_d

	if _distance_m >= _total_len - 0.35:
		_distance_m = _total_len - 0.35
		_direction = -1.0
		_speed_mps *= 0.25
	elif _distance_m <= 0.35:
		_distance_m = 0.35
		_direction = 1.0
		_speed_mps *= 0.25

	# Position Camera smoothly inside driver's cab looking along Curve3D tangent
	var cam_pos: Vector3 = _curve.sample_baked(_distance_m) + Vector3(0.0, 1.05, 0.0)
	var look_ahead: Vector3 = _curve.sample_baked(clampf(_distance_m + 3.2 * _direction, 0.0, _total_len)) + Vector3(0.0, 0.95, 0.0)
	# Subtle realistic rail vibration proportional to speed
	var vib: float = sin(_elapsed * 26.0) * 0.008 * clampf(_speed_mps / 6.0, 0.0, 1.0)
	cam_pos.y += vib
	_camera.global_position = cam_pos
	if cam_pos.distance_squared_to(look_ahead) > 0.01:
		_camera.look_at(look_ahead, Vector3.UP)

	# Animate physical 3D cockpit levers & speedometer needle!
	var kmh: float = (_speed_mps / max_world_mps) * _max_kmh
	if is_instance_valid(_throttle_lever):
		_throttle_lever.rotation.x = lerpf(0.35, -0.58, _throttle)
	if is_instance_valid(_brake_lever):
		_brake_lever.rotation.x = lerpf(0.35, -0.55, _brake)
	if is_instance_valid(_speed_needle):
		_speed_needle.rotation.z = lerpf(1.15, -1.15, clampf(kmh / _max_kmh, 0.0, 1.0))

	# Speed Limit Compliance & Safety Scoring
	var speed_limit: float = _max_kmh * (0.72 if absf(grade) > 0.06 else 0.92)
	_total_ticks += 1
	if kmh <= speed_limit + 8.0 and kmh > 10.0:
		_safe_ticks += 1

	session_telemetry.emit({
		"kmh": int(round(kmh)),
		"limit_kmh": int(round(speed_limit)),
		"grade_pct": snappedf(grade * 100.0, 0.1),
		"throttle": _throttle,
		"brake": _brake,
		"progress": clampf(_distance_m / _total_len, 0.0, 1.0),
		"horn": _horn_timer > 0.0,
		"vehicle_name": active_vehicle.get("name", "Express Unit")
	})

func finish_and_exit() -> void:
	if not is_active:
		return
	is_active = false
	_destroy_cockpit()

	var safety_ratio: float = float(_safe_ticks) / float(maxi(1, _total_ticks))
	var bonus: int = int(clampf(_distance_driven * 450.0 * (0.65 + safety_ratio * 0.75), 8000.0, 145000.0))
	var boost: int = clampi(int(round(safety_ratio * 8.0)), 1, 8)
	var result: Dictionary = {
		"type": "COMPLETE_DRIVING_SESSION",
		"company_id": "player",
		"bonus_revenue": bonus,
		"rating_boost": boost,
		"summary": "Cab Drive Complete! Safety %d%% · Bonus +$%.1fK · Station Rating +%d" % [int(safety_ratio * 100.0), float(bonus) / 1000.0, boost]
	}
	session_completed.emit(result)
