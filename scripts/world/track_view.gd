class_name TrackView
extends Node3D

# 철길. 노선이 지나는 길을 곡선으로 만들어 도상·침목·레일을 세운다. 차량도 같은 곡선(lane_of)을 달린다.
# 여러 노선이 함께 쓰는 구간은 한 번만 그린다.

const GAUGE: float = 0.18         # 궤간의 절반(1.435m ÷ 2 × 0.25)
const DOUBLE_SEP: float = 0.56    # 복선에서 노선 중심까지(두 선로 간격 4.5m)
const RAIL_TOP: float = 0.1125    # 노선 높이에서 레일 윗면까지(0.45m)
const BEND: float = 2.6           # 철길이 도는 반경(칸)
const PIECE: float = 24.0         # 한 덩어리로 묶는 길이(화면 단위)

var world: WorldBuilder3D
var lanes: Dictionary = {}        # 노선 id → LanePath
var _sig: Dictionary = {}
var _nodes: Dictionary = {}       # 노선 id → Node3D
var _owner: Dictionary = {}       # 구간 열쇠 → 노선 id
var _skipped: Dictionary = {}     # 구간 열쇠 → {노선 id}
var _seen_keys: Dictionary = {}   # 노선 id → 지나는 구간 열쇠(빠진 곳을 찾는 데 쓴다)
var _active_continents: Dictionary = {}
var _overview_proxy_all: bool = false
var _pending_routes: Array[Dictionary] = []
var _ballast: ShaderMaterial
var _sleeper: Mesh
var _wood: Mesh
var _alloy: Mesh
var _wire_mat: StandardMaterial3D


# 역 승강장 번호 → 노선 중심에서의 옆 거리. 0·1번은 가운데 두 줄, 2번부터는 승강장 너머로 번갈아 놓인다.
static func slot_offset(no: int) -> float:
	var side: float = 1.0 if no % 2 == 0 else -1.0
	return side * [0.56, 2.45, 3.60, 5.49][mini(no / 2, 3)]


func setup(wb: WorldBuilder3D) -> void:
	world = wb
	_ballast = ShaderMaterial.new()
	_ballast.shader = load("res://shaders/ballast.gdshader")
	_ballast.set_shader_parameter("noise", ModelLib.noise())
	_wood = _tie(Color("#5d4a38"), 0.9)
	_alloy = _tie(Color("#8d949c"), 0.55)
	_sleeper = _wood
	_wire_mat = StandardMaterial3D.new()
	_wire_mat.albedo_color = Color("#3a4a44")
	_wire_mat.metallic = 0.8
	_wire_mat.roughness = 0.4


# 침목 하나. 지구에서는 나무, 달과 화성에서는 회색 합성재(나무를 실어 나를 까닭이 없다)
static func _tie(c: Color, rough: float) -> Mesh:
	var k := MeshKit.new(1)
	k.paint(c, rough, 0.0, 0.6).box(Vector3(2.6, 0.2, 0.26), Vector3(0, 0.0, 0), 0.02)
	for s: float in [-0.72, 0.72]:
		k.iron().box(Vector3(0.34, 0.05, 0.2), Vector3(s, 0.115, 0), 0.0)
	return k.commit()


func clear() -> void:
	var land: String = "" if world == null or world.engine == null else String(world.engine.state["config"].get("preset", ""))
	_sleeper = _alloy if land in ["moon", "mars"] else _wood
	_ballast.set_shader_parameter("rust", 0.0 if land in ["moon", "mars"] else 1.0)
	_ballast.set_shader_parameter("stone_a", {"moon": Color("#77787c"), "mars": Color("#8f6248")}.get(land, Color(0.47, 0.44, 0.40)))
	_ballast.set_shader_parameter("stone_b", {"moon": Color("#4b4c50"), "mars": Color("#5e3d2c")}.get(land, Color(0.30, 0.275, 0.25)))
	for c: Node in get_children():
		c.queue_free()
	lanes.clear(); _sig.clear(); _nodes.clear(); _owner.clear(); _skipped.clear(); _seen_keys.clear()
	_pending_routes.clear()


