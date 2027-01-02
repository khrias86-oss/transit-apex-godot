extends GutTest

# B10 검증: 교행선(비용 35%·수송량 1.6배·견적 3종 비교), 회사 로고(12종·경쟁사·차량 5종·역 간판·근접 전용),
# 승강장 줄 서기·승하차(근접 전용·한 화면 최대 40명), 화물 지게차·크레인 하역.


func _flat_rail_world(cash: int = 90000000) -> TycoonEngine:
	var eng: TycoonEngine = WorldFixture.flat_world([Vector2i(3, 12), Vector2i(25, 12)], [], 3, 0, cash)
	for t: Dictionary in eng.state["towns"]:
		t["population"] = 25000
	eng.state["weather_until"] = 1 << 40
	return eng


func test_01_passing_loop_quote_cost_and_capacity_tiers() -> void:
	var eng: TycoonEngine = _flat_rail_world()
	var base: Dictionary = {"mode": "rail", "from": Vector2i(3, 12), "to": Vector2i(25, 12), "count": 3, "cars": 3}
	var q_single: Dictionary = LinePlanner.quote(eng, "player", base.merged({"double": false, "loops": 0}))
	var q_pass: Dictionary = LinePlanner.quote(eng, "player", base.merged({"double": false, "loops": -1}))
	var q_double: Dictionary = LinePlanner.quote(eng, "player", base.merged({"double": true, "loops": 0}))
	assert_true(bool(q_single["valid"]), str(q_single))
	assert_true(bool(q_pass["valid"]), str(q_pass))
	assert_true(bool(q_double["valid"]), str(q_double))

	assert_eq(String(q_single["track_tier"]), "single")
	assert_eq(String(q_pass["track_tier"]), "passing")
	assert_eq(String(q_double["track_tier"]), "double")
	assert_gt(int(q_pass["loops"]), 0, "교행선은 중간 비켜가기 구간을 놓는다")

	# 교행선 추가 비용은 복선 추가 비용의 약 35%
	var double_extra: int = int(q_double["total_cost"]) - int(q_single["total_cost"])
	var pass_extra: int = int(q_pass["total_cost"]) - int(q_single["total_cost"])
	assert_gt(double_extra, 0)
	var cost_ratio: float = float(pass_extra) / float(double_extra)
	assert_between(cost_ratio, 0.33, 0.37, "교행선 추가 비용은 복선의 약 35%%여야 한다 (실제 %.3f)" % cost_ratio)

	# 견적 비교 표(tiers)에 단선·교행선·복선 셋이 모두 담기고 교행선 수송량은 단선의 약 1.6배
	var tiers: Dictionary = q_pass["tiers"]
	assert_true(tiers.has("single") and tiers.has("passing") and tiers.has("double"))
	assert_true(bool(tiers["passing"]["available"]))
	assert_between(float(tiers["passing"]["cap_ratio"]), 1.55, 1.65, "교행선 수송량 배수는 약 1.6배")
	assert_gt(int(tiers["passing"]["capacity"]), int(tiers["single"]["capacity"]))
	assert_gt(int(tiers["double"]["capacity"]), int(tiers["passing"]["capacity"]))

	# 미리보기(loops=-1)와 실제 건설(loops=q_pass["loops"])의 비용·교행지가 정확히 일치해야 한다
	var build_cmd: Dictionary = base.merged({"type": "BUILD_LINE", "double": false, "loops": int(q_pass["loops"]), "spec_id": q_pass["spec_id"]})
	var q_confirm: Dictionary = LinePlanner.quote(eng, "player", build_cmd)
	assert_eq(int(q_confirm["total_cost"]), int(q_pass["total_cost"]), "미리보기와 확정 견적 비용 일치")
	var cash_before: int = int(eng.get_player()["cash"])
	var res: Dictionary = eng.dispatch(build_cmd)
	assert_true(bool(res["ok"]), str(res))
	assert_eq(cash_before - int(eng.get_player()["cash"]), int(q_pass["total_cost"]), "실제 차감 현금이 견적과 같다")

	# 실제 선로 중간에 복선(rail_level==2) 교행 구간이 놓였는지 확인
	var loop_tile_n: int = 0
	for p: Vector2 in eng.state["routes"][0]["path"]:
		var t: Dictionary = eng.tile_at(Vector2i(p))
		if t["station_id"] == "" and int(t["rail_level"]) == 2:
			loop_tile_n += 1
	assert_gt(loop_tile_n, 0, "단선 중간에 교행 구간이 놓였다")


