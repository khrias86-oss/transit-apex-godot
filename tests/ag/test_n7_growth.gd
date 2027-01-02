extends GutTest

# N7: 3장 이상 새 임무 경쟁사 초기 힘, 뒤처진 경쟁사 투자 유치(18개월·석 달 1사·상한 15%·지분 과반 제외), AI 최대 노선, 목표 상향 검증

const TEST_SAVE: String = "user://test_n7_growth.save"


func after_each() -> void:
	for p: String in [TEST_SAVE, TEST_SAVE + ".bak"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)


func _make_engine(cfg: Dictionary = {}) -> TycoonEngine:
	var base: Dictionary = {"seed": 707, "width": 28, "height": 28, "start_era": 2, "ai_count": 2, "ai_difficulty": "aggressive"}
	base.merge(cfg, true)
	return TycoonEngine.new(base)


func _set_worth(eng: TycoonEngine, comp: Dictionary, target_worth: int) -> void:
	var diff: int = target_worth - eng.get_valuation(comp)
	comp["cash"] = int(comp["cash"]) + diff


func _step_months(eng: TycoonEngine, months: int) -> void:
	for _i: int in range(months):
		eng.state["tick"] = int(eng.state["tick"]) + TycoonEngine.TICKS_PER_DAY * TycoonEngine.DAYS_PER_MONTH
		PressureSystem.on_month(eng)


func _rival_routes(eng: TycoonEngine, cid: String) -> int:
	return (eng.state["routes"] as Array).filter(func(r: Dictionary) -> bool: return r["owner_id"] == cid).size()


func test_start_strength_from_chapter_3_and_earlier_unchanged() -> void:
	# 1장·2장과 자유 경영은 기존처럼 초기 노선 없음, 기본 시작 자금 유지
	var m03: Dictionary = Campaign.find("m03")
	var eng_c1 := TycoonEngine.new(Campaign.config_of(m03).merged({"width": 28, "height": 28}, true))
	var r_c1: Dictionary = eng_c1.get_company("ai_1")
	assert_eq(int(r_c1["cash"]), 680000, "1장 경쟁사 시작 현금은 기본값 유지")
	assert_eq(_rival_routes(eng_c1, "ai_1"), 0, "1장은 초기 노선을 깔지 않는다")

	var m06: Dictionary = Campaign.find("m06")
	var eng_c2 := TycoonEngine.new(Campaign.config_of(m06).merged({"width": 28, "height": 28}, true))
	var r_c2: Dictionary = eng_c2.get_company("ai_1")
	assert_eq(int(r_c2["cash"]), 680000, "2장 경쟁사 시작 현금은 기본값 유지")
	assert_eq(_rival_routes(eng_c2, "ai_1"), 0, "2장은 초기 노선을 깔지 않는다")

	var eng_free := _make_engine({"start_era": 3, "ai_count": 2})
	assert_eq(int(eng_free.get_company("ai_1")["cash"]), 680000 + 2 * 200000, "자유 경영은 기본 시작 현금 유지")
	assert_eq(_rival_routes(eng_free, "ai_1"), 0, "자유 경영은 초기 노선을 깔지 않는다")

	# 3~5장 새 임무: 장별 비율(0.7, 0.8, 0.9) 시작 돈 계산 검증(노선 건설 전 순수 공식 확인)
	var cases: Array = [["m09", 0.7], ["m13", 0.8], ["m17", 0.9]]
	for pair: Array in cases:
		var mid: String = String(pair[0])
		var ratio: float = float(pair[1])
		var m: Dictionary = Campaign.find(mid)
		var expected_cash: int = roundi(float(m["cash"]) * ratio) + 200000

		# 노선 후보가 없는 빈 지도에서 MissionSystem.begin의 순수 시작 돈 계산 확인
		var bare := _make_engine({"seed": 77, "ai_count": 1, "start_era": int(m["era"])})
		bare.state["config"]["mission"] = mid
		bare.state["towns"] = []
		bare.state["industries"] = []
		MissionSystem.begin(bare)
		assert_eq(int(bare.get_company("ai_1")["cash"]), expected_cash, "%s 경쟁사 시작 현금 공식 일치" % mid)

		# 실제 임무 시작 시 초기 노선을 갖추고 강한 가치로 출발한다
		var real_eng := TycoonEngine.new(Campaign.config_of(m).merged({"width": 32, "height": 32}, true))
		var r1: Dictionary = real_eng.get_company("ai_1")
		assert_gt(_rival_routes(real_eng, "ai_1"), 0, "%s 경쟁사가 처음 노선을 갖는다" % mid)
		assert_gt(real_eng.get_valuation(r1), 680000 + (int(m["era"]) - 1) * 200000, "%s 경쟁사가 강화된 가치로 출발한다" % mid)


