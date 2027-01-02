extends GutTest

# B3 대륙 확장 시험:
# 1) 2막→3막 이어 가기 확장(좌표·노선·차량·돈 보존, 24개월 운행, 1회만 확장, 2초 이내)
# 2) 300×300 저장/불러오기 동일성 및 3MB 이하 용량
# 3) 대륙 간 바다 너비 > 14칸, 대륙별 성격·무역 분리, 항구 2곳·평지 공항 1곳 이상 보장
# 4) 육상·다리·터널 대륙 간 막힘 + 오류 문구, 바다·하늘길로 4대륙 모두 연결
# 5) 1~2막·달·화성·자유 경영 기본은 150 유지, 자유 경영 '네 대륙'은 300 생성
# 6) 달 계산 시간이 150 지도의 2.5배 아래

const SAVE_ACT2: String = "user://b3_act2_test.save"
const SAVE_300: String = "user://b3_300_test.save"


func after_each() -> void:
	for base: String in [SAVE_ACT2, SAVE_300]:
		for suffix: String in ["", ".bak", ".tmp"]:
			if FileAccess.file_exists(base + suffix):
				DirAccess.remove_absolute(base + suffix)


func _run_ticks(eng: TycoonEngine, ticks: int) -> void:
	for _i: int in range(ticks):
		eng.step_tick()


func _build_sample_lines(eng: TycoonEngine, count: int = 2) -> int:
	var built: int = 0
	var pairs: Array = AiSystem.rank_pairs(eng, "player", "rail")
	for pair: Dictionary in pairs:
		if built >= count:
			break
		var res: Dictionary = eng.dispatch({"type": "BUILD_LINE", "mode": "rail", "from": pair["a"], "to": pair["b"]})
		if res["ok"]:
			built += 1
	return built


func _continent_by_id(eng: TycoonEngine, cid: String) -> Dictionary:
	for c: Dictionary in eng.state.get("continents", []):
		if String(c["id"]) == cid:
			return c
	return {}


func _first_land_in(eng: TycoonEngine, cid: String) -> Vector2i:
	var c: Dictionary = _continent_by_id(eng, cid)
	var r: Rect2i = c["rect"]
	for town: Dictionary in eng.state["towns"]:
		var p := Vector2i(int(town["x"]), int(town["y"]))
		if r.has_point(p):
			return p
	for y: int in range(r.position.y + 20, r.end.y - 20):
		for x: int in range(r.position.x + 20, r.end.x - 20):
			var p := Vector2i(x, y)
			if eng.tile_at(p)["terrain"] in ["grass", "coast"]:
				return p
	return Vector2i(-1, -1)


