class_name WayView
extends Node3D

# 길에 딸린 구조물을 놓는다: 터널 입구, 다리, 고속도로 가드레일과 표지판. 터널 입구 자리는 땅에 구멍을 낸다.

const PORTAL_Z_FRONT: float = -2.60     # 옹벽 끝(-10.4m × 0.25, 바깥쪽)
const PORTAL_Z_FACE: float = -0.60      # 입구 앞면(지붕 시작 위치)
const PORTAL_Z_BACK: float = 1.60       # 덮개 뒤(+6.4m × 0.25, 굴 안쪽)
const PORTAL_BARREL_LEN: float = 2.20   # 덮개 구간 길이(8.8m × 0.25, z: -0.60..+1.60)
const MIN_TWO_PORTAL_LEN: float = PORTAL_BARREL_LEN * 2.0  # 이보다 짧은 터널은 입구 둘을 맞붙이지 않고 깎은 길로 만든다
const MAX_PORTAL_IN_SHIFT: float = 3.0  # 입구를 굴 안쪽으로 옮기는 최대 거리(일반 굽이)
const MAX_STATION_PORTAL_IN_SHIFT: float = 12.0 # 역 옆 승강장 선로가 모일 때까지 입구를 안쪽으로 옮기는 최대 거리
const MAX_PORTAL_OUT_SHIFT: float = 1.25 # 입구를 굴 바깥쪽으로 옮기는 최대 거리(뒷벽이 산에 걸치도록 제한)
const CAR_HALF_W: float = 0.36          # 열차 반폭(여유 포함 약 1.44m × 0.25)
const WALL_MARGIN: float = 0.04         # 입구 안쪽 벽 안전 여유
const GROUND_CLEAR_HALF_W: float = 0.45 # 선로 좌우 땅이 덮지 않아야 하는 반폭
const TRAIN_ROOF_H: float = 1.25        # 굴 안 선로 위 최소 덮개 높이(열차 지붕)
const TRAIN_ROOF_MARGIN: float = 0.05   # 지붕 노출 방지를 위한 안전 여유

var world: WorldBuilder3D
var _sig: int = 0
var _root: Node3D
var _curvy: Dictionary = {}
var _curvy_v: int = -1
var _crook: Dictionary = {}
var _portals: Array = []            # 배치된 터널 입구 정보 목록(시험·중복 방지용)


func setup(wb: WorldBuilder3D) -> void:
	world = wb


func get_portals() -> Array:
	return _portals


func clear() -> void:
	if _root != null:
		_root.queue_free()
		_root = null
	_sig = 0
	_portals.clear()


func refresh() -> void:
	var eng: TycoonEngine = world.engine
	var list: Array = []
	for t: Dictionary in eng.state["tiles"]:
		if t["tunnel"] != "" or t.get("fast_road", false) or (t["terrain"] == "water" and (t["rail_owner"] != "" or t["road_owner"] != "")):
			list.append(t)
	var sig: int = hash([
		eng.infra_version,
		world.shape_version,
		(eng.state["routes"] as Array).size(),
		(eng.state["stations"] as Array).map(func(st: Dictionary) -> Array: return [st["id"], Traffic.platform_count(st)]),
		list.map(func(t: Dictionary) -> Array: return [t["x"], t["y"], t["tunnel"], t["rail_level"], t.get("fast_road", false), _links(t, "road_owner"), _links(t, "rail_owner"), snappedf(world.road_y(t), 0.01), t["rail_owner"] != "" and curvy(Vector2i(t["x"], t["y"]))])
	]) + 1
	if sig == _sig:
		return
	clear()
	_sig = sig
	_root = Node3D.new()
	add_child(_root)
	var lots: Dictionary = {}
	var cuts: Array = []
	var open_cuts: Dictionary = {}
	var clear_samples: Array[Vector3] = []
	var cover_samples: Array[Vector3] = []
	var covered_rail: Dictionary = _rail_tunnels(lots, cuts, open_cuts, clear_samples, cover_samples)
	for t: Dictionary in list:
		if t["tunnel"] != "":
			var tp := Vector2i(t["x"], t["y"])
			if t["rail_owner"] != "":
				if not covered_rail.has(tp):
					_mouths(t, lots, cuts)
			elif t["road_owner"] != "":
				_road_mouths(t, lots, cuts, open_cuts)
		if t["terrain"] == "water":
			_bridge(t, lots)
		if t.get("fast_road", false) and t["station_id"] == "":
			_motorway(t, lots)
	world.terrain.set_cuts(cuts, open_cuts, clear_samples, _can_lower_tile, cover_samples, _can_raise_tile)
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


