extends GutTest

# 이 판에는 화면 개편(GoalHud)이 없어 지금 화면의 목표 글을 본다
var _hud: HudController


func before_all() -> void:
	_hud = HudController.new()


func after_all() -> void:
	_hud.free()


# N5: 중·후반 경쟁 목표(share, lead), 이어 가기 상향, WORTH_MAX 조정, 한·영 문구 검증

const TEST_SAVE: String = "user://test_n5_goals.save"


func after_each() -> void:
	for p: String in [TEST_SAVE, TEST_SAVE + ".bak"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)


func _make_engine(cfg: Dictionary = {}) -> TycoonEngine:
	var base: Dictionary = {"seed": 505, "width": 28, "height": 28, "start_era": 2, "ai_count": 2, "ai_difficulty": "aggressive"}
	base.merge(cfg, true)
	return TycoonEngine.new(base)


func _set_worth(eng: TycoonEngine, comp: Dictionary, target_worth: int) -> void:
	var diff: int = target_worth - eng.get_valuation(comp)
	comp["cash"] = int(comp["cash"]) + diff


func _advance_month(eng: TycoonEngine) -> void:
	eng.state["tick"] = int(eng.state["tick"]) + TycoonEngine.TICKS_PER_DAY * TycoonEngine.DAYS_PER_MONTH
	CalendarSystem._on_new_month(eng)


func test_share_three_month_window_old_save_and_reload() -> void:
	var eng := _make_engine({"ai_count": 2})
	var me: Dictionary = eng.get_player()
	var r1: Dictionary = eng.get_company("ai_1")
	var r2: Dictionary = eng.get_company("ai_2")

	# 옛 저장(state에 share·ext.pressure 없음)은 0으로 열린다
	assert_eq(GoalSystem.measure(eng, "share"), 0, "초기/옛 저장은 0")

	# 1개월차: 플레이어 40, 경쟁사 합 60 -> 아직 석 달 미만이라 0
	me["lifetime_delivered"] = 40
	r1["lifetime_delivered"] = 40
	r2["lifetime_delivered"] = 20
	PressureSystem.on_month(eng)
	assert_eq(GoalSystem.measure(eng, "share"), 0, "1개월차는 석 달 미만이라 0")

	# 2개월차: 플레이어 +40(80), 경쟁사 +60(120) -> 아직 0
	me["lifetime_delivered"] = 80
	r1["lifetime_delivered"] = 80
	r2["lifetime_delivered"] = 40
	PressureSystem.on_month(eng)
	assert_eq(GoalSystem.measure(eng, "share"), 0, "2개월차는 석 달 미만이라 0")

	# 2개월차에 저장했다 열어도 누적 창이 이어진다
	assert_true(eng.save_to_file(TEST_SAVE)["ok"])
	var eng2 := _make_engine({"seed": 1, "ai_count": 0})
	assert_true(eng2.load_from_file(TEST_SAVE)["ok"])
	assert_eq(GoalSystem.measure(eng2, "share"), 0, "복원 직후 2개월차는 여전히 0")

	# 3개월차: 플레이어 +40(120), 경쟁사 +60(180) -> 최근 석 달 120/300 = 40%
	eng2.get_player()["lifetime_delivered"] = 120
	eng2.get_company("ai_1")["lifetime_delivered"] = 120
	eng2.get_company("ai_2")["lifetime_delivered"] = 60
	PressureSystem.on_month(eng2)
	assert_eq(GoalSystem.measure(eng2, "share"), 40, "3개월차 최근 석 달 점유율 40%")

	# 4개월차: 플레이어 +100(220), 경쟁사 +0 -> 최근 석 달(2·3·4월) 플레이어 180 / 전체 300 = 60%
	eng2.get_player()["lifetime_delivered"] = 220
	PressureSystem.on_month(eng2)
	assert_eq(GoalSystem.measure(eng2, "share"), 60, "4개월차에 1개월차 기록이 밀려나며 60%")

	# 저장 후 다시 열어도 같은 점유율을 유지한다
	assert_true(eng2.save_to_file(TEST_SAVE)["ok"])
	var eng3 := _make_engine({"seed": 2, "ai_count": 0})
	assert_true(eng3.load_from_file(TEST_SAVE)["ok"])
	assert_eq(GoalSystem.measure(eng3, "share"), 60, "저장 후 불러와도 share 60% 유지")

	# 옛 저장처럼 state 키를 지우면 빈 값(0)으로 연다
	eng3.state.erase("share")
	if eng3.state.has("ext"):
		(eng3.state["ext"] as Dictionary).erase("pressure")
	assert_eq(GoalSystem.measure(eng3, "share"), 0, "옛 저장 형식은 빈 값 0")


