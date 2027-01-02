extends GutTest

# B8: 비행기와 배의 움직임 검증
# 1) 3개 맵에서 모든 선박 외곽 상자(OBB)와 육지 겹침 0건 + 평행 접안 + 항구 크레인 작동
# 2) 바닷길 해안 이격(배 반폭 + 0.5칸), 좁은 해협 대형 선박 차단, 길이 비례 가감속 관성
# 3) 비행기 약 3도 강하, 착지·감속·유도로·주기장 조업(계단차·수하물차)·밀어내기·활주로 끝 정지·이륙,
#    선회 기울기 <= 25도, 프레임당 방향 꺾임 < 4도, 속도 튐 없음


func _attach_views(eng: TycoonEngine) -> Array:
	var wb := WorldBuilder3D.new()
	add_child_autofree(wb)
	wb.bind_engine(eng)
	var fv := FleetView.new()
	add_child_autofree(fv)
	fv.bind(eng, wb)
	fv.trace = true
	var cam := Camera3D.new()
	add_child_autofree(cam)
	cam.position = Vector3(0.0, 90.0, 0.0)
	cam.current = true
	return [wb, fv, cam]


func _focus_camera(cam: Camera3D, wb: WorldBuilder3D, route: Dictionary) -> void:
	var path: Array = route.get("path", [])
	if path.is_empty():
		return
	var mid: Vector2 = path[path.size() / 2]
	var p: Vector3 = wb.grid_flat(mid.x, mid.y)
	cam.position = Vector3(p.x, 85.0, p.z)


# 1. 세 맵에서 모든 배 외곽 상자와 육지 겹침 0건, 평행 접안·크레인·꼬리물결 확인
func test_sea_zero_land_overlap_across_three_maps() -> void:
	var cases: Array = [
		[23, "archipelago"],
		[31, "archipelago"],
		[77, "balanced"]
	]
	var total_overlaps: int = 0
	var total_samples: int = 0
	var saw_parallel_dock: bool = false
	var saw_crane: bool = false
	var saw_wake: bool = false

	for cfg: Array in cases:
		var eng := TycoonEngine.new()
		eng.new_game({"seed": int(cfg[0]), "preset": String(cfg[1]), "width": 120, "height": 120, "start_era": 2, "ai_count": 0})
		eng.get_player()["cash"] = 900000000
		var made: int = 0
		for pair: Dictionary in AiSystem.rank_pairs(eng, "player", "sea"):
			if made >= 2:
				break
			var res: Dictionary = eng.dispatch({"type": "BUILD_LINE", "mode": "sea", "from": pair["a"], "to": pair["b"], "count": 2})
			if res["ok"]:
				made += 1
		assert_gt(made, 0, "바다 노선 생성 실패: %s" % str(cfg))
		var views: Array = _attach_views(eng)
		var wb: WorldBuilder3D = views[0]
		var fv: FleetView = views[1]
		var cam: Camera3D = views[2]
		if not eng.state["routes"].is_empty():
			_focus_camera(cam, wb, eng.state["routes"][0])

		var dt: float = 1.0 / 30.0
		for frame: int in range(360):
			if frame % 3 == 0:
				eng.step_tick()
			fv._process(dt)
			fv._smoke._process(dt)
			if not fv._smoke._wakes.is_empty():
				saw_wake = true
			for v: Dictionary in eng.state["vehicles"]:
				if v["mode"] != "sea" or not fv.poses.has(v["id"]):
					continue
				var entry: Array = fv.poses[v["id"]][0]
				var at: Vector3 = entry[0]
				var fwd: Vector3 = entry[1]
				var vis_len: float = float(entry[2])
				var raw_len: float = float(FleetView.LOOKS[v["spec_id"]][0][1])
				var scale: float = vis_len / maxf(1.0, raw_len)
				var dims: Vector2 = SeaMotion.ship_dims(String(v["spec_id"]), raw_len, scale)
				total_samples += 1
				if SeaMotion.obb_hits_land(wb, eng, at, fwd, dims.x, dims.y, 0.0):
					total_overlaps += 1
				var rec: Dictionary = fv._seen.get(v["id"], {})
				if bool(rec.get("crane_active", false)):
					saw_crane = true
				if bool(rec.get("docked", false)):
					var route: Dictionary = eng._find_route(v["route_id"])
					var stop_i: int = (route["stops"] as Array).find(int(v["path_index"]))
					if stop_i >= 0:
						var st: Dictionary = eng._find_station(String(route["station_ids"][stop_i]))
						if not st.is_empty():
							var sea: Vector2i = SeaMotion.port_sea_dir(wb, eng, st)
							var out := Vector3(float(sea.x), 0.0, float(sea.y))
							if absf(fwd.normalized().dot(out)) < 0.35:
								saw_parallel_dock = true
	gut.p("B8 sea: samples=%d overlaps=%d parallel=%s crane=%s wake=%s" % [total_samples, total_overlaps, str(saw_parallel_dock), str(saw_crane), str(saw_wake)])
	assert_gt(total_samples, 200, "충분한 선박 프레임 표본을 검사해야 한다")
	assert_eq(total_overlaps, 0, "세 맵에서 선박 외곽 상자와 육지 겹침은 0건이어야 한다")
	assert_true(saw_parallel_dock, "항구에서 배가 부두 옆으로 평행 접안해야 한다")
	assert_true(saw_crane, "정박 중 항구 크레인이 짐을 옮겨야 한다")
	assert_true(saw_wake, "운항 중 배 뒤로 꼬리물결이 생겨야 한다")


