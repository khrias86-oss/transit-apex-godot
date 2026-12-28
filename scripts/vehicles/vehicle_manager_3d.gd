class_name VehicleManager3D
extends Node3D

# Next-Gen Photorealistic 3D Vehicle Renderer (Godot 4.3 Forward+ Vulkan / Metal)
# - Baked PBR Micro-Surface Textures: Brushed Aerospace Paneling (veh_metal_*),
#   Riveted Cast Iron (veh_rivet_iron_*), Lit Coach Cabin Interiors (veh_coach_interior_tex),
#   Corrugated ISO Containers (industrial_metal_*), Wispy Billboard Steam (smoke_puff_rgba)
# - Modern PBR Shading: Dual-Layer Automotive Clearcoat (clearcoat = 1.0), Anisotropic
#   Brushed Chrome (anisotropy = 0.78), Optical Mirror Side-Mirrors (roughness = 0.015),
#   Semi-Transparent Reflective Windshields revealing 3D Illuminated Interiors inside!
# - Working Dynamic Lights & Live Mechanical Animation: Direction-Aware Volumetric SpotLight3D
#   Headlight Beams, Ruby LED Taillights, Flickering Steam Firebox OmniLight3D, Pantograph
#   25kV Contact Sparks, Flashing Amber Beacons & Aviation Strobes, Spinning Axles,
#   Reciprocating Steam Piston Rods, and Spinning Turbofan Blades!

const CAR_SCALE: float = 1.32
const MAX_HEADLIGHTS: int = 6  # 휴대폰 렌더러는 한 물체에 조명을 8개까지만 받는다

var engine: TycoonEngine
var world: WorldBuilder3D

var _route_curves: Dictionary = {}
var _fleet_nodes: Dictionary = {}
var _last_infra_ver: int = -1
var hidden_vehicle: String = ""
var _anim_time: float = 0.0

# Shared Preloaded Vehicle PBR Textures
var _tex_metal_alb: Texture2D
var _tex_metal_nrm: Texture2D
var _tex_metal_rgh: Texture2D
var _tex_rivet_alb: Texture2D
var _tex_rivet_nrm: Texture2D
var _tex_rivet_rgh: Texture2D
var _tex_interior: Texture2D
var _tex_corrug_alb: Texture2D
var _tex_corrug_nrm: Texture2D
var _tex_smoke: Texture2D

func _ready() -> void:
	_tex_metal_alb = load("res://assets/textures/veh_metal_albedo.png")
	_tex_metal_nrm = load("res://assets/textures/veh_metal_normal.png")
	_tex_metal_rgh = load("res://assets/textures/veh_metal_roughness.png")
	_tex_rivet_alb = load("res://assets/textures/veh_rivet_iron_albedo.png")
	_tex_rivet_nrm = load("res://assets/textures/veh_rivet_iron_normal.png")
	_tex_rivet_rgh = load("res://assets/textures/veh_rivet_iron_roughness.png")
	_tex_interior = load("res://assets/textures/veh_coach_interior_tex.png")
	_tex_corrug_alb = load("res://assets/textures/industrial_metal_albedo.png")
	_tex_corrug_nrm = load("res://assets/textures/industrial_metal_normal.png")
	_tex_smoke = load("res://assets/textures/smoke_puff_rgba.png")

func bind(eng: TycoonEngine, wb: WorldBuilder3D) -> void:
	engine = eng
	world = wb
	engine.world_rebuilt.connect(_on_world_reset)
	engine.infra_changed.connect(_rebuild_curves)
	engine.routes_changed.connect(_rebuild_curves)

func _on_world_reset() -> void:
	_route_curves.clear()
	_last_infra_ver = -1
	for vid in _fleet_nodes.keys():
		if is_instance_valid(_fleet_nodes[vid]["root"]):
			_fleet_nodes[vid]["root"].queue_free()
	_fleet_nodes.clear()

func _rebuild_curves() -> void:
	if engine == null or world == null:
		return
	_route_curves.clear()
	for r in engine.state["routes"]:
		_route_curves[r["id"]] = _build_route_curve(r)
	_last_infra_ver = engine.infra_version

func _build_route_curve(route: Dictionary) -> Curve3D:
	var curve := Curve3D.new()
	var pts: Array = route["path"]
	var mode: String = String(route["mode"])
	var n: int = pts.size()
	if n < 2:
		return curve

	var world_pts: Array[Vector3] = []
	for i in range(n):
		var gp: Vector2 = pts[i]
		var wp: Vector3 = world.grid_to_world(gp.x, gp.y)
		if mode == "air":
			var frac: float = float(i) / float(maxi(1, n - 1))
			var climb: float = sin(frac * PI)
			wp.y = maxf(0.55, wp.y) + 0.35 + pow(climb, 0.72) * 9.8
		elif mode == "sea":
			wp.y = 0.22
		elif mode == "hyperloop":
			wp.y = world.get_track_surface_y(wp.x, wp.z) + 0.45
		else:
			wp.y = world.get_track_surface_y(wp.x, wp.z) + 0.24
		world_pts.append(wp)

	for i in range(n):
		var p: Vector3 = world_pts[i]
		var prev_p: Vector3 = world_pts[maxi(0, i - 1)]
		var next_p: Vector3 = world_pts[mini(n - 1, i + 1)]
		var tangent: Vector3 = (next_p - prev_p) * 0.24
		if i == 0 or i == n - 1:
			tangent = Vector3.ZERO
		curve.add_point(p, -tangent, tangent)
	return curve

func _make_clearcoat_metal(col: Color, riveted: bool = false, metal_amt: float = 0.72, rough: float = 0.24) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.albedo_texture = _tex_rivet_alb if riveted else _tex_metal_alb
	m.normal_enabled = true
	m.normal_texture = _tex_rivet_nrm if riveted else _tex_metal_nrm
	m.normal_scale = 0.85 if riveted else 0.45
	m.roughness_texture = _tex_rivet_rgh if riveted else _tex_metal_rgh
	m.roughness = rough
	m.metallic = metal_amt
	m.clearcoat_enabled = true
	m.clearcoat = 0.94 if not riveted else 0.48
	m.clearcoat_roughness = 0.05 if not riveted else 0.20
	m.rim_enabled = true
	m.rim = 0.28
	m.rim_tint = 0.60
	m.uv1_triplanar = true
	m.uv1_scale = Vector3(1.15, 1.15, 1.15)
	return m

