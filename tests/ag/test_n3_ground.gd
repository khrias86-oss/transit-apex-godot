extends GutTest

# N3: 터널 입구 앞(옮겨진 구간 포함)과 깎은 길에서 입구 지붕 아래가 아닌 모든 선로 위 점의
# 좌우 0.45 안 땅 높이(구멍으로 걷어 낸 곳 제외)가 선로 높이 + 0.05보다 낮은지 검증한다.

const LAT_OFFSETS: Array = [-0.45, -0.225, 0.0, 0.225, 0.45]
const GROUND_MARGIN: float = 0.05
const PORTAL_Z_FACE: float = -0.60


func _make_world(towns: Array, industries: Array, mountains: Array, waypoints: Array, is_double: bool = false, extra_heights: Dictionary = {}) -> Dictionary:
	var eng: TycoonEngine = WorldFixture.flat_world(towns, industries, 2, 0, 20000000)
	for p: Vector2i in mountains:
		var t: Dictionary = eng.tile_at(p)
		t["terrain"] = "mountain"
		t["elevation"] = 3
	for p: Vector2i in extra_heights:
		var t: Dictionary = eng.tile_at(p)
		var info: Array = extra_heights[p]
		t["terrain"] = info[0]
		t["elevation"] = int(info[1])

	var sid_a: String = WorldFixture.build_station(eng, waypoints[0], "rail")
	var sid_b: String = WorldFixture.build_station(eng, waypoints[-1], "rail")
	assert_ne(sid_a, "", "출발 역 건설 성공")
	assert_ne(sid_b, "", "도착 역 건설 성공")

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
	return {"eng": eng, "wb": wb, "route": route}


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


# 주어진 입구와 가장 가까운 LanePath 위치 s 및 지붕 시작(z_local = PORTAL_Z_FACE) 위치 s를 찾는다.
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
	# 지붕 앞면(z_local == PORTAL_Z_FACE)과 만나는 s를 바깥쪽으로 탐색한다
	var s_face: float = clampf(best_s + PORTAL_Z_FACE * expect_sign, 0.0, lp.length)
	for _it: int in range(6):
		var z_loc: float = (lp.at(s_face) - at).dot(in_dir)
		s_face = clampf(s_face + (PORTAL_Z_FACE - z_loc) * expect_sign, 0.0, lp.length)
	return s_face


# 입구 지붕 아래(굴 안) 구간 [s_start, s_end] 목록을 구한다.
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


func _assert_ground_below_track(wb: WorldBuilder3D, route: Dictionary, is_double: bool, label: String) -> void:
	var lp: LanePath = wb.tracks.lane_of(route)
	var intervals: Array = _covered_intervals(wb, route, lp)
	var travels: Array = [1.0, -1.0] if is_double else [1.0]
	var none := func(_k: int) -> int: return 0
	var steps: int = maxi(20, ceili(lp.length / 0.20))
	var worst_diff: float = -INF
	var worst_msg: String = ""
	var checked: int = 0
	for k: int in range(steps + 1):
		var s: float = lp.length * float(k) / float(steps)
		if _in_intervals(s, intervals):
			continue
		var base_p: Vector3 = lp.at(s)
		var r_dir: Vector3 = lp.right(s)
		for travel: float in travels:
			var side: float = wb.tracks.side_at(route, lp, s, travel, none)
			var rail_p: Vector3 = base_p + r_dir * side
			for lat: float in LAT_OFFSETS:
				var sp: Vector3 = rail_p + r_dir * float(lat)
				if _is_cut(wb, sp.x, sp.z):
					continue
				checked += 1
				var gy: float = wb.terrain.sample(sp.x, sp.z)
				var diff: float = gy - rail_p.y
				if diff > worst_diff:
					worst_diff = diff
					var g: Vector2i = wb.world_to_grid(sp)
					worst_msg = "%s: s=%.2f tile=%s ground=%.3f rail=%.3f diff=%.3f" % [label, s, str(g), gy, rail_p.y, diff]
	assert_gt(checked, 10, "%s: 굴 밖 표본이 충분해야 한다" % label)
	assert_lt(worst_diff, GROUND_MARGIN, "선로 위로 땅이 덮임 — %s" % worst_msg)


# 1. 굽은 길 터널(입구 앞 90도 굽이 + 굴 안쪽 굽이 + 이웃 산)
func test_curved_approach_tunnel_ground_clear() -> void:
	var wps: Array = [Vector2i(5, 10), Vector2i(10, 10), Vector2i(10, 17)]
	var mountains: Array = [
		Vector2i(10, 11), Vector2i(10, 12), Vector2i(10, 13),
		Vector2i(9, 11), Vector2i(11, 11), Vector2i(9, 12), Vector2i(11, 12)
	]
	var ctx: Dictionary = _make_world([Vector2i(5, 7), Vector2i(13, 17)], [], mountains, wps, false)
	_assert_ground_below_track(ctx["wb"], ctx["route"], false, "굽은 길 3칸 터널")

	# 터널 초입과 안쪽이 연속으로 휘는 4칸 산(입구가 안쪽으로 옮겨질 때 사이 구간 땅 검증)
	var wps_bend: Array = [Vector2i(5, 9), Vector2i(9, 9), Vector2i(9, 11), Vector2i(11, 11), Vector2i(11, 16)]
	var mountains_bend: Array = [
		Vector2i(9, 10), Vector2i(9, 11), Vector2i(10, 11), Vector2i(11, 11), Vector2i(11, 12),
		Vector2i(8, 10), Vector2i(10, 10), Vector2i(8, 11), Vector2i(10, 12), Vector2i(12, 11), Vector2i(12, 12)
	]
	var ctx_bend: Dictionary = _make_world([Vector2i(5, 6), Vector2i(14, 16)], [], mountains_bend, wps_bend, false)
	_assert_ground_below_track(ctx_bend["wb"], ctx_bend["route"], false, "연속 굽은 길 터널")