func test_act2_carry_expands_once_preserves_state_and_runs_24_months() -> void:
	# 2막 임무(m06, 150×150)를 진행하고 저장한 뒤 불러와 3막(m09)으로 이어 간다
	var eng := TycoonEngine.new(Campaign.config_of(Campaign.find("m06")).merged({"width": 150, "height": 150}, true))
	assert_eq(int(eng.state["width"]), 150)
	assert_eq(int(eng.state["height"]), 150)
	assert_false(Continents.is_expanded(eng.state))
	var built: int = _build_sample_lines(eng, 2)
	assert_gte(built, 1, "2막 본토에 플레이어 철도 노선을 개설한다")
	_run_ticks(eng, 320)
	assert_true(eng.save_to_file(SAVE_ACT2)["ok"], "2막 상태 저장")

	var loaded := TycoonEngine.new({"seed": 1})
	assert_true(loaded.load_from_file(SAVE_ACT2)["ok"], "2막 저장 불러오기")

	# 확장 전 본토 좌표·노선·차량·현금 스냅샷
	var town_pos: Dictionary = {}
	for t: Dictionary in loaded.state["towns"]:
		town_pos[t["id"]] = Vector2i(int(t["x"]), int(t["y"]))
	var st_pos: Dictionary = {}
	for s: Dictionary in loaded.state["stations"]:
		st_pos[s["id"]] = Vector2i(int(s["x"]), int(s["y"]))
	var player_routes_before: Dictionary = {}
	for r: Dictionary in loaded.state["routes"]:
		if r["owner_id"] == "player":
			player_routes_before[r["id"]] = (r["path"] as Array).duplicate()
	var player_vehicles_before: int = (loaded.state["vehicles"] as Array).filter(func(v: Dictionary) -> bool: return v["owner_id"] == "player").size()
	var cash_before: int = int(loaded.get_player()["cash"])
	var delivered_before: int = int(loaded.get_player()["lifetime_delivered"])

	# 2막 완료 후 3막(m09) 이어 가기 -> 확장 시간 < 2초
	loaded.state["mission"]["medal"] = "gold"
	var m09: Dictionary = Campaign.find("m09")
	var t0: int = Time.get_ticks_msec()
	var carried: Dictionary = loaded.dispatch({"type": "NEXT_MISSION", "mission": "m09"})
	var expand_ms: int = Time.get_ticks_msec() - t0
	gut.p("B3 2막→3막 확장(m09) 소요 시간: %d ms" % expand_ms)
	assert_true(carried["ok"], "m06→m09 이어 가기 성공: %s" % String(carried.get("message", "")))
	assert_lt(expand_ms, 2000, "넓히기는 2초 아래여야 한다 (%d ms)" % expand_ms)

	assert_eq(int(loaded.state["width"]), 300)
	assert_eq(int(loaded.state["height"]), 300)
	assert_eq((loaded.state["tiles"] as Array).size(), 90000)
	assert_eq((loaded.state["continents"] as Array).size(), 4)
	for c: Dictionary in loaded.state["continents"]:
		for k: String in ["id", "name", "rect", "kind", "opened"]:
			assert_true(c.has(k), "대륙 항목에 %s가 있어야 한다" % k)
		assert_true(bool(c["opened"]))

	# 본토 도시·역·노선·차량·돈이 좌표 변경 없이 그대로 유지된다
	for t: Dictionary in loaded.state["towns"]:
		if town_pos.has(t["id"]):
			assert_eq(Vector2i(int(t["x"]), int(t["y"])), town_pos[t["id"]], "기존 도시 좌표 불변")
			for l: int in t.get("lots", []):
				assert_eq(String(loaded.state["tiles"][l].get("lot_town", "")), String(t["id"]), "도시 lot 인덱스 재매핑 일치")
			for rd: int in t.get("roads", []):
				assert_eq(String(loaded.state["tiles"][rd].get("lot_town", "")), String(t["id"]), "도시 road 인덱스 재매핑 일치")
	for s: Dictionary in loaded.state["stations"]:
		if st_pos.has(s["id"]):
			assert_eq(Vector2i(int(s["x"]), int(s["y"])), st_pos[s["id"]], "기존 역 좌표 불변")
	var player_routes_after: int = 0
	for r: Dictionary in loaded.state["routes"]:
		if player_routes_before.has(r["id"]):
			player_routes_after += 1
			assert_eq(r["path"], player_routes_before[r["id"]], "기존 노선 경로 불변")
			if r.has("tile_ids"):
				var ids: PackedInt32Array = r["tile_ids"]
				for i: int in range(ids.size()):
					var p: Vector2 = r["path"][i]
					assert_eq(ids[i], int(p.y) * 300 + int(p.x), "노선 tile_ids 재매핑 일치")
	assert_eq(player_routes_after, player_routes_before.size(), "기존 플레이어 노선 수 유지")
	var player_vehicles_after: int = (loaded.state["vehicles"] as Array).filter(func(v: Dictionary) -> bool: return v["owner_id"] == "player").size()
	assert_eq(player_vehicles_after, player_vehicles_before, "기존 플레이어 차량 수 유지")
	assert_eq(int(loaded.get_player()["cash"]), cash_before + int(float(m09["cash"]) * 0.3), "현금 + 3막 투자금 보탬 유지")

	# 3막에서 다시 다음 3막(m10)으로 이어 가도 두 번 넓히지 않는다
	loaded.state["mission"]["medal"] = "gold"
	var again: Dictionary = loaded.dispatch({"type": "NEXT_MISSION", "mission": "m10"})
	assert_true(again["ok"], "m09→m10 이어 가기 성공")
	assert_eq(int(loaded.state["width"]), 300, "한 번만 넓힌다")
	assert_eq((loaded.state["continents"] as Array).size(), 4)

	# 확장 후 24개월(7,200틱) 정상 운행
	var start_m: int = Ext.month_no(loaded)
	_run_ticks(loaded, 24 * TycoonEngine.TICKS_PER_DAY * TycoonEngine.DAYS_PER_MONTH)
	assert_eq(Ext.month_no(loaded) - start_m, 24, "24개월이 정상 경과한다")
	assert_true((loaded.state["game_over"] as Dictionary).is_empty(), "24개월 동안 파산·오류 없음")
	assert_gt(int(loaded.get_player()["lifetime_delivered"]), delivered_before, "확장 뒤에도 기존 노선 수송이 계속된다")