func set_active_continents(active_ids: Dictionary, overview_only: bool = false) -> void:
	_active_continents = active_ids.duplicate()
	_overview_proxy_all = overview_only
	if world == null or world.engine == null or world.engine.state.is_empty():
		return
	queue_refresh()


func _route_in_active(r: Dictionary) -> bool:
	if world == null or world.engine == null or not Continents.is_expanded(world.engine.state):
		return true
	if _overview_proxy_all:
		return false
	if _active_continents.is_empty():
		return true
	var path: Array = r.get("path", [])
	if path.is_empty():
		return false
	var step: int = maxi(1, path.size() / 6)
	for i: int in range(0, path.size(), step):
		var cid: String = Continents.continent_of(world.engine.state, Vector2i(path[i]))
		if cid == "" or _active_continents.has(cid):
			return true
	var last_cid: String = Continents.continent_of(world.engine.state, Vector2i(path[-1]))
	return last_cid == "" or _active_continents.has(last_cid)


func _prepare_dirty() -> Array:
	var eng: TycoonEngine = world.engine
	var alive: Dictionary = {}
	var dirty: Dictionary = {}
	for r: Dictionary in _all_paths():
		if not _route_in_active(r):
			continue
		alive[r["id"]] = r
		var plats: Array = []
		for sid: String in r["station_ids"]:
			var st: Dictionary = eng._find_station(sid)
			plats.append([sid, Traffic.platform_count(st)] if not st.is_empty() else [])
		var sig: int = hash([r["path"], r["kinds"], plats, eng.state["era"] if int(eng.state["era"]) < 2 else 2, world.track_height_sig(r["path"]), r.get("fast", [])])
		if _sig.get(r["id"], 0) != sig or not _nodes.has(r["id"]):
			_sig[r["id"]] = sig
			dirty[r["id"]] = true
	# 다시 그릴 노선이 그려 주던 구간은 함께 쓰던 노선이 이어받아야 한다. 이어받는 노선도 다시 그리므로 끝까지 따라간다
	var queue: Array = _nodes.keys().filter(func(rid: String) -> bool: return not alive.has(rid) or dirty.has(rid))
	var held: Dictionary = {}
	if not queue.is_empty():
		for key: Variant in _owner:
			(held.get_or_add(_owner[key], []) as Array).append(key)
	while not queue.is_empty():
		var rid: String = queue.pop_back()
		if not _nodes.has(rid):
			continue
		if is_instance_valid(_nodes[rid]):
			_nodes[rid].queue_free()
		_nodes.erase(rid)
		for key: Variant in held.get(rid, []):
			_owner.erase(key)
			for other: String in (_skipped.get(key, {}) as Dictionary).keys():
				if alive.has(other) and not dirty.has(other):
					dirty[other] = true
					queue.append(other)
			_skipped.erase(key)
		if not alive.has(rid):
			_sig.erase(rid)
			# 먼 대륙으로 언로드된 실제 노선의 lane 곡선은 차량 위치 계산에 쓰일 수 있으므로 유지한다
			if String(rid).begins_with("loose_") or eng._find_route(rid).is_empty():
				lanes.erase(rid)
	var out: Array[Dictionary] = []
	for rid: String in dirty:
		out.append(alive[rid])
	return out


func queue_refresh() -> void:
	_pending_routes = _prepare_dirty()


func step_stream(budget_us: int = 2000) -> bool:
	if _pending_routes.is_empty():
		return false
	var t0: int = Time.get_ticks_usec()
	while not _pending_routes.is_empty():
		var r: Dictionary = _pending_routes.pop_front()
		if not _route_in_active(r):
			continue
		_build(r)
		if Time.get_ticks_usec() - t0 >= budget_us:
			return true
	return false


func pending_count() -> int:
	return _pending_routes.size()


# 바뀐 노선만 다시 만든다.
func refresh() -> void:
	for r: Dictionary in _prepare_dirty():
		_build(r)
	_pending_routes.clear()


