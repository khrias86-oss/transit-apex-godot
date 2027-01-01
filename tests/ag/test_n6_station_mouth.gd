extends GutTest

# N6: 역 바로 옆 터널 입구(모든 승강장 선로의 벽 겹침 0 + 옮겨진 사이 구간 땅 낮춤 + 불가능 시 깎은 길)와
# 얇고 낮은 언덕의 굴 안 선로 위 지붕 노출 0(허용 칸만 북돋우기 + 철거 뒤 원복)을 검증한다.

const CAR_HALF_W: float = 0.35
const PORTAL_Z_FRONT: float = -2.60
const PORTAL_Z_FACE: float = -0.60
const PORTAL_Z_BACK: float = 1.60
const LAT_CLEAR_OFFSETS: Array = [-0.45, -0.225, 0.0, 0.225, 0.45]
const LAT_ROOF_OFFSETS: Array = [-0.35, 0.0, 0.35]
const GROUND_MARGIN: float = 0.05
const TRAIN_ROOF_H: float = 1.25


func _make_world(
	towns: Array,
	industries: Array,
	mountains: Array,
	waypoints: Array,
	is_double: bool = false,
	extra_tiles: Dictionary = {},
	add_platforms_a: int = 0
) -> Dictionary:
	var eng: TycoonEngine = WorldFixture.flat_world(towns, industries, 2, 0, 20000000)
	for p: Vector2i in mountains:
		var t: Dictionary = eng.tile_at(p)
		t["terrain"] = "mountain"
		t["elevation"] = 3
	for p: Vector2i in extra_tiles:
		var t: Dictionary = eng.tile_at(p)
		var info: Array = extra_tiles[p]
		t["terrain"] = info[0]
		t["elevation"] = int(info[1])

	var sid_a: String = WorldFixture.build_station(eng, waypoints[0], "rail")
	var sid_b: String = WorldFixture.build_station(eng, waypoints[-1], "rail")
	assert_ne(sid_a, "", "출발 역 건설 성공")
	assert_ne(sid_b, "", "도착 역 건설 성공")
	for _i: int in range(add_platforms_a):
		var up: Dictionary = eng.dispatch({"type": "ADD_PLATFORM", "station_id": sid_a})
		assert_true(up["ok"], "승강장 증설 성공: %s" % str(up))

	var build_res: Dictionary = eng.dispatch({
		"type": "BUILD_PATH",
		"mode": "rail",
		"waypoints": waypoints,
		"strategy": "manual",
		"double": is_double
	})
	assert_true(build_res["ok"], "선로 건설 실패: %s" % str(build_res))

	var route_res: Dictionary = eng.dispatch({
		"type": "CREATE_ROUTE",
		"mode": "rail",
		"station_ids": [sid_a, sid_b]
	})
	assert_true(route_res["ok"], "노선 생성 실패: %s" % str(route_res))
	var route: Dictionary = eng._find_route(String(route_res["route_id"]))

	var wb := WorldBuilder3D.new()
	add_child_autofree(wb)
	wb.bind_engine(eng)
	return {"eng": eng, "wb": wb, "route": route, "sid_a": sid_a, "sid_b": sid_b}


func _is_cut(wb: WorldBuilder3D, wx: float, wz: float) -> bool:
	var img: Image = wb.terrain.cut_image()
	if img == null:
		return false
	var w: int = wb.terrain.w
	var h: int = wb.terrain.h
	var res: int = TerrainView.CUT_RES
	var u: float = wx / (float(w) * 4.0) + 0.5
	var v: float = wz / (float(h) * 4.0) + 0.5
	if u < 0.0 or u >= 1.0 or v < 0.0 or v >= 1.0:
		return false
	var ix: int = clampi(floori(u * float(w * res)), 0, w * res - 1)
	var iz: int = clampi(floori(v * float(h * res)), 0, h * res - 1)
	return img.get_pixel(ix, iz).r > 0.5


func _route_slot_fns(wb: WorldBuilder3D, route: Dictionary) -> Array:
	var eng: TycoonEngine = wb.engine
	var kinds: PackedByteArray = route["kinds"]
	var path: Array = route["path"]
	var last_by_k: Dictionary = {}
	var most: int = 0
	for k: int in range(kinds.size()):
		if kinds[k] == Traffic.STATION:
			var st: Dictionary = eng._find_station(eng.tile_at(Vector2i(path[k]))["station_id"])
			var last_no: int = Traffic.platform_count(st) if not st.is_empty() else 1
			last_by_k[k] = last_no
			most = maxi(most, last_no)
	var out: Array = []
	for no: int in range(most + 1):
		out.append(func(k: int) -> int: return mini(no, int(last_by_k.get(k, 0))))
	return out


