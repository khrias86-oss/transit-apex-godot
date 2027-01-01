extends GutTest

# N1: 터널 입구가 실제 선로(LanePath)의 위치·각도·높이·기울기와 맞는지 검증한다.
# 입구 모형(WayModels._tunnel)의 점유 구간 z ∈ [-2.60, +1.60](월드 단위) 안에서
# 선로 위 여러 점의 좌우 벗어남 + 차량 반폭이 입구 안쪽 반폭보다 작아야 한다.

const CAR_HALF_W: float = 0.35      # 열차 반폭(약 1.4m × 0.25)
const PORTAL_Z_FRONT: float = -2.60 # 옹벽 끝(-10.4m × 0.25, 바깥쪽)
const PORTAL_Z_BACK: float = 1.60   # 덮개 뒤(+6.4m × 0.25, 굴 안쪽)


func _make_world(towns: Array, mountains: Array, waypoints: Array, is_double: bool = false, mode: String = "rail", extra_heights: Dictionary = {}) -> Dictionary:
	var eng: TycoonEngine = WorldFixture.flat_world(towns, [], 2, 0, 20000000)
	for p: Vector2i in mountains:
		var t: Dictionary = eng.tile_at(p)
		t["terrain"] = "mountain"
		t["elevation"] = 3
	for p: Vector2i in extra_heights:
		var t: Dictionary = eng.tile_at(p)
		var info: Array = extra_heights[p]
		t["terrain"] = info[0]
		t["elevation"] = int(info[1])

	var sid_a: String = WorldFixture.build_station(eng, waypoints[0], mode)
	var sid_b: String = WorldFixture.build_station(eng, waypoints[-1], mode)
	assert_ne(sid_a, "", "출발 역 건설 성공")
	assert_ne(sid_b, "", "도착 역 건설 성공")

	var build_res: Dictionary = eng.dispatch({
		"type": "BUILD_PATH",
		"mode": mode,
		"waypoints": waypoints,
		"strategy": "manual",
		"double": is_double
	})
	assert_true(build_res["ok"], "선로/도로 건설 실패: %s" % str(build_res))

	var route_res: Dictionary = eng.dispatch({
		"type": "CREATE_ROUTE",
		"mode": mode,
		"station_ids": [sid_a, sid_b]
	})
	assert_true(route_res["ok"], "노선 생성 실패: %s" % str(route_res))
	var route: Dictionary = eng._find_route(String(route_res["route_id"]))

	var wb := WorldBuilder3D.new()
	add_child_autofree(wb)
	wb.bind_engine(eng)
	return {"eng": eng, "wb": wb, "route": route}


# WayView가 배치한 터널 입구 Transform 목록을 읽는다.
# 헤드리스(Dummy RenderingServer)에서는 MultiMesh.get_instance_transform()이 항등행렬을 돌려주므로
# WayView.get_portals()가 있으면 그것을 쓰고, 수정 전 코드 검증 시에는 _mouths()의 실제 출력(lots)을 읽는다.
func _placed_portals(wb: WorldBuilder3D) -> Array:
	if wb.way_view.has_method("get_portals"):
		return wb.way_view.get_portals()
	var lots: Dictionary = {}
	var cuts: Array = []
	for t: Dictionary in wb.engine.state["tiles"]:
		if t["tunnel"] != "":
			wb.way_view._mouths(t, lots, cuts)
	var out: Array = []
	for key: Array in lots:
		var id: String = String(key[0])
		if not id.begins_with("tunnel_"):
			continue
		for xf: Transform3D in lots[key]:
			out.append({
				"id": id,
				"xf": xf,
				"half_inner": float(WayModels.WIDE[id]) * 0.5 * 0.25
			})
	return out