# 2. 해안 이격(배 반폭 + 0.5칸), 좁은 해협 대형 배 제한, 길이 비례 가감속
func test_sea_clearance_narrow_strait_and_inertia() -> void:
	var eng := TycoonEngine.new()
	eng.new_game({"seed": 11, "width": 28, "height": 16, "start_era": 2, "ai_count": 0})
	eng.get_player()["cash"] = 10000000
	# 전체를 물로 채우고 가운데(x=12..15)에 폭 2칸(y=7,8) 해협만 남긴 육지 장벽을 만든다
	for y: int in range(16):
		for x: int in range(28):
			var t: Dictionary = eng.tile_at(Vector2i(x, y))
			t["terrain"] = "water"
			t["elevation"] = 0
	for y: int in range(16):
		if y == 7 or y == 8:
			continue
		for x: int in range(12, 16):
			var t: Dictionary = eng.tile_at(Vector2i(x, y))
			t["terrain"] = "grass"
			t["elevation"] = 1
	# 양쪽 끝 항구 위치에 해안 칸 배치
	eng.tile_at(Vector2i(3, 7))["terrain"] = "coast"
	eng.tile_at(Vector2i(24, 7))["terrain"] = "coast"

	var ferry_path: Array[Vector2] = SmartPathfinder.find_sea_path_for_ship(eng.state, Vector2i(3, 7), Vector2i(24, 7), "player", "sea_ferry_1")
	var big_path: Array[Vector2] = SmartPathfinder.find_sea_path_for_ship(eng.state, Vector2i(3, 7), Vector2i(24, 7), "player", "sea_container_2")
	assert_gt(ferry_path.size(), 10, "작은 페리는 폭 2칸 해협을 통과할 수 있어야 한다")
	assert_eq(big_path.size(), 0, "큰 컨테이너선은 좁은 2칸 해협을 통과하지 못해야 한다")
	assert_true(SmartPathfinder.ship_fits_sea_path(eng.state, ferry_path, "sea_ferry_1"), "페리 경로는 페리 통과 기준 충족")
	assert_false(SmartPathfinder.ship_fits_sea_path(eng.state, ferry_path, "sea_container_2"), "페리 경로는 대형 컨테이너선 차단")

	var ferry_clear: float = SmartPathfinder.sea_path_clearance(eng.state, ferry_path)
	var need_ferry: float = SmartPathfinder.ship_clearance("sea_ferry_1")
	gut.p("B8 strait: ferry_clear=%.2f need=%.2f big_blocked=%s" % [ferry_clear, need_ferry, str(big_path.is_empty())])
	assert_gte(ferry_clear, need_ferry - 0.02, "바닷길은 배 반폭 + 0.5칸 이상 해안에서 떨어져야 한다")

	# 길이에 비례한 가감속 계수(긴 배일수록 낮음)
	var m_ferry: float = Terminals.ship_inertia_mult({"spec_id": "sea_ferry_1"})
	var m_bulk: float = Terminals.ship_inertia_mult({"spec_id": "sea_bulk_1"})
	var m_big: float = Terminals.ship_inertia_mult({"spec_id": "sea_container_2"})
	assert_lt(m_big, m_bulk, "컨테이너선이 벌크선보다 천천히 가감속해야 한다")
	assert_lt(m_bulk, m_ferry, "벌크선이 페리보다 천천히 가감속해야 한다")