func _put(lots: Dictionary, id: String, at: Vector3, fwd: Vector3) -> Transform3D:
	# 가까운 것끼리 묶어 거리별 모형이 자리마다 맞게 바뀌도록 한다
	var key: Array = [id, floori(at.x / 48.0), floori(at.z / 48.0)]
	var dir: Vector3 = fwd.normalized() if fwd.length_squared() > 0.000001 else Vector3.FORWARD
	var xf := Transform3D(Basis.looking_at(dir, Vector3.UP).scaled(Vector3.ONE * 0.25), at)
	(lots.get_or_add(key, []) as Array).append(xf)
	return xf


func _put_portal(lots: Dictionary, cuts: Array, id: String, at: Vector3, fwd: Vector3) -> void:
	var dir: Vector3 = fwd.normalized() if fwd.length_squared() > 0.000001 else Vector3.FORWARD
	# 여러 노선이 같은 터널 입구를 지나면 한 번만 세운다
	for p: Dictionary in _portals:
		if (p["at"] as Vector3).distance_to(at) < 2.2 and (p["fwd"] as Vector3).dot(dir) > 0.5:
			return
	var half_inner: float = float(WayModels.WIDE[id]) * 0.5 * 0.25
	var xf: Transform3D = _put(lots, id, at, dir)
	_portals.append({
		"id": id,
		"at": at,
		"fwd": dir,
		"xf": xf,
		"half_inner": half_inner
	})
	cuts.append({
		"at": at,
		"in_dir": -dir,
		"half_inner": half_inner,
		"wall_wing": 0.20,
		"wall_barrel": 0.25,
		"z_front": -2.55,
		"z_face": -0.60,
		"z_back": 1.48,
		"roof_h": 1.85
	})


# 도시·공장·역·바다 칸은 깎은 길이나 절개지로 낮추지 않는다.
func _can_lower_tile(p: Vector2i) -> bool:
	if not world.on_map(Vector2(p)):
		return false
	var t: Dictionary = world.engine.tile_at(p)
	if t["terrain"] == "water":
		return false
	return t["station_id"] == "" and t["town_id"] == "" and t["industry_id"] == "" and String(t.get("lot_town", "")) == ""


# 도시·공장·역·바다·지상 길(도로 또는 터널 밖 선로)이 있는 칸은 굴 위 지붕 덮개로 북돋우지 않는다.
func _can_raise_tile(p: Vector2i) -> bool:
	if not _can_lower_tile(p):
		return false
	var t: Dictionary = world.engine.tile_at(p)
	if t["road_owner"] != "":
		return false
	if t["rail_owner"] != "" and t["tunnel"] == "":
		return false
	return true


# 노선의 역 칸마다 승강장 선로(0..Traffic.platform_count) 중 가장 왼쪽/오른쪽 자리와 최대 자리 수를 미리 구한다.
# TrackView._draw가 0..Traffic.platform_count(st)까지 선로를 그리므로 그 전체를 검사해 열차와 그려진 선로 모두 벽에 닿지 않게 한다.
func _route_station_info(route: Dictionary, lp: LanePath) -> Dictionary:
	var eng: TycoonEngine = world.engine
	var kinds: PackedByteArray = route["kinds"]
	var path: Array = route["path"]
	var last_slots: Dictionary = {}
	var min_slots: Dictionary = {}
	var max_slots: Dictionary = {}
	var max_no: int = 0
	for k: int in range(kinds.size()):
		if kinds[k] != Traffic.STATION:
			continue
		var st: Dictionary = eng._find_station(eng.tile_at(Vector2i(path[k]))["station_id"])
		var last_no: int = Traffic.platform_count(st) if not st.is_empty() else 1
		last_slots[k] = last_no
		max_no = maxi(max_no, last_no)
		var s_k: float = lp.dist_at(float(k))
		var min_no: int = 0
		var max_slot_no: int = 0
		var min_val: float = INF
		var max_val: float = -INF
		for no: int in range(last_no + 1):
			var v: float = world.tracks.side_at(route, lp, s_k, 1.0, func(_i: int) -> int: return no)
			if v < min_val:
				min_val = v
				min_no = no
			if v > max_val:
				max_val = v
				max_slot_no = no
		min_slots[k] = min_no
		max_slots[k] = max_slot_no
	return {
		"last": last_slots,
		"min": min_slots,
		"max": max_slots,
		"max_no": max_no
	}


