class_name Unstick
extends RefCounted

# 막힌 열차를 푸는 일.
#  - 뒤로 물리기: 열차가 온 길을 천천히 되짚어 바로 뒤 역으로 간다. 물러나는 동안에는 선로를 맡지 않아 맞은편이 바로 지나갈 수 있다.
#  - 되돌리기: 가까운 역으로 곧바로 옮긴다(견인).
#  - 스스로 풀기: 서로 길을 막고 선 열차들을 찾아 역이 가장 가까운 한 대를 물린다.

const SURE: int = 260        # 이만큼(틱) 막힌 열차만 따진다
const EVERY: int = 40        # 이만큼(틱)마다 살핀다
const BACK_SPEED: float = 1.1  # 물러나는 빠르기(칸/초)


static func cmd_back(eng: TycoonEngine, comp: Dictionary, vehicle_id: String) -> Dictionary:
	var v: Dictionary = _mine(eng, comp, vehicle_id)
	if v.is_empty():
		return Msg.fail("ERR_VEHICLE_GONE")
	var route: Dictionary = eng._find_route(v["route_id"])
	if route.is_empty() or route["status"] != "ok" or v["state"] in ["loading", "backing"]:
		return Msg.fail("ERR_AT_STOP")
	send_back(eng, v, route)
	return Msg.ok("MSG_BACKING", [int(v["num"])])


static func cmd_home(eng: TycoonEngine, comp: Dictionary, vehicle_id: String) -> Dictionary:
	var v: Dictionary = _mine(eng, comp, vehicle_id)
	if v.is_empty():
		return Msg.fail("ERR_VEHICLE_GONE")
	var route: Dictionary = eng._find_route(v["route_id"])
	if route.is_empty() or route["status"] != "ok":
		return Msg.fail("ERR_AT_STOP")
	home(eng, v, route)
	return Msg.ok("MSG_HOMED", [int(v["num"])])


# 노선의 차량을 모두 가까운 역으로 돌려보낸다
static func cmd_line(eng: TycoonEngine, comp: Dictionary, route_id: String) -> Dictionary:
	var route: Dictionary = eng._find_route(route_id)
	if route.is_empty() or route["owner_id"] != comp["id"] or route["status"] != "ok":
		return Msg.fail("ERR_AT_STOP")
	var n: int = 0
	for v: Dictionary in eng.state["vehicles"]:
		if v["route_id"] == route_id and v["state"] != "loading":
			home(eng, v, route)
			n += 1
	return Msg.ok("MSG_LINE_HOMED", [n])


static func _mine(eng: TycoonEngine, comp: Dictionary, vehicle_id: String) -> Dictionary:
	for v: Dictionary in eng.state["vehicles"]:
		if v["id"] == vehicle_id and v["owner_id"] == comp["id"]:
			return v
	return {}


static func send_back(eng: TycoonEngine, v: Dictionary, route: Dictionary) -> void:
	if (route["stops"] as Array).has(int(v["path_index"])) and int(v["next"]) < 0:
		home(eng, v, route)
		return
	Traffic.release(eng, v)
	v["state"] = "backing"
	v["next"] = -1
	v["v"] = 0.0
	v["waited"] = 0


static func home(eng: TycoonEngine, v: Dictionary, route: Dictionary) -> void:
	Traffic.release(eng, v)
	var at: int = int(v["path_index"])
	var best: int = route["stops"][0]
	for s: int in route["stops"]:
		if absi(s - at) < absi(best - at):
			best = s
	OpsSystem.place_at_stop(v, route, best)


# 물러나는 열차를 한 틱 움직인다. 머리 방향은 그대로 두고 뒤로 간다
static func move(eng: TycoonEngine, v: Dictionary, route: Dictionary, dt: float) -> void:
	var path: Array = route["path"]
	var dir: int = v["direction"]
	var pos := Vector2(v["x"], v["y"])
	v["v"] = minf(BACK_SPEED, float(v["v"]) + Balance.ACCEL * dt)
	var step: float = float(v["v"]) * dt
	while step > 0.0:
		var goal: Vector2 = path[v["path_index"]]
		var dist: float = pos.distance_to(goal)
		if dist > step:
			pos = pos.move_toward(goal, step)
			break
		pos = goal
		step -= dist
		if (route["stops"] as Array).has(int(v["path_index"])):
			OpsSystem.place_at_stop(v, route, v["path_index"])
			return
		v["path_index"] = clampi(int(v["path_index"]) - dir, 0, path.size() - 1)
	v["x"] = pos.x
	v["y"] = pos.y


