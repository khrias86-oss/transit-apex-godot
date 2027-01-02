class_name Terminals
extends RefCounted

# 공항 활주로와 항구 앞 물길의 차례. 한 곳에서는 한 대만 뜨고 내리며(드나들며), 나머지는 밖에서 기다린다.
# 짐을 다루는 동안에는 저마다 다른 자리(주기장, 선석)에 선다. 그래서 서로 겹치지 않는다.
#  v["lane"]: 지금 활주로(물길)를 쓰는 역, v["berth"]: 선 자리(-1이면 없음), v["ready"]: 떠날 채비를 마치고 기다린 틱

const ZONE: Dictionary = {"air": 8.0, "sea": 10.0}      # 한 대만 들어가는 구간(칸)
const GAP: Dictionary = {"air": 6.0, "sea": 6.5}        # 밖에서 기다리는 간격(칸)
const BERTHS: int = 3                                   # 공항 주기장. 항구는 PIERS
const PIERS: int = 2
const TAXI: int = 14                                    # 주기장 밀어내기 → 유도로 → 활주로 끝 정지 틱
const SHIP_REF_LEN: float = 46.0                        # 기준 선박 길이(페리 46m). 길수록 천천히 가감속하고 크게 돈다
const AIR_APPROACH_SPEED: float = 0.82                  # 최종 진입~착지 속도 비율
const AIR_APPROACH_ZONE: float = 5.0                    # 최종 진입 감속 구간(칸)
const AIR_TAKEOFF_ZONE: float = 2.0                     # 이륙 가속 활주 구간(칸)


static func applies(v: Dictionary) -> bool:
	return v["mode"] == "air" or v["mode"] == "sea"


# 선박 길이(m). 저장 호환을 위해 spec에서 읽는다
static func ship_length_m(v: Dictionary) -> float:
	var spec: Dictionary = GameData.get_vehicle_spec(String(v.get("spec_id", "")))
	return maxf(24.0, float(spec.get("loco_m", SHIP_REF_LEN)))


# 길이에 반비례하는 가감속·회전 계수(페리 1.0, 벌크 0.59, 대형 컨테이너 0.38)
static func ship_inertia_mult(v: Dictionary) -> float:
	return clampf(SHIP_REF_LEN / ship_length_m(v), 0.32, 1.0)


# 선박이 이 바닷길(좁은 해협 포함)을 통과할 수 있는가
static func ship_fits_route(eng: TycoonEngine, route: Dictionary, spec_id: String) -> bool:
	if String(route.get("mode", "")) != "sea":
		return true
	return SmartPathfinder.ship_fits_sea_path(eng.state, route.get("path", []), spec_id)


static func zone(v: Dictionary, route: Dictionary) -> float:
	return minf(float(ZONE[v["mode"]]), float((route["path"] as Array).size() - 1) * 0.4)


static func _stop_station(route: Dictionary, index: int) -> String:
	var n: int = (route["stops"] as Array).find(index)
	return route["station_ids"][n] if n >= 0 else ""


# 틱마다 한 번: 역마다 누가 드나들고, 어느 자리가 차 있고, 누가 어디쯤에서 기다리는지
static func survey(eng: TycoonEngine) -> Dictionary:
	var out: Dictionary = {}
	for v: Dictionary in eng.state["vehicles"]:
		if not applies(v) or v["state"] == "stranded":
			continue
		var route: Dictionary = eng._find_route(v["route_id"])
		if route.is_empty():
			continue
		var i: int = int(v["path_index"])
		if v["state"] == "loading":
			var here: Dictionary = _book(out, _stop_station(route, i))
			if int(v.get("berth", -1)) >= 0:
				here["used"][int(v["berth"])] = v["id"]
			if int(v.get("ready", 0)) > 0:
				here["ready"] = maxi(int(here["ready"]), int(v["ready"]))
			if v.get("lane", "") != "":
				here["lane"] = v["id"]
			v["queue_rank"] = -1
			continue
		var ends: Array = _ends(v, route)
		# 막 떠난 역
		var from: Dictionary = _book(out, ends[0])
		if v.get("lane", "") == ends[0] and ends[0] != "":
			# 배는 돌아선 다음에는 물길을 내준다. 들어오는 배와는 서로 오른쪽으로 비켜 지난다
			if float(ends[1]) <= zone(v, route) * (0.72 if v["mode"] == "sea" else 1.0):
				from["lane"] = v["id"]
			else:
				v["lane"] = ""
		if v.get("lane", "") == "" and int(v.get("berth", -1)) >= 0 and float(ends[1]) > zone(v, route):
			v["berth"] = -1
		# 뱃머리가 다 빠져나갈 때까지는 그 선석에 다른 배를 대지 않는다
		if v["mode"] == "sea" and int(v.get("berth", -1)) >= 0 and float(ends[1]) <= zone(v, route) and v.get("lane", "") != ends[2]:
			from["used"][int(v["berth"])] = v["id"]
		var to: Dictionary = _book(out, ends[2])
		if v.get("lane", "") == ends[2] and ends[2] != "":
			to["lane"] = v["id"]
			to["used"][int(v.get("berth", 0))] = v["id"]
		elif float(ends[3]) < zone(v, route) + 40.0:
			to["near"].append([float(ends[3]), v["id"]])
	for sid: String in out:
		(out[sid]["near"] as Array).sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0] if a[0] != b[0] else String(a[1]) < String(b[1]))
	return out