func _near_station(lp: LanePath, s_base: float, st_info: Dictionary) -> bool:
	var last_slots: Dictionary = st_info["last"]
	if last_slots.is_empty():
		return false
	var m_base: float = lp.index_at(s_base)
	for k: int in last_slots:
		if absf(m_base - float(k)) <= 3.6:
			return true
	return false


func _station_outside(lp: LanePath, s_base: float, dir_in: float, st_info: Dictionary) -> bool:
	var last_slots: Dictionary = st_info["last"]
	if last_slots.is_empty():
		return false
	var m_base: float = lp.index_at(s_base)
	for k: int in last_slots:
		var delta: float = (float(k) - m_base) * dir_in
		if delta <= 0.0 and delta >= -3.6:
			return true
	return false


func _portal_touches_station(lp: LanePath, kinds: PackedByteArray, s_cand: float, dir_in: float) -> bool:
	var k_mid: int = clampi(roundi(lp.index_at(s_cand)), 0, kinds.size() - 1)
	if kinds[k_mid] == Traffic.STATION:
		return true
	var s_face: float = clampf(s_cand + PORTAL_Z_FACE * dir_in, 0.0, lp.length)
	var k_face: int = clampi(roundi(lp.index_at(s_face)), 0, kinds.size() - 1)
	return kinds[k_face] == Traffic.STATION


