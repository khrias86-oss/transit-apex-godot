class_name Wildlife
extends Node3D

# 들과 바다의 움직임: 바닷가를 도는 갈매기, 천천히 도는 돛단배와 고깃배, 풀밭의 소와 양, 하늘의 열기구.
# 보기만 하는 것이라 게임 규칙과는 상관없다.
# 50×50 구역 단위로 나누어 활성 대륙만 만들고, 건설이 일어나도 영향받은 구역만 다시 훑는다.

const REACH: float = 170.0
const SECTOR_TILES: int = 50      # 150 지도는 3×3, 300 대륙 지도는 6×6 구역(대륙 경계 150에 정확히 맞물림)
# 시대마다 다른 배. 큰 배는 사방 네 칸이 바다인 곳에서만 넓게 돈다
const SMALL: Dictionary = {1: ["sailboat_a", "fishboat_a", "rowboat_a", "trawler_a"], 2: ["sailboat_a", "yacht_a", "fishboat_a", "trawler_a", "rowers_a"], 3: ["yacht_a", "yacht_b", "trawler_a", "sailboat_a", "rowers_a"], 4: ["yacht_a", "yacht_b", "yacht_b", "sailboat_a", "trawler_a"]}
const BIG: Dictionary = {1: ["steamer_a", "oldship_a", "tug_a"], 2: ["tug_a", "barge_a", "steamer_a"], 3: ["cruise_a", "barge_a", "tug_a"], 4: ["cruise_a", "barge_a", "oldship_a"]}
const TIGHT: Dictionary = {"cruise_a": 0.12, "barge_a": 0.18, "steamer_a": 0.18, "oldship_a": 0.18, "tug_a": 0.20}   # 우리 회사 배와 같은 비율로 줄인다
const CELL: int = 9               # 이만한 칸마다 하나씩 살펴본다
const SEA_STEP: int = 10

var world: WorldBuilder3D
var _sectors: Dictionary = {}     # Vector2i(sx, sy) → {node: Node3D, spots: Array, tiles: Array[Vector2i], route_sig: int}
var _pending: Array[Vector2i] = []
var _active_continents: Dictionary = {}
var _overview_proxy_all: bool = false
var _nodes: Array[Node] = []
var _sets: Dictionary = {}
var _t: float = 0.0
var _base_sig: int = 0
var _infra_sig: int = -1
var _skip: bool = false
var _cached_used: Dictionary = {}
var _cached_station_near: Dictionary = {}
var _cache_infra_sig: int = -1

# 성능 측정 및 시험용 카운터
var sector_scout_count: int = 0
var last_infra_check_ms: float = 0.0
var last_sector_ms: float = 0.0


func setup(wb: WorldBuilder3D) -> void:
	world = wb


func clear() -> void:
	for s: Vector2i in _sectors:
		var rec: Dictionary = _sectors[s]
		if is_instance_valid(rec["node"]):
			(rec["node"] as Node3D).queue_free()
	_sectors.clear()
	_pending.clear()
	_base_sig = 0
	_infra_sig = -1
	_cache_infra_sig = -1
	_cached_used.clear()
	_cached_station_near.clear()
	for node: Node in _nodes:
		if is_instance_valid(node):
			node.queue_free()
	_nodes.clear()
	_sets.clear()


func active_sector_count() -> int:
	return _sectors.size()


func pending_sector_count() -> int:
	return _pending.size()


# 활성 대륙 목록이 바뀌면 먼 대륙의 구역을 놓아주고(메모리 해제), 새로 들어온 대륙의 구역을 대기열에 넣는다.
func set_active_continents(active_ids: Dictionary, overview_only: bool = false) -> void:
	_active_continents = active_ids.duplicate()
	_overview_proxy_all = overview_only
	if world == null or world.engine == null or world.engine.state.is_empty():
		return
	var want: Dictionary = _wanted_sectors()
	for s: Vector2i in _sectors.keys():
		if not want.has(s):
			var rec: Dictionary = _sectors[s]
			if is_instance_valid(rec["node"]):
				(rec["node"] as Node3D).queue_free()
			_sectors.erase(s)
	var next_pending: Array[Vector2i] = []
	for s: Vector2i in _pending:
		if want.has(s) and not _sectors.has(s) and not next_pending.has(s):
			next_pending.append(s)
	for s: Vector2i in want:
		if not _sectors.has(s) and not next_pending.has(s):
			next_pending.append(s)
	_pending = next_pending
	_sort_pending_by_camera()