func _portal_roof_s(lp: LanePath, portal: Dictionary, expect_sign: float, s_lo: float, s_hi: float) -> float:
	var xf: Transform3D = portal["xf"]
	var at: Vector3 = xf.origin
	var in_dir: Vector3 = xf.basis.z.normalized()
	var lo: float = maxf(0.0, s_lo - 3.0)
	var hi: float = minf(lp.length, s_hi + 3.0)
	var steps: int = maxi(16, ceili((hi - lo) / 0.15))
	var best_s: float = -1.0
	var best_d: float = INF
	for k: int in range(steps + 1):
		var s: float = lerpf(lo, hi, float(k) / float(steps))
		var d: float = lp.at(s).distance_to(at)
		if d < best_d:
			best_d = d
			best_s = s
	if best_s < 0.0 or best_d > 2.5:
		return -1.0
	if in_dir.dot(lp.ahead(best_s)) * expect_sign < 0.3:
		return -1.0
	var s_face: float = clampf(best_s + PORTAL_Z_FACE * expect_sign, 0.0, lp.length)
	for _it: int in range(6):
		var z_loc: float = (lp.at(s_face) - at).dot(in_dir)
		s_face = clampf(s_face + (PORTAL_Z_FACE - z_loc) * expect_sign, 0.0, lp.length)
	return s_face


func _covered_intervals(wb: WorldBuilder3D, route: Dictionary, lp: LanePath) -> Array:
	var eng: TycoonEngine = wb.engine
	var path: Array = route["path"]
	var n: int = path.size()
	var portals: Array = wb.way_view.get_portals()
	var intervals: Array = []
	var i: int = 0
	while i < n:
		var t: Dictionary = eng.tile_at(Vector2i(path[i]))
		if t["tunnel"] == "" or t["rail_owner"] == "":
			i += 1
			continue
		var a: int = i
		while i < n:
			var qt: Dictionary = eng.tile_at(Vector2i(path[i]))
			if qt["tunnel"] == "" or qt["rail_owner"] == "":
				break
			i += 1
		var b: int = i - 1
		var s_lo: float = lp.dist_at(float(maxi(0, a - 1)))
		var s_hi: float = lp.dist_at(float(mini(n - 1, b + 1)))
		var s_enter: float = -1.0
		var s_exit: float = -1.0
		for p: Dictionary in portals:
			var se: float = _portal_roof_s(lp, p, 1.0, s_lo, s_hi)
			if se >= 0.0 and (s_enter < 0.0 or se < s_enter):
				s_enter = se
			var sx: float = _portal_roof_s(lp, p, -1.0, s_lo, s_hi)
			if sx >= 0.0 and (s_exit < 0.0 or sx > s_exit):
				s_exit = sx
		if s_enter >= 0.0 and s_exit >= 0.0:
			intervals.append(Vector2(minf(s_enter, s_exit), maxf(s_enter, s_exit)))
		elif s_enter >= 0.0:
			intervals.append(Vector2(s_enter, lp.length))
		elif s_exit >= 0.0:
			intervals.append(Vector2(0.0, s_exit))
	return intervals


func _in_intervals(s: float, intervals: Array) -> bool:
	for iv: Vector2 in intervals:
		if s >= iv.x and s <= iv.y:
			return true
	return false