# 철도 터널 입구를 TrackView와 같은 LanePath 위에 세운다.
# 선로를 따라 잰 길이가 입구 모형 두 개(MIN_TWO_PORTAL_LEN)보다 짧거나, 승강장 선로가 모이기 전에 반대편 입구와 부딪히면 깎은 길(open_cuts)로 만든다.
# (WayModels._tunnel은 뒤쪽 z=+6.2m가 검은 벽으로 막혀 있어 한 개만 놓으면 반대편에서 열차가 막힌 벽을 뚫는다.)
func _rail_tunnels(lots: Dictionary, cuts: Array, open_cuts: Dictionary, clear_samples: Array[Vector3], cover_samples: Array[Vector3]) -> Dictionary:
	var eng: TycoonEngine = world.engine
	var covered: Dictionary = {}
	for r: Dictionary in world.tracks.all_paths():
		var path: Array = r["path"]
		var n: int = path.size()
		if n < 2:
			continue
		var lp: LanePath = null
		var st_info: Dictionary = {}
		var roof_intervals: Array[Vector2] = []
		var has_tunnel_on_route: bool = false
		var has_double: bool = false
		var i: int = 0
		while i < n:
			var p := Vector2i(path[i])
			var t: Dictionary = eng.tile_at(p)
			if int(t["rail_level"]) >= 2:
				has_double = true
			if t["tunnel"] == "" or t["rail_owner"] == "":
				i += 1
				continue
			has_tunnel_on_route = true
			var a: int = i
			var run_tiles: Dictionary = {}
			while i < n:
				var q := Vector2i(path[i])
				var qt: Dictionary = eng.tile_at(q)
				if qt["tunnel"] == "" or qt["rail_owner"] == "":
					break
				if int(qt["rail_level"]) >= 2:
					has_double = true
				run_tiles[q] = true
				covered[q] = true
				i += 1
			var b: int = i - 1
			if lp == null:
				lp = world.tracks.lane_of(r)
				if lp.length >= 0.5:
					st_info = _route_station_info(r, lp)
			if lp.length < 0.5:
				continue
			var has_enter: bool = a > 0 and eng.tile_at(Vector2i(path[a - 1]))["tunnel"] == ""
			var has_exit: bool = b < n - 1 and eng.tile_at(Vector2i(path[b + 1]))["tunnel"] == ""
			if not has_enter and not has_exit:
				continue
			var s_lo: float = lp.dist_at(float(maxi(0, a - 1)))
			var s_hi: float = lp.dist_at(float(mini(n - 1, b + 1)))
			var s_enter: float = _crossing_s(lp, run_tiles, lp.dist_at(float(a) - 0.5), s_lo, s_hi, true) if has_enter else lp.dist_at(float(a))
			var s_exit: float = _crossing_s(lp, run_tiles, lp.dist_at(float(b) + 0.5), s_lo, s_hi, false) if has_exit else lp.dist_at(float(b))
			var span: float = maxf(0.0, s_exit - s_enter)
			if has_enter and has_exit and span < MIN_TWO_PORTAL_LEN:
				for rq: Vector2i in run_tiles:
					if _can_lower_tile(rq):
						var ry: float = world.road_y(eng.tile_at(rq))
						open_cuts[rq] = minf(float(open_cuts.get(rq, INF)), ry)
				continue
			var enter_fit: Array = []
			var exit_fit: Array = []
			var enter_tid: String = ""
			var exit_tid: String = ""
			var fits_ok: bool = true
			if has_enter:
				enter_tid = "tunnel_rail_2" if int(eng.tile_at(Vector2i(path[a]))["rail_level"]) >= 2 else "tunnel_rail_1"
				var in_cap: float = MAX_STATION_PORTAL_IN_SHIFT if _near_station(lp, s_enter, st_info) else MAX_PORTAL_IN_SHIFT
				var in_max: float = minf(in_cap, maxf(0.0, span - PORTAL_Z_BACK * 2.0)) if has_exit else minf(in_cap, maxf(0.0, lp.length - s_enter - PORTAL_Z_BACK))
				var out_max: float = 0.0 if _station_outside(lp, s_enter, 1.0, st_info) else minf(MAX_PORTAL_OUT_SHIFT, s_enter)
				enter_fit = _fit_rail_portal(r, lp, s_enter, 1.0, enter_tid, -out_max, in_max, st_info)
				if not bool(enter_fit[3]):
					fits_ok = false
			if fits_ok and has_exit:
				exit_tid = "tunnel_rail_2" if int(eng.tile_at(Vector2i(path[b]))["rail_level"]) >= 2 else "tunnel_rail_1"
				var in_cap: float = MAX_STATION_PORTAL_IN_SHIFT if _near_station(lp, s_exit, st_info) else MAX_PORTAL_IN_SHIFT
				var in_max: float = minf(in_cap, maxf(0.0, span - PORTAL_Z_BACK * 2.0)) if has_enter else minf(in_cap, maxf(0.0, s_exit - PORTAL_Z_BACK))
				var out_max: float = 0.0 if _station_outside(lp, s_exit, -1.0, st_info) else minf(MAX_PORTAL_OUT_SHIFT, lp.length - s_exit)
				exit_fit = _fit_rail_portal(r, lp, s_exit, -1.0, exit_tid, -out_max, in_max, st_info)
				if not bool(exit_fit[3]):
					fits_ok = false
			if fits_ok and has_enter and has_exit:
				# 두 입구가 안쪽으로 옮겨지다 뒷벽이 서로 겹치면 터널을 유지할 수 없으므로 깎은 길로 바꾼다
				if float(exit_fit[2]) - float(enter_fit[2]) < PORTAL_Z_BACK * 2.0 - 0.01:
					fits_ok = false
			if not fits_ok:
				for rq: Vector2i in run_tiles:
					if _can_lower_tile(rq):
						var ry: float = world.road_y(eng.tile_at(rq))
						open_cuts[rq] = minf(float(open_cuts.get(rq, INF)), ry)
				continue
			var s_roof_enter: float = -1.0
			var s_roof_exit: float = -1.0
			if has_enter:
				_put_portal(lots, cuts, enter_tid, enter_fit[0], -(enter_fit[1] as Vector3))
				s_roof_enter = _portal_face_s(lp, float(enter_fit[2]), enter_fit[0], enter_fit[1], 1.0)
			if has_exit:
				_put_portal(lots, cuts, exit_tid, exit_fit[0], -(exit_fit[1] as Vector3))
				s_roof_exit = _portal_face_s(lp, float(exit_fit[2]), exit_fit[0], exit_fit[1], -1.0)
			if s_roof_enter >= 0.0 and s_roof_exit >= 0.0:
				roof_intervals.append(Vector2(minf(s_roof_enter, s_roof_exit), maxf(s_roof_enter, s_roof_exit)))
			elif s_roof_enter >= 0.0:
				roof_intervals.append(Vector2(s_roof_enter, lp.length))
			elif s_roof_exit >= 0.0:
				roof_intervals.append(Vector2(0.0, s_roof_exit))
		if has_tunnel_on_route and lp != null and lp.length >= 0.5:
			_append_route_samples(r, lp, has_double, roof_intervals, st_info, clear_samples, cover_samples)
	return covered


