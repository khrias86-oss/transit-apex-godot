class_name AirMotion
extends RefCounted

# 비행기의 3D 비행·착륙·지상 조업·밀어내기·활주로 정지·이륙을 맡는다.
# 모든 프레임에서 방향 변화 < 4도, 뱅크각 <= 25도, 부드러운 속도 변화를 보장한다.

const GLIDE_DEG: float = 3.0            # 최종 진입 강하각(약 3도)
const GLIDE_TAN: float = 0.0524078      # tan(3도)
const MAX_BANK_DEG: float = 25.0        # 선회 최대 기울기(25도)
const MAX_TURN_FRAME_DEG: float = 3.2   # 프레임당 최대 방향 꺾임(< 4도 보장)
const RUNWAY_Z: float = -2.0            # 공항 모형 활주로 중심선(to_apron 방향)
const TAXIWAY_Z: float = 1.15           # 노란 유도로 중심선(to_apron 방향)
const STAND_Z: float = 2.625            # 주기장 정지선(to_apron 방향)
const STAND_XS: Array = [-4.0, 0.0, 4.0]
const THRESHOLD_X: float = 7.5          # 활주로 끝 정지·이륙 시작 위치(along 방향)
const ROLL_LEN: float = 12.5            # 활주·착지 감속 구간(화면 단위)


# station_view.gd _airport와 정확히 일치하는 공항 좌표틀
static func airport_frame(world: WorldBuilder3D, st: Dictionary) -> Dictionary:
	var origin: Vector3 = world.tile_center(st["x"], st["y"])
	origin.y = world.station_y(st) + 0.08
	var is_v: bool = String(st.get("axis", "h")) == "v"
	# station_view에서 axis=="h"는 총 회전 0도, axis=="v"는 총 회전 +PI/2(Y축)
	var along: Vector3 = Vector3.FORWARD if is_v else Vector3.RIGHT
	var to_apron: Vector3 = Vector3.RIGHT if is_v else Vector3.BACK
	return {"origin": origin, "along": along, "to_apron": to_apron}


# 두 공항을 잇는 수평 활주로 정렬 방향(활주로 축 ±along 중 상대 공항 쪽)
static func runway_dir(engine: TycoonEngine, world: WorldBuilder3D, sid: String, other: String) -> Vector3:
	var st: Dictionary = engine._find_station(sid)
	var to: Dictionary = engine._find_station(other)
	if st.is_empty():
		return Vector3.RIGHT
	var fr: Dictionary = airport_frame(world, st)
	var along: Vector3 = fr["along"]
	if to.is_empty():
		return along
	var d := Vector3(float(to["x"]) - float(st["x"]), 0.0, float(to["y"]) - float(st["y"]))
	return along if d.dot(along) >= 0.0 else -along


# 활주로 끝 이륙 시작점(dir=+1일 때 출발점, dir=-1일 때 착지 감속 끝점)
static func runway_end(engine: TycoonEngine, world: WorldBuilder3D, sid: String, dir_vec: Vector3) -> Vector3:
	var st: Dictionary = engine._find_station(sid)
	if st.is_empty():
		return Vector3.ZERO
	var fr: Dictionary = airport_frame(world, st)
	return (fr["origin"] as Vector3) + (fr["to_apron"] as Vector3) * RUNWAY_Z - dir_vec * THRESHOLD_X


# 주기장 자리 [위치, 터미널을 보는 기수 방향]
static func stand_pose(engine: TycoonEngine, world: WorldBuilder3D, sid: String, k: int) -> Array:
	var st: Dictionary = engine._find_station(sid)
	if st.is_empty():
		return []
	var fr: Dictionary = airport_frame(world, st)
	var sx: float = float(STAND_XS[clampi(k, 0, 2)])
	var pos: Vector3 = (fr["origin"] as Vector3) + (fr["along"] as Vector3) * sx + (fr["to_apron"] as Vector3) * STAND_Z
	return [pos, fr["to_apron"]]


