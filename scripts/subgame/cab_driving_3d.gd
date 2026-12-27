class_name CabDriving3D
extends DrivingSubGameBase

# Photorealistic 1st-Person 3D Foreground Cab Simulator
# Tactile sculpted metallic locomotive console, circular analog speedometer bezel
# with luminous sweeping needle, backlit digital MFD, slotted 3D Throttle & Air-Brake
# levers, animated windshield wipers, and unobstructed panoramic track view!

signal horn_blasted()

var _curve: Curve3D
var _camera: Camera3D
var _cab_root: Node3D
var _throttle_lever: Node3D
var _brake_lever: Node3D
var _speed_needle: Node3D
var _wiper_l: Node3D
var _wiper_r: Node3D

var _distance_m: float = 0.0
var _total_len: float = 10.0
var _speed_mps: float = 0.0
var _max_kmh: float = 140.0
var _throttle: float = 0.42
var _brake: float = 0.0
var _direction: float = 1.0
var _horn_timer: float = 0.0
var _rain_wipers: bool = false

var _elapsed: float = 0.0
var _safe_ticks: int = 0
var _total_ticks: int = 0
var _distance_driven: float = 0.0

func get_plugin_id() -> String:
	return "transit_apex_3d_cab_v2"

func set_rain_mode(active: bool) -> void:
	_rain_wipers = active

func start_session(vehicle: Dictionary, route: Dictionary, curve: Curve3D, camera: Camera3D) -> void:
	super.start_session(vehicle, route, curve, camera)
	_curve = curve
	_camera = camera
	_total_len = maxf(6.0, curve.get_baked_length())
	_distance_m = minf(2.4, _total_len * 0.12)
	_direction = 1.0
	_speed_mps = 2.2
	_throttle = 0.45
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

	var dash_dark := StandardMaterial3D.new()
	dash_dark.albedo_color = Color("#181e29"); dash_dark.roughness = 0.56; dash_dark.metallic = 0.42

	var metal_brushed := StandardMaterial3D.new()
	metal_brushed.albedo_color = Color("#526074"); metal_brushed.roughness = 0.28; metal_brushed.metallic = 0.85

	var dial_face := StandardMaterial3D.new()
	dial_face.albedo_color = Color("#0b1320")
	dial_face.emission_enabled = true; dial_face.emission = Color("#0c4a6e"); dial_face.emission_energy_multiplier = 0.75

	var cyan_grip := StandardMaterial3D.new()
	cyan_grip.albedo_color = Color("#0284c7"); cyan_grip.roughness = 0.28; cyan_grip.metallic = 0.35

	var red_grip := StandardMaterial3D.new()
	red_grip.albedo_color = Color("#dc2626"); red_grip.roughness = 0.32; red_grip.metallic = 0.25

	var mfd_glow := StandardMaterial3D.new()
	mfd_glow.albedo_color = Color("#082f49")
	mfd_glow.emission_enabled = true; mfd_glow.emission = Color("#0ea5e9"); mfd_glow.emission_energy_multiplier = 0.95

	var needle_glow := StandardMaterial3D.new()
	needle_glow.albedo_color = Color("#fb923c")
	needle_glow.emission_enabled = true; needle_glow.emission = Color("#f97316"); needle_glow.emission_energy_multiplier = 2.8

	var led_green := StandardMaterial3D.new()
	led_green.albedo_color = Color("#22c55e")
	led_green.emission_enabled = true; led_green.emission = Color("#22c55e"); led_green.emission_energy_multiplier = 2.4

	# Sculpted Ergonomic Lower Control Desk (sits 100% cleanly above bottom glass HUD!)
	_box(_cab_root, Vector3(1.56, 0.20, 0.44), Vector3(0.0, -0.32, -0.68), dash_dark)
	_box(_cab_root, Vector3(1.52, 0.020, 0.05), Vector3(0.0, -0.245, -0.49), metal_brushed)

	# Angled Instrument Cluster Cowl
	var hood := _box(_cab_root, Vector3(0.76, 0.11, 0.25), Vector3(0.0, -0.17, -0.70), dash_dark)
	hood.rotation.x = 0.24

	# Central Backlit Glass MFD Display + Status Indicator Lamps
	var mfd := _box(_cab_root, Vector3(0.24, 0.10, 0.018), Vector3(0.05, -0.17, -0.57), mfd_glow)
	mfd.rotation.x = -0.32
	for li in range(3):
		_box(_cab_root, Vector3(0.022, 0.014, 0.014), Vector3(0.21 + float(li) * 0.036, -0.16, -0.57), led_green)

	# Circular 3D Analog Speedometer Bezel + Dial Face + Sweeping Luminous Needle
	var bezel := _cyl(_cab_root, 0.064, 0.068, 0.024, Vector3(-0.16, -0.165, -0.58), metal_brushed, 20)
	bezel.rotation.x = PI * 0.5 - 0.30
	var face := _cyl(_cab_root, 0.055, 0.055, 0.026, Vector3(-0.16, -0.165, -0.578), dial_face, 20)
	face.rotation.x = PI * 0.5 - 0.30
	_speed_needle = Node3D.new()
	_speed_needle.position = Vector3(-0.16, -0.165, -0.562)
	_speed_needle.rotation.x = -0.30
	_cab_root.add_child(_speed_needle)
	_box(_speed_needle, Vector3(0.008, 0.044, 0.006), Vector3(0.0, 0.018, 0.0), needle_glow)

	# Slim Dark Structural Windshield A-Pillars & Overhead Sunvisor (wide panoramic vista!)
	var lp := _box(_cab_root, Vector3(0.048, 1.05, 0.06), Vector3(-0.76, 0.16, -0.72), dash_dark)
	lp.rotation.z = -0.11
	var rp := _box(_cab_root, Vector3(0.048, 1.05, 0.06), Vector3(0.76, 0.16, -0.72), dash_dark)
	rp.rotation.z = 0.11
	_box(_cab_root, Vector3(1.58, 0.06, 0.12), Vector3(0.0, 0.57, -0.70), dash_dark)

	# Slotted Lever Quadrant Bases
	_box(_cab_root, Vector3(0.08, 0.04, 0.16), Vector3(-0.42, -0.20, -0.60), metal_brushed)
	_box(_cab_root, Vector3(0.08, 0.04, 0.16), Vector3(0.42, -0.20, -0.60), metal_brushed)

	# Animated 3D Master Throttle Controller Lever (Left)
	_throttle_lever = Node3D.new()
	_throttle_lever.position = Vector3(-0.42, -0.19, -0.60)
	_cab_root.add_child(_throttle_lever)
	_cyl(_throttle_lever, 0.011, 0.013, 0.145, Vector3(0.0, 0.072, 0.0), metal_brushed, 10)
	var t_grip := _cyl(_throttle_lever, 0.020, 0.020, 0.105, Vector3(0.0, 0.150, 0.0), cyan_grip, 12)
	t_grip.rotation.z = PI * 0.5

	# Animated 3D Pneumatic Air-Brake Lever (Right)
	_brake_lever = Node3D.new()
	_brake_lever.position = Vector3(0.42, -0.19, -0.60)
	_cab_root.add_child(_brake_lever)
	_cyl(_brake_lever, 0.011, 0.013, 0.145, Vector3(0.0, 0.072, 0.0), metal_brushed, 10)
	var b_grip := _cyl(_brake_lever, 0.020, 0.020, 0.105, Vector3(0.0, 0.150, 0.0), red_grip, 12)
	b_grip.rotation.z = PI * 0.5

	# Twin Metallic Windshield Wipers at Lower Glass Edge
	_wiper_l = Node3D.new(); _wiper_l.position = Vector3(-0.26, -0.15, -0.74); _cab_root.add_child(_wiper_l)
	_box(_wiper_l, Vector3(0.010, 0.24, 0.008), Vector3(0.0, 0.11, 0.0), dash_dark)
	_wiper_l.rotation.z = 1.28
	_wiper_r = Node3D.new(); _wiper_r.position = Vector3(0.26, -0.15, -0.74); _cab_root.add_child(_wiper_r)
	_box(_wiper_r, Vector3(0.010, 0.24, 0.008), Vector3(0.0, 0.11, 0.0), dash_dark)
	_wiper_r.rotation.z = 1.28