# 입구 지붕 앞면(z_local = PORTAL_Z_FACE)이 LanePath와 만나는 곡선 거리 s를 구한다.
func _portal_face_s(lp: LanePath, s_portal: float, at: Vector3, in_dir: Vector3, dir_in: float) -> float:
	var s_face: float = clampf(s_portal + PORTAL_Z_FACE * dir_in, 0.0, lp.length)
	for _it: int in range(6):
		var z_loc: float = (lp.at(s_face) - at).dot(in_dir)
		s_face = clampf(s_face + (PORTAL_Z_FACE - z_loc) * dir_in, 0.0, lp.length)
	return s_face


# 굴 밖 선로는 땅에 묻히지 않게(clear_samples), 굴 안 선로는 열차 지붕이 드러나지 않게(cover_samples) 표본점을 모은다.
func _append_route_samples(route: Dictionary, lp: LanePath, is_double: bool, roof_intervals: Array[Vector2], st_info: Dictionary, clear_samples: Array[Vector3], cover_samples: Array[Vector3]) -> void:
	var travels: Array = [1.0, -1.0] if is_double else [1.0]
	var none := func(_k: int) -> int: return 0
	var last_slots: Dictionary = st_info.get("last", {})
	var min_slots: Dictionary = st_info.get("min", {})
	var max_slots: Dictionary = st_info.get("max", {})
	var min_slot_of := func(k: int) -> int: return int(min_slots.get(k, 0))
	var max_slot_of := func(k: int) -> int: return int(max_slots.get(k, 0))
	var max_no: int = int(st_info.get("max_no", 0))
	var all_slot_fns: Array = []
	for no: int in range(max_no + 1):
		var slot_no: int = no
		all_slot_fns.append(func(idx: int) -> int: return mini(slot_no, int(last_slots.get(idx, 0))))
	var steps: int = maxi(20, ceili(lp.length / 0.20))
	for k: int in range(steps + 1):
		var s: float = lp.length * float(k) / float(steps)
		var under_roof: bool = false
		for iv: Vector2 in roof_intervals:
			if s >= iv.x and s <= iv.y:
				under_roof = true
				break
		var base_p: Vector3 = lp.at(s)
		var r_dir: Vector3 = lp.right(s)
		var m_s: float = lp.index_at(s)
		var near_st: bool = false
		for sk: int in last_slots:
			if absf(m_s - float(sk)) <= 3.0:
				near_st = true
				break
		if under_roof:
			var slot_fns: Array = [min_slot_of, max_slot_of] if near_st else [none]
			for travel: float in travels:
				for sf: Callable in slot_fns:
					var side: float = world.tracks.side_at(route, lp, s, travel, sf)
					var rail_p: Vector3 = base_p + r_dir * side
					var min_y: float = rail_p.y + TRAIN_ROOF_H + TRAIN_ROOF_MARGIN
					for lat: float in [-CAR_HALF_W, 0.0, CAR_HALF_W]:
						var sp: Vector3 = rail_p + r_dir * float(lat)
						cover_samples.append(Vector3(sp.x, min_y, sp.z))
			continue
		var clear_slots: Array = all_slot_fns if near_st else [none]
		for travel: float in travels:
			for sf: Callable in clear_slots:
				var side: float = world.tracks.side_at(route, lp, s, travel, sf)
				var rail_p: Vector3 = base_p + r_dir * side
				for lat: float in [-GROUND_CLEAR_HALF_W, -GROUND_CLEAR_HALF_W * 0.5, 0.0, GROUND_CLEAR_HALF_W * 0.5, GROUND_CLEAR_HALF_W]:
					var sp: Vector3 = rail_p + r_dir * float(lat)
					# 선로 중심은 자갈 아래로 밀착시키고, 좌우 어깨는 0.025 여유로 비탈을 최대한 가파르게 유지한다
					var lim: float = rail_p.y + (0.005 if absf(float(lat)) < 0.01 else 0.025)
					clear_samples.append(Vector3(sp.x, lim, sp.z))