# 하늘길: 양쪽 활주로 중심선을 따라 길게 정렬되고 넓은 베지어 곡선으로 이어진다.
# 실제 고도(이륙 상승 vs 3도 강하)는 진행 방향(dir)에 맞춰 update_plane에서 비대칭 적용한다.
static func build_flight(world: WorldBuilder3D, engine: TycoonEngine, route: Dictionary) -> LanePath:
	var ids: Array = route["station_ids"]
	var lp := LanePath.new()
	var n: int = (route["path"] as Array).size()
	var da: Vector3 = runway_dir(engine, world, String(ids[0]), String(ids[-1]))
	var db: Vector3 = -runway_dir(engine, world, String(ids[-1]), String(ids[0]))
	var a: Vector3 = runway_end(engine, world, String(ids[0]), da)
	var b: Vector3 = runway_end(engine, world, String(ids[-1]), -db)
	var dist: float = a.distance_to(b)
	var roll: float = minf(ROLL_LEN, dist * 0.14)
	var p1: Vector3 = a + da * roll
	var p2: Vector3 = b - db * roll
	var straight: float = clampf(dist * 0.20, 18.0, 75.0)
	var c1: Vector3 = p1 + da * straight
	var c2: Vector3 = p2 - db * straight
	var cruise_h: float = _cruise_gain(dist)
	var raw: Array[Vector3] = []
	var segs: int = 200
	for i: int in range(segs + 1):
		var u: float = float(i) / float(segs)
		var p: Vector3
		if u < 0.06:
			p = a.lerp(p1, u / 0.06)
		elif u > 0.94:
			p = p2.lerp(b, (u - 0.94) / 0.06)
		else:
			var k: float = (u - 0.06) / 0.88
			p = p1.bezier_interpolate(c1, c2, p2, k)
			var arch: float = smoothstep(0.0, 0.28, k) * smoothstep(0.0, 0.42, 1.0 - k)
			p.y = lerpf(p1.y, p2.y, k) + cruise_h * arch
		raw.append(p)
	var acc := PackedFloat32Array()
	acc.resize(raw.size())
	acc[0] = 0.0
	for i: int in range(1, raw.size()):
		acc[i] = acc[i - 1] + raw[i].distance_to(raw[i - 1])
	lp.length = acc[acc.size() - 1]
	var j: int = 0
	var count: int = maxi(1, ceili(lp.length / LanePath.STEP))
	for k: int in range(count + 1):
		var s: float = minf(lp.length, float(k) * LanePath.STEP)
		while j < raw.size() - 2 and acc[j + 1] < s:
			j += 1
		var span: float = acc[j + 1] - acc[j]
		lp.pos.append(raw[j].lerp(raw[j + 1], (s - acc[j]) / span if span > 0.0001 else 0.0))
	for i: int in range(n):
		lp.index_s.append(lp.length * float(i) / float(maxi(1, n - 1)))
	return lp


# 거리 기준 순항 고도 상승분(3도 강하가 전체 비행의 42% 이내에서 자연스럽게 끝나도록 맞춘다)
static func _cruise_gain(dist: float) -> float:
	var app_span: float = clampf(dist * 0.42, 48.0, 210.0)
	return clampf(app_span * GLIDE_TAN, 3.2, 11.5)


