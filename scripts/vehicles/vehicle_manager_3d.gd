class_name VehicleManager3D
extends Node3D

var engine: TycoonEngine
var world: WorldBuilder3D

var _route_curves: Dictionary = {}
var _fleet_nodes: Dictionary = {}
var _last_infra_ver: int = -1

func bind(eng: TycoonEngine, wb: WorldBuilder3D) -> void:
	engine = eng
	world = wb
	engine.world_rebuilt.connect(_on_world_reset)
	engine.infra_changed.connect(_rebuild_curves)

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
			wp.y = world.get_track_surface_y(wp.x, wp.z) + 0.16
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

func _ensure_vehicle_node(v: Dictionary) -> Dictionary:
	var vid: String = v["id"]
	if _fleet_nodes.has(vid):
		return _fleet_nodes[vid]

	var spec: Dictionary = GameData.get_vehicle_spec(v["spec_id"])
	var root := Node3D.new()
	root.name = "Veh_%s" % vid
	add_child(root)

	var cars: Array[Node3D] = []
	var car_count: int = int(spec.get("cars", 1))
	var spec_id: String = String(v["spec_id"])
	var is_steam: bool = spec_id.contains("steam")
	var is_hsr: bool = spec_id.contains("hsr") or spec_id.contains("electric") or spec_id.contains("ev")

	var body_mat := StandardMaterial3D.new()
	body_mat.albedo_color = spec["color"]; body_mat.roughness = 0.24; body_mat.metallic = 0.62

	var accent_mat := StandardMaterial3D.new()
	accent_mat.albedo_color = spec["accent"]; accent_mat.roughness = 0.32; accent_mat.metallic = 0.42

	var dark_mat := StandardMaterial3D.new()
	dark_mat.albedo_color = Color("#18202c"); dark_mat.roughness = 0.65; dark_mat.metallic = 0.58

	var brass_mat := StandardMaterial3D.new()
	brass_mat.albedo_color = Color("#d4a438"); brass_mat.roughness = 0.25; brass_mat.metallic = 0.90

	var glass_win := StandardMaterial3D.new()
	glass_win.albedo_color = Color("#bae6fd")
	glass_win.emission_enabled = true; glass_win.emission = Color("#fde68a" if is_steam else "#7dd3fc")
	glass_win.emission_energy_multiplier = 1.45
	glass_win.roughness = 0.12; glass_win.metallic = 0.72

	var lamp_mat := StandardMaterial3D.new()
	lamp_mat.albedo_color = Color("#fef9c3")
	lamp_mat.emission_enabled = true; lamp_mat.emission = Color("#fde047"); lamp_mat.emission_energy_multiplier = 3.4

	var tail_mat := StandardMaterial3D.new()
	tail_mat.albedo_color = Color("#ef4444")
	tail_mat.emission_enabled = true; tail_mat.emission = Color("#ef4444"); tail_mat.emission_energy_multiplier = 2.6

	var mode: String = String(v["mode"])
	for c_idx in range(car_count):
		var car := Node3D.new()
		root.add_child(car)

		if mode == "rail":
			var is_loco: bool = (c_idx == 0)
			var is_tail: bool = (c_idx == car_count - 1)
			# Wheel bogies (front + rear)
			_box(car, Vector3(0.56, 0.14, 1.42), Vector3(0.0, 0.12, 0.0), dark_mat)
			for wz in [-0.46, 0.46]:
				var axle := _cyl(car, 0.11, 0.11, 0.64, Vector3(0.0, 0.11, wz), dark_mat, 10)
				axle.rotation.z = PI * 0.5

			if is_steam and is_loco:
				# Bespoke Pacific 4-6-2 Steam Locomotive (Cylindrical Boiler + Smokestack + Brass Dome + Cab + Cowcatcher!)
				var boiler := _cyl(car, 0.27, 0.27, 1.12, Vector3(0.0, 0.48, 0.22), body_mat, 14)
				boiler.rotation.x = PI * 0.5
				_cyl(car, 0.08, 0.06, 0.34, Vector3(0.0, 0.80, 0.62), dark_mat, 10) # Smokestack
				_cyl(car, 0.11, 0.13, 0.16, Vector3(0.0, 0.78, 0.18), brass_mat, 10) # Brass Steam Dome
				_box(car, Vector3(0.64, 0.58, 0.56), Vector3(0.0, 0.48, -0.48), body_mat) # Engineer Cab
				_box(car, Vector3(0.68, 0.07, 0.62), Vector3(0.0, 0.79, -0.48), accent_mat) # Cab Roof
				_box(car, Vector3(0.66, 0.18, 0.28), Vector3(0.0, 0.54, -0.48), glass_win) # Warm Cab Window
				# Cowcatcher Front Plow & Brass Headlamp
				var plow := _prism(car, Vector3(0.56, 0.26, 0.32), Vector3(0.0, 0.22, 0.86), accent_mat)
				plow.rotation.x = PI * 0.5
				_cyl(car, 0.09, 0.09, 0.08, Vector3(0.0, 0.58, 0.80), lamp_mat, 8)
				_attach_steam_plume(car, Vector3(0.0, 0.98, 0.62))
			elif is_steam and c_idx == 1:
				# Coal Tender Car
				_box(car, Vector3(0.58, 0.42, 1.24), Vector3(0.0, 0.39, 0.0), body_mat)
				_box(car, Vector3(0.46, 0.18, 0.92), Vector3(0.0, 0.62, 0.0), dark_mat)
			elif is_hsr:
				# Sleek Shinkansen / TGV Articulated Bullet Express!
				var h: float = 0.48
				_box(car, Vector3(0.62, h, 1.48), Vector3(0.0, 0.20 + h * 0.5, 0.0), body_mat)
				_box(car, Vector3(0.64, 0.11, 1.50), Vector3(0.0, 0.38, 0.0), accent_mat) # Livery Stripe
				_box(car, Vector3(0.635, 0.14, 1.32), Vector3(0.0, 0.52, 0.0), glass_win) # Illuminated Passenger Windows
				if is_loco:
					# Aerodynamic tapered bullet nose cone + cockpit glass + dual LED headlights
					var nose := _prism(car, Vector3(0.58, 0.68, 0.46), Vector3(0.0, 0.38, 0.98), body_mat)
					nose.rotation.x = PI * 0.5
					_box(car, Vector3(0.46, 0.16, 0.30), Vector3(0.0, 0.54, 0.82), dark_mat)
					_box(car, Vector3(0.14, 0.08, 0.06), Vector3(-0.18, 0.32, 1.18), lamp_mat)
					_box(car, Vector3(0.14, 0.08, 0.06), Vector3(0.18, 0.32, 1.18), lamp_mat)
				if c_idx == 1 or c_idx == 3:
					# Rooftop Electric Pantograph!
					_box(car, Vector3(0.36, 0.04, 0.08), Vector3(0.0, 0.88, 0.0), dark_mat)
					_box(car, Vector3(0.05, 0.22, 0.28), Vector3(0.0, 0.78, 0.0), accent_mat)
				if is_tail:
					var tail := _prism(car, Vector3(0.58, 0.58, 0.44), Vector3(0.0, 0.38, -0.94), body_mat)
					tail.rotation.x = -PI * 0.5
					_box(car, Vector3(0.12, 0.08, 0.06), Vector3(-0.18, 0.34, -1.14), tail_mat)
					_box(car, Vector3(0.12, 0.08, 0.06), Vector3(0.18, 0.34, -1.14), tail_mat)
			else:
				# Classic Diesel Transcontinental / Clerestory Passenger Coaches
				var h: float = 0.54 if is_loco else 0.46
				_box(car, Vector3(0.62, h, 1.48), Vector3(0.0, 0.20 + h * 0.5, 0.0), body_mat if is_loco else accent_mat)
				_box(car, Vector3(0.64, 0.10, 1.49), Vector3(0.0, 0.42, 0.0), accent_mat if is_loco else body_mat)
				_box(car, Vector3(0.635, 0.14, 1.24), Vector3(0.0, 0.54, 0.0), glass_win)
				_box(car, Vector3(0.46, 0.08, 1.38), Vector3(0.0, 0.72 if is_loco else 0.68, 0.0), dark_mat)
				if is_loco:
					_box(car, Vector3(0.54, 0.34, 0.42), Vector3(0.0, 0.44, 0.82), body_mat)
					_box(car, Vector3(0.14, 0.10, 0.06), Vector3(-0.18, 0.40, 1.04), lamp_mat)
					_box(car, Vector3(0.14, 0.10, 0.06), Vector3(0.18, 0.40, 1.04), lamp_mat)
				if is_tail:
					_box(car, Vector3(0.12, 0.08, 0.06), Vector3(-0.18, 0.34, -0.76), tail_mat)
					_box(car, Vector3(0.12, 0.08, 0.06), Vector3(0.18, 0.34, -0.76), tail_mat)

		elif mode == "hyperloop":
			var cap := _cyl(car, 0.30, 0.30, 1.42, Vector3(0.0, 0.36, 0.0), body_mat, 14)
			cap.rotation.x = PI * 0.5
			_box(car, Vector3(0.52, 0.08, 1.35), Vector3(0.0, 0.12, 0.0), accent_mat)
			_box(car, Vector3(0.58, 0.10, 1.10), Vector3(0.0, 0.42, 0.0), glass_win)

		elif mode == "road":
			if c_idx == 0:
				_box(car, Vector3(0.52, 0.42, 0.78), Vector3(0.0, 0.34, 0.0), body_mat)
				_box(car, Vector3(0.46, 0.24, 0.32), Vector3(0.0, 0.28, 0.48), body_mat)
				_box(car, Vector3(0.48, 0.16, 0.06), Vector3(0.0, 0.44, 0.38), glass_win)
				_box(car, Vector3(0.10, 0.08, 0.05), Vector3(-0.16, 0.24, 0.65), lamp_mat)
				_box(car, Vector3(0.10, 0.08, 0.05), Vector3(0.16, 0.24, 0.65), lamp_mat)
			else:
				_box(car, Vector3(0.56, 0.58, 1.36), Vector3(0.0, 0.44, 0.0), accent_mat)
				_box(car, Vector3(0.58, 0.10, 1.38), Vector3(0.0, 0.44, 0.0), body_mat)

		elif mode == "sea":
			var hull_red := StandardMaterial3D.new(); hull_red.albedo_color = Color("#991b1b"); hull_red.roughness = 0.6
			_box(car, Vector3(1.18, 0.20, 2.85), Vector3(0.0, 0.10, 0.0), hull_red)
			_box(car, Vector3(1.16, 0.28, 2.80), Vector3(0.0, 0.32, 0.0), body_mat)
			var bow := _prism(car, Vector3(1.14, 0.78, 0.46), Vector3(0.0, 0.26, 1.72), body_mat)
			bow.rotation.x = PI * 0.5
			_box(car, Vector3(0.86, 0.72, 0.58), Vector3(0.0, 0.80, -0.92), accent_mat)
			_box(car, Vector3(0.90, 0.14, 0.42), Vector3(0.0, 1.02, -0.76), glass_win)
			var cols: Array[Color] = [Color("#ef4444"), Color("#0284c7"), Color("#f59e0b"), Color("#10b981")]
			for ci in range(4):
				var cm := StandardMaterial3D.new(); cm.albedo_color = cols[ci]; cm.roughness = 0.62
				_box(car, Vector3(0.42, 0.34, 0.82), Vector3(-0.24 + float(ci % 2) * 0.48, 0.62 + float(ci / 2) * 0.35, 0.35), cm)

		elif mode == "air":
			var fuse := _cyl(car, 0.22, 0.22, 2.45, Vector3(0.0, 0.26, 0.0), body_mat, 14)
			fuse.rotation.x = PI * 0.5
			_box(car, Vector3(2.65, 0.07, 0.66), Vector3(0.0, 0.22, 0.14), accent_mat)
			_box(car, Vector3(0.08, 0.72, 0.52), Vector3(0.0, 0.62, -0.98), accent_mat)
			_box(car, Vector3(0.92, 0.06, 0.32), Vector3(0.0, 0.30, -0.98), accent_mat)
			# Twin under-wing turbofan engine pods
			for ex in [-0.68, 0.68]:
				var eng := _cyl(car, 0.10, 0.10, 0.42, Vector3(ex, 0.12, 0.24), dark_mat, 10)
				eng.rotation.x = PI * 0.5
			_box(car, Vector3(0.11, 0.11, 0.11), Vector3(-1.32, 0.22, 0.14), tail_mat) # Port red strobe
			_box(car, Vector3(0.11, 0.11, 0.11), Vector3(1.32, 0.22, 0.14), lamp_mat) # Starboard strobe

		cars.append(car)

	var entry: Dictionary = {
		"root": root,
		"cars": cars,
		"s_smooth": 0.0,
		"dir_smooth": 1.0,
		"spec": spec,
		"initialized": false
	}
	_fleet_nodes[vid] = entry
	return entry

