class_name CabDriving3D
extends DrivingSubGameBase

# Next-Gen Photorealistic 1st-Person 3D Locomotive Cab Simulator
# - Stitched Perforated Luxury Leather Cowl & Side Consoles (veh_interior_leather_*)
# - Brushed Anodized Titanium Deck (cab_metal_*) + Anisotropic Machined Chrome Controllers
# - 100% ROUND Circular Alpha-Cutout Backlit Glass Gauges (Speedometer 0..320 km/h & BAR)
# - Real-Time Optical Side-View Wing Mirrors & Overhead Rear-View Mirror (SSR + ReflectionProbe!)
# - Reflective Anti-Glare Windshield Glass Pane + Articulated Dual Wipers
# - Working Dynamic Cockpit Lights: Dual Forward Volumetric SpotLight3D High-Beam Headlights,
#   Ambient Instrument Console OmniLight3D Spill, & Live Reactive ATP/Traction/Brake/Horn LEDs!

signal horn_blasted()

var _curve: LanePath
const VIEW_ANGLE: float = 48.0  # 지도를 볼 때의 시야각(main.tscn과 같다)
var _camera: Camera3D
var _cab_root: Node3D
var _throttle_lever: Node3D
var _brake_lever: Node3D
var _speed_needle: Node3D
var _press_needle: Node3D
var _wiper_l: Node3D
var _wiper_r: Node3D
var _cab_spot_l: SpotLight3D
var _cab_spot_r: SpotLight3D
var _cab_console_glow: OmniLight3D
var _led_traction_mat: StandardMaterial3D
var _led_brake_mat: StandardMaterial3D
var _led_warn_mat: StandardMaterial3D

var _distance_m: float = 0.0
var _total_len: float = 10.0
var _speed_mps: float = 0.0
var _max_kmh: float = 140.0
var _throttle: float = 0.45
var _brake: float = 0.0
var _direction: float = 1.0
var _horn_timer: float = 0.0
var _rain_wipers: bool = false

var _elapsed: float = 0.0
var _safe_ticks: int = 0
var _total_ticks: int = 0
var _distance_driven: float = 0.0

var _old: String = ""            # 옛 기관차(1950, 1975년)면 그 종류
var _dial_max: float = 320.0     # 속도계 끝 눈금

func get_plugin_id() -> String:
	return "transit_apex_3d_cab_v4_nextgen_pbr"

func set_rain_mode(active: bool) -> void:
	_rain_wipers = active

func start_session(vehicle: Dictionary, route: Dictionary, curve: LanePath, camera: Camera3D) -> void:
	super.start_session(vehicle, route, curve, camera)
	_curve = curve
	_camera = camera
	_total_len = maxf(6.0, curve.get_baked_length())
	_distance_m = minf(2.4, _total_len * 0.12)
	_direction = 1.0
	_speed_mps = 2.6
	_throttle = 0.50
	_brake = 0.0
	_elapsed = 0.0
	_safe_ticks = 0
	_total_ticks = 0
	_distance_driven = 0.0

	var spec: Dictionary = GameData.get_vehicle_spec(vehicle["spec_id"])
	_max_kmh = float(spec.get("max_kmh", 140))
	_old = String(spec.get("look", "")) if int(spec["era"]) <= 2 else ""
	_dial_max = 160.0 if _old != "" else 320.0

	_build_3d_cockpit_interior()
	if OS.has_feature("web") or OS.has_environment("LIGHT_CAB"):
		_lighten()
	else:
		_unify()


# 재질의 기능 조합이 다르면 저마다 따로 준비하느라 처음 운전할 때 오래 멈춘다. 아홉 가지를 네 가지로 맞춘다
func _unify() -> void:
	for n: Node in _cab_root.find_children("*", "MeshInstance3D", true, false):
		var m := (n as MeshInstance3D).material_override as StandardMaterial3D
		if m == null:
			continue
		m.anisotropy_enabled = false
		if not m.clearcoat_enabled:
			m.clearcoat_enabled = true
			m.clearcoat = 0.0
		if m.normal_enabled or m.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA:
			continue
		if not m.emission_enabled:
			m.emission_enabled = true
			m.emission = Color.BLACK
		elif m.emission_operator == BaseMaterial3D.EMISSION_OP_MULTIPLY:
			m.emission_operator = BaseMaterial3D.EMISSION_OP_ADD
			m.emission = Color.BLACK