# 모든 입구에서 모든 승강장 선로의 벽 겹침이 0인지 검증한다.
func _assert_zero_wall_overlap(wb: WorldBuilder3D, route: Dictionary, is_double: bool, label: String) -> void:
	var lp: LanePath = wb.tracks.lane_of(route)
	var portals: Array = wb.way_view.get_portals()
	var travels: Array = [1.0, -1.0] if is_double else [1.0]
	var slot_fns: Array = _route_slot_fns(wb, route)
	var steps: int = maxi(20, ceili(lp.length / 0.15))
	var overlaps: int = 0
	var worst_msg: String = ""
	for idx: int in range(portals.size()):
		var p: Dictionary = portals[idx]
		var xf: Transform3D = p["xf"]
		var at: Vector3 = xf.origin
		var right_dir: Vector3 = xf.basis.x.normalized()
		var in_dir: Vector3 = xf.basis.z.normalized()
		var limit: float = float(p["half_inner"])
		for k: int in range(steps + 1):
			var s: float = lp.length * float(k) / float(steps)
			var base_p: Vector3 = lp.at(s)
			var rel: Vector3 = base_p - at
			var z_base: float = rel.dot(in_dir)
			if rel.length() > 6.0:
				continue
			var r_dir: Vector3 = lp.right(s)
			for travel: float in travels:
				for sf: Callable in slot_fns:
					var side: float = wb.tracks.side_at(route, lp, s, travel, sf)
					var rail_p: Vector3 = base_p + r_dir * side
					var z_rail: float = (rail_p - at).dot(in_dir)
					if (z_base < PORTAL_Z_FRONT or z_base > PORTAL_Z_BACK) and (z_rail < PORTAL_Z_FRONT or z_rail > PORTAL_Z_BACK):
						continue
					var used: float = absf((rail_p - at).dot(right_dir)) + CAR_HALF_W
					if used >= limit:
						overlaps += 1
						if worst_msg == "":
							worst_msg = "%s 입구#%d: s=%.2f used=%.3f >= limit=%.3f" % [label, idx, s, used, limit]
	assert_eq(overlaps, 0, "입구 벽 겹침 발생 — %s" % worst_msg)


# 굴 밖 모든 승강장 선로 좌우 ±0.45의 땅이 선로 아래인지 검증한다.
func _assert_clear_outside_roof(wb: WorldBuilder3D, route: Dictionary, is_double: bool, label: String) -> void:
	var lp: LanePath = wb.tracks.lane_of(route)
	var intervals: Array = _covered_intervals(wb, route, lp)
	var travels: Array = [1.0, -1.0] if is_double else [1.0]
	var slot_fns: Array = _route_slot_fns(wb, route)
	var steps: int = maxi(20, ceili(lp.length / 0.20))
	var worst_diff: float = -INF
	var worst_msg: String = ""
	for k: int in range(steps + 1):
		var s: float = lp.length * float(k) / float(steps)
		if _in_intervals(s, intervals):
			continue
		var base_p: Vector3 = lp.at(s)
		var r_dir: Vector3 = lp.right(s)
		for travel: float in travels:
			for sf: Callable in slot_fns:
				var side: float = wb.tracks.side_at(route, lp, s, travel, sf)
				var rail_p: Vector3 = base_p + r_dir * side
				for lat: float in LAT_CLEAR_OFFSETS:
					var sp: Vector3 = rail_p + r_dir * float(lat)
					if _is_cut(wb, sp.x, sp.z):
						continue
					var gy: float = wb.terrain.sample(sp.x, sp.z)
					var diff: float = gy - rail_p.y
					if diff > worst_diff:
						worst_diff = diff
						worst_msg = "%s: s=%.2f ground=%.3f rail=%.3f diff=%.3f" % [label, s, gy, rail_p.y, diff]
	assert_lt(worst_diff, GROUND_MARGIN, "굴 밖 선로 위로 땅이 덮임 — %s" % worst_msg)


# 굴 안(구멍 제외) 선로 위 땅이 열차 지붕(선로 + 1.25) 이상인지 검증한다.
func _assert_zero_roof_exposure(wb: WorldBuilder3D, route: Dictionary, is_double: bool, label: String) -> void:
	var lp: LanePath = wb.tracks.lane_of(route)
	var intervals: Array = _covered_intervals(wb, route, lp)
	assert_gt(intervals.size(), 0, "%s: 굴 구간이 있어야 한다" % label)
	var travels: Array = [1.0, -1.0] if is_double else [1.0]
	var slot_fns: Array = _route_slot_fns(wb, route)
	var steps: int = maxi(20, ceili(lp.length / 0.20))
	var exposed: int = 0
	var checked: int = 0
	var worst_msg: String = ""
	for k: int in range(steps + 1):
		var s: float = lp.length * float(k) / float(steps)
		if not _in_intervals(s, intervals):
			continue
		var base_p: Vector3 = lp.at(s)
		var r_dir: Vector3 = lp.right(s)
		for travel: float in travels:
			for sf: Callable in slot_fns:
				var side: float = wb.tracks.side_at(route, lp, s, travel, sf)
				var rail_p: Vector3 = base_p + r_dir * side
				var roof_y: float = rail_p.y + TRAIN_ROOF_H
				for lat: float in LAT_ROOF_OFFSETS:
					var sp: Vector3 = rail_p + r_dir * float(lat)
					if _is_cut(wb, sp.x, sp.z):
						continue
					checked += 1
					var gy: float = wb.terrain.sample(sp.x, sp.z)
					if gy < roof_y:
						exposed += 1
						if worst_msg == "":
							worst_msg = "%s: s=%.2f ground=%.3f < roof=%.3f" % [label, s, gy, roof_y]
	assert_gt(checked, 6, "%s: 굴 안 지붕 표본이 충분해야 한다" % label)
	assert_eq(exposed, 0, "굴 안 열차 지붕 노출 — %s" % worst_msg)