# 3. 비행기: 약 3도 강하, 착지·감속·유도로·조업차·밀어내기·활주로 정지·이륙, 뱅크<=25도, 꺾임<4도, 속도 급변 없음
func test_air_approach_cycle_bank_and_smooth_motion() -> void:
	var eng := TycoonEngine.new()
	eng.new_game({"seed": 77, "preset": "balanced", "width": 120, "height": 120, "start_era": 2, "ai_count": 0})
	eng.get_player()["cash"] = 900000000
	var built: bool = false
	for pair: Dictionary in AiSystem.rank_pairs(eng, "player", "air"):
		if eng.dispatch({"type": "BUILD_LINE", "mode": "air", "from": pair["a"], "to": pair["b"], "count": 2})["ok"]:
			built = true
			break
	assert_true(built, "항공 노선 생성 실패")

	var views: Array = _attach_views(eng)
	var wb: WorldBuilder3D = views[0]
	var fv: FleetView = views[1]
	var cam: Camera3D = views[2]
	_focus_camera(cam, wb, eng.state["routes"][0])

	var prev_fwd: Dictionary = {}
	var prev_pos: Dictionary = {}
	var prev_spd: Dictionary = {}
	var max_turn_deg: float = 0.0
	var max_bank_deg: float = 0.0
	var max_ground_bank: float = 0.0
	var max_spd_jump: float = 0.0
	var glide_samples: Array[float] = []
	var stages: Dictionary = {}
	var saw_support: bool = false

	var dt: float = 1.0 / 30.0
	for frame: int in range(1100):
		if frame % 3 == 0:
			eng.step_tick()
		# 카메라가 첫 비행기를 따라가도록 맞춰 FAR_SKIP을 피한다
		if not eng.state["vehicles"].is_empty():
			var v0: Dictionary = eng.state["vehicles"][0]
			var p0: Vector3 = wb.grid_flat(float(v0["x"]), float(v0["y"]))
			cam.position = Vector3(p0.x, 85.0, p0.z)
		fv._process(dt)

		for v: Dictionary in eng.state["vehicles"]:
			if v["mode"] != "air" or not fv.poses.has(v["id"]):
				continue
			var vid: String = String(v["id"])
			var entry: Array = fv.poses[vid][0]
			var at: Vector3 = entry[0]
			var fwd: Vector3 = (entry[1] as Vector3).normalized()
			var rec: Dictionary = fv._seen.get(vid, {})
			var stg: String = String(rec.get("air_stage", ""))
			if stg != "":
				stages[stg] = true
			if bool(rec.get("support_drawn", false)):
				saw_support = true
			var bdeg: float = float(rec.get("air_bank_deg", 0.0))
			max_bank_deg = maxf(max_bank_deg, bdeg)
			if stg in ["taxi_in", "servicing", "pushback", "taxi_out", "hold_short", "takeoff", "touchdown", "decel"]:
				max_ground_bank = maxf(max_ground_bank, bdeg)
			if stg == "approach" and rec.has("air_glide_deg"):
				glide_samples.append(float(rec["air_glide_deg"]))

			if prev_fwd.has(vid):
				var turn_deg: float = rad_to_deg(acos(clampf((prev_fwd[vid] as Vector3).dot(fwd), -1.0, 1.0)))
				max_turn_deg = maxf(max_turn_deg, turn_deg)
			if prev_pos.has(vid):
				var spd: float = at.distance_to(prev_pos[vid] as Vector3) / dt
				if prev_spd.has(vid):
					var jump: float = absf(spd - float(prev_spd[vid]))
					max_spd_jump = maxf(max_spd_jump, jump)
				prev_spd[vid] = spd
			prev_fwd[vid] = fwd
			prev_pos[vid] = at

	var avg_glide: float = 0.0
	for g: float in glide_samples:
		avg_glide += g
	if not glide_samples.is_empty():
		avg_glide /= float(glide_samples.size())

	gut.p("B8 air: max_turn=%.2fdeg max_bank=%.2fdeg ground_bank=%.2fdeg max_spd_jump=%.2f glide=%.2fdeg stages=%s support=%s" % [
		max_turn_deg, max_bank_deg, max_ground_bank, max_spd_jump, avg_glide, str(stages.keys()), str(saw_support)
	])
	assert_lt(max_turn_deg, 4.0, "비행기 프레임당 방향 꺾임은 4도 미만이어야 한다")
	assert_lte(max_bank_deg, 25.5, "비행기 선회 기울기는 25도 이내여야 한다")
	assert_lte(max_ground_bank, 0.5, "지상에서는 비행기가 기울지 않아야 한다")
	assert_lt(max_spd_jump, 4.0, "비행기 속도가 한 프레임에 갑자기 튀지 않아야 한다")
	assert_gt(glide_samples.size(), 5, "최종 강하(approach) 구간이 관측되어야 한다")
	assert_between(avg_glide, 1.8, 4.5, "최종 강하각은 약 3도여야 한다")
	assert_true(stages.has("approach"), "강하(approach) 단계 확인")
	assert_true(stages.has("touchdown") or stages.has("decel"), "착지·감속 단계 확인")
	assert_true(stages.has("taxi_in"), "유도로 진입(taxi_in) 확인")
	assert_true(stages.has("servicing"), "주기장 정차·조업(servicing) 확인")
	assert_true(saw_support, "계단차와 수하물차가 비행기에 다가왔다 물러나야 한다")
	assert_true(stages.has("pushback"), "주기장 밀어내기(pushback) 확인")
	assert_true(stages.has("taxi_out"), "이륙 유도로 주행(taxi_out) 확인")
	assert_true(stages.has("hold_short"), "활주로 끝 정지(hold_short) 확인")
	assert_true(stages.has("takeoff"), "활주로 가속 이륙(takeoff) 확인")