func _box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new(); bm.size = size
	mi.mesh = bm; mi.position = pos; mi.material_override = mat
	parent.add_child(mi)
	return mi

func _prism(parent: Node3D, size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var pm := PrismMesh.new(); pm.size = size
	mi.mesh = pm; mi.position = pos; mi.material_override = mat
	parent.add_child(mi)
	return mi

func _cyl(parent: Node3D, r_top: float, r_bot: float, h: float, pos: Vector3, mat: Material, segs: int = 12) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new(); cm.top_radius = r_top; cm.bottom_radius = r_bot; cm.height = h; cm.radial_segments = segs
	mi.mesh = cm; mi.position = pos; mi.material_override = mat
	parent.add_child(mi)
	return mi

func _attach_steam_plume(parent: Node3D, pos: Vector3) -> void:
	var p := GPUParticles3D.new()
	p.position = pos; p.amount = 22; p.lifetime = 1.65
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0.0, 1.0, -0.45); pm.spread = 20.0
	pm.initial_velocity_min = 0.95; pm.initial_velocity_max = 1.65
	pm.gravity = Vector3(0.0, 0.35, 0.0); pm.scale_min = 0.16; pm.scale_max = 0.52
	pm.color = Color(0.96, 0.97, 1.0, 0.75)
	p.process_material = pm

	var sm := SphereMesh.new(); sm.radius = 0.18; sm.height = 0.36; sm.radial_segments = 8; sm.rings = 5
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.95, 0.97, 1.0, 0.32)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	sm.material = mat
	p.draw_pass_1 = sm
	parent.add_child(p)