static func _book(out: Dictionary, sid: String) -> Dictionary:
	return out.get_or_add(sid, {"lane": "", "used": {}, "near": [], "ready": 0})


# [떠나온 역, 거기서 온 거리, 갈 역, 남은 거리]
static func _ends(v: Dictionary, route: Dictionary) -> Array:
	var path: Array = route["path"]
	var dir: int = v["direction"]
	var i: int = v["path_index"]
	var here := Vector2(v["x"], v["y"])
	var on: float = (path[i] as Vector2).distance_to(here)
	var to: int = OpsSystem._next_stop(route, i, dir)
	var from: int = 0 if dir > 0 else path.size() - 1
	for s: int in route["stops"]:
		if (dir > 0 and s <= i and s > from) or (dir < 0 and s >= i and s < from):
			from = s
	return [_stop_station(route, from), float(absi(i - from)) + on, _stop_station(route, to), float(absi(to - i)) - on]


static func room_of(mode: String) -> int:
	return PIERS if mode == "sea" else BERTHS


static func _free_berth(book: Dictionary, mode: String) -> int:
	for k: int in range(room_of(mode)):
		if not (book["used"] as Dictionary).has(k):
			return k
	return -1


const STAND_OFF: Dictionary = {"air": 0.0, "sea": 4.0}  # 기다리는 배는 돌아 나오는 배에 닿지 않게 더 떨어져 선다
const HARBOUR: float = 0.80                             # 항구 앞에서는 천천히 드나든다


# 달리는 비행기와 배의 빠르기 위끝.
# 배: 길이에 비례해 천천히 가속·감속하고 굽이에서 미리 줄인다.
# 비행기: 활주로 이륙 가속과 최종 진입·착지 감속을 매끄럽게 잇는다.
static func limit(eng: TycoonEngine, v: Dictionary, route: Dictionary, books: Dictionary) -> float:
	var cap: float = _wait_limit(eng, v, route, books)
	var ends: Array = _ends(v, route)
	var z: float = zone(v, route)
	var dist_from: float = float(ends[1])
	var dist_to: float = float(ends[3])
	var top: float = float(v["speed"])

	if v["mode"] == "air":
		# 이륙 가속 구간: 활주로 끝에서 멈췄다가 부드럽게 가속해 뜬다
		if dist_from < AIR_TAKEOFF_ZONE:
			var t_u: float = clampf(dist_from / AIR_TAKEOFF_ZONE, 0.0, 1.0)
			cap = minf(cap, top * lerpf(0.75, 1.0, t_u))
			v["air_phase"] = "takeoff"
		# 최종 3도 진입·착지 감속 구간
		elif dist_to < minf(AIR_APPROACH_ZONE, z):
			var a_u: float = clampf(dist_to / maxf(0.1, minf(AIR_APPROACH_ZONE, z)), 0.0, 1.0)
			cap = minf(cap, top * lerpf(AIR_APPROACH_SPEED, 1.0, a_u))
			v["air_phase"] = "approach"
		else:
			v["air_phase"] = "cruise"
		return cap

	# 배: 길이에 반비례하는 가감속 계수를 적용해 큰 배일수록 묵직하게 움직인다
	var mult: float = ship_inertia_mult(v)
	v["accel"] = lerpf(0.68, 1.0, mult)
	var slow: float = top * HARBOUR * lerpf(0.92, 1.0, mult)
	var brake_eff: float = Balance.BRAKE * lerpf(0.78, 1.0, mult)
	if dist_from < z:
		var out_u: float = clampf(dist_from / maxf(0.5, z), 0.0, 1.0)
		cap = minf(cap, lerpf(slow, top, out_u))
	cap = minf(cap, sqrt(slow * slow + 2.0 * brake_eff * maxf(0.0, dist_to - z)))
	# 앞쪽 바닷길이 크게 꺾이면 선박 길이에 맞춰 속도를 미리 줄인다
	var turn_cap: float = _sea_turn_cap(v, route, mult)
	return minf(cap, turn_cap)


