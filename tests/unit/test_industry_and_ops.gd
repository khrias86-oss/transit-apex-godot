extends GutTest

# Independent GUT tests for factory equity, upgrades, funding new plants, 360-tick operations, and storm track repair.


func test_direct_industry_equity_and_level_upgrade() -> void:
	var eng: TycoonEngine = WorldFixture.create_ipo_ready_world()
	var ind0: Dictionary = eng.state["industries"][0]
	var iid: String = String(ind0["id"])

	var inv1: Dictionary = eng.dispatch({"type": "INVEST_INDUSTRY", "industry_id": iid, "step": 25})
	var inv2: Dictionary = eng.dispatch({"type": "INVEST_INDUSTRY", "industry_id": iid, "step": 25})
	assert_true(bool(inv1["ok"]), "First 25% equity purchase should succeed")
	assert_true(bool(inv2["ok"]), "Second 25% equity purchase should succeed")
	assert_eq(int(ind0["owner_shares"].get("player", 0)), 50, "Player should own 50% equity")

	var up: Dictionary = eng.dispatch({"type": "UPGRADE_INDUSTRY", "industry_id": iid})
	assert_true(bool(up["ok"]), "Lv.2 expansion at 50%% ownership should succeed: %s" % String(up["message"]))
	assert_eq(int(ind0["level"]), 2, "Factory should advance to Lv.2")


func test_fund_new_wholly_owned_factory() -> void:
	var eng: TycoonEngine = WorldFixture.create_ipo_ready_world()
	var count_before: int = (eng.state["industries"] as Array).size()
	var res: Dictionary = eng.dispatch({"type": "FUND_INDUSTRY", "kind": "goods_factory"})
	assert_true(bool(res["ok"]), "Funding a new goods factory should succeed: %s" % String(res["message"]))
	assert_eq((eng.state["industries"] as Array).size(), count_before + 1, "Industry count should increase by 1")
	var newest: Dictionary = eng.state["industries"][count_before]
	assert_eq(int(newest["owner_shares"].get("player", 0)), 100, "Funded factory should be 100% player-owned")


func test_rail_line_delivers_cargo_over_360_ticks() -> void:
	var fx: Dictionary = WorldFixture.create_connected_rail_world()
	var eng: TycoonEngine = fx["engine"]
	for _i: int in range(360):
		eng.step_tick()
	assert_gt(int(eng.get_player()["lifetime_delivered"]), 0, "Express train should deliver cargo over 360 ticks")
	assert_gt(int(eng.state["vehicles"][0]["total_profit"]), 0, "Active train should accumulate positive operating profit")


func test_storm_damaged_track_repair_clears_damage_flag() -> void:
	var fx: Dictionary = WorldFixture.create_connected_rail_world()
	var eng: TycoonEngine = fx["engine"]
	var path_t: Vector2 = eng.state["routes"][0]["path"][1]
	var w: int = int(eng.state["width"])
	var tile: Dictionary = eng.state["tiles"][int(path_t.y) * w + int(path_t.x)]
	tile["damaged"] = true

	var rep: Dictionary = eng.dispatch({"type": "REPAIR_TRACK", "x": int(path_t.x), "y": int(path_t.y)})
	assert_true(bool(rep["ok"]), "Repairing storm-damaged track should succeed: %s" % String(rep["message"]))
	assert_false(bool(tile["damaged"]), "Damaged flag should be cleared after repair")