func test_save_load_300_world_identical_and_under_3mb() -> void:
	var eng := TycoonEngine.new(Campaign.config_of(Campaign.find("m09")).merged({"width": 150, "height": 150}, true))
	assert_eq(int(eng.state["width"]), 300)
	_build_sample_lines(eng, 1)
	_run_ticks(eng, 350)
	assert_true(eng.save_to_file(SAVE_300)["ok"], "300×300 저장 성공")
	var f: FileAccess = FileAccess.open(SAVE_300, FileAccess.READ)
	assert_not_null(f)
	var bytes: int = f.get_length()
	f.close()
	gut.p("B3 300×300 압축 저장 크기: %.1f KB (%d bytes)" % [float(bytes) / 1024.0, bytes])
	assert_lt(bytes, 3 * 1024 * 1024, "저장 파일은 압축 후 3MB 아래여야 한다")

	var back := TycoonEngine.new({"seed": 1})
	assert_true(back.load_from_file(SAVE_300)["ok"], "300×300 불러오기 성공")
	assert_eq(back.state_hash(), eng.state_hash(), "저장 후 불러온 직후 상태가 완전히 같다")
	_run_ticks(eng, 300)
	_run_ticks(back, 300)
	assert_eq(back.state_hash(), eng.state_hash(), "불러온 뒤 1개월 더 돌려도 결정적으로 같다")


func test_sea_gaps_distinct_continents_and_port_airport_sites() -> void:
	var eng := TycoonEngine.new(Campaign.config_of(Campaign.find("m09")).merged({"width": 150, "height": 150, "ai_count": 0}, true))
	assert_eq(int(eng.state["width"]), 300)
	assert_eq((eng.state["continents"] as Array).size(), 4)

	# 1) 대륙 사이 바다 너비가 14칸을 넘는지 확인(x=150..167, y=150..167 전체가 순수 바다)
	for y: int in range(300):
		for x: int in range(150, 150 + Continents.SEA_GAP_MIN):
			assert_eq(String(eng.tile_at(Vector2i(x, y))["terrain"]), "water", "세로 해협 (%d,%d)은 바다여야 한다" % [x, y])
	for x: int in range(300):
		for y: int in range(150, 150 + Continents.SEA_GAP_MIN):
			assert_eq(String(eng.tile_at(Vector2i(x, y))["terrain"]), "water", "가로 해협 (%d,%d)은 바다여야 한다" % [x, y])
	assert_gt(Continents.SEA_GAP_MIN, 14)

	# 2) 새 대륙 3곳의 성격 구분과 원료·공장 분리 검증
	var pops: Dictionary = {"resource": 0, "industrial": 0, "agri": 0}
	var town_cnt: Dictionary = {"resource": 0, "industrial": 0, "agri": 0}
	for t: Dictionary in eng.state["towns"]:
		var cid: String = Continents.continent_of(eng.state, Vector2i(int(t["x"]), int(t["y"])))
		if pops.has(cid):
			pops[cid] = int(pops[cid]) + int(t["population"])
			town_cnt[cid] = int(town_cnt[cid]) + 1
	assert_gt(int(town_cnt["resource"]), 0, "자원 대륙에 도시가 있다")
	assert_gt(int(town_cnt["industrial"]), 0, "공업 대륙에 도시가 있다")
	assert_gt(int(town_cnt["agri"]), 0, "농업·관광 대륙에 도시가 있다")
	assert_lt(int(pops["resource"]), int(pops["industrial"]), "자원 대륙은 공업 대륙보다 사람이 적다")

	var res_raw: int = 0
	var res_factory: int = 0
	var ind_raw: int = 0
	var ind_factory: int = 0
	var agri_count: int = 0
	for ind: Dictionary in eng.state["industries"]:
		var cid: String = Continents.continent_of(eng.state, Vector2i(int(ind["x"]), int(ind["y"])))
		var kind: String = String(ind["kind"])
		match cid:
			"resource":
				if Continents.RAW_KINDS.has(kind):
					res_raw += 1
				if Continents.FACTORY_KINDS.has(kind):
					res_factory += 1
			"industrial":
				if Continents.RAW_KINDS.has(kind):
					ind_raw += 1
				if Continents.FACTORY_KINDS.has(kind):
					ind_factory += 1
			"agri":
				if Continents.AGRI_KINDS.has(kind):
					agri_count += 1
	assert_gte(res_raw, 4, "자원 대륙에는 원유·광석 등 원료 산업이 많다")
	assert_eq(res_factory, 0, "자원 대륙에는 가공 공장이 없어 수출이 필요하다")
	assert_gte(ind_factory, 4, "공업 대륙에는 제철소·정유소 등 공장이 많다")
	assert_eq(ind_raw, 0, "공업 대륙에는 원료 광산·유정이 없어 수입이 필요하다")
	assert_gte(agri_count, 4, "농업·관광 대륙에는 농장·식품·목재 산업이 있다")

	# 3) 새 대륙마다 항구 자리 2곳 이상, 평지 공항 자리 1곳 이상 보장
	for cid: String in ["resource", "industrial", "agri"]:
		var c: Dictionary = _continent_by_id(eng, cid)
		var ports: Array = c.get("port_sites", [])
		var airs: Array = c.get("airport_sites", [])
		assert_gte(ports.size(), 2, "%s 대륙에 항구 자리 2곳 이상" % cid)
		assert_gte(airs.size(), 1, "%s 대륙에 평지 공항 자리 1곳 이상" % cid)
		for p: Vector2i in ports:
			assert_eq(BuildSystem.station_error(eng, "player", "port", p), "", "%s 항구 자리 %s 건설 가능" % [cid, str(p)])
		for a: Vector2i in airs:
			var cells: Array = BuildSystem.footprint(eng, "airport", a, 1, "h")
			assert_eq(BuildSystem.strip_error(eng, "player", "airport", cells), "", "%s 공항 평지 %s 건설 가능" % [cid, str(a)])