# 노선이 아직 없는 선로도 보이도록, 노선이 지나지 않는 칸은 이웃끼리 이어 임시 길로 만든다.
func all_paths() -> Array:
	return _all_paths()


func _all_paths() -> Array:
	var eng: TycoonEngine = world.engine
	var out: Array = []
	var covered: Dictionary = {}
	for r: Dictionary in eng.state["routes"]:
		if r["mode"] == "rail" and (r["path"] as Array).size() > 1 and r.has("kinds"):
			out.append(r)
			for i: int in range((r["path"] as Array).size() - 1):
				covered[_link(r["path"][i], r["path"][i + 1])] = true
	var w: int = eng.state["width"]
	var h: int = int(eng.state["height"])
	var tiles: Array = eng.state["tiles"]
	var scan_rects: Array[Rect2i] = []
	if Continents.is_expanded(eng.state):
		if _overview_proxy_all:
			return out
		for c: Dictionary in eng.state.get("continents", []):
			if _active_continents.is_empty() or _active_continents.has(String(c["id"])):
				scan_rects.append(c["rect"] as Rect2i)
	else:
		scan_rects.append(Rect2i(0, 0, w, h))
	for sr: Rect2i in scan_rects:
		for ty: int in range(sr.position.y, sr.end.y):
			var row_off: int = ty * w
			for tx: int in range(sr.position.x, sr.end.x):
				var t: Dictionary = tiles[row_off + tx]
				if t["rail_owner"] == "" or int(t["rail_level"]) > 2:
					continue
				var p := Vector2i(tx, ty)
				for d: Vector2i in [Vector2i(1, 0), Vector2i(0, 1)]:
					var q: Vector2i = p + d
					if q.x >= w or q.y >= h or covered.has(_link(Vector2(p), Vector2(q))):
						continue
					var n: Dictionary = eng.tile_at(q)
					if n["rail_owner"] != t["rail_owner"] or not SmartPathfinder.step_ok(t, n, d):
						continue
					# 양쪽이 이미 노선에 들어 있으면 나란한 두 선로일 뿐이다
					if t["station_id"] != "" and t["station_id"] == n["station_id"]:
						pass
					elif _on_route(covered, p) and _on_route(covered, q):
						continue
					var chain: Array = [Vector2(p), Vector2(q)]
					covered[_link(chain[0], chain[1])] = true
					_extend(eng, chain, covered, d)
					var kinds := PackedByteArray()
					for c_pt: Vector2 in chain:
						var ct: Dictionary = eng.tile_at(Vector2i(c_pt))
						kinds.append(Traffic.STATION if ct["station_id"] != "" else (Traffic.DOUBLE if int(ct["rail_level"]) == 2 else Traffic.SINGLE))
					out.append({"id": "loose_%s" % str(chain[0]), "mode": "rail", "path": chain, "kinds": kinds, "station_ids": [], "stops": []})
	return out


func _extend(eng: TycoonEngine, chain: Array, covered: Dictionary, d: Vector2i) -> void:
	while chain.size() < 400:
		var p := Vector2i(chain[-1])
		var moved: bool = false
		for e: Vector2i in [d, Vector2i(d.y, d.x), Vector2i(-d.y, -d.x)]:
			var q: Vector2i = p + e
			if q.x < 0 or q.y < 0 or q.x >= int(eng.state["width"]) or q.y >= int(eng.state["height"]) or covered.has(_link(Vector2(p), Vector2(q))):
				continue
			var a: Dictionary = eng.tile_at(p)
			var b: Dictionary = eng.tile_at(q)
			if b["rail_owner"] != a["rail_owner"] or int(b["rail_level"]) > 2 or not SmartPathfinder.step_ok(a, b, e):
				continue
			covered[_link(Vector2(p), Vector2(q))] = true
			chain.append(Vector2(q))
			d = e
			moved = true
			break
		if not moved:
			return


static func _on_route(covered: Dictionary, p: Vector2i) -> bool:
	for d: Vector2i in SmartPathfinder.DIRS:
		if covered.has(_link(Vector2(p), Vector2(p + d))):
			return true
	return false