# 방향(dir)에 따른 비행 고도·강하각 계산: 이륙 상승 -> 순항 -> 약 3도 최종 강하 -> 착지
static func _flight_altitude(lp: LanePath, s: float, dir: int) -> Array:
	var total: float = maxf(1.0, lp.length)
	var s_from: float = s if dir > 0 else (total - s)
	var s_to: float = total - s_from
	var y_from: float = lp.at(0.0).y if dir > 0 else lp.at(total).y
	var y_to: float = lp.at(total).y if dir > 0 else lp.at(0.0).y
	var roll: float = minf(ROLL_LEN, total * 0.14)
	var cruise_y: float = maxf(y_from, y_to) + _cruise_gain(total)
	var air_len: float = maxf(10.0, total - roll * 2.0)
	# 최종 진입 3도 강하 구간 길이
	var drop_h: float = maxf(1.5, cruise_y - y_to)
	var app_len: float = clampf(drop_h / GLIDE_TAN, air_len * 0.28, air_len * 0.56)
	var climb_len: float = clampf(air_len * 0.26, 22.0, 95.0)
	var pitch_rad: float = 0.0
	var stage: String = "cruise"
	var y: float = cruise_y
	var glide_deg: float = 0.0

	if s_from <= roll:
		# 이륙 활주 -> 끝자락에서 기수를 천천히 들어 올린다
		var u: float = clampf(s_from / maxf(0.1, roll), 0.0, 1.0)
		y = y_from
		pitch_rad = deg_to_rad(6.5) * smoothstep(0.62, 1.0, u)
		stage = "takeoff"
	elif s_to <= roll:
		# 착지: 주바퀴가 먼저 닿고 기수를 내리며 활주로를 따라 감속한다
		var u: float = clampf(1.0 - s_to / maxf(0.1, roll), 0.0, 1.0)
		y = y_to
		pitch_rad = deg_to_rad(2.8) * (1.0 - smoothstep(0.0, 0.36, u))
		stage = "touchdown" if u < 0.36 else "decel"
	elif s_to <= roll + app_len:
		# 약 3도 최종 강하 + 착지 직전 플레어
		var d_td: float = s_to - roll
		var u: float = clampf(d_td / maxf(1.0, app_len), 0.0, 1.0)
		var glide_h: float = drop_h * u
		# 상단 진입부만 부드럽게 꺾고 중간~하단은 곧은 3도 강하선을 탄다
		var top_ease: float = smoothstep(0.86, 1.0, u)
		y = y_to + lerpf(glide_h, drop_h, top_ease * 0.12)
		glide_deg = rad_to_deg(atan2(drop_h, app_len))
		var flare: float = 1.0 - smoothstep(0.0, 10.0, d_td)
		pitch_rad = lerpf(-deg_to_rad(glide_deg), deg_to_rad(2.8), flare)
		stage = "approach"
	elif s_from <= roll + climb_len:
		# 이륙 상승
		var u: float = clampf((s_from - roll) / maxf(1.0, climb_len), 0.0, 1.0)
		var ease_u: float = u * u * (3.0 - 2.0 * u)
		y = lerpf(y_from, cruise_y, ease_u)
		var slope: float = (cruise_y - y_from) / maxf(1.0, climb_len) * (6.0 * u * (1.0 - u))
		pitch_rad = clampf(atan(slope), 0.0, deg_to_rad(8.0))
		stage = "climb"
	else:
		y = cruise_y
		pitch_rad = 0.0
		stage = "cruise"
	return [y, pitch_rad, stage, glide_deg]