func test_02_passing_loop_real_simulation_beats_single_track() -> void:
	var results: Array = []
	for loops_arg: int in [0, -1]:
		var eng: TycoonEngine = _flat_rail_world()
		var q: Dictionary = LinePlanner.quote(eng, "player", {
			"mode": "rail", "from": Vector2i(3, 12), "to": Vector2i(25, 12),
			"count": 3, "cars": 3, "double": false, "loops": loops_arg
		})
		assert_true(bool(q["valid"]))
		var res: Dictionary = eng.dispatch({
			"type": "BUILD_LINE", "mode": "rail", "from": Vector2i(3, 12), "to": Vector2i(25, 12),
			"count": 3, "cars": 3, "double": false, "loops": int(q["loops"]), "spec_id": q["spec_id"]
		})
		assert_true(bool(res["ok"]), str(res))
		WorldFixture.run(eng, 4500)
		results.append(int(eng.get_player()["lifetime_delivered"]))
	gut.p("B10 모의 수송량: 단선 %d · 교행선 %d" % results)
	assert_gt(results[1], results[0], "실제 시뮬레이션에서도 교행선이 단선보다 더 많이 나른다")


func test_03_plan_bar_shows_three_track_tiers_side_by_side() -> void:
	var hud := HudController.new()
	add_child_autofree(hud)
	var eng: TycoonEngine = _flat_rail_world()
	hud.bind_engine(eng)
	var q: Dictionary = LinePlanner.quote(eng, "player", {
		"mode": "rail", "from": Vector2i(3, 12), "to": Vector2i(25, 12),
		"count": 2, "cars": 3, "double": false, "loops": -1
	})
	PlanBar.show_line_quote(hud, q, "A → B")
	await wait_process_frames(1)
	var b_single: Button = hud._plan_body.find_child("Tier_single", true, false)
	var b_pass: Button = hud._plan_body.find_child("Tier_passing", true, false)
	var b_double: Button = hud._plan_body.find_child("Tier_double", true, false)
	assert_not_null(b_single, "견적에 단선 단추가 있다")
	assert_not_null(b_pass, "견적에 교행선 단추가 있다")
	assert_not_null(b_double, "견적에 복선 단추가 있다")
	assert_eq(b_single.get_parent(), b_pass.get_parent(), "셋이 같은 가로 줄에 나란히 놓인다")
	assert_eq(b_pass.get_parent(), b_double.get_parent(), "셋이 같은 가로 줄에 나란히 놓인다")
	assert_gte(b_pass.custom_minimum_size.y, 44.0, "터치 대상 44pt 이상")
	assert_eq(String(b_pass.theme_type_variation), "TabOn", "교행선 선택 상태 강조")

	b_double.pressed.emit()
	assert_true(bool(hud.plan_opts["double"]), "복선 누르면 double=true")
	assert_eq(int(hud.plan_opts["loops"]), 0, "복선 누르면 loops=0")
	b_single.pressed.emit()
	assert_false(bool(hud.plan_opts["double"]), "단선 누르면 double=false")
	assert_eq(int(hud.plan_opts["loops"]), 0, "단선 누르면 loops=0")
	b_pass.pressed.emit()
	assert_false(bool(hud.plan_opts["double"]), "교행선 누르면 double=false")
	assert_eq(int(hud.plan_opts["loops"]), -1, "교행선 누르면 loops=-1")


