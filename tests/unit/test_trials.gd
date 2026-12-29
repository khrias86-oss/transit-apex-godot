extends GutTest

# 도전 과제: 번호가 같으면 문제도 같고, 어떤 번호도 말이 되고, 조건이 실제로 걸린다


func test_same_number_is_the_same_problem_and_all_are_sane() -> void:
	var seen: Dictionary = {}
	var lands: Dictionary = {}
	for n: int in range(1, 401):
		var a: Dictionary = Trials.make(n).duplicate(true)
		Trials._made.clear()
		assert_eq_deep(a, Trials.make(n))
		var ban: Array = (a["rules"] as Dictionary).get("ban", [])
		var kinds: Dictionary = {}
		for g: Array in a["goals"]:
			kinds[String(g[0]) + (String(g[2]) if g.size() > 2 else "")] = true
			assert_gt(int(g[1]), 0)
			if g[0] == "mode":
				assert_false(ban.has(g[2]), "%d: 금지한 수단이 목표다" % n)
			if g[0] in ["trains", "double", "tunnels"]:
				assert_false(ban.has("rail"), str(n))
		assert_eq(kinds.size(), 3, str(n))
		assert_gt(int(a["silver"]), int(a["gold"]))
		seen[a["twist"]] = true
		lands[a["map"]] = true
	assert_eq(seen.size(), Trials.TWISTS.size())
	assert_eq(lands.size(), Lands.LIST.size())


func test_the_daily_number_changes_at_midnight() -> void:
	assert_eq(Trials.today(1767225600), Trials.DAILY_BASE)
	assert_eq(Trials.today(1767225600 + 86399), Trials.DAILY_BASE)
	assert_eq(Trials.today(1767225600 + 86400), Trials.DAILY_BASE + 1)


func test_banned_modes_are_refused_for_the_player_only() -> void:
	var n: int = 1
	while Trials.make(n)["twist"] != "wheels":
		n += 1
	var eng := TycoonEngine.new(Campaign.config_of(Trials.make(n)))
	assert_eq(eng.dispatch({"type": "BUILD_STATION", "kind": "rail", "x": 5, "y": 5})["code"], "ERR_BANNED")
	assert_eq(eng.dispatch({"type": "BUILD_LINE", "mode": "rail", "from": Vector2i(5, 5), "to": Vector2i(12, 5)})["code"], "ERR_BANNED")
	assert_ne(eng.dispatch({"type": "BUILD_STATION", "kind": "road", "x": 5, "y": 5})["code"], "ERR_BANNED")
	assert_false(Trials.banned(eng, "ai_1", "rail"))


func test_trial_medals_do_not_count_as_campaign_medals() -> void:
	Career.d = Career.FRESH.duplicate(true)
	Career.path = "user://t_trials.save"
	var got: Dictionary = Career.finish_mission("c3", "gold")
	assert_gt(int(got["xp"]), 0)
	assert_eq((Career.d["medals"] as Dictionary).size(), 0)
	assert_eq(int(Career.finish_mission("c3", "gold")["xp"]), 0, "같은 메달로 경험을 또 받으면 안 된다")