# LanePath가 실제로 터널 칸 묶음(run_tiles)에 드나드는 곡선 위 거리 s를 찾는다.
func _crossing_s(lp: LanePath, run_tiles: Dictionary, s_hint: float, s_lo: float, s_hi: float, entering: bool) -> float:
	var lo: float = clampf(s_lo, 0.0, lp.length)
	var hi: float = clampf(s_hi, lo, lp.length)
	var step: float = 0.15
	var count: int = maxi(1, ceili((hi - lo) / step))
	var best_s: float = -1.0
	var best_dist: float = INF
	var prev_s: float = lo
	var prev_in: bool = run_tiles.has(world.world_to_grid(lp.at(prev_s)))
	for k: int in range(1, count + 1):
		var cur_s: float = lerpf(lo, hi, float(k) / float(count))
		var cur_in: bool = run_tiles.has(world.world_to_grid(lp.at(cur_s)))
		if (entering and not prev_in and cur_in) or (not entering and prev_in and not cur_in):
			var a: float = prev_s
			var b: float = cur_s
			for _iter: int in range(6):
				var mid: float = (a + b) * 0.5
				var mid_in: bool = run_tiles.has(world.world_to_grid(lp.at(mid)))
				if mid_in == prev_in:
					a = mid
				else:
					b = mid
			var hit: float = (a + b) * 0.5
			var d: float = absf(hit - s_hint)
			if d < best_dist:
				best_dist = d
				best_s = hit
		prev_s = cur_s
		prev_in = cur_in
	return best_s if best_s >= 0.0 else clampf(s_hint, lo, hi)


# 입구 길이 안에서 모든 승강장 선로가 벽에 닿지 않도록 자리와 방향을 맞춘다.
# 반환값: [원점 at: Vector3, 굴 안쪽 방향 in_dir: Vector3, 곡선 거리 s_cand: float, 벽 겹침 없음 cleared: bool]
func _fit_rail_portal(route: Dictionary, lp: LanePath, s_base: float, dir_in: float, id: String, min_shift: float, max_shift: float, st_info: Dictionary) -> Array:
	var half_inner: float = float(WayModels.WIDE[id]) * 0.5 * 0.25
	var target: float = half_inner - WALL_MARGIN
	var is_double: bool = id == "tunnel_rail_2"
	var kinds: PackedByteArray = route["kinds"]

	# 1) 원래 드나드는 점(shift = 0)에서 접선 → 현(chord) 순으로 먼저 확인해 입구가 산속으로 불필요하게 밀리지 않게 한다
	var best_at: Vector3 = lp.at(s_base)
	var best_dir: Vector3 = (lp.ahead(s_base) * dir_in).normalized()
	var best_s: float = s_base
	var best_used: float = INF
	if not _portal_touches_station(lp, kinds, s_base, dir_in):
		best_used = _rail_portal_clearance(route, lp, s_base, best_at, best_dir, is_double, st_info)
		if best_used < target:
			return [best_at, best_dir, best_s, true]

		var chord0: Array = _portal_frame(route, lp, s_base, dir_in, is_double, true, st_info)
		if float(chord0[2]) < best_used:
			best_used = float(chord0[2])
			best_at = chord0[0]
			best_dir = chord0[1]
			best_s = s_base
		if float(chord0[2]) < target:
			return [chord0[0], chord0[1], s_base, true]

	# 2) 벽에 닿을 때만 꼭 필요한 최소 거리(0.25 단위)로 옮기며 각 거리에서 접선 → 현 보정을 함께 본다
	var max_reach: float = maxf(absf(min_shift), absf(max_shift))
	var steps: int = ceili(max_reach / 0.25)
	for k: int in range(1, steps + 1):
		var dist: float = float(k) * 0.25
		for use_chord: bool in [false, true]:
			var hit_at := Vector3.ZERO
			var hit_dir := Vector3.ZERO
			var hit_s: float = s_base
			var hit_used: float = INF
			for sgn: float in [1.0, -1.0]:
				var sh: float = dist * sgn
				if sh < min_shift - 0.001 or sh > max_shift + 0.001:
					continue
				var s_cand: float = clampf(s_base + sh * dir_in, 0.0, lp.length)
				if _portal_touches_station(lp, kinds, s_cand, dir_in):
					continue
				var cand: Array = _portal_frame(route, lp, s_cand, dir_in, is_double, use_chord, st_info)
				var used: float = float(cand[2])
				if used < best_used:
					best_used = used
					best_at = cand[0]
					best_dir = cand[1]
					best_s = s_cand
				if used < target and used < hit_used:
					hit_used = used
					hit_at = cand[0]
					hit_dir = cand[1]
					hit_s = s_cand
			if hit_used < target:
				return [hit_at, hit_dir, hit_s, true]
	return [best_at, best_dir, best_s, best_used < half_inner - 0.01]