func _wanted_sectors() -> Dictionary:
	var out: Dictionary = {}
	var w: int = world._grid_w
	var h: int = world._grid_h
	var sx_n: int = ceili(float(w) / float(SECTOR_TILES))
	var sy_n: int = ceili(float(h) / float(SECTOR_TILES))
	var is_cont: bool = Continents.is_expanded(world.engine.state)
	if is_cont and _overview_proxy_all:
		return out
	var use_filter: bool = not _active_continents.is_empty() and is_cont
	var rects: Array[Rect2i] = []
	if use_filter:
		for c: Dictionary in world.engine.state.get("continents", []):
			if _active_continents.has(String(c["id"])):
				rects.append(c["rect"] as Rect2i)
	for sy: int in range(sy_n):
		for sx: int in range(sx_n):
			if not use_filter:
				out[Vector2i(sx, sy)] = true
				continue
			var sr := Rect2i(sx * SECTOR_TILES, sy * SECTOR_TILES, SECTOR_TILES, SECTOR_TILES)
			for r: Rect2i in rects:
				if sr.intersects(r):
					out[Vector2i(sx, sy)] = true
					break
	return out


func _sort_pending_by_camera() -> void:
	if _pending.size() <= 1 or world == null:
		return
	var focus: Vector3 = world.stream_focus_pos()
	_pending.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		var ca: Vector3 = world.tile_center((float(a.x) + 0.5) * SECTOR_TILES, (float(a.y) + 0.5) * SECTOR_TILES)
		var cb: Vector3 = world.tile_center((float(b.x) + 0.5) * SECTOR_TILES, (float(b.y) + 0.5) * SECTOR_TILES)
		return ca.distance_squared_to(focus) < cb.distance_squared_to(focus)
	)


func _ensure_infra_caches() -> void:
	var eng: TycoonEngine = world.engine
	var cur_sig: int = hash([eng.infra_version, world.shape_version])
	if _cache_infra_sig == cur_sig:
		return
	_cache_infra_sig = cur_sig
	_cached_used.clear()
	for r: Dictionary in eng.state["routes"]:
		if r["mode"] == "sea":
			for p: Vector2 in r["path"]:
				_cached_used[Vector2i(p)] = true
	_cached_station_near.clear()
	for st: Dictionary in eng.state["stations"]:
		var pad: int = 4 if st["kind"] == "airport" else 3
		for dy: int in range(-pad, pad + 1):
			for dx: int in range(-pad, pad + 1):
				_cached_station_near[Vector2i(int(st["x"]) + dx, int(st["y"]) + dy)] = true


# 한 구역에 걸쳐 있는 역과 뱃길의 가벼운 서명. 구역 안에 새 역·뱃길이 들어온 경우만 감지한다.
func _sector_route_sig(s: Vector2i) -> int:
	var box := Rect2i(s.x * SECTOR_TILES - 5, s.y * SECTOR_TILES - 5, SECTOR_TILES + 10, SECTOR_TILES + 10)
	var eng: TycoonEngine = world.engine
	var parts: Array = []
	for st: Dictionary in eng.state["stations"]:
		var p := Vector2i(int(st["x"]), int(st["y"]))
		if box.has_point(p):
			parts.append([st["id"], p.x, p.y, st["kind"]])
	for r: Dictionary in eng.state["routes"]:
		if r["mode"] != "sea":
			continue
		var path: Array = r["path"]
		for p: Vector2 in path:
			var pi := Vector2i(p)
			if box.has_point(pi):
				parts.append([r["id"], pi.x, pi.y])
				break
	return hash(parts)


