extends GutTest

# B4 대륙: 화면과 속도 검증 시험
# 1) 300×300 대륙 단위 그리기, 먼 모습(땅 덩어리·도시 점), 0.5초 미만 분할 생성, 비활성 대륙 언로드 및 전후 속도·메모리 측정
# 2) 끝까지 축소 시 네 대륙 시야 확보 + 작은 지도 대륙 이름·바닷길·하늘길 표시 및 대륙 이름 클릭 이동
# 3) 3막 열림 장면(8초 미만, 순차 드러남·이름 표시, 건너뛰기, 움직임 줄이기 준수, 2막→3막 자동 발동)
# 4) Wildlife 부분 갱신, Spinner 원거리 휴면·움직임 줄이기, StationView 둘레 변화 감지

var _saved_still: bool = false
var _had_still: bool = false


func before_each() -> void:
	var opts: Dictionary = Career.d.get_or_add("options", {})
	_had_still = opts.has("still")
	_saved_still = bool(opts.get("still", false))
	opts["still"] = false


func after_each() -> void:
	var opts: Dictionary = Career.d.get_or_add("options", {})
	if _had_still:
		opts["still"] = _saved_still
	else:
		opts.erase("still")


func _make_300_engine(seed_val: int = 4201) -> TycoonEngine:
	return TycoonEngine.new({
		"seed": seed_val,
		"width": 150,
		"height": 150,
		"preset": "continents",
		"era": 3,
		"year": 2005,
		"cash": 5000000
	})


func _count_descendants(node: Node) -> int:
	var n: int = 1
	for c: Node in node.get_children():
		n += _count_descendants(c)
	return n


func _continent_by_id(eng: TycoonEngine, cid: String) -> Dictionary:
	for c: Dictionary in eng.state.get("continents", []):
		if String(c["id"]) == cid:
			return c
	return {}