# 2. 계단 길(대각선) 터널 + 이웃 산
func test_staircase_diagonal_tunnel_ground_clear() -> void:
	var wps: Array = [
		Vector2i(5, 5), Vector2i(6, 5), Vector2i(6, 6), Vector2i(7, 6),
		Vector2i(7, 7), Vector2i(8, 7), Vector2i(8, 8), Vector2i(9, 8),
		Vector2i(9, 9), Vector2i(10, 9), Vector2i(10, 10), Vector2i(11, 10),
		Vector2i(11, 11), Vector2i(12, 11), Vector2i(12, 12), Vector2i(13, 12)
	]
	var mountains: Array = [
		Vector2i(8, 8), Vector2i(9, 8), Vector2i(9, 9),
		Vector2i(7, 8), Vector2i(8, 9), Vector2i(9, 7), Vector2i(10, 8), Vector2i(10, 9)
	]
	var ctx: Dictionary = _make_world([Vector2i(5, 3), Vector2i(13, 14)], [], mountains, wps, false)
	_assert_ground_below_track(ctx["wb"], ctx["route"], false, "계단 길 3칸 터널")


# 3. 한 칸 짧은 터널(곧은 길 + 계단 길, 이웃 산 포함)
func test_one_tile_short_tunnel_ground_clear() -> void:
	var ctx_s: Dictionary = _make_world(
		[Vector2i(6, 7), Vector2i(16, 7)], [],
		[Vector2i(11, 10), Vector2i(11, 9), Vector2i(11, 11)],
		[Vector2i(6, 10), Vector2i(16, 10)],
		false
	)
	assert_eq(ctx_s["wb"].way_view.get_portals().size(), 0, "곧은 1칸 터널은 깎은 길")
	_assert_ground_below_track(ctx_s["wb"], ctx_s["route"], false, "곧은 1칸 깎은 길")

	var wps_d: Array = [
		Vector2i(5, 5), Vector2i(6, 5), Vector2i(6, 6), Vector2i(7, 6),
		Vector2i(7, 7), Vector2i(8, 7), Vector2i(8, 8), Vector2i(9, 8),
		Vector2i(9, 9), Vector2i(10, 9), Vector2i(10, 10), Vector2i(11, 10)
	]
	var ctx_d: Dictionary = _make_world(
		[Vector2i(5, 3), Vector2i(11, 13)], [],
		[Vector2i(8, 8), Vector2i(7, 8), Vector2i(8, 9), Vector2i(9, 7)],
		wps_d,
		false
	)
	assert_eq(ctx_d["wb"].way_view.get_portals().size(), 0, "계단 1칸 터널은 깎은 길")
	_assert_ground_below_track(ctx_d["wb"], ctx_d["route"], false, "계단 1칸 깎은 길")


# 4. 두 칸 짧은 터널(굽은 2칸 + 계단 2칸, 이웃 산 포함)
func test_two_tile_short_tunnel_ground_clear() -> void:
	# 90도 모서리를 포함한 2칸 터널
	var wps_b: Array = [Vector2i(5, 10), Vector2i(10, 10), Vector2i(10, 16)]
	var mountains_b: Array = [
		Vector2i(10, 10), Vector2i(10, 11),
		Vector2i(11, 10), Vector2i(11, 11), Vector2i(9, 11)
	]
	var ctx_b: Dictionary = _make_world([Vector2i(5, 7), Vector2i(13, 16)], [], mountains_b, wps_b, false)
	_assert_ground_below_track(ctx_b["wb"], ctx_b["route"], false, "굽은 2칸 터널")

	# 계단 길 2칸 터널
	var wps_d: Array = [
		Vector2i(5, 5), Vector2i(6, 5), Vector2i(6, 6), Vector2i(7, 6),
		Vector2i(7, 7), Vector2i(8, 7), Vector2i(8, 8), Vector2i(9, 8),
		Vector2i(9, 9), Vector2i(10, 9), Vector2i(10, 10), Vector2i(11, 10)
	]
	var mountains_d: Array = [
		Vector2i(8, 8), Vector2i(9, 8),
		Vector2i(7, 8), Vector2i(8, 9), Vector2i(9, 7), Vector2i(10, 8)
	]
	var ctx_d: Dictionary = _make_world([Vector2i(5, 3), Vector2i(11, 13)], [], mountains_d, wps_d, false)
	_assert_ground_below_track(ctx_d["wb"], ctx_d["route"], false, "계단 2칸 터널")