# 건설이 일어났을 때 지도 전체를 다시 훑지 않고, 실제로 소품·동물이 새 구조물과 부딪힌 구역만 무효화한다.
func _invalidate_touched_sectors() -> int:
	var t0: int = Time.get_ticks_usec()
	_ensure_infra_caches()
	var dirty_count: int = 0
	for s: Vector2i in _sectors.keys():
		var rec: Dictionary = _sectors[s]
		var touched: bool = false
		var new_rsig: int = _sector_route_sig(s)
		if int(rec["route_sig"]) != new_rsig:
			touched = true
		else:
			for p: Vector2i in rec["tiles"]:
				if world._occupied(p.x, p.y) or _cached_used.has(p) or _cached_station_near.has(p):
					touched = true
					break
		if touched:
			if is_instance_valid(rec["node"]):
				(rec["node"] as Node3D).queue_free()
			_sectors.erase(s)
			if not _pending.has(s):
				_pending.append(s)
			dirty_count += 1
	if dirty_count > 0:
		_sort_pending_by_camera()
	last_infra_check_ms = float(Time.get_ticks_usec() - t0) / 1000.0
	return dirty_count


# 기존 호출자/시험 호환용: 현재 활성 구역 전체를 즉시 채운다.
func _scout() -> void:
	if world == null or world.engine == null or world.engine.state.is_empty():
		return
	_sync_signatures()
	_ensure_infra_caches()
	while not _pending.is_empty():
		var s: Vector2i = _pending.pop_front()
		_scout_sector(s)


func _sync_signatures() -> void:
	var eng: TycoonEngine = world.engine
	var bsig: int = hash([eng.state["config"]["seed"], eng.state["config"].get("preset", ""), int(eng.state["era"]), world._detail, world._grid_w, world._grid_h])
	var isig: int = hash([eng.infra_version, world.shape_version])
	if bsig != _base_sig:
		_base_sig = bsig
		_infra_sig = isig
		for s: Vector2i in _sectors:
			if is_instance_valid(_sectors[s]["node"]):
				(_sectors[s]["node"] as Node3D).queue_free()
		_sectors.clear()
		_pending.clear()
		for s: Vector2i in _wanted_sectors():
			_pending.append(s)
		_sort_pending_by_camera()
	elif isig != _infra_sig:
		_infra_sig = isig
		_invalidate_touched_sectors()


# 프레임 예산(budget_us) 안에서 대기 중인 구역을 나누어 만든다.
func step_stream(budget_us: int = 2000) -> bool:
	if world == null or world.engine == null or world.engine.state.is_empty() or Lands.world(world.engine) == "space":
		return false
	_sync_signatures()
	if _pending.is_empty():
		return false
	_ensure_infra_caches()
	var t0: int = Time.get_ticks_usec()
	while not _pending.is_empty():
		var s: Vector2i = _pending.pop_front()
		if _sectors.has(s):
			continue
		_scout_sector(s)
		if Time.get_ticks_usec() - t0 >= budget_us:
			return true
	return false