func test_04_logo_models_12_fictional_shapes_and_distinct_rivals() -> void:
	assert_eq(LogoModels.SHAPES.size(), 12, "로고 도형 12종")
	assert_gte(LogoModels.COLORS.size(), 12, "로고 색 12종 이상")
	var lib_names: Array = ModelLib.names()
	for s: String in LogoModels.SHAPES:
		var mid: String = LogoModels.model_id(s)
		assert_true(lib_names.has(mid), "ModelLib에 로고 모형 등록: %s" % mid)
		for lod: int in [0, 1, 2]:
			var m: Mesh = ModelLib.mesh(mid, lod)
			assert_not_null(m)
			assert_gt(m.get_surface_count(), 0, "%s lod%d 표면 존재" % [mid, lod])

	var eng := TycoonEngine.new({"seed": 2027, "width": 28, "height": 28, "start_era": 1, "ai_count": 3})
	var seen: Dictionary = {}
	for c: Dictionary in eng.state["companies"]:
		var sh: String = LogoModels.shape_of(c)
		assert_true(LogoModels.SHAPES.has(sh))
		assert_false(seen.has(sh), "플레이어와 경쟁사마다 서로 다른 로고 (%s 중복)" % sh)
		seen[sh] = true
	assert_eq(seen.size(), 4, "회사 4곳 모두 고유 로고")

	# 로고·색 변경 후 저장·불러오기 유지 및 구 저장 기본값 복원
	var new_col: Color = LogoModels.COLORS[5]
	assert_true(LogoModels.set_company_brand(eng, "player", "orbit_ring", new_col))
	assert_eq(LogoModels.shape_of(eng.get_player()), "orbit_ring")
	assert_true(LogoModels.color_of(eng.get_player()).is_equal_approx(new_col))

	var save_path: String = "user://test_b10_logo.save"
	assert_true(bool(eng.save_to_file(save_path)["ok"]))
	var eng2 := TycoonEngine.new({"seed": 1, "width": 28, "height": 28})
	assert_true(bool(eng2.load_from_file(save_path)["ok"]))
	assert_eq(LogoModels.shape_of(eng2.get_player()), "orbit_ring", "저장 후 로고 유지")
	assert_true(LogoModels.color_of(eng2.get_player()).is_equal_approx(new_col), "저장 후 회사 색 유지")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path + ".bak"))

	# 옛 저장처럼 logo 키가 없는 회사도 기본 도형으로 안전하게 읽힌다
	assert_eq(LogoModels.shape_of({"id": "player", "is_human": true}), String(LogoModels.SHAPES[0]))


func test_05_company_panel_brand_picker_changes_logo_and_color() -> void:
	var hud := HudController.new()
	add_child_autofree(hud)
	var eng := TycoonEngine.new({"seed": 55, "width": 28, "height": 28, "start_era": 1, "ai_count": 2})
	hud.bind_engine(eng)
	hud.toggle_panel("company")
	hud.pick_page("co_page", "brand")
	await wait_process_frames(2)

	var shape_btn_count: int = 0
	for s: String in LogoModels.SHAPES:
		var b: Button = hud._panel_body.find_child("Logo_" + s, true, false)
		if b != null:
			shape_btn_count += 1
			assert_gte(b.custom_minimum_size.y, 44.0, "로고 단추 높이 44pt 이상")
	assert_eq(shape_btn_count, 12, "회사 창에 로고 도형 12개 단추가 모두 있다")

	var pick_shape: Button = hud._panel_body.find_child("Logo_hex_hub", true, false)
	var pick_col: Button = hud._panel_body.find_child("BrandColor_3", true, false)
	assert_not_null(pick_shape)
	assert_not_null(pick_col)
	pick_shape.pressed.emit()
	await wait_process_frames(1)
	assert_eq(LogoModels.shape_of(eng.get_player()), "hex_hub", "도형 선택 즉시 반영")
	pick_col = hud._panel_body.find_child("BrandColor_3", true, false)
	pick_col.pressed.emit()
	await wait_process_frames(1)
	assert_true(LogoModels.color_of(eng.get_player()).is_equal_approx(LogoModels.COLORS[3]), "색 선택 즉시 반영")


func test_06_vehicle_logos_all_five_modes_and_close_up_only() -> void:
	var eng := TycoonEngine.new({"seed": 9, "width": 28, "height": 28, "start_era": 3, "ai_count": 1})
	LogoModels.set_company_brand(eng, "player", "shield_stripe", LogoModels.COLORS[2])
	var cases: Array = [
		["rail", "diesel_loco"],
		["road", "bus_1975"],
		["road", "truck_75_low"],
		["sea", "ship_1975_container"],
		["air", "plane_1975_narrow"]
	]
	for c: Array in cases:
		var emitted: Array = []
		var collector := func(id: String, xf: Transform3D, col: Color, _seed: float, _far: float, _seen: float) -> void:
			emitted.append([id, xf, col])
		var v: Dictionary = {"id": "v_1", "owner_id": "player"}
		var n_near: int = VehicleDetails.draw_vehicle_logo(eng, v, c[0], c[1], 0, 1, Transform3D.IDENTITY, 20.0, 1.0, collector)
		assert_eq(n_near, 2, "%s/%s 근접 시 좌·우 옆면 로고 2개 생성" % [c[0], c[1]])
		assert_eq(emitted.size(), 2)
		assert_eq(String(emitted[0][0]), "logo_shield_stripe")
		# 좌·우 반대쪽 X에 놓이는지 확인
		assert_gt((emitted[0][1] as Transform3D).origin.x, 0.5)
		assert_lt((emitted[1][1] as Transform3D).origin.x, -0.5)

		emitted.clear()
		var n_far: int = VehicleDetails.draw_vehicle_logo(eng, v, c[0], c[1], 0, 1, Transform3D.IDENTITY, LogoModels.CLOSE_DIST + 10.0, 1.0, collector)
		assert_eq(n_far, 0, "%s/%s 원거리에서는 로고를 그리지 않는다" % [c[0], c[1]])
		assert_eq(emitted.size(), 0)


