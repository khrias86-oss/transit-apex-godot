extends GutTest

# 자금은 신용과 자산에 묶이고, 파산이 실제로 일어난다 (E-02)


func _cash(eng: TycoonEngine) -> int:
	return int(eng.get_player()["cash"])


func test_bonds_are_capped_by_worth_and_rating() -> void:
	var eng: TycoonEngine = WorldFixture.create_era3_world()
	assert_eq(String(eng.dispatch({"type": "ISSUE_BOND", "principal": 1000000000})["code"]), "ERR_BOND_LIMIT")
	var raised: int = 0
	for _i: int in range(10):
		var limit: int = FinanceSystem.bond_limit(eng, eng.get_player())
		if limit < Balance.BOND_MIN or not eng.dispatch({"type": "ISSUE_BOND", "principal": limit})["ok"]:
			break
		raised += limit
	assert_lte(raised, int(float(eng.get_valuation(eng.get_player())) * 0.6), "여러 번 나눠 발행해도 순자산의 60%를 넘지 못한다")


func test_loans_are_capped_by_assets() -> void:
	var eng: TycoonEngine = WorldFixture.create_era3_world()
	for _i: int in range(50):
		eng.dispatch({"type": "TAKE_LOAN", "amount": 1000000})
	assert_eq(int(eng.get_player()["loan"]), FinanceSystem.loan_limit(eng, eng.get_player()))
	assert_lt(int(eng.get_player()["loan"]), 600000, "자산이 없는 회사는 크게 빌릴 수 없다")


func test_building_stations_does_not_pump_company_worth() -> void:
	var eng: TycoonEngine = WorldFixture.flat_world([Vector2i(4, 9)])
	var before: int = eng.get_valuation(eng.get_player())
	for x: int in range(5):
		WorldFixture.build_station(eng, Vector2i(2 + x * 2, 12))
	assert_lt(eng.get_valuation(eng.get_player()), before, "역을 짓는 것만으로 기업 가치가 오르지 않는다")


func test_vehicles_lose_value_with_age() -> void:
	var eng: TycoonEngine = WorldFixture.create_connected_rail_world()["engine"]
	var v: Dictionary = eng.state["vehicles"][0]
	var fresh: int = OpsSystem.vehicle_value(eng, v)
	v["born"] = int(eng.state["tick"]) - 3600 * 5
	assert_lt(OpsSystem.vehicle_value(eng, v), int(fresh * 0.6), "5년 지나면 값이 떨어진다")


func test_share_trading_round_trips_lose_money() -> void:
	var eng: TycoonEngine = WorldFixture.create_ipo_ready_world()
	assert_true(eng.dispatch({"type": "LAUNCH_IPO", "float_pct": 40}, "ai_1")["ok"])
	var start: int = _cash(eng)
	for _i: int in range(6):
		assert_true(eng.dispatch({"type": "TRADE_STOCK", "target_id": "ai_1", "delta_pct": 10})["ok"])
		assert_true(eng.dispatch({"type": "TRADE_STOCK", "target_id": "ai_1", "delta_pct": -10})["ok"], "산 주식은 팔 수 있다")
	assert_lt(_cash(eng), start, "사고팔기를 반복하면 수수료만큼 잃는다")
	assert_eq(String(eng.dispatch({"type": "TRADE_STOCK", "target_id": "ai_1", "delta_pct": -5})["code"]), "ERR_NO_SHARES")


func test_own_share_cycle_never_profits() -> void:
	var eng: TycoonEngine = WorldFixture.create_ipo_ready_world()
	eng.dispatch({"type": "LAUNCH_IPO", "float_pct": 35})
	var start: int = _cash(eng)
	for _i: int in range(5):
		eng.dispatch({"type": "BUYBACK_SHARES", "percent": 10})
		eng.dispatch({"type": "SECONDARY_OFFERING", "percent": 10})
	assert_lt(_cash(eng), start, "자사주 매입과 매각을 반복해도 돈이 생기지 않는다")


func test_takeover_costs_at_least_what_the_company_is_worth() -> void:
	var eng: TycoonEngine = WorldFixture.create_ipo_ready_world()
	eng.dispatch({"type": "LAUNCH_IPO", "float_pct": 40}, "ai_1")
	var target: Dictionary = eng.get_company("ai_1")
	target["share_price"] = 0.05
	target["shareholders"] = {"self": 49, "player": 51}
	assert_gt(FinanceSystem.takeover_price(eng, eng.get_player(), target), int(float(eng.get_valuation(target)) * 0.45), "주가가 폭락해도 순자산 기준 값을 낸다")


func test_takeover_moves_everything_once() -> void:
	var eng: TycoonEngine = WorldFixture.create_ipo_ready_world()
	WorldFixture.run(eng, 3000)
	var target: Dictionary = eng.get_company("ai_1")
	target["is_public"] = true
	target["shareholders"] = {"self": 40, "player": 60}
	eng.get_player()["cash"] = 50000000
	var routes: int = (eng.state["routes"] as Array).filter(func(r: Dictionary) -> bool: return r["owner_id"] == "ai_1").size()
	assert_true(eng.dispatch({"type": "HOSTILE_TAKEOVER", "target_id": "ai_1"})["ok"])
	assert_eq((eng.state["routes"] as Array).filter(func(r: Dictionary) -> bool: return r["owner_id"] == "player").size(), routes)
	assert_false(bool(target["active"]))
	assert_eq(String(eng.dispatch({"type": "HOSTILE_TAKEOVER", "target_id": "ai_1"})["code"]), "ERR_INVALID_COMPANY")
	WorldFixture.run(eng, 600)


func test_company_goes_bankrupt_after_three_red_months() -> void:
	var eng: TycoonEngine = WorldFixture.flat_world([Vector2i(4, 9)], [], 1, 0, -500000)
	watch_signals(eng)
	eng.get_player()["cash"] = -500000
	WorldFixture.run(eng, 300 * 2 + 10)
	assert_true((eng.state["game_over"] as Dictionary).is_empty(), "두 달까지는 경고만 한다")
	WorldFixture.run(eng, 300)
	assert_eq(String(eng.state["game_over"].get("reason", "")), "bankrupt")
	assert_signal_emitted(eng, "game_ended")
	var tick: int = eng.state["tick"]
	WorldFixture.run(eng, 50)
	assert_eq(int(eng.state["tick"]), tick, "파산 뒤에는 시간이 멈춘다")


func test_bankrupt_rival_leaves_the_map() -> void:
	var eng: TycoonEngine = WorldFixture.create_era3_world()
	WorldFixture.run(eng, 2000)
	eng.get_company("ai_1")["cash"] = -90000000
	WorldFixture.run(eng, 300 * 3 + 10)
	assert_false(bool(eng.get_company("ai_1")["active"]))
	for list_name: String in ["stations", "routes", "vehicles"]:
		for x: Dictionary in eng.state[list_name]:
			assert_ne(String(x["owner_id"]), "ai_1", "%s 정리" % list_name)
	for t: Dictionary in eng.state["tiles"]:
		if t["rail_owner"] == "ai_1":
			fail_test("선로가 남아 있다")
			return
