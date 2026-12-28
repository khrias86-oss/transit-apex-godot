extends GutTest

# Independent GUT tests for world generation, station/track building, routes, and vehicle resale.


func test_world_generates_minimum_global_towns() -> void:
	var eng: TycoonEngine = WorldFixture.create_era3_world()
	var towns: Array = eng.state["towns"]
	assert_gte(towns.size(), 6, "Should generate at least 6 global towns")
	for tw: Dictionary in towns:
		assert_has(GameData.GLOBAL_TOWNS, String(tw["name"]), "Town '%s' must come from global pool" % String(tw["name"]))


func test_world_generates_era_1_to_3_industries() -> void:
	var eng: TycoonEngine = WorldFixture.create_era3_world()
	assert_gte((eng.state["industries"] as Array).size(), 10, "Era 3 start should generate at least 10 industries")


func test_fixed_seed_fixture_is_deterministic() -> void:
	var a: TycoonEngine = WorldFixture.create_era3_world(202604)
	var b: TycoonEngine = WorldFixture.create_era3_world(202604)
	assert_eq(a.state["towns"].size(), b.state["towns"].size(), "Same seed must yield identical town count")
	assert_eq(a.state["industries"].size(), b.state["industries"].size(), "Same seed must yield identical industry count")
	for i: int in range(a.state["towns"].size()):
		assert_eq(String(a.state["towns"][i]["name"]), String(b.state["towns"][i]["name"]), "Same seed must place same towns")
		assert_eq(int(a.state["towns"][i]["x"]), int(b.state["towns"][i]["x"]), "Same seed must place towns at same X")
		assert_eq(int(a.state["towns"][i]["y"]), int(b.state["towns"][i]["y"]), "Same seed must place towns at same Y")



func test_rail_station_placement_succeeds_adjacent_to_towns() -> void:
	var eng: TycoonEngine = WorldFixture.create_era3_world()
	var t0: Dictionary = eng.state["towns"][0]
	var t1: Dictionary = eng.state["towns"][1]
	var s0: Vector2i = eng._find_free_adj(Vector2i(int(t0["x"]), int(t0["y"])))
	var s1: Vector2i = eng._find_free_adj(Vector2i(int(t1["x"]), int(t1["y"])))
	assert_gte(s0.x, 0, "Town 0 should have a free adjacent tile")
	assert_gte(s1.x, 0, "Town 1 should have a free adjacent tile")

	var r1: Dictionary = eng.dispatch({"type": "BUILD_STATION", "kind": "rail", "x": s0.x, "y": s0.y})
	var r2: Dictionary = eng.dispatch({"type": "BUILD_STATION", "kind": "rail", "x": s1.x, "y": s1.y})
	assert_true(bool(r1["ok"]), "First rail station placement should succeed: %s" % String(r1["message"]))
	assert_true(bool(r2["ok"]), "Second rail station placement should succeed: %s" % String(r2["message"]))
	assert_eq((eng.state["stations"] as Array).size(), 2, "State should record both stations")


func test_smart_double_rail_and_route_launch_succeed() -> void:
	var fx: Dictionary = WorldFixture.create_connected_rail_world()
	var eng: TycoonEngine = fx["engine"]
	assert_true(bool(fx["build_path"]["ok"]), "Smart A* double rail construction should succeed")
	assert_true(bool(fx["route"]["ok"]), "Route creation and vehicle deployment should succeed")
	assert_eq((eng.state["routes"] as Array).size(), 1, "One active route should exist")
	assert_eq((eng.state["vehicles"] as Array).size(), 1, "One express train should be deployed")


func test_vehicle_resale_removes_vehicle_and_refunds_cash() -> void:
	var fx: Dictionary = WorldFixture.create_connected_rail_world()
	var eng: TycoonEngine = fx["engine"]
	var cash_before: int = int(eng.get_player()["cash"])
	var vid: String = String(eng.state["vehicles"][0]["id"])
	var res: Dictionary = eng.dispatch({"type": "SELL_VEHICLE", "vehicle_id": vid})
	assert_true(bool(res["ok"]), "Vehicle resale should succeed: %s" % String(res["message"]))
	assert_eq((eng.state["vehicles"] as Array).size(), 0, "Sold vehicle should be removed from fleet")
	assert_gt(int(eng.get_player()["cash"]), cash_before, "Resale should refund cash to player")