# 주어진 곡선 위치 s_cand에서 입구의 원점·안쪽 방향·최대 좌우 점유 폭을 계산한다.
func _portal_frame(route: Dictionary, lp: LanePath, s_cand: float, dir_in: float, is_double: bool, chord_fit: bool, st_info: Dictionary) -> Array:
	var at: Vector3 = lp.at(s_cand)
	var in_dir: Vector3 = (lp.ahead(s_cand) * dir_in).normalized()
	if chord_fit:
		var p_front: Vector3 = lp.at(clampf(s_cand + PORTAL_Z_FRONT * dir_in, 0.0, lp.length))
		var p_back: Vector3 = lp.at(clampf(s_cand + PORTAL_Z_BACK * dir_in, 0.0, lp.length))
		var chord: Vector3 = p_back - p_front
		if chord.length_squared() > 0.01:
			in_dir = chord.normalized()
		var right_dir: Vector3 = (-in_dir).cross(Vector3.UP).normalized()
		var bounds: Vector2 = _rail_lat_bounds(route, lp, s_cand, at, in_dir, right_dir, is_double, st_info)
		at += right_dir * ((bounds.x + bounds.y) * 0.5)
	var used: float = _rail_portal_clearance(route, lp, s_cand, at, in_dir, is_double, st_info)
	return [at, in_dir, used]


# 입구 점유 구간(PORTAL_Z_FRONT..PORTAL_Z_BACK)에서 모든 승강장 선로들의 최소·최대 좌우 좌표를 잰다.
func _rail_lat_bounds(route: Dictionary, lp: LanePath, s_cand: float, at: Vector3, in_dir: Vector3, right_dir: Vector3, is_double: bool, st_info: Dictionary) -> Vector2:
	var lo: float = INF
	var hi: float = -INF
	var s_min: float = maxf(0.0, s_cand - 3.6)
	var s_max: float = minf(lp.length, s_cand + 3.6)
	var travels: Array = [1.0, -1.0] if is_double else [1.0]
	var slot_fns: Array = []
	if _near_station(lp, s_cand, st_info):
		var min_slots: Dictionary = st_info["min"]
		var max_slots: Dictionary = st_info["max"]
		slot_fns.append(func(k: int) -> int: return int(min_slots.get(k, 0)))
		slot_fns.append(func(k: int) -> int: return int(max_slots.get(k, 0)))
	else:
		slot_fns.append(func(_k: int) -> int: return 0)
	var steps: int = 36
	for k: int in range(steps + 1):
		var s: float = lerpf(s_min, s_max, float(k) / float(steps))
		var base_p: Vector3 = lp.at(s)
		var z_base: float = (base_p - at).dot(in_dir)
		var base_in: bool = z_base >= PORTAL_Z_FRONT and z_base <= PORTAL_Z_BACK
		var r_dir: Vector3 = lp.right(s)
		for travel: float in travels:
			for sf: Callable in slot_fns:
				var side: float = world.tracks.side_at(route, lp, s, travel, sf)
				var rail_p: Vector3 = base_p + r_dir * side
				var z_rail: float = (rail_p - at).dot(in_dir)
				if not base_in and (z_rail < PORTAL_Z_FRONT or z_rail > PORTAL_Z_BACK):
					continue
				var x: float = (rail_p - at).dot(right_dir)
				lo = minf(lo, x)
				hi = maxf(hi, x)
	if lo > hi:
		return Vector2.ZERO
	return Vector2(lo, hi)