# 입구 모형이 차지하는 구간(z ∈ [PORTAL_Z_FRONT, PORTAL_Z_BACK]) 안에서
# 선로 위 여러 점의 최대 좌우 벗어남(레일 중심 기준)을 잰다.
func _max_clearance_used(wb: WorldBuilder3D, route: Dictionary, portal: Dictionary, is_double: bool) -> float:
	var lp: LanePath = wb.tracks.lane_of(route)
	var xf: Transform3D = portal["xf"]
	var at: Vector3 = xf.origin
	# Basis.looking_at(fwd)는 -Z가 바깥(fwd), +Z가 굴 안쪽, +X가 오른쪽(수평)이다
	var right_dir: Vector3 = xf.basis.x.normalized()
	var in_dir: Vector3 = xf.basis.z.normalized()
	var travels: Array = [1.0, -1.0] if is_double else [1.0]
	var none := func(_k: int) -> int: return 0
	var worst: float = 0.0
	var checked: int = 0
	var steps: int = maxi(16, ceili(lp.length / 0.15))
	for k: int in range(steps + 1):
		var s: float = lp.length * float(k) / float(steps)
		var base_p: Vector3 = lp.at(s)
		var rel_base: Vector3 = base_p - at
		var z_local: float = rel_base.dot(in_dir)
		if z_local < PORTAL_Z_FRONT or z_local > PORTAL_Z_BACK:
			continue
		# 다른 터널 입구와 멀리 떨어진 선로 구간이 우연히 같은 z 평면에 걸리지 않게 거리 제한
		if rel_base.length() > 5.0:
			continue
		checked += 1
		for travel: float in travels:
			var side: float = wb.tracks.side_at(route, lp, s, travel, none)
			var rail_p: Vector3 = base_p + lp.right(s) * side
			var lat: float = absf((rail_p - at).dot(right_dir))
			worst = maxf(worst, lat + CAR_HALF_W)
	assert_gt(checked, 4, "입구 점유 구간 안에 선로 표본이 충분해야 한다")
	return worst


func _assert_all_portals_clear(wb: WorldBuilder3D, route: Dictionary, expected_count: int, is_double: bool, label: String) -> Array:
	var portals: Array = _placed_portals(wb)
	assert_eq(portals.size(), expected_count, "%s: 입구 개수" % label)
	for idx: int in range(portals.size()):
		var p: Dictionary = portals[idx]
		var used: float = _max_clearance_used(wb, route, p, is_double)
		var limit: float = float(p["half_inner"])
		assert_lt(used, limit, "%s 입구#%d (%s): 좌우 벗어남+차반폭(%.3f) >= 입구 안쪽 반폭(%.3f)" % [label, idx, String(p["id"]), used, limit])
	return portals


# 1. 곧은 3칸 단선 터널
func test_straight_three_tile_single_rail_tunnel() -> void:
	var mountains: Array = [Vector2i(11, 10), Vector2i(12, 10), Vector2i(13, 10)]
	var wps: Array = [Vector2i(6, 10), Vector2i(18, 10)]
	var ctx: Dictionary = _make_world([Vector2i(6, 8), Vector2i(18, 8)], mountains, wps, false)
	_assert_all_portals_clear(ctx["wb"], ctx["route"], 2, false, "곧은 3칸 단선")


# 2. 계단처럼 꺾인 비스듬한 3칸 단선 터널 (수정 전에는 직교 입구라 벽을 뚫고 실패해야 한다)
func test_staircase_diagonal_three_tile_rail_tunnel() -> void:
	var wps: Array = [
		Vector2i(5, 5), Vector2i(6, 5), Vector2i(6, 6), Vector2i(7, 6),
		Vector2i(7, 7), Vector2i(8, 7), Vector2i(8, 8), Vector2i(9, 8),
		Vector2i(9, 9), Vector2i(10, 9), Vector2i(10, 10), Vector2i(11, 10),
		Vector2i(11, 11), Vector2i(12, 11), Vector2i(12, 12), Vector2i(13, 12)
	]
	var mountains: Array = [Vector2i(8, 8), Vector2i(9, 8), Vector2i(9, 9)]
	var ctx: Dictionary = _make_world([Vector2i(5, 3), Vector2i(13, 14)], mountains, wps, false)
	var portals: Array = _assert_all_portals_clear(ctx["wb"], ctx["route"], 2, false, "비스듬한 계단 3칸 단선")
	# 입구 방향이 축(0/90도)이 아니라 대각선(~45도)에 가까워야 한다
	for p: Dictionary in portals:
		var fwd: Vector3 = -(p["xf"] as Transform3D).basis.z.normalized()
		assert_gt(absf(fwd.x), 0.35, "대각선 터널 입구 fwd.x가 비스듬해야 한다: %s" % str(fwd))
		assert_gt(absf(fwd.z), 0.35, "대각선 터널 입구 fwd.z가 비스듬해야 한다: %s" % str(fwd))