# 웹에서는 처음 쓰는 재질마다 화면이 멈춘다(재질 조합을 그때 만들기 때문). 운전석 재질을 두 가지로 줄이고 전등을 뺀다
func _lighten() -> void:
	for l: Node in _cab_root.find_children("*", "Light3D", true, false):
		(l as Light3D).visible = false
	for n: Node in _cab_root.find_children("*", "MeshInstance3D", true, false):
		var m := (n as MeshInstance3D).material_override as StandardMaterial3D
		if m == null:
			continue
		m.clearcoat_enabled = false
		m.anisotropy_enabled = false
		m.normal_enabled = false
		m.uv1_triplanar = false
		m.roughness_texture = null
		m.emission_enabled = true
		if m.emission_operator == BaseMaterial3D.EMISSION_OP_MULTIPLY:
			# 곱하기와 더하기도 서로 다른 재질로 친다. 검정에 그림을 더하면 같은 모양이다
			m.emission_operator = BaseMaterial3D.EMISSION_OP_ADD
			m.emission = Color.BLACK
		if m.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA


func _build_3d_cockpit_interior() -> void:
	_destroy_cockpit()
	if _camera == null:
		return

	_cab_root = Node3D.new()
	_cab_root.name = "Physical3DCabInterior"
	_camera.add_child(_cab_root)

	# 1. Load Studio Baked Cockpit Metal, Perforated Leather & Circular Glass Instrument Maps!
	var tex_metal_alb: Texture2D = load("res://assets/textures/cab_metal_albedo.png")
	var tex_metal_nrm: Texture2D = load("res://assets/textures/cab_metal_normal.png")
	var tex_metal_rgh: Texture2D = load("res://assets/textures/cab_metal_roughness.png")
	var tex_leather_alb: Texture2D = load("res://assets/textures/veh_interior_leather_albedo.png")
	var tex_leather_nrm: Texture2D = load("res://assets/textures/veh_interior_leather_normal.png")
	var tex_leather_rgh: Texture2D = load("res://assets/textures/veh_interior_leather_roughness.png")
	var tex_speedo: Texture2D = load("res://assets/textures/cab_speedo_dial.png")
	var tex_press: Texture2D = load("res://assets/textures/cab_pressure_dial.png")
	var tex_mfd: Texture2D = load("res://assets/textures/cab_mfd_screen.png")
	if _old != "":
		# 옛 기관차에는 화면이 없다. 상아색 계기판과 종이 시간표를 단다
		tex_speedo = load("res://assets/textures/cab_speedo_old.png")
		tex_press = load("res://assets/textures/cab_pressure_old.png")
		tex_mfd = load("res://assets/textures/cab_timetable.png")

	var mat_console := StandardMaterial3D.new()
	mat_console.albedo_texture = tex_metal_alb
	mat_console.albedo_color = Color("#748190")
	mat_console.normal_enabled = true; mat_console.normal_texture = tex_metal_nrm; mat_console.normal_scale = 1.45
	mat_console.roughness_texture = tex_metal_rgh; mat_console.roughness = 0.36; mat_console.metallic = 0.78
	mat_console.anisotropy_enabled = true; mat_console.anisotropy = 0.55
	mat_console.clearcoat_enabled = true; mat_console.clearcoat = 0.45; mat_console.clearcoat_roughness = 0.14
	mat_console.uv1_triplanar = true; mat_console.uv1_scale = Vector3(2.8, 2.8, 2.8)

	# Perforated Stitched Luxury Leather Cowl & Bolster Trim!
	var mat_leather := StandardMaterial3D.new()
	mat_leather.albedo_texture = tex_leather_alb
	mat_leather.normal_enabled = true; mat_leather.normal_texture = tex_leather_nrm; mat_leather.normal_scale = 1.65
	mat_leather.roughness_texture = tex_leather_rgh; mat_leather.roughness = 0.62; mat_leather.metallic = 0.08
	mat_leather.clearcoat_enabled = true; mat_leather.clearcoat = 0.25; mat_leather.clearcoat_roughness = 0.32
	mat_leather.uv1_triplanar = true; mat_leather.uv1_scale = Vector3(3.2, 3.2, 3.2)

	var mat_rubber := StandardMaterial3D.new()
	mat_rubber.albedo_color = Color("#141922"); mat_rubber.roughness = 0.84; mat_rubber.metallic = 0.10

	# Anisotropic Machined Chrome & Optical Side-View Mirror Surface!
	var mat_chrome := StandardMaterial3D.new()
	mat_chrome.albedo_color = Color("#e2ebf5"); mat_chrome.roughness = 0.10; mat_chrome.metallic = 0.96
	mat_chrome.anisotropy_enabled = true; mat_chrome.anisotropy = 0.78
	mat_chrome.clearcoat_enabled = true; mat_chrome.clearcoat = 0.88; mat_chrome.clearcoat_roughness = 0.04

	var mat_mirror := StandardMaterial3D.new()
	mat_mirror.albedo_color = Color("#f2f8ff"); mat_mirror.roughness = 0.012; mat_mirror.metallic = 1.0
	mat_mirror.clearcoat_enabled = true; mat_mirror.clearcoat = 1.0; mat_mirror.clearcoat_roughness = 0.01

	# Ultra-Subtle Glossy Clearcoat Windshield & Gauge Cover Glass!
	var mat_windshield := StandardMaterial3D.new()
	mat_windshield.albedo_color = Color(0.76, 0.90, 1.0, 0.055)
	mat_windshield.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat_windshield.roughness = 0.02; mat_windshield.metallic = 0.65
	mat_windshield.clearcoat_enabled = true; mat_windshield.clearcoat = 1.0; mat_windshield.clearcoat_roughness = 0.015

	var mat_cyan_alloy := StandardMaterial3D.new()
	mat_cyan_alloy.albedo_color = Color("#0284c7"); mat_cyan_alloy.roughness = 0.20; mat_cyan_alloy.metallic = 0.74
	mat_cyan_alloy.clearcoat_enabled = true; mat_cyan_alloy.clearcoat = 0.90; mat_cyan_alloy.clearcoat_roughness = 0.06

	var mat_red_alloy := StandardMaterial3D.new()
	mat_red_alloy.albedo_color = Color("#dc2626"); mat_red_alloy.roughness = 0.22; mat_red_alloy.metallic = 0.64
	mat_red_alloy.clearcoat_enabled = true; mat_red_alloy.clearcoat = 0.90; mat_red_alloy.clearcoat_roughness = 0.06

	# 100% ROUND Circular Alpha-Cutout Glass Instrument Dials (ZERO Square Corners!)
	var mat_speedo := StandardMaterial3D.new()
	mat_speedo.albedo_texture = tex_speedo
	mat_speedo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mat_speedo.alpha_scissor_threshold = 0.35
	mat_speedo.emission_enabled = true; mat_speedo.emission_texture = tex_speedo
	mat_speedo.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	mat_speedo.emission = Color("#ffffff"); mat_speedo.emission_energy_multiplier = 1.18
	mat_speedo.roughness = 0.06; mat_speedo.clearcoat_enabled = true; mat_speedo.clearcoat = 1.0; mat_speedo.clearcoat_roughness = 0.02

	var mat_press := StandardMaterial3D.new()
	mat_press.albedo_texture = tex_press
	mat_press.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mat_press.alpha_scissor_threshold = 0.35
	mat_press.emission_enabled = true; mat_press.emission_texture = tex_press
	mat_press.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	mat_press.emission = Color("#ffffff"); mat_press.emission_energy_multiplier = 1.14
	mat_press.roughness = 0.06; mat_press.clearcoat_enabled = true; mat_press.clearcoat = 1.0; mat_press.clearcoat_roughness = 0.02

	var mat_mfd := StandardMaterial3D.new()
	mat_mfd.albedo_texture = tex_mfd
	mat_mfd.emission_enabled = true; mat_mfd.emission_texture = tex_mfd
	mat_mfd.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	mat_mfd.emission = Color("#ffffff"); mat_mfd.emission_energy_multiplier = 1.24
	mat_mfd.roughness = 0.42; mat_mfd.clearcoat_enabled = true; mat_mfd.clearcoat = 0.14; mat_mfd.clearcoat_roughness = 0.22

	var mat_needle_o := StandardMaterial3D.new()
	mat_needle_o.albedo_color = Color("#fb923c"); mat_needle_o.emission_enabled = true
	mat_needle_o.emission = Color("#f97316"); mat_needle_o.emission_energy_multiplier = 2.8

	var mat_needle_g := StandardMaterial3D.new()
	mat_needle_g.albedo_color = Color("#34d399"); mat_needle_g.emission_enabled = true
	mat_needle_g.emission = Color("#10b981"); mat_needle_g.emission_energy_multiplier = 2.6

	var mat_led_atp := StandardMaterial3D.new()
	mat_led_atp.albedo_color = Color("#22c55e"); mat_led_atp.emission_enabled = true
	mat_led_atp.emission = Color("#22c55e"); mat_led_atp.emission_energy_multiplier = 2.4

	_led_traction_mat = StandardMaterial3D.new()
	_led_traction_mat.albedo_color = Color("#38bdf8"); _led_traction_mat.emission_enabled = true
	_led_traction_mat.emission = Color("#0ea5e9"); _led_traction_mat.emission_energy_multiplier = 2.2

	_led_brake_mat = StandardMaterial3D.new()
	_led_brake_mat.albedo_color = Color("#475569"); _led_brake_mat.emission_enabled = true
	_led_brake_mat.emission = Color("#ef4444"); _led_brake_mat.emission_energy_multiplier = 0.25

	_led_warn_mat = StandardMaterial3D.new()
	_led_warn_mat.albedo_color = Color("#fbbf24"); _led_warn_mat.emission_enabled = true
	_led_warn_mat.emission = Color("#f59e0b"); _led_warn_mat.emission_energy_multiplier = 0.50

	if _old != "":
		mat_console.albedo_color = {"steam": Color("#4a5a50"), "diesel": Color("#8b9a86")}.get(_old, Color("#9aa39a"))
		mat_console.metallic = 0.35
		for m: StandardMaterial3D in [mat_chrome]:
			m.albedo_color = Color("#d9b26a")     # 놋쇠
			m.roughness = 0.22
		mat_cyan_alloy.albedo_color = Color("#6b3f22")   # 나무 손잡이
		mat_cyan_alloy.metallic = 0.05
		mat_red_alloy.albedo_color = Color("#8e2a1e")
		for m: StandardMaterial3D in [mat_speedo, mat_press, mat_mfd]:
			m.emission_energy_multiplier = 0.16
			m.albedo_color = Color(0.60, 0.55, 0.46)
		mat_leather.albedo_color = Color("#a8704a")
		for m: StandardMaterial3D in [mat_needle_o, mat_needle_g]:
			m.albedo_color = Color("#1c1a18")
			m.emission = Color.BLACK

	# 2. Sculpted Multi-Tier Brushed Titanium Desk & Stitched Perforated Leather Glare-Shield Brow
	_box(_cab_root, Vector3(1.96, 0.24, 0.50), Vector3(0.0, -0.455, -0.84), mat_console)
	# Sleek beveled stitched-leather glare-shield brow (ZERO dial occlusion!)
	var cowl_main := _box(_cab_root, Vector3(1.06, 0.026, 0.16), Vector3(0.0, -0.140, -0.94), mat_leather)
	cowl_main.rotation.x = -0.06
	_box(_cab_root, Vector3(0.98, 0.015, 0.06), Vector3(0.0, -0.125, -0.95), mat_leather)
	_box(_cab_root, Vector3(1.06, 0.006, 0.011), Vector3(0.0, -0.145, -0.858), mat_chrome) # Brushed chrome lip trim
	for vx in [-0.30, -0.10, 0.10, 0.30]:
		_box(_cab_root, Vector3(0.14, 0.008, 0.032), Vector3(vx, -0.122, -0.96), mat_rubber)
	# Padded Stitched Leather Left & Right Engineer Armrest Bolsters
	_box(_cab_root, Vector3(0.24, 0.06, 0.34), Vector3(-0.78, -0.34, -0.74), mat_leather)
	_box(_cab_root, Vector3(0.24, 0.06, 0.34), Vector3(0.78, -0.34, -0.74), mat_leather)

	# Recessed Angled Instrument Panel Backplate (100% unobstructed between leather brow & dual thumb pods!)
	var panel := Node3D.new()
	panel.position = Vector3(0.0, -0.256, -0.86)
	panel.rotation.x = -0.30
	_cab_root.add_child(panel)
	_box(panel, Vector3(0.96, 0.210, 0.036), Vector3(0.0, 0.0, -0.020), mat_console)
	_box(panel, Vector3(0.026, 0.214, 0.068), Vector3(-0.48, 0.0, 0.004), mat_leather)
	_box(panel, Vector3(0.026, 0.214, 0.068), Vector3(0.48, 0.0, 0.004), mat_leather)

	# 3. Precision High-Res ETCS Digital MFD Display (Center)
	_box(panel, Vector3(0.352, 0.170, 0.016), Vector3(0.01, 0.006, 0.003), mat_rubber)
	_box(panel, Vector3(0.360, 0.178, 0.008), Vector3(0.01, 0.006, -0.001), mat_chrome)
	_quad(panel, 0.334, 0.156, Vector3(0.01, 0.006, 0.013), mat_mfd)

	# 4. Left 100% ROUND Analog Speedometer (0..320 km/h) in Machined Anisotropic Chrome Ring!
	var sp_bezel := _cyl(panel, 0.084, 0.090, 0.024, Vector3(-0.275, 0.004, 0.005), mat_chrome, 40)
	sp_bezel.rotation.x = PI * 0.5
	var sp_rim := _cyl(panel, 0.078, 0.078, 0.026, Vector3(-0.275, 0.004, 0.006), mat_rubber, 36)
	sp_rim.rotation.x = PI * 0.5
	_quad(panel, 0.152, 0.152, Vector3(-0.275, 0.004, 0.020), mat_speedo)
	_speed_needle = Node3D.new()
	_speed_needle.position = Vector3(-0.275, 0.004, 0.024)
	panel.add_child(_speed_needle)
	_box(_speed_needle, Vector3(0.006, 0.055, 0.004), Vector3(0.0, 0.022, 0.0), mat_needle_o)
	var cap_s := _cyl(_speed_needle, 0.011, 0.011, 0.009, Vector3.ZERO, mat_chrome, 16)
	cap_s.rotation.x = PI * 0.5

	# 5. Right 100% ROUND Brake Pipe / Traction Gauge (BAR · kN) in Machined Chrome Ring!
	var pr_bezel := _cyl(panel, 0.068, 0.073, 0.024, Vector3(0.272, 0.018, 0.005), mat_chrome, 36)
	pr_bezel.rotation.x = PI * 0.5
	var pr_rim := _cyl(panel, 0.062, 0.062, 0.026, Vector3(0.272, 0.018, 0.006), mat_rubber, 32)
	pr_rim.rotation.x = PI * 0.5
	_quad(panel, 0.122, 0.122, Vector3(0.272, 0.018, 0.020), mat_press)
	_press_needle = Node3D.new()
	_press_needle.position = Vector3(0.272, 0.018, 0.024)
	panel.add_child(_press_needle)
	_box(_press_needle, Vector3(0.005, 0.043, 0.004), Vector3(0.0, 0.016, 0.0), mat_needle_g)
	var cap_p := _cyl(_press_needle, 0.009, 0.009, 0.009, Vector3.ZERO, mat_chrome, 14)
	cap_p.rotation.x = PI * 0.5

	# 6. Live Working Reactive Cockpit Annunciator LEDs (ATP, TRACTION, AIR BRAKE, HORN/WARN!)
	var led_mats: Array[StandardMaterial3D] = [mat_led_atp, _led_traction_mat, _led_brake_mat, _led_warn_mat]
	for li in range(4):
		var lx: float = 0.214 + float(li) * 0.036
		_box(panel, Vector3(0.026, 0.016, 0.006), Vector3(lx, -0.072, 0.006), mat_chrome) # Chrome bezel
		_box(panel, Vector3(0.022, 0.012, 0.009), Vector3(lx, -0.072, 0.009), led_mats[li])

	# Toggle Switch Bank + Radio Handset + Red Emergency Stop Mushroom!
	for si in range(4):
		var sx: float = -0.425 + float(si) * 0.024
		var sw := _cyl(panel, 0.004, 0.005, 0.022, Vector3(sx, -0.062, 0.012), mat_chrome, 10)
		sw.rotation.x = 0.72
	# Coiled Cab Radio Handset on left bolster
	_box(_cab_root, Vector3(0.048, 0.032, 0.145), Vector3(-0.68, -0.32, -0.70), mat_rubber)
	_box(_cab_root, Vector3(0.036, 0.008, 0.040), Vector3(-0.68, -0.30, -0.66), mat_led_atp)
	# Red Emergency Mushroom Stop Switch on right deck
	_cyl(_cab_root, 0.028, 0.030, 0.015, Vector3(0.41, -0.335, -0.71), mat_chrome, 18)
	_cyl(_cab_root, 0.022, 0.019, 0.017, Vector3(0.41, -0.320, -0.71), mat_red_alloy, 18)

	# 7. Structural A-Pillars + Chrome Grab Handles + Overhead Rear-View Mirror & Exterior Optical Wing Mirrors!
	var lp := _box(_cab_root, Vector3(0.050, 1.12, 0.060), Vector3(-0.78, 0.16, -0.88), mat_console)
	lp.rotation.z = -0.09
	var rp := _box(_cab_root, Vector3(0.050, 1.12, 0.060), Vector3(0.78, 0.16, -0.88), mat_console)
	rp.rotation.z = 0.09
	_box(_cab_root, Vector3(1.68, 0.062, 0.13), Vector3(0.0, 0.56, -0.86), mat_console)
	# 세로 화면은 위아래로 넓게 보인다. 천장과 책상 아래를 막지 않으면 지붕 위 하늘과 자갈이 비친다
	_box(_cab_root, Vector3(2.60, 0.03, 1.10), Vector3(0.0, 0.60, -0.38), mat_leather)
	_box(_cab_root, Vector3(2.60, 1.20, 0.04), Vector3(0.0, -1.10, -0.78), mat_console)
	_box(_cab_root, Vector3(2.60, 0.04, 1.20), Vector3(0.0, -1.30, -0.30), mat_rubber)
	# Overhead Interior Rear-View Mirror (True Optical Mirror Glass clearly visible below top bar!)
	_box(_cab_root, Vector3(0.016, 0.06, 0.016), Vector3(0.0, 0.51, -0.86), mat_chrome)
	var rvm := _box(_cab_root, Vector3(0.22, 0.058, 0.022), Vector3(0.0, 0.47, -0.84), mat_rubber)
	rvm.rotation.x = 0.12
	var rvm_glass := _quad(_cab_root, 0.20, 0.046, Vector3(0.0, 0.468, -0.827), mat_mirror)
	rvm_glass.rotation.x = 0.12

	# REAL Exterior Optical Side-View Wing Mirrors mounted visibly outside both A-Pillars!
	for side_s in [-1.0, 1.0]:
		var mx: float = side_s * 0.72
		_box(_cab_root, Vector3(0.09, 0.016, 0.018), Vector3(side_s * 0.75, 0.05, -0.92), mat_chrome)
		var m_shell := _box(_cab_root, Vector3(0.075, 0.165, 0.032), Vector3(mx, 0.05, -0.94), mat_console)
		m_shell.rotation.y = side_s * -0.22
		var m_face := _quad(m_shell, 0.064, 0.150, Vector3(0.0, 0.0, 0.018), mat_mirror)
		m_face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Subtle Reflective Anti-Glare Panoramic Windshield Glass Pane!
	var ws := _quad(_cab_root, 1.62, 0.78, Vector3(0.0, 0.22, -0.96), mat_windshield)
	ws.rotation.x = -0.14

	# Chrome Vertical Engineer Grab Handles on both A-Pillars
	var gl := _cyl(_cab_root, 0.010, 0.010, 0.28, Vector3(-0.72, 0.06, -0.84), mat_chrome, 12)
	gl.rotation.z = -0.09
	var gr := _cyl(_cab_root, 0.010, 0.010, 0.28, Vector3(0.72, 0.06, -0.84), mat_chrome, 12)
	gr.rotation.z = 0.09

	# 8. Precision Machined Slotted Lever Quadrant Housings (Left Throttle / Right Air-Brake)
	for qx in [-0.56, 0.56]:
		_box(_cab_root, Vector3(0.095, 0.044, 0.21), Vector3(qx, -0.325, -0.78), mat_console)
		_box(_cab_root, Vector3(0.024, 0.048, 0.170), Vector3(qx, -0.322, -0.78), mat_rubber)
		_box(_cab_root, Vector3(0.100, 0.008, 0.214), Vector3(qx, -0.303, -0.78), mat_chrome)

	_throttle_lever = Node3D.new(); _throttle_lever.position = Vector3(-0.56, -0.315, -0.78); _cab_root.add_child(_throttle_lever)
	_cyl(_throttle_lever, 0.010, 0.015, 0.160, Vector3(0.0, 0.080, 0.0), mat_chrome, 16)
	var t_core := _cyl(_throttle_lever, 0.021, 0.021, 0.122, Vector3(0.0, 0.165, 0.0), mat_cyan_alloy, 20)
	t_core.rotation.z = PI * 0.5
	for tx in [-0.061, 0.061]:
		var tc := _cyl(_throttle_lever, 0.023, 0.023, 0.015, Vector3(tx, 0.165, 0.0), mat_chrome, 18)
		tc.rotation.z = PI * 0.5

	_brake_lever = Node3D.new(); _brake_lever.position = Vector3(0.56, -0.315, -0.78); _cab_root.add_child(_brake_lever)
	_cyl(_brake_lever, 0.010, 0.015, 0.160, Vector3(0.0, 0.080, 0.0), mat_chrome, 16)
	var b_core := _cyl(_brake_lever, 0.021, 0.021, 0.122, Vector3(0.0, 0.165, 0.0), mat_red_alloy, 20)
	b_core.rotation.z = PI * 0.5
	for bx in [-0.061, 0.061]:
		var bc := _cyl(_brake_lever, 0.023, 0.023, 0.015, Vector3(bx, 0.165, 0.0), mat_chrome, 18)
		bc.rotation.z = PI * 0.5

	# Articulated Dual Windshield Wipers
	_wiper_l = Node3D.new(); _wiper_l.position = Vector3(-0.34, -0.145, -1.00); _cab_root.add_child(_wiper_l)
	_box(_wiper_l, Vector3(0.009, 0.25, 0.009), Vector3(0.0, 0.115, 0.0), mat_rubber)
	_wiper_l.rotation.z = 1.44
	_wiper_r = Node3D.new(); _wiper_r.position = Vector3(0.34, -0.145, -1.00); _cab_root.add_child(_wiper_r)
	_box(_wiper_r, Vector3(0.009, 0.25, 0.009), Vector3(0.0, 0.115, 0.0), mat_rubber)
	_wiper_r.rotation.z = 1.44

	# 9. REAL WORKING DYNAMIC CAB LIGHTING (Forward Dual High-Beam SpotLights + Off-Axis Console Ambient Glow!)
	_cab_console_glow = OmniLight3D.new()
	_cab_console_glow.position = Vector3(-0.32, 0.14, -0.52)
	_cab_console_glow.light_color = Color("#ffd9a0") if _old != "" else Color("#9bd8ff")
	_cab_console_glow.light_energy = 0.34
	_cab_console_glow.omni_range = 1.85
	_cab_root.add_child(_cab_console_glow)

	for lx in [-0.36, 0.36]:
		var sp := SpotLight3D.new()
		sp.position = Vector3(lx, -0.42, -1.25)
		sp.rotation_degrees = Vector3(-7.0, 0.0, 0.0)
		sp.light_color = Color("#eef8ff")
		sp.light_energy = 2.4
		sp.light_volumetric_fog_energy = 2.2
		sp.spot_range = 34.0
		sp.spot_angle = 26.0
		sp.shadow_enabled = false
		_cab_root.add_child(sp)
		if lx < 0.0: _cab_spot_l = sp
		else: _cab_spot_r = sp