# 5. 역 바로 옆 짧은 터널(역 칸은 낮추지 않고 선로는 땅 위로 깨끗하게 드러난다)
func test_short_tunnel_next_to_station_ground_clear() -> void:
	var wps: Array = [
		Vector2i(14, 10), Vector2i(13, 10), Vector2i(13, 11), Vector2i(12, 11),
		Vector2i(12, 12), Vector2i(10, 12), Vector2i(8, 12)
	]
	var mountains: Array = [
		Vector2i(13, 11),
		Vector2i(14, 11), Vector2i(12, 10), Vector2i(13, 12), Vector2i(12, 13)
	]
	var ctx: Dictionary = _make_world([Vector2i(16, 8), Vector2i(6, 14)], [], mountains, wps, false)
	var wb: WorldBuilder3D = ctx["wb"]
	var eng: TycoonEngine = ctx["eng"]
	var st_idx: int = 10 * wb.terrain.w + 14
	assert_false(wb.terrain._open_saved.has(st_idx), "역 칸은 깎은 길 대상에 들어가면 안 된다")
	assert_almost_eq(wb.terrain.node[st_idx], wb.road_y(eng.tile_at(Vector2i(14, 10))), 0.05, "역 칸 높이 유지")
	_assert_ground_below_track(wb, ctx["route"], false, "역 바로 옆 짧은 터널")


# 6. 도시·공장 칸은 선로 옆에 있어도 낮추지 않는다
func test_town_and_industry_tiles_not_lowered() -> void:
	var wps: Array = [
		Vector2i(5, 5), Vector2i(6, 5), Vector2i(6, 6), Vector2i(7, 6),
		Vector2i(7, 7), Vector2i(8, 7), Vector2i(8, 8), Vector2i(9, 8),
		Vector2i(9, 9), Vector2i(10, 9), Vector2i(10, 10), Vector2i(11, 10)
	]
	var town_pos := Vector2i(7, 8)
	var ind_pos := Vector2i(9, 7)
	var extra: Dictionary = {
		town_pos: ["hill", 2],
		ind_pos: ["hill", 2]
	}
	var ctx: Dictionary = _make_world(
		[town_pos, Vector2i(12, 13)],
		[["coal_mine", ind_pos]],
		[Vector2i(8, 8), Vector2i(8, 9)],
		wps,
		false,
		extra
	)
	var wb: WorldBuilder3D = ctx["wb"]
	var w: int = wb.terrain.w
	assert_false(wb.terrain._open_saved.has(town_pos.y * w + town_pos.x), "도시 칸은 낮추지 않는다")
	assert_false(wb.terrain._open_saved.has(ind_pos.y * w + ind_pos.x), "공장 칸은 낮추지 않는다")


# 7. 선로를 걷으면 낮춘 땅(터널 칸 + 이웃 칸)이 원래 높이로 돌아온다
func test_demolish_track_restores_lowered_terrain() -> void:
	var wps: Array = [
		Vector2i(5, 5), Vector2i(6, 5), Vector2i(6, 6), Vector2i(7, 6),
		Vector2i(7, 7), Vector2i(8, 7), Vector2i(8, 8), Vector2i(9, 8),
		Vector2i(9, 9), Vector2i(10, 9), Vector2i(10, 10), Vector2i(11, 10)
	]
	var mountains: Array = [Vector2i(8, 8), Vector2i(7, 8), Vector2i(8, 9), Vector2i(9, 7)]
	var ctx: Dictionary = _make_world([Vector2i(5, 3), Vector2i(11, 13)], [], mountains, wps, false)
	var wb: WorldBuilder3D = ctx["wb"]
	var eng: TycoonEngine = ctx["eng"]
	var route: Dictionary = ctx["route"]
	var w: int = wb.terrain.w
	assert_gt(wb.terrain._open_saved.size(), 0, "깎은 길로 낮춘 칸이 기록되어야 한다")

	var orig_heights: Dictionary = {}
	for p: Vector2i in mountains:
		var idx: int = p.y * w + p.x
		orig_heights[idx] = wb.terrain.base[idx]

	var del_res: Dictionary = eng.dispatch({"type": "DELETE_ROUTE", "route_id": String(route["id"])})
	assert_true(del_res["ok"], "노선 삭제 성공")
	for p: Vector2i in route["path"]:
		var q := Vector2i(p)
		if eng.tile_at(q)["station_id"] == "":
			eng.dispatch({"type": "BULLDOZE", "x": q.x, "y": q.y})
	wb.rebuild_infra()

	assert_eq(wb.terrain._open_saved.size(), 0, "선로를 걷으면 _open_saved가 비어야 한다")
	for idx: int in orig_heights:
		assert_almost_eq(wb.terrain.node[idx], float(orig_heights[idx]), 0.05, "선로를 걷으면 산 높이가 원래대로 돌아와야 한다")