# 한 50×50 구역 안의 바다·해안·목초지 동물과 소품만 결정적으로 배치한다.
func _scout_sector(s: Vector2i) -> void:
	var t0: int = Time.get_ticks_usec()
	var eng: TycoonEngine = world.engine
	var w: int = world._grid_w
	var h: int = world._grid_h
	var x_min: int = s.x * SECTOR_TILES
	var y_min: int = s.y * SECTOR_TILES
	var x_max: int = mini(w, x_min + SECTOR_TILES)
	var y_max: int = mini(h, y_min + SECTOR_TILES)
	if x_min >= x_max or y_min >= y_max:
		return

	var pasture := Node3D.new()
	pasture.name = "Wildlife_%d_%d" % [s.x, s.y]
	add_child(pasture)

	var spots: Array = []
	var tiles_used: Array[Vector2i] = []
	var herds: Dictionary = {}
	var land: String = String(eng.state["config"].get("preset", "balanced"))
	var cold: bool = land == "arctic"
	var era: int = clampi(int(eng.state["era"]), 1, 5)
	var low: bool = world.low_detail()
	var used: Dictionary = _cached_used
	var station_near: Dictionary = _cached_station_near

	var cx0: int = x_min / CELL
	var cx1: int = mini(w / CELL, ceili(float(x_max) / float(CELL)))
	var cy0: int = y_min / CELL
	var cy1: int = mini(h / CELL, ceili(float(y_max) / float(CELL)))
	var spot_idx: int = 0
	for cy: int in range(cy0, cy1):
		for cx: int in range(cx0, cx1):
			var rng := RandomNumberGenerator.new()
			rng.seed = hash([eng.state["config"]["seed"], cx, cy, "life"])
			var p := Vector2i(cx * CELL + rng.randi_range(2, CELL - 3), cy * CELL + rng.randi_range(2, CELL - 3))
			if p.x < x_min or p.x >= x_max or p.y < y_min or p.y >= y_max:
				continue
			var terr: String = eng.tile_at(p)["terrain"]
			var c: Vector3 = world.tile_center(p.x, p.y)
			var roll: float = rng.randf()
			if terr == "water" and _open_sea(p, used):
				tiles_used.append(p)
				if roll < 0.70:
					var boat_era: int = clampi(era, 1, 4)
					var big: bool = _open_sea(p, used, 4) and rng.randf() < 0.45
					var pool: Array = ((BIG if big else SMALL)[boat_era] as Array).filter(func(id: String) -> bool: return ModelLib.names().has(id))
					if pool.is_empty():
						pool = ["sailboat_a"]
					spots.append({"kind": "boat", "id": pool[rng.randi() % pool.size()], "at": Vector3(c.x, 0.0, c.z), "r": rng.randf_range(9.0, 13.0) if big else rng.randf_range(2.0, 4.2), "u": rng.randf() * TAU, "way": 1.0 if rng.randf() < 0.5 else -1.0, "big": big})
				elif not low or (cx + cy) % 4 == 0:
					if _open_sea(p, used, 3) and roll < 0.80 and ModelLib.names().has("whale_a"):
						spots.append({"kind": "whale", "at": Vector3(c.x, 0.0, c.z), "r": rng.randf_range(7.0, 11.0), "u": rng.randf() * TAU, "way": 1.0 if rng.randf() < 0.5 else -1.0})
					elif not cold and roll < 0.94 and ModelLib.names().has("dolphin_a"):
						spots.append({"kind": "dolphin", "at": Vector3(c.x, 0.0, c.z), "r": rng.randf_range(2.4, 4.0), "n": rng.randi_range(2, 3), "u": rng.randf() * TAU, "way": 1.0 if rng.randf() < 0.5 else -1.0})
			elif terr == "coast":
				spots.append({"kind": "gulls", "at": Vector3(c.x, 0.0, c.z), "n": rng.randi_range(4, 8), "u": rng.randf() * TAU, "seed": rng.randi() % 1000})
			elif terr == "grass" and roll < 0.28:
				spot_idx += 1
				if not low or spot_idx % 4 == 1:
					_herd(p, rng, herds, tiles_used)
			elif terr == "grass" and roll > 0.98:
				spots.append({"kind": "balloon", "at": Vector3(c.x, world.sample_height(c.x, c.z) + 15.0, c.z), "u": rng.randf() * TAU})
	for id: String in herds:
		ModelPlacer.place(pasture, id, herds[id], [], 52.0 if low else 90.0)
	_scout_sea_props_sector(pasture, spots, tiles_used, x_min, y_min, x_max, y_max, eng, used, station_near, cold, era, low)
	_sectors[s] = {
		"node": pasture,
		"spots": spots,
		"tiles": tiles_used,
		"route_sig": _sector_route_sig(s)
	}
	sector_scout_count += 1
	last_sector_ms = float(Time.get_ticks_usec() - t0) / 1000.0


func _open_sea(p: Vector2i, used: Dictionary, reach: int = 2) -> bool:
	for dy: int in range(-reach, reach + 1):
		for dx: int in range(-reach, reach + 1):
			var q: Vector2i = p + Vector2i(dx, dy)
			if not world.on_map(Vector2(q)) or world.engine.tile_at(q)["terrain"] != "water" or used.has(q) or world._occupied(q.x, q.y):
				return false
	return true


