extends GutTest

# 외전 임무 20편: 형식, 목표 종류, 여는 차례


func test_format_matches_the_campaign() -> void:
	var kinds: Dictionary = {}
	for m: Dictionary in Campaign.MISSIONS:
		for g: Array in m["goals"]:
			kinds[g[0]] = true
	var ids: Dictionary = {}
	var seeds: Dictionary = {}
	for m: Dictionary in SideStories.MISSIONS:
		assert_false(ids.has(m["id"]) or seeds.has(m["seed"]), m["id"])
		ids[m["id"]] = true
		seeds[m["seed"]] = true
		assert_true(Lands.LIST.has(m["map"]))
		assert_lt(int(m["gold"]), int(m["silver"]))
		for g: Array in m["goals"]:
			assert_true(kinds.has(g[0]), "%s %s" % [m["id"], g[0]])
			if g[0] == "cargo":
				assert_true(GameData.CARGOS.has(g[2]))
		for part: String in ["talk", "mid", "done"]:
			assert_gte((m[part] as Array).size(), 1)
			for line: Array in m[part]:
				assert_true(Cast.PEOPLE.has(line[0]), "%s %s" % [m["id"], line[0]])
				assert_ne(line[1]["ko"], "")
				assert_ne(line[1]["en"], "")
	assert_eq(ids.size(), 20)


func test_side_stories_open_after_two_missions() -> void:
	var keep: Dictionary = Career.d.duplicate(true)
	Career.d["medals"] = {}
	Career.d["sides"] = {}
	assert_false(Career.unlocked("s01"))
	Career.d["medals"] = {"m01": "gold", "m02": "bronze"}
	assert_true(Career.unlocked("s01"))
	assert_false(Career.unlocked("s02"))
	assert_false(Career.unlocked("s05"))
	Career.d["sides"] = {"s01": "silver"}
	assert_true(Career.unlocked("s02"))
	assert_eq(Career.medal_of("s01"), "silver")
	Career.d = keep


func test_every_side_story_starts() -> void:
	for m: Dictionary in SideStories.MISSIONS:
		var eng := TycoonEngine.new(Campaign.config_of(m))
		assert_eq(eng.state["mission"]["id"], m["id"])
		assert_eq(int(eng.get_player()["cash"]), int(m["cash"]))