# 3. 굽은 길 터널 (입구 바로 앞에서 90도 꺾이는 선로)
func test_curved_approach_rail_tunnel() -> void:
	var wps: Array = [Vector2i(5, 10), Vector2i(10, 10), Vector2i(10, 17)]
	# 꺾이는 모서리 직후부터 3칸 터널 — 곡선이 입구 길이 안에 들어온다
	var mountains: Array = [Vector2i(10, 11), Vector2i(10, 12), Vector2i(10, 13)]
	var ctx: Dictionary = _make_world([Vector2i(5, 8), Vector2i(12, 17)], mountains, wps, false)
	_assert_all_portals_clear(ctx["wb"], ctx["route"], 2, false, "굽은 길 3칸 단선")


# 4. 복선 3칸 터널 (곧은 길 + 비스듬한 길)
func test_double_track_rail_tunnels() -> void:
	var mountains_s: Array = [Vector2i(11, 10), Vector2i(12, 10), Vector2i(13, 10)]
	var ctx_s: Dictionary = _make_world([Vector2i(6, 8), Vector2i(18, 8)], mountains_s, [Vector2i(6, 10), Vector2i(18, 10)], true)
	var portals_s: Array = _assert_all_portals_clear(ctx_s["wb"], ctx_s["route"], 2, true, "곧은 3칸 복선")
	for p: Dictionary in portals_s:
		assert_eq(String(p["id"]), "tunnel_rail_2", "복선 터널은 tunnel_rail_2를 써야 한다")

	var wps_d: Array = [
		Vector2i(5, 5), Vector2i(6, 5), Vector2i(6, 6), Vector2i(7, 6),
		Vector2i(7, 7), Vector2i(8, 7), Vector2i(8, 8), Vector2i(9, 8),
		Vector2i(9, 9), Vector2i(10, 9), Vector2i(10, 10), Vector2i(11, 10),
		Vector2i(11, 11), Vector2i(12, 11), Vector2i(12, 12), Vector2i(13, 12)
	]
	var mountains_d: Array = [Vector2i(8, 8), Vector2i(9, 8), Vector2i(9, 9)]
	var ctx_d: Dictionary = _make_world([Vector2i(5, 3), Vector2i(13, 14)], mountains_d, wps_d, true)
	var portals_d: Array = _assert_all_portals_clear(ctx_d["wb"], ctx_d["route"], 2, true, "비스듬한 3칸 복선")
	for p: Dictionary in portals_d:
		assert_eq(String(p["id"]), "tunnel_rail_2", "비스듬한 복선 터널은 tunnel_rail_2를 써야 한다")


# 5. 오르막 터널 입구의 높이와 기울기가 선로(LanePath)를 따른다
func test_sloped_rail_tunnel_follows_height_and_pitch() -> void:
	var mountains: Array = [Vector2i(12, 10), Vector2i(13, 10), Vector2i(14, 10)]
	var extra: Dictionary = {
		Vector2i(9, 10): ["hill", 2],
		Vector2i(10, 10): ["hill", 2],
		Vector2i(11, 10): ["hill", 2],
	}
	var wps: Array = [Vector2i(5, 10), Vector2i(19, 10)]
	var ctx: Dictionary = _make_world([Vector2i(5, 8), Vector2i(19, 8)], mountains, wps, false, "rail", extra)
	var wb: WorldBuilder3D = ctx["wb"]
	var route: Dictionary = ctx["route"]
	var lp: LanePath = wb.tracks.lane_of(route)
	var portals: Array = _assert_all_portals_clear(wb, route, 2, false, "경사 3칸 단선")
	for p: Dictionary in portals:
		var xf: Transform3D = p["xf"]
		var at: Vector3 = xf.origin
		# 입구 원점에서 가장 가까운 선로 지점을 찾아 높이와 기울기 일치 확인
		var best_s: float = 0.0
		var best_d: float = INF
		var steps: int = maxi(20, ceili(lp.length / 0.1))
		for k: int in range(steps + 1):
			var s: float = lp.length * float(k) / float(steps)
			var d: float = Vector2(lp.at(s).x - at.x, lp.at(s).z - at.z).length()
			if d < best_d:
				best_d = d
				best_s = s
		var on_lp: Vector3 = lp.at(best_s)
		assert_almost_eq(at.y, on_lp.y, 0.08, "입구 높이가 선로 높이를 따라야 한다")
		var lp_dir: Vector3 = lp.ahead(best_s)
		var portal_in: Vector3 = xf.basis.z.normalized()
		# 입구 진행 방향(안쪽 또는 바깥쪽)의 y 기울기가 선로와 일치해야 한다
		var align_sign: float = 1.0 if portal_in.dot(lp_dir) >= 0.0 else -1.0
		assert_almost_eq(portal_in.y, lp_dir.y * align_sign, 0.03, "입구 기울기가 선로 기울기를 따라야 한다")