func _ensure_vehicle_node(v: Dictionary) -> Dictionary:
	var vid: String = v["id"]
	if _fleet_nodes.has(vid):
		return _fleet_nodes[vid]

	var spec: Dictionary = GameData.get_vehicle_spec(v["spec_id"])
	var root := Node3D.new()
	root.name = "Veh_%s" % vid
	add_child(root)

	var cars: Array[Node3D] = []
	var axles: Array[Node3D] = []
	var piston_rods: Array[Node3D] = []
	var fans: Array[Node3D] = []
	var strobes: Array[MeshInstance3D] = []
	var sparks: Array[MeshInstance3D] = []
	var firebox_light: OmniLight3D = null
	var head_spot_fwd: SpotLight3D = null
	var head_spot_rev: SpotLight3D = null

	var car_count: int = int(spec.get("cars", 1))
	var spec_id: String = String(v["spec_id"])
	var mode: String = String(v["mode"])
	var is_steam: bool = spec_id.contains("steam")
	var is_hsr: bool = spec_id.contains("hsr") or spec_id.contains("electric") or spec_id.contains("ev")

	# ===== Next-Gen Automotive Clearcoat, Anisotropic Chrome, Mirror & Interior PBR Materials =====
	var body_mat := _make_clearcoat_metal(spec["color"], is_steam or mode == "sea", 0.74 if not is_steam else 0.80, 0.14 if not is_steam else 0.28)
	var roof_mat := _make_clearcoat_metal(spec["color"].darkened(0.16), false, 0.68, 0.24)
	var accent_mat := _make_clearcoat_metal(spec["accent"], false, 0.62, 0.18)

	var dark_mat := StandardMaterial3D.new()
	dark_mat.albedo_texture = _tex_rivet_alb
	dark_mat.albedo_color = Color("#18202c")
	dark_mat.normal_enabled = true; dark_mat.normal_texture = _tex_rivet_nrm; dark_mat.normal_scale = 1.1
	dark_mat.roughness = 0.52; dark_mat.metallic = 0.66
	dark_mat.uv1_triplanar = true; dark_mat.uv1_scale = Vector3(1.5, 1.5, 1.5)

	# Anisotropic Brushed Stainless Chrome (for Pantographs, Piston Rods, Exhausts & Wheel Rims!)
	var chrome_mat := StandardMaterial3D.new()
	chrome_mat.albedo_color = Color("#eaf2fb")
	chrome_mat.roughness = 0.10; chrome_mat.metallic = 0.96
	chrome_mat.anisotropy_enabled = true; chrome_mat.anisotropy = 0.78
	chrome_mat.clearcoat_enabled = true; chrome_mat.clearcoat = 0.85; chrome_mat.clearcoat_roughness = 0.04

	# True Optical Mirror Glass Material (Side-View Mirrors, Hyperloop Mirror Hull & Reflections!)
	var mirror_mat := StandardMaterial3D.new()
	mirror_mat.albedo_color = Color("#f4f9ff")
	mirror_mat.roughness = 0.015; mirror_mat.metallic = 1.0
	mirror_mat.clearcoat_enabled = true; mirror_mat.clearcoat = 1.0; mirror_mat.clearcoat_roughness = 0.01

	# Anisotropic Polished Brass (Steam Boiler Bands, Domes & Orient Express Trim!)
	var brass_mat := StandardMaterial3D.new()
	brass_mat.albedo_color = Color("#e3b544")
	brass_mat.roughness = 0.16; brass_mat.metallic = 0.94
	brass_mat.anisotropy_enabled = true; brass_mat.anisotropy = 0.65
	brass_mat.clearcoat_enabled = true; brass_mat.clearcoat = 0.70; brass_mat.clearcoat_roughness = 0.08

	# Semi-Transparent Mirror-Gloss Tinted Windshield Glass (REVEALS 3D ILLUMINATED INTERIOR BEHIND IT!)
	var cab_glass := StandardMaterial3D.new()
	cab_glass.albedo_color = Color(0.08, 0.17, 0.26, 0.36)
	cab_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cab_glass.roughness = 0.02; cab_glass.metallic = 0.88
	cab_glass.clearcoat_enabled = true; cab_glass.clearcoat = 1.0; cab_glass.clearcoat_roughness = 0.02

	# Clear Glossy Outer Coach Window Pane (overlaying recessed 3D-textured lit interior seats!)
	var outer_win_glass := StandardMaterial3D.new()
	outer_win_glass.albedo_color = Color(0.75, 0.88, 0.98, 0.24)
	outer_win_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	outer_win_glass.roughness = 0.02; outer_win_glass.metallic = 0.90
	outer_win_glass.clearcoat_enabled = true; outer_win_glass.clearcoat = 1.0; outer_win_glass.clearcoat_roughness = 0.015

	# Lit Warm Passenger Coach Interior Backing (velvet seats + white headrests + warm LED cove!)
	var interior_mat := StandardMaterial3D.new()
	interior_mat.albedo_texture = _tex_interior
	interior_mat.emission_enabled = true
	interior_mat.emission_texture = _tex_interior
	interior_mat.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	interior_mat.emission = Color("#ffe7c2") if is_steam else Color("#e2f4ff")
	interior_mat.emission_energy_multiplier = 1.15
	interior_mat.roughness = 0.70

	# Glowing 3D Cockpit Console / Avionics Display Material (visible THROUGH transparent windshield!)
	var dash_glow_mat := StandardMaterial3D.new()
	dash_glow_mat.albedo_color = Color("#38bdf8")
	dash_glow_mat.emission_enabled = true; dash_glow_mat.emission = Color("#38bdf8"); dash_glow_mat.emission_energy_multiplier = 2.6

	var firebox_mat := StandardMaterial3D.new()
	firebox_mat.albedo_color = Color("#ff8a2b")
	firebox_mat.emission_enabled = true; firebox_mat.emission = Color("#ff5a00"); firebox_mat.emission_energy_multiplier = 4.2

	var lamp_mat := StandardMaterial3D.new()
	lamp_mat.albedo_color = Color("#fffbeb")
	lamp_mat.emission_enabled = true; lamp_mat.emission = Color("#fff3c4"); lamp_mat.emission_energy_multiplier = 4.5

	var tail_mat := StandardMaterial3D.new()
	tail_mat.albedo_color = Color("#ef4444")
	tail_mat.emission_enabled = true; tail_mat.emission = Color("#ef4444"); tail_mat.emission_energy_multiplier = 3.4

	var amber_mat := StandardMaterial3D.new()
	amber_mat.albedo_color = Color("#fbbf24")
	amber_mat.emission_enabled = true; amber_mat.emission = Color("#f59e0b"); amber_mat.emission_energy_multiplier = 3.2

	var nav_green_mat := StandardMaterial3D.new()
	nav_green_mat.albedo_color = Color("#22c55e")
	nav_green_mat.emission_enabled = true; nav_green_mat.emission = Color("#22c55e"); nav_green_mat.emission_energy_multiplier = 3.6

	var spark_mat := StandardMaterial3D.new()
	spark_mat.albedo_color = Color("#e0f2fe")
	spark_mat.emission_enabled = true; spark_mat.emission = Color("#38bdf8"); spark_mat.emission_energy_multiplier = 5.5

	var brake_caliper_mat := StandardMaterial3D.new()
	brake_caliper_mat.albedo_color = Color("#dc2626"); brake_caliper_mat.roughness = 0.25; brake_caliper_mat.metallic = 0.55

	var seat_mat := StandardMaterial3D.new()
	seat_mat.albedo_color = Color("#1e3a5f"); seat_mat.roughness = 0.85

	for c_idx in range(car_count):
		var car := Node3D.new()
		root.add_child(car)

		if mode == "rail":
			var is_loco: bool = (c_idx == 0)
			var is_tail: bool = (c_idx == car_count - 1)
			# Precision Bogie Frames, Coil Springs, Red Brake Calipers & Spinning Chrome Axles!
			_box(car, Vector3(0.54, 0.12, 1.46), Vector3(0.0, 0.11, 0.0), dark_mat)
			for wz in [-0.52, -0.34, 0.34, 0.52]:
				var axle_piv := Node3D.new(); axle_piv.position = Vector3(0.0, 0.10, wz); car.add_child(axle_piv)
				var axle := _cyl(axle_piv, 0.105, 0.105, 0.65, Vector3.ZERO, dark_mat, 14)
				axle.rotation.z = PI * 0.5
				var hub_cap := _cyl(axle_piv, 0.056, 0.056, 0.67, Vector3.ZERO, chrome_mat, 12)
				hub_cap.rotation.z = PI * 0.5
				_box(axle_piv, Vector3(0.68, 0.022, 0.11), Vector3.ZERO, dark_mat)
				axles.append(axle_piv)
			for bz in [-0.43, 0.43]:
				_box(car, Vector3(0.60, 0.07, 0.10), Vector3(0.0, 0.14, bz), brake_caliper_mat)
			# Articulated Dark Rubber Inter-Car Gangway Bellows with Ribbed Collars!
			if not is_tail:
				_box(car, Vector3(0.46, 0.44, 0.24), Vector3(0.0, 0.44, -0.82), dark_mat)
				_box(car, Vector3(0.48, 0.46, 0.04), Vector3(0.0, 0.44, -0.82), chrome_mat)

			if is_steam and is_loco:
				# High-Precision Riveted Pacific 4-6-2 Steam Locomotive + Visible Glowing Firebox Cab!
				var boiler := _cyl(car, 0.26, 0.27, 1.18, Vector3(0.0, 0.48, 0.22), body_mat, 20)
				boiler.rotation.x = PI * 0.5
				for bz in [-0.15, 0.22, 0.58]:
					var band := _cyl(car, 0.276, 0.276, 0.042, Vector3(0.0, 0.48, bz), brass_mat, 20)
					band.rotation.x = PI * 0.5
				_cyl(car, 0.095, 0.062, 0.36, Vector3(0.0, 0.80, 0.64), dark_mat, 14) # Flared Smokestack
				_cyl(car, 0.102, 0.102, 0.04, Vector3(0.0, 0.96, 0.64), brass_mat, 14) # Brass Crown Ring
				_cyl(car, 0.11, 0.12, 0.16, Vector3(0.0, 0.78, 0.22), brass_mat, 14) # Brass Steam Dome
				_cyl(car, 0.08, 0.09, 0.13, Vector3(0.0, 0.76, -0.05), brass_mat, 14) # Sand Dome
				# Side Steam Cylinders + ANIMATED Reciprocating Chrome Piston Connecting Rods!
				for sx in [-0.33, 0.33]:
					var sc := _cyl(car, 0.085, 0.085, 0.34, Vector3(sx, 0.22, 0.52), dark_mat, 12)
					sc.rotation.x = PI * 0.5
					var rod := _box(car, Vector3(0.032, 0.042, 0.90), Vector3(sx * 1.05, 0.16, 0.06), chrome_mat)
					piston_rods.append(rod)
				# Open-Window Engineer Cab with VISIBLE 3D Interior + Flickering Molten Firebox!
				_box(car, Vector3(0.64, 0.26, 0.56), Vector3(0.0, 0.32, -0.48), body_mat) # Lower cab walls
				for cx in [-0.30, 0.30]:
					for cz in [-0.74, -0.22]:
						_box(car, Vector3(0.05, 0.36, 0.05), Vector3(cx, 0.62, cz), body_mat) # Corner posts
				_box(car, Vector3(0.70, 0.06, 0.68), Vector3(0.0, 0.81, -0.48), accent_mat) # Cab Roof
				# Real 3D Glowing Molten Firebox & Brass Backhead INSIDE the cab!
				_box(car, Vector3(0.32, 0.22, 0.14), Vector3(0.0, 0.46, -0.26), firebox_mat)
				_cyl(car, 0.04, 0.04, 0.12, Vector3(-0.14, 0.56, -0.32), brass_mat, 10)
				_box(car, Vector3(0.14, 0.20, 0.14), Vector3(0.16, 0.44, -0.56), seat_mat) # Engineer seat
				firebox_light = OmniLight3D.new()
				firebox_light.position = Vector3(0.0, 0.52, -0.44)
				firebox_light.light_color = Color("#ff7b1c")
				firebox_light.light_energy = 2.6; firebox_light.omni_range = 3.2
				car.add_child(firebox_light)
				# Cowcatcher + Polished Brass Headlamp + REAL Volumetric SpotLight3D Beam!
				var plow := _prism(car, Vector3(0.56, 0.26, 0.32), Vector3(0.0, 0.20, 0.88), accent_mat)
				plow.rotation.x = PI * 0.5
				var hl_case := _cyl(car, 0.095, 0.095, 0.10, Vector3(0.0, 0.58, 0.81), brass_mat, 12)
				hl_case.rotation.x = PI * 0.5
				var hl_lens := _cyl(car, 0.075, 0.075, 0.04, Vector3(0.0, 0.58, 0.86), lamp_mat, 12)
				hl_lens.rotation.x = PI * 0.5
				head_spot_fwd = _make_headlight_spot(car, Vector3(0.0, 0.56, 0.92), false, Color("#ffefc2"))
				_attach_steam_plume(car, Vector3(0.0, 0.98, 0.64))

			elif is_steam and c_idx == 1:
				# Riveted Coal Tender with Brass Trim + Rear Steel Ladder
				_box(car, Vector3(0.58, 0.44, 1.28), Vector3(0.0, 0.40, 0.0), body_mat)
				_box(car, Vector3(0.60, 0.06, 1.30), Vector3(0.0, 0.44, 0.0), brass_mat)
				_box(car, Vector3(0.46, 0.18, 0.94), Vector3(0.0, 0.64, 0.0), dark_mat)
				_box(car, Vector3(0.14, 0.46, 0.04), Vector3(0.16, 0.42, -0.66), chrome_mat)

			elif is_hsr:
				# Next-Gen Shinkansen N700 / TGV Bullet Express: Mirror Clearcoat, 3D Visible Interiors & Volumetric Beams!
				var h: float = 0.46
				_box(car, Vector3(0.62, h, 1.48), Vector3(0.0, 0.20 + h * 0.5, 0.0), body_mat)
				var r_crown := _cyl(car, 0.29, 0.29, 1.48, Vector3(0.0, 0.64, 0.0), roof_mat, 16)
				r_crown.rotation.x = PI * 0.5; r_crown.scale = Vector3(1.06, 1.0, 0.42)
				# Rooftop Aerodynamic HVAC Pod & High-Voltage Cable Busbar
				_box(car, Vector3(0.32, 0.08, 0.62), Vector3(0.0, 0.77, 0.0), roof_mat)
				_box(car, Vector3(0.04, 0.03, 1.46), Vector3(-0.20, 0.75, 0.0), chrome_mat)
				# Mirror-Gloss Dual Livery Stripes + Flush Door Frames + Chrome Grab Rails
				_box(car, Vector3(0.635, 0.09, 1.50), Vector3(0.0, 0.35, 0.0), accent_mat)
				_box(car, Vector3(0.632, 0.028, 1.50), Vector3(0.0, 0.42, 0.0), chrome_mat)
				for dx in [-0.315, 0.315]:
					_box(car, Vector3(0.015, 0.38, 0.16), Vector3(dx, 0.41, 0.62), dark_mat)
					_box(car, Vector3(0.022, 0.14, 0.018), Vector3(dx, 0.42, 0.53), chrome_mat)
				# 5 Individual Framed RECESSED Windows with Lit 3D-Textured Passenger Seats BEHIND Glossy Glass!
				for wi in range(5):
					var wz: float = -0.52 + float(wi) * 0.26
					_box(car, Vector3(0.630, 0.148, 0.185), Vector3(0.0, 0.53, wz), dark_mat) # Mullion frame
					_box(car, Vector3(0.636, 0.114, 0.148), Vector3(0.0, 0.53, wz), interior_mat) # Warm lit passenger cabin!
					_box(car, Vector3(0.644, 0.122, 0.156), Vector3(0.0, 0.53, wz), outer_win_glass) # Mirror-gloss outer glass!

				if is_loco:
					# Streamlined Multi-Stage Clearcoat Bullet Nose + TRANSPARENT Windshield showing 3D Cab Console INSIDE!
					var n1 := _cyl(car, 0.24, 0.31, 0.52, Vector3(0.0, 0.42, 0.96), body_mat, 16)
					n1.rotation.x = PI * 0.5; n1.scale = Vector3(1.0, 1.0, 0.82)
					var n2 := _cyl(car, 0.07, 0.24, 0.46, Vector3(0.0, 0.35, 1.38), body_mat, 16)
					n2.rotation.x = PI * 0.5; n2.scale = Vector3(0.95, 1.0, 0.68)
					# 3D Illuminated Cockpit Desk & Engineer Seat INSIDE the Nose!
					_box(car, Vector3(0.36, 0.09, 0.14), Vector3(0.0, 0.52, 0.90), dash_glow_mat)
					_box(car, Vector3(0.14, 0.18, 0.12), Vector3(0.0, 0.54, 0.76), seat_mat)
					# Mirror-Gloss Semi-Transparent Wrap Windshield Over the 3D Interior!
					var ck := _box(car, Vector3(0.47, 0.15, 0.36), Vector3(0.0, 0.56, 0.88), cab_glass)
					ck.rotation.x = 0.26
					# Aerodynamic Chrome Exterior Rear-View Mirrors on Left & Right Cab Cheeks!
					for mx in [-0.35, 0.35]:
						_box(car, Vector3(0.08, 0.025, 0.03), Vector3(mx * 0.94, 0.52, 0.82), dark_mat)
						_box(car, Vector3(0.035, 0.09, 0.06), Vector3(mx, 0.52, 0.84), body_mat)
						_box(car, Vector3(0.038, 0.075, 0.014), Vector3(mx, 0.52, 0.808), mirror_mat) # True optical mirror face!
					# Twin High-Intensity LED Headlights + Volumetric SpotLight3D Beam!
					_box(car, Vector3(0.12, 0.06, 0.06), Vector3(-0.18, 0.33, 1.48), lamp_mat)
					_box(car, Vector3(0.12, 0.06, 0.06), Vector3(0.18, 0.33, 1.48), lamp_mat)
					_box(car, Vector3(0.16, 0.035, 0.03), Vector3(0.0, 0.65, 0.78), amber_mat) # LED route matrix
					head_spot_fwd = _make_headlight_spot(car, Vector3(0.0, 0.42, 1.54), false, Color("#e8f6ff"))

				if c_idx == 1 or c_idx == 3:
					# Diamond Scissor Anisotropic Chrome Pantograph + Live 25kV Electric Contact Spark!
					_box(car, Vector3(0.32, 0.06, 0.24), Vector3(0.0, 0.78, 0.0), dark_mat)
					var arm1 := _box(car, Vector3(0.038, 0.72, 0.038), Vector3(0.0, 1.12, -0.14), chrome_mat)
					arm1.rotation.x = 0.42
					var arm2 := _box(car, Vector3(0.038, 0.72, 0.038), Vector3(0.0, 1.68, -0.14), chrome_mat)
					arm2.rotation.x = -0.42
					_box(car, Vector3(0.48, 0.035, 0.06), Vector3(0.0, 2.00, 0.0), chrome_mat)
					var spk := _box(car, Vector3(0.11, 0.11, 0.11), Vector3(0.0, 2.03, 0.0), spark_mat)
					spk.visible = false
					sparks.append(spk)

				if is_tail:
					var t1 := _cyl(car, 0.31, 0.24, 0.50, Vector3(0.0, 0.42, -0.96), body_mat, 16)
					t1.rotation.x = PI * 0.5; t1.scale = Vector3(1.0, 1.0, 0.82)
					var t2 := _cyl(car, 0.24, 0.07, 0.42, Vector3(0.0, 0.35, -1.36), body_mat, 16)
					t2.rotation.x = PI * 0.5; t2.scale = Vector3(0.95, 1.0, 0.68)
					var ck_t := _box(car, Vector3(0.45, 0.14, 0.34), Vector3(0.0, 0.56, -0.88), cab_glass)
					ck_t.rotation.x = -0.26
					_box(car, Vector3(0.12, 0.06, 0.06), Vector3(-0.18, 0.33, -1.46), tail_mat)
					_box(car, Vector3(0.12, 0.06, 0.06), Vector3(0.18, 0.33, -1.46), tail_mat)
					head_spot_rev = _make_headlight_spot(car, Vector3(0.0, 0.42, -1.52), true, Color("#e8f6ff"))

			else:
				# Classic Luxury European Parlor Coaches / Heavy Freight Diesel Locomotive
				var h: float = 0.52 if is_loco else 0.46
				_box(car, Vector3(0.62, h, 1.48), Vector3(0.0, 0.20 + h * 0.5, 0.0), body_mat if is_loco else accent_mat)
				_box(car, Vector3(0.64, 0.08, 1.50), Vector3(0.0, 0.38, 0.0), brass_mat if is_steam else (accent_mat if is_loco else body_mat))
				var cl_roof := _cyl(car, 0.28, 0.28, 1.48, Vector3(0.0, 0.68 if is_loco else 0.64, 0.0), dark_mat, 14)
				cl_roof.rotation.x = PI * 0.5; cl_roof.scale = Vector3(1.08, 1.0, 0.35)
				for wi in range(5):
					var wz: float = -0.50 + float(wi) * 0.25
					_box(car, Vector3(0.632, 0.15, 0.18), Vector3(0.0, 0.53, wz), dark_mat)
					_box(car, Vector3(0.638, 0.12, 0.15), Vector3(0.0, 0.53, wz), interior_mat)
					_box(car, Vector3(0.644, 0.128, 0.158), Vector3(0.0, 0.53, wz), outer_win_glass)
				if is_loco:
					_box(car, Vector3(0.54, 0.34, 0.42), Vector3(0.0, 0.44, 0.82), body_mat)
					_box(car, Vector3(0.46, 0.14, 0.12), Vector3(0.0, 0.62, 0.62), cab_glass)
					_box(car, Vector3(0.13, 0.09, 0.06), Vector3(-0.18, 0.40, 1.04), lamp_mat)
					_box(car, Vector3(0.13, 0.09, 0.06), Vector3(0.18, 0.40, 1.04), lamp_mat)
					var beacon := _cyl(car, 0.055, 0.055, 0.08, Vector3(0.0, 0.82, 0.50), amber_mat, 10)
					strobes.append(beacon)
					head_spot_fwd = _make_headlight_spot(car, Vector3(0.0, 0.44, 1.10), false, Color("#fff3d4"))
				if is_tail:
					_box(car, Vector3(0.11, 0.07, 0.06), Vector3(-0.18, 0.34, -0.76), tail_mat)
					_box(car, Vector3(0.11, 0.07, 0.06), Vector3(0.18, 0.34, -0.76), tail_mat)

		elif mode == "hyperloop":
			# Mirror-Chrome Aerospace Maglev Capsule + Panoramic Smoked Canopy revealing Interior Pods!
			var cap := _cyl(car, 0.30, 0.30, 1.44, Vector3(0.0, 0.36, 0.0), mirror_mat, 20)
			cap.rotation.x = PI * 0.5
			_box(car, Vector3(0.54, 0.08, 1.38), Vector3(0.0, 0.12, 0.0), dash_glow_mat) # Maglev glow rail
			_box(car, Vector3(0.46, 0.14, 1.02), Vector3(0.0, 0.44, 0.0), interior_mat) # Illuminated pod cabin
			_box(car, Vector3(0.58, 0.12, 1.12), Vector3(0.0, 0.46, 0.0), cab_glass)
			if c_idx == 0:
				head_spot_fwd = _make_headlight_spot(car, Vector3(0.0, 0.38, 0.80), false, Color("#bae6fd"))

		elif mode == "road":
			# Glossy Clearcoat Articulated Highway Semi-Truck + Chrome Side Mirrors + Exhaust Stacks + Lights!
			if c_idx == 0:
				_box(car, Vector3(0.54, 0.44, 0.78), Vector3(0.0, 0.36, 0.0), body_mat)
				_box(car, Vector3(0.48, 0.25, 0.36), Vector3(0.0, 0.28, 0.50), body_mat)
				_box(car, Vector3(0.36, 0.20, 0.04), Vector3(0.0, 0.28, 0.69), chrome_mat) # Chrome radiator grille
				_box(car, Vector3(0.44, 0.08, 0.08), Vector3(0.0, 0.40, 0.30), dash_glow_mat) # Lit interior dash
				_box(car, Vector3(0.50, 0.17, 0.07), Vector3(0.0, 0.46, 0.38), cab_glass) # Reflective windshield
				# Twin Chrome Exterior Side-View Mirrors & Vertical Chrome Exhaust Stacks!
				for mx in [-0.32, 0.32]:
					_box(car, Vector3(0.07, 0.02, 0.02), Vector3(mx * 0.90, 0.46, 0.30), chrome_mat)
					_box(car, Vector3(0.025, 0.13, 0.05), Vector3(mx, 0.46, 0.31), chrome_mat)
					_box(car, Vector3(0.028, 0.11, 0.015), Vector3(mx, 0.46, 0.28), mirror_mat)
					_cyl(car, 0.026, 0.026, 0.54, Vector3(mx * 0.88, 0.58, -0.34), chrome_mat, 10)
				# Roof Clearance Amber Marker Lights + Volumetric Headlight SpotLight3D
				var marker := _box(car, Vector3(0.34, 0.04, 0.05), Vector3(0.0, 0.61, 0.30), amber_mat)
				strobes.append(marker)
				_box(car, Vector3(0.11, 0.08, 0.05), Vector3(-0.17, 0.24, 0.69), lamp_mat)
				_box(car, Vector3(0.11, 0.08, 0.05), Vector3(0.17, 0.24, 0.69), lamp_mat)
				head_spot_fwd = _make_headlight_spot(car, Vector3(0.0, 0.30, 0.74), false, Color("#fff8e0"))
				for wz in [-0.24, 0.44]:
					var t_ax := Node3D.new(); t_ax.position = Vector3(0.0, 0.12, wz); car.add_child(t_ax)
					var w_l := _cyl(t_ax, 0.12, 0.12, 0.58, Vector3.ZERO, dark_mat, 14); w_l.rotation.z = PI * 0.5
					var hub := _cyl(t_ax, 0.06, 0.06, 0.60, Vector3.ZERO, chrome_mat, 10); hub.rotation.z = PI * 0.5
					axles.append(t_ax)
			else:
				var tr_mat := StandardMaterial3D.new()
				tr_mat.albedo_texture = _tex_corrug_alb; tr_mat.albedo_color = spec["accent"].lightened(0.18)
				tr_mat.normal_enabled = true; tr_mat.normal_texture = _tex_corrug_nrm; tr_mat.normal_scale = 1.4
				tr_mat.roughness = 0.44; tr_mat.metallic = 0.48; tr_mat.clearcoat_enabled = true; tr_mat.clearcoat = 0.55
				_box(car, Vector3(0.56, 0.58, 1.40), Vector3(0.0, 0.44, 0.0), tr_mat)
				_box(car, Vector3(0.58, 0.08, 1.42), Vector3(0.0, 0.44, 0.0), body_mat)
				_box(car, Vector3(0.12, 0.06, 0.04), Vector3(-0.20, 0.22, -0.71), tail_mat)
				_box(car, Vector3(0.12, 0.06, 0.04), Vector3(0.20, 0.22, -0.71), tail_mat)

		elif mode == "sea":
			# Riveted Steel Ocean Container Ship + Illuminated Glass Bridge Wheelhouse + Rotating Radar + Nav Lights!
			var hull_red := _make_clearcoat_metal(Color("#991b1b"), true, 0.55, 0.42)
			_box(car, Vector3(1.18, 0.20, 2.85), Vector3(0.0, 0.10, 0.0), hull_red)
			_box(car, Vector3(1.16, 0.28, 2.80), Vector3(0.0, 0.32, 0.0), body_mat)
			var bow := _prism(car, Vector3(1.14, 0.78, 0.46), Vector3(0.0, 0.26, 1.72), body_mat)
			bow.rotation.x = PI * 0.5
			_box(car, Vector3(0.86, 0.74, 0.58), Vector3(0.0, 0.80, -0.92), accent_mat)
			# Illuminated Wheelhouse Interior + Reflective Wrap Glass + Port/Starboard Nav Lights + Rotating Radar!
			_box(car, Vector3(0.76, 0.12, 0.30), Vector3(0.0, 1.02, -0.80), interior_mat)
			_box(car, Vector3(0.92, 0.15, 0.44), Vector3(0.0, 1.02, -0.76), cab_glass)
			_box(car, Vector3(0.09, 0.09, 0.09), Vector3(-0.56, 1.06, -0.76), tail_mat) # Port Red
			_box(car, Vector3(0.09, 0.09, 0.09), Vector3(0.56, 1.06, -0.76), nav_green_mat) # Starboard Green
			var rad := Node3D.new(); rad.position = Vector3(0.0, 1.32, -0.92); car.add_child(rad)
			_cyl(rad, 0.03, 0.04, 0.28, Vector3(0.0, -0.10, 0.0), chrome_mat, 8)
			_box(rad, Vector3(0.46, 0.05, 0.05), Vector3(0.0, 0.06, 0.0), chrome_mat)
			fans.append(rad)
			var cols: Array[Color] = [Color("#b91c1c"), Color("#0369a1"), Color("#d97706"), Color("#047857")]
			for ci in range(4):
				var cm := StandardMaterial3D.new()
				cm.albedo_texture = _tex_corrug_alb; cm.albedo_color = cols[ci]
				cm.normal_enabled = true; cm.normal_texture = _tex_corrug_nrm; cm.normal_scale = 1.4
				cm.roughness = 0.52; cm.metallic = 0.42
				_box(car, Vector3(0.42, 0.34, 0.84), Vector3(-0.24 + float(ci % 2) * 0.48, 0.62 + float(ci / 2) * 0.35, 0.35), cm)

		elif mode == "air":
			# Glossy Mirror-Clearcoat Wide-Body Jetliner + Spinning Turbofans + Illuminated Cockpit + Wingtip Nav Strobes!
			var fuse := _cyl(car, 0.22, 0.22, 2.52, Vector3(0.0, 0.26, 0.0), body_mat, 20)
			fuse.rotation.x = PI * 0.5
			var nose := _cyl(car, 0.05, 0.22, 0.46, Vector3(0.0, 0.24, 1.48), body_mat, 18)
			nose.rotation.x = PI * 0.5
			# Illuminated Flight Deck Avionics behind Reflective Cockpit Glass!
			_box(car, Vector3(0.24, 0.08, 0.14), Vector3(0.0, 0.32, 1.24), dash_glow_mat)
			_box(car, Vector3(0.32, 0.10, 0.24), Vector3(0.0, 0.34, 1.28), cab_glass)
			_box(car, Vector3(0.46, 0.07, 1.68), Vector3(0.0, 0.31, -0.05), interior_mat) # Cabin window strip
			# Swept Wings + Upturned Blended Winglets + Tail Fin
			_box(car, Vector3(2.74, 0.07, 0.66), Vector3(0.0, 0.22, 0.14), accent_mat)
			for wx in [-1.37, 1.37]:
				var wl := _box(car, Vector3(0.06, 0.28, 0.30), Vector3(wx, 0.34, 0.08), accent_mat)
				wl.rotation.z = -0.25 if wx < 0.0 else 0.25
			_box(car, Vector3(0.08, 0.76, 0.54), Vector3(0.0, 0.64, -1.00), accent_mat)
			_box(car, Vector3(0.94, 0.06, 0.32), Vector3(0.0, 0.30, -1.00), accent_mat)
			# Twin High-Bypass Turbofan Nacelles with Chrome Inlet Rings & SPINNING Turbine Blades!
			for ex in [-0.68, 0.68]:
				var eng := _cyl(car, 0.11, 0.10, 0.46, Vector3(ex, 0.12, 0.24), dark_mat, 14)
				eng.rotation.x = PI * 0.5
				var lip := _cyl(car, 0.114, 0.114, 0.06, Vector3(ex, 0.12, 0.46), chrome_mat, 14)
				lip.rotation.x = PI * 0.5
				var fan := Node3D.new(); fan.position = Vector3(ex, 0.12, 0.44); car.add_child(fan)
				_box(fan, Vector3(0.18, 0.025, 0.02), Vector3.ZERO, chrome_mat)
				_box(fan, Vector3(0.025, 0.18, 0.02), Vector3.ZERO, chrome_mat)
				fans.append(fan)
			# Aviation Red Port / Green Starboard Wingtip Lights + Flashing White Tail Strobe!
			_box(car, Vector3(0.11, 0.11, 0.11), Vector3(-1.38, 0.22, 0.14), tail_mat)
			_box(car, Vector3(0.11, 0.11, 0.11), Vector3(1.38, 0.22, 0.14), nav_green_mat)
			var tail_stb := _box(car, Vector3(0.10, 0.10, 0.10), Vector3(0.0, 1.04, -1.16), lamp_mat)
			strobes.append(tail_stb)

		# 바퀴까지 한 덩어리로 합친다. 멀리서 보이지 않는 회전보다 그리기 명령을 줄이는 쪽이 낫다.
		axles.clear()
		MeshBaker.bake(car, piston_rods + fans + strobes + sparks, 0.0)
		car.scale = Vector3.ONE * CAR_SCALE
		cars.append(car)

	var entry: Dictionary = {
		"root": root,
		"cars": cars,
		"axles": axles,
		"piston_rods": piston_rods,
		"fans": fans,
		"strobes": strobes,
		"sparks": sparks,
		"firebox_light": firebox_light,
		"head_spot_fwd": head_spot_fwd,
		"head_spot_rev": head_spot_rev,
		"s_smooth": 0.0,
		"wheel_phase": 0.0,
		"spec": spec,
		"initialized": false
	}
	_fleet_nodes[vid] = entry
	return entry