func test_land_blocked_and_sea_air_connect_all_continents() -> void:
	var eng := TycoonEngine.new(Campaign.config_of(Campaign.find("m09")).merged({"width": 150, "height": 150, "ai_count": 0}, true))
	eng.get_player()["cash"] = 20000000
	var p_home: Vector2i = _first_land_in(eng, "home")
	var p_res: Vector2i = _first_land_in(eng, "resource")
	var p_ind: Vector2i = _first_land_in(eng, "industrial")
	assert_ne(p_home, Vector2i(-1, -1))
	assert_ne(p_res, Vector2i(-1, -1))

	# 1) 육상 노선(철도·도로)은 다른 대륙이면 거부하고 지정 문구를 돌려준다
	var prev_locale: String = TranslationServer.get_locale()
	TranslationServer.set_locale("ko")
	for mode: String in ["rail", "road"]:
		var res_line: Dictionary = eng.dispatch({"type": "BUILD_LINE", "mode": mode, "from": p_home, "to": p_res})
		assert_false(res_line["ok"], "%s 대륙 간 노선 건설 차단" % mode)
		assert_eq(String(res_line["code"]), Continents.ERR_CROSS_CONTINENT)
		assert_eq(String(res_line["message"]), "대륙 사이는 배나 비행기로 이으세요.")
		# 다리·터널(balanced/direct/manual)로도 대륙 사이를 잇지 못한다
		for strat: String in ["balanced", "direct", "manual"]:
			var res_path: Dictionary = eng.dispatch({"type": "BUILD_PATH", "mode": mode, "from": p_home, "to": p_res, "strategy": strat})
			assert_false(res_path["ok"], "%s(%s) 대륙 간 선로/다리/터널 차단" % [mode, strat])
			assert_eq(String(res_path["code"]), Continents.ERR_CROSS_CONTINENT)
		# 운행 길찾기도 대륙 간 육상 경로를 막는다
		assert_true(SmartPathfinder.find_operational_path(eng.state, mode, p_home, p_res, "player").is_empty())
	TranslationServer.set_locale("en")
	var en_msg: String = Msg.text(Continents.ERR_CROSS_CONTINENT)
	assert_ne(en_msg, Continents.ERR_CROSS_CONTINENT)
	assert_true(en_msg.to_lower().contains("ship"), "영어 안내 문구 확인: %s" % en_msg)
	TranslationServer.set_locale(prev_locale)

	# 2) 바다로 4대륙 모든 쌍(6쌍)이 이어진다
	var cont_ids: Array[String] = ["home", "resource", "industrial", "agri"]
	var ports: Dictionary = {}
	for cid: String in cont_ids:
		var c: Dictionary = _continent_by_id(eng, cid)
		var list: Array = c.get("port_sites", [])
		assert_gt(list.size(), 0, "%s 항구 자리 존재" % cid)
		ports[cid] = list[0]
	for i: int in range(cont_ids.size()):
		for j: int in range(i + 1, cont_ids.size()):
			var a: String = cont_ids[i]
			var b: String = cont_ids[j]
			var lane: Array[Vector2] = SmartPathfinder.find_operational_path(eng.state, "sea", ports[a], ports[b], "player")
			assert_gte(lane.size(), 2, "바닷길 연결: %s ↔ %s" % [a, b])

	# 실제 대륙 간 해운·항공 노선 건설도 성공한다
	var sea_line: Dictionary = eng.dispatch({"type": "BUILD_LINE", "mode": "sea", "from": ports["home"], "to": ports["resource"]})
	assert_true(sea_line["ok"], "대륙 간 해운 노선 건설 성공: %s" % String(sea_line.get("message", "")))
	var air_line: Dictionary = eng.dispatch({"type": "BUILD_LINE", "mode": "air", "from": p_home, "to": p_ind})
	assert_true(air_line["ok"], "대륙 간 항공 노선 건설 성공: %s" % String(air_line.get("message", "")))


