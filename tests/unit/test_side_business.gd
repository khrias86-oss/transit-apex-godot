extends GutTest

# 부속 사업: 공짜 돈이 없고, 운송과 이어지고, 저장된다


func _months(eng: TycoonEngine, n: int) -> void:
	for _i: int in range(n):
		Ext.month(eng)
		eng.state["tick"] = int(eng.state["tick"]) + 300


func _world(cash: int = 20000000) -> TycoonEngine:
	return WorldFixture.flat_world([Vector2i(5, 5), Vector2i(20, 5)], [["coal_mine", Vector2i(8, 15)], ["steel_mill", Vector2i(20, 15)]], 1, 0, cash)


func test_buying_and_selling_at_once_always_loses_money() -> void:
	var eng: TycoonEngine = _world()
	var before: int = eng.get_player()["cash"]
	assert_true(eng.dispatch({"type": "STOCK_TRADE", "sym": "LUMN", "qty": 1000})["ok"])
	assert_true(eng.dispatch({"type": "STOCK_TRADE", "sym": "LUMN", "qty": -1000})["ok"])
	assert_lt(int(eng.get_player()["cash"]), before)
	before = eng.get_player()["cash"]
	assert_true(eng.dispatch({"type": "GOODS_TRADE", "cargo": "coal", "lots": 5})["ok"])
	assert_true(eng.dispatch({"type": "GOODS_TRADE", "cargo": "coal", "lots": -5})["ok"])
	assert_lt(int(eng.get_player()["cash"]), before)


func test_stock_returns_are_modest_over_twenty_years() -> void:
	var yields: Array = []
	for sd: int in range(12):
		var eng := TycoonEngine.new({"seed": 900 + sd, "ai_count": 0})
		eng.state["weather_until"] = 1 << 40
		var start: Dictionary = (Ext.data(eng, "stock")["price"] as Dictionary).duplicate()
		_months(eng, 240)
		var sum: float = 0.0
		for s: String in start:
			sum += float(Ext.data(eng, "stock")["price"][s]) / float(start[s])
		yields.append(pow(sum / float(start.size()), 1.0 / 20.0) - 1.0)
	yields.sort()
	gut.p("주식 20년 연 수익률(가격): 최저 %.1f%% 중앙 %.1f%% 최고 %.1f%%" % [yields[0] * 100.0, yields[6] * 100.0, yields[-1] * 100.0])
	assert_between(yields[6], -0.01, 0.09)


func test_stock_position_is_limited_by_net_worth() -> void:
	var eng: TycoonEngine = _world(1000000)
	var res: Dictionary = eng.dispatch({"type": "STOCK_TRADE", "sym": "LUMN", "qty": 15000})
	assert_eq(String(res["code"]), "ERR_STOCK_LIMIT")
	assert_false(eng.dispatch({"type": "STOCK_TRADE", "sym": "LUMN", "qty": -5})["ok"], "없는 주식은 못 판다")


func test_bank_needs_licence_and_bold_lending_hurts_in_recession() -> void:
	var results: Dictionary = {}
	for stance: String in ["safe", "bold"]:
		var eng: TycoonEngine = _world()
		assert_eq(String(eng.dispatch({"type": "BANK_CAPITAL", "amount": 1000})["code"]), "ERR_BANK_CLOSED")
		assert_true(eng.dispatch({"type": "BANK_OPEN"})["ok"])
		eng.dispatch({"type": "BANK_POLICY", "stance": stance})
		var d: Dictionary = Ext.data(eng, "bank")
		d["deposits"] = 9000000
		d["loans"] = 6000000
		eng.state["economy_phase"] = "recession"
		var sum: int = 0
		for _i: int in range(6):
			d["deposits"] = 9000000
			Ext.month(eng)
			eng.state["tick"] = int(eng.state["tick"]) + 300
			sum += int(d["last"]["net"])
		results[stance] = sum
	gut.p("불황 6개월 은행 손익: 안전 %d, 공격 %d" % [results["safe"], results["bold"]])
	assert_lt(int(results["bold"]), int(results["safe"]))


