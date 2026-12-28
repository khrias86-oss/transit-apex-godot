class_name Traffic
extends RefCounted

# 선로 점유. 열차가 서로 부딪히지 않게 하고, 노선 설계가 수송량을 가르게 한다.
#  - 단선 구간: 한 번에 한 방향만 쓴다. 역이나 교행 구간에서 기다렸다가 구간 전체를 예약하고 들어간다.
#  - 복선 구간: 방향마다 선로가 따로 있다. 연속 3칸 이상이면 교행 구간으로 쓸 수 있다.
#  - 역: 여러 열차가 함께 머물 수 있다.
# 단선에 들어간 열차는 나갈 자리까지 미리 잡아 두므로 서로 마주 보고 멈추는 일이 생기지 않는다.

const STATION: int = 0
const SINGLE: int = 1
const DOUBLE: int = 2
const TRAIN_TILES: int = 2   # 열차 한 편성이 차지하는 칸
const GAP_TILES: int = 2     # 앞차와 띄우는 칸
const LOOP_MIN: int = 3      # 교행 구간으로 인정하는 최소 연속 복선


static func applies_to(route: Dictionary) -> bool:
	return route["mode"] == "rail" or route["mode"] == "hyperloop"


# 칸마다 역·단선·복선을 정하고, 정방향이 쓰는 복선 쪽(0 또는 1)을 정한다.
static func describe_path(eng: TycoonEngine, route: Dictionary) -> void:
	var path: Array = route["path"]
	var n: int = path.size()
	var kinds := PackedByteArray()
	var lanes := PackedByteArray()
	var ids := PackedInt32Array()
	var w: int = int(eng.state["width"])
	for i: int in range(n):
		var p := Vector2i(path[i])
		var t: Dictionary = eng.tile_at(p)
		ids.append(p.y * w + p.x)
		kinds.append(STATION if t["station_id"] != "" else (DOUBLE if int(t["rail_level"]) >= 2 else SINGLE))
		var before: int = _side(Vector2i(path[maxi(0, i - 1)]) - p)
		var after: int = _side(Vector2i(path[mini(n - 1, i + 1)]) - p)
		lanes.append(0 if before < after else 1)
	# 짧은 복선은 열차가 비켜 설 수 없으므로 단선으로 본다
	var i0: int = 0
	while i0 < n:
		if kinds[i0] != DOUBLE:
			i0 += 1
			continue
		var i1: int = i0
		while i1 < n and kinds[i1] == DOUBLE:
			i1 += 1
		var touches_stations: bool = i0 > 0 and i1 < n and kinds[i0 - 1] == STATION and kinds[i1] == STATION
		if i1 - i0 < LOOP_MIN and not touches_stations:
			for k: int in range(i0, i1):
				kinds[k] = SINGLE
		i0 = i1
	route["kinds"] = kinds
	route["lanes"] = lanes
	route["tile_ids"] = ids


static func _side(d: Vector2i) -> int:
	if d.x > 0: return 0
	if d.x < 0: return 1
	if d.y > 0: return 2
	return 3


static func _body_key(route: Dictionary, i: int, dir: int) -> int:
	var lane: int = 2
	if route["kinds"][i] == DOUBLE:
		lane = int(route["lanes"][i]) if dir > 0 else 1 - int(route["lanes"][i])
	return int(route["tile_ids"][i]) * 4 + lane


# 단선에 들어갈 때 v["ahead"]에는 나갈 교행 구간의 첫 칸을 적어 자리를 맡아 둔다.
# 다음 칸 j로 들어가도 되는지 묻고, 되면 자리를 잡는다.
static func request(eng: TycoonEngine, v: Dictionary, route: Dictionary, j: int, dir: int) -> bool:
	var kinds: PackedByteArray = route["kinds"]
	if kinds[j] == STATION:
		release(eng, v)
		return true
	for k: int in range(GAP_TILES):
		var idx: int = j + dir * k
		if idx < 0 or idx >= kinds.size() or kinds[idx] == STATION:
			break
		# 복선 끝에서는 그 너머 단선에 있는 맞은편 열차의 꼬리를 앞차로 보지 않는다
		if kinds[j] == DOUBLE and kinds[idx] == SINGLE:
			break
		var who: String = eng.occ_body.get(_body_key(route, idx, dir), "")
		if who != "" and who != v["id"]:
			return false
	if kinds[j] == SINGLE and kinds[j - dir] != SINGLE and not _reserve_run(eng, v, route, j, dir):
		return false
	_occupy(eng, v, route, j, dir)
	return true


static func _run_key(route: Dictionary, j: int, dir: int) -> String:
	var leg: int = 0
	for s: int in route["stops"]:
		if (dir > 0 and s < j) or (dir < 0 and s <= j):
			leg += 1
	return "%s:%d:%d" % [route["id"], dir, leg]