func test_scope_rules_150_vs_300_and_freeplay_continents() -> void:
	# 1막, 2막, 달, 화성, 자유 경영 기본은 150 그대로
	for mid: String in ["m01", "m06", "m18", "m19"]:
		var m: Dictionary = Campaign.find(mid)
		assert_false(bool(Campaign.config_of(m)["continents"]), "%s는 확장 대상 아님" % mid)
		var eng := TycoonEngine.new(Campaign.config_of(m).merged({"width": 150, "height": 150, "ai_count": 0}, true))
		assert_eq(int(eng.state["width"]), 150, "%s 폭 150 유지" % mid)
		assert_false(Continents.is_expanded(eng.state), "%s continents 없음" % mid)

	var free_default := TycoonEngine.new({"seed": 42, "preset": "balanced", "width": 150, "height": 150, "ai_count": 0})
	assert_eq(int(free_default.state["width"]), 150, "자유 경영 기본은 150 유지")
	assert_false(Continents.is_expanded(free_default.state))

	# 3막·4막·5막 지구 임무는 새로 시작해도 300×300
	for mid: String in ["m09", "m13", "m20"]:
		var m: Dictionary = Campaign.find(mid)
		assert_true(bool(Campaign.config_of(m)["continents"]), "%s는 300 확장 대상" % mid)
	var eng_m13 := TycoonEngine.new(Campaign.config_of(Campaign.find("m13")).merged({"width": 150, "height": 150, "ai_count": 0}, true))
	assert_eq(int(eng_m13.state["width"]), 300, "4막 새 시작도 300×300")
	assert_eq((eng_m13.state["continents"] as Array).size(), 4)

	# 자유 경영 '네 대륙' 지도는 300×300 네 대륙으로 열린다
	var free_cont := TycoonEngine.new({"seed": 99, "preset": Continents.PRESET_ID, "start_era": 2, "width": 150, "height": 150, "ai_count": 0})
	assert_eq(int(free_cont.state["width"]), 300, "자유 경영 '네 대륙'은 300×300")
	assert_eq(int(free_cont.state["height"]), 300)
	assert_eq((free_cont.state["continents"] as Array).size(), 4)


func test_monthly_tick_budget_under_2_5x_of_150_map() -> void:
	# 같은 씨앗·같은 시대·같은 AI 수·같은 초기 노선 조건에서 150×150 대 300×300 달 계산 시간을 견준다
	var eng150 := TycoonEngine.new({"seed": 790, "preset": "balanced", "start_era": 2, "width": 150, "height": 150, "ai_count": 2})
	_build_sample_lines(eng150, 2)
	var eng300 := TycoonEngine.new({"seed": 790, "preset": Continents.PRESET_ID, "start_era": 2, "width": 150, "height": 150, "ai_count": 2})
	assert_eq(int(eng300.state["width"]), 300)
	_build_sample_lines(eng300, 2)

	var month_ticks: int = TycoonEngine.TICKS_PER_DAY * TycoonEngine.DAYS_PER_MONTH
	_run_ticks(eng150, month_ticks)  # 예열 1개월
	var t0: int = Time.get_ticks_usec()
	_run_ticks(eng150, month_ticks * 3)
	var us_150: int = maxi(1, Time.get_ticks_usec() - t0)

	_run_ticks(eng300, month_ticks)  # 예열 1개월
	var t1: int = Time.get_ticks_usec()
	_run_ticks(eng300, month_ticks * 3)
	var us_300: int = Time.get_ticks_usec() - t1

	var ratio: float = float(us_300) / float(us_150)
	gut.p("B3 달 계산(3개월): 150=%.1f ms, 300=%.1f ms, 배율=%.2fx" % [float(us_150) / 1000.0, float(us_300) / 1000.0, ratio])
	assert_lt(ratio, 2.5, "300 지도의 달 계산은 150 지도의 2.5배 아래여야 한다 (%.2fx)" % ratio)
