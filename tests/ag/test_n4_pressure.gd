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
		{"id": "town_1", "name": "Seoul", "x": 5, "y": 14, "population": 3500, "service_score": 0, "served": 0, "era_style": 2},
		{"id": "town_2", "name": "Busan", "x": 20, "y": 14, "population": 3500, "service_score": 0, "served": 0, "era_style": 2},
		{"id": "town_3", "name": "Daegu", "x": 5, "y": 4, "population": 6500, "service_score": 0, "served": 0, "era_style": 2},
		{"id": "town_4", "name": "Incheon", "x": 20, "y": 4, "population": 6500, "service_score": 0, "served": 0, "era_style": 2}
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


func test_glut_thresholds_cap_quote_match_news_once_and_save_reload() -> void:
	# 세기 1.5(5장 임무 m17 + 가치 2000만)로 상한 35% 검증
	var m17: Dictionary = Campaign.find("m17")
	var eng := _flat_world({"start_era": 2, "ai_count": 0, "mission": "m17"})
	eng.state["mission"] = {"id": m17["id"], "done": [], "medal": "", "months": 0}
	eng.state["subsidies"] = []
	_set_player_worth(eng, 20000000)
	assert_almost_eq(PressureSystem.level(eng), 1.5, 0.0001)

	# 서울(인구 3500) 승객 기준량 = 3500 * 0.05 = 175, 상품 기준량 = 3500 * 0.02 = 70
	# 제철소(level 2) 석탄 기준량 = 300 * 2 = 600
	var b_pax: Dictionary = eng.dispatch({"type": "BUILD_LINE", "mode": "rail", "from": Vector2i(5, 14), "to": Vector2i(20, 14)})
	assert_true(b_pax["ok"])
	var b_coal: Dictionary = eng.dispatch({"type": "BUILD_LINE", "mode": "rail", "from": Vector2i(5, 22), "to": Vector2i(20, 22)})
	assert_true(b_coal["ok"])
	var st_seoul: Dictionary = eng._find_station(String(b_pax["station_ids"][0]))
	var st_mill: Dictionary = eng._find_station(String(b_coal["station_ids"][1]))
	var me: Dictionary = eng.get_player()

	# 1배 이하(승객 175) -> 다음 달 포화 없음
	var load_pax_1x: Dictionary = {"cargo": "passengers", "qty": 175, "from": String(b_pax["station_ids"][1]), "to": st_seoul["id"], "from_ind": "", "tick": int(eng.state["tick"]), "dist": 15.0}
	OpsSystem._settle_fare(eng, me, load_pax_1x, st_seoul)
	CalendarSystem._on_new_month(eng)
	assert_true((eng.state["glut"] as Dictionary).is_empty(), "기준량 1배 이하는 운임 하락 없음")

	# 4배 이상(승객 900, 제철소 석탄 3000) -> 최대 하락 35%(세기 1.5여도 35% 상한)
	var load_pax_5x: Dictionary = {"cargo": "passengers", "qty": 900, "from": String(b_pax["station_ids"][1]), "to": st_seoul["id"], "from_ind": "", "tick": int(eng.state["tick"]), "dist": 15.0}
	var load_coal_5x: Dictionary = {"cargo": "coal", "qty": 3000, "from": String(b_coal["station_ids"][0]), "to": st_mill["id"], "from_ind": "ind_1", "tick": int(eng.state["tick"]), "dist": 15.0}
	OpsSystem._settle_fare(eng, me, load_pax_5x, st_seoul)
	OpsSystem._settle_fare(eng, me, load_coal_5x, st_mill)
	CalendarSystem._on_new_month(eng)
	# 월말 이벤트로 바뀔 수 있는 시세·경기·보조금을 기준값으로 고정해 포화 배율만 순수하게 검증한다
	eng.state["market_mult"]["passengers"] = 1.0
	eng.state["market_mult"]["coal"] = 1.0
	eng.state["economy_phase"] = "stable"
	eng.state["subsidies"] = []

	var glut: Dictionary = eng.state["glut"]
	assert_almost_eq(float(glut.get("town_1/passengers", 1.0)), 0.65, 0.0001, "도시 승객 하락 상한 35%(배율 0.65)")
	assert_almost_eq(float(glut.get("ind_2/coal", 1.0)), 0.65, 0.0001, "공장 석탄 하락 상한 35%(배율 0.65)")

	# 소식은 처음 15% 넘게 내려갈 때 한 번만 뜬다(한·영 번역 확인)
	var gnews: Array = (eng.state["news"] as Array).filter(func(n: Dictionary) -> bool: return n["code"] == "NEWS_GLUT")
	assert_eq(gnews.size(), 2, "서울 승객과 제철소 석탄 각각 1회씩 소식 발생")
	var prev_locale: String = TranslationServer.get_locale()
	TranslationServer.set_locale("ko")
	assert_true(Msg.text(String(gnews[0]["code"]), gnews[0]["args"]).contains("운임이 내려갔습니다"))
	TranslationServer.set_locale("en")
	assert_true(Msg.text(String(gnews[0]["code"]), gnews[0]["args"]).to_lower().contains("oversupplied"))
	TranslationServer.set_locale(prev_locale)

	# 실제 운임(_settle_fare)과 견적(_fare_mult)의 배율이 정확히 일치하는지 검증
	var seoul_pos := Vector2i(int(st_seoul["x"]), int(st_seoul["y"]))
	var mill_pos := Vector2i(int(st_mill["x"]), int(st_mill["y"]))
	assert_almost_eq(LinePlanner._fare_mult(eng, "player", "passengers", seoul_pos), PressureSystem.glut_mult(eng, st_seoul, "passengers"), 0.0001, "기존 역 견적과 실제 포화 배율 일치")
	assert_almost_eq(LinePlanner._fare_mult(eng, "player", "passengers", Vector2i(6, 14)), 0.65, 0.0001, "새 역 자리 견적도 같은 포화 배율")
	assert_almost_eq(LinePlanner._fare_mult(eng, "player", "coal", mill_pos), PressureSystem.glut_mult(eng, st_mill, "coal"), 0.0001, "공장 역 견적과 실제 포화 배율 일치")

	# 실제 운임 금액이 포화 배율 0.65를 정확히 반영하는지 검증
	var expected_base: float = Fare.quote("passengers", 10, 15.0, 0.0) * LinePlanner._fare_mult(eng, "player", "passengers", seoul_pos)
	var settled: Dictionary = OpsSystem._settle_fare(eng, me, {"cargo": "passengers", "qty": 10, "from": String(b_pax["station_ids"][1]), "to": st_seoul["id"], "from_ind": "", "tick": int(eng.state["tick"]), "dist": 15.0}, st_seoul)
	assert_eq(int(settled["amount"]), int(expected_base), "실제 _settle_fare 금액과 견적 배율 일치")

	# 저장했다 열어도 state["glut"]와 배율이 그대로 유지된다
	assert_true(eng.save_to_file(TEST_SAVE)["ok"])
	var eng2 := TycoonEngine.new({"seed": 1, "width": 28, "height": 28, "ai_count": 0})
	assert_true(eng2.load_from_file(TEST_SAVE)["ok"])
	assert_almost_eq(float((eng2.state["glut"] as Dictionary).get("town_1/passengers", 1.0)), 0.65, 0.0001)
	assert_almost_eq(LinePlanner._fare_mult(eng2, "player", "passengers", seoul_pos), 0.65, 0.0001)

	# 다음 달에 다시 넘치게 내려도 소식은 두 번 뜨지 않는다
	var st_seoul2: Dictionary = eng2._find_station(st_seoul["id"])
	OpsSystem._settle_fare(eng2, eng2.get_player(), {"cargo": "passengers", "qty": 800, "from": String(b_pax["station_ids"][1]), "to": st_seoul["id"], "from_ind": "", "tick": int(eng2.state["tick"]), "dist": 15.0}, st_seoul2)
	CalendarSystem._on_new_month(eng2)
	var gnews_after: Array = (eng2.state["news"] as Array).filter(func(n: Dictionary) -> bool: return n["code"] == "NEWS_GLUT")
	assert_eq(gnews_after.size(), 2, "같은 곳·화물 포화 소식은 최초 1회만 뜬다")

	# 그다음 달에 안 내리면 포화가 풀린다
	CalendarSystem._on_new_month(eng2)
	assert_true((eng2.state["glut"] as Dictionary).is_empty(), "배달 없으면 다음 달 포화 해제")