func test_share_and_lead_with_no_rivals() -> void:
	# 처음부터 경쟁사가 없는 지도
	var eng := _make_engine({"ai_count": 0})
	assert_eq(GoalSystem.measure(eng, "share"), 100, "경쟁사가 없으면 share 100")
	PressureSystem.on_month(eng)
	assert_eq(GoalSystem.measure(eng, "share"), 100, "월말 후에도 경쟁사 없으면 share 100")
	assert_eq(GoalSystem.measure(eng, "lead"), 1, "경쟁사 없으면 1등 유지로 1개월 누적")

	# 경쟁사가 있었지만 모두 인수/폐업해 살아 있는 경쟁사가 없어진 경우
	var eng2 := _make_engine({"ai_count": 2})
	eng2.get_company("ai_1")["acquired_by"] = "player"
	eng2.get_company("ai_2")["active"] = false
	assert_eq(GoalSystem.measure(eng2, "share"), 100, "살아 있는 경쟁사가 없으면 share 100")
	PressureSystem.on_month(eng2)
	assert_eq(GoalSystem.measure(eng2, "share"), 100)
	assert_eq(GoalSystem.measure(eng2, "lead"), 1)


func test_lead_streak_reset_on_behind_save_reload_and_carry() -> void:
	var m15: Dictionary = Campaign.find("m15")
	var eng := TycoonEngine.new(Campaign.config_of(m15).merged({"width": 28, "height": 28}, true))
	var me: Dictionary = eng.get_player()
	var r1: Dictionary = eng.get_company("ai_1")
	var r2: Dictionary = eng.get_company("ai_2")

	# 시작 직후에는 0
	assert_eq(GoalSystem.measure(eng, "lead"), 0, "새 임무 시작 시 lead 0")

	# 3개월 연속 1등
	for expected: int in [1, 2, 3]:
		_set_worth(eng, me, 5000000)
		_set_worth(eng, r1, 3000000)
		_set_worth(eng, r2, 4000000)
		PressureSystem.on_month(eng)
		assert_eq(GoalSystem.measure(eng, "lead"), expected, "%d개월 연속 1등" % expected)

	# 저장했다 열어도 연속 달수 유지
	assert_true(eng.save_to_file(TEST_SAVE)["ok"])
	var eng2 := _make_engine({"seed": 3, "ai_count": 0})
	assert_true(eng2.load_from_file(TEST_SAVE)["ok"])
	assert_eq(GoalSystem.measure(eng2, "lead"), 3, "저장 후 불러와도 lead 3 유지")

	# 동점 또는 뒤처지면 0으로 돌아간다
	_set_worth(eng2, eng2.get_player(), 4000000)
	_set_worth(eng2, eng2.get_company("ai_1"), 4000000)
	_set_worth(eng2, eng2.get_company("ai_2"), 3000000)
	PressureSystem.on_month(eng2)
	assert_eq(GoalSystem.measure(eng2, "lead"), 0, "동점이면 0으로 초기화")

	_set_worth(eng2, eng2.get_player(), 6000000)
	_set_worth(eng2, eng2.get_company("ai_1"), 4000000)
	_set_worth(eng2, eng2.get_company("ai_2"), 3000000)
	PressureSystem.on_month(eng2)
	assert_eq(GoalSystem.measure(eng2, "lead"), 1, "다시 앞서면 1부터 재개")

	_set_worth(eng2, eng2.get_player(), 3500000)
	_set_worth(eng2, eng2.get_company("ai_1"), 4000000)
	PressureSystem.on_month(eng2)
	assert_eq(GoalSystem.measure(eng2, "lead"), 0, "뒤지면 0으로 초기화")

	# 죽은(인수된) 경쟁사가 가치가 높아도 살아 있는 경쟁사만 본다
	eng2.get_company("ai_1")["acquired_by"] = "player"
	_set_worth(eng2, eng2.get_company("ai_1"), 99000000)
	_set_worth(eng2, eng2.get_player(), 5000000)
	_set_worth(eng2, eng2.get_company("ai_2"), 4000000)
	PressureSystem.on_month(eng2)
	assert_eq(GoalSystem.measure(eng2, "lead"), 1, "인수된 경쟁사는 비교 대상에서 제외")
	PressureSystem.on_month(eng2)
	assert_eq(GoalSystem.measure(eng2, "lead"), 2)

	# 임무 이어 가기(m15 -> m16)를 하면 lead가 즉시 0부터 다시 센다
	eng2.state["mission"]["medal"] = "gold"
	var carried: Dictionary = eng2.dispatch({"type": "NEXT_MISSION", "mission": "m16"})
	assert_true(carried["ok"], "m15에서 m16으로 이어 가기 성공")
	assert_eq(GoalSystem.measure(eng2, "lead"), 0, "이어 가기 직후 lead 0부터 시작")
	_set_worth(eng2, eng2.get_player(), 20000000)
	for c: Dictionary in eng2.state["companies"]:
		if not bool(c["is_human"]):
			_set_worth(eng2, c, 2000000)
	_advance_month(eng2)
	assert_eq(GoalSystem.measure(eng2, "lead"), 1, "이어 간 뒤 첫 달 1등은 1개월")