# 6. 한 칸 터널(곧은 길·비스듬한 길): 입구 둘을 맞붙이지 않고 깎은 길로 만든다
func test_one_tile_rail_tunnel_becomes_open_cutting() -> void:
	# 곧은 1칸 터널
	var ctx_s: Dictionary = _make_world(
		[Vector2i(6, 8), Vector2i(16, 8)],
		[Vector2i(11, 10)],
		[Vector2i(6, 10), Vector2i(16, 10)],
		false
	)
	var wb_s: WorldBuilder3D = ctx_s["wb"]
	var eng_s: TycoonEngine = ctx_s["eng"]
	assert_eq(_placed_portals(wb_s).size(), 0, "곧은 1칸 터널은 입구 둘을 맞붙이지 않아야 한다")
	assert_null(wb_s.terrain.cut_image(), "입구가 없는 1칸 터널은 땅 구멍(cut_map)을 뚫지 않아야 한다")
	var cs: Vector3 = wb_s.tile_center(11, 10)
	var ys: float = wb_s.road_y(eng_s.tile_at(Vector2i(11, 10)))
	assert_almost_eq(wb_s.terrain.sample(cs.x, cs.z), ys, 0.15, "곧은 1칸 터널은 지형이 선로 높이로 깎여야 한다")
	# 다른 건설로 rebuild_infra가 다시 돌아도 깎은 길이 유지된다
	wb_s.rebuild_infra()
	assert_eq(_placed_portals(wb_s).size(), 0, "rebuild_infra 후에도 1칸 터널 입구 0개 유지")
	assert_almost_eq(wb_s.terrain.sample(cs.x, cs.z), ys, 0.15, "rebuild_infra 후에도 1칸 터널 지형 유지")

	# 비스듬한 계단 1칸 터널
	var wps_d: Array = [
		Vector2i(5, 5), Vector2i(6, 5), Vector2i(6, 6), Vector2i(7, 6),
		Vector2i(7, 7), Vector2i(8, 7), Vector2i(8, 8), Vector2i(9, 8),
		Vector2i(9, 9), Vector2i(10, 9), Vector2i(10, 10), Vector2i(11, 10)
	]
	var ctx_d: Dictionary = _make_world([Vector2i(5, 3), Vector2i(11, 12)], [Vector2i(8, 8)], wps_d, false)
	var wb_d: WorldBuilder3D = ctx_d["wb"]
	var eng_d: TycoonEngine = ctx_d["eng"]
	assert_eq(_placed_portals(wb_d).size(), 0, "비스듬한 1칸 터널은 입구 둘을 맞붙이지 않아야 한다")
	var cd: Vector3 = wb_d.tile_center(8, 8)
	var yd: float = wb_d.road_y(eng_d.tile_at(Vector2i(8, 8)))
	assert_almost_eq(wb_d.terrain.sample(cd.x, cd.z), yd, 0.15, "비스듬한 1칸 터널도 지형이 선로 높이로 깎여야 한다")