static func _link(a: Vector2, b: Vector2) -> Vector4:
	return Vector4(a.x, a.y, b.x, b.y) if a.x < b.x or (a.x == b.x and a.y < b.y) else Vector4(b.x, b.y, a.x, a.y)


# 노선의 곡선. 끝 역은 승강장 끝까지 곡선을 늘려 두어 긴 열차가 승강장 안에 통째로 선다.
func lane_of(route: Dictionary) -> LanePath:
	if lanes.has(route["id"]):
		return lanes[route["id"]]
	var path: Array = (route["path"] as Array).duplicate()
	var kinds: PackedByteArray = route["kinds"]
	var lead: int = 0
	for at_start: bool in [true, false]:
		var end: Vector2 = path[0] if at_start else path[-1]
		var inward: Vector2 = (path[1] - path[0]) if at_start else (path[-2] - path[-1])
		if (kinds[0] if at_start else kinds[-1]) != Traffic.STATION:
			continue
		var sid: String = world.engine.tile_at(Vector2i(end))["station_id"]
		var q: Vector2 = end - inward
		while world.on_map(q) and world.engine.tile_at(Vector2i(q))["station_id"] == sid:
			if at_start:
				path.push_front(q)
				lead += 1
			else:
				path.push_back(q)
			q -= inward
	var keep := PackedByteArray()
	for p: Vector2 in path:
		keep.append(1 if world.engine.tile_at(Vector2i(p))["station_id"] != "" else 0)
	var lp: LanePath = LanePath.build(path, world.track_heights(path), world.grid_flat, BEND, keep, lead, world.built_on)
	lanes[route["id"]] = lp
	return lp


# 노선 중심에서 이 열차의 선로까지 옆 거리(+는 칸 번호가 커지는 쪽을 보고 오른쪽).
# travel: 1이면 정방향. slot: 맡은 승강장(없으면 -1).
func side_at(route: Dictionary, lp: LanePath, s: float, travel: float, slot_of: Callable) -> float:
	var m: float = lp.index_at(s)
	var kinds: PackedByteArray = route["kinds"]
	var n: int = kinds.size()
	var i: int = clampi(floori(m), 0, n - 1)
	var j: int = mini(i + 1, n - 1)
	var line: float = lerpf(_sep(kinds[i]), _sep(kinds[j]), smoothstep(0.0, 1.0, clampf(m - float(i), 0.0, 1.0))) * travel
	# 앞뒤에서 가장 가까운 역의 승강장 쪽으로 부채꼴로 벌어진다. 두 역이 가까우면 둘을 섞어 중간에서 튀지 않게 한다
	var lo: int = -1
	var hi: int = -1
	for k: int in range(clampi(floori(m), 0, n - 1), maxi(-1, i - 3), -1):
		if kinds[k] == Traffic.STATION:
			lo = k
			break
	for k: int in range(clampi(ceili(m), 0, n - 1), mini(n, j + 3)):
		if kinds[k] == Traffic.STATION:
			hi = k
			break
	if lo >= 0 and hi >= 0 and hi - lo <= 1:
		# 역 안
		var at: int = lo if m - float(lo) < float(hi) - m else hi
		return slot_offset(slot_of.call(at)) * _facing(route, lp, at)
	var sum: float = 0.0
	var pull: float = 0.0
	for at: int in [lo, hi]:
		if at < 0:
			continue
		var w: float = 1.0 - smoothstep(0.5, 2.6, absf(clampf(m, 0.0, float(n - 1)) - float(at)))
		sum += w
		pull += w * slot_offset(slot_of.call(at)) * _facing(route, lp, at)
	return line if sum <= 0.0 else (pull + line * maxf(0.0, 1.0 - sum)) / maxf(1.0, sum)


