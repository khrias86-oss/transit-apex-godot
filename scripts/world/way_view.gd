class_name WayView
extends Node3D

# 길에 딸린 구조물을 놓는다: 터널 입구, 다리, 고속도로 가드레일과 표지판. 터널 입구 자리는 땅에 구멍을 낸다.

var world: WorldBuilder3D
var _sig: int = 0
var _root: Node3D
var _curvy: Dictionary = {}
var _curvy_v: int = -1
var _crook: Dictionary = {}


func setup(wb: WorldBuilder3D) -> void:
	world = wb


func clear() -> void:
	if _root != null:
		_root.queue_free()
		_root = null
	_sig = 0


func refresh() -> void:
	var eng: TycoonEngine = world.engine
	var list: Array = []
	for t: Dictionary in eng.state["tiles"]:
		if t["tunnel"] != "" or t.get("fast_road", false) or (t["terrain"] == "water" and (t["rail_owner"] != "" or t["road_owner"] != "")):
			list.append(t)
	var sig: int = hash(list.map(func(t: Dictionary) -> Array: return [t["x"], t["y"], t["tunnel"], t["rail_level"], t.get("fast_road", false), _links(t, "road_owner"), _links(t, "rail_owner"), snappedf(world.road_y(t), 0.01), t["rail_owner"] != "" and curvy(Vector2i(t["x"], t["y"]))])) + 1
	if sig == _sig:
		return
	clear()
	_sig = sig
	_root = Node3D.new()
	add_child(_root)
	var lots: Dictionary = {}
	var cuts: Array = []
	for t: Dictionary in list:
		if t["tunnel"] != "":
			_mouths(t, lots, cuts)
		if t["terrain"] == "water":
			_bridge(t, lots)
		if t.get("fast_road", false) and t["station_id"] == "":
			_motorway(t, lots)
	world.terrain.set_cuts(cuts)
	for key: Array in lots:
		ModelPlacer.place(_root, key[0], lots[key], [], 420.0 if String(key[0]).begins_with("highway") else 0.0)


# 이어진 이웃: 1 오른쪽, 2 왼쪽, 4 아래, 8 위
func _links(t: Dictionary, field: String) -> int:
	var m: int = 0
	if t[field] == "":
		return 0
	for i: int in range(4):
		var q: Vector2i = Vector2i(t["x"], t["y"]) + SmartPathfinder.DIRS[i]
		if world.on_map(Vector2(q)):
			var n: Dictionary = world.engine.tile_at(q)
			if n[field] == t[field] or (field == "road_owner" and n[field] != ""):
				m |= 1 << i
	return m


func _put(lots: Dictionary, id: String, at: Vector3, fwd: Vector3) -> void:
	# 가까운 것끼리 묶어 거리별 모형이 자리마다 맞게 바뀌도록 한다
	var key: Array = [id, floori(at.x / 48.0), floori(at.z / 48.0)]
	(lots.get_or_add(key, []) as Array).append(Transform3D(Basis.looking_at(fwd.normalized(), Vector3.UP).scaled(Vector3.ONE * 0.25), at))


func _mouths(t: Dictionary, lots: Dictionary, cuts: Array) -> void:
	var rail: bool = t["rail_owner"] != ""
	var mask: int = _links(t, "rail_owner" if rail else "road_owner")
	for i: int in range(4):
		if (mask >> i) & 1 == 0:
			continue
		var d: Vector2i = SmartPathfinder.DIRS[i]
		var q: Vector2i = Vector2i(t["x"], t["y"]) + d
		var n: Dictionary = world.engine.tile_at(q)
		if n["tunnel"] != "":
			continue
		var id: String = ("tunnel_rail_2" if int(t["rail_level"]) >= 2 else "tunnel_rail_1") if rail else ("tunnel_highway" if t.get("fast_road", false) else "tunnel_road")
		var a: Vector3 = world.tile_center(q.x, q.y)
		var b: Vector3 = world.tile_center(t["x"], t["y"])
		a.y = world.road_y(n)
		b.y = world.road_y(t)
		var mid: Vector3 = a.lerp(b, 0.46) + Vector3(0, 0.05, 0)
		_put(lots, id, mid, a - b)
		cuts.append([mid + (a - b).normalized() * 0.5, Vector2(d.x, d.y), float(WayModels.WIDE[id]) * 0.25 + 0.36, 4.1])


func _bridge(t: Dictionary, lots: Dictionary) -> void:
	for rail: bool in [true, false]:
		var field: String = "rail_owner" if rail else "road_owner"
		if t[field] == "":
			continue
		var mask: int = _links(t, field)
		var c: Vector3 = world.tile_center(t["x"], t["y"])
		c.y = world.road_y(t) + 0.03
		if rail and curvy(Vector2i(t["x"], t["y"])):
			continue   # 휘는 자리의 다리는 선로를 따라 TrackView가 상판을 깐다
		var id: String = ("bridge_rail_2" if int(t["rail_level"]) >= 2 else "bridge_rail_1") if rail else ("bridge_highway" if t.get("fast_road", false) else "bridge_road")
		if mask in [1, 2, 3]:
			_put(lots, id, c, _slope(t, Vector2i(1, 0)))
		elif mask in [4, 8, 12]:
			_put(lots, id, c, _slope(t, Vector2i(0, 1)))
		else:
			_put(lots, "bridge_corner", c, Vector3(0, 0, 1))