func test_bank_capital_cannot_be_drained() -> void:
	var eng: TycoonEngine = _world()
	eng.dispatch({"type": "BANK_OPEN"})
	assert_eq(String(eng.dispatch({"type": "BANK_CAPITAL", "amount": -900000})["code"]), "ERR_BANK_CAPITAL")


func test_trade_contract_is_filled_by_real_delivery() -> void:
	var eng: TycoonEngine = _world()
	var d: Dictionary = Ext.data(eng, "trade")
	d["offers"].append({"id": 7, "who": "mumbai", "cargo": "coal", "qty": 60, "months": 20, "unit": 50.0, "reward": 40000, "gone": 99})
	assert_eq(String(eng.dispatch({"type": "TRADE_SIGN", "offer": 7})["code"]), "ERR_TRADE_GATE")
	eng.tile_at(Vector2i(20, 24))["terrain"] = "coast"
	assert_ne(WorldFixture.build_station(eng, Vector2i(20, 24), "port"), "")
	assert_true(eng.dispatch({"type": "TRADE_SIGN", "offer": 7})["ok"])
	var a: String = WorldFixture.build_station(eng, Vector2i(8, 17))
	var b: String = WorldFixture.build_station(eng, Vector2i(20, 23))
	assert_true((eng._find_station(b)["accepts"] as Array).has("coal"), "항구 옆 역이 계약 화물을 받는다")
	eng.dispatch({"type": "BUILD_PATH", "mode": "rail", "from": Vector2i(8, 17), "to": Vector2i(20, 23)})
	assert_true(eng.dispatch({"type": "CREATE_ROUTE", "mode": "rail", "station_ids": [a, b], "spec_id": "rail_steam_1"})["ok"])
	WorldFixture.run(eng, 3000)
	assert_eq(int(d["done"]), 1, "물량을 채우면 계약이 끝난다")
	assert_eq(int(d["trust"]["mumbai"]), 1)
	assert_gt(int(d["earned"]), 40000)


# 계약을 맺은 뒤 산지에서 항구까지 견적을 내면 그 화물을 나를 수 있다고 나와야 한다
func test_line_quote_knows_about_a_trade_contract() -> void:
	var eng: TycoonEngine = _world()
	eng.tile_at(Vector2i(20, 24))["terrain"] = "coast"
	WorldFixture.build_station(eng, Vector2i(20, 24), "port")
	var mine: Dictionary = (eng.state["industries"] as Array).filter(func(i: Dictionary) -> bool: return (i["produces"] as Array).has("coal"))[0]
	assert_false(LinePlanner._accepts_at(eng, "player", [Vector2i(20, 23)], 3).has("coal"))
	Ext.data(eng, "trade")["offers"].append({"id": 7, "who": "mumbai", "cargo": "coal", "qty": 60, "months": 20, "unit": 50.0, "reward": 40000, "gone": 99})
	eng.dispatch({"type": "TRADE_SIGN", "offer": 7})
	assert_true(LinePlanner._accepts_at(eng, "player", [Vector2i(20, 23)], 3).has("coal"))
	assert_false(LinePlanner._accepts_at(eng, "ai_1", [Vector2i(20, 23)], 3).has("coal"), "경쟁사에게는 남의 계약이다")
	var pair: Array = Ext.MODULES["trade"].nearest_source(eng, "coal")
	assert_eq(String(pair[0]["id"]), String(mine["id"]))
	var q: Dictionary = LinePlanner.quote(eng, "player", {"mode": "rail", "from": Vector2i(mine["x"], mine["y"]), "to": Vector2i(20, 24)})
	assert_true(bool(q["valid"]), str(q))
	assert_gt(int(q["net"]), 0, "나를 화물이 있으니 벌이가 있다")