func test_b4_continent_streaming_far_proxy_chunked_and_unload() -> void:
	var mem_before: int = OS.get_static_memory_usage()
	var eng: TycoonEngine = _make_300_engine(4201)
	assert_eq(int(eng.state["width"]), 300, "300×300 대륙 세계 생성")
	assert_true(Continents.is_expanded(eng.state), "대륙 확장 확인")

	var wb := WorldBuilder3D.new()
	add_child_autofree(wb)

	var t0: int = Time.get_ticks_usec()
	wb.bind_engine(eng)
	var rebuild_ms: float = float(Time.get_ticks_usec() - t0) / 1000.0
	var mem_after_rebuild: int = OS.get_static_memory_usage()
	var nodes_after_rebuild: int = _count_descendants(wb)
	var dirty_nature: int = wb._nature_dirty.size()

	assert_lt(rebuild_ms, 1500.0, "300 세계 초기 진입 멈춤 1.5초 아래")
	assert_eq(wb.terrain.proxy_count(), 4, "4개 대륙 먼 모습(땅 덩어리) 판 생성")
	assert_true(wb.active_continents.has("home"), "초기 활성 대륙에 본토 포함")
	assert_false(wb.active_continents.has("agri"), "먼 대륙(농업·관광)은 자세히 불러오지 않음")
	assert_true(wb.terrain.is_proxy_visible("agri"), "먼 대륙은 지형 프록시 표시")
	assert_true(wb.cities.is_far_dots_visible("agri"), "먼 대륙은 도시 점 표시")
	assert_lt(dirty_nature, 1849, "전체 300 지도 숲을 한꺼번에 대기열에 올리지 않음")

	# 본토 스트리밍 완료까지 매 프레임 분할 실행(각 프레임 500ms 미만 보장)
	var max_step_ms: float = 0.0
	for _i: int in range(80):
		if not wb.has_pending_stream():
			break
		var ts: int = Time.get_ticks_usec()
		wb.step_stream(WorldBuilder3D.STREAM_BUDGET_US)
		var dt_ms: float = float(Time.get_ticks_usec() - ts) / 1000.0
		max_step_ms = maxf(max_step_ms, dt_ms)
	assert_lt(max_step_ms, 500.0, "초기 대륙 분할 생성이 0.5초를 넘기지 않음")

	# 인프라 1건 변경 후 rebuild_infra + wildlife 부분 갱신 측정
	eng.infra_version += 1
	var t_i0: int = Time.get_ticks_usec()
	wb.rebuild_infra()
	var infra_ms: float = float(Time.get_ticks_usec() - t_i0) / 1000.0
	var t_w0: int = Time.get_ticks_usec()
	wb.wildlife.step_stream(WorldBuilder3D.STREAM_BUDGET_US)
	var wildlife_ms: float = float(Time.get_ticks_usec() - t_w0) / 1000.0

	# 카메라를 먼 대륙(agri)으로 이동: 본토 언로드 + agri 분할 스트리밍(0.5초 미만)
	var agri: Dictionary = _continent_by_id(eng, "agri")
	var agri_g: Vector2 = wb.continent_center_grid(agri)
	var agri_w: Vector3 = wb.grid_flat(agri_g.x, agri_g.y)
	var t_pan0: int = Time.get_ticks_usec()
	wb.set_stream_focus(agri_w, 110.0)
	var pan_switch_ms: float = float(Time.get_ticks_usec() - t_pan0) / 1000.0
	assert_true(wb.active_continents.has("agri"), "카메라 이동 후 농업·관광 대륙 활성화")
	assert_false(wb.active_continents.has("home"), "멀어진 본토 대륙은 비활성화되어 언로드")
	assert_true(wb.terrain.is_proxy_visible("home"), "언로드된 본토는 먼 모습 지형으로 전환")
	assert_true(wb.cities.is_far_dots_visible("home"), "언로드된 본토는 도시 점으로 전환")
	assert_lt(pan_switch_ms, 500.0, "대륙 전환 즉시 호출 0.5초 미만")

	var max_pan_step_ms: float = pan_switch_ms
	for _i: int in range(80):
		if not wb.has_pending_stream():
			break
		var ts2: int = Time.get_ticks_usec()
		wb.step_stream(WorldBuilder3D.STREAM_BUDGET_US)
		max_pan_step_ms = maxf(max_pan_step_ms, float(Time.get_ticks_usec() - ts2) / 1000.0)
	assert_lt(max_pan_step_ms, 500.0, "카메라 대륙 이동 중 모든 프레임 0.5초 미만")
	assert_gt(wb.cities.loaded_city_count(), 0, "이동한 대륙의 도시 건물 생성됨")

	# 끝까지 축소하면 4대륙 모두 먼 모습(땅 덩어리 + 도시 점)으로 전환되고 자세한 청크 언로드
	wb.set_stream_focus(Vector3.ZERO, CameraRig3D.FAR_CONTINENTS)
	assert_true(wb.overview_mode, "최대 축소 시 광역 먼 모습 모드 전환")
	assert_eq(wb.terrain.detailed_chunk_count(), 0, "광역 모드에서 자세한 지형 청크 놓아줌")
	for cid: String in ["home", "resource", "industrial", "agri"]:
		assert_true(wb.terrain.is_proxy_visible(cid), "%s 먼 모습 지형 표시" % cid)
		assert_true(wb.cities.is_far_dots_visible(cid), "%s 먼 모습 도시 점 표시" % cid)

	var mem_peak: int = OS.get_static_memory_peak_usage()
	print("Asserts_B4_AFTER: rebuild_ms=%.1f infra_ms=%.1f wildlife_ms=%.1f pan_max_ms=%.1f nodes=%d nature_dirty=%d mem_delta_mb=%.2f mem_now_mb=%.2f mem_peak_mb=%.2f" % [
		rebuild_ms, infra_ms, wildlife_ms, max_pan_step_ms, nodes_after_rebuild, dirty_nature,
		float(mem_after_rebuild - mem_before) / 1048576.0,
		float(mem_after_rebuild) / 1048576.0,
		float(mem_peak) / 1048576.0
	])


