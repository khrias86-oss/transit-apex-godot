extends GutTest

# 잘못된 명령은 거부되고, 거부된 명령은 상태를 조금도 바꾸지 않는다.

var REJECTED: Array = [
	["없는 명령", {"type": "GIVE_ME_MONEY"}, "ERR_UNKNOWN_COMMAND"],
	["종류가 문자열이 아님", {"type": 7}, "ERR_UNKNOWN_COMMAND"],
	["종류 없음", {}, "ERR_UNKNOWN_COMMAND"],
	["속도 음수", {"type": "SET_SPEED", "speed": -1}, "ERR_OUT_OF_RANGE"],
	["속도 과다", {"type": "SET_SPEED", "speed": 99}, "ERR_OUT_OF_RANGE"],
	["속도 누락", {"type": "SET_SPEED"}, "ERR_MISSING_FIELD"],
	["지도 밖 역", {"type": "BUILD_STATION", "kind": "rail", "x": 999, "y": 3}, "ERR_OFF_MAP"],
	["음수 좌표 철거", {"type": "BULLDOZE", "x": -1, "y": 0}, "ERR_OFF_MAP"],
	["없는 역 종류", {"type": "BUILD_STATION", "kind": "castle", "x": 3, "y": 3}, "ERR_OUT_OF_RANGE"],
	["좌표가 문자열", {"type": "BUILD_STATION", "kind": "rail", "x": "3", "y": 3}, "ERR_BAD_TYPE"],
	["없는 선로 방식", {"type": "BUILD_PATH", "mode": "air", "from": Vector2i(1, 1), "to": Vector2i(2, 2)}, "ERR_OUT_OF_RANGE"],
	["지도 밖 경유지", {"type": "BUILD_PATH", "mode": "rail", "waypoints": [Vector2i(1, 1), Vector2i(500, 1)]}, "ERR_OFF_MAP"],
	["경유지가 타일이 아님", {"type": "BUILD_PATH", "mode": "rail", "waypoints": [Vector2i(1, 1), "x"]}, "ERR_BAD_TYPE"],
	["역 하나짜리 노선", {"type": "CREATE_ROUTE", "mode": "rail", "station_ids": ["st_1"]}, "ERR_OUT_OF_RANGE"],
	["역 아홉 개 노선", {"type": "CREATE_ROUTE", "mode": "rail", "station_ids": ["1", "2", "3", "4", "5", "6", "7", "8", "9"]}, "ERR_OUT_OF_RANGE"],
	["음수 대출", {"type": "TAKE_LOAN", "amount": -5}, "ERR_OUT_OF_RANGE"],
	["0원 상환", {"type": "REPAY_LOAN", "amount": 0}, "ERR_OUT_OF_RANGE"],
	["무한대 대출", {"type": "TAKE_LOAN", "amount": INF}, "ERR_BAD_TYPE"],
	["음수 채권", {"type": "ISSUE_BOND", "principal": -500000}, "ERR_OUT_OF_RANGE"],
	["상장 비율 5000%", {"type": "LAUNCH_IPO", "float_pct": 5000}, "ERR_OUT_OF_RANGE"],
	["음수 유상증자", {"type": "SECONDARY_OFFERING", "percent": -20}, "ERR_OUT_OF_RANGE"],
	["배당률 초과", {"type": "SET_DIVIDEND", "rate": 0.9}, "ERR_OUT_OF_RANGE"],
	["지분 0%", {"type": "INVEST_INDUSTRY", "industry_id": "ind_1", "step": 0}, "ERR_OUT_OF_RANGE"],
	["타사 명의 대출", {"type": "TAKE_LOAN", "amount": 1000, "company_id": "ai_1"}, "ERR_IDENTITY"]
]


func test_rejected_commands_never_change_state(p: Array = use_parameters(REJECTED)) -> void:
	var eng: TycoonEngine = WorldFixture.create_era3_world()
	var before: String = eng.state_hash()
	var res: Dictionary = eng.dispatch(p[1])
	assert_false(bool(res["ok"]), "%s: 거부되어야 한다" % p[0])
	assert_eq(String(res.get("code", "")), p[2], "%s: 거부 사유" % p[0])
	assert_eq(eng.state_hash(), before, "%s: 상태가 그대로여야 한다" % p[0])


func test_actor_comes_from_caller_not_command() -> void:
	var eng: TycoonEngine = WorldFixture.create_era3_world()
	var ai_cash: int = int(eng.get_company("ai_1")["cash"])
	assert_true(eng.dispatch({"type": "TAKE_LOAN", "amount": 50000}, "ai_1")["ok"], "AI 신원으로 호출하면 AI에게 적용")
	assert_eq(int(eng.get_company("ai_1")["cash"]), ai_cash + 50000)


func test_every_rejection_has_a_translated_reason() -> void:
	for locale: String in ["ko", "en"]:
		TranslationServer.set_locale(locale)
		for p: Array in REJECTED:
			assert_ne(String(TranslationServer.translate(p[2])), String(p[2]), "%s 번역 없음: %s" % [locale, p[2]])
