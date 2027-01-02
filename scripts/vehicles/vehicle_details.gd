class_name VehicleDetails
extends RefCounted

# 차량 옆면 회사 로고와 화물 지게차·크레인 하역 연출(가까이서 볼 때만 그린다).
# FleetView에서 호출하며 별도 셰이더 없이 ModelLib MultiMesh 묶음을 그대로 재사용한다.

const HEAVY_CARGO: Array = ["containers", "steel", "timber", "machinery", "evs", "coal", "iron", "stone", "habitat"]


# 차량 옆면(좌·우)에 회사 로고 판을 붙인다. 그린 로고 판 수(0 또는 2)를 돌려준다.
static func draw_vehicle_logo(
	engine: TycoonEngine,
	v: Dictionary,
	mode: String,
	model_id_str: String,
	ci: int,
	car_count: int,
	car_xf: Transform3D,
	far: float,
	seen: float,
	add_fn: Callable
) -> int:
	if far >= LogoModels.CLOSE_DIST or seen < 0.95:
		return 0
	if not _should_badge_car(mode, model_id_str, ci, car_count):
		return 0
	var comp: Dictionary = engine.get_company(String(v.get("owner_id", "")))
	if comp.is_empty():
		return 0
	var logo_mid: String = LogoModels.model_id(LogoModels.shape_of(comp))
	var brand_col: Color = LogoModels.color_of(comp).srgb_to_linear()
	var mount: Array = _logo_mount(mode, model_id_str)
	var half_x: float = float(mount[0])
	var y: float = float(mount[1])
	var z: float = float(mount[2])
	var sz: float = float(mount[3])
	var sc := Vector3(sz, sz, sz)
	# 좌(-X)·우(+X) 양쪽 옆면에 로고 판을 바깥을 보도록 붙인다
	var right_xf: Transform3D = car_xf * Transform3D(Basis(Vector3.UP, PI * 0.5) * Basis.from_scale(sc), Vector3(half_x, y, z))
	var left_xf: Transform3D = car_xf * Transform3D(Basis(Vector3.UP, -PI * 0.5) * Basis.from_scale(sc), Vector3(-half_x, y, z))
	add_fn.call(logo_mid, right_xf, brand_col, 0.37, far, seen)
	add_fn.call(logo_mid, left_xf, brand_col, 0.37, far, seen)
	return 2


static func _should_badge_car(mode: String, model_id_str: String, ci: int, car_count: int) -> bool:
	if mode != "rail" and mode != "hyperloop":
		return ci == 0
	if ci == 0:
		return true
	if (model_id_str == "steam_tender" or model_id_str == "steam_tender_b") and ci == 1:
		return true
	return car_count >= 3 and ci == car_count / 2


# 차량 모형 좌표(미터) 기준 [옆면 반폭 x, 높이 y, 앞뒤 z, 로고 판 크기]
static func _logo_mount(mode: String, model_id_str: String) -> Array:
	match mode:
		"rail", "hyperloop":
			if model_id_str == "steam_loco" or model_id_str == "steam_loco_b" or model_id_str == "steam_tank_a":
				return [1.54, 2.22, 3.2, 0.95]
			if model_id_str == "steam_tender" or model_id_str == "steam_tender_b":
				return [1.54, 2.20, 0.0, 1.25]
			if model_id_str.begins_with("wagon_") or model_id_str == "space_flat" or model_id_str == "space_tank":
				return [1.56, 1.68, 0.0, 1.05]
			return [1.60, 2.15, 0.0, 1.25]
		"road":
			if model_id_str.begins_with("bus_"):
				return [1.32, 1.18, 0.0, 0.92]
			if model_id_str.begins_with("truck_"):
				return [1.28, 1.48, -2.05, 0.72]
			return [1.36, 1.50, 0.0, 0.88]
		"sea":
			if model_id_str == "ferry_1950":
				return [6.60, 4.4, 0.0, 4.4]
			if model_id_str == "ship_1950_cargo":
				return [7.30, 5.2, 0.0, 4.8]
			if model_id_str == "ship_1975_container":
				return [14.30, 10.5, 0.0, 8.6]
			return [12.80, 9.5, 0.0, 7.6]
		"air":
			if model_id_str == "plane_1950_prop":
				return [1.60, 2.55, -2.2, 1.55]
			if model_id_str == "plane_1975_narrow":
				return [1.95, 3.15, -3.5, 1.90]
			if model_id_str == "plane_2000_cargo":
				return [3.28, 4.60, -6.0, 3.10]
			return [1.22, 1.85, 0.0, 1.25]
	return [1.4, 1.8, 0.0, 1.0]


