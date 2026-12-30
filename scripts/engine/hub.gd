class_name Hub
extends RefCounted

# 환승 터미널. 종류가 다른 우리 역이 서로 붙어 있으면 한 터미널로 친다.
#  - 손님과 짐, 모으는 땅을 함께 쓴다: 기차로 모은 짐을 배가 싣고 떠난다
#  - 갈아 싣기: 이 터미널의 다른 노선이 그 짐을 받는 곳에 닿으면, 여기서 내려 다음 차에 옮긴다. 구간마다 운임을 받는다.
#    옮겨 실은 짐(st["xfer"])은 정말로 받는 곳으로만 간다. 그래서 두 터미널 사이를 오가며 돈을 벌 수 없다.

static var _memo: Dictionary = {}


static func links(eng: TycoonEngine, st: Dictionary) -> Array:
	if st.is_empty():
		return []
	var key: Array = [eng.get_instance_id(), eng.infra_version, (eng.state["stations"] as Array).size()]
	if _memo.get("key", []) != key:
		_memo = {"key": key}
	if _memo.has(st["id"]):
		return _memo[st["id"]].map(func(id: String) -> Dictionary: return eng._find_station(id)).filter(func(s: Dictionary) -> bool: return not s.is_empty())
	var found: Dictionary = {st["id"]: true}
	var todo: Array = [st]
	while not todo.is_empty():
		var at: Dictionary = todo.pop_back()
		for c: Vector2i in BuildSystem.cells_of(at):
			for dy: int in range(-1, 2):
				for dx: int in range(-1, 2):
					var p: Vector2i = c + Vector2i(dx, dy)
					if not BuildSystem._on_map(eng, p):
						continue
					var id: String = eng.tile_at(p)["station_id"]
					if id == "" or found.has(id):
						continue
					var o: Dictionary = eng._find_station(id)
					if not o.is_empty() and o["owner_id"] == st["owner_id"] and o["kind"] != at["kind"]:
						found[id] = true
						todo.append(o)
	found.erase(st["id"])
	_memo[st["id"]] = found.keys()
	return found.keys().map(func(id: String) -> Dictionary: return eng._find_station(id))


static func whole(eng: TycoonEngine, st: Dictionary) -> Array:
	return [st] + links(eng, st)


static func reaches(eng: TycoonEngine, st: Dictionary, at: Vector2) -> bool:
	return whole(eng, st).any(func(s: Dictionary) -> bool: return BuildSystem.reaches(s, at))


# 이 터미널 전체가 제 손으로 받는 짐(도시, 공장, 무역)
static func takes(eng: TycoonEngine, st: Dictionary, cargo: String) -> bool:
	return whole(eng, st).any(func(s: Dictionary) -> bool: return (s["accepts"] as Array).has(cargo))


# 여기서 갈아 실으면 받는 곳에 닿는 짐인가. 이 터미널의 다른 노선이 그 짐을 받는 역에 서야 한다
static func passes_on(eng: TycoonEngine, st: Dictionary, cargo: String, but: String) -> bool:
	if cargo == "passengers" or cargo == "mail":
		return false
	var near: Array = links(eng, st)
	if near.is_empty():
		return false
	var ids: Array = near.map(func(s: Dictionary) -> String: return s["id"]) + [st["id"]]
	for r: Dictionary in eng.state["routes"]:
		if r["id"] == but or r["owner_id"] != st["owner_id"] or r["status"] != "ok" or not (r["station_ids"] as Array).any(func(x: String) -> bool: return ids.has(x)):
			continue
		if not GameData.get_available_vehicles(r["mode"], int(eng.state["era"]), Lands.world(eng)).any(func(s: Dictionary) -> bool: return GameData.can_carry(s, cargo)):
			continue
		for sid: String in r["station_ids"]:
			if not ids.has(sid):
				var far: Dictionary = eng._find_station(sid)
				if not far.is_empty() and takes(eng, far, cargo):
					return true
	return false


# 터미널에서 기다리는 짐 모두
static func waiting(eng: TycoonEngine, st: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for s: Dictionary in whole(eng, st):
		for pool: String in ["waiting", "xfer"]:
			for c: String in s.get(pool, {}):
				out[c] = float(out.get(c, 0.0)) + float(s[pool][c])
	return out


# 기다리는 짐에서 n만큼 뺀다. 제 역의 것부터, 갈아 싣는 짐은 onward일 때만
static func draw(eng: TycoonEngine, st: Dictionary, cargo: String, n: int, onward: bool) -> void:
	var left: float = n
	for pool: String in (["xfer", "waiting"] if onward else ["waiting"]):
		for s: Dictionary in whole(eng, st):
			var have: float = float((s.get(pool, {}) as Dictionary).get(cargo, 0.0))
			var cut: float = minf(have, left)
			if cut > 0.0:
				s[pool][cargo] = have - cut
				left -= cut


static func stock(eng: TycoonEngine, st: Dictionary, cargo: String, onward: bool) -> int:
	var sum: float = 0.0
	for s: Dictionary in whole(eng, st):
		sum += float((s["waiting"] as Dictionary).get(cargo, 0.0))
		if onward:
			sum += float((s.get("xfer", {}) as Dictionary).get(cargo, 0.0))
	return int(sum)
