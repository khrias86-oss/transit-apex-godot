extends GutTest

# N4: 중반 이후 압박 장치(세기, 경쟁사 정면 대결, 화물 포화, 차량 관리비) 검증

const TEST_SAVE: String = "user://test_n4_pressure.save"


func after_each() -> void:
	for p: String in [TEST_SAVE, TEST_SAVE + ".bak"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)


func _flat_world(cfg: Dictionary = {}) -> TycoonEngine:
	var base: Dictionary = {"seed": 404, "width": 28, "height": 28, "start_era": 2, "ai_count": 3, "ai_difficulty": "aggressive"}
	base.merge(cfg, true)
	var eng := TycoonEngine.new(base)
	for t: Dictionary in eng.state["tiles"]:
		t.merge({
			"terrain": "grass", "elevation": 1, "town_id": "", "industry_id": "",
			"station_id": "", "rail_owner": "", "rail_level": 0, "road_owner": "",
			"bridge": "", "tunnel": "", "lot": "", "lot_town": ""
		}, true)
	eng.state["towns"] = [
		{"id": "town_1", "name": "Seoul", "x": 5, "y": 14, "population": 3500, "served": 0},
		{"id": "town_2", "name": "Busan", "x": 20, "y": 14, "population": 3500, "served": 0},
		{"id": "town_3", "name": "Daegu", "x": 5, "y": 4, "population": 6500, "served": 0},
		{"id": "town_4", "name": "Incheon", "x": 20, "y": 4, "population": 6500, "served": 0}
	]
	eng.state["industries"] = [
		{"id": "ind_1", "kind": "coal_mine", "name": "Coal Mine", "x": 5, "y": 22, "level": 2, "base_rate": 16.0, "produces": ["coal"], "accepts": [], "input_buffer": {}, "owner_shares": {}, "priority_company": "", "valuation": 200000, "quarterly_profit": 0},
		{"id": "ind_2", "kind": "steel_mill", "name": "Steel Mill", "x": 20, "y": 22, "level": 2, "base_rate": 14.0, "produces": ["steel"], "accepts": ["coal", "iron"], "input_buffer": {}, "owner_shares": {}, "priority_company": "", "valuation": 300000, "quarterly_profit": 0}
	]
	for town: Dictionary in eng.state["towns"]:
		eng.tile_at(Vector2i(int(town["x"]), int(town["y"])))["town_id"] = town["id"]
	for ind: Dictionary in eng.state["industries"]:
		eng.tile_at(Vector2i(int(ind["x"]), int(ind["y"])))["industry_id"] = ind["id"]
	eng.state["stations"] = []
	eng.state["routes"] = []
	eng.state["vehicles"] = []
	eng.mark_index_dirty()
	return eng


func _set_player_worth(eng: TycoonEngine, target_worth: int) -> void:
	var me: Dictionary = eng.get_player()
	var diff: int = target_worth - eng.get_valuation(me)
	me["cash"] = int(me["cash"]) + diff


func _step_months(eng: TycoonEngine, months: int) -> void:
	for _i: int in range(months):
		eng.state["tick"] = int(eng.state["tick"]) + TycoonEngine.TICKS_PER_DAY * TycoonEngine.DAYS_PER_MONTH
		CalendarSystem._on_new_month(eng)


func test_pressure_level_chapters_difficulties_and_worth_curve() -> void:
	# 자유 경영 난이도별 세기
	var diffs: Dictionary = {"passive": 0.0, "balanced": 0.6, "aggressive": 1.0, "cutthroat": 1.4}
	for diff: String in diffs:
		var eng := _flat_world({"ai_difficulty": diff})
		_set_player_worth(eng, 2000000)
		assert_almost_eq(PressureSystem.level(eng), 0.0, 0.0001, "가치 200만 이하는 0")
		_set_player_worth(eng, 8500000)
		assert_almost_eq(PressureSystem.level(eng), float(diffs[diff]) * 0.5, 0.001, "%s 중간 가치 선형 보간" % diff)
		_set_player_worth(eng, 20000000)
		assert_almost_eq(PressureSystem.level(eng), float(diffs[diff]), 0.0001, "%s 가치 1500만 이상 최대" % diff)

	# 임무 장별 세기 (1~5장)
	var missions: Array = [["m01", 0.0], ["m05", 0.5], ["m09", 1.0], ["m13", 1.25], ["m17", 1.5]]
	for pair: Array in missions:
		var m: Dictionary = Campaign.find(String(pair[0]))
		var eng := TycoonEngine.new(Campaign.config_of(m).merged({"width": 28, "height": 28}, true))
		_set_player_worth(eng, 20000000)
		assert_almost_eq(PressureSystem.level(eng), float(pair[1]), 0.0001, "%s 장별 세기 확인" % pair[0])
		CalendarSystem._on_new_month(eng)
		assert_almost_eq(float(eng.state.get("pressure", -1.0)), float(pair[1]), 0.0001, "월말 state['pressure'] 기록")