# ===== 화물 하역 연출(지게차·크레인): 가까이서 정차 중인 화물 차량 옆에서만 움직인다 =====
static func draw_freight_work(
	world: WorldBuilder3D,
	engine: TycoonEngine,
	v: Dictionary,
	route: Dictionary,
	rec: Dictionary,
	at: Vector3,
	fwd: Vector3,
	time_s: float,
	col: Color,
	far: float,
	add_fn: Callable
) -> int:
	if far >= LogoModels.CLOSE_DIST or String(v.get("state", "")) != "loading":
		return 0
	var mode: String = String(route.get("mode", ""))
	var cargo_id: String = _active_freight_cargo(engine, v, route, rec)
	if cargo_id == "":
		return 0
	var unloading: bool = bool(rec.get("unloading", false))
	var phase: float = fmod(time_s * 0.42 + float(absi(hash(v["id"])) % 19) * 0.053, 1.0)
	var load_model: String = _load_model_for(cargo_id)
	var drawn: int = 0
	var right: Vector3 = fwd.cross(Vector3.UP)
	if right.length_squared() < 0.0001:
		right = Vector3.RIGHT
	else:
		right = right.normalized()
	match mode:
		"rail":
			drawn += _draw_forklift_shuttle(at + right * 2.15, at + right * 1.08, fwd, phase, unloading, load_model, col, far, add_fn)
			if HEAVY_CARGO.has(cargo_id) and ModelLib.names().has("gantry_small_a"):
				drawn += _draw_rail_crane(at, right, fwd, phase, unloading, load_model, col, far, add_fn)
		"road":
			drawn += _draw_forklift_shuttle(at + right * 1.65, at + right * 0.75, fwd, phase, unloading, load_model, col, far, add_fn)
		"sea":
			# 항구 크레인은 SeaMotion.draw_crane_work가 담당하고, 가까이서는 부두 지게차가 짐을 나른다
			var stop_idx: int = (route["stops"] as Array).find(int(v["path_index"]))
			if stop_idx >= 0 and stop_idx < (route["station_ids"] as Array).size():
				var st: Dictionary = engine._find_station(String(route["station_ids"][stop_idx]))
				if not st.is_empty():
					var sea: Vector2i = SeaMotion.port_sea_dir(world, engine, st)
					var out := Vector3(float(sea.x), 0.0, float(sea.y))
					var along: Vector3 = out.cross(Vector3.UP).normalized()
					var base: Vector3 = world.tile_center(st["x"], st["y"])
					base.y = world.station_y(st) + 0.06
					drawn += _draw_forklift_shuttle(base - out * 1.2 + along * 0.8, base + out * 1.5 + along * 0.8, along, phase, unloading, load_model, col, far, add_fn)
		"air":
			drawn += _draw_forklift_shuttle(at + right * 2.4, at + right * 1.15, fwd, phase, unloading, load_model, col, far, add_fn)
	return drawn


static func _active_freight_cargo(engine: TycoonEngine, v: Dictionary, route: Dictionary, rec: Dictionary) -> String:
	var spec: Dictionary = GameData.get_vehicle_spec(String(v.get("spec_id", "")))
	if String(spec.get("carries", "")) == "pax":
		return ""
	for b: Dictionary in v.get("loads", []):
		var cid: String = String(b.get("cargo", ""))
		if cid != "" and cid != "passengers":
			return cid
	for p: Array in rec.get("piles", []):
		if p.size() >= 2 and String(p[0]) != "" and String(p[0]) != "passengers" and float(p[1]) > 0.01:
			return String(p[0])
	if String(spec.get("carries", "")) == "freight":
		# 화물 전용 차량이면 역 대기 화물이나 기본 화물(goods)로 하역 작업을 보여 준다
		var stop_idx: int = (route.get("stops", []) as Array).find(int(v.get("path_index", 0)))
		if stop_idx >= 0 and stop_idx < (route.get("station_ids", []) as Array).size():
			var st: Dictionary = engine._find_station(String(route["station_ids"][stop_idx]))
			for c: String in st.get("waiting", {}):
				if c != "passengers" and float(st["waiting"][c]) > 0.5:
					return c
		return "goods"
	return ""