func _make_headlight_spot(parent: Node3D, pos: Vector3, is_reverse: bool, col: Color) -> SpotLight3D:
	var sp := SpotLight3D.new()
	sp.position = pos
	# Local +Z is forward on our vehicle car meshes, while Godot SpotLight3D points along -Z!
	sp.rotation_degrees = Vector3(-10.0, 0.0 if is_reverse else 180.0, 0.0)
	sp.light_color = col
	sp.light_energy = 1.6
	sp.light_volumetric_fog_energy = 3.4
	sp.spot_range = 24.0
	sp.spot_angle = 28.0
	sp.spot_attenuation = 1.15
	sp.shadow_enabled = false
	parent.add_child(sp)
	return sp

func _box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = size
	mi.mesh = bm; mi.position = pos; mi.material_override = mat; parent.add_child(mi); return mi

func _prism(parent: Node3D, size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); var pm := PrismMesh.new(); pm.size = size
	mi.mesh = pm; mi.position = pos; mi.material_override = mat; parent.add_child(mi); return mi

func _cyl(parent: Node3D, r_top: float, r_bot: float, h: float, pos: Vector3, mat: Material, segs: int = 12) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); var cm := CylinderMesh.new()
	cm.top_radius = r_top; cm.bottom_radius = r_bot; cm.height = h; cm.radial_segments = segs
	mi.mesh = cm; mi.position = pos; mi.material_override = mat; parent.add_child(mi); return mi

