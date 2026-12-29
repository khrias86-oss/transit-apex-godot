extends GutTest

# 캠페인·업적·수집첩·경력


func before_all() -> void:
	Career.path = "user://t_career.save"
	Career.load_file()


func after_all() -> void:
	DirAccess.remove_absolute("user://t_career.save")
	Career.path = "user://career.save"


func test_every_mission_is_well_formed() -> void:
	var seen: Dictionary = {}
	for m: Dictionary in Campaign.MISSIONS:
		assert_false(seen.has(m["id"]))
		seen[m["id"]] = true
		assert_lt(int(m["gold"]), int(m["silver"]))
		for key: String in ["title", "brief"]:
			for lang: String in ["ko", "en"]:
				assert_ne(String(m[key].get(lang, "")), "", "%s %s %s" % [m["id"], key, lang])
		for part: String in ["talk", "mid", "done"]:
			for line: Array in m[part]:
				assert_true(Cast.PEOPLE.has(line[0]), "%s: 없는 인물 %s" % [m["id"], line[0]])
				assert_ne(String(line[1].get("ko", "")), "")
				assert_ne(String(line[1].get("en", "")), "")
	assert_eq(Campaign.MISSIONS.size(), 20)


func test_goals_use_known_measures_and_real_cargo() -> void:
	var eng := TycoonEngine.new({"seed": 1, "ai_count": 0})
	var src: String = FileAccess.get_file_as_string("res://scripts/engine/goal_system.gd")
	for m: Dictionary in Campaign.MISSIONS:
		for g: Array in m["goals"]:
			assert_true(src.contains("\"%s\"" % g[0]), "%s: 잣대가 없는 목표 %s" % [m["id"], g[0]])
			if g[0] == "cargo":
				assert_true(GameData.CARGOS.has(g[2]), "%s: 없는 화물 %s" % [m["id"], g[2]])
			assert_typeof(GoalSystem.measure(eng, g[0], g[2] if g.size() > 2 else ""), TYPE_INT)


func test_mission_completes_with_a_medal() -> void:
	var eng := TycoonEngine.new(Campaign.config_of(Campaign.find("m01")))
	watch_signals(eng)
	assert_eq(int(eng.get_player()["cash"]), 900000)
	eng.get_player()["lifetime_delivered"] = 300
	GoalSystem.check(eng)
	assert_signal_emitted(eng, "mission_step")
	eng.get_player()["report"] = {"net": 12000}
	eng.state["vehicles"] = [{"owner_id": "player", "route_id": "x", "mode": "rail", "spec_id": "rail_steam_1"}]
	GoalSystem.check(eng)
	assert_signal_emitted(eng, "mission_done")
	assert_eq(String(eng.state["mission"]["medal"]), "gold")


func test_medals_unlock_and_only_improve() -> void:
	assert_true(Career.unlocked("m01"))
	assert_true(Career.unlocked("m02"), "한 편은 건너뛸 수 있다")
	assert_false(Career.unlocked("m03"))
	var a: Dictionary = Career.finish_mission("m01", "silver")
	assert_gt(int(a["xp"]), 0)
	assert_eq(int(Career.finish_mission("m01", "bronze")["xp"]), 0)
	assert_eq(String(Career.d["medals"]["m01"]), "silver")
	assert_gt(int(Career.finish_mission("m01", "gold")["xp"]), 0)
	assert_true(Career.unlocked("m03"))
	Career.load_file()
	assert_eq(String(Career.d["medals"]["m01"]), "gold", "저장된다")


func test_there_are_over_a_hundred_badges_and_cards() -> void:
	var ids: Dictionary = {}
	for b: Dictionary in Badges.all():
		ids[b["id"]] = true
		assert_ne(Badges.describe(b), "")
	assert_eq(ids.size(), Badges.all().size())
	gut.p("업적 %d개, 수집 카드 %d장" % [ids.size(), Album.all().size()])
	assert_gt(ids.size(), 99)
	assert_gt(Album.all().size(), 90)


func test_playing_earns_badges_and_cards_once() -> void:
	var eng: TycoonEngine = WorldFixture.flat_world([Vector2i(5, 5), Vector2i(18, 5)])
	assert_true(eng.dispatch({"type": "BUILD_LINE", "mode": "rail", "from": Vector2i(5, 5), "to": Vector2i(18, 5)})["ok"])
	WorldFixture.run(eng, 2500)
	var got: Dictionary = Career.observe(eng)
	assert_true((got["cards"] as Array).any(func(c: Dictionary) -> bool: return c["set"] == "vehicle"))
	assert_true((got["badges"] as Array).any(func(b: Dictionary) -> bool: return b["id"] == "towns_1"))
	assert_eq((Career.observe(eng)["cards"] as Array).size(), 0)


func test_perks_change_costs_only_for_the_player() -> void:
	var a: TycoonEngine = TycoonEngine.new({"seed": 5, "perks": ["mason"]})
	var b: TycoonEngine = TycoonEngine.new({"seed": 5})
	var pts: Array = [Vector2i(5, 5), Vector2i(9, 9)]
	var qa: Dictionary = BuildSystem.quote_path(a, "player", "rail", pts, "balanced", false)
	var qb: Dictionary = BuildSystem.quote_path(b, "player", "rail", pts, "balanced", false)
	assert_almost_eq(float(qa["total_cost"]), float(qb["total_cost"]) * 0.93, 2.0)
	assert_eq(int(BuildSystem.quote_path(a, "ai_1", "rail", pts, "balanced", false)["total_cost"]), int(qb["total_cost"]))