static func _load_model_for(cargo_id: String) -> String:
	var cand: String = "load_s_" + cargo_id
	if ModelLib.names().has(cand):
		return cand
	return "load_s_goods" if ModelLib.names().has("load_s_goods") else ""


# 지게차가 승강장/야드(yard_p)와 차량 옆(veh_p) 사이를 오가며 팔레트를 옮긴다
static func _draw_forklift_shuttle(
	yard_p: Vector3,
	veh_p: Vector3,
	_ref_fwd: Vector3,
	phase: float,
	unloading: bool,
	load_model: String,
	col: Color,
	far: float,
	add_fn: Callable
) -> int:
	if not ModelLib.names().has("forklift_a"):
		return 0
	var going_to_veh: bool = phase < 0.5
	var u: float = smoothstep(0.0, 1.0, phase * 2.0 if going_to_veh else (phase - 0.5) * 2.0)
	var pos: Vector3 = yard_p.lerp(veh_p, u) if going_to_veh else veh_p.lerp(yard_p, u)
	var move_dir: Vector3 = (veh_p - yard_p) if going_to_veh else (yard_p - veh_p)
	move_dir.y = 0.0
	if move_dir.length_squared() < 0.0001:
		move_dir = Vector3.FORWARD
	else:
		move_dir = move_dir.normalized()
	var basis := Basis.looking_at(move_dir, Vector3.UP) * Basis.from_scale(Vector3.ONE * 0.25)
	add_fn.call("forklift_a", Transform3D(basis, pos), col, 0.25, far, 1.0)
	var carrying: bool = (not going_to_veh) if unloading else going_to_veh
	if carrying and load_model != "":
		var crate_p: Vector3 = pos + move_dir * 0.36 + Vector3(0.0, 0.22, 0.0)
		var crate_b := Basis.looking_at(move_dir, Vector3.UP) * Basis.from_scale(Vector3.ONE * 0.16)
		add_fn.call(load_model, Transform3D(crate_b, crate_p), col, 0.5, far, 1.0)
	return 1


# 중량 화물(컨테이너·강철·목재 등) 정차 시 선로 옆 소형 문형 크레인이 짐을 들어 올리고 내린다
static func _draw_rail_crane(
	veh_at: Vector3,
	right: Vector3,
	fwd: Vector3,
	phase: float,
	unloading: bool,
	load_model: String,
	col: Color,
	far: float,
	add_fn: Callable
) -> int:
	var crane_p: Vector3 = veh_at + right * 1.95 - fwd * 0.85
	var crane_b := Basis.looking_at(fwd, Vector3.UP) * Basis.from_scale(Vector3.ONE * 0.22)
	add_fn.call("gantry_small_a", Transform3D(crane_b, crane_p), col, 0.4, far, 1.0)
	if load_model == "":
		return 1
	var pick_p: Vector3 = veh_at + right * 2.15 - fwd * 0.85 + Vector3(0.0, 0.25, 0.0)
	var drop_p: Vector3 = veh_at - fwd * 0.85 + Vector3(0.0, 0.55, 0.0)
	var src: Vector3 = drop_p if unloading else pick_p
	var dst: Vector3 = pick_p if unloading else drop_p
	var top_y: float = maxf(src.y, dst.y) + 1.35
	var cargo_p: Vector3
	if phase < 0.28:
		cargo_p = Vector3(src.x, lerpf(src.y, top_y, smoothstep(0.0, 0.28, phase)), src.z)
	elif phase < 0.62:
		var u: float = smoothstep(0.28, 0.62, phase)
		cargo_p = Vector3(lerpf(src.x, dst.x, u), top_y, lerpf(src.z, dst.z, u))
	elif phase < 0.86:
		cargo_p = Vector3(dst.x, lerpf(top_y, dst.y, smoothstep(0.62, 0.86, phase)), dst.z)
	else:
		cargo_p = dst
	var load_b := Basis.looking_at(fwd, Vector3.UP) * Basis.from_scale(Vector3.ONE * 0.22)
	add_fn.call(load_model, Transform3D(load_b, cargo_p), col, 0.5, far, 1.0)
	return 1
