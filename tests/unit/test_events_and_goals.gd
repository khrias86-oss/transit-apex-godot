extends GutTest

# 이벤트 공정성(E-05), 목표, 노선 한 번에 만들기(U-05)


func test_no_dilemma_choice_is_clearly_better() -> void:
	assert_gte(GameData.DILEMMAS.size(), 6, "결정 이벤트 6개 이상")
	for d: Dictionary in GameData.DILEMMAS:
		var ev: Array = (d["choices"] as Array).map(func(c: Dictionary) -> float: return EventSystem.expected_units(c))
		assert_almost_eq(ev[0], ev[1], 0.35, "%s: 기대값 %.2f / %.2f (월 매출 단위)" % [d["id"], ev[0], ev[1]])


func test_dilemma_effects_apply_and_expire() -> void:
	var eng: TycoonEngine = WorldFixture.create_connected_rail_world()["engine"]
	WorldFixture.run(eng, 310)
	EventSystem.offer_dilemma(eng, "GRANT")
	assert_true(eng.dispatch({"type": "RESOLVE_DILEMMA", "choice_id": "opex"})["ok"])
	assert_almost_eq(EventSystem.modifier(eng, "player", "run"), 0.72, 0.001)
	assert_eq(EventSystem.modifier(eng, "ai_1", "run"), 1.0, "다른 회사에는 적용되지 않는다")
	assert_eq(String(eng.dispatch({"type": "RESOLVE_DILEMMA", "choice_id": "opex"})["code"]), "ERR_NO_DILEMMA", "한 번만 고를 수 있다")
	for m: Dictionary in eng.state["modifiers"]:
		m["until"] = int(eng.state["tick"]) + 5
	WorldFixture.run(eng, 20)
	assert_eq(EventSystem.modifier(eng, "player", "run"), 1.0, "기간이 지나면 사라진다")


func test_storms_hit_every_company_in_proportion() -> void:
	var eng: TycoonEngine = WorldFixture.create_connected_rail_world()["engine"]
	WorldFixture.run(eng, 3000)
	var hits: Dictionary = {"player": 0, "ai": 0}
	for _i: int in range(60):
		for t: Dictionary in eng.state["tiles"]:
			t["damaged"] = false
		EventSystem.apply_storm_damage(eng)
		for t: Dictionary in eng.state["tiles"]:
			if bool(t["damaged"]):
				hits["player" if t["rail_owner"] == "player" else "ai"] += 1
	assert_gt(hits["ai"], 0, "AI 선로도 피해를 입는다")
	assert_gt(hits["player"], 0)


func test_dates_never_show_month_13() -> void:
	var eng: TycoonEngine = WorldFixture.create_era3_world()
	for _i: int in range(300 * 14):
		eng.step_tick()
		if int(eng.state["month"]) < 1 or int(eng.state["month"]) > 12:
			fail_test("잘못된 달")
			return
	for n: Dictionary in eng.state["news"]:
		assert_false(String(n["date"]).ends_with(".13"), n["date"])


func test_first_line_can_be_opened_with_one_command() -> void:
	var eng := TycoonEngine.new({"seed": 202604, "start_era": 1, "ai_count": 0})
	var best: Dictionary = AiSystem.rank_pairs(eng, "player", "rail")[0]
	var opts: Dictionary = {"mode": "rail", "from": best["a"], "to": best["b"]}
	var q: Dictionary = LinePlanner.quote(eng, "player", opts)
	assert_true(q["valid"], Msg.text(q["code"], q["args"]))
	assert_gt(int(q["net"]), 0, "추천 노선은 흑자로 예상된다")
	var cash: int = eng.get_player()["cash"]
	opts["type"] = "BUILD_LINE"
	var res: Dictionary = eng.dispatch(opts)
	assert_true(res["ok"], res["message"])
	assert_eq(int(eng.get_player()["cash"]), cash - int(q["total_cost"]), "견적과 실제 비용이 같다")
	assert_eq((eng.state["routes"] as Array).size(), 1)
	assert_eq((eng.state["vehicles"] as Array).size(), int(q["count"]))
	WorldFixture.run(eng, 20)
	assert_eq(int(eng.state["goal_index"]), 1, "첫 목표가 달성된다")


func test_line_estimate_is_close_to_what_happens() -> void:
	var eng: TycoonEngine = WorldFixture.flat_world([Vector2i(4, 9), Vector2i(16, 9)])
	var opts: Dictionary = {"type": "BUILD_LINE", "mode": "rail", "from": Vector2i(4, 9), "to": Vector2i(16, 9)}
	var q: Dictionary = LinePlanner.quote(eng, "player", opts)
	eng.dispatch(opts)
	WorldFixture.run(eng, 300 * 6)
	var earned: int = 0
	for _i: int in range(6):
		eng.state["subsidies"] = []  # 보조금은 견적에 들어가지 않는다
		WorldFixture.run(eng, 300)
		earned += int(eng.get_player()["report"]["rev"])
	var monthly: float = float(earned) / 6.0
	gut.p("예상 %d · 실제 %d" % [int(q["rev"]), int(monthly)])
	assert_between(monthly / float(q["rev"]), 0.6, 1.6, "예상 월 매출이 실제와 크게 어긋나지 않는다")