# 7. 회전 땅 구멍: 비스듬한 터널과 가파른 산에서 구멍 픽셀이 입구 모형 밖으로 비어져 나오지 않는다
func test_rotated_terrain_cuts_stay_inside_portal_shell() -> void:
	var wps: Array = [
		Vector2i(5, 5), Vector2i(6, 5), Vector2i(6, 6), Vector2i(7, 6),
		Vector2i(7, 7), Vector2i(8, 7), Vector2i(8, 8), Vector2i(9, 8),
		Vector2i(9, 9), Vector2i(10, 9), Vector2i(10, 10), Vector2i(11, 10),
		Vector2i(11, 11), Vector2i(12, 11), Vector2i(12, 12), Vector2i(13, 12)
	]
	var mountains: Array = [Vector2i(8, 8), Vector2i(9, 8), Vector2i(9, 9)]
	var ctx: Dictionary = _make_world([Vector2i(5, 3), Vector2i(13, 14)], mountains, wps, false)
	var wb: WorldBuilder3D = ctx["wb"]
	var img: Image = wb.terrain.cut_image()
	assert_not_null(img, "3칸 터널에는 cut_map이 생성되어야 한다")
	var portals: Array = _placed_portals(wb)
	assert_eq(portals.size(), 2, "대각선 3칸 터널 입구 2개")

	var w: int = wb.terrain.w
	var h: int = wb.terrain.h
	var res: int = TerrainView.CUT_RES
	var hp: float = 2.0 / float(res)

	# 각 입구 앞면 중앙(-0.60 부근)은 반드시 뚫려 있어야 한다
	for p: Dictionary in portals:
		var xf: Transform3D = p["xf"]
		var in_dir: Vector3 = xf.basis.z.normalized()
		var mouth_pt: Vector3 = xf.origin + in_dir * (-0.8)
		var ix: int = clampi(floori((mouth_pt.x * 0.25 + float(w) * 0.5) * float(res)), 0, w * res - 1)
		var iz: int = clampi(floori((mouth_pt.z * 0.25 + float(h) * 0.5) * float(res)), 0, h * res - 1)
		assert_gt(img.get_pixel(ix, iz).r, 0.5, "입구 앞면 중앙은 뚫려 있어야 한다")

	# 뚫린 모든 픽셀의 네 모서리가 최소 한 입구의 외벽·바닥·뒷벽 안에 들어가야 한다(검은 틈 0건)
	var cut_pixels: int = 0
	var leaked_pixels: int = 0
	for iz: int in range(img.get_height()):
		var wz: float = ((float(iz) + 0.5) / float(res) - float(h) * 0.5) * 4.0
		for ix: int in range(img.get_width()):
			if img.get_pixel(ix, iz).r <= 0.5:
				continue
			cut_pixels += 1
			var wx: float = ((float(ix) + 0.5) / float(res) - float(w) * 0.5) * 4.0
			var inside_any: bool = false
			for p: Dictionary in portals:
				var xf: Transform3D = p["xf"]
				var at: Vector3 = xf.origin
				var in_dir: Vector3 = xf.basis.z.normalized()
				var f2 := Vector2(in_dir.x, in_dir.z).normalized()
				var r2 := Vector2(-f2.y, f2.x)
				var hw: float = float(p["half_inner"])
				var all_corners_ok: bool = true
				for ox: float in [-hp, hp]:
					for oz: float in [-hp, hp]:
						var rel := Vector2(wx + ox - at.x, wz + oz - at.z)
						var lx: float = rel.dot(r2)
						var lz: float = rel.dot(f2)
						var max_hw: float = hw + (0.25 if lz >= -0.60 else 0.2125)
						if lz < -2.60 or lz > 1.50 or absf(lx) > max_hw + 0.005:
							all_corners_ok = false
							break
					if not all_corners_ok:
						break
				if all_corners_ok:
					inside_any = true
					break
			if not inside_any:
				leaked_pixels += 1
	assert_gt(cut_pixels, 10, "터널 입구 구멍 픽셀이 존재해야 한다")
	assert_eq(leaked_pixels, 0, "입구 모형 밖으로 비어져 나온 구멍 픽셀이 없어야 한다")

	# 지붕 위 가파른 산(sample > portal_y + 1.85)은 뚫리지 않아야 한다(뒷벽 위 검은 구멍 방지)
	for p: Dictionary in portals:
		var xf: Transform3D = p["xf"]
		var at: Vector3 = xf.origin
		var in_dir: Vector3 = xf.basis.z.normalized()
		var back_pt: Vector3 = at + in_dir * 1.15
		if wb.terrain.sample(back_pt.x, back_pt.z) > back_pt.y + 1.95:
			var ix: int = clampi(floori((back_pt.x * 0.25 + float(w) * 0.5) * float(res)), 0, w * res - 1)
			var iz: int = clampi(floori((back_pt.z * 0.25 + float(h) * 0.5) * float(res)), 0, h * res - 1)
			assert_lt(img.get_pixel(ix, iz).r, 0.5, "지붕보다 높은 산비탈은 뚫리지 않아야 한다")


