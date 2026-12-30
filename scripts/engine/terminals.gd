class_name Terminals
extends RefCounted

# 공항 활주로와 항구 앞 물길의 차례. 한 곳에서는 한 대만 뜨고 내리며(드나들며), 나머지는 밖에서 기다린다.
# 짐을 다루는 동안에는 저마다 다른 자리(주기장, 선석)에 선다. 그래서 서로 겹치지 않는다.
#  v["lane"]: 지금 활주로(물길)를 쓰는 역, v["berth"]: 선 자리(-1이면 없음), v["ready"]: 떠날 채비를 마치고 기다린 틱

const ZONE: Dictionary = {"air": 8.0, "sea": 10.0}      # 한 대만 들어가는 구간(칸)
const GAP: Dictionary = {"air": 6.0, "sea": 6.5}       # 밖에서 기다리는 간격(칸)
const BERTHS: int = 3                                   # 공항 주기장. 항구는 PIERS
const PIERS: int = 2
const TAXI: int = 14                                    # 주기장과 활주로 사이를 오가는 틱


static func applies(v: Dictionary) -> bool:
	return v["mode"] == "air" or v["mode"] == "sea"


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
const HARBOUR: float = 0.8                              # 항구 앞에서는 조금 늦춰 다닌다


# 달리는 비행기와 배의 빠르기 위끝. 배는 항구 앞에서 늦춘다
static func limit(eng: TycoonEngine, v: Dictionary, route: Dictionary, books: Dictionary) -> float:
	var cap: float = _wait_limit(eng, v, route, books)
	if v["mode"] != "sea":
		return cap
	var ends: Array = _ends(v, route)
	var z: float = zone(v, route)
	var slow: float = float(v["speed"]) * HARBOUR
	if float(ends[1]) < z:
		return minf(cap, slow)
	return minf(cap, sqrt(slow * slow + 2.0 * Balance.BRAKE * maxf(0.0, float(ends[3]) - z)))


# 허락을 받지 못하면 구간 밖에서 멈춘다
static func _wait_limit(eng: TycoonEngine, v: Dictionary, route: Dictionary, books: Dictionary) -> float:
	var ends: Array = _ends(v, route)
	var sid: String = ends[2]
	var left: float = ends[3]
	var z: float = zone(v, route)
	v["hold"] = false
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
	var gap: float = left - z - float(STAND_OFF[v["mode"]]) - float(rank) * minf(float(GAP[v["mode"]]), maxf(1.0, (float((route["path"] as Array).size()) - z * 2.0) / 8.0))
	v["hold"] = gap < 1.0
	return sqrt(2.0 * Balance.BRAKE * maxf(0.0, gap)) * 0.8


# 짐을 다 실은 차가 떠나도 되는가. 비행기는 활주로까지 나가는 틈을 둔다
static func may_leave(eng: TycoonEngine, v: Dictionary, route: Dictionary, books: Dictionary) -> bool:
	var sid: String = _stop_station(route, int(v["path_index"]))
	if v.get("lane", "") == sid:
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
		return false
	return true


# 도착: 물길을 비우고 자리에 선다. 비행기는 활주로를 벗어날 때까지 조금 더 쓴다
static func dock(eng: TycoonEngine, v: Dictionary, st: Dictionary) -> void:
	v["lane"] = ""
	v["ready"] = 0
	v["hold"] = false
	if v["mode"] == "air" and not st.is_empty():
		st["busy"] = int(eng.state["tick"]) + TAXI


# 새로 산 차처럼 자리 없이 역에 선 것에게 빈자리를 준다. 자리가 나지 않으면 격납고(바깥 바다)에 있는 것으로 친다
static func seat(v: Dictionary, route: Dictionary, books: Dictionary) -> void:
	if int(v.get("berth", -1)) >= 0 or v.get("lane", "") != "":
		return
	var book: Dictionary = _book(books, _stop_station(route, int(v["path_index"])))
	var k: int = _free_berth(book, v["mode"])
	if k >= 0:
		v["berth"] = k
		book["used"][k] = v["id"]