func test_undo_right_after_opening_a_line_gives_everything_back() -> void:
	var eng: TycoonEngine = WorldFixture.flat_world([Vector2i(4, 9), Vector2i(16, 9)])
	var cash: int = eng.get_player()["cash"]
	eng.dispatch({"type": "BUILD_LINE", "mode": "rail", "from": Vector2i(4, 9), "to": Vector2i(16, 9)})
	assert_lt(int(eng.get_player()["cash"]), cash)
	assert_true(eng.dispatch({"type": "UNDO"})["ok"])
	assert_eq(int(eng.get_player()["cash"]), cash, "바로 되돌리면 전액 돌아온다")
	assert_eq((eng.state["routes"] as Array).size() + (eng.state["vehicles"] as Array).size() + (eng.state["stations"] as Array).size(), 0)


func test_same_seed_and_commands_give_the_same_world() -> void:
	for sd: int in range(10):
		var hashes: Array = []
		for _k: int in range(2):
			var eng := TycoonEngine.new({"seed": 1000 + sd, "start_era": 1 + sd % 5, "ai_count": 3, "ai_difficulty": "aggressive"})
			var pairs: Array = AiSystem.rank_pairs(eng, "player", "rail")
			if not pairs.is_empty():
				eng.dispatch({"type": "BUILD_LINE", "mode": "rail", "from": pairs[0]["a"], "to": pairs[0]["b"]})
			WorldFixture.run(eng, 1500)
			hashes.append(eng.state_hash())
		assert_eq(hashes[0], hashes[1], "시드 %d" % (1000 + sd))


# 경쟁사 성격: 살아 있는 경쟁사만 일을 걸고, 고른 답을 기억하며, 글자가 빠진 일이 없다
func test_rivals_offer_remember_and_speak() -> void:
	for d: Dictionary in GameData.DILEMMAS:
		for key: String in ["DIL_%s_T" % d["id"], "DIL_%s_B" % d["id"]] + (d["choices"] as Array).map(func(c: Dictionary) -> String: return "DIL_%s_%s" % [d["id"], String(c["id"]).to_upper()]):
			assert_ne(Msg.text(key), key, "번역 없음: " + key)
	for p: String in RivalSystem.PERSONA:
		var who: String = RivalSystem.PERSONA[p]["who"]
		assert_true(Cast.PEOPLE.has(who) and Portrait.LOOK.has(who), who)
		for line: String in ["PASSED", "BACK", "WARM", "COLD", "PLAIN"]:
			var key: String = "RSAY_%s_%s" % [who.to_upper(), line]
			assert_ne(Msg.text(key), key, "번역 없음: " + key)
	var eng: TycoonEngine = WorldFixture.create_connected_rail_world()["engine"]
	var crane: Dictionary = RivalSystem.active_rival(eng, "rail_baron")
	assert_false(crane.is_empty(), "첫 경쟁사는 철도왕")
	EventSystem.offer_dilemma(eng, "YARD")
	eng.dispatch({"type": "RESOLVE_DILEMMA", "choice_id": "share"})
	assert_eq(int(crane["mood"]), 1, "도와준 일을 기억한다")
	crane["active"] = false
	var seen: Dictionary = {}
	for i: int in range(60):
		eng.state["active_dilemma"] = {}
		EventSystem._offer_next(eng)
		var got: Dictionary = eng.state["active_dilemma"]
		assert_ne(String(got.get("persona", "")), "rail_baron", "망한 회사는 말을 걸지 않는다")
		seen[got["id"]] = true
	assert_gte(seen.size(), 14, "여러 가지 일이 고루 나온다")


# 사건 60개: 겹치는 이름이 없고, 시대마다 나올 것이 있으며, 우주 이야기는 우주에서만 나온다
func test_dilemma_catalogue() -> void:
	var ids: Dictionary = {}
	var eras: Dictionary = {}
	for d: Dictionary in GameData.DILEMMAS:
		assert_false(ids.has(d["id"]), "겹치는 사건 %s" % d["id"])
		ids[d["id"]] = d
		eras[int(d.get("era", 1))] = int(eras.get(int(d.get("era", 1)), 0)) + 1
		assert_between((d["choices"] as Array).size(), 2, 3)
		for c: Dictionary in d["choices"]:
			for part: String in ["_T", "_B", "_" + String(c["id"]).to_upper()]:
				var key: String = "DIL_" + String(d["id"]) + part
				assert_ne(tr(key), key, key)
	assert_gte(ids.size(), 60)
	for e: int in range(1, 6):
		assert_gte(int(eras.get(e, 0)), 5, "시대 %d" % e)
	var eng := TycoonEngine.new({"seed": 5, "width": 60, "height": 60, "ai_count": 0})
	eng.state["era"] = 5
	for _i: int in range(80):
		EventSystem._offer_next(eng)
		assert_false((ids[eng.state["recent_dilemmas"][-1]] as Dictionary).has("space"), "지구에서 우주 사건이 나왔다")
