extends GutTest

# 활주로와 항구 앞: 한 번에 한 대만 드나들고, 짐을 다루는 차는 저마다 다른 자리에 선다


func _busy(mode: String, seed_no: int, preset: String) -> TycoonEngine:
	var eng := TycoonEngine.new()
	eng.new_game({"seed": seed_no, "preset": preset, "width": 150, "height": 150, "start_era": 2, "ai_count": 0})
	eng.get_player()["cash"] = 900000000
	var made: int = 0
	for p: Dictionary in AiSystem.rank_pairs(eng, "player", mode):
		if made < 4 and eng.dispatch({"type": "BUILD_LINE", "mode": mode, "from": p["a"], "to": p["b"], "count": 4})["ok"]:
			made += 1
	assert_gt(made, 1, mode)
	return eng


func test_one_at_a_time_and_no_shared_berth() -> void:
	for m: Array in [["air", 77, "balanced"], ["sea", 31, "archipelago"]]:
		var eng: TycoonEngine = _busy(m[0], m[1], m[2])
		var trips: int = 0
		for _t: int in range(3000):
			eng.step_tick()
			var lane: Dictionary = {}
			var berth: Dictionary = {}
			for v: Dictionary in eng.state["vehicles"]:
				var route: Dictionary = eng._find_route(v["route_id"])
				if v.get("lane", "") != "":
					if lane.has(v["lane"]):
						assert_false(true, "%s 한 물길에 둘: %s %s" % [m[0], lane[v["lane"]], v["id"]])
						return
					lane[v["lane"]] = v["id"]
				if v["state"] == "loading" and int(v.get("berth", -1)) >= 0:
					var k: String = "%s/%d" % [Terminals._stop_station(route, int(v["path_index"])), int(v["berth"])]
					if berth.has(k):
						assert_false(true, "%s 한 자리에 둘 %s" % [m[0], k])
						return
					berth[k] = true
		trips = int(eng.get_player()["lifetime_delivered"])
		gut.p("%s 나른 양 %d" % [m[0], trips])
		assert_gt(trips, 300, "막히지 않고 다닌다")
		# 아주 오래 서 있는 차가 없다
		for v: Dictionary in eng.state["vehicles"]:
			assert_lt(int(v.get("ready", 0)), 400, "%s 떠나지 못함" % v["id"])