# 한 50×50 구역 안의 해안·연안·먼바다 소품을 씨앗으로 놓는다.
func _scout_sea_props_sector(pasture: Node3D, spots: Array, tiles_used: Array[Vector2i], x_min: int, y_min: int, x_max: int, y_max: int, eng: TycoonEngine, used: Dictionary, port_near: Dictionary, cold: bool, era: int, low: bool) -> void:
	var w: int = world._grid_w
	var h: int = world._grid_h
	var map_seed: int = int(eng.state["config"]["seed"])
	var props: Dictionary = {}
	var taken: Dictionary = {}
	var rx0: int = maxi(1, x_min / SEA_STEP)
	var rx1: int = mini((w - 2) / SEA_STEP, ceili(float(x_max) / float(SEA_STEP)))
	var ry0: int = maxi(1, y_min / SEA_STEP)
	var ry1: int = mini((h - 2) / SEA_STEP, ceili(float(y_max) / float(SEA_STEP)))
	var water_bird_idx: int = 0
	for ry: int in range(ry0, ry1):
		for rx: int in range(rx0, rx1):
			var x0: int = rx * SEA_STEP
			var y0: int = ry * SEA_STEP
			if x0 < x_min or x0 >= x_max or y0 < y_min or y0 >= y_max:
				continue
			var rng := RandomNumberGenerator.new()
			rng.seed = hash([map_seed, rx, ry, "sea_prop"])
			var shore_pair: Array = []
			var off_water := Vector2i(-1, -1)
			var deep_water := Vector2i(-1, -1)
			for oy: int in range(SEA_STEP):
				for ox: int in range(SEA_STEP):
					var p := Vector2i(x0 + ox, y0 + oy)
					if not world.on_map(Vector2(p)) or used.has(p) or port_near.has(p) or taken.has(p) or world._occupied(p.x, p.y):
						continue
					var terr: String = String(eng.tile_at(p)["terrain"])
					if terr != "water":
						continue
					if shore_pair.is_empty():
						for d: Vector2i in SmartPathfinder.DIRS:
							var q: Vector2i = p + d
							if not world.on_map(Vector2(q)) or port_near.has(q) or taken.has(q) or world._occupied(q.x, q.y):
								continue
							var qt: Dictionary = eng.tile_at(q)
							if String(qt["terrain"]) == "coast" and world._country_at(q.x, q.y, qt) == "":
								var sea_front: Vector2i = p - d
								if world.on_map(Vector2(sea_front)) and String(eng.tile_at(sea_front)["terrain"]) == "water" and not used.has(sea_front) and not world._occupied(sea_front.x, sea_front.y):
									shore_pair = [p, q, -d]
									break
					if off_water.x < 0 and _open_sea(p, used, 1):
						var near_land: bool = false
						for d2: Vector2i in SmartPathfinder.DIRS:
							var q2: Vector2i = p + d2 * 2
							if world.on_map(Vector2(q2)) and String(eng.tile_at(q2)["terrain"]) != "water":
								near_land = true
								break
						if near_land:
							off_water = p
					if deep_water.x < 0 and _open_sea(p, used, 3):
						deep_water = p
					if not shore_pair.is_empty() and off_water.x >= 0 and deep_water.x >= 0:
						break
				if not shore_pair.is_empty() and off_water.x >= 0 and deep_water.x >= 0:
					break
			if not shore_pair.is_empty():
				var wp: Vector2i = shore_pair[0]
				var cp: Vector2i = shore_pair[1]
				var sd: Vector2i = shore_pair[2]
				var face := Vector3(sd.x, 0, sd.y)
				var wc: Vector3 = world.tile_center(wp.x, wp.y)
				var cc: Vector3 = world.tile_center(cp.x, cp.y)
				var ch: float = world.sample_height(cc.x, cc.z)
				var roll: float = rng.randf()
				if roll < 0.24 and ch > 0.14:
					taken[wp] = true; taken[cp] = true
					tiles_used.append(wp); tiles_used.append(cp)
					(props.get_or_add("pier_wood_a", []) as Array).append(Transform3D(Basis.looking_at(face, Vector3.UP).scaled(Vector3.ONE * 0.25), Vector3(wc.x, 0.0, wc.z) - face * 0.55))
				elif roll < 0.42 and era >= 2:
					taken[wp] = true; taken[cp] = true
					tiles_used.append(wp); tiles_used.append(cp)
					(props.get_or_add("marina_a", []) as Array).append(Transform3D(Basis.looking_at(face, Vector3.UP).scaled(Vector3.ONE * 0.25), Vector3(wc.x, 0.0, wc.z) + face * 0.2))
				elif roll < 0.64 and not cold and ch > 0.12 and ch < 0.68:
					taken[cp] = true
					tiles_used.append(cp)
					(props.get_or_add("beach_a", []) as Array).append(Transform3D(Basis.looking_at(face, Vector3.UP).scaled(Vector3.ONE * 0.25), Vector3(cc.x, maxf(0.05, ch - 0.08), cc.z)))
				elif not cold and roll < 0.88:
					water_bird_idx += 1
					if not low or water_bird_idx % 4 == 1:
						var kind: String = "swan" if roll < 0.76 else "duck"
						if ModelLib.names().has(kind + "_a"):
							tiles_used.append(wp)
							spots.append({"kind": kind, "at": Vector3(wc.x, 0.0, wc.z) + face * 0.8, "r": rng.randf_range(0.7, 1.3), "n": rng.randi_range(2, 4), "u": rng.randf() * TAU, "way": 1.0 if rng.randf() < 0.5 else -1.0})
			if off_water.x >= 0 and not taken.has(off_water):
				var oc: Vector3 = world.tile_center(off_water.x, off_water.y)
				var oroll: float = rng.randf()
				var rot: float = rng.randf() * TAU
				if cold and oroll < 0.42:
					taken[off_water] = true; tiles_used.append(off_water)
					(props.get_or_add("iceberg_a", []) as Array).append(Transform3D(Basis(Vector3.UP, rot).scaled(Vector3.ONE * 0.25), Vector3(oc.x, 0.0, oc.z)))
				elif not cold and oroll < 0.20:
					taken[off_water] = true; tiles_used.append(off_water)
					(props.get_or_add("fishfarm_a", []) as Array).append(Transform3D(Basis(Vector3.UP, rot).scaled(Vector3.ONE * 0.25), Vector3(oc.x, 0.0, oc.z)))
				elif oroll < 0.34:
					taken[off_water] = true; tiles_used.append(off_water)
					(props.get_or_add("breakwater_a", []) as Array).append(Transform3D(Basis(Vector3.UP, rot).scaled(Vector3.ONE * 0.25), Vector3(oc.x, 0.0, oc.z)))
				elif oroll < 0.40:
					taken[off_water] = true; tiles_used.append(off_water)
					(props.get_or_add("lighthouse_b", []) as Array).append(Transform3D(Basis(Vector3.UP, rot).scaled(Vector3.ONE * 0.25), Vector3(oc.x, 0.0, oc.z)))
				elif oroll < 0.62:
					taken[off_water] = true; tiles_used.append(off_water)
					var side := Vector3(cos(rot), 0.0, sin(rot)) * 1.4
					(props.get_or_add("buoy_red_a", []) as Array).append(Transform3D(Basis(Vector3.UP, rot).scaled(Vector3.ONE * 0.25), Vector3(oc.x, 0.0, oc.z) + side))
					(props.get_or_add("buoy_green_a", []) as Array).append(Transform3D(Basis(Vector3.UP, rot).scaled(Vector3.ONE * 0.25), Vector3(oc.x, 0.0, oc.z) - side))
			if deep_water.x >= 0 and not taken.has(deep_water):
				var dc: Vector3 = world.tile_center(deep_water.x, deep_water.y)
				var droll: float = rng.randf()
				var drot: float = rng.randf() * TAU
				if cold and droll < 0.30:
					taken[deep_water] = true; tiles_used.append(deep_water)
					(props.get_or_add("iceberg_b", []) as Array).append(Transform3D(Basis(Vector3.UP, drot).scaled(Vector3.ONE * 0.25), Vector3(dc.x, 0.0, dc.z)))
				elif era >= 4 and droll < 0.26:
					var wind_dir: float = 0.55
					for k: int in range(3):
						var wp2 := deep_water + Vector2i(k * 3 - 3, (k % 2) * 2)
						if _open_sea(wp2, used, 1) and not taken.has(wp2):
							taken[wp2] = true; tiles_used.append(wp2)
							var wc2: Vector3 = world.tile_center(wp2.x, wp2.y)
							(props.get_or_add("offshore_wind_a", []) as Array).append(Transform3D(Basis(Vector3.UP, wind_dir).scaled(Vector3.ONE * 0.25), Vector3(wc2.x, 0.0, wc2.z)))
				elif era >= 2 and droll > 0.88:
					taken[deep_water] = true; tiles_used.append(deep_water)
					(props.get_or_add("oilrig_a", []) as Array).append(Transform3D(Basis(Vector3.UP, drot).scaled(Vector3.ONE * 0.25), Vector3(dc.x, 0.0, dc.z)))
	for id: String in props:
		var list: Array = props[id]
		if low:
			var reduced: Array = []
			for i: int in range(0, list.size(), 4):
				reduced.append(list[i])
			list = reduced
		if list.is_empty():
			continue
		var small: bool = id in ["buoy_red_a", "buoy_green_a"]
		var tall: bool = id in ["lighthouse_b", "oilrig_a", "offshore_wind_a", "iceberg_a", "iceberg_b"]
		var far: float = (58.0 if small else (120.0 if tall else 85.0)) if low else (110.0 if small else (240.0 if tall else 170.0))
		ModelPlacer.place(pasture, id, list, [], far, not small)