# 8. 도로 터널: 곧은 3칸·굽은 진입 3칸에서 차량 경로가 벽에 닿지 않고, 1칸 도로 터널은 깎은 길로 만든다
func test_road_tunnels_clearance_and_short_cutting() -> void:
	const ROAD_CAR_HALF_W: float = 0.30
	# 곧은 3칸 도로 터널
	var ctx_s: Dictionary = _make_world(
		[Vector2i(6, 8), Vector2i(18, 8)],
		[Vector2i(11, 10), Vector2i(12, 10), Vector2i(13, 10)],
		[Vector2i(6, 10), Vector2i(18, 10)],
		false,
		"road"
	)
	var wb_s: WorldBuilder3D = ctx_s["wb"]
	var route_s: Dictionary = ctx_s["route"]
	var portals_s: Array = _placed_portals(wb_s)
	assert_eq(portals_s.size(), 2, "곧은 3칸 도로 터널 입구 2개")
	_assert_road_portals_clear(wb_s, route_s, portals_s, ROAD_CAR_HALF_W, "곧은 3칸 도로")

	# 입구 바로 바깥에서 90도 꺾이는 3칸 도로 터널
	var ctx_b: Dictionary = _make_world(
		[Vector2i(5, 8), Vector2i(12, 17)],
		[Vector2i(10, 11), Vector2i(10, 12), Vector2i(10, 13)],
		[Vector2i(5, 10), Vector2i(10, 10), Vector2i(10, 17)],
		false,
		"road"
	)
	var wb_b: WorldBuilder3D = ctx_b["wb"]
	var route_b: Dictionary = ctx_b["route"]
	var portals_b: Array = _placed_portals(wb_b)
	assert_eq(portals_b.size(), 2, "굽은 진입 3칸 도로 터널 입구 2개")
	_assert_road_portals_clear(wb_b, route_b, portals_b, ROAD_CAR_HALF_W, "굽은 진입 3칸 도로")

	# 1칸 도로 터널 → 깎은 길(입구 0개)
	var ctx_1: Dictionary = _make_world(
		[Vector2i(6, 8), Vector2i(16, 8)],
		[Vector2i(11, 10)],
		[Vector2i(6, 10), Vector2i(16, 10)],
		false,
		"road"
	)
	var wb_1: WorldBuilder3D = ctx_1["wb"]
	var eng_1: TycoonEngine = ctx_1["eng"]
	assert_eq(_placed_portals(wb_1).size(), 0, "1칸 도로 터널은 입구 둘을 맞붙이지 않아야 한다")
	var c1: Vector3 = wb_1.tile_center(11, 10)
	assert_almost_eq(wb_1.terrain.sample(c1.x, c1.z), wb_1.road_y(eng_1.tile_at(Vector2i(11, 10))), 0.15, "1칸 도로 터널은 지형이 도로 높이로 깎여야 한다")


func _assert_road_portals_clear(wb: WorldBuilder3D, route: Dictionary, portals: Array, car_hw: float, label: String) -> void:
	# FleetView.lane()과 같은 도로 곡선(rmax = 0.46)
	var lp: LanePath = LanePath.build(route["path"], wb.road_heights(route["path"]), wb.grid_flat, 0.46)
	for idx: int in range(portals.size()):
		var p: Dictionary = portals[idx]
		var xf: Transform3D = p["xf"]
		var at: Vector3 = xf.origin
		var right_dir: Vector3 = xf.basis.x.normalized()
		var in_dir: Vector3 = xf.basis.z.normalized()
		var worst: float = 0.0
		var checked: int = 0
		var steps: int = maxi(16, ceili(lp.length / 0.15))
		for k: int in range(steps + 1):
			var s: float = lp.length * float(k) / float(steps)
			var base_p: Vector3 = lp.at(s)
			var rel: Vector3 = base_p - at
			var z_local: float = rel.dot(in_dir)
			if z_local < PORTAL_Z_FRONT or z_local > PORTAL_Z_BACK or rel.length() > 5.0:
				continue
			checked += 1
			for dir_s: float in [-1.0, 1.0]:
				var car_p: Vector3 = base_p + lp.right(s) * RoadView.LANE * dir_s
				var lat: float = absf((car_p - at).dot(right_dir))
				worst = maxf(worst, lat + car_hw)
		assert_gt(checked, 4, "%s 입구#%d 표본 수" % [label, idx])
		assert_lt(worst, float(p["half_inner"]), "%s 입구#%d: 좌우 벗어남+차반폭(%.3f) >= 입구 안쪽 반폭(%.3f)" % [label, idx, worst, float(p["half_inner"])])


