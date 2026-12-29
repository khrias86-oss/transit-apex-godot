extends GutTest

# 다른 눈(안티그래비티 R1)이 찾아낸 버그가 되살아나지 않는지 지킨다


func _earth(seed_no: int = 9, ai: int = 1, era: int = 1) -> TycoonEngine:
	var eng := TycoonEngine.new({"seed": seed_no, "width": 90, "height": 90, "ai_count": ai, "start_era": era})
	eng.get_player()["cash"] = 90000000
	return eng


func _line(eng: TycoonEngine, mode: String) -> Dictionary:
	for p: Dictionary in AiSystem.rank_pairs(eng, "player", mode):
		if eng.dispatch({"type": "BUILD_LINE", "mode": mode, "from": p["a"], "to": p["b"]})["ok"]:
			return eng.state["routes"][-1]
	return {}


func test_no_cell_of_a_used_station_can_be_bulldozed() -> void:
	var eng: TycoonEngine = _earth()
	var r: Dictionary = _line(eng, "rail")
	assert_false(r.is_empty())
	for sid: String in r["station_ids"]:
		for c: Vector2i in BuildSystem.cells_of(eng._find_station(sid)):
			assert_eq(eng.dispatch({"type": "BULLDOZE", "x": c.x, "y": c.y})["code"], "ERR_IN_USE")
		assert_false(eng._find_station(sid).is_empty())


func test_bankrupt_rival_leaves_clean_land() -> void:
	var eng: TycoonEngine = _earth()
	var rival: Dictionary = eng.state["companies"][1]
	rival["cash"] = 90000000
	for p: Dictionary in AiSystem.rank_pairs(eng, rival["id"], "rail").slice(0, 4):
		eng.dispatch({"type": "BUILD_LINE", "mode": "rail", "from": p["a"], "to": p["b"]}, rival["id"])
	assert_true(eng.state["stations"].any(func(s: Dictionary) -> bool: return BuildSystem.cells_of(s).size() > 1))
	eng.state["subsidies"] = [{"cargo": "coal", "months_left": 9, "awarded_to": rival["id"]}]
	FinanceSystem._liquidate(eng, rival)
	for t: Dictionary in eng.state["tiles"]:
		assert_true(t["station_id"] == "" or not eng._find_station(t["station_id"]).is_empty())
		if t["station_id"] != "" and eng._find_station(t["station_id"]).is_empty():
			break
	assert_eq(eng.state["subsidies"][0]["awarded_to"], "", "보조금은 다시 누구나 딸 수 있다")


func test_old_saves_get_their_passengers_back() -> void:
	var eng: TycoonEngine = _earth(9, 0)
	_line(eng, "road")
	var had: Dictionary = eng.state["stations"][0]["cover"].duplicate()
	for st: Dictionary in eng.state["stations"]:
		st.erase("cover")
		st.erase("cells")
	var payload: Dictionary = {"state": eng.state, "rng_state": str(eng.rng.state)}
	var raw: PackedByteArray = var_to_bytes(payload)
	var f: FileAccess = FileAccess.open("user://old_v2.sav", FileAccess.WRITE)
	f.store_buffer(SaveCodec.MAGIC.to_ascii_buffer())
	f.store_32(2)
	f.store_32(raw.size())
	f.store_buffer(raw.compress(FileAccess.COMPRESSION_DEFLATE))
	f.close()
	var back := TycoonEngine.new({"seed": 1, "width": 60, "height": 60, "ai_count": 0})
	assert_true(back.load_from_file("user://old_v2.sav")["ok"])
	assert_eq(str(back.state["stations"][0]["cover"]), str(had))
	DirAccess.remove_absolute("user://old_v2.sav")