# 1. 역 바로 앞 4칸 터널(두 승강장 단선·복선 + 네 승강장 단선): 입구가 선로 모인 곳까지 안쪽으로 옮겨져 벽 겹침 0, 사이 구간 땅 낮춤, 굴 안 지붕 노출 0
func test_station_adjacent_tunnel_shifts_inward_zero_overlap() -> void:
	var mountains: Array = [
		Vector2i(7, 10), Vector2i(8, 10), Vector2i(9, 10), Vector2i(10, 10),
		Vector2i(7, 9), Vector2i(7, 11), Vector2i(8, 9), Vector2i(8, 11)
	]
	var wps: Array = [Vector2i(6, 10), Vector2i(15, 10)]

	# 두 승강장 + 단선
	var ctx1: Dictionary = _make_world([Vector2i(4, 8), Vector2i(16, 8)], [], mountains, wps, false)
	var wb1: WorldBuilder3D = ctx1["wb"]
	assert_eq(wb1.way_view.get_portals().size(), 2, "역 앞 4칸 단선 터널 입구 2개")
	_assert_zero_wall_overlap(wb1, ctx1["route"], false, "역 앞 2승강장 단선")
	_assert_clear_outside_roof(wb1, ctx1["route"], false, "역 앞 2승강장 단선")
	_assert_zero_roof_exposure(wb1, ctx1["route"], false, "역 앞 2승강장 단선")
	assert_false(wb1.terrain._open_saved.has(10 * wb1.terrain.w + 6), "역 칸은 낮추지 않는다")

	# 두 승강장 + 복선
	var ctx2: Dictionary = _make_world([Vector2i(4, 8), Vector2i(16, 8)], [], mountains, wps, true)
	var wb2: WorldBuilder3D = ctx2["wb"]
	assert_eq(wb2.way_view.get_portals().size(), 2, "역 앞 4칸 복선 터널 입구 2개")
	_assert_zero_wall_overlap(wb2, ctx2["route"], true, "역 앞 2승강장 복선")
	_assert_clear_outside_roof(wb2, ctx2["route"], true, "역 앞 2승강장 복선")
	_assert_zero_roof_exposure(wb2, ctx2["route"], true, "역 앞 2승강장 복선")

	# 네 승강장 증설 + 단선
	var ctx4: Dictionary = _make_world([Vector2i(4, 8), Vector2i(16, 8)], [], mountains, wps, false, {}, 2)
	var wb4: WorldBuilder3D = ctx4["wb"]
	assert_eq(wb4.way_view.get_portals().size(), 2, "역 앞 4승강장 4칸 단선 터널 입구 2개")
	_assert_zero_wall_overlap(wb4, ctx4["route"], false, "역 앞 4승강장 단선")
	_assert_clear_outside_roof(wb4, ctx4["route"], false, "역 앞 4승강장 단선")
	_assert_zero_roof_exposure(wb4, ctx4["route"], false, "역 앞 4승강장 단선")