# 승강장 번호는 역에 붙어 있다. 노선이 반대쪽에서 들어오면 왼쪽과 오른쪽이 뒤바뀌므로 역 기준으로 맞춘다.
# (이렇게 하지 않으면 서로 다른 노선의 두 열차가 같은 선로에 겹쳐 선다)
static func _facing(route: Dictionary, lp: LanePath, at: int) -> float:
	# 역 안에서도 선로는 다음 길 쪽으로 휘기 시작하므로, 휘기 전의 칸 방향으로 정한다
	var path: Array = route["path"]
	var kinds: PackedByteArray = route["kinds"]
	var d := Vector2.ZERO
	if at + 1 < path.size() and kinds[at + 1] == Traffic.STATION:
		d = Vector2(path[at + 1]) - Vector2(path[at])
	elif at > 0 and kinds[at - 1] == Traffic.STATION:
		d = Vector2(path[at]) - Vector2(path[at - 1])
	else:
		var a: Vector3 = lp.ahead(lp.dist_at(float(at)))
		d = Vector2(a.x, a.z)
	return 1.0 if (d.x if absf(d.x) > absf(d.y) else d.y) >= 0.0 else -1.0


static func _sep(kind: int) -> float:
	return DOUBLE_SEP if kind == Traffic.DOUBLE else 0.0


func _build(route: Dictionary) -> void:
	lanes.erase(route["id"])
	_seen_keys.erase(route["id"])
	var lp: LanePath = lane_of(route)
	var root := Node3D.new()
	add_child(root)
	_nodes[route["id"]] = root
	if lp.length < 0.5:
		return
	var kinds: PackedByteArray = route["kinds"]
	var strings: Array = []   # [옆 거리 함수, 시작 s, 끝 s]
	# 본선: 단선 한 줄 또는 복선 두 줄. 역 안은 승강장마다 한 줄씩.
	var most: int = 1
	for k: int in range(kinds.size()):
		if kinds[k] == Traffic.STATION:
			var st: Dictionary = world.engine._find_station(world.engine.tile_at(Vector2i(route["path"][k]))["station_id"])
			most = maxi(most, Traffic.platform_count(st) + 1 if not st.is_empty() else 1)
	for travel: int in [1, -1]:
		for no: int in range(most):
			strings.append([travel, no])
	var lots: Dictionary = {}
	var count: int = maxi(1, ceili(lp.length / 1.0))
	for string: Array in strings:
		var travel: int = string[0]
		var no: int = string[1]
		var prev: Array = []
		for q: int in range(count + 1):
			var s: float = minf(lp.length, float(q))
			var d: float = side_at(route, lp, s, travel, func(k: int) -> int: return mini(no, _last_slot(route, k)))
			var r: Vector3 = lp.right(s)
			var here: Array = [lp.at(s) + r * d, r, s]
			if q > 0:
				_segment(route, prev, here, lots)
			prev = here
	for key: Variant in lots:
		_commit(root, lots[key])
	_wires(route, lp, root)


func _last_slot(route: Dictionary, k: int) -> int:
	var st: Dictionary = world.engine._find_station(world.engine.tile_at(Vector2i(route["path"][k]))["station_id"])
	return Traffic.platform_count(st) if not st.is_empty() else 1


