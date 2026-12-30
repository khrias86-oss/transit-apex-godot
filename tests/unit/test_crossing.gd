extends GutTest

# 건널목: 열차와 트럭이 같은 칸에 함께 있으면 안 된다

func test_trucks_wait_for_trains() -> void:
	var both: int = 0
	var gates: int = 0
	var waits: int = 0
	var moved: int = 0
	for seed_no: int in [31, 501, 77, 12, 204]:
		var eng := TycoonEngine.new()
		eng.new_game({"seed": seed_no, "preset": "delta" if seed_no == 31 else "balanced", "width": 150, "height": 150, "start_era": 3, "ai_count": 0})
		eng.get_player()["cash"] = 900000000
		for mode: String in ["rail", "truck", "road"]:
			var left: int = 14
			for p: Dictionary in AiSystem.rank_pairs(eng, "player", mode):
				if left <= 0:
					break
				if eng.dispatch({"type": "BUILD_LINE", "mode": mode, "from": p["a"], "to": p["b"], "count": 4})["ok"]:
					left -= 1
		for _i: int in range(2400):
			eng.step_tick()
			var on: Dictionary = {}
			for v: Dictionary in eng.state["vehicles"]:
				if v["mode"] == "road":
					var id: int = roundi(v["y"]) * 150 + roundi(v["x"])
					if eng.crossings.has(id):
						on[id] = true
					waits += 1 if v.has("gate") else 0
			for id: int in on:
				both += 1 if int(eng.shut.get(id, 0)) == 2 else 0
		gates += eng.crossings.size()
		moved += int(eng.get_player()["lifetime_delivered"])
	gut.p("건널목 %d곳, 기다린 틱 %d, 함께 있던 틱 %d, 나른 양 %d" % [gates, waits, both, moved])
	assert_gt(gates, 0)
	assert_gt(waits, 0, "실제로 멈춘 적이 있어야 시험이 뜻이 있다")
	assert_lt(both, waits / 20 + 5, "열차가 지나는 칸에 차가 함께 있지 않다")