static func _reserve_run(eng: TycoonEngine, v: Dictionary, route: Dictionary, j: int, dir: int) -> bool:
	var kinds: PackedByteArray = route["kinds"]
	var key: String = _run_key(route, j, dir)
	var tiles: Array = []
	var idx: int = j
	while idx >= 0 and idx < kinds.size() and kinds[idx] == SINGLE:
		var tid: int = route["tile_ids"][idx]
		if eng.occ_run.has(tid) and eng.occ_run[tid]["k"] != key:
			return false
		tiles.append(tid)
		idx += dir
	# 나갈 곳이 교행 구간이면, 거기에 이 열차까지 들어갈 자리가 있어야 한다
	var entry: int = -1
	if idx >= 0 and idx < kinds.size() and kinds[idx] == DOUBLE:
		var lane_keys: Dictionary = {}
		var m: int = idx
		while m >= 0 and m < kinds.size() and kinds[m] == DOUBLE:
			lane_keys[_body_key(route, m, dir)] = true
			m += dir
		var ends_at_station: bool = m >= 0 and m < kinds.size() and kinds[m] == STATION
		if not ends_at_station and _trains_in(eng, lane_keys, v["id"]) >= (lane_keys.size() + 1) / (TRAIN_TILES + 1):
			return false
		entry = _body_key(route, idx, dir)
	v["run_key"] = key
	for tid: int in tiles:
		_add_run(eng, tid, key)
		v["run"].append(tid)
	if entry >= 0:
		v["ahead"].append(entry)
	return true


# 이 복선 쪽에 이미 있거나 들어오기로 한 다른 열차 수
static func _trains_in(eng: TycoonEngine, keys: Dictionary, except: String) -> int:
	var n: int = 0
	for u: Dictionary in eng.state["vehicles"]:
		if u["id"] == except:
			continue
		for k: int in (u["body"] as Array) + (u["ahead"] as Array):
			if keys.has(k):
				n += 1
				break
	return n


static func _add_run(eng: TycoonEngine, tid: int, key: String) -> void:
	if eng.occ_run.has(tid):
		eng.occ_run[tid]["n"] += 1
	else:
		eng.occ_run[tid] = {"k": key, "n": 1}


static func _drop_run(eng: TycoonEngine, tid: int) -> void:
	if eng.occ_run.has(tid):
		eng.occ_run[tid]["n"] -= 1
		if int(eng.occ_run[tid]["n"]) <= 0:
			eng.occ_run.erase(tid)


static func _occupy(eng: TycoonEngine, v: Dictionary, route: Dictionary, j: int, dir: int) -> void:
	var kinds: PackedByteArray = route["kinds"]
	var keys: Array = []
	for k: int in range(TRAIN_TILES):
		var idx: int = j - dir * k
		if idx < 0 or idx >= kinds.size() or kinds[idx] == STATION:
			break
		keys.append(_body_key(route, idx, dir))
	for old: int in v["body"]:
		if not keys.has(old) and eng.occ_body.get(old, "") == v["id"]:
			eng.occ_body.erase(old)
	for bk: int in keys:
		eng.occ_body[bk] = v["id"]
		(v["ahead"] as Array).erase(bk)
	v["body"] = keys
	var tail: int = j - dir * TRAIN_TILES
	if tail >= 0 and tail < kinds.size():
		var tid: int = route["tile_ids"][tail]
		if (v["run"] as Array).has(tid):
			(v["run"] as Array).erase(tid)
			_drop_run(eng, tid)


# 잡아 둔 자리를 모두 놓는다(역 도착, 매각, 노선 변경).
static func release(eng: TycoonEngine, v: Dictionary) -> void:
	for bk: int in v["body"]:
		if eng.occ_body.get(bk, "") == v["id"]:
			eng.occ_body.erase(bk)
	for tid: int in v["run"]:
		_drop_run(eng, tid)
	v["body"] = []
	v["ahead"] = []
	v["run"] = []


# 선로 종류만 바뀌었을 때(예: 단선을 복선으로) 달리던 열차의 자리를 새 기준으로 다시 잡는다.
static func reseat(eng: TycoonEngine, v: Dictionary, route: Dictionary) -> void:
	release(eng, v)
	var i: int = int(v["path_index"])
	var dir: int = int(v["direction"])
	if route["kinds"][i] == STATION and int(v["next"]) < 0:
		return
	var at: int = int(v["next"]) if int(v["next"]) >= 0 else i
	if route["kinds"][at] == STATION:
		return
	_occupy(eng, v, route, at, dir)
	var key: String = _run_key(route, at, dir)
	v["run_key"] = key
	var idx: int = at
	while idx >= 0 and idx < route["kinds"].size() and route["kinds"][idx] == SINGLE:
		_add_run(eng, route["tile_ids"][idx], key)
		v["run"].append(route["tile_ids"][idx])
		idx += dir


# 저장을 불러온 뒤 차량 기록에서 점유 상태를 다시 만든다.
static func rebuild(eng: TycoonEngine) -> void:
	eng.occ_body.clear()
	eng.occ_run.clear()
	for v: Dictionary in eng.state["vehicles"]:
		for bk: int in v["body"]:
			eng.occ_body[bk] = v["id"]
		for tid: int in v["run"]:
			_add_run(eng, tid, v["run_key"])