# 서로 막고 선 열차를 찾아 한 대만 물린다
static func watch(eng: TycoonEngine) -> void:
	if int(eng.state["tick"]) % EVERY != 0:
		return
	var by_id: Dictionary = {}
	var late: Array = []
	for v: Dictionary in eng.state["vehicles"]:
		by_id[v["id"]] = v
		if v["state"] == "backing":
			return      # 한 번에 한 대씩. 물러난 뒤 길이 풀리는지 본다
		if v["state"] == "waiting" and int(v["waited"]) >= SURE:
			late.append(v)
	if late.size() < 2:
		return
	var links: Dictionary = {}
	for v: Dictionary in late:
		links[v["id"]] = _blockers(eng, v)
	var pick: Dictionary = {}
	var far: int = 1 << 30
	for v: Dictionary in late:
		if (v["body"] as Array).is_empty() or not _knotted(v["id"], links):
			continue
		var route: Dictionary = eng._find_route(v["route_id"])
		var n: int = 0
		var i: int = int(v["path_index"])
		while i >= 0 and i < (route["path"] as Array).size() and not (route["stops"] as Array).has(i):
			i -= int(v["direction"])
			n += 1
		if n < far:
			far = n
			pick = v
	if pick.is_empty():
		return
	send_back(eng, pick, eng._find_route(pick["route_id"]))
	if pick["owner_id"] == "player":
		eng._push_news("NEWS_BACKING", [int(pick["num"])], "info")


# 막고 있는 열차를 따라가면 자기에게 돌아오는가
static func _knotted(id: String, links: Dictionary) -> bool:
	var seen: Dictionary = {}
	var open: Array = (links[id] as Array).duplicate()
	while not open.is_empty():
		var u: String = open.pop_back()
		if u == id:
			return true
		if seen.has(u) or not links.has(u):
			continue
		seen[u] = true
		open.append_array(links[u])
	return false


# 이 열차가 나아가지 못하게 하는 열차들
static func _blockers(eng: TycoonEngine, v: Dictionary) -> Array:
	var route: Dictionary = eng._find_route(v["route_id"])
	var kinds: PackedByteArray = route["kinds"]
	var dir: int = int(v["direction"])
	var out: Dictionary = {}
	var j: int = int(v["path_index"]) + dir
	while j >= 0 and j < kinds.size() and kinds[j] == Traffic.STATION:
		_platforms(eng, v, route["halts"][j], out)
		j += dir
	for k: int in range(Traffic.GAP_TILES):
		var i: int = j + dir * k
		if i < 0 or i >= kinds.size() or kinds[i] == Traffic.STATION:
			break
		out[eng.occ_body.get(Traffic._body_key(route, i, dir), "")] = true
	# 외길이면 끝까지, 그다음 비켜설 자리까지
	while j >= 0 and j < kinds.size() and kinds[j] == Traffic.SINGLE:
		var tid: int = route["tile_ids"][j]
		if eng.occ_run.has(tid):
			for u: Dictionary in eng.state["vehicles"]:
				if (u["run"] as Array).has(tid):
					out[u["id"]] = true
		if eng.wishes.has(tid):
			out[eng.wishes[tid]["id"]] = true
		j += dir
	var lane: Dictionary = {}
	while j >= 0 and j < kinds.size() and kinds[j] == Traffic.DOUBLE:
		lane[Traffic._body_key(route, j, dir)] = true
		j += dir
	if not lane.is_empty():
		for u: Dictionary in eng.state["vehicles"]:
			for bk: int in (u["body"] as Array) + (u["ahead"] as Array):
				if lane.has(bk):
					out[u["id"]] = true
					break
	if j >= 0 and j < kinds.size() and kinds[j] == Traffic.STATION:
		_platforms(eng, v, route["halts"][j], out)
	out.erase("")
	out.erase(v["id"])
	return out.keys()


static func _platforms(eng: TycoonEngine, v: Dictionary, sid: String, out: Dictionary) -> void:
	var held: Dictionary = eng.occ_plat.get(sid, {})
	if held.has(v["id"]) or held.size() < Traffic.platform_count(eng._find_station(sid)):
		return
	for id: String in held:
		out[id] = true