# 2. 역 바로 앞 짧은(2칸) 터널: 승강장 선로가 모일 자리까지 옮길 수 없으면 깎은 길(입구 0개)로 둔다
func test_station_adjacent_short_tunnel_falls_back_to_open_cut() -> void:
	var mountains: Array = [
		Vector2i(7, 10), Vector2i(8, 10),
		Vector2i(7, 9), Vector2i(7, 11), Vector2i(8, 9), Vector2i(8, 11)
	]
	var wps: Array = [Vector2i(6, 10), Vector2i(14, 10)]
	var ctx: Dictionary = _make_world([Vector2i(4, 8), Vector2i(15, 8)], [], mountains, wps, false)
	var wb: WorldBuilder3D = ctx["wb"]
	assert_eq(wb.way_view.get_portals().size(), 0, "옮길 공간이 없는 역 앞 2칸 터널은 깎은 길")
	_assert_clear_outside_roof(wb, ctx["route"], false, "역 앞 2칸 깎은 길")
	assert_false(wb.terrain._open_saved.has(10 * wb.terrain.w + 6), "역 칸은 낮추지 않는다")


# 3. 얇고 낮은 언덕 터널: 굴 안 선로 위의 땅이 열차 지붕보다 낮으면 북돋워 노출 0을 만든다
func test_thin_low_hill_raises_tunnel_cover_zero_exposure() -> void:
	var mountains: Array = [Vector2i(10, 10), Vector2i(11, 10), Vector2i(12, 10)]
	var wps: Array = [Vector2i(5, 10), Vector2i(17, 10)]
	var ctx: Dictionary = _make_world([Vector2i(5, 7), Vector2i(17, 7)], [], mountains, wps, false)
	var wb: WorldBuilder3D = ctx["wb"]
	var w: int = wb.terrain.w

	# 얇고 낮은 언덕 상황을 재현: 굴 위 땅 높이를 선로 높이 + 0.65(지붕보다 낮음)로 낮춘 뒤 WayView를 다시 적용한다
	var tunnel_idx: int = 10 * w + 11
	var rail_y: float = wb.road_y(wb.engine.tile_at(Vector2i(11, 10)))
	for p: Vector2i in mountains:
		var idx: int = p.y * w + p.x
		wb.terrain._open_saved.erase(idx)
		wb.terrain.node[idx] = rail_y + 0.65
		wb.terrain.base[idx] = rail_y + 0.65
	wb.terrain.upload()
	wb.way_view._sig = 0
	wb.way_view.refresh()

	assert_eq(wb.way_view.get_portals().size(), 2, "3칸 터널 입구 유지")
	assert_gt(wb.terrain.node[tunnel_idx], rail_y + TRAIN_ROOF_H, "낮은 언덕 굴 위 땅이 열차 지붕보다 높게 북돋워져야 한다")
	_assert_zero_roof_exposure(wb, ctx["route"], false, "얇고 낮은 언덕 3칸 터널")
	_assert_clear_outside_roof(wb, ctx["route"], false, "얇고 낮은 언덕 굴 밖")


# 4. 도시·공장·역·물·다른 길(도로·지상 선로)이 있는 칸은 굴 위 덮개로 북돋우지 않는다
func test_protected_tiles_not_raised() -> void:
	var town_pos := Vector2i(11, 9)
	var ind_pos := Vector2i(12, 9)
	var water_pos := Vector2i(10, 9)
	var adj_st_pos := Vector2i(10, 11)
	var road_pos := Vector2i(11, 11)
	var rail_pos := Vector2i(12, 11)
	var extra: Dictionary = {water_pos: ["water", 0]}
	var mountains: Array = [Vector2i(10, 10), Vector2i(11, 10), Vector2i(12, 10)]
	var wps: Array = [Vector2i(5, 10), Vector2i(17, 10)]
	# 복선 터널(±0.56 + 차 반폭 0.36 = ±0.92)로 인접 칸(y=9, y=11)이 실제로 보간 가중치에 걸리게 한다
	var ctx: Dictionary = _make_world(
		[town_pos, Vector2i(5, 7), Vector2i(17, 7)],
		[["coal_mine", ind_pos]],
		mountains,
		wps,
		true,
		extra
	)
	var eng: TycoonEngine = ctx["eng"]
	var wb: WorldBuilder3D = ctx["wb"]

	# 굴 옆 칸에 역·도로·다른 지상 선로를 놓는다
	var adj_sid: String = WorldFixture.build_station(eng, adj_st_pos, "road")
	assert_ne(adj_sid, "", "굴 옆 도로 역 건설 성공")
	var owner_id: String = String(eng.tile_at(Vector2i(5, 10))["rail_owner"])
	eng.tile_at(road_pos)["road_owner"] = owner_id
	eng.tile_at(rail_pos)["rail_owner"] = "rival"
	wb.rebuild_infra()

	var w: int = wb.terrain.w
	var protected: Array = [town_pos, ind_pos, adj_st_pos, water_pos, road_pos, rail_pos]
	var before_h: Dictionary = {}
	for p: Vector2i in protected:
		assert_false(wb.way_view._can_raise_tile(p), "보호 칸 %s은 _can_raise_tile이 거짓이어야 한다" % str(p))
		before_h[p] = wb.terrain.node[p.y * w + p.x]

	# 굴 위를 얇은 언덕으로 낮춘 뒤 WayView를 다시 돌려 북돋우기 유도
	var rail_y: float = wb.road_y(eng.tile_at(Vector2i(11, 10)))
	for p: Vector2i in mountains:
		var idx: int = p.y * w + p.x
		wb.terrain._open_saved.erase(idx)
		wb.terrain.node[idx] = rail_y + 0.50
		wb.terrain.base[idx] = rail_y + 0.50
	wb.terrain.upload()
	wb.way_view._sig = 0
	wb.way_view.refresh()

	for p: Vector2i in protected:
		var idx: int = p.y * w + p.x
		assert_lte(wb.terrain.node[idx], float(before_h[p]) + 0.001, "보호 칸 %s은 북돋우면 안 된다" % str(p))
	_assert_zero_roof_exposure(wb, ctx["route"], true, "보호 칸 인접 얇은 언덕")