func test_funding_threshold_cap_stake_exclusion_and_bilingual_news() -> void:
	# 세기 1.0(aggressive, 가치 1000만) -> 플레이어 가치의 12% = 120만
	var eng := _make_engine({"ai_count": 2, "ai_difficulty": "aggressive"})
	var me: Dictionary = eng.get_player()
	var r1: Dictionary = eng.get_company("ai_1")
	var r2: Dictionary = eng.get_company("ai_2")
	_set_worth(eng, me, 10000000)
	_set_worth(eng, r1, 2400000)  # 24% < 25% -> 대상
	_set_worth(eng, r2, 2500000)  # 정확히 25% -> 제외
	var r1_before: int = int(r1["cash"])
	var r2_before: int = int(r2["cash"])
	PressureSystem.on_month(eng)
	assert_eq(int(r1["cash"]) - r1_before, 1200000, "세기 1.0에서 플레이어 가치의 12% 현금 유치")
	assert_eq(int(r2["cash"]), r2_before, "가치 25% 이상인 경쟁사는 투자 유치 제외")

	# 소식 한·영 번역 확인
	var fnews: Array = (eng.state["news"] as Array).filter(func(n: Dictionary) -> bool: return n["code"] == "NEWS_RIVAL_FUNDED")
	assert_eq(fnews.size(), 1, "투자 유치 소식 1건 발생")
	var prev_locale: String = TranslationServer.get_locale()
	TranslationServer.set_locale("ko")
	var ko: String = Msg.text(String(fnews[0]["code"]), fnews[0]["args"])
	assert_true(ko.ends_with("에 큰 투자자가 나섰습니다. 새 노선을 준비한다고 합니다."), "한국어 소식: %s" % ko)
	TranslationServer.set_locale("en")
	var en: String = Msg.text(String(fnews[0]["code"]), fnews[0]["args"])
	assert_true(en.to_lower().contains("investor"), "영어 소식: %s" % en)
	assert_ne(ko, en)
	TranslationServer.set_locale(prev_locale)

	# 상한 15% 검증: 5장 임무(세기 1.5 -> 12% * 1.5 = 18%이지만 최대 15% = 150만)
	var eng_cap := _make_engine({"ai_count": 1, "ai_difficulty": "cutthroat"})
	eng_cap.state["mission"] = {"id": "m17", "done": [], "medal": "", "months": 0}
	_set_worth(eng_cap, eng_cap.get_player(), 10000000)
	var rc: Dictionary = eng_cap.get_company("ai_1")
	_set_worth(eng_cap, rc, 1000000)
	var rc_before: int = int(rc["cash"])
	PressureSystem.on_month(eng_cap)
	assert_almost_eq(float(eng_cap.state["pressure"]), 1.5, 0.0001)
	assert_eq(int(rc["cash"]) - rc_before, 1500000, "투자 유치는 플레이어 가치의 최대 15%를 넘지 않는다")

	# 플레이어가 절반 넘게 지분(>50%)을 가진 회사는 제외, 50%까지는 허용
	var eng_stake := _make_engine({"ai_count": 2, "ai_difficulty": "aggressive"})
	_set_worth(eng_stake, eng_stake.get_player(), 10000000)
	var s1: Dictionary = eng_stake.get_company("ai_1")
	var s2: Dictionary = eng_stake.get_company("ai_2")
	_set_worth(eng_stake, s1, 500000)
	_set_worth(eng_stake, s2, 1000000)
	s1["shareholders"]["player"] = 51
	s2["shareholders"]["player"] = 50
	var s1_before: int = int(s1["cash"])
	var s2_before: int = int(s2["cash"])
	PressureSystem.on_month(eng_stake)
	assert_eq(int(s1["cash"]), s1_before, "플레이어 지분 51% 회사는 투자 유치 제외")
	assert_eq(int(s2["cash"]) - s2_before, 1200000, "플레이어 지분 50% 회사는 절반 초과가 아니므로 대상")


