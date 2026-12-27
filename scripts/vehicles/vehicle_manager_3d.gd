class_name VehicleManager3D
extends Node3D

var engine: TycoonEngine
var world: WorldBuilder3D

# route_id -> Curve3D (smooth 3D spline with realistic vertical grading / glideslopes)
var _route_curves: Dictionary = {}
# vehicle_id -> {root: Node3D, cars: Array[Node3D], s_smooth: float, dir_smooth: float, spec: Dictionary}
var _fleet_nodes: Dictionary = {}

func bind(eng: TycoonEngine, wb: WorldBuilder3D) -> void:
	engine = eng
	world = wb
	engine.world_rebuilt.connect(_on_world_reset)
	engine.infra_changed.connect(_rebuild_curves)

func _on_world_reset() -> void:
	_route_curves.clear()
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
			# Realistic aircraft takeoff -> climb -> cruise -> landing glideslope
			var climb: float = sin(frac * PI)
			wp.y = maxf(0.55, wp.y) + 0.35 + pow(climb, 0.72) * 9.5
		elif mode == "sea":
			wp.y = 0.22
		elif mode == "hyperloop":
			wp.y = world.get_track_surface_y(wp.x, wp.z) + 0.45
		else:
			wp.y = world.get_track_surface_y(wp.x, wp.z) + 0.14
		world_pts.append(wp)

	# Smooth Catmull-Rom-style control handles so trains glide smoothly through curves!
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
	var body_mat := StandardMaterial3D.new()
	body_mat.albedo_color = spec["color"]
	body_mat.roughness = 0.28
	body_mat.metallic = 0.55

	var accent_mat := StandardMaterial3D.new()
	accent_mat.albedo_color = spec["accent"]
	accent_mat.roughness = 0.35
	accent_mat.metallic = 0.35

	var dark_mat := StandardMaterial3D.new()
	dark_mat.albedo_color = Color("#1e293b")
	dark_mat.roughness = 0.65
	dark_mat.metallic = 0.55

	var lamp_mat := StandardMaterial3D.new()
	lamp_mat.albedo_color = Color("#fef9c3")
	lamp_mat.emission_enabled = true
	lamp_mat.emission = Color("#fde047")
	lamp_mat.emission_energy_multiplier = 3.2

	var mode: String = String(v["mode"])
	for c_idx in range(car_count):
		var car := Node3D.new()
		root.add_child(car)
		if mode == "rail" or mode == "hyperloop":
			var is_loco: bool = (c_idx == 0)
			# Bogie chassis
			_box(car, Vector3(0.56, 0.16, 1.38), Vector3(0.0, 0.14, 0.0), dark_mat)
			# Carbody
			var h: float = 0.54 if is_loco else 0.46
			_box(car, Vector3(0.62, h, 1.48), Vector3(0.0, 0.22 + h * 0.5, 0.0), body_mat if is_loco else accent_mat)
			# Livery accent stripe
			_box(car, Vector3(0.64, 0.10, 1.49), Vector3(0.0, 0.48, 0.0), accent_mat if is_loco else body_mat)
			if is_loco:
				# Nose aerodynamic cab & glowing headlights
				_box(car, Vector3(0.54, 0.32, 0.44), Vector3(0.0, 0.46, 0.78), body_mat)
				_box(car, Vector3(0.14, 0.10, 0.06), Vector3(-0.18, 0.40, 1.0), lamp_mat)
				_box(car, Vector3(0.14, 0.10, 0.06), Vector3(0.18, 0.40, 1.0), lamp_mat)
				# Steam locomotive live GPUParticles3D steam plume!
				if String(v["spec_id"]).contains("steam"):
					_attach_steam_plume(car, Vector3(0.0, 0.88, 0.55))
		elif mode == "road":
			if c_idx == 0:
				# Tractor cab
				_box(car, Vector3(0.52, 0.46, 0.78), Vector3(0.0, 0.34, 0.0), body_mat)
				_box(car, Vector3(0.10, 0.08, 0.05), Vector3(-0.16, 0.28, 0.40), lamp_mat)
				_box(car, Vector3(0.10, 0.08, 0.05), Vector3(0.16, 0.28, 0.40), lamp_mat)
			else:
				# Articulated pivoting semi-trailer
				_box(car, Vector3(0.56, 0.56, 1.32), Vector3(0.0, 0.42, 0.0), accent_mat)
		elif mode == "sea":
			# Ocean Vessel Hull + Bridge Superstructure + Cargo Containers
			_box(car, Vector3(1.15, 0.44, 2.85), Vector3(0.0, 0.22, 0.0), body_mat)
			_box(car, Vector3(0.85, 0.65, 0.62), Vector3(0.0, 0.74, -0.85), accent_mat)
			_box(car, Vector3(0.92, 0.42, 1.35), Vector3(0.0, 0.62, 0.32), dark_mat)
		elif mode == "air":
			# Widebody Jet Fuselage + Swept Wings + Tail Fin + Twin Engines + Nav Strobes
			_box(car, Vector3(0.42, 0.38, 2.35), Vector3(0.0, 0.22, 0.0), body_mat)
			_box(car, Vector3(2.45, 0.08, 0.62), Vector3(0.0, 0.20, 0.12), accent_mat)
			_box(car, Vector3(0.09, 0.65, 0.48), Vector3(0.0, 0.60, -0.95), accent_mat)
			_box(car, Vector3(0.88, 0.06, 0.30), Vector3(0.0, 0.28, -0.95), accent_mat)
			_box(car, Vector3(0.12, 0.12, 0.12), Vector3(-1.22, 0.22, 0.12), lamp_mat)
			_box(car, Vector3(0.12, 0.12, 0.12), Vector3(1.22, 0.22, 0.12), lamp_mat)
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