func _quad(parent: Node3D, w: float, h: float, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var qm := QuadMesh.new(); qm.size = Vector2(w, h)
	mi.mesh = qm; mi.position = pos; mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi); return mi

func _box(parent: Node3D, sz: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = sz
	mi.mesh = bm; mi.position = pos; mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi); return mi

func _cyl(parent: Node3D, rt: float, rb: float, h: float, pos: Vector3, mat: Material, segs: int = 14) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); var cm := CylinderMesh.new()
	cm.top_radius = rt; cm.bottom_radius = rb; cm.height = h; cm.radial_segments = segs
	mi.mesh = cm; mi.position = pos; mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi); return mi

func _destroy_cockpit() -> void:
	if is_instance_valid(_cab_root):
		_cab_root.queue_free()
	_cab_root = null
	_cab_spot_l = null
	_cab_spot_r = null
	_cab_console_glow = null
	_led_traction_mat = null
	_led_brake_mat = null
	_led_warn_mat = null

func set_throttle(val: float) -> void:
	_throttle = clampf(val, 0.0, 1.0)
	if _throttle > 0.05: _brake = 0.0

func set_brake(val: float) -> void:
	_brake = clampf(val, 0.0, 1.0)
	if _brake > 0.05: _throttle = 0.0

func trigger_horn() -> void:
	if _horn_timer <= 0.05:
		horn_blasted.emit()
	_horn_timer = 0.65