func _segment(route: Dictionary, a: Array, b: Array, lots: Dictionary) -> void:
	var mid: Vector3 = (a[0] + b[0]) * 0.5
	var key := Vector3i((mid * 6.0).round())
	key.y = 0
	(_seen_keys.get_or_add(route["id"], []) as Array).append(key)
	if _owner.has(key):
		if _owner[key] != route["id"]:
			_skipped.get_or_add(key, {})[route["id"]] = true
		return
	_owner[key] = route["id"]
	var cell := Vector2i(floori(mid.x / PIECE), floori(mid.z / PIECE))
	var lot: Dictionary = lots.get_or_add(cell, {"bed": SurfaceTool.new(), "rail": SurfaceTool.new(), "ties": [], "n": 0})
	if int(lot["n"]) == 0:
		(lot["bed"] as SurfaceTool).begin(Mesh.PRIMITIVE_TRIANGLES)
		(lot["rail"] as SurfaceTool).begin(Mesh.PRIMITIVE_TRIANGLES)
	lot["n"] += 1
	var pa: Vector3 = a[0]
	var pb: Vector3 = b[0]
	var ra: Vector3 = a[1]
	var rb: Vector3 = b[1]
	# 고속선로는 자갈 대신 콘크리트 판 위에 놓인다
	var gt: Vector2i = world.world_to_grid(mid)
	var slab: float = 1.0 if world.engine.tile_at(gt).get("fast_rail", false) else 0.0
	# 도상: 윗면 폭 3.4m, 비탈. 아래쪽은 땅속까지 내려 틈을 막는다
	var bed: SurfaceTool = lot["bed"]
	var prof: Array = [[-0.82, -0.32, 0.0], [-0.44, 0.035, 0.0], [-0.25, 0.05, 0.6], [0.25, 0.05, 0.6], [0.44, 0.035, 0.0], [0.82, -0.32, 0.0]]
	for i: int in range(prof.size() - 1):
		var p0: Array = prof[i]
		var p1: Array = prof[i + 1]
		var nrm := Vector3(0, 1, 0) if i in [1, 2, 3] else (ra * (-1.0 if i == 0 else 1.0) * 0.6 + Vector3(0, 0.8, 0)).normalized()
		_quad(bed, pa + ra * p0[0] + Vector3(0, p0[1], 0), pa + ra * p1[0] + Vector3(0, p1[1], 0), pb + rb * p1[0] + Vector3(0, p1[1], 0), pb + rb * p0[0] + Vector3(0, p0[1], 0), nrm, Color(p0[2], slab, 0), Color(p1[2], slab, 0))
	if world.engine.tile_at(gt)["terrain"] == "water" and world.way_view.curvy(gt):
		_deck(bed, a, b, _alone(gt))
	# 레일: 머리·허리·바닥
	var rail: SurfaceTool = lot["rail"]
	for side: float in [-GAUGE, GAUGE]:
		var head := Color(0.72, 0.74, 0.77)
		var web := Color(0.30, 0.20, 0.14)
		var hw: float = 0.010
		_strip(rail, pa, ra, pb, rb, side - hw, RAIL_TOP, side + hw, RAIL_TOP, Vector3.UP, head, 0.18, 0.95)
		_strip(rail, pa, ra, pb, rb, side + hw, RAIL_TOP, side + hw, 0.085, ra, web, 0.7, 0.3)
		_strip(rail, pa, ra, pb, rb, side - hw, 0.085, side - hw, RAIL_TOP, -ra, web, 0.7, 0.3)
		_strip(rail, pa, ra, pb, rb, side + hw, 0.085, side + 0.019, 0.072, (ra + Vector3.UP).normalized(), web, 0.8, 0.2)
		_strip(rail, pa, ra, pb, rb, side - 0.019, 0.072, side - hw, 0.085, (-ra + Vector3.UP).normalized(), web, 0.8, 0.2)
	# 침목 간격 0.62m
	var run: Vector3 = pb - pa
	var n: int = maxi(1, roundi(run.length() / 0.156)) if slab < 0.5 else 0
	for i: int in range(n):
		var u: float = (float(i) + 0.5) / float(n)
		var f: Vector3 = run.normalized()
		var r: Vector3 = ra.lerp(rb, u).normalized()
		lot["ties"].append(Transform3D(Basis(r, r.cross(-f).normalized() if r.cross(-f).y > 0.0 else -r.cross(-f).normalized(), -f).orthonormalized().scaled(Vector3.ONE * 0.25), pa.lerp(pb, u) + Vector3(0, 0.048, 0)))


# 선로가 한 줄뿐인 자리인가. 복선이나 역 앞에서는 난간 턱이 옆 선로를 가로지른다
func _alone(p: Vector2i) -> bool:
	if int(world.engine.tile_at(p)["rail_level"]) >= 2:
		return false
	for d: Vector2i in SmartPathfinder.DIRS:
		for i: int in range(1, 5):
			if world.on_map(Vector2(p + d * i)) and world.engine.tile_at(p + d * i)["station_id"] != "":
				return false
	return true