func test_contest_links_same_places_caps_rivals_and_respects_24m_cooldown() -> void:
	var eng := _flat_world({"ai_difficulty": "cutthroat"})
	_set_player_worth(eng, 20000000)
	var built: Dictionary = eng.dispatch({"type": "BUILD_LINE", "mode": "rail", "from": Vector2i(5, 14), "to": Vector2i(20, 14)})
	assert_true(built["ok"], "플레이어 서울-부산 노선 건설")
	var player_rid: String = String(built["route_id"])
	var pr: Dictionary = eng._find_route(player_rid)
	pr["last_rev"] = 500000
	CalendarSystem._on_new_month(eng)
	pr["last_rev"] = 500000
	assert_almost_eq(float(eng.state["pressure"]), 1.4, 0.001)

	# 경쟁사 1이 정면 대결 노선을 열 때까지 _open_line 시도
	var r1: Dictionary = eng.get_company("ai_1")
	r1["cash"] = 5000000
	var level_cfg: Dictionary = AiSystem.LEVELS["cutthroat"]
	var contested_by_r1: bool = false
	for _try: int in range(30):
		var before_news: int = (eng.state["news"] as Array).filter(func(n: Dictionary) -> bool: return n["code"] == "NEWS_RIVAL_CONTEST").size()
		AiSystem._open_line(eng, r1, level_cfg)
		var after_news: int = (eng.state["news"] as Array).filter(func(n: Dictionary) -> bool: return n["code"] == "NEWS_RIVAL_CONTEST").size()
		if after_news > before_news:
			contested_by_r1 = true
			break
	assert_true(contested_by_r1, "경쟁사 1이 정면 대결로 노선을 연다")

	# 실제로 같은 두 도시(town_1, town_2)를 잇는지 확인
	var pa: Dictionary = {"id": "town_1", "kind": "town", "pos": Vector2i(5, 14)}
	var pb: Dictionary = {"id": "town_2", "kind": "town", "pos": Vector2i(20, 14)}
	var linked: Dictionary = PressureSystem._rivals_linking(eng, pa, pb)
	assert_true(linked.has("ai_1"), "대결 노선이 정말 같은 두 도시를 잇는다")

	# 소식 문구 한·영 번역 확인
	var cnews: Array = (eng.state["news"] as Array).filter(func(n: Dictionary) -> bool: return n["code"] == "NEWS_RIVAL_CONTEST")
	assert_eq(cnews.size(), 1)
	var prev_locale: String = TranslationServer.get_locale()
	TranslationServer.set_locale("ko")
	var ko_txt: String = Msg.text(String(cnews[0]["code"]), cnews[0]["args"])
	assert_true(ko_txt.contains("뛰어들었습니다"), "한국어 대결 소식: %s" % ko_txt)
	TranslationServer.set_locale("en")
	var en_txt: String = Msg.text(String(cnews[0]["code"]), cnews[0]["args"])
	assert_true(en_txt.to_lower().contains("entered"), "영어 대결 소식: %s" % en_txt)
	TranslationServer.set_locale(prev_locale)

	# 24개월 미만(23개월)에는 경쟁사 2가 같은 노선에 덤비지 못한다
	_step_months(eng, 23)
	pr["last_rev"] = 500000
	var r2: Dictionary = eng.get_company("ai_2")
	r2["cash"] = 5000000
	for _try: int in range(25):
		assert_true(PressureSystem.pick_contest(eng, r2, "rail").is_empty(), "23개월째에는 같은 노선 재도전 차단")

	# 저장했다 열어도 24개월 쿨다운이 그대로 유지된다
	assert_true(eng.save_to_file(TEST_SAVE)["ok"])
	var eng2 := TycoonEngine.new({"seed": 1, "width": 28, "height": 28, "ai_count": 0})
	assert_true(eng2.load_from_file(TEST_SAVE)["ok"])
	eng2._find_route(player_rid)["last_rev"] = 500000
	var r2_loaded: Dictionary = eng2.get_company("ai_2")
	for _try: int in range(15):
		assert_true(PressureSystem.pick_contest(eng2, r2_loaded, "rail").is_empty(), "저장 복원 후에도 23개월째 차단 유지")

	# 1개월 더 지나 24개월이 되면 경쟁사 2가 대결 가능
	_step_months(eng2, 1)
	eng2._find_route(player_rid)["last_rev"] = 500000
	r2_loaded["cash"] = 5000000
	var contested_by_r2: bool = false
	for _try: int in range(30):
		var before_n: int = (eng2.state["news"] as Array).filter(func(n: Dictionary) -> bool: return n["code"] == "NEWS_RIVAL_CONTEST").size()
		AiSystem._open_line(eng2, r2_loaded, level_cfg)
		var after_n: int = (eng2.state["news"] as Array).filter(func(n: Dictionary) -> bool: return n["code"] == "NEWS_RIVAL_CONTEST").size()
		if after_n > before_n:
			contested_by_r2 = true
			break
	assert_true(contested_by_r2, "24개월 뒤 경쟁사 2가 같은 노선에 대결한다")

	# 이미 잇는 경쟁사가 둘이 되었으므로 24개월이 더 지나도 경쟁사 3은 건너뛴다
	_step_months(eng2, 24)
	eng2._find_route(player_rid)["last_rev"] = 500000
	var r3: Dictionary = eng2.get_company("ai_3")
	r3["cash"] = 5000000
	for _try: int in range(25):
		assert_true(PressureSystem.pick_contest(eng2, r3, "rail").is_empty(), "이미 잇는 경쟁사가 둘이면 건너뛴다")
