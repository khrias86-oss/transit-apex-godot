extends GutTest

# 지역 신문: 석 달에 한 장, 겹치지 않는 기사, 저장해도 그대로


func _run(ticks: int) -> TycoonEngine:
	var eng := TycoonEngine.new({"seed": 9, "width": 80, "height": 80, "ai_count": 1})
	eng.get_player()["cash"] = 3000000
	for p: Dictionary in AiSystem.rank_pairs(eng, "player", "road").slice(0, 1):
		eng.dispatch({"type": "BUILD_LINE", "mode": "road", "from": p["a"], "to": p["b"]})
	for _i: int in range(ticks):
		eng.step_tick()
	return eng


func test_paper_comes_every_quarter() -> void:
	var eng: TycoonEngine = _run(300 * 12 + 10)
	var d: Dictionary = Ext.data(eng, "press")
	assert_between((d["issues"] as Array).size(), 3, 4)
	var first: Dictionary = (d["issues"] as Array)[-1]
	assert_eq(first["items"][0]["when"], "first_road", "첫 노선이 첫 신문의 머리기사")
	var seen: Dictionary = {}
	for issue: Dictionary in d["issues"]:
		assert_gte((issue["items"] as Array).size(), 3)
		for it: Dictionary in issue["items"]:
			assert_false(seen.has(it["id"]), "되풀이된 기사 %s" % it["id"])
			seen[it["id"]] = true
			for part: String in Newspaper.story(eng, it):
				assert_ne(part, "")
				assert_false(part.contains("{"), part)


func test_same_seed_same_paper() -> void:
	assert_eq(str(Ext.data(_run(1900), "press")), str(Ext.data(_run(1900), "press")))


func test_long_run_never_runs_dry() -> void:
	var eng: TycoonEngine = _run(10)
	for i: int in range(60):
		eng.state["tick"] = int(eng.state["tick"]) + 900
		Ext.MODULES["press"].month(eng)
	var d: Dictionary = Ext.data(eng, "press")
	assert_eq((d["issues"] as Array).size(), 12)
	assert_gte(int(d["no"]), 59)
