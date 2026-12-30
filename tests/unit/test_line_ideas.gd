extends GutTest

# 추천 노선은 가진 돈으로 지을 수 있고 돈을 벌어야 한다

func test_ideas_are_affordable_and_profitable() -> void:
	for plan: Array in [["balanced", 1], ["desert", 2], ["archipelago", 1], ["moon", 5]]:
		var eng := TycoonEngine.new({"seed": 77, "preset": plan[0], "width": 150, "height": 150, "start_era": plan[1], "ai_count": 1})
		var t0: int = Time.get_ticks_msec()
		var ideas: Array = LineIdeas.top(eng)
		gut.p("%s 추천 %d개 %dms %s" % [plan[0], ideas.size(), Time.get_ticks_msec() - t0, ideas.map(func(f: Dictionary) -> String: return "%s %s-%s %d개월" % [f["mode"], f["a"], f["b"], f["payback"]])])
		assert_gt(ideas.size(), 0, plan[0])
		for f: Dictionary in ideas:
			assert_lte(int(f["cost"]), int(eng.get_player()["cash"]))
			assert_gt(int(f["net"]), 0)
		var best: Dictionary = ideas[0]
		assert_true(eng.dispatch({"type": "BUILD_LINE", "mode": "road" if best["mode"] == "truck" else best["mode"], "from": best["from"], "to": best["to"]})["ok"], "권한 노선은 바로 지을 수 있다")
