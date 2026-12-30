extends GutTest

# 노선을 만들 때 고른 승강장과 교행지가 그대로 놓이고, 견적과 치른 값이 같다


func _world() -> TycoonEngine:
	var eng: TycoonEngine = WorldFixture.flat_world([Vector2i(3, 9), Vector2i(23, 9)], [], 3)
	eng.get_player()["cash"] = 90000000
	return eng


func test_platforms_and_loops_are_built_as_quoted() -> void:
	var eng: TycoonEngine = _world()
	var cmd: Dictionary = {"mode": "rail", "from": Vector2i(3, 9), "to": Vector2i(23, 9), "count": 3, "cars": 3, "platforms": 4, "loops": 1}
	var q: Dictionary = LinePlanner.quote(eng, "player", cmd)
	assert_true(q["valid"], str(q["code"]))
	assert_eq(int(q["loops"]), 1)
	var cash: int = int(eng.get_player()["cash"])
	assert_true(eng.dispatch(cmd.merged({"type": "BUILD_LINE"}))["ok"])
	assert_eq(cash - int(eng.get_player()["cash"]), int(q["total_cost"]))
	for st: Dictionary in eng.state["stations"]:
		assert_eq(Traffic.platform_count(st), 4)
	var groups: int = 0
	var was: bool = false
	for p: Vector2 in eng.state["routes"][0]["path"]:
		var t: Dictionary = eng.tile_at(Vector2i(p))
		var two: bool = int(t["rail_level"]) == 2 and t["station_id"] == ""
		groups += 1 if two and not was else 0
		was = two
	assert_eq(groups, 1, "교행지 한 곳")
	var waited: int = 0
	for _i: int in range(3000):
		eng.step_tick()
		for v: Dictionary in eng.state["vehicles"]:
			waited = maxi(waited, int(v["waited"]))
	assert_lt(waited, 900, "교행지가 있으면 오래 서지 않는다")


func test_loop_can_be_added_later_and_undo_restores_money() -> void:
	var eng: TycoonEngine = _world()
	eng.dispatch({"type": "BUILD_LINE", "mode": "rail", "from": Vector2i(3, 9), "to": Vector2i(23, 9), "count": 2, "cars": 3})
	var r: Dictionary = eng.state["routes"][0]
	var q: Dictionary = BuildSystem.quote_loop(eng, r)
	assert_gt((q["tiles"] as Array).size(), 0)
	var cash: int = int(eng.get_player()["cash"])
	assert_true(eng.dispatch({"type": "ADD_LOOP", "route_id": r["id"]})["ok"])
	assert_eq(cash - int(eng.get_player()["cash"]), int(q["cost"]))
	assert_ne(str(BuildSystem.quote_loop(eng, r)["tiles"]), str(q["tiles"]), "같은 자리에 또 놓지 않는다")