# 9. N3: 굽은 길·계단 길 터널 입구가 현(chord) 보정 우선 탐색으로 산속 깊숙이 과도하게 밀리지 않는다
func test_curved_portal_shift_stays_minimal() -> void:
	var wps: Array = [Vector2i(5, 10), Vector2i(10, 10), Vector2i(10, 17)]
	var mountains: Array = [Vector2i(10, 11), Vector2i(10, 12), Vector2i(10, 13)]
	var ctx: Dictionary = _make_world([Vector2i(5, 8), Vector2i(12, 17)], mountains, wps, false)
	var wb: WorldBuilder3D = ctx["wb"]
	var lp: LanePath = wb.tracks.lane_of(ctx["route"])
	var run_tiles: Dictionary = {Vector2i(10, 11): true, Vector2i(10, 12): true, Vector2i(10, 13): true}
	var s_enter: float = wb.way_view._crossing_s(lp, run_tiles, lp.dist_at(5.5), lp.dist_at(5.0), lp.dist_at(9.0), true)
	var s_exit: float = wb.way_view._crossing_s(lp, run_tiles, lp.dist_at(8.5), lp.dist_at(5.0), lp.dist_at(9.0), false)
	var p_enter: Vector3 = lp.at(s_enter)
	var p_exit: Vector3 = lp.at(s_exit)
	var portals: Array = _assert_all_portals_clear(wb, ctx["route"], 2, false, "굽은 길 최소 이동")
	for p: Dictionary in portals:
		var at: Vector3 = p["at"]
		var d_min: float = minf(
			Vector2(at.x - p_enter.x, at.z - p_enter.z).length(),
			Vector2(at.x - p_exit.x, at.z - p_exit.z).length()
		)
		assert_lte(d_min, WayView.MAX_PORTAL_IN_SHIFT + 0.1, "입구 이동 거리가 상한을 넘지 않아야 한다(%.2f)" % d_min)

	# 계단 길(대각선) 터널은 현(chord) 보정으로 원래 드나드는 점 근처(1.0 이내)에 놓인다
	var wps_d: Array = [
		Vector2i(5, 5), Vector2i(6, 5), Vector2i(6, 6), Vector2i(7, 6),
		Vector2i(7, 7), Vector2i(8, 7), Vector2i(8, 8), Vector2i(9, 8),
		Vector2i(9, 9), Vector2i(10, 9), Vector2i(10, 10), Vector2i(11, 10),
		Vector2i(11, 11), Vector2i(12, 11), Vector2i(12, 12), Vector2i(13, 12)
	]
	var mountains_d: Array = [Vector2i(8, 8), Vector2i(9, 8), Vector2i(9, 9)]
	var ctx_d: Dictionary = _make_world([Vector2i(5, 3), Vector2i(13, 14)], mountains_d, wps_d, false)
	var wb_d: WorldBuilder3D = ctx_d["wb"]
	var lp_d: LanePath = wb_d.tracks.lane_of(ctx_d["route"])
	var run_d: Dictionary = {Vector2i(8, 8): true, Vector2i(9, 8): true, Vector2i(9, 9): true}
	var sd_enter: float = wb_d.way_view._crossing_s(lp_d, run_d, lp_d.dist_at(5.5), lp_d.dist_at(5.0), lp_d.dist_at(9.0), true)
	var sd_exit: float = wb_d.way_view._crossing_s(lp_d, run_d, lp_d.dist_at(8.5), lp_d.dist_at(5.0), lp_d.dist_at(9.0), false)
	var pd_enter: Vector3 = lp_d.at(sd_enter)
	var pd_exit: Vector3 = lp_d.at(sd_exit)
	var portals_d: Array = _assert_all_portals_clear(wb_d, ctx_d["route"], 2, false, "계단 길 최소 이동")
	for p: Dictionary in portals_d:
		var at: Vector3 = p["at"]
		var d_min: float = minf(
			Vector2(at.x - pd_enter.x, at.z - pd_enter.z).length(),
			Vector2(at.x - pd_exit.x, at.z - pd_exit.z).length()
		)
		assert_lt(d_min, 1.0, "대각선 터널 입구가 불필요하게 밀리지 않아야 한다(%.2f)" % d_min)
