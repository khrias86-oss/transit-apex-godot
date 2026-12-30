extends GutTest

# 막힌 열차 풀기: 달리는 중에 교행길을 덧놓아도 영영 멈추지 않고, 사용자가 직접 물리거나 되돌릴 수 있다


func _fork(seed_n: int) -> TycoonEngine:
	seed(seed_n)
	var a := Vector2i(3, 10)
	var b := Vector2i(23, 10)
	var c := Vector2i(14, 22)
	var eng: TycoonEngine = WorldFixture.flat_world([Vector2i(3, 9), Vector2i(23, 9), Vector2i(14, 23)], [], 3)
	eng.get_player()["cash"] = 90000000
	var ids: Array = [WorldFixture.build_station(eng, a), WorldFixture.build_station(eng, b), WorldFixture.build_station(eng, c)]
	eng.dispatch({"type": "BUILD_PATH", "mode": "rail", "from": a, "to": b, "strategy": "manual", "double": false})
	eng.dispatch({"type": "BUILD_PATH", "mode": "rail", "from": Vector2i(14, 10), "to": c, "strategy": "manual", "double": false})
	var r1: String = eng.dispatch({"type": "CREATE_ROUTE", "mode": "rail", "station_ids": [ids[0], ids[1]]})["route_id"]
	var r2: String = eng.dispatch({"type": "CREATE_ROUTE", "mode": "rail", "station_ids": [ids[0], ids[2]]})["route_id"]
	for r: String in [r1, r2, r1, r2, r1]:
		assert_true(eng.dispatch({"type": "BUY_VEHICLE", "route_id": r, "spec_id": "rail_steam_1", "cars": randi_range(3, 12)})["ok"])
		WorldFixture.run(eng, randi_range(20, 200))
	return eng


func test_adding_loops_under_running_trains_never_jams_for_good() -> void:
	for seed_n: int in range(12):
		var eng: TycoonEngine = _fork(seed_n)
		for _k: int in range(3):
			WorldFixture.run(eng, randi_range(50, 600))
			var x: int = randi_range(4, 19)
			eng.dispatch({"type": "BUILD_PATH", "mode": "rail", "from": Vector2i(x, 10), "to": Vector2i(mini(22, x + randi_range(2, 9)), 10), "strategy": "manual", "double": true})
			if randf() < 0.4:
				eng.dispatch({"type": "UNDO"})
		# 아무 열차도 자리가 바뀌지 않은 채 흐른 시간. 이것이 길면 노선 전체가 멈춘 것이다
		var still: int = 0
		var frozen: int = 0
		var last: String = ""
		# 한 대가 차례를 끝없이 못 받는 일도 없어야 한다
		var starved: int = 0
		for _i: int in range(4000):
			eng.step_tick()
			var now: String = ""
			for v: Dictionary in eng.state["vehicles"]:
				now += "%s%s " % [v["path_index"], v["state"]]
				starved = maxi(starved, int(v["waited"]))
			still = still + 1 if now == last else 0
			last = now
			frozen = maxi(frozen, still)
		assert_lt(frozen, 600, "씨앗 %d: 모두 멈춰 있던 시간 %d틱" % [seed_n, frozen])
		assert_lt(starved, 3600, "씨앗 %d: 한 대가 기다린 시간 %d틱" % [seed_n, starved])


func _on_the_way(eng: TycoonEngine) -> Dictionary:
	for _i: int in range(2000):
		eng.step_tick()
		for v: Dictionary in eng.state["vehicles"]:
			var r: Dictionary = eng._find_route(v["route_id"])
			if v["state"] == "moving" and not (r["stops"] as Array).has(int(v["path_index"])) and absi(int(v["path_index"]) - int(r["stops"][0])) > 5:
				return v
	return {}


func test_player_can_back_a_train_up() -> void:
	var eng: TycoonEngine = _fork(3)
	var v: Dictionary = _on_the_way(eng)
	var loads: int = OpsSystem.load_total(v)
	var from: int = int(v["path_index"])
	var dir: int = int(v["direction"])
	assert_true(eng.dispatch({"type": "TRAIN_BACK", "vehicle_id": v["id"]})["ok"])
	assert_eq((v["body"] as Array).size(), 0, "물러나는 동안 선로를 맡지 않는다")
	WorldFixture.run(eng, 20)
	assert_true((int(v["path_index"]) - from) * dir <= 0, "앞으로 가지 않는다")
	for _i: int in range(600):
		eng.step_tick()
		if v["state"] != "backing":
			break
	assert_eq(v["state"], "loading", "뒤 역에 닿아 다시 짐을 싣는다")
	assert_eq(OpsSystem.load_total(v), loads, "실은 짐은 그대로다")


func test_player_can_return_a_train_and_a_whole_line() -> void:
	var eng: TycoonEngine = _fork(5)
	var v: Dictionary = _on_the_way(eng)
	assert_true(eng.dispatch({"type": "TRAIN_HOME", "vehicle_id": v["id"]})["ok"])
	assert_eq(v["state"], "loading")
	v = _on_the_way(eng)
	assert_true(eng.dispatch({"type": "LINE_HOME", "route_id": v["route_id"]})["ok"])
	for u: Dictionary in eng.state["vehicles"]:
		if u["route_id"] == v["route_id"]:
			assert_eq(u["state"], "loading")


func test_rivals_trains_are_off_limits() -> void:
	var eng: TycoonEngine = _fork(6)
	var v: Dictionary = _on_the_way(eng)
	v["owner_id"] = "ai_x"
	assert_false(eng.dispatch({"type": "TRAIN_BACK", "vehicle_id": v["id"]})["ok"])
	assert_false(eng.dispatch({"type": "TRAIN_HOME", "vehicle_id": v["id"]})["ok"])
