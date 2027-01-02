class_name SeaMotion
extends RefCounted

# 선박의 3D 움직임·해안 충돌 방지·항구 옆대기(접안)·하역 크레인 연출을 맡는다.
# 모든 선박은 어떤 프레임에서도 외곽 상자(OBB)가 육지 칸과 겹치지 않게 물 위 좌표를 유지한다.

const WATER_Y: float = 0.10
const PIER_RANGE: float = 36.0           # 항구 앞 접안·출항 유도 거리(화면 단위)
const QUAY_FACE: float = 3.55            # 부두 벽면~항구 칸 중심 거리(화면 단위)
const TILE_HALF: float = 2.0             # WorldBuilder3D.TILE_SIZE * 0.5

# 선박 모형 실제 선폭(m). sea_air_models.gd 모형 치수와 맞춘다
const SHIP_BEAM_M: Dictionary = {
	"sea_ferry_1": 12.8,
	"sea_bulk_1": 14.2,
	"sea_container_2": 28.0,
	"sea_bulk_2": 26.0,
	"sea_tanker_2": 30.2,
	"sea_liner_2": 24.4,
	"sea_box_2": 28.0,
	"sea_car_3": 27.0,
	"sea_box_3": 36.0,
	"sea_box_4": 42.5,
	"sea_h2_5": 25.0
}


# 화면 단위 [반길이, 반폭]
static func ship_dims(spec_id: String, raw_len_m: float, scale: float) -> Vector2:
	var beam_m: float = float(SHIP_BEAM_M.get(spec_id, 14.0))
	return Vector2(raw_len_m * scale * 0.5, beam_m * scale * 0.5)


# 항구가 바라보는 바다 방향(station_view.gd _port와 동일한 순서로 선택해 부두 정면과 일치시킨다)
static func port_sea_dir(world: WorldBuilder3D, engine: TycoonEngine, st: Dictionary) -> Vector2i:
	var sea := Vector2i(0, -1)
	for d: Vector2i in SmartPathfinder.DIRS:
		var q: Vector2i = Vector2i(st["x"], st["y"]) + d
		if world.on_map(Vector2(q)) and engine.tile_at(q)["terrain"] == "water":
			sea = d
	return sea


# 바닷길 곡선: 큰 반경으로 모서리를 펴되, 육지 가까이 파고들지 않게 해안 이격을 지키며 생성한다
static func build_sea_lane(world: WorldBuilder3D, engine: TycoonEngine, route: Dictionary) -> LanePath:
	var path: Array = route["path"]
	var lp := LanePath.new()
	var n: int = path.size()
	if n < 2:
		return lp
	var pts: Array[Vector2] = []
	for p: Vector2 in path:
		pts.append(p)
	# 중간 점들을 해안 이격을 해치지 않는 범위에서 부드럽게 펴 큰 선회 반경을 만든다
	var smooth: Array[Vector2] = pts.duplicate()
	var state: Dictionary = engine.state
	for _pass: int in range(4):
		var next_pts: Array[Vector2] = smooth.duplicate()
		for i: int in range(1, n - 1):
			var prev_c: float = SmartPathfinder.point_land_clearance(state, smooth[i], 2)
			var avg: Vector2 = smooth[i - 1] * 0.25 + smooth[i] * 0.5 + smooth[i + 1] * 0.25
			var cand_c: float = SmartPathfinder.point_land_clearance(state, avg, 2)
			# 해안에 더 가까워지지 않거나 이미 충분히 넓은 바다(>= 0.90칸)면 채택
			if cand_c >= minf(prev_c - 0.02, 0.90):
				next_pts[i] = avg
		smooth = next_pts
	# 꺾이는 구간을 촘촘히 분할해 매끄러운 3D 표본을 만든다
	var raw := PackedVector3Array()
	var acc := PackedFloat32Array()
	var total: float = 0.0
	var fine: int = 8
	var wp_acc := PackedFloat32Array()
	wp_acc.resize(n)
	wp_acc[0] = 0.0
	for i: int in range(n - 1):
		var p0: Vector2 = smooth[maxi(0, i - 1)]
		var p1: Vector2 = smooth[i]
		var p2: Vector2 = smooth[i + 1]
		var p3: Vector2 = smooth[mini(n - 1, i + 2)]
		for s: int in range(fine):
			var t: float = float(s) / float(fine)
			var g: Vector2 = _catmull(p0, p1, p2, p3, t)
			# 곡선 보간이 육지 쪽으로 튀면 직선 보간으로 되돌린다
			if i >= 1 and i <= n - 3:
				var gc: float = SmartPathfinder.point_land_clearance(state, g, 2)
				if gc < 0.72:
					var lin: Vector2 = p1.lerp(p2, t)
					if SmartPathfinder.point_land_clearance(state, lin, 2) > gc:
						g = lin
			var w3: Vector3 = world.grid_flat(g.x, g.y)
			w3.y = WATER_Y
			if not raw.is_empty():
				total += raw[raw.size() - 1].distance_to(w3)
			raw.append(w3)
			acc.append(total)
		wp_acc[i + 1] = total
	var last3: Vector3 = world.grid_flat(smooth[n - 1].x, smooth[n - 1].y)
	last3.y = WATER_Y
	if not raw.is_empty():
		total += raw[raw.size() - 1].distance_to(last3)
	raw.append(last3)
	acc.append(total)
	wp_acc[n - 1] = total
	lp.length = total
	lp.index_s = wp_acc
	var count: int = maxi(1, ceili(total / LanePath.STEP))
	var j: int = 0
	for k: int in range(count + 1):
		var dist: float = minf(total, float(k) * LanePath.STEP)
		while j < acc.size() - 2 and acc[j + 1] < dist:
			j += 1
		var span: float = acc[j + 1] - acc[j]
		lp.pos.append(raw[j].lerp(raw[j + 1], (dist - acc[j]) / span if span > 0.0001 else 0.0))
	return lp