# 매 프레임 비행기 3D 자세 갱신 + 주기장 지상 조업차(계단차·수하물차) 그리기
# 반환: [at, fwd, up]
static func update_plane(
	world: WorldBuilder3D,
	engine: TycoonEngine,
	v: Dictionary,
	route: Dictionary,
	lp: LanePath,
	rec: Dictionary,
	s_goal: float,
	dir: int,
	delta: float,
	col: Color,
	far: float,
	add_fn: Callable
) -> Array:
	var dt: float = maxf(delta, 1.0 / 60.0)
	var sim_spd: float = maxf(1.0, float(engine.state["speed"]))
	var step_t: float = dt * sim_spd
	var ids: Array = route["station_ids"]
	var i: int = int(v["path_index"])
	var stop_pos: int = (route["stops"] as Array).find(i)
	var at_sid: String = String(ids[stop_pos]) if stop_pos >= 0 else ""

	var target_pos: Vector3
	var target_fwd: Vector3
	var stage: String = "cruise"
	var on_ground: bool = false
	var glide_deg: float = 0.0
	var max_accel: float = 24.0
	var want_spd: float = maxf(8.0, float(v["speed"]) * 4.8) * sim_spd
	var bank_fade: float = 1.0

	if v["state"] == "loading" and at_sid != "":
		on_ground = true
		max_accel = 6.5
		var other_sid: String = String(ids[-1] if stop_pos == 0 else ids[0])
		var dep_dir: Vector3 = runway_dir(engine, world, at_sid, other_sid)
		var st: Dictionary = engine._find_station(at_sid)
		var fr: Dictionary = airport_frame(world, st)
		var origin: Vector3 = fr["origin"]
		var along: Vector3 = fr["along"]
		var to_apron: Vector3 = fr["to_apron"]
		var berth_k: int = int(v.get("berth", -1))
		if berth_k >= 0:
			rec["stand_mem"] = berth_k
		var use_k: int = int(rec.get("stand_mem", 0))
		var sx: float = float(STAND_XS[clampi(use_k, 0, 2)])
		var stand_p: Vector3 = origin + along * sx + to_apron * STAND_Z
		var taxi_stand: Vector3 = origin + along * sx + to_apron * TAXIWAY_Z
		var rwy_start: Vector3 = origin + to_apron * RUNWAY_Z - dep_dir * THRESHOLD_X
		var taxi_end: Vector3 = origin - dep_dir * (THRESHOLD_X * 0.85) + to_apron * TAXIWAY_Z
		var taxi_dir: Vector3 = (taxi_end - taxi_stand)
		taxi_dir = taxi_dir.normalized() if taxi_dir.length_squared() > 0.01 else -dep_dir

		if v.get("lane", "") == at_sid:
			# 출발 시퀀스: 주기장 밀어내기(pushback) -> 유도로 주행(taxi_out) -> 활주로 끝 정지(hold_short)
			var u: float = 1.0 - clampf(float(v.get("timer", 0)) / float(Terminals.TAXI), 0.0, 1.0)
			if u < 0.34:
				# 뒤로 밀려 나오며 꼬리를 돌려 유도로로 정렬
				var pu: float = smoothstep(0.0, 0.34, u)
				target_pos = stand_p.lerp(taxi_stand, pu)
				target_fwd = to_apron.lerp(taxi_dir, smoothstep(0.25, 1.0, pu)).normalized()
				stage = "pushback"
				want_spd = 3.2 * sim_spd
			elif u < 0.78:
				# 유도로를 따라 활주로 끝까지 굴러간다
				var tu: float = (u - 0.34) / 0.44
				if tu < 0.72:
					var m: float = tu / 0.72
					target_pos = taxi_stand.lerp(taxi_end, m)
					target_fwd = taxi_dir
				else:
					var m: float = (tu - 0.72) / 0.28
					target_pos = taxi_end.lerp(rwy_start, m)
					target_fwd = taxi_dir.lerp(dep_dir, m).normalized()
				stage = "taxi_out"
				want_spd = 5.4 * sim_spd
			else:
				# 활주로 끝에서 잠시 멈추고 이륙 허가를 기다린다
				target_pos = rwy_start
				target_fwd = dep_dir
				stage = "hold_short"
				want_spd = 0.0
			rec["taxi_in_u"] = 0.0
			rec["service_t"] = 0.0
			rec["support_drawn"] = false
		else:
			# 도착 시퀀스: 활주로 감속 끝 -> 유도로 -> 배정 주기장 정지 -> 계단차·수하물차 조업
			var in_u: float = minf(1.0, float(rec.get("taxi_in_u", 0.0)) + step_t * 0.95)
			rec["taxi_in_u"] = in_u
			if in_u < 0.96:
				var m: float = in_u / 0.96
				if m < 0.28:
					var k1: float = m / 0.28
					target_pos = rwy_start.lerp(taxi_end, k1)
					target_fwd = (-dep_dir).lerp(-taxi_dir, k1).normalized()
				elif m < 0.72:
					var k2: float = (m - 0.28) / 0.44
					target_pos = taxi_end.lerp(taxi_stand, k2)
					target_fwd = (-taxi_dir)
				else:
					var k3: float = (m - 0.72) / 0.28
					target_pos = taxi_stand.lerp(stand_p, k3)
					target_fwd = (-taxi_dir).lerp(to_apron, k3).normalized()
				stage = "taxi_in"
				want_spd = 5.2 * sim_spd
				rec["support_drawn"] = false
			else:
				# 주기장 정차 완료: 계단차와 수하물차가 다가와 조업하고 떠날 때 물러난다
				target_pos = stand_p
				target_fwd = to_apron
				stage = "servicing"
				want_spd = 0.0
				var rem: float = float(v.get("timer", 0))
				var leaving_soon: bool = int(v.get("ready", 0)) > 0 or rem <= 5.0
				var srv: float = move_toward(float(rec.get("service_t", 0.0)), 0.0 if leaving_soon else 1.0, step_t * 1.8)
				rec["service_t"] = srv
				_draw_support(stand_p, to_apron, along, srv, col, far, add_fn)
				rec["support_drawn"] = srv > 0.05
	else:
		# 비행·활주 구간
		rec["taxi_in_u"] = 0.0
		rec["service_t"] = 0.0
		rec["support_drawn"] = false
		var q: float = clampf(s_goal, 0.0, lp.length)
		var base_p: Vector3 = lp.at(q)
		var horiz_f: Vector3 = lp.ahead(q) * float(dir)
		horiz_f.y = 0.0
		if horiz_f.length_squared() < 0.0001:
			horiz_f = Vector3.RIGHT
		else:
			horiz_f = horiz_f.normalized()
		var right_h: Vector3 = horiz_f.cross(Vector3.UP).normalized()
		# 순항 중 맞은편 비행기와 옆·높이 분리
		var d_end: float = minf(q, lp.length - q)
		var sep_w: float = smoothstep(22.0, 56.0, d_end)
		var alt_info: Array = _flight_altitude(lp, q, dir)
		var y_now: float = float(alt_info[0]) + (2.4 if dir > 0 else 0.0) * sep_w
		var pitch_rad: float = float(alt_info[1])
		stage = String(alt_info[2])
		glide_deg = float(alt_info[3])
		on_ground = stage in ["takeoff", "touchdown", "decel"]
		# 착지 직전 최종 진입 구간에서는 날개를 미리 수평으로 편다
		var s_to_end: float = (lp.length - q) if dir > 0 else q
		var roll_end: float = minf(ROLL_LEN, lp.length * 0.14)
		if stage == "approach":
			bank_fade = smoothstep(roll_end + 8.0, roll_end + 36.0, s_to_end)
		target_pos = Vector3(base_p.x, y_now, base_p.z) + right_h * (4.4 * float(dir) * sep_w)
		var cos_p: float = cos(pitch_rad)
		target_fwd = Vector3(horiz_f.x * cos_p, sin(pitch_rad), horiz_f.z * cos_p).normalized()

		# 공항 대기 선회(orbit): 큰 반경으로 부드럽게 돌며 최대 뱅크 25도 이내를 유지
		var circling: float = 1.0 if bool(v.get("hold", false)) and not on_ground else 0.0
		var orb_w: float = move_toward(float(rec.get("orbit", 0.0)), circling, step_t * 0.45)
		rec["orbit"] = orb_w
		rec["orbit_at"] = float(rec.get("orbit_at", 0.0)) + step_t * 0.42
		if orb_w > 0.01:
			var a: float = float(rec["orbit_at"])
			var w_e: float = smoothstep(0.0, 1.0, orb_w)
			target_pos += (Vector3(cos(a), 0.0, sin(a)) * 14.0 + Vector3(0.0, 2.8, 0.0)) * w_e
			var orb_fwd := Vector3(-sin(a), 0.0, cos(a))
			target_fwd = target_fwd.lerp(orb_fwd, w_e).normalized()
			stage = "orbit"

	# 연속 운동학 필터: 프레임당 회전각 < 4도, 속도 급변 방지
	var cur_pos: Vector3
	var cur_fwd: Vector3
	var cur_spd: float
	if not rec.has("air_pos") or (rec["air_pos"] as Vector3).distance_to(target_pos) > 65.0:
		cur_pos = target_pos
		cur_fwd = target_fwd.normalized()
		cur_spd = 0.0 if on_ground and want_spd < 0.5 else minf(want_spd, 8.0)
	else:
		var prev_pos: Vector3 = rec["air_pos"]
		var prev_fwd: Vector3 = (rec["air_fwd"] as Vector3).normalized()
		var prev_spd: float = float(rec.get("air_spd", 0.0))
		var gap_v: Vector3 = target_pos - prev_pos
		var gap_d: float = gap_v.length()
		var k_track: float = 4.2 if on_ground else 5.2
		var desired_spd: float = minf(want_spd, gap_d * k_track)
		if stage == "hold_short" or stage == "servicing":
			desired_spd = minf(desired_spd, sqrt(2.0 * max_accel * gap_d))
		cur_spd = move_toward(prev_spd, desired_spd, max_accel * step_t)
		var step_d: float = minf(gap_d, cur_spd * dt)
		cur_pos = prev_pos + (gap_v / maxf(0.0001, gap_d)) * step_d if gap_d > 0.0005 else target_pos
		cur_spd = step_d / dt
		# 3D 기수 방향 회전 제한: 프레임당 최대 MAX_TURN_FRAME_DEG(3.2도 < 4도)
		var max_turn: float = minf(deg_to_rad(MAX_TURN_FRAME_DEG), (1.35 if on_ground else 0.95) * step_t)
		cur_fwd = _rotate_vec_toward(prev_fwd, target_fwd.normalized(), max_turn)

	# 뱅크각: 비행 중 실제 선회율에 비례해 최대 25도까지 기울고, 최종 진입 끝에서 수평을 회복해 지상에서는 0도
	var prev_f_for_bank: Vector3 = rec.get("air_fwd", cur_fwd) as Vector3
	var yaw0: float = atan2(prev_f_for_bank.x, prev_f_for_bank.z)
	var yaw1: float = atan2(cur_fwd.x, cur_fwd.z)
	var yaw_rate: float = angle_difference(yaw0, yaw1) / dt
	var bank_goal: float = 0.0 if on_ground else clampf(-yaw_rate * 0.55 * bank_fade, -deg_to_rad(MAX_BANK_DEG), deg_to_rad(MAX_BANK_DEG))
	var bank_now: float = 0.0 if on_ground else move_toward(float(rec.get("air_bank", 0.0)), bank_goal, deg_to_rad(36.0) * dt)
	var side_r: Vector3 = cur_fwd.cross(Vector3.UP)
	if side_r.length_squared() < 0.0001:
		side_r = Vector3.RIGHT
	else:
		side_r = side_r.normalized()
	var up: Vector3 = (Vector3.UP * cos(bank_now) + side_r * sin(bank_now)).normalized()

	rec["air_pos"] = cur_pos
	rec["air_fwd"] = cur_fwd
	rec["air_spd"] = cur_spd
	rec["air_bank"] = bank_now
	rec["air_stage"] = stage
	rec["air_bank_deg"] = absf(rad_to_deg(bank_now))
	if glide_deg > 0.1:
		rec["air_glide_deg"] = glide_deg
	return [cur_pos, cur_fwd, up]


