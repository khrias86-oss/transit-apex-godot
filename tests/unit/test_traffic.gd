extends GutTest

# 단선 점유와 교행 (S-02 1차): 부딪히지 않고, 멈춰 서지 않고, 복선이 수송량을 늘린다

const A := Vector2i(3, 10)
const B := Vector2i(23, 10)


func _line(trains: int, loop_from: int = -1, loop_to: int = -1, all_double: bool = false) -> TycoonEngine:
	var eng: TycoonEngine = WorldFixture.flat_world([Vector2i(3, 9), Vector2i(23, 9)], [], 3)
	var ids: Array = [WorldFixture.build_station(eng, A), WorldFixture.build_station(eng, B)]
	eng.dispatch({"type": "BUILD_PATH", "mode": "rail", "from": A, "to": B, "strategy": "manual", "double": all_double})
	if loop_from >= 0:
		eng.dispatch({"type": "BUILD_PATH", "mode": "rail", "from": Vector2i(loop_from, 10), "to": Vector2i(loop_to, 10), "strategy": "manual", "double": true})
	var rid: String = eng.dispatch({"type": "CREATE_ROUTE", "mode": "rail", "station_ids": ids})["route_id"]
	for _i: int in range(trains):
		assert_true(eng.dispatch({"type": "BUY_VEHICLE", "route_id": rid, "spec_id": "rail_steam_1"})["ok"])
		WorldFixture.run(eng, 45)
	return eng


# 같은 칸, 같은 선로에 두 열차가 있으면 실패
func _assert_no_collision(eng: TycoonEngine) -> bool:
	var used: Dictionary = {}
	for v: Dictionary in eng.state["vehicles"]:
		for key: int in v["body"]:
			if used.has(key):
				return false
			used[key] = v["id"]
	return true


func test_no_collision_and_no_deadlock_over_10000_ticks() -> void:
	var eng: TycoonEngine = _line(4, 11, 15)
	var last_index: Dictionary = {}
	var stuck: Dictionary = {}
	var worst: int = 0
	for _i: int in range(10000):
		eng.step_tick()
		if not _assert_no_collision(eng):
			fail_test("열차 두 대가 같은 선로에 있다 (틱 %d)" % int(eng.state["tick"]))
			return
		for v: Dictionary in eng.state["vehicles"]:
			var at: String = "%d/%s" % [v["path_index"], v["state"]]
			stuck[v["id"]] = int(stuck.get(v["id"], 0)) + 1 if last_index.get(v["id"], "") == at else 0
			last_index[v["id"]] = at
			worst = maxi(worst, stuck[v["id"]])
	assert_lt(worst, 900, "어떤 열차도 90일 넘게 멈춰 있지 않는다(최장 %d틱)" % worst)


func test_opposing_trains_never_share_a_single_track_section() -> void:
	var eng: TycoonEngine = _line(3)
	for _i: int in range(4000):
		eng.step_tick()
		var dirs: Dictionary = {}
		for v: Dictionary in eng.state["vehicles"]:
			if not (v["body"] as Array).is_empty():
				dirs[v["direction"]] = true
		if dirs.size() > 1:
			fail_test("단선에서 마주 달린다 (틱 %d)" % int(eng.state["tick"]))
			return
	pass_test("4,000틱 동안 마주 달린 적 없음")


func test_passing_loop_and_double_track_raise_throughput() -> void:
	var delivered: Array = []
	for cfg: Array in [[4, -1, -1, false], [4, 10, 16, false], [4, -1, -1, true]]:
		var eng: TycoonEngine = _line(cfg[0], cfg[1], cfg[2], cfg[3])
		for t: Dictionary in eng.state["towns"]:
			t["population"] = 40000
		WorldFixture.run(eng, 6000)
		delivered.append(int(eng.get_player()["lifetime_delivered"]))
	gut.p("단선 %d · 교행 구간 %d · 복선 %d" % delivered)
	assert_gt(delivered[1], delivered[0], "교행 구간이 있으면 더 나른다")
	assert_gt(delivered[2], int(delivered[0] * 1.25), "복선은 단선보다 25%% 넘게 더 나른다")


func test_upgrading_to_double_while_trains_run_keeps_them_moving() -> void:
	var eng: TycoonEngine = _line(3)
	WorldFixture.run(eng, 333)
	assert_true(eng.dispatch({"type": "BUILD_PATH", "mode": "rail", "from": A, "to": B, "strategy": "manual", "double": true})["ok"])
	var before: int = eng.get_player()["lifetime_delivered"]
	for _i: int in range(3000):
		eng.step_tick()
		if not _assert_no_collision(eng):
			fail_test("확장 뒤 충돌")
			return
	assert_gt(int(eng.get_player()["lifetime_delivered"]), before + 100)


# '노선' 창의 단추 하나로 달리는 노선을 통째로 복선으로 바꾼다. 값은 견적과 같고, 모자라면 아무것도 안 바뀐다
func test_double_line_command_charges_the_quote_and_keeps_trains_moving() -> void:
	var eng: TycoonEngine = _line(3)
	WorldFixture.run(eng, 333)
	var r: Dictionary = eng.state["routes"][0]
	var q: Dictionary = BuildSystem.quote_double(eng, r)
	assert_gt((q["tiles"] as Array).size(), 0)
	var me: Dictionary = eng.get_player()
	var rich: int = me["cash"]
	me["cash"] = int(q["cost"]) - 1
	assert_false(eng.dispatch({"type": "DOUBLE_LINE", "route_id": r["id"]})["ok"])
	assert_eq((BuildSystem.quote_double(eng, r)["tiles"] as Array).size(), (q["tiles"] as Array).size())
	me["cash"] = rich
	assert_true(eng.dispatch({"type": "DOUBLE_LINE", "route_id": r["id"]})["ok"])
	assert_eq(int(me["cash"]), rich - int(q["cost"]))
	assert_eq(eng.dispatch({"type": "DOUBLE_LINE", "route_id": r["id"]})["code"], "ERR_ALREADY_DOUBLE")
	var before: int = me["lifetime_delivered"]
	for _i: int in range(3000):
		eng.step_tick()
		if not _assert_no_collision(eng):
			fail_test("확장 뒤 충돌")
			return
	assert_gt(int(me["lifetime_delivered"]), before + 100)