# 앞쪽 3~5칸의 바닷길 꺾임을 보고 큰 배일수록 더 천천히 돌게 한다
static func _sea_turn_cap(v: Dictionary, route: Dictionary, mult: float) -> float:
	var path: Array = route["path"]
	var n: int = path.size()
	if n < 5:
		return INF
	var i: int = int(v["path_index"])
	var dir: int = int(v["direction"])
	var i0: int = clampi(i, 0, n - 1)
	var i1: int = clampi(i + dir * 2, 0, n - 1)
	var i2: int = clampi(i + dir * 4, 0, n - 1)
	var d0: Vector2 = (path[i1] as Vector2) - (path[i0] as Vector2)
	var d1: Vector2 = (path[i2] as Vector2) - (path[i1] as Vector2)
	if d0.length_squared() < 0.01 or d1.length_squared() < 0.01:
		return INF
	var dot_val: float = clampf(d0.normalized().dot(d1.normalized()), -1.0, 1.0)
	if dot_val > 0.85:
		return INF
	var sharp: float = clampf((0.85 - dot_val) / 0.85, 0.0, 1.0)
	return float(v["speed"]) * lerpf(1.0, 0.86 + 0.10 * mult, sharp)


# 허락을 받지 못하면 구간 밖에서 줄을 서서 멈춘다
static func _wait_limit(eng: TycoonEngine, v: Dictionary, route: Dictionary, books: Dictionary) -> float:
	var ends: Array = _ends(v, route)
	var sid: String = ends[2]
	var left: float = ends[3]
	var z: float = zone(v, route)
	v["hold"] = false
	v["queue_rank"] = -1
	if sid == "" or v.get("lane", "") == sid or left > z + 40.0:
		return INF
	var book: Dictionary = _book(books, sid)
	var rank: int = 0
	for n: Array in book["near"]:
		if n[1] == v["id"]:
			break
		rank += 1
	var free: int = _free_berth(book, v["mode"])
	var st: Dictionary = eng._find_station(sid)
	# 떠날 채비를 오래 한 차가 있으면 먼저 보낸다
	var clear: bool = book["lane"] == "" and free >= 0 and int(book["ready"]) < 40 and int(eng.state["tick"]) >= int(st.get("busy", 0))
	if left < z - 0.6 or (rank == 0 and left <= z + 2.5 + float(STAND_OFF[v["mode"]]) and clear and v.get("lane", "") == ""):
		v["lane"] = sid
		v["berth"] = maxi(0, free)
		book["lane"] = v["id"]
		book["used"][int(v["berth"])] = v["id"]
		return INF
	if rank == 0 and clear:
		return INF
	v["queue_rank"] = rank
	var gap_step: float = float(GAP[v["mode"]])
	if v["mode"] == "sea":
		gap_step = maxf(gap_step, ship_length_m(v) / 16.0 + 2.0)
	var gap: float = left - z - float(STAND_OFF[v["mode"]]) - float(rank) * minf(gap_step, maxf(1.0, (float((route["path"] as Array).size()) - z * 2.0) / 8.0))
	v["hold"] = gap < 1.2
	var brake_eff: float = Balance.BRAKE * (lerpf(0.78, 1.0, ship_inertia_mult(v)) if v["mode"] == "sea" else 1.0)
	return sqrt(2.0 * brake_eff * maxf(0.0, gap)) * 0.8


# 짐을 다 실은 차가 떠나도 되는가. 비행기는 밀어내기→유도로→활주로 끝 정지 틈(TAXI)을 둔다
static func may_leave(eng: TycoonEngine, v: Dictionary, route: Dictionary, books: Dictionary) -> bool:
	var sid: String = _stop_station(route, int(v["path_index"]))
	if v.get("lane", "") == sid:
		v["air_phase"] = "takeoff"
		return true
	var book: Dictionary = _book(books, sid)
	v["ready"] = int(v.get("ready", 0)) + 1
	var st: Dictionary = eng._find_station(sid)
	if book["lane"] != "" or int(eng.state["tick"]) < int(st.get("busy", 0)):
		return false
	v["lane"] = sid
	v["ready"] = 0
	book["lane"] = v["id"]
	if v["mode"] == "air":
		v["berth"] = -1
		v["timer"] = TAXI
		v["air_phase"] = "pushback"
		return false
	return true


# 도착: 물길을 비우고 자리에 선다. 비행기는 착지 감속→유도로→주기장까지 조금 더 활주로를 쓴다
static func dock(eng: TycoonEngine, v: Dictionary, st: Dictionary) -> void:
	v["lane"] = ""
	v["ready"] = 0
	v["hold"] = false
	v["queue_rank"] = -1
	if v["mode"] == "air" and not st.is_empty():
		st["busy"] = int(eng.state["tick"]) + TAXI
		v["air_phase"] = "taxi_in"


# 새로 산 차처럼 자리 없이 역에 선 것에게 빈자리를 준다. 자리가 나지 않으면 격납고(바깥 바다)에 있는 것으로 친다
static func seat(v: Dictionary, route: Dictionary, books: Dictionary) -> void:
	if int(v.get("berth", -1)) >= 0 or v.get("lane", "") != "":
		return
	var book: Dictionary = _book(books, _stop_station(route, int(v["path_index"])))
	var k: int = _free_berth(book, v["mode"])
	if k >= 0:
		v["berth"] = k
		book["used"][k] = v["id"]