func test_missed_contract_costs_trust() -> void:
	var eng: TycoonEngine = _world()
	var d: Dictionary = Ext.data(eng, "trade")
	d["trust"]["osaka"] = 3
	d["active"].append({"id": 1, "who": "osaka", "cargo": "coal", "qty": 60, "got": 0, "until": 2, "unit": 5.0, "reward": 1000, "gone": 99, "months": 2})
	_months(eng, 3)
	assert_eq(int(d["trust"]["osaka"]), 1)
	assert_eq(int(d["failed"]), 1)


func test_value_chain_synergy_needs_both_plants_and_our_own_train() -> void:
	var eng: TycoonEngine = _world()
	var mine: Dictionary = eng.state["industries"][0]
	var mill: Dictionary = eng.state["industries"][1]
	var mfg: GDScript = Ext.MODULES["mfg"]
	assert_eq(int(mfg.chain(eng, mill)), 0)
	eng.dispatch({"type": "INVEST_INDUSTRY", "industry_id": mill["id"], "step": 60})
	var a: String = WorldFixture.build_station(eng, Vector2i(8, 17))
	var b: String = WorldFixture.build_station(eng, Vector2i(20, 17))
	eng.dispatch({"type": "BUILD_PATH", "mode": "rail", "from": Vector2i(8, 17), "to": Vector2i(20, 17)})
	eng.dispatch({"type": "CREATE_ROUTE", "mode": "rail", "station_ids": [a, b], "spec_id": "rail_steam_1"})
	WorldFixture.run(eng, 900)
	assert_eq(int(mfg.chain(eng, mill)), 0, "광산이 남의 것이면 시너지가 없다")
	eng.dispatch({"type": "INVEST_INDUSTRY", "industry_id": mine["id"], "step": 60})
	WorldFixture.run(eng, 900)
	assert_eq(int(mfg.chain(eng, mill)), 1)
	assert_almost_eq(float(mfg.profit_mult(eng, mill)), 1.12, 0.001)
	eng.dispatch({"type": "DELETE_ROUTE", "route_id": eng.state["routes"][0]["id"]})
	WorldFixture.run(eng, 1800)
	assert_eq(int(mfg.chain(eng, mill)), 0, "나르지 않으면 시너지가 사라진다")


func test_research_raises_output_of_owned_plants_only() -> void:
	var eng: TycoonEngine = _world()
	assert_eq(String(eng.dispatch({"type": "RND_START", "branch": "yield"})["code"]), "ERR_RND_PLANT")
	eng.dispatch({"type": "INVEST_INDUSTRY", "industry_id": eng.state["industries"][0]["id"], "step": 50})
	var before: float = SupplySystem.daily_output(eng.state["industries"][0], eng)
	assert_true(eng.dispatch({"type": "RND_START", "branch": "yield"})["ok"])
	assert_eq(String(eng.dispatch({"type": "RND_START", "branch": "green"})["code"]), "ERR_RND_BUSY")
	_months(eng, 9)
	assert_almost_eq(SupplySystem.daily_output(eng.state["industries"][0], eng), before * 1.07, 0.001)
	assert_eq(Ext.MODULES["mfg"].output_mult(eng, eng.state["industries"][1]), 1.0)


func test_extensions_survive_save_and_do_not_disturb_the_core_dice() -> void:
	var eng: TycoonEngine = _world()
	eng.dispatch({"type": "STOCK_TRADE", "sym": "GRNF", "qty": 300})
	WorldFixture.run(eng, 700)
	eng.save_to_file("user://t_ext.save")
	var twin := TycoonEngine.new({"seed": 3})
	assert_true(twin.load_from_file("user://t_ext.save")["ok"])
	WorldFixture.run(eng, 700)
	WorldFixture.run(twin, 700)
	assert_eq(twin.state_hash(), eng.state_hash())
	DirAccess.remove_absolute("user://t_ext.save")