# 5. 선로를 걷으면 낮춘 땅(역 앞 옮겨진 입구 구간)과 북돋운 땅(얇은 언덕)이 모두 원래 높이로 돌아온다
func test_demolish_restores_shifted_and_raised_terrain() -> void:
	var mountains: Array = [
		Vector2i(7, 10), Vector2i(8, 10), Vector2i(9, 10), Vector2i(10, 10),
		Vector2i(7, 9), Vector2i(7, 11)
	]
	var wps: Array = [Vector2i(6, 10), Vector2i(15, 10)]
	var ctx: Dictionary = _make_world([Vector2i(4, 8), Vector2i(16, 8)], [], mountains, wps, false)
	var eng: TycoonEngine = ctx["eng"]
	var wb: WorldBuilder3D = ctx["wb"]
	var route: Dictionary = ctx["route"]
	var w: int = wb.terrain.w

	# 굴 안쪽 칸(9,10), (10,10)을 낮은 언덕으로 만들어 낮춤과 북돋움이 동시에 일어나게 한다
	var rail_y: float = wb.road_y(eng.tile_at(Vector2i(9, 10)))
	for p: Vector2i in [Vector2i(9, 10), Vector2i(10, 10)]:
		var idx: int = p.y * w + p.x
		wb.terrain._open_saved.erase(idx)
		wb.terrain.node[idx] = rail_y + 0.60
		wb.terrain.base[idx] = rail_y + 0.60
	wb.terrain.upload()
	wb.way_view._sig = 0
	wb.way_view.refresh()

	var orig_heights: Dictionary = {}
	for p: Vector2i in mountains:
		var idx: int = p.y * w + p.x
		orig_heights[idx] = wb.terrain.base[idx]

	assert_gt(wb.terrain._open_saved.size(), 0, "낮추거나 북돋운 칸이 기록되어야 한다")
	assert_gt(wb.terrain.node[10 * w + 9], float(orig_heights[10 * w + 9]) + 0.5, "얇은 언덕 칸이 북돋워졌어야 한다")
	assert_lt(wb.terrain.node[10 * w + 7], float(orig_heights[10 * w + 7]) - 0.5, "역 앞 옮겨진 입구 구간이 낮아졌어야 한다")

	var del_res: Dictionary = eng.dispatch({"type": "DELETE_ROUTE", "route_id": String(route["id"])})
	assert_true(del_res["ok"], "노선 삭제 성공")
	for p: Vector2i in route["path"]:
		var q := Vector2i(p)
		if eng.tile_at(q)["station_id"] == "":
			eng.dispatch({"type": "BULLDOZE", "x": q.x, "y": q.y})
	wb.rebuild_infra()

	assert_eq(wb.terrain._open_saved.size(), 0, "선로를 걷으면 _open_saved가 비어야 한다")
	for idx: int in orig_heights:
		assert_almost_eq(wb.terrain.node[idx], float(orig_heights[idx]), 0.05, "선로를 걷으면 땅 높이가 원래대로 돌아와야 한다")