func _rail_portal_clearance(route: Dictionary, lp: LanePath, s_cand: float, at: Vector3, in_dir: Vector3, is_double: bool, st_info: Dictionary) -> float:
	var right_dir: Vector3 = (-in_dir).cross(Vector3.UP).normalized()
	var bounds: Vector2 = _rail_lat_bounds(route, lp, s_cand, at, in_dir, right_dir, is_double, st_info)
	return maxf(absf(bounds.x), absf(bounds.y)) + CAR_HALF_W


# 도로 터널: 차량 경로(LanePath rmax=0.46)는 칸 경계를 직교로 지나므로 곧은 구간은 격자 방향을 유지한다.
# 다만 1칸 터널은 깎은 길로 두고, 입구 바로 바깥 칸이 90도 꺾이면 옹벽이 커브를 가리지 않도록 곧은 굴 안쪽으로 들인다.
func _road_mouths(t: Dictionary, lots: Dictionary, cuts: Array, open_cuts: Dictionary) -> void:
	var eng: TycoonEngine = world.engine
	var p := Vector2i(t["x"], t["y"])
	var mask: int = _links(t, "road_owner")
	var tun_nbrs: int = 0
	var out_dirs: Array[Vector2i] = []
	for i: int in range(4):
		if (mask >> i) & 1 == 0:
			continue
		var d: Vector2i = SmartPathfinder.DIRS[i]
		var q: Vector2i = p + d
		if eng.tile_at(q)["tunnel"] != "":
			tun_nbrs += 1
		else:
			out_dirs.append(d)
	if tun_nbrs == 0 and out_dirs.size() >= 2:
		open_cuts[p] = world.road_y(t)
		return
	var id: String = "tunnel_highway" if t.get("fast_road", false) else "tunnel_road"
	for d: Vector2i in out_dirs:
		var q: Vector2i = p + d
		var n: Dictionary = eng.tile_at(q)
		var a: Vector3 = world.tile_center(q.x, q.y)
		var b: Vector3 = world.tile_center(p.x, p.y)
		a.y = world.road_y(n)
		b.y = world.road_y(t)
		var fwd: Vector3 = (a - b).normalized()
		var mid: Vector3 = a.lerp(b, 0.5) + Vector3(0, RoadView.LIFT, 0)
		var q_straight: bool = world.on_map(Vector2(q + d)) and eng.tile_at(q + d)["road_owner"] != ""
		var q_turns: bool = not q_straight and _links(n, "road_owner") != 0
		var in_tiles: int = _straight_road_tunnel_len(p, -d)
		if q_turns and in_tiles >= 2:
			var in_shift: float = minf(2.0, maxf(0.0, float(in_tiles) * 4.0 * 0.5 - PORTAL_Z_BACK))
			mid -= fwd * in_shift
		elif in_tiles < 2 and tun_nbrs > 0 and q_straight:
			mid += fwd * 1.4
		_put_portal(lots, cuts, id, mid, fwd)


func _straight_road_tunnel_len(start: Vector2i, step_d: Vector2i) -> int:
	var eng: TycoonEngine = world.engine
	var count: int = 1
	var cur: Vector2i = start + step_d
	while count < 8 and world.on_map(Vector2(cur)):
		var ct: Dictionary = eng.tile_at(cur)
		if ct["tunnel"] == "" or ct["road_owner"] == "":
			break
		count += 1
		cur += step_d
	return count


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
		_put_portal(lots, cuts, id, mid, a - b)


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
