extends GutTest

# 임무를 마친 회사로 다음 임무를 잇는다: 노선이 남고, 과제는 더 높고, 쌓이는 과제는 새로 센다


func test_company_carries_over_and_goals_rise() -> void:
	var eng := TycoonEngine.new()
	eng.new_game(Campaign.config_of(Campaign.find("m01")).merged({"width": 150, "height": 150}))
	var p: Dictionary = AiSystem.rank_pairs(eng, "player", "rail")[0]
	assert_true(eng.dispatch({"type": "BUILD_LINE", "mode": "rail", "from": p["a"], "to": p["b"]})["ok"])
	assert_false(Carry.can(eng, Campaign.find("m02")), "하던 임무를 마치기 전에는 이을 수 없다")
	eng.state["mission"]["medal"] = "gold"
	eng.state["tick"] = 300 * 8
	eng.get_player()["by_cargo"] = {"coal": 5000}
	eng.get_player()["report"]["net"] = 200000
	var cash: int = int(eng.get_player()["cash"])
	assert_true(eng.dispatch({"type": "NEXT_MISSION", "mission": "m02"})["ok"])
	assert_eq((eng.state["routes"] as Array).size(), 1, "노선이 남는다")
	assert_gt(int(eng.get_player()["cash"]), cash)
	var m: Dictionary = MissionSystem.current(eng)
	for i: int in range(3):
		assert_gt(int(m["goals"][i][1]), int(Campaign.find("m02")["goals"][i][1]))
		assert_eq(int(MissionSystem.goal_state(eng, m, i)["now"]), 0, "이제부터 센다")
	assert_eq(MissionSystem.months(eng), 0)
	assert_eq(MissionSystem.medal_now(eng, m), "gold")
	# 과제를 채우면 끝난다
	eng.get_player()["by_cargo"] = {"coal": 99999, "iron": 99999, "steel": 99999}
	MissionSystem.check(eng)
	assert_eq(eng.state["mission"]["medal"], "gold")


func test_every_campaign_step_has_reachable_kind_of_goals() -> void:
	var eng := TycoonEngine.new()
	eng.new_game(Campaign.config_of(Campaign.find("m01")).merged({"width": 150, "height": 150}))
	eng.state["mission"]["medal"] = "gold"
	eng.get_player()["is_public"] = true
	for m: Dictionary in Campaign.MISSIONS:
		if not Carry.can(eng, m):
			continue
		var goals: Array = Carry.raised(eng, m)
		assert_gt(goals.size(), 0, m["id"])
		for g: Array in goals:
			assert_ne(String(g[0]), "public", "이미 이룬 일은 다시 시키지 않는다")
			assert_gt(int(g[1]), 0)


func test_save_keeps_raised_goals() -> void:
	var eng := TycoonEngine.new()
	eng.new_game(Campaign.config_of(Campaign.find("m01")).merged({"width": 150, "height": 150}))
	eng.state["mission"]["medal"] = "gold"
	eng.dispatch({"type": "NEXT_MISSION", "mission": "m02"})
	var goals: String = str(MissionSystem.current(eng)["goals"])
	assert_true(eng.save_to_file("user://carry_test.save")["ok"])
	var back := TycoonEngine.new()
	assert_true(back.load_from_file("user://carry_test.save")["ok"])
	assert_eq(str(MissionSystem.current(back)["goals"]), goals)
