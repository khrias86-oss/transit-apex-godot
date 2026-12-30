extends GutTest

# 달리는 버스는 앞 버스를 뚫고 지나가지 않는다. 그래도 길이 막혀 멈추지는 않는다


func test_buses_keep_apart_and_keep_moving() -> void:
	var eng: TycoonEngine = WorldFixture.flat_world([Vector2i(3, 9), Vector2i(23, 9)], [], 3)
	eng.get_player()["cash"] = 90000000
	var res: Dictionary = eng.dispatch({"type": "BUILD_LINE", "mode": "road", "from": Vector2i(3, 9), "to": Vector2i(23, 9), "count": 1})
	assert_true(res["ok"], str(res))
	var rid: String = eng.state["routes"][0]["id"]
	var slow: String = eng.state["vehicles"][0]["spec_id"]
	for _i: int in range(4):
		eng.dispatch({"type": "BUY_VEHICLE", "route_id": rid, "spec_id": slow})
	eng.state["vehicles"][0]["speed"] = float(eng.state["vehicles"][0]["speed"]) * 0.5
	var close: int = 0
	var trips: Dictionary = {}
	for t: int in range(4000):
		eng.step_tick()
		if t < 600:
			continue
		var list: Array = eng.state["vehicles"]
		for i: int in range(list.size()):
			if list[i]["state"] == "loading":
				trips["%s%d" % [list[i]["id"], int(list[i]["path_index"])]] = true
			for j: int in range(i):
				var a: Dictionary = list[i]
				var b: Dictionary = list[j]
				if a["state"] == "moving" and b["state"] == "moving" and a["direction"] == b["direction"] and float(a["v"]) > 0.6 and float(b["v"]) > 0.6 and Vector2(a["x"], a["y"]).distance_to(Vector2(b["x"], b["y"])) < 0.6:
					close += 1
	assert_lt(close, 120, "빠르게 달리며 겹친 틱 %d" % close)
	assert_eq(trips.size(), 10, "다섯 대 모두 두 끝에 닿았다")