func test_b4_zoom_out_four_continents_and_minimap_routes_jump() -> void:
	var eng: TycoonEngine = _make_300_engine(4202)
	var wb := WorldBuilder3D.new()
	add_child_autofree(wb)
	wb.bind_engine(eng)

	var rig := CameraRig3D.new()
	var cam := Camera3D.new()
	cam.fov = 48.0
	cam.far = 1500.0
	rig.add_child(cam)
	rig.camera = cam
	add_child_autofree(rig)
	cam.make_current()
	rig.set_world(wb)

	# 300×300 최대 축소 거리 및 원거리 클리핑 확장 확인
	var max_d: float = rig.max_distance()
	assert_gte(max_d, CameraRig3D.FAR_CONTINENTS, "300 세계 최대 축소 거리가 4대륙 한눈에 보기 거리 이상")
	rig.focus_world_pos(Vector3.ZERO, max_d)
	rig.distance = max_d
	rig.pitch = rig._lean(max_d)
	rig.yaw = 0.0
	rig.target_pos = Vector3.ZERO
	rig._sync_camera_far()
	rig._apply_camera_transform(0.016)
	assert_gte(cam.far, max_d * 2.4, "카메라 far가 먼 대륙을 자르지 않음")

	# 4대륙 중심점이 모두 카메라 앞쪽에 있고 투영 시야 안에 들어오는지 확인
	var vp: Vector2 = get_viewport().get_visible_rect().size
	if vp.x >= 100.0 and vp.y >= 100.0:
		for c: Dictionary in eng.state["continents"]:
			var cg: Vector2 = wb.continent_center_grid(c)
			var wpos: Vector3 = wb.grid_to_world(cg.x, cg.y)
			assert_false(cam.is_position_behind(wpos), "%s 대륙이 카메라 앞쪽에 위치" % c["id"])
			var sp: Vector2 = cam.unproject_position(wpos)
			assert_true(sp.x >= -20.0 and sp.x <= vp.x + 20.0 and sp.y >= -20.0 and sp.y <= vp.y + 20.0,
				"%s 대륙이 최대 축소 화면 안에 보임 (sp=%s, vp=%s)" % [c["id"], str(sp), str(vp)])

	# 작은 지도: 대륙 이름 배치·겹침 없음·클릭 시 해당 대륙으로 이동 + 바닷길/하늘길 인식
	var mini := MinimapControl.new()
	mini.size = Vector2(240.0, 240.0)
	mini.world = wb
	mini.camera = cam
	add_child_autofree(mini)
	mini.bind_engine(eng)

	# 바닷길·하늘길 표본 노선을 상태에 등록해 미니맵 그리기가 둘 다 그려 내는지 확인
	var home_g: Vector2 = wb.continent_center_grid(_continent_by_id(eng, "home"))
	var res_g: Vector2 = wb.continent_center_grid(_continent_by_id(eng, "resource"))
	var ind_g: Vector2 = wb.continent_center_grid(_continent_by_id(eng, "industrial"))
	eng.state["routes"].append({
		"id": "r_sea_test", "mode": "sea", "owner_id": "player",
		"path": [home_g, (home_g + res_g) * 0.5, res_g], "station_ids": []
	})
	eng.state["routes"].append({
		"id": "r_air_test", "mode": "air", "owner_id": "player",
		"path": [home_g, ind_g], "station_ids": []
	})
	var overlay: Dictionary = mini.route_overlay_summary()
	assert_gte((overlay["sea"] as Array).size(), 1, "작은 지도에 바닷길 경로 추출")
	assert_gte((overlay["air"] as Array).size(), 1, "작은 지도에 하늘길 항로 추출")
	mini.queue_redraw()
	await get_tree().process_frame

	var rects: Dictionary = mini.continent_label_rects()
	assert_eq(rects.size(), 4, "작은 지도에 네 대륙 이름 모두 배치")
	var ids: Array = rects.keys()
	for i: int in range(ids.size()):
		var r1: Rect2 = rects[ids[i]]
		assert_eq(mini.hit_continent(r1.get_center()), ids[i], "대륙 이름 중심 클릭 적중: %s" % ids[i])
		for j: int in range(i + 1, ids.size()):
			var r2: Rect2 = rects[ids[j]]
			assert_false(r1.intersects(r2), "대륙 이름 배지끼리 겹치지 않음: %s vs %s" % [ids[i], ids[j]])

	# 대륙 이름 클릭 시 해당 대륙으로 점프 신호 및 카메라 이동 확인
	var jumped: Array = []
	mini.continent_selected.connect(func(cid: String, gp: Vector2) -> void: jumped.append([cid, gp]))
	var res_rect: Rect2 = rects["resource"]
	mini._handle_press(res_rect.get_center())
	assert_eq(jumped.size(), 1, "대륙 이름 클릭으로 이동 신호 발생")
	assert_eq(jumped[0][0], "resource", "자원 대륙 선택 확인")
	var res_cont_rect: Rect2i = _continent_by_id(eng, "resource")["rect"]
	assert_true(res_cont_rect.has_point(Vector2i(jumped[0][1])), "이동 좌표가 자원 대륙 영역 안")
	assert_lt(rig._target_dist, 420.0, "광역 축소 상태에서 대륙 클릭 시 보기 좋은 고도로 내려앉음")