# 노선 셋이 단선 간선을 함께 쓰는 복잡한 망에서도 모두 계속 움직인다
func test_shared_trunk_with_three_lines_keeps_flowing() -> void:
	var eng: TycoonEngine = WorldFixture.flat_world([Vector2i(3, 4), Vector2i(3, 16), Vector2i(24, 4), Vector2i(24, 16)], [], 3, 0, 9000000)
	var s: Dictionary = {}
	for p: Vector2i in [Vector2i(3, 5), Vector2i(3, 15), Vector2i(24, 5), Vector2i(24, 15)]:
		s[p] = WorldFixture.build_station(eng, p)
	for leg: Array in [[Vector2i(3, 5), Vector2i(8, 5), Vector2i(8, 10)], [Vector2i(3, 15), Vector2i(8, 15), Vector2i(8, 10)], [Vector2i(8, 10), Vector2i(19, 10)], [Vector2i(19, 10), Vector2i(19, 5), Vector2i(24, 5)], [Vector2i(19, 10), Vector2i(19, 15), Vector2i(24, 15)]]:
		assert_true(eng.dispatch({"type": "BUILD_PATH", "mode": "rail", "waypoints": leg, "strategy": "manual"})["ok"])
	assert_true(eng.dispatch({"type": "BUILD_PATH", "mode": "rail", "from": Vector2i(11, 10), "to": Vector2i(16, 10), "strategy": "manual", "double": true})["ok"])
	for pair: Array in [[Vector2i(3, 5), Vector2i(24, 5)], [Vector2i(3, 15), Vector2i(24, 15)], [Vector2i(3, 5), Vector2i(24, 15)]]:
		var rid: String = eng.dispatch({"type": "CREATE_ROUTE", "mode": "rail", "station_ids": [s[pair[0]], s[pair[1]]]})["route_id"]
		for _i: int in range(3):
			eng.dispatch({"type": "BUY_VEHICLE", "route_id": rid, "spec_id": "rail_steam_1"})
			WorldFixture.run(eng, 37)
	assert_eq((eng.state["vehicles"] as Array).size(), 9)
	var arrivals: Dictionary = {}
	for _i: int in range(8000):
		eng.step_tick()
		if not _assert_no_collision(eng):
			fail_test("충돌 (틱 %d)" % int(eng.state["tick"]))
			return
	for v: Dictionary in eng.state["vehicles"]:
		arrivals[v["id"]] = int(v["total_profit"])
		assert_gt(int(v["total_profit"]), 0, "%s 가 멈춰 있다" % v["id"])
	var before: Dictionary = arrivals.duplicate()
	WorldFixture.run(eng, 3000)
	for v: Dictionary in eng.state["vehicles"]:
		assert_gt(int(v["total_profit"]), int(before[v["id"]]), "%s 가 나중에 멈췄다" % v["id"])


# 신호를 고치다 모든 열차가 서로 기다리며 멈춘 적이 있다. 붐비는 노선망이 반년 뒤에도 돌아가는지 본다
func test_busy_network_never_freezes() -> void:
	for seed_v: int in [77, 300]:
		var eng := TycoonEngine.new({"seed": seed_v, "width": 150, "height": 150, "ai_count": 0, "start_era": 2})
		eng.get_player()["cash"] = 900000000
		var left: int = 8
		for p: Dictionary in AiSystem.rank_pairs(eng, "player", "rail"):
			if left > 0 and eng.dispatch({"type": "BUILD_LINE", "mode": "rail", "from": p["a"], "to": p["b"], "count": 4})["ok"]:
				left -= 1
		for _i: int in range(2400):
			eng.step_tick()
		var before: int = int(eng.get_player()["lifetime_delivered"])
		for _i: int in range(2400):
			eng.step_tick()
		assert_gt(int(eng.get_player()["lifetime_delivered"]) - before, 1500, "지도 %d의 열차가 계속 나른다" % seed_v)


# 모두 복선으로 바꾼 붐비는 망에서 갈림길과 짧은 역 사이가 서로 물려 멈추지 않는다(지도 405와 409에서 열차 절반이 영영 섰던 일)
func test_busy_double_network_never_knots() -> void:
	for seed_v: int in [405, 409]:
		var eng := TycoonEngine.new({"seed": seed_v, "width": 150, "height": 150, "ai_count": 0, "start_era": 2})
		eng.get_player()["cash"] = 900000000
		var left: int = 8
		for p: Dictionary in AiSystem.rank_pairs(eng, "player", "rail"):
			if left > 0 and eng.dispatch({"type": "BUILD_LINE", "mode": "rail", "from": p["a"], "to": p["b"], "count": 4})["ok"]:
				left -= 1
		for r: Dictionary in (eng.state["routes"] as Array).duplicate():
			eng.dispatch({"type": "DOUBLE_LINE", "route_id": r["id"]})
		for _i: int in range(5000):
			eng.step_tick()
		var stuck: Array = (eng.state["vehicles"] as Array).filter(func(v: Dictionary) -> bool: return int(v["waited"]) > 1500)
		assert_lt(stuck.size(), 3, "지도 %d에서 멈춘 열차" % seed_v)