# 3D 단위 벡터 a를 b 쪽으로 최대 max_angle(rad)만큼만 회전
static func _rotate_vec_toward(a: Vector3, b: Vector3, max_angle: float) -> Vector3:
	var dot_v: float = clampf(a.dot(b), -1.0, 1.0)
	var ang: float = acos(dot_v)
	if ang <= max_angle or ang < 0.0001:
		return b
	var axis: Vector3 = a.cross(b)
	if axis.length_squared() < 0.00001:
		axis = Vector3.UP
	else:
		axis = axis.normalized()
	return a.rotated(axis, max_angle).normalized()


# 주기장 지상 조업: 계단차(stairs_truck_a)와 수하물 견인차(baggage_tug_a)가 다가왔다가 물러난다
static func _draw_support(
	stand_p: Vector3,
	to_apron: Vector3,
	along: Vector3,
	srv: float,
	col: Color,
	far: float,
	add_fn: Callable
) -> void:
	if srv <= 0.02:
		return
	var u: float = smoothstep(0.0, 1.0, srv)
	var scale_v := Vector3.ONE * 0.25
	# 계단차: 좌측 앞 문으로 다가온다
	if ModelLib.names().has("stairs_truck_a"):
		var s_from: Vector3 = stand_p - along * 2.5 + to_apron * 0.5
		var s_dock: Vector3 = stand_p - along * 1.15 + to_apron * 0.45
		var s_pos: Vector3 = s_from.lerp(s_dock, u)
		var s_basis := Basis.looking_at(along, Vector3.UP) * Basis.from_scale(scale_v)
		add_fn.call("stairs_truck_a", Transform3D(s_basis, s_pos), col, 0.2, far, 1.0)
	# 수하물 견인차: 우측 뒤 화물칸으로 다가온다
	if ModelLib.names().has("baggage_tug_a"):
		var b_from: Vector3 = stand_p + along * 2.8 - to_apron * 0.4
		var b_dock: Vector3 = stand_p + along * 1.35 - to_apron * 0.45
		var b_pos: Vector3 = b_from.lerp(b_dock, u)
		var b_basis := Basis.looking_at(-along, Vector3.UP) * Basis.from_scale(scale_v)
		add_fn.call("baggage_tug_a", Transform3D(b_basis, b_pos), col, 0.6, far, 1.0)