func test_worlds_do_not_mix() -> void:
	var moon := TycoonEngine.new({"seed": 79, "preset": "moon", "width": 90, "height": 90, "ai_count": 0, "start_era": 5})
	moon.get_player()["cash"] = 90000000
	assert_eq(moon.dispatch({"type": "FUND_INDUSTRY", "kind": "farm"})["code"], "ERR_WRONG_WORLD")
	var r: Dictionary = _line(moon, "rail")
	assert_eq(moon.dispatch({"type": "BUY_VEHICLE", "route_id": r["id"], "spec_id": "rail_steam_1"})["code"], "ERR_WRONG_WORLD")
	for _i: int in range(3000):
		moon.step_tick()
	assert_eq(moon.state["weather"], "clear", "달에는 비가 오지 않는다")
	assert_eq((Ext.data(moon, "trade")["offers"] as Array).size(), 0, "달에는 부산에서 온 주문서가 없다")
	for ind: Dictionary in moon.state["industries"]:
		for c: String in ind["produces"]:
			var wanted: bool = GameData.SPACE_ACCEPTED.has(c) or moon.state["industries"].any(func(x: Dictionary) -> bool: return (x["accepts"] as Array).has(c))
			assert_true(wanted or GameData.INDUSTRIES.values().any(func(x: Dictionary) -> bool: return x.get("world", "") == "space" and (x["accepts"] as Array).has(c)), "받는 곳 없는 화물 %s" % c)


func test_driving_ends_with_the_train() -> void:
	var eng: TycoonEngine = _earth()
	var r: Dictionary = _line(eng, "rail")
	var vid: String = eng.state["vehicles"].filter(func(v: Dictionary) -> bool: return v["route_id"] == r["id"])[0]["id"]
	assert_true(eng.dispatch({"type": "START_DRIVING", "vehicle_id": vid})["ok"])
	eng.dispatch({"type": "SELL_VEHICLE", "vehicle_id": vid})
	assert_true((eng.state["driving"] as Dictionary).is_empty())


func test_factory_chain_never_loops() -> void:
	var eng: TycoonEngine = _earth()
	var a: Dictionary = eng.state["industries"][0]
	var b: Dictionary = eng.state["industries"][1]
	for x: Dictionary in [a, b]:
		x["owner_shares"]["player"] = 100
	var now: int = Ext.month_no(eng)
	Ext.data(eng, "mfg")["links"] = {a["id"]: {b["id"]: now, a["id"]: now}, b["id"]: {a["id"]: now}}
	assert_eq(Ext.MODULES["mfg"].chain(eng, a), 1, "공장 둘로는 한 단계까지만 이어진다")


func test_fast_rail_costs_upkeep_and_counts_as_asset() -> void:
	var eng: TycoonEngine = _earth(9, 0, 3)
	var before: int = FinanceSystem.monthly_upkeep(eng, "player")
	var t: Dictionary = eng.state["tiles"][500]
	t.merge({"rail_owner": "player", "rail_level": 2, "station_id": ""}, true)
	var plain: int = FinanceSystem.monthly_upkeep(eng, "player") - before
	var worth: int = FinanceSystem.hard_assets(eng, eng.get_player())
	t["fast_rail"] = true
	assert_almost_eq(FinanceSystem.monthly_upkeep(eng, "player") - before, plain + Balance.UPKEEP_FAST, 2)
	eng.notify_infra_changed("player")      # 칸을 직접 바꿨으므로 길이 바뀌었다고 알린다(값은 바뀔 때만 다시 센다)
	assert_gt(FinanceSystem.hard_assets(eng, eng.get_player()), worth)


func test_seed_money_works_in_free_play() -> void:
	var plain := TycoonEngine.new({"seed": 1, "width": 60, "height": 60, "ai_count": 0})
	var rich := TycoonEngine.new({"seed": 1, "width": 60, "height": 60, "ai_count": 0, "perks": ["seed"]})
	assert_eq(int(rich.get_player()["cash"]), int(int(plain.get_player()["cash"]) * 1.2))


func test_rivals_count_bad_months_once_a_month() -> void:
	var eng: TycoonEngine = _earth()
	var r: Dictionary = _line(eng, "road")
	for i: int in range(3):
		r["rev"] = 0
		r["cost"] = 100
		FinanceSystem.settle_month(eng)
	assert_eq(int(r["bad_months"]), 3)