func test_overhead_formula_cap_and_report_consistency() -> void:
	var eng := _flat_world({"start_era": 2, "ai_count": 0, "ai_difficulty": "aggressive"})
	_set_player_worth(eng, 20000000)
	var built: Dictionary = eng.dispatch({"type": "BUILD_LINE", "mode": "rail", "from": Vector2i(5, 14), "to": Vector2i(20, 14)})
	assert_true(built["ok"])
	var rid: String = String(built["route_id"])
	var spec_id: String = String(eng.state["vehicles"][0]["spec_id"])
	var me: Dictionary = eng.get_player()

	# 25대까지는 관리비 0
	while (eng.state["vehicles"] as Array).size() < 25:
		assert_true(eng.dispatch({"type": "BUY_VEHICLE", "route_id": rid, "spec_id": spec_id})["ok"])
	_set_player_worth(eng, 20000000)
	me["monthly_rev"] = 500000
	var base_run_25: int = 0
	for v: Dictionary in eng.state["vehicles"]:
		base_run_25 += FinanceSystem.vehicle_run_cost(eng, me, v)
	CalendarSystem._on_new_month(eng)
	assert_eq(int(me["report"]["run"]), base_run_25, "25대 이하는 관리비 0")

	# 34대(넘은 수 9, sqrt(9)=3, 세기 1.0 -> 9 * 120 * 1.0 * 3 = 3240)
	while (eng.state["vehicles"] as Array).size() < 34:
		assert_true(eng.dispatch({"type": "BUY_VEHICLE", "route_id": rid, "spec_id": spec_id})["ok"])
	_set_player_worth(eng, 20000000)
	me["monthly_rev"] = 500000
	var base_run_34: int = 0
	for v: Dictionary in eng.state["vehicles"]:
		base_run_34 += FinanceSystem.vehicle_run_cost(eng, me, v)
	var cash_before: int = int(me["cash"])
	CalendarSystem._on_new_month(eng)
	var rep: Dictionary = me["report"]
	var expected_overhead: int = 3240
	assert_eq(int(rep["run"]), base_run_34 + expected_overhead, "관리비가 달 결산 run에 정확히 더해진다")
	assert_eq(int(rep["net"]), int(rep["rev"]) - int(rep["run"]) - int(rep["upkeep"]) - int(rep["interest"]), "재무 표 net 등식 일치")
	assert_eq(int(me["cash"]), cash_before - int(rep["run"]) - int(rep["upkeep"]) - int(rep["interest"]), "현금 차감 일치")

	# 수입이 10000이면 12% 상한(1200)을 넘지 않는다
	_set_player_worth(eng, 20000000)
	me["monthly_rev"] = 10000
	var base_run_cap: int = 0
	for v: Dictionary in eng.state["vehicles"]:
		base_run_cap += FinanceSystem.vehicle_run_cost(eng, me, v)
	CalendarSystem._on_new_month(eng)
	assert_eq(int(me["report"]["run"]), base_run_cap + 1200, "관리비는 지난달 수입의 12%를 넘지 않는다")