func test_07_station_logos_attach_and_update_on_brand_change() -> void:
	var main: Node = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	main.use_autosave = false
	add_child_autofree(main)
	await wait_process_frames(2)
	var eng: TycoonEngine = main.engine
	eng.new_game({"seed": 31, "width": 28, "height": 28, "start_era": 2, "ai_count": 1})
	eng.get_player()["cash"] = 90000000
	eng.get_company("ai_1")["cash"] = 90000000
	for t: Dictionary in eng.state["tiles"]:
		t.merge({"terrain": "grass", "elevation": 1, "town_id": "", "industry_id": "", "station_id": "", "road_owner": "", "rail_owner": "", "rail_level": 0}, true)
	var r1: Dictionary = eng.dispatch({"type": "BUILD_STATION", "kind": "rail", "x": 6, "y": 6})
	var r2: Dictionary = eng.dispatch({"type": "BUILD_STATION", "kind": "rail", "x": 16, "y": 6}, "ai_1")
	assert_true(bool(r1["ok"]) and bool(r2["ok"]))
	var sv: StationView = main.world_builder.stations_view
	sv.refresh()
	var p_info: Dictionary = sv.station_logo_info(r1["station_id"])
	var ai_info: Dictionary = sv.station_logo_info(r2["station_id"])
	assert_gt(int(p_info.get("count", 0)), 0, "플레이어 역 간판에 로고가 붙는다")
	assert_gt(int(ai_info.get("count", 0)), 0, "경쟁사 역 간판에 로고가 붙는다")
	assert_ne(String(p_info["shape"]), String(ai_info["shape"]), "플레이어와 경쟁사 역 로고가 서로 다르다")

	LogoModels.set_company_brand(eng, "player", "sun_crest", LogoModels.COLORS[6])
	sv.refresh()
	var p_info2: Dictionary = sv.station_logo_info(r1["station_id"])
	assert_eq(String(p_info2["shape"]), "sun_crest", "로고 변경 후 역 간판 로고도 갱신된다")


func test_08_station_people_close_up_only_boarding_and_cap_40() -> void:
	var main: Node = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	main.use_autosave = false
	add_child_autofree(main)
	await wait_process_frames(2)
	var eng: TycoonEngine = main.engine
	eng.new_game({"seed": 41, "width": 28, "height": 28, "start_era": 3, "ai_count": 0})
	eng.get_player()["cash"] = 90000000
	for t: Dictionary in eng.state["tiles"]:
		t.merge({"terrain": "grass", "elevation": 1, "town_id": "", "industry_id": "", "station_id": "", "road_owner": "", "rail_owner": "", "rail_level": 0}, true)
	# 가까운 세 역을 지어 대기 승객을 가득 채워도 한 화면 상한 40명을 넘지 않아야 한다
	var sids: Array = []
	for pos: Vector2i in [Vector2i(10, 10), Vector2i(13, 10), Vector2i(16, 10)]:
		var res: Dictionary = eng.dispatch({"type": "BUILD_STATION", "kind": "rail", "x": pos.x, "y": pos.y})
		assert_true(bool(res["ok"]), str(res))
		sids.append(res["station_id"])
		eng._find_station(res["station_id"])["waiting"]["passengers"] = 300.0
	var sv: StationView = main.world_builder.stations_view
	sv.refresh()

	# 원거리에서는 사람이 전혀 보이지 않는다
	sv.debug_eye = Vector3(500.0, 200.0, 500.0)
	sv.update_people(1.0)
	assert_eq(sv.last_visible_people, 0, "멀리서 볼 때는 승강장 사람을 그리지 않는다")

	# 가까이서 세 역을 한꺼번에 볼 때: 사람은 보이되 전체 합계가 40명 이하
	var center_pos: Vector3 = main.world_builder.tile_center(13, 10)
	sv.debug_eye = center_pos + Vector3(0.0, 12.0, 12.0)
	sv.update_people(1.0)
	assert_gt(sv.last_visible_people, 0, "가까이서 볼 때 승강장 사람이 보인다")
	assert_lte(sv.last_visible_people, StationView.MAX_SCREEN_PEOPLE, "한 화면 승강장 사람은 40명 이하")

	# 승객 열차가 정차(loading) 중일 때 타고 내리는 움직임이 활성화된다
	eng.state["routes"].append({
		"id": "rt_test", "owner_id": "player", "mode": "rail",
		"station_ids": [sids[0], sids[2]], "stops": [0, 1], "path": [Vector2(10, 10), Vector2(16, 10)], "status": "ok"
	})
	eng.state["vehicles"].append({
		"id": "v_pax", "owner_id": "player", "route_id": "rt_test", "spec_id": "rail_elec_3",
		"state": "loading", "path_index": 0, "timer": 30, "dwell_total": 80, "dwell_unload": 20, "loads": []
	})
	eng.mark_index_dirty()
	sv.update_people(0.2)
	assert_gt(sv.last_boarding_people, 0, "정차 중인 여객 열차에 타고 내리는 사람이 움직인다")