# 선로가 휘거나 역으로 벌어지는 자리인가. 곧은 트러스를 놓으면 선로가 옆면을 뚫는다
func curvy(p: Vector2i) -> bool:
	if _curvy_v != world.shape_version:
		_curvy_v = world.shape_version
		_curvy.clear()
		_crook.clear()
	if not _curvy.has(p):
		_curvy[p] = _crooked(p) or _short(p)
	return _curvy[p]


func _crooked(p: Vector2i) -> bool:
	if not _crook.has(p):
		_crook[p] = _bends(p) or _strays(p)
	return _crook[p]


# 곧은 물길이 세 칸이 안 되면 트러스를 놓지 않는다. 굽은 다리 사이에 한 칸만 끼면 열차 옆구리가 스친다
func _short(p: Vector2i) -> bool:
	var d: Vector2i = Vector2i(1, 0) if _links(world.engine.tile_at(p), "rail_owner") in [1, 2, 3] else Vector2i(0, 1)
	var n: int = 1
	for s: int in [-1, 1]:
		for k: int in range(1, 3):
			var q: Vector2i = p + d * s * k
			if not world.on_map(Vector2(q)) or world.engine.tile_at(q)["terrain"] != "water" or world.engine.tile_at(q)["rail_owner"] == "" or _crooked(q):
				break
			n += 1
	return n < 3


# 실제 선로가 칸의 가운데 줄에서 0.8m 넘게 비켜 지나는가. 굽이를 부드럽게 펴느라 몇 칸 떨어진 곳까지 휘기도 한다
func _strays(p: Vector2i) -> bool:
	var id: int = p.y * world._grid_w + p.x
	var c: Vector3 = world.tile_center(p.x, p.y)
	var flat: bool = _links(world.engine.tile_at(p), "rail_owner") in [1, 2, 3]
	for r: Dictionary in world.engine.state["routes"]:
		if r["mode"] != "rail" or not r.has("tile_ids"):
			continue
		var i: int = (r["tile_ids"] as PackedInt32Array).find(id)
		if i < 0:
			continue
		var lp: LanePath = world.tracks.lane_of(r)
		var mid: float = lp.dist_at(float(i))
		for k: float in [-2.0, -1.0, 0.0, 1.0, 2.0]:
			var off: Vector3 = lp.at(clampf(mid + k, 0.0, lp.length)) - c
			if absf(off.z if flat else off.x) > 0.12:
				return true
	return false


func _bends(p: Vector2i) -> bool:
	var mask: int = _links(world.engine.tile_at(p), "rail_owner")
	var d: Vector2i = Vector2i(1, 0) if mask in [1, 2, 3] else (Vector2i(0, 1) if mask in [4, 8, 12] else Vector2i.ZERO)
	if d == Vector2i.ZERO:
		return true
	for k: int in [-2, -1, 1, 2]:
		var q: Vector2i = p + d * k
		if not world.on_map(Vector2(q)):
			continue
		var t: Dictionary = world.engine.tile_at(q)
		if t["rail_owner"] == "":
			continue
		if t["station_id"] != "":
			if absi(k) == 1:
				return true
		elif not _links(t, "rail_owner") in [1, 2, 3, 4, 8, 12]:
			return true
	return false


# 칸을 지나는 길의 방향(오르내림 포함)
func _slope(t: Dictionary, d: Vector2i) -> Vector3:
	var ys: Array = []
	for s: int in [-1, 1]:
		var q: Vector2i = Vector2i(t["x"], t["y"]) + d * s
		ys.append(world.road_y(world.engine.tile_at(q)) if world.on_map(Vector2(q)) and world._way_y.has(q.y * world._grid_w + q.x) else world.road_y(t))
	return Vector3(d.x * 8.0, float(ys[1]) - float(ys[0]), d.y * 8.0)


func _motorway(t: Dictionary, lots: Dictionary) -> void:
	var mask: int = _links(t, "road_owner")
	if mask != 3 and mask != 12:
		return
	var d: Vector2i = Vector2i(1, 0) if mask == 3 else Vector2i(0, 1)
	for s: int in [-1, 1]:
		if not world.engine.tile_at(Vector2i(t["x"], t["y"]) + d * s).get("fast_road", false):
			return
	var c: Vector3 = world.tile_center(t["x"], t["y"])
	c.y = world.road_y(t) + RoadView.LIFT
	_put(lots, "highway_barrier", c, _slope(t, d))
	if (int(t["x"]) * d.x + int(t["y"]) * d.y) % 7 == 3 and t["tunnel"] == "":
		_put(lots, "highway_sign", c, Vector3(d.x, 0, d.y))