func _process(delta: float) -> void:
	if engine == null or world == null or engine.state.is_empty():
		return

	if _route_curves.size() != engine.state["routes"].size() or _last_infra_ver != engine.infra_version:
		_rebuild_curves()

	var alive_ids: Dictionary = {}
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

		if not entry["initialized"]:
			entry["s_smooth"] = target_s
			entry["initialized"] = true
		else:
			entry["s_smooth"] = lerpf(float(entry["s_smooth"]), target_s, clampf(delta * 10.0, 0.0, 1.0))

		var s_lead: float = float(entry["s_smooth"])
		var cars: Array = entry["cars"]
		var spacing: float = 1.68 if (v["mode"] == "rail" or v["mode"] == "hyperloop") else 1.28

		for ci in range(cars.size()):
			var car: Node3D = cars[ci]
			var s_car: float = clampf(s_lead - float(ci) * spacing * float(dir), 0.05, total_len - 0.05)
			var pos: Vector3 = curve.sample_baked(s_car)
			var ahead_s: float = clampf(s_car + 0.45 * float(dir), 0.0, total_len)
			var behind_s: float = clampf(s_car - 0.45 * float(dir), 0.0, total_len)
			var fwd: Vector3 = (curve.sample_baked(ahead_s) - curve.sample_baked(behind_s)).normalized()
			if fwd.length_squared() < 0.001:
				fwd = Vector3.FORWARD

			if v["mode"] == "sea":
				pos.y += sin(Time.get_ticks_msec() * 0.0025 + float(ci)) * 0.06

			car.position = pos
			var target_look: Vector3 = pos - fwd
			if pos.distance_squared_to(target_look) > 0.0001:
				car.look_at(target_look, Vector3.UP)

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