# 물 위에서 휘는 다리: 콘크리트 상판, 난간 턱, 교각
func _deck(st: SurfaceTool, a: Array, b: Array, kerb: bool) -> void:
	var pa: Vector3 = a[0]
	var pb: Vector3 = b[0]
	var ra: Vector3 = a[1]
	var rb: Vector3 = b[1]
	var col := Color(0.0, 1.0, 0.0)
	var k: float = 0.12 if kerb else -0.02
	var edge: Array = [[-0.70, -0.62], [-0.96, -0.16], [-0.96, k], [-0.88, k], [-0.88, -0.021], [0.88, -0.021], [0.88, k], [0.96, k], [0.96, -0.16], [0.70, -0.62], [-0.70, -0.62]]
	for i: int in range(edge.size() - 1):
		var p: Array = edge[i]
		var q: Array = edge[i + 1]
		var d := Vector2(float(q[0]) - float(p[0]), float(q[1]) - float(p[1])).normalized()
		var n: Vector3 = (ra * -d.y + Vector3.UP * d.x).normalized()
		_quad(st, pa + ra * float(p[0]) + Vector3(0, p[1], 0), pa + ra * float(q[0]) + Vector3(0, q[1], 0), pb + rb * float(q[0]) + Vector3(0, q[1], 0), pb + rb * float(p[0]) + Vector3(0, p[1], 0), n, col, col)
	if int(a[2]) % 6 == 3:
		var f: Vector3 = (pb - pa).normalized() * 0.28
		var r: Vector3 = ra * 0.52
		var top: Vector3 = pa + Vector3(0, -0.60, 0)
		var foot := Vector3(0, -2.4, 0)
		var c: Array = [top - r - f, top + r - f, top + r + f, top - r + f]
		for i: int in range(4):
			var u: Vector3 = c[i]
			var v: Vector3 = c[(i + 1) % 4]
			_quad(st, u, v, v + foot, u + foot, ((u + v) * 0.5 - top).normalized(), col, col)


static func _strip(st: SurfaceTool, pa: Vector3, ra: Vector3, pb: Vector3, rb: Vector3, x0: float, y0: float, x1: float, y1: float, n: Vector3, c: Color, rough: float, metal: float) -> void:
	st.set_uv(Vector2(rough, metal))
	st.set_uv2(Vector2(0.0, 0.1))
	_quad(st, pa + ra * x0 + Vector3(0, y0, 0), pa + ra * x1 + Vector3(0, y1, 0), pb + rb * x1 + Vector3(0, y1, 0), pb + rb * x0 + Vector3(0, y0, 0), n, c, c)


static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, ca: Color, cb: Color) -> void:
	st.set_normal(n)
	var flip: bool = (b - a).cross(d - a).dot(n) > 0.0
	var pts: Array = [[a, ca], [b, cb], [c, cb], [a, ca], [c, cb], [d, ca]] if not flip else [[a, ca], [c, cb], [b, cb], [a, ca], [d, ca], [c, cb]]
	for p: Array in pts:
		st.set_color(p[1])
		st.add_vertex(p[0])


func _commit(root: Node3D, lot: Dictionary) -> void:
	var bed := MeshInstance3D.new()
	bed.mesh = (lot["bed"] as SurfaceTool).commit()
	bed.material_override = _ballast
	bed.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(bed)
	var rail := MeshInstance3D.new()
	rail.mesh = (lot["rail"] as SurfaceTool).commit()
	rail.material_override = ModelLib.material()
	rail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rail.visibility_range_end = 260.0
	root.add_child(rail)
	var ties: Array = lot["ties"]
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = _sleeper
	mm.instance_count = ties.size()
	for i: int in range(ties.size()):
		mm.set_instance_transform(i, ties[i])
		mm.set_instance_color(i, Color.WHITE)
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = ModelLib.material()
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end = 95.0
	root.add_child(node)