func test_b4_act3_reveal_duration_skip_and_reduced_motion() -> void:
	# 1) 2막→3막 확장 시 자동으로 열림 장면 발동 확인
	var eng_carry := TycoonEngine.new(Campaign.config_of(Campaign.find("m06")).merged({"width": 150, "height": 150}, true))
	var wb := WorldBuilder3D.new()
	add_child_autofree(wb)
	var rig := CameraRig3D.new()
	var cam := Camera3D.new()
	rig.add_child(cam)
	rig.camera = cam
	add_child_autofree(rig)
	wb.bind_engine(eng_carry)
	rig.set_world(wb)
	assert_false(rig.is_reveal_active(), "150 2막에서는 열림 장면이 켜지지 않음")

	assert_true(Continents.expand(eng_carry), "2막→3막 대륙 확장")
	assert_true(rig.is_reveal_active(), "3막 확장 시 열림 장면 자동 시작")
	assert_lt(CameraRig3D.REVEAL_DURATION, 8.0, "3막 열림 장면은 8초 미만")

	# 2) 일반 모드: 카메라 뒤로 물러나고 대륙이 차례로 드러나며 8초 안에 종료
	var d_start: float = rig.distance
	var seq_counts: Array[int] = []
	var finished: Array = [false]
	rig.continent_reveal_finished.connect(func() -> void: finished[0] = true)
	for step_i: int in range(40):
		if not rig.is_reveal_active():
			break
		rig.step_reveal(0.20)
		if step_i in [3, 10, 16, 23]:
			seq_counts.append(rig.revealed_continent_ids().size())
	assert_true(finished[0], "열림 장면이 8초 안에 스스로 끝남")
	assert_false(rig.is_reveal_active(), "종료 후 비활성 상태")
	assert_gt(rig.distance, d_start * 3.0, "카메라가 바다 너머 네 대륙이 보이도록 뒤로 물러남")
	assert_true(seq_counts.size() == 4 and seq_counts[0] < seq_counts[1] and seq_counts[1] < seq_counts[2] and seq_counts[2] < seq_counts[3],
		"네 대륙 이름이 차례로 드러남: %s" % str(seq_counts))

	# 3) 건너뛰기 단추: 즉시 종료
	rig.play_continent_reveal()
	assert_true(rig.is_reveal_active(), "열림 장면 재시작")
	rig.step_reveal(0.4)
	assert_not_null(rig._reveal_skip_btn, "건너뛰기 단추 존재")
	assert_gte(rig._reveal_skip_btn.custom_minimum_size.y, 44.0, "건너뛰기 단추 터치 높이 44pt 이상")
	rig._reveal_skip_btn.pressed.emit()
	assert_false(rig.is_reveal_active(), "건너뛰기 누르면 즉시 종료")

	# 4) 움직임 줄이기(still=true): 카메라 이동 없이 바로 전체 표시 + 4대륙 이름 즉시 표시
	(Career.d.get_or_add("options", {}) as Dictionary)["still"] = true
	rig.play_continent_reveal()
	assert_true(rig.is_reveal_active(), "움직임 줄이기 모드 시작")
	assert_eq(rig.revealed_continent_ids().size(), 4, "움직임 줄이기에서는 네 대륙 이름이 흔들림 없이 바로 뜸")
	var still_pos: Vector3 = rig.target_pos
	var still_dist: float = rig.distance
	rig.step_reveal(0.25)
	assert_eq(rig.target_pos, still_pos, "움직임 줄이기에서는 카메라 목표 위치가 움직이지 않음")
	assert_eq(rig.distance, still_dist, "움직임 줄이기에서는 카메라 거리가 움직이지 않음")
	for _k: int in range(20):
		if not rig.is_reveal_active():
			break
		rig.step_reveal(0.25)
	assert_false(rig.is_reveal_active(), "움직임 줄이기 모드도 8초 안에 종료")