func test_funding_18_month_cooldown_3_month_gap_and_save_reload() -> void:
	var eng := _make_engine({"ai_count": 2, "ai_difficulty": "aggressive"})
	var me: Dictionary = eng.get_player()
	var r1: Dictionary = eng.get_company("ai_1")
	var r2: Dictionary = eng.get_company("ai_2")
	_set_worth(eng, me, 10000000)
	_set_worth(eng, r1, 500000)
	_set_worth(eng, r2, 1000000)

	# 1개월차: 더 작은 ai_1만 유치(석 달에 한 회사 제한)
	var r1_before: int = int(r1["cash"])
	var r2_before: int = int(r2["cash"])
	_step_months(eng, 1)
	assert_eq(int(r1["cash"]) - r1_before, 1200000, "1개월차 ai_1 투자 유치")
	assert_eq(int(r2["cash"]), r2_before, "같은 달에 ai_2는 받지 못한다")

	# 2·3개월차(+1, +2개월): 석 달 간격 미달로 ai_2 차단
	_step_months(eng, 2)
	assert_eq(int(r2["cash"]), r2_before, "석 달 미만(2개월 경과)에는 다른 회사도 차단")

	# 저장 후 불러와도 석 달 간격과 18개월 쿨다운이 그대로 이어진다
	assert_true(eng.save_to_file(TEST_SAVE)["ok"])
	var eng2 := _make_engine({"seed": 1, "ai_count": 0})
	assert_true(eng2.load_from_file(TEST_SAVE)["ok"])

	# 4개월차(+3개월): 석 달이 지나 ai_2 투자 유치 허용
	var r2_loaded: Dictionary = eng2.get_company("ai_2")
	var r2_before_m4: int = int(r2_loaded["cash"])
	_step_months(eng2, 1)
	assert_eq(int(r2_loaded["cash"]) - r2_before_m4, 1200000, "석 달 뒤 ai_2 투자 유치 성공")

	# ai_1의 가치를 다시 낮춰 놓고 17개월째(월 18)까지 진행 -> 아직 18개월 미만이라 차단
	var r1_loaded: Dictionary = eng2.get_company("ai_1")
	_set_worth(eng2, r1_loaded, 500000)
	_set_worth(eng2, r2_loaded, 5000000)
	var r1_before_wait: int = int(r1_loaded["cash"])
	_step_months(eng2, 14)  # 4 + 14 = 18개월차 (ai_1 유치 1개월차로부터 17개월 경과)
	assert_eq(int(r1_loaded["cash"]), r1_before_wait, "17개월 경과 시점에 같은 회사 재유치 차단")

	# 17개월 경과 상태에서 저장 후 불러오기 -> 1개월 더 지나 18개월 경과 시 재유치 성공
	assert_true(eng2.save_to_file(TEST_SAVE)["ok"])
	var eng3 := _make_engine({"seed": 2, "ai_count": 0})
	assert_true(eng3.load_from_file(TEST_SAVE)["ok"])
	var r1_reloaded: Dictionary = eng3.get_company("ai_1")
	var r1_before_m19: int = int(r1_reloaded["cash"])
	_step_months(eng3, 1)  # 19개월차 (1개월차로부터 18개월 경과)
	assert_eq(int(r1_reloaded["cash"]) - r1_before_m19, 1200000, "저장 복원 뒤 18개월 경과 시 재유치 성공")


func test_zero_pressure_unchanged_and_ai_lines_and_targets() -> void:
	# 세기 0(passive)에서는 경쟁사 가치가 아무리 작아도 투자 유치 없음
	var eng_passive := _make_engine({"ai_count": 2, "ai_difficulty": "passive"})
	_set_worth(eng_passive, eng_passive.get_player(), 10000000)
	var rp: Dictionary = eng_passive.get_company("ai_1")
	_set_worth(eng_passive, rp, 100000)
	var rp_before: int = int(rp["cash"])
	PressureSystem.on_month(eng_passive)
	assert_eq(int(rp["cash"]), rp_before, "세기 0(passive)이면 투자 유치 없음")
	assert_eq((eng_passive.state["news"] as Array).filter(func(n: Dictionary) -> bool: return n["code"] == "NEWS_RIVAL_FUNDED").size(), 0)

	# 플레이어 가치 200만 이하(세기 0)에서도 투자 유치 없음
	var eng_small := _make_engine({"ai_count": 1, "ai_difficulty": "cutthroat"})
	_set_worth(eng_small, eng_small.get_player(), 2000000)
	var rs: Dictionary = eng_small.get_company("ai_1")
	_set_worth(eng_small, rs, 100000)
	var rs_before: int = int(rs["cash"])
	PressureSystem.on_month(eng_small)
	assert_eq(int(rs["cash"]), rs_before, "가치 200만 이하(세기 0)이면 투자 유치 없음")

	# LEVELS의 lines 확인
	assert_eq(int(AiSystem.LEVELS["passive"]["lines"]), 4)
	assert_eq(int(AiSystem.LEVELS["balanced"]["lines"]), 7)
	assert_eq(int(AiSystem.LEVELS["aggressive"]["lines"]), 18)
	assert_eq(int(AiSystem.LEVELS["cutthroat"]["lines"]), 28)

	# 캠페인 목표 확인
	assert_eq(Campaign.find("m09")["goals"][2], ["share", 55])
	assert_eq(Campaign.find("m13")["goals"][2], ["share", 60])
	assert_eq(Campaign.find("m16")["goals"][2], ["share", 60])
	assert_eq(Campaign.find("m17")["goals"][2], ["lead", 12])