func test_carry_raised_share_and_lead_caps() -> void:
	var eng := _make_engine({"ai_count": 2})
	var m09: Dictionary = Campaign.find("m09")
	var m16: Dictionary = Campaign.find("m16")

	# share: 지금 값 20 < 목표 40 -> 목표 40 유지
	eng.state["share"] = 20
	var g_low: Array = Carry.raised(eng, m09).filter(func(x: Array) -> bool: return x[0] == "share")
	assert_eq(g_low.size(), 1)
	assert_eq(int(g_low[0][1]), 40, "share 지금+5가 목표보다 작으면 목표 40")

	# share: 지금 값 55 -> 55 + 5 = 60
	eng.state["share"] = 55
	var g_mid: Array = Carry.raised(eng, m09).filter(func(x: Array) -> bool: return x[0] == "share")
	assert_eq(int(g_mid[0][1]), 60, "share 지금+5가 목표보다 크면 지금+5")

	# share: 지금 값 73 -> 73 + 5 = 78이지만 최대 75
	eng.state["share"] = 73
	var g_cap: Array = Carry.raised(eng, m09).filter(func(x: Array) -> bool: return x[0] == "share")
	assert_eq(int(g_cap[0][1]), 75, "share 이어 가기 상한 75")

	# lead: 지금 20개월 1등 중이어도 목표 12 그대로
	eng.state["lead"] = 20
	var g_lead: Array = Carry.raised(eng, m16).filter(func(x: Array) -> bool: return x[0] == "lead")
	assert_eq(g_lead.size(), 1)
	assert_eq(int(g_lead[0][1]), 12, "lead는 목표 그대로 12")

	# lead: 기본 목표가 24를 넘으면 최대 24로 제한
	var custom_m: Dictionary = m16.duplicate(true)
	custom_m["goals"] = [["lead", 30]]
	var g_lead_cap: Array = Carry.raised(eng, custom_m)
	assert_eq(int(g_lead_cap[0][1]), 24, "lead 이어 가기 상한 24")


func test_campaign_targets_worth_max_and_bilingual_goal_texts() -> void:
	# N5(3) 바뀐 임무 목표 확인
	assert_eq(Campaign.find("m09")["goals"][2], ["share", 40])
	assert_eq(Campaign.find("m10")["goals"][2], ["net_month", 500000])
	assert_eq(Campaign.find("m11")["goals"][2], ["net_month", 700000])
	assert_eq(Campaign.find("m13")["goals"][2], ["share", 50])
	assert_eq(Campaign.find("m16")["goals"][2], ["lead", 12])

	# N5(5) WORTH_MAX 8000000 확인
	assert_almost_eq(PressureSystem.WORTH_MAX, 8000000.0, 0.001)
	var eng := _make_engine({"ai_difficulty": "aggressive"})
	_set_worth(eng, eng.get_player(), 5000000)
	assert_almost_eq(PressureSystem.level(eng), 0.5, 0.001, "가치 500만에서 압박 세기 50%")
	_set_worth(eng, eng.get_player(), 8000000)
	assert_almost_eq(PressureSystem.level(eng), 1.0, 0.001, "가치 800만에서 압박 세기 최대")

	# N5(2) 모든 임무 목표의 글이 한국어·영어 두 말로 번역되어 있다
	var prev_locale: String = TranslationServer.get_locale()
	for m: Dictionary in Campaign.MISSIONS:
		for g: Array in m["goals"]:
			var kind: String = String(g[0])
			var target: int = int(g[1])
			var arg: String = String(g[2]) if g.size() > 2 else ""
			var raw_key: String = "MG_" + kind.to_upper()
			TranslationServer.set_locale("ko")
			var ko: String = _hud.goal_text(kind, target, arg)
			TranslationServer.set_locale("en")
			var en: String = _hud.goal_text(kind, target, arg)
			assert_true(ko != "" and not ko.begins_with("MG_") and ko != raw_key, "%s %s 한국어 목표 글 누락: %s" % [m["id"], kind, ko])
			assert_true(en != "" and not en.begins_with("MG_") and en != raw_key, "%s %s 영어 목표 글 누락: %s" % [m["id"], kind, en])
			assert_ne(ko, en, "%s %s 한·영 글이 서로 달라야 함" % [m["id"], kind])

	# 새 목표 두 종류의 이름과 도움말 한·영 확인
	for kind: String in ["share", "lead"]:
		TranslationServer.set_locale("ko")
		var h_ko: String = GoalHint.help(kind)
		var hud_ko: String = GoalHint.help(kind)
		TranslationServer.set_locale("en")
		var h_en: String = GoalHint.help(kind)
		var hud_en: String = GoalHint.help(kind)
		assert_eq(hud_ko, h_ko)
		assert_eq(hud_en, h_en)
		assert_true(h_ko != "" and not h_ko.begins_with("MG_"), "%s 한국어 도움말 누락" % kind)
		assert_true(h_en != "" and not h_en.begins_with("MG_"), "%s 영어 도움말 누락" % kind)
		assert_ne(h_ko, h_en, "%s 한·영 도움말이 서로 달라야 함" % kind)

	TranslationServer.set_locale("ko")
	assert_eq(_hud.goal_text("share", 40), "수송 점유율 40%")
	assert_eq(_hud.goal_text("lead", 12), "12개월 내리 1등 회사")
	TranslationServer.set_locale(prev_locale)