func test_09_freight_forklift_and_crane_work_close_up_only() -> void:
	var eng: TycoonEngine = _flat_rail_world()
	var emitted: Array = []
	var collector := func(id: String, _xf: Transform3D, _col: Color, _seed: float, _far: float, _seen: float) -> void:
		emitted.append(id)

	var rail_route: Dictionary = {"id": "rt_f", "mode": "rail", "stops": [0], "station_ids": []}
	var rail_v: Dictionary = {"id": "vf_1", "spec_id": "rail_diesel_2", "state": "loading", "path_index": 0, "loads": [{"cargo": "containers", "qty": 40}]}
	var n_rail: int = VehicleDetails.draw_freight_work(null, eng, rail_v, rail_route, {"unloading": false, "piles": []}, Vector3.ZERO, Vector3.FORWARD, 0.5, Color.WHITE, 18.0, collector)
	assert_gte(n_rail, 2, "화물 열차 근접 정차 시 지게차와 크레인 둘 다 작동한다")
	assert_true(emitted.has("forklift_a"), "지게차 모형 출력")
	assert_true(emitted.has("gantry_small_a"), "소형 문형 크레인 모형 출력")

	emitted.clear()
	var road_route: Dictionary = {"id": "rt_t", "mode": "road", "stops": [0], "station_ids": []}
	var truck_v: Dictionary = {"id": "vt_1", "spec_id": "road_semi_2", "state": "loading", "path_index": 0, "loads": [{"cargo": "goods", "qty": 12}]}
	var n_truck: int = VehicleDetails.draw_freight_work(null, eng, truck_v, road_route, {"unloading": true, "piles": []}, Vector3.ZERO, Vector3.FORWARD, 0.7, Color.WHITE, 18.0, collector)
	assert_eq(n_truck, 1, "트럭 근접 하역 시 지게차 작동")
	assert_true(emitted.has("forklift_a"))

	# 원거리나 주행 중에는 그리지 않는다
	emitted.clear()
	assert_eq(VehicleDetails.draw_freight_work(null, eng, rail_v, rail_route, {}, Vector3.ZERO, Vector3.FORWARD, 0.5, Color.WHITE, LogoModels.CLOSE_DIST + 10.0, collector), 0)
	rail_v["state"] = "moving"
	assert_eq(VehicleDetails.draw_freight_work(null, eng, rail_v, rail_route, {}, Vector3.ZERO, Vector3.FORWARD, 0.5, Color.WHITE, 18.0, collector), 0)


func test_10_translations_korean_and_english_present() -> void:
	var txt: String = FileAccess.get_file_as_string("res://assets/i18n/ui.csv")
	var required: Array = [
		"UI_TRACK_SINGLE", "UI_TRACK_PASSING", "UI_TRACK_DOUBLE", "UI_TRACK_TOO_SHORT",
		"UI_C_BRAND", "UI_BRAND_HEAD", "UI_BRAND_HINT", "UI_BRAND_SHAPES", "UI_BRAND_COLORS"
	]
	for s: String in LogoModels.SHAPES:
		required.append(LogoModels.label_key(s))
	var rows: Dictionary = {}
	for line: String in txt.split("\n"):
		var parts: PackedStringArray = line.strip_edges().split(",")
		if parts.size() >= 3:
			rows[parts[0]] = [parts[1], parts[2]]
	for key: String in required:
		assert_true(rows.has(key), "번역 키 존재: %s" % key)
		if rows.has(key):
			assert_false(String(rows[key][0]).is_empty(), "한국어 문구 존재: %s" % key)
			assert_false(String(rows[key][1]).is_empty(), "영어 문구 존재: %s" % key)