func _track_near(p: Vector3) -> bool:
	var c := Vector3i((p * 6.0).round())
	for x: int in range(-3, 4):
		for z: int in range(-3, 4):
			if _owner.has(Vector3i(c.x + x, 0, c.z + z)):
				return true
	var g: Vector2i = world.world_to_grid(p)
	return world.on_map(Vector2(g)) and world.engine.tile_at(g)["road_owner"] != ""


# 전차선. 1975년부터 기둥과 전선이 선다.
func _wires(route: Dictionary, lp: LanePath, root: Node3D) -> void:
	if int(world.engine.state["era"]) < 2 or String(route["id"]).begins_with("loose"):
		return
	var kinds: PackedByteArray = route["kinds"]
	var poles: Array = []
	var gates: Array = []
	var lines: Dictionary = {}         # 구역마다 한 조각. 하나로 두면 긴 노선의 한가운데에서만 보인다
	var none := func(_k: int) -> int: return 0
	for travel: int in [1, -1]:
		var prev := Vector3.INF
		for q: int in range(ceili(lp.length / 1.5) + 1):
			var s: float = minf(lp.length, float(q) * 1.5)
			var p: Vector3 = lp.at(s) + lp.right(s) * side_at(route, lp, s, travel, none) + Vector3(0, 1.50, 0)
			if prev != Vector3.INF:
				var f: Vector3 = (p - prev).normalized()
				var r: Vector3 = f.cross(Vector3.UP).normalized() * 0.006
				var cell := Vector2i(floori(p.x / ModelPlacer.PIECE), floori(p.z / ModelPlacer.PIECE))
				if not lines.has(cell):
					lines[cell] = SurfaceTool.new()
					(lines[cell] as SurfaceTool).begin(Mesh.PRIMITIVE_TRIANGLES)
				var st: SurfaceTool = lines[cell]
				_quad(st, prev - r, prev + r, p + r, p - r, Vector3.UP, Color.WHITE, Color.WHITE)
				_quad(st, prev - Vector3(0, 0.006, 0), prev + Vector3(0, 0.006, 0), p + Vector3(0, 0.006, 0), p - Vector3(0, 0.006, 0), f.cross(Vector3.UP), Color.WHITE, Color.WHITE)
			prev = p
	for q: int in range(1, int(lp.length / 12.0)):
		var s: float = float(q) * 12.0
		var i: int = clampi(roundi(lp.index_at(s)), 0, kinds.size() - 1)
		if kinds[i] == Traffic.STATION:
			continue
		var key := Vector3i((lp.at(s) * 0.25).round())
		if _owner.has([key, "pole"]):
			continue
		_owner[[key, "pole"]] = route["id"]
		var f: Vector3 = lp.ahead(s)
		f.y = 0.0
		var b := Basis.looking_at(f.normalized(), Vector3.UP).scaled(Vector3.ONE * 0.25)
		if kinds[i] == Traffic.DOUBLE:
			gates.append(Transform3D(b, lp.at(s)))
			continue
		# 기둥은 오른쪽에 세우고, 그 자리에 다른 선로가 지나면 왼쪽에, 거기도 막히면 세우지 않는다
		for side: float in [1.0, -1.0]:
			if not _track_near(lp.at(s) + lp.right(s) * side * 0.725):
				poles.append(Transform3D(b if side > 0.0 else b.rotated(Vector3.UP, PI), lp.at(s)))
				break
	for st: SurfaceTool in lines.values():
		var wire := MeshInstance3D.new()
		wire.mesh = st.commit()
		wire.material_override = _wire_mat
		wire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		wire.visibility_range_end = 120.0
		root.add_child(wire)
	for pair: Array in [["catenary_mast", poles], ["catenary_portal", gates]]:
		ModelPlacer.place(root, pair[0], pair[1], [], 160.0)


# 시험용: 모든 노선의 모든 구간을 누군가 그리고 있는가. 빠진 구간 수를 돌려준다
func missing() -> int:
	var bad: int = 0
	for rid: String in _nodes:
		for key: Vector3i in _seen_keys.get(rid, []):
			if not _owner.has(key) or not _nodes.has(_owner[key]):
				bad += 1
	return bad