func _herd(p: Vector2i, rng: RandomNumberGenerator, herds: Dictionary, tiles_used: Array[Vector2i]) -> void:
	var kind: Array = [["cow_a", "cow_b", "cow_a"], ["sheep_a", "sheep_a", "sheep_a"], ["horse_a", "horse_a", "horse_a"]][rng.randi() % 3]
	var c: Vector3 = world.tile_center(p.x, p.y)
	var added: Dictionary = {}
	for _i: int in range(rng.randi_range(4, 9)):
		var a := Vector2(c.x + rng.randf_range(-3.4, 3.4), c.z + rng.randf_range(-3.4, 3.4))
		var g: Vector2i = world.world_to_grid(Vector3(a.x, 0, a.y))
		if not world.on_map(Vector2(g)) or world._occupied(g.x, g.y) or world.engine.tile_at(g)["terrain"] != "grass" or world._country_at(g.x, g.y, world.engine.tile_at(g)) != "":
			continue
		if not added.has(g):
			added[g] = true
			tiles_used.append(g)
		(herds.get_or_add("%s" % kind[rng.randi() % 3], []) as Array).append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * 0.25), Vector3(a.x, world.sample_height(a.x, a.y), a.y)))


func _process(delta: float) -> void:
	if world == null or world.engine == null or world.engine.state.is_empty() or Lands.world(world.engine) == "space":
		return
	var cam: Camera3D = get_viewport().get_camera_3d()
	if cam == null or not ModelLib.names().has("gull_a"):
		return
	step_stream(1800)
	_t += minf(delta, 0.05)
	# 웹은 자리표를 보낼 때마다 메모리를 새로 쓰므로 두 화면에 한 번만 보낸다
	_skip = not _skip
	if _skip and OS.has_feature("web"):
		return
	var eye: Vector3 = cam.global_position
	var reach: float = REACH * (0.55 if world.low_detail() else 1.0)
	var put: Dictionary = {}
	for sec_key: Vector2i in _sectors:
		var rec: Dictionary = _sectors[sec_key]
		for s: Dictionary in rec["spots"]:
			var at: Vector3 = s["at"]
			var d: float = eye.distance_to(at)
			if d > (reach * 2.0 if s["kind"] == "balloon" else reach):
				continue
			match String(s["kind"]):
				"boat":
					var u: float = float(s["u"]) + _t * (0.018 if s["big"] else 0.05) * float(s["way"])
					var fwd := Vector3(-sin(u), 0, cos(u)) * float(s["way"])
					var up := Vector3(sin(_t * 0.9 + u) * 0.05, 1, cos(_t * 0.7 + u) * 0.05).normalized()
					_put(put, s["id"], Transform3D(Basis.looking_at(fwd, up).scaled(Vector3.ONE * float(TIGHT.get(s["id"], 0.25))), at + Vector3(cos(u), 0, sin(u)) * float(s["r"]) + Vector3(0, sin(_t * 1.1 + u) * 0.02, 0)))
				"dolphin":
					for i: int in range(int(s["n"])):
						var u: float = float(s["u"]) + _t * 0.14 * float(s["way"]) + float(i) * 0.75
						var r: float = float(s["r"]) + float(i) * 0.45
						var fwd := Vector3(-sin(u), 0, cos(u)) * float(s["way"])
						var leap: float = maxf(-0.18, sin(_t * 1.8 + float(i) * 1.9) * 0.22)
						_put(put, "dolphin_a", Transform3D(Basis.looking_at(fwd, Vector3.UP).scaled(Vector3.ONE * 0.25), at + Vector3(cos(u) * r, leap, sin(u) * r)))
				"whale":
					var u: float = float(s["u"]) + _t * 0.015 * float(s["way"])
					var fwd := Vector3(-sin(u), 0, cos(u)) * float(s["way"])
					var rise: float = sin(_t * 0.45 + float(s["u"])) * 0.16 - 0.04
					_put(put, "whale_a", Transform3D(Basis.looking_at(fwd, Vector3.UP).scaled(Vector3.ONE * 0.25), at + Vector3(cos(u), 0, sin(u)) * float(s["r"]) + Vector3(0, rise, 0)))
				"swan", "duck":
					var id: String = String(s["kind"]) + "_a"
					for i: int in range(int(s["n"])):
						var u: float = float(s["u"]) + _t * (0.08 if s["kind"] == "swan" else 0.11) * float(s["way"]) + float(i) * (TAU / float(s["n"]))
						var r: float = float(s["r"]) + 0.18 * sin(float(i) * 2.1)
						var fwd := Vector3(-sin(u), 0, cos(u)) * float(s["way"])
						_put(put, id, Transform3D(Basis.looking_at(fwd, Vector3.UP).scaled(Vector3.ONE * 0.25), at + Vector3(cos(u) * r, sin(_t * 1.4 + float(i)) * 0.015, sin(u) * r)))
				"gulls":
					for i: int in range(int(s["n"])):
						var k: float = float(i) * 1.7 + float(s["seed"])
						var u: float = float(s["u"]) + _t * (0.42 + 0.05 * sin(k)) + k
						var r: float = 2.6 + 1.7 * sin(k * 2.1) + 0.6 * sin(_t * 0.3 + k)
						var pos: Vector3 = at + Vector3(cos(u) * r, 3.2 + 0.9 * sin(k * 3.3) + 0.35 * sin(_t * 0.8 + k), sin(u) * r * 0.8)
						var fwd := Vector3(-sin(u), 0.12 * cos(_t * 0.8 + k), cos(u) * 0.8).normalized()
						var beat: bool = fposmod(_t * 0.45 + k, 1.0) < 0.45 and fposmod(_t * 3.6 + k, 1.0) < 0.5
						var up: Vector3 = (Vector3.UP - Vector3(cos(u), 0, sin(u)) * 0.45).normalized()
						_put(put, "gull_b" if beat else "gull_a", Transform3D(Basis.looking_at(fwd, up).scaled(Vector3.ONE * 0.36), pos))
				"balloon":
					var u: float = float(s["u"]) + _t * 0.02
					_put(put, "balloon_a", Transform3D(Basis(Vector3.UP, u).scaled(Vector3.ONE * 0.25), at + Vector3(cos(u) * 6.0, sin(_t * 0.2) * 0.8, sin(u) * 6.0)))
	for id: String in _sets:
		var mm: MultiMesh = _sets[id]
		var list: Array = put.get(id, [])
		var n: int = mini(list.size(), mm.instance_count)
		for i: int in range(n):
			mm.set_instance_transform(i, list[i])
		mm.visible_instance_count = n


func _put(put: Dictionary, id: String, at: Transform3D) -> void:
	if not _sets.has(id):
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = ModelLib.mesh(id, 1 if OS.has_feature("web") or id.begins_with("gull") else 0)
		mm.instance_count = 40
		for i: int in range(40):
			mm.set_instance_color(i, Color.WHITE)
			mm.set_instance_custom_data(i, Color(0.55, 0.42, 0.34, float(i % 17) / 17.0))
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		node.material_override = ModelLib.instanced_material()
		node.custom_aabb = AABB(Vector3(-700, -5, -700), Vector3(1400, 60, 1400))
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if id.begins_with("gull") or id in ["dolphin_a", "swan_a", "duck_a"] else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		add_child(node)
		_nodes.append(node)
		_sets[id] = mm
	(put.get_or_add(id, []) as Array).append(at)