func _box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.position = pos
	mi.material_override = mat
	parent.add_child(mi)

func _attach_steam_plume(parent: Node3D, pos: Vector3) -> void:
	var p := GPUParticles3D.new()
	p.position = pos
	p.amount = 18
	p.lifetime = 1.4
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0.0, 1.0, -0.35)
	pm.spread = 18.0
	pm.initial_velocity_min = 0.9
	pm.initial_velocity_max = 1.5
	pm.gravity = Vector3(0.0, 0.4, 0.0)
	pm.scale_min = 0.14
	pm.scale_max = 0.42
	pm.color = Color(0.95, 0.96, 0.98, 0.72)
	p.process_material = pm

	var sm := SphereMesh.new()
	sm.radius = 0.18
	sm.height = 0.36
	sm.radial_segments = 6
	sm.rings = 4
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.95, 0.97, 1.0, 0.65)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.material = mat
	p.draw_pass_1 = sm
	parent.add_child(p)

func _process(delta: float) -> void:
	if engine == null or world == null or engine.state.is_empty():
		return

	# Keep curves synced if new routes appeared
	if _route_curves.size() != engine.state["routes"].size():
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
		# Continuous fractional progress along the route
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
		var spacing: float = 1.65 if (v["mode"] == "rail" or v["mode"] == "hyperloop") else 1.25

		# Articulated Multi-Car Placement along Curve3D (each bogie car independently curves & pitches!)
		for ci in range(cars.size()):
			var car: Node3D = cars[ci]
			var s_car: float = clampf(s_lead - float(ci) * spacing * float(dir), 0.05, total_len - 0.05)
			var pos: Vector3 = curve.sample_baked(s_car)
			var ahead_s: float = clampf(s_car + 0.45 * float(dir), 0.0, total_len)
			var behind_s: float = clampf(s_car - 0.45 * float(dir), 0.0, total_len)
			var fwd: Vector3 = (curve.sample_baked(ahead_s) - curve.sample_baked(behind_s)).normalized()
			if fwd.length_squared() < 0.001:
				fwd = Vector3.FORWARD

			# Subtle dynamic wave bob for ships
			if v["mode"] == "sea":
				pos.y += sin(Time.get_ticks_msec() * 0.0025 + float(ci)) * 0.06

			car.position = pos
			# Point +Z forward along curve tangent
			var target_look: Vector3 = pos - fwd
			if pos.distance_squared_to(target_look) > 0.0001:
				car.look_at(target_look, Vector3.UP)

	# Cleanup removed vehicles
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