func test_b4_bottlenecks_wildlife_spinner_and_station_surroundings() -> void:
	# 1) Spinner: 먼 것은 돌리지 않고 휴면, 가까우면 회전, 움직임 줄이기에서는 정지
	var root := Node3D.new()
	add_child_autofree(root)
	var xf := Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.25), Vector3.ZERO)
	Spinner.attach(root, "windmill_a", [xf])
	var sp: Spinner = null
	for c: Node in root.get_children():
		if c is Spinner:
			sp = c as Spinner
			break
	assert_not_null(sp, "풍차 회전체(Spinner) 부착")
	sp.debug_eye = Vector3(600.0, 40.0, 600.0)
	assert_eq(sp.step_spin(0.016), 0, "먼 회전체는 돌리지 않음")
	assert_true(sp.is_sleeping(), "먼 회전체는 휴면 상태로 전환")
	# 휴면 쿨다운 경과 후 가까이 이동하면 다시 회전
	sp.debug_eye = Vector3(15.0, 8.0, 15.0)
	sp.step_spin(Spinner.SLEEP_CHECK_INTERVAL + 0.05)
	assert_false(sp.is_sleeping(), "카메라가 가까워지면 깨어남")
	assert_gt(sp.last_rotated_count, 0, "가까운 회전체는 정상 회전")
	(Career.d.get_or_add("options", {}) as Dictionary)["still"] = true
	assert_eq(sp.step_spin(0.016), 0, "움직임 줄이기 설정 시 회전체 정지")
	(Career.d.get_or_add("options", {}) as Dictionary)["still"] = false

	# 2) StationView: 둘레에 길·선로가 새로 생기면 변화를 감지해 해당 역만 다시 그림
	var eng := TycoonEngine.new({"seed": 77, "width": 150, "height": 150, "preset": "balanced", "era": 2, "cash": 5000000})
	var wb := WorldBuilder3D.new()
	add_child_autofree(wb)
	wb.bind_engine(eng)
	var pairs: Array = AiSystem.rank_pairs(eng, "player", "rail")
	assert_false(pairs.is_empty(), "철도 노선 후보 존재")
	var built_res: Dictionary = eng.dispatch({"type": "BUILD_LINE", "mode": "rail", "from": pairs[0]["a"], "to": pairs[0]["b"]})
	assert_true(built_res["ok"], "시험용 철도 노선 건설")
	wb.rebuild_infra()
	assert_false(eng.state["stations"].is_empty(), "철도역 생성 확인")
	var st: Dictionary = eng.state["stations"][0]
	var sid: String = String(st["id"])
	var before_cnt: int = int(wb.stations_view.rebuild_counts.get(sid, 0))
	assert_gte(before_cnt, 1, "역 초기 생성 기록")

	# 아무것도 바꾸지 않고 refresh → 다시 짓지 않아야 함
	wb.stations_view.refresh()
	assert_eq(int(wb.stations_view.rebuild_counts.get(sid, 0)), before_cnt, "둘레 변화 없으면 역을 다시 짓지 않음")

	# 역 바로 옆 빈 칸에 도로를 놓아 둘레 상태를 바꿈 → StationView가 감지해 다시 지어야 함
	var changed_adj: bool = false
	for dy: int in range(-2, 3):
		for dx: int in range(-2, 3):
			if dx == 0 and dy == 0:
				continue
			var q := Vector2i(int(st["x"]) + dx, int(st["y"]) + dy)
			if wb.on_map(Vector2(q)):
				var t: Dictionary = eng.tile_at(q)
				if t["road_owner"] == "" and t["rail_owner"] == "" and t["station_id"] == "" and t["terrain"] != "water":
					t["road_owner"] = "player"
					changed_adj = true
					break
		if changed_adj:
			break
	assert_true(changed_adj, "역 둘레 인접 칸에 도로 변화 주입")
	wb.stations_view.refresh()
	assert_eq(int(wb.stations_view.rebuild_counts.get(sid, 0)), before_cnt + 1, "StationView가 둘레 변화를 감지해 역을 다시 그림")

	# 3) Wildlife: 1건 건설 시 전체 구역을 다시 훑지 않음
	wb.wildlife._scout()
	var scouts_before: int = wb.wildlife.sector_scout_count
	assert_gt(scouts_before, 0, "Wildlife 초기 구역 스카웃 완료")
	eng.infra_version += 1
	wb.wildlife.step_stream(5000)
	var scouts_delta: int = wb.wildlife.sector_scout_count - scouts_before
	assert_lt(scouts_delta, 4, "건설 1건에 전체 구역을 다시 훑지 않음 (delta=%d)" % scouts_delta)
	assert_lt(wb.wildlife.last_infra_check_ms, 50.0, "Wildlife 인프라 변경 점검 50ms 미만")