func _box(parent: Node3D, sz: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new(); bm.size = sz
	mi.mesh = bm; mi.position = pos; mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi

func _cyl(parent: Node3D, rt: float, rb: float, h: float, pos: Vector3, mat: Material, segs: int = 12) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new(); cm.top_radius = rt; cm.bottom_radius = rb; cm.height = h; cm.radial_segments = segs
	mi.mesh = cm; mi.position = pos; mi.material_override = mat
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
	if _horn_timer <= 0.05:
		horn_blasted.emit()
	_horn_timer = 0.65

func _process(delta: float) -> void:
	if not is_active or _curve == null or _camera == null:
		return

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

	var p_now: Vector3 = _curve.sample_baked(_distance_m)
	var p_next: Vector3 = _curve.sample_baked(clampf(_distance_m + 0.9 * _direction, 0.0, _total_len))
	var delta_p: Vector3 = p_next - p_now
	var grade: float = clampf(delta_p.y / maxf(0.25, delta_p.length()), -0.35, 0.35)

	var max_world_mps: float = clampf(_max_kmh / 18.0, 4.2, 16.5)
	var accel: float = (_throttle * 4.8) - (_brake * 8.0) - (grade * 5.0) - (_speed_mps * 0.16)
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

	# Elevated Engineer Eye-Height (+1.48m) looking down the gleaming twin steel rails & scenic vista!
	var cam_pos: Vector3 = _curve.sample_baked(_distance_m) + Vector3(0.0, 1.48, 0.0)
	var look_ahead: Vector3 = _curve.sample_baked(clampf(_distance_m + 5.2 * _direction, 0.0, _total_len)) + Vector3(0.0, 0.85, 0.0)
	var vib: float = sin(_elapsed * 26.0) * 0.006 * clampf(_speed_mps / 6.0, 0.0, 1.0)
	cam_pos.y += vib
	_camera.global_position = cam_pos
	if cam_pos.distance_squared_to(look_ahead) > 0.01:
		_camera.look_at(look_ahead, Vector3.UP)

	var kmh: float = (_speed_mps / max_world_mps) * _max_kmh
	if is_instance_valid(_throttle_lever):
		_throttle_lever.rotation.x = lerpf(0.38, -0.58, _throttle)
	if is_instance_valid(_brake_lever):
		_brake_lever.rotation.x = lerpf(0.38, -0.55, _brake)
	if is_instance_valid(_speed_needle):
		_speed_needle.rotation.z = lerpf(2.1, -2.1, clampf(kmh / _max_kmh, 0.0, 1.0))
	if _rain_wipers and is_instance_valid(_wiper_l) and is_instance_valid(_wiper_r):
		var sweep: float = 0.45 + 0.80 * sin(_elapsed * 4.2)
		_wiper_l.rotation.z = sweep
		_wiper_r.rotation.z = sweep

	var speed_limit: float = _max_kmh * (0.74 if absf(grade) > 0.06 else 0.92)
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