var _kmh: float = 0.0
var _is_over: bool = false
var _side := Vector3.ZERO


# 시뮬레이션 속 열차의 위치와 속도를 받아 온다. 이 장면은 보여 주기만 한다.
func feed(distance_on_curve: float, direction: int, kmh: float, throttle: float, brake: float, over: bool, side: Vector3) -> void:
	_side = side
	_distance_m = distance_on_curve
	_direction = float(direction)
	_kmh = kmh
	_throttle = throttle
	_brake = brake
	_is_over = over


func _process(delta: float) -> void:
	if not is_active or _curve == null or _camera == null:
		return
	_elapsed += delta
	# 세로 화면에서도 계기판 양 끝이 보이도록 위아래로 넓게 본다
	var room: Vector2 = get_viewport().get_visible_rect().size
	_camera.fov = clampf(rad_to_deg(2.0 * atan(tan(deg_to_rad(29.0)) * room.y / maxf(1.0, room.x))), VIEW_ANGLE, 92.0)
	_horn_timer = maxf(0.0, _horn_timer - delta)
	var eye: Vector3 = _curve.sample_baked(_distance_m) + Vector3(0.0, 1.20, 0.0)
	var ahead: float = _distance_m + 5.2 * _direction
	var look: Vector3 = _curve.sample_baked(clampf(ahead, 0.0, _total_len)) + Vector3(0.0, 0.72, 0.0)
	if ahead < 0.0 or ahead > _total_len or eye.distance_to(look) < 3.0:
		var back: Vector3 = _curve.sample_baked(clampf(_distance_m - 3.0 * _direction, 0.0, _total_len))
		look = eye + (eye - Vector3(0.0, 1.20, 0.0) - back).normalized() * 5.0 - Vector3(0.0, 0.48, 0.0)
	eye += _side
	look += _side
	var still: bool = bool(Options.read("still"))
	if not still:
		eye.y += sin(_elapsed * 26.0) * 0.004 * clampf(_kmh / 100.0, 0.0, 1.0)
	var want := Transform3D(Basis.IDENTITY, eye).looking_at(look, Vector3.UP)
	_camera.global_transform = _camera.global_transform.interpolate_with(want, clampf(delta * 7.0, 0.0, 1.0)) if _camera.global_position.distance_to(eye) < 6.0 else want
	var kmh: float = _kmh
	var is_over: bool = _is_over

	if is_instance_valid(_throttle_lever):
		_throttle_lever.rotation.x = lerpf(0.38, -0.58, _throttle)
	if is_instance_valid(_brake_lever):
		_brake_lever.rotation.x = lerpf(0.38, -0.55, _brake)
	if is_instance_valid(_speed_needle):
		_speed_needle.rotation.z = lerpf(2.35, -2.35, clampf(kmh / _dial_max, 0.0, 1.0))
	if is_instance_valid(_press_needle):
		var bar_val: float = clampf(0.55 + _throttle * 0.35 - _brake * 0.45, 0.05, 0.95)
		_press_needle.rotation.z = lerpf(2.35, -2.35, bar_val)
	if _rain_wipers and is_instance_valid(_wiper_l) and is_instance_valid(_wiper_r):
		var sweep: float = 0.45 + 0.80 * sin(_elapsed * 4.2)
		_wiper_l.rotation.z = sweep; _wiper_r.rotation.z = sweep

	# Live Functional Cockpit LED & Ambient Lighting Feedback!
	if _led_traction_mat:
		_led_traction_mat.emission_energy_multiplier = 0.35 + _throttle * 3.0
	if _led_brake_mat:
		_led_brake_mat.albedo_color = Color("#ef4444") if _brake > 0.05 else Color("#334155")
		_led_brake_mat.emission_energy_multiplier = 3.2 if _brake > 0.05 else 0.15
	if _led_warn_mat:
		var pulse: float = 1.0 if still or sin(_elapsed * 14.0) > 0.0 else 0.2
		if is_over:
			_led_warn_mat.emission = Color("#ef4444")
			_led_warn_mat.emission_energy_multiplier = 3.4 * pulse
		elif _horn_timer > 0.0:
			_led_warn_mat.emission = Color("#fbbf24")
			_led_warn_mat.emission_energy_multiplier = 3.2
		else:
			_led_warn_mat.emission = Color("#f59e0b")
			_led_warn_mat.emission_energy_multiplier = 0.45


func finish_and_exit() -> void:
	if not is_active:
		return
	is_active = false
	if _camera != null:
		_camera.fov = VIEW_ANGLE
	_destroy_cockpit()