static func _catmull(p0: Vector2, p1: Vector2, p2: Vector2, p3: Vector2, t: float) -> Vector2:
	var t2: float = t * t
	var t3: float = t2 * t
	return 0.5 * (
		(2.0 * p1)
		+ (-p0 + p2) * t
		+ (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2
		+ (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3
	)


# 2D 분리축 정리(SAT)로 선박 외곽 상자(OBB)가 비-물 칸(육지·해안·산)과 겹치는지 정확히 검사한다
static func obb_hits_land(
	world: WorldBuilder3D,
	engine: TycoonEngine,
	at: Vector3,
	fwd: Vector3,
	half_len: float,
	half_beam: float,
	margin: float = 0.0
) -> bool:
	var state: Dictionary = engine.state
	var w: int = int(state["width"])
	var h: int = int(state["height"])
	var tiles: Array = state["tiles"]
	var f2 := Vector2(fwd.x, fwd.z)
	if f2.length_squared() < 0.0001:
		f2 = Vector2(0.0, 1.0)
	else:
		f2 = f2.normalized()
	var r2 := Vector2(-f2.y, f2.x)
	var ehl: float = half_len + margin
	var ehb: float = half_beam + margin
	var rad: float = sqrt(ehl * ehl + ehb * ehb)
	var ts: float = WorldBuilder3D.TILE_SIZE
	var half_w: float = float(w) * 0.5
	var half_h: float = float(h) * 0.5
	var cx: float = at.x
	var cz: float = at.z
	var tx0: int = floori((cx - rad) / ts + half_w) - 1
	var tx1: int = ceili((cx + rad) / ts + half_w) + 1
	var ty0: int = floori((cz - rad) / ts + half_h) - 1
	var ty1: int = ceili((cz + rad) / ts + half_h) + 1
	var ax_f: float = absf(f2.x) + absf(f2.y)
	var ax_r: float = absf(r2.x) + absf(r2.y)
	var proj_x: float = ehl * absf(f2.x) + ehb * absf(r2.x)
	var proj_z: float = ehl * absf(f2.y) + ehb * absf(r2.y)
	for ty: int in range(ty0, ty1 + 1):
		for tx: int in range(tx0, tx1 + 1):
			var is_land: bool = tx < 0 or ty < 0 or tx >= w or ty >= h
			if not is_land:
				is_land = tiles[ty * w + tx]["terrain"] != "water"
			if not is_land:
				continue
			var tcx: float = (float(tx) - half_w + 0.5) * ts
			var tcz: float = (float(ty) - half_h + 0.5) * ts
			var dx: float = cx - tcx
			var dz: float = cz - tcz
			# 분리축 1, 2: 세계 X, Z
			if absf(dx) >= TILE_HALF + proj_x:
				continue
			if absf(dz) >= TILE_HALF + proj_z:
				continue
			# 분리축 3, 4: 선박 앞(f2), 옆(r2)
			var df: float = absf(dx * f2.x + dz * f2.y)
			if df >= ehl + TILE_HALF * ax_f:
				continue
			var dr: float = absf(dx * r2.x + dz * r2.y)
			if dr >= ehb + TILE_HALF * ax_r:
				continue
			return true
	return false


# 선박 외곽 상자가 육지에 닿으면 가장 가까운 열린 물 쪽으로 부드럽게 밀어낸다
static func ensure_water_clear(
	world: WorldBuilder3D,
	engine: TycoonEngine,
	at: Vector3,
	fwd: Vector3,
	half_len: float,
	half_beam: float,
	margin: float = 0.08
) -> Vector3:
	if not obb_hits_land(world, engine, at, fwd, half_len, half_beam, margin):
		return at
	# 주변 육지 칸의 반대 방향 합을 구해 바깥 바다 쪽을 우선 탐색한다
	var state: Dictionary = engine.state
	var w: int = int(state["width"])
	var h: int = int(state["height"])
	var tiles: Array = state["tiles"]
	var ts: float = WorldBuilder3D.TILE_SIZE
	var half_w: float = float(w) * 0.5
	var half_h: float = float(h) * 0.5
	var gx: int = floori(at.x / ts + half_w)
	var gy: int = floori(at.z / ts + half_h)
	var push := Vector3.ZERO
	for dy: int in range(-4, 5):
		var ty: int = gy + dy
		for dx: int in range(-4, 5):
			var tx: int = gx + dx
			var is_land: bool = tx < 0 or ty < 0 or tx >= w or ty >= h or tiles[ty * w + tx]["terrain"] != "water"
			if not is_land:
				continue
			var tcx: float = (float(tx) - half_w + 0.5) * ts
			var tcz: float = (float(ty) - half_h + 0.5) * ts
			var diff := Vector3(at.x - tcx, 0.0, at.z - tcz)
			var d2: float = maxf(0.25, diff.length_squared())
			push += diff / d2
	if push.length_squared() > 0.0001:
		var dir: Vector3 = push.normalized()
		for step: float in [0.4, 0.9, 1.5, 2.2, 3.2, 4.4, 6.0, 8.0, 10.5, 13.5]:
			var cand: Vector3 = at + dir * step
			if not obb_hits_land(world, engine, cand, fwd, half_len, half_beam, margin):
				return cand
	# 만(灣)처럼 양쪽이 막힌 경우 16방위 나선 탐색으로 가장 가까운 안전 수역을 찾는다
	for r: float in [1.0, 2.0, 3.2, 4.6, 6.4, 8.5, 11.0, 14.0, 18.0]:
		for k: int in range(16):
			var ang: float = float(k) * (TAU / 16.0)
			var cand := Vector3(at.x + cos(ang) * r, at.y, at.z + sin(ang) * r)
			if not obb_hits_land(world, engine, cand, fwd, half_len, half_beam, margin):
				return cand
	if margin > 0.01:
		return ensure_water_clear(world, engine, at, fwd, half_len, half_beam, 0.0)
	return at


# 항구 부두에 배를 옆으로 붙여 대는(평행 접안) 자세 [자리, 앞방향]
static func berth_pose(
	world: WorldBuilder3D,
	engine: TycoonEngine,
	st: Dictionary,
	berth_idx: int,
	half_len: float,
	half_beam: float,
	prefer_fwd: Vector3
) -> Array:
	var sea: Vector2i = port_sea_dir(world, engine, st)
	var out := Vector3(float(sea.x), 0.0, float(sea.y))
	var along: Vector3 = out.cross(Vector3.UP).normalized()
	# 접근해 온 방향과 가까운 평행 방향을 골라 180도 급회전 없이 옆으로 붙여 댄다
	var fwd: Vector3 = along if prefer_fwd.dot(along) >= 0.0 else -along
	var base: Vector3 = world.tile_center(st["x"], st["y"])
	base.y = WATER_Y
	var slot_sign: float = -1.0 if (berth_idx % 2) == 0 else 1.0
	var d_out: float = maxf(QUAY_FACE + half_beam + 0.35, TILE_HALF + half_beam + 0.45)
	var d_along: float = slot_sign * maxf(2.6, half_len * 0.72)
	var cand: Vector3 = base + out * d_out + along * d_along
	var safe: Vector3 = ensure_water_clear(world, engine, cand, fwd, half_len, half_beam, 0.12)
	# 두 선석이 너무 가까우면 2번 선석을 바깥쪽으로 한 척 폭만큼 더 띄운다
	if (berth_idx % 2) == 1 and safe.distance_to(base + out * d_out - along * d_along) < half_len * 1.1:
		var outer: Vector3 = safe + out * (half_beam * 2.4 + 0.8)
		safe = ensure_water_clear(world, engine, outer, fwd, half_len, half_beam, 0.12)
	return [safe, fwd]


# 매 프레임 선박 3D 자세 갱신: [at, fwd, up, actual_speed]
# 길이 비례 선회율, 선회·파도 기울기, 항구 대기열·옆대기 접안, 육지 비충돌을 통합 보장한다.
static func update_ship(
	world: WorldBuilder3D,
	engine: TycoonEngine,
	v: Dictionary,
	route: Dictionary,
	lp: LanePath,
	rec: Dictionary,
	mid: float,
	half_len: float,
	half_beam: float,
	dir: int,
	delta: float,
	dodge: float,
	time_s: float
) -> Array:
	var mult: float = Terminals.ship_inertia_mult(v)
	var q: float = clampf(mid, 0.0, lp.length)
	var base_at: Vector3 = lp.at(q)
	base_at.y = WATER_Y
	var tangent: Vector3 = (lp.ahead(q) * float(dir))
	tangent.y = 0.0
	if tangent.length_squared() < 0.0001:
		tangent = Vector3.FORWARD
	else:
		tangent = tangent.normalized()
	var right: Vector3 = tangent.cross(Vector3.UP).normalized()

	# 넓은 바다에서만 우현 비킴을 적용하되, 해안 여유를 넘지 않도록 0~100% 단계적으로 줄여 육지 침범을 막는다
	var open_w: float = smoothstep(10.0, PIER_RANGE, minf(q, lp.length - q))
	var want_off: float = clampf(2.0 + dodge * 0.45, -3.5, 4.0) * open_w
	var target_at: Vector3 = base_at
	if absf(want_off) > 0.05:
		for frac: float in [1.0, 0.65, 0.35, 0.0]:
			var test_p: Vector3 = base_at + right * (want_off * frac)
			if not obb_hits_land(world, engine, test_p, tangent, half_len, half_beam, 0.14):
				target_at = test_p
				break
	var target_fwd: Vector3 = tangent

	# 항구 근처: 옆으로 붙여 대는 평행 접안 / 출항 유도
	var near_first: bool = q < lp.length * 0.5
	var d_end: float = q if near_first else (lp.length - q)
	var berth_idx: int = int(v.get("berth", -1))
	var st_id: String = String(route["station_ids"][0 if near_first else -1])
	var st: Dictionary = engine._find_station(st_id)
	var docking: bool = not st.is_empty() and (v["state"] == "loading" or (d_end < PIER_RANGE and (berth_idx >= 0 or v.get("lane", "") == st_id)))
	if docking:
		var use_berth: int = berth_idx if berth_idx >= 0 else int(rec.get("berth_mem", 0))
		rec["berth_mem"] = use_berth
		var pose: Array = berth_pose(world, engine, st, use_berth, half_len, half_beam, tangent)
		var dock_at: Vector3 = pose[0]
		var dock_fwd: Vector3 = pose[1]
		var dock_w: float = 1.0 if v["state"] == "loading" else (1.0 - smoothstep(minf(half_len + 6.0, PIER_RANGE - 14.0), PIER_RANGE, d_end))
		target_at = target_at.lerp(dock_at, dock_w)
		var yaw_a: float = atan2(target_fwd.x, target_fwd.z)
		var yaw_b: float = atan2(dock_fwd.x, dock_fwd.z)
		var yaw_m: float = lerp_angle(yaw_a, yaw_b, dock_w)
		target_fwd = Vector3(sin(yaw_m), 0.0, cos(yaw_m))
		rec["docked"] = v["state"] == "loading" and dock_w > 0.9
	else:
		rec["docked"] = false

	# 항구 밖 대기 중이면 그 자리에서 느리게 뱃머리를 유지하고 기다린다
	var queuing: bool = bool(v.get("hold", false)) or int(v.get("queue_rank", -1)) >= 0
	rec["queuing"] = queuing

	# 목표 자세 자체를 먼저 열린 물로 보정
	target_at = ensure_water_clear(world, engine, target_at, target_fwd, half_len, half_beam, 0.08)

	# 길이 비례 관성: 큰 배는 천천히 선회하고 부드럽게 가감속한다
	var sim_spd: float = maxf(1.0, float(engine.state["speed"]))
	var dt: float = maxf(delta, 0.001)
	var step_t: float = dt * sim_spd
	var max_yaw_rate: float = (0.34 + 0.42 * mult)  # 큰 배 ~0.50 rad/s, 작은 페리 ~0.76 rad/s
	var prev_yaw: float = float(rec.get("sea_yaw", atan2(target_fwd.x, target_fwd.z)))
	var want_yaw: float = atan2(target_fwd.x, target_fwd.z)
	var cur_at: Vector3
	var cur_yaw: float
	if rec.has("sea_at") and (rec["sea_at"] as Vector3).distance_to(target_at) < 16.0:
		var prev_at: Vector3 = rec["sea_at"]
		cur_yaw = rotate_toward(prev_yaw, want_yaw, max_yaw_rate * step_t)
		var max_step: float = maxf(2.0, float(v["speed"]) * 4.6) * step_t
		cur_at = prev_at.move_toward(target_at, max_step)
	else:
		cur_yaw = want_yaw
		cur_at = target_at

	var cur_fwd := Vector3(sin(cur_yaw), 0.0, cos(cur_yaw))
	# 최종 안전망: 선회/이동 후에도 외곽 상자가 육지에 1mm도 닿지 않게 보정
	cur_at = ensure_water_clear(world, engine, cur_at, cur_fwd, half_len, half_beam, 0.06)

	var moved_d: float = cur_at.distance_to(rec.get("sea_at", cur_at) as Vector3)
	var actual_spd: float = moved_d / dt
	var yaw_rate: float = angle_difference(prev_yaw, cur_yaw) / dt
	rec["sea_yaw"] = cur_yaw
	rec["sea_at"] = cur_at
	rec["sea_fwd"] = cur_fwd

	# 선회 원심 기울기(힐) + 파도 롤링
	var phase: float = float(hash(v["id"]) % 97) * 0.13
	var wave_roll: float = sin(time_s * (0.75 + 0.35 * mult) + phase) * (0.022 + 0.014 * mult)
	var turn_heel: float = clampf(-yaw_rate * 0.22 * clampf(actual_spd / 3.5, 0.0, 1.0), -0.14, 0.14)
	var roll_now: float = lerpf(float(rec.get("sea_roll", 0.0)), wave_roll + turn_heel, clampf(dt * 3.5, 0.0, 1.0))
	rec["sea_roll"] = roll_now
	var heave: float = sin(time_s * 0.9 + phase) * 0.03
	var out_at := Vector3(cur_at.x, WATER_Y + heave, cur_at.z)
	var up: Vector3 = (Vector3.UP + cur_fwd.cross(Vector3.UP) * roll_now).normalized()
	return [out_at, cur_fwd, up, actual_spd]


# 정박 중 항구 크레인이 부두와 배 갑판 사이로 화물을 옮기는 연출
static func draw_crane_work(
	world: WorldBuilder3D,
	engine: TycoonEngine,
	v: Dictionary,
	route: Dictionary,
	rec: Dictionary,
	ship_at: Vector3,
	ship_fwd: Vector3,
	time_s: float,
	col: Color,
	far: float,
	add_fn: Callable
) -> void:
	rec["crane_active"] = false
	if v["state"] != "loading" or int(v.get("berth", -1)) < 0:
		return
	var stop_idx: int = (route["stops"] as Array).find(int(v["path_index"]))
	if stop_idx < 0:
		return
	var st: Dictionary = engine._find_station(String(route["station_ids"][stop_idx]))
	if st.is_empty():
		return
	var sea: Vector2i = port_sea_dir(world, engine, st)
	var out := Vector3(float(sea.x), 0.0, float(sea.y))
	var along: Vector3 = out.cross(Vector3.UP).normalized()
	var base: Vector3 = world.tile_center(st["x"], st["y"])
	var era: int = int(engine.state["era"])
	var berth_k: int = int(v["berth"]) % 2
	var crane_off: float = (-1.6 if berth_k == 0 else 2.2) if era >= 2 else (-2.8 if berth_k == 0 else 2.9)
	var quay_pick: Vector3 = base + along * crane_off + out * 2.1 + Vector3(0.0, 0.75, 0.0)
	var deck_drop: Vector3 = Vector3(ship_at.x, WATER_Y + 1.35, ship_at.z)
	var top_y: float = maxf(quay_pick.y, deck_drop.y) + 2.8
	# 0..1 주기: 부두에서 들어 올림 -> 붐 따라 수평 이동 -> 갑판 위에 내려놓음 -> 복귀
	var cycle: float = fmod(time_s * 0.42 + float(hash(v["id"]) % 17) * 0.07, 1.0)
	var cargo_pos: Vector3
	if cycle < 0.25:
		var u: float = smoothstep(0.0, 0.25, cycle)
		cargo_pos = Vector3(quay_pick.x, lerpf(quay_pick.y, top_y, u), quay_pick.z)
	elif cycle < 0.50:
		var u: float = smoothstep(0.25, 0.50, cycle)
		cargo_pos = Vector3(lerpf(quay_pick.x, deck_drop.x, u), top_y, lerpf(quay_pick.z, deck_drop.z, u))
	elif cycle < 0.75:
		var u: float = smoothstep(0.50, 0.75, cycle)
		cargo_pos = Vector3(deck_drop.x, lerpf(top_y, deck_drop.y, u), deck_drop.z)
	else:
		var u: float = smoothstep(0.75, 1.0, cycle)
		cargo_pos = Vector3(lerpf(deck_drop.x, quay_pick.x, u), lerpf(deck_drop.y + 0.6, quay_pick.y + 0.6, u), lerpf(deck_drop.z, quay_pick.z, u))
	var model_id: String = "load_s_containers" if era >= 2 else "load_s_goods"
	if not ModelLib.names().has(model_id):
		model_id = "load_s_goods"
	var basis := Basis.looking_at(ship_fwd, Vector3.UP) * Basis.from_scale(Vector3(0.32, 0.32, 0.32))
	add_fn.call(model_id, Transform3D(basis, cargo_pos), col, 0.5, far, 1.0)
	# 항구 단계가 2~3단계면 추가 크레인이 선체 앞뒤에서 동시에 컨테이너를 옮긴다(B5)
	var port_lv: int = Trade.port_level(st)
	for extra_k: int in range(1, port_lv):
		var c2: float = fmod(cycle + float(extra_k) * 0.33, 1.0)
		var shift_f: Vector3 = ship_fwd * (2.6 if extra_k == 1 else -2.6)
		var p_a: Vector3 = quay_pick + along * (float(extra_k) * 1.4)
		var p_b: Vector3 = deck_drop + shift_f
		var pos2: Vector3 = p_a.lerp(p_b, c2) + Vector3(0.0, sin(c2 * PI) * 2.8, 0.0)
		add_fn.call(model_id, Transform3D(basis, pos2), col, 0.5, far, 1.0)
	rec["crane_active"] = true
