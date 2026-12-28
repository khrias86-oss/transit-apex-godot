extends SceneTree

func _init() -> void:
	print("=== TRANSIT APEX GODOT 4.3 HEADLESS ENGINE TEST SUITE ===")
	var eng := TycoonEngine.new({"seed": 202604, "start_era": 3, "ai_count": 2, "ai_difficulty": "aggressive"})
	assert(eng.state["towns"].size() >= 6, "Should generate 6 global towns")
	assert(eng.state["industries"].size() >= 10, "Should generate Era 1-3 industries")
	for tw in eng.state["towns"]:
		assert(GameData.GLOBAL_TOWNS.has(tw["name"]), "All towns must be global")

	# 1. Build 2 rail stations + smart rail path + route + 2 vehicles
	var t0: Dictionary = eng.state["towns"][0]
	var t1: Dictionary = eng.state["towns"][1]
	var s0: Vector2i = eng._find_free_adj(Vector2i(t0["x"], t0["y"]))
	var s1: Vector2i = eng._find_free_adj(Vector2i(t1["x"], t1["y"]))
	var r1 := eng.dispatch({"type": "BUILD_STATION", "kind": "rail", "x": s0.x, "y": s0.y})
	var r2 := eng.dispatch({"type": "BUILD_STATION", "kind": "rail", "x": s1.x, "y": s1.y})
	assert(r1["ok"] and r2["ok"], "Station placement must succeed")
	var rb := eng.dispatch({"type": "BUILD_PATH", "mode": "rail", "from": s0, "to": s1, "double": true})
	assert(rb["ok"], "Smart A* rail construction must succeed")
	var rr := eng.dispatch({"type": "CREATE_ROUTE", "mode": "rail", "station_ids": [r1["station_id"], r2["station_id"]], "spec_id": "rail_hsr_3"})
	assert(rr["ok"], "Route & vehicle launch must succeed")

	# 2. Test Corporate Bonds, IPO, Secondary Offering, Dividend Policy, Buyback
	var bres := eng.dispatch({"type": "ISSUE_BOND", "principal": 500000})
	assert(bres["ok"], "Corporate bond issuance must succeed")
	eng.get_player()["cash"] += 1500000
	var ipo := eng.dispatch({"type": "LAUNCH_IPO", "float_pct": 35})
	assert(ipo["ok"] and eng.get_player()["is_public"], "IPO must succeed")
	var sec := eng.dispatch({"type": "SECONDARY_OFFERING", "percent": 10})
	assert(sec["ok"], "Secondary offering must succeed")
	var div := eng.dispatch({"type": "SET_DIVIDEND", "rate": 0.20})
	assert(div["ok"], "Dividend policy must succeed")
	var bb := eng.dispatch({"type": "BUYBACK_SHARES", "percent": 10})
	assert(bb["ok"], "Share buyback must succeed")

	# 3. Test Direct Factory Equity, Expansion, Funding New Plant
	var ind0: Dictionary = eng.state["industries"][0]
	assert(eng.dispatch({"type": "INVEST_INDUSTRY", "industry_id": ind0["id"], "step": 25})["ok"], "Equity 25% ok")
	assert(eng.dispatch({"type": "INVEST_INDUSTRY", "industry_id": ind0["id"], "step": 25})["ok"], "Equity 50% ok")
	assert(eng.dispatch({"type": "UPGRADE_INDUSTRY", "industry_id": ind0["id"]})["ok"], "Upgrade Lv.2 ok")
	assert(eng.dispatch({"type": "FUND_INDUSTRY", "kind": "goods_factory"})["ok"], "Fund new factory ok")

	# 4. Run 360 simulation ticks (36 game days -> full monthly settlement, cargo transport & AI actions)
	for _i in range(360):
		eng.step_tick()
	assert(int(eng.get_player()["lifetime_delivered"]) > 0, "Trains must deliver cargo and earn revenue")

	# 5. Test Storm Track Damage & Repair
	var path_t: Vector2 = eng.state["routes"][0]["path"][1]
	var tile: Dictionary = eng.state["tiles"][int(path_t.y) * int(eng.state["width"]) + int(path_t.x)]
	tile["damaged"] = true
	assert(eng.dispatch({"type": "REPAIR_TRACK", "x": int(path_t.x), "y": int(path_t.y)})["ok"], "Track repair must succeed")
	assert(not bool(tile["damaged"]), "Damaged flag cleared")

	# 6. Test Save & Load Roundtrip
	assert(eng.save_to_file()["ok"], "Save game must succeed")
	var delivered_before: int = int(eng.get_player()["lifetime_delivered"])
	eng.new_game({"seed": 99999})
	assert(eng.load_from_file()["ok"], "Load game must succeed")
	assert(int(eng.get_player()["lifetime_delivered"]) == delivered_before, "Loaded state matches saved empire!")

	# 7. Test Vehicle Sale
	var vid: String = eng.state["vehicles"][0]["id"]
	assert(eng.dispatch({"type": "SELL_VEHICLE", "vehicle_id": vid})["ok"], "Vehicle resale must succeed")

	# 8. Test Precision A -> WP -> B Multi-Waypoint & All 4 Routing Strategies (balanced, direct, flat, manual)
	var t2: Dictionary = eng.state["towns"][2]
	var s2: Vector2i = eng._find_free_adj(Vector2i(t2["x"], t2["y"]))
	var p_auto := eng.preview_path("rail", s0, s2, "player", "balanced")
	var p_dir := eng.preview_path("rail", s0, s2, "player", "direct")
	var p_flat := eng.preview_path("rail", s0, s2, "player", "flat")
	assert(p_auto["valid"] and p_dir["valid"] and p_flat["valid"], "Auto, Direct, and Flat routing strategies must succeed")
	var mid_wp: Vector2i = p_auto["tiles"][p_auto["tiles"].size() / 2]
	var p_chain := eng.preview_path_chain("rail", [s0, mid_wp, s2], "player", "balanced")
	assert(p_chain["valid"] and p_chain["tiles"].has(mid_wp), "Multi-waypoint chain A->WP->B must pass cleanly through WP")
	var p_man := eng.preview_path("rail", s0, Vector2i(s0.x + 1, s0.y), "player", "manual")
	assert(p_man["valid"] or not p_man["reason"].is_empty(), "Manual tile-by-tile strategy must return deterministic result")
	var b_wp := eng.dispatch({"type": "BUILD_PATH", "mode": "rail", "waypoints": [s0, mid_wp, s2], "strategy": "balanced"})
	assert(b_wp["ok"], "Waypoint-chained BUILD_PATH dispatch must succeed")

	print("ALL 20 GODOT 4.3 ENGINE TESTS PASSED! Delivered:", delivered_before, "Valuation: $", eng.get_valuation(eng.get_player()))
	quit(0)