func _attach_steam_plume(parent: Node3D, pos: Vector3) -> void:
	var p := GPUParticles3D.new()
	p.position = pos; p.amount = 26; p.lifetime = 1.85
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0.0, 1.0, -0.45); pm.spread = 18.0
	pm.initial_velocity_min = 0.85; pm.initial_velocity_max = 1.50
	pm.gravity = Vector3(0.0, 0.35, 0.0); pm.scale_min = 0.35; pm.scale_max = 1.05
	var grad := Gradient.new()
	grad.set_color(0, Color(1.0, 1.0, 1.0, 0.0))
	grad.add_point(0.18, Color(0.96, 0.97, 1.0, 0.52))
	grad.add_point(0.65, Color(0.90, 0.92, 0.96, 0.24))
	grad.set_color(1, Color(0.88, 0.90, 0.94, 0.0))
	var gtex := GradientTexture1D.new(); gtex.gradient = grad
	pm.color_ramp = gtex
	p.process_material = pm
	var qm := QuadMesh.new(); qm.size = Vector2(0.72, 0.72)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = _tex_smoke
	mat.albedo_color = Color(0.97, 0.98, 1.0, 0.88)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	qm.material = mat; p.draw_pass_1 = qm; parent.add_child(p)

func _process(delta: float) -> void:
	if engine == null or world == null or engine.state.is_empty():
		return
	_anim_time += delta
	if _route_curves.size() != engine.state["routes"].size() or _last_infra_ver != engine.infra_version:
		_rebuild_curves()

	var night_f: float = world._night_factor
	var alive_ids: Dictionary = {}
	var lamps: int = 0
	for v in engine.state["vehicles"]:
		var vid: String = v["id"]
		alive_ids[vid] = true
		var route: Dictionary = engine._find_route(v["route_id"])
		if route.is_empty() or not _route_curves.has(route["id"]):
			continue
		var curve: Curve3D = _route_curves[route["id"]]
		var total_len: float = curve.get_baked_length()
		if total_len < 0.2:
			continue

		var entry: Dictionary = _ensure_vehicle_node(v)
		if is_instance_valid(entry["root"]):
			entry["root"].visible = vid != hidden_vehicle
		var pts: Array = route["path"]
		var max_idx: int = maxi(1, pts.size() - 1)
		var idx: int = int(v["path_index"])
		var dir: int = int(v["direction"])
		var next_idx: int = clampi(idx + dir, 0, max_idx)
		var p_a: Vector2 = pts[clampi(idx, 0, max_idx)]
		var p_b: Vector2 = pts[next_idx]
		var seg_d: float = maxf(0.001, p_a.distance_to(p_b))
		var cur_d: float = p_a.distance_to(Vector2(float(v["x"]), float(v["y"])))
		var frac_seg: float = clampf(cur_d / seg_d, 0.0, 1.0)
		var f_idx: float = float(idx) + float(next_idx - idx) * frac_seg
		var target_s: float = clampf((f_idx / float(max_idx)) * total_len, 0.0, total_len)

		var prev_s: float = float(entry["s_smooth"])
		if not entry["initialized"]:
			entry["s_smooth"] = target_s
			entry["initialized"] = true
		else:
			entry["s_smooth"] = lerpf(prev_s, target_s, clampf(delta * 10.0, 0.0, 1.0))

		var s_lead: float = float(entry["s_smooth"])
		var moved: float = absf(s_lead - prev_s)
		entry["wheel_phase"] = float(entry["wheel_phase"]) + moved * 7.5
		var wphase: float = float(entry["wheel_phase"])

		var cars: Array = entry["cars"]
		var spacing: float = (1.68 if (v["mode"] == "rail" or v["mode"] == "hyperloop") else 1.28) * CAR_SCALE
		var sep_scale: float = float(max_idx) / total_len

		for ci in range(cars.size()):
			var car: Node3D = cars[ci]
			var s_car: float = clampf(s_lead - float(ci) * spacing * float(dir), 0.05, total_len - 0.05)
			var pos: Vector3 = curve.sample_baked(s_car)
			var ahead_s: float = clampf(s_car + 0.45 * float(dir), 0.0, total_len)
			var behind_s: float = clampf(s_car - 0.45 * float(dir), 0.0, total_len)
			var fwd: Vector3 = (curve.sample_baked(ahead_s) - curve.sample_baked(behind_s)).normalized()
			if fwd.length_squared() < 0.001:
				fwd = Vector3.FORWARD
			var side: Vector3 = fwd.cross(Vector3.UP).normalized() * world.track_sep(route, s_car * sep_scale)
			pos += side
			if ci == 0:
				entry["side"] = side
			if v["mode"] == "sea":
				pos.y += sin(_anim_time * 2.5 + float(ci)) * 0.06
			car.position = pos
			var target_look: Vector3 = pos - fwd
			if pos.distance_squared_to(target_look) > 0.0001:
				car.look_at(target_look, Vector3.UP)

		# ===== Animate Working Mechanical Parts & Dynamic Vehicle Lights! =====
		for ax in entry["axles"]:
			if is_instance_valid(ax):
				ax.rotation.x = wphase
		for pi in range((entry["piston_rods"] as Array).size()):
			var rod: Node3D = entry["piston_rods"][pi]
			if is_instance_valid(rod):
				var ph: float = wphase + (PI * 0.5 if pi % 2 == 1 else 0.0)
				rod.position.y = 0.16 + sin(ph) * 0.045
				rod.position.z = 0.06 + cos(ph) * 0.065
		for fn in entry["fans"]:
			if is_instance_valid(fn):
				if v["mode"] == "sea": fn.rotate_y(delta * 2.6)
				else: fn.rotate_z(delta * 24.0)
		var strobe_on: bool = fmod(_anim_time * 2.4 + float(hash(vid) % 7) * 0.2, 1.0) < 0.25
		for sb in entry["strobes"]:
			if is_instance_valid(sb):
				sb.visible = strobe_on
		var spark_on: bool = moved > 0.02 and fmod(_anim_time * 7.3 + float(hash(vid) % 11) * 0.3, 1.0) < 0.08
		for spk in entry["sparks"]:
			if is_instance_valid(spk):
				spk.visible = spark_on
		if is_instance_valid(entry["firebox_light"]):
			var fl: OmniLight3D = entry["firebox_light"]
			fl.visible = night_f > 0.25
			fl.light_energy = 2.2 + sin(_anim_time * 17.0) * 0.65 + cos(_anim_time * 29.0) * 0.40
		# Direction-aware Volumetric Headlight Beams (bright at Sunset & Night!)
		var beam_energy: float = lerpf(1.2, 6.2, night_f)
		if is_instance_valid(entry["head_spot_fwd"]):
			var sf: SpotLight3D = entry["head_spot_fwd"]
			sf.visible = night_f > 0.25 and lamps < MAX_HEADLIGHTS
			lamps += 1
			sf.light_energy = beam_energy
		if is_instance_valid(entry["head_spot_rev"]):
			var sr: SpotLight3D = entry["head_spot_rev"]
			sr.visible = false
			sr.light_energy = beam_energy

	for vid in _fleet_nodes.keys():
		if not alive_ids.has(vid):
			if is_instance_valid(_fleet_nodes[vid]["root"]):
				_fleet_nodes[vid]["root"].queue_free()
			_fleet_nodes.erase(vid)

func get_route_curve(route_id: String) -> Curve3D:
	if _route_curves.has(route_id):
		return _route_curves[route_id]
	var r: Dictionary = engine._find_route(route_id)
	if not r.is_empty():
		var c: Curve3D = _build_route_curve(r)
		_route_curves[route_id] = c
		return c
	return Curve3D.new()


# 이 차량 맨 앞이 노선 곡선 위 어디에 있는지(운전 화면용)
func curve_position(vehicle_id: String) -> float:
	return float(_fleet_nodes[vehicle_id]["s_smooth"]) if _fleet_nodes.has(vehicle_id) else 0.0


# 이 차량이 선로 중심에서 비켜 달리는 만큼(복선·역)
func side_offset(vehicle_id: String) -> Vector3:
	return _fleet_nodes[vehicle_id].get("side", Vector3.ZERO) if _fleet_nodes.has(vehicle_id) else Vector3.ZERO
