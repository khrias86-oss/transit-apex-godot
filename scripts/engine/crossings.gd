class_name Crossings
extends RefCounted

# 건널목: 철길과 찻길이 만나는 칸. 열차가 다가오면 닫히고, 버스와 트럭은 그 앞에서 멈춘다.

const NOTICE: int = 3        # 열차가 이만큼 앞(칸)에 오면 닫힌다
const PATIENCE: int = 240    # 이만큼(틱) 기다렸는데 열차가 다가오기만 하고 지나지 않으면 건넌다
const GIVE_UP: int = 900     # 열차가 건널목 위에 아주 서 버렸을 때. 길이 영영 막히지 않게 한다


# 길이 바뀌었으면 건널목 자리를 다시 찾는다
static func scan(eng: TycoonEngine) -> void:
	if eng.crossing_version == eng.infra_version:
		return
	eng.crossing_version = eng.infra_version
	eng.crossings.clear()
	var tiles: Array = eng.state["tiles"]
	for i: int in range(tiles.size()):
		var t: Dictionary = tiles[i]
		if t["rail_owner"] != "" and t["road_owner"] != "" and t["station_id"] == "":
			eng.crossings[i] = true
	_mark_wide(eng)


# 지금 닫힌 건널목을 다시 센다(칸 번호 → true). 저장하지 않는다
static func update(eng: TycoonEngine) -> void:
	scan(eng)
	eng.shut.clear()
	if eng.crossings.is_empty():
		return
	for v: Dictionary in eng.state["vehicles"]:
		if v["mode"] != "rail" or v["state"] == "loading":
			continue
		for bk: int in v["body"]:
			if eng.crossings.has(bk / 4):
				eng.shut[bk / 4] = 2
		if v["state"] != "moving":
			continue
		var route: Dictionary = eng._find_route(v["route_id"])
		if route.is_empty() or not route.has("tile_ids"):
			continue
		var ids: PackedInt32Array = route["tile_ids"]
		for k: int in range(NOTICE + 1):
			var i: int = int(v["path_index"]) + int(v["direction"]) * k
			if i >= 0 and i < ids.size() and eng.crossings.has(ids[i]) and not eng.shut.has(ids[i]):
				eng.shut[ids[i]] = 1


# 철길이 건널목 바로 옆에서 크게 돌면, 선로는 모서리 안쪽으로 반 칸쯤 치우쳐 지난다. 그쪽 찻길 칸도 비워 두게 한다
static func _mark_wide(eng: TycoonEngine) -> void:
	eng.crossing_near.clear()
	if eng.crossings.is_empty():
		return
	var w: int = eng.state["width"]
	for r: Dictionary in eng.state["routes"]:
		if r["mode"] != "rail" or not r.has("tile_ids"):
			continue
		var path: Array = r["path"]
		for turn: Array in RouteSystem.bend_turns(path, func(p: Vector2i) -> bool: return eng.tile_at(p)["station_id"] != ""):
			if float(turn[1]) < 1.6:
				continue
			var c: int = turn[0]
			for s: int in [-1, 1]:
				var id: int = r["tile_ids"][c + s]
				if eng.crossings.has(id):
					var inner: Vector2 = Vector2(path[c - s]) - Vector2(path[c])
					eng.crossing_near[id + int(inner.y) * w + int(inner.x)] = id


# 칸 번호가 닫힌 건널목이거나 그 바로 옆 안쪽 칸이면 닫힌 정도를 돌려준다(0이면 열림)
static func _shut_at(eng: TycoonEngine, id: int, from: int) -> int:
	if eng.shut.has(id):
		var how: int = eng.shut[id]
		# 이미 안쪽 칸까지 들어왔으면, 열차가 아직 오는 중일 때는 서지 말고 얼른 지나간다
		return 0 if how == 1 and eng.crossing_near.get(from, -1) == id else how
	var near: int = eng.crossing_near.get(id, -1)
	return int(eng.shut.get(near, 0)) if near >= 0 and near != from else 0


# 이 차가 다음 칸 j의 건널목 앞에서 기다려야 하나
static func shut_for(eng: TycoonEngine, v: Dictionary, route: Dictionary, j: int) -> bool:
	if eng.shut.is_empty():
		v.erase("gate")
		return false
	var w: int = eng.state["width"]
	var p: Vector2 = route["path"][j]
	var q: Vector2 = route["path"][v["path_index"]]
	var how: int = _shut_at(eng, int(p.y) * w + int(p.x), int(q.y) * w + int(q.x))
	if how == 0:
		v.erase("gate")
		return false
	v["gate"] = int(v.get("gate", 0)) + 1
	return int(v["gate"]) < (GIVE_UP if how == 2 else PATIENCE)


# 닫힌 건널목까지 남은 칸 수(멈출 자리는 건널목 바로 앞 칸). 두 칸 앞까지만 본다
static func room(eng: TycoonEngine, v: Dictionary, route: Dictionary, dir: int) -> float:
	if eng.shut.is_empty() or int(v.get("gate", 0)) >= PATIENCE:
		return INF
	var path: Array = route["path"]
	var w: int = eng.state["width"]
	var from: int = int(path[v["next"]].y) * w + int(path[v["next"]].x)
	for k: int in range(1, 3):
		var i: int = int(v["next"]) + dir * k
		if i < 0 or i >= path.size():
			return INF
		var id: int = int(path[i].y) * w + int(path[i].x)
		if _shut_at(eng, id, from) > 0:
			return float(k - 1)
		from = id
	return INF
