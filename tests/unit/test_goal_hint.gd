extends GutTest

# 모든 임무의 화물 목표에 대해, 이으라고 알려 주는 두 곳이 정말로 그 화물을 나르는 짝인지 본다

func test_every_cargo_goal_points_at_a_real_pair() -> void:
	for m: Dictionary in Campaign.MISSIONS + Array(SideStories.MISSIONS):
		var eng := TycoonEngine.new(Campaign.config_of(m).merged({"width": 150, "height": 150}, true))
		for g: Array in m["goals"]:
			if g[0] != "cargo" or g[2] in ["passengers", "mail"]:
				continue
			var w: Dictionary = GoalHint.of(eng, "cargo", g[2])
			assert_false(w.is_empty(), "%s %s: 이을 곳이 없다" % [m["id"], g[2]])
			if w.is_empty() or w["cargo"] == "":
				fail_test("%s %s: 화물 짝을 못 찾음" % [m["id"], g[2]])
				continue
			var gives: bool = (eng.state["industries"] as Array).any(func(i: Dictionary) -> bool: return Vector2i(i["x"], i["y"]) == w["from"] and (i["produces"] as Array).has(w["cargo"]))
			assert_true(gives, "%s: 핀 1에서 %s가 나온다" % [m["id"], w["cargo"]])