func test_zero_pressure_matches_baseline_exactly() -> void:
	# 자유 경영 passive(세기 0) + 차량 30대 + 대량 배달 + AI 판단
	var eng := _flat_world({"start_era": 2, "ai_count": 1, "ai_difficulty": "passive"})
	_set_player_worth(eng, 20000000)
	assert_almost_eq(PressureSystem.level(eng), 0.0, 0.0001)
	var built: Dictionary = eng.dispatch({"type": "BUILD_LINE", "mode": "rail", "from": Vector2i(5, 14), "to": Vector2i(20, 14)})
	assert_true(built["ok"])
	var rid: String = String(built["route_id"])
	var spec_id: String = String(eng.state["vehicles"][0]["spec_id"])
	while (eng.state["vehicles"] as Array).size() < 30:
		assert_true(eng.dispatch({"type": "BUY_VEHICLE", "route_id": rid, "spec_id": spec_id})["ok"])
	var me: Dictionary = eng.get_player()
	var st_seoul: Dictionary = eng._find_station(String(built["station_ids"][0]))
	OpsSystem._settle_fare(eng, me, {"cargo": "passengers", "qty": 1200, "from": String(built["station_ids"][1]), "to": st_seoul["id"], "from_ind": "", "tick": int(eng.state["tick"]), "dist": 15.0}, st_seoul)
	me["monthly_rev"] = 500000
	var base_run: int = 0
	for v: Dictionary in eng.state["vehicles"]:
		base_run += FinanceSystem.vehicle_run_cost(eng, me, v)
	CalendarSystem._on_new_month(eng)

	assert_almost_eq(float(eng.state["pressure"]), 0.0, 0.0001)
	assert_true((eng.state["glut"] as Dictionary).is_empty(), "세기 0이면 포화 하락 없음")
	assert_eq(int(me["report"]["run"]), base_run, "세기 0이면 차량 30대여도 관리비 0")
	assert_almost_eq(PressureSystem.glut_mult(eng, st_seoul, "passengers"), 1.0, 0.0001)

	# 세기 0이면 pick_contest가 RNG를 전혀 건드리지 않고 빈 사전을 반환한다
	var rng_before: int = eng.rng.state
	var r1: Dictionary = eng.get_company("ai_1")
	assert_true(PressureSystem.pick_contest(eng, r1, "rail").is_empty())
	assert_eq(eng.rng.state, rng_before, "세기 0일 때 난수 상태 불변")
	assert_eq((eng.state["news"] as Array).filter(func(n: Dictionary) -> bool: return n["code"] in ["NEWS_RIVAL_CONTEST", "NEWS_GLUT"]).size(), 0)
