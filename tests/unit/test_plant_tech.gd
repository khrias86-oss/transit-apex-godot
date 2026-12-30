extends GutTest

# 공장: 원료를 받는 만큼 만들고, 묻힌 양은 줄고, 판 만큼 기술이 는다


func _plant(kind: String) -> Dictionary:
	var d: Dictionary = GameData.INDUSTRIES[kind]
	return PlantTech.prepare({"id": "i", "kind": kind, "name": d["name"], "x": 5, "y": 5, "level": 1, "produces": d["produces"].duplicate(), "accepts": d["accepts"].duplicate(), "input_buffer": {}, "base_rate": float(d["rate"]), "owner_shares": {}, "priority_company": "", "valuation": int(d["val"]), "quarterly_profit": 0})


func test_output_follows_supply() -> void:
	var p: Dictionary = _plant("steel_mill")
	var none: float = SupplySystem.daily_output(p)
	p["input_buffer"] = {"coal": 6.0}
	var some: float = SupplySystem.daily_output(p)
	p["input_buffer"] = {"coal": 60.0}
	var one: float = SupplySystem.daily_output(p)
	p["input_buffer"] = {"coal": 60.0, "iron": 60.0}
	var both: float = SupplySystem.daily_output(p)
	assert_lt(none, some)
	assert_lt(some, one)
	assert_lt(one, both)
	assert_gt(both / none, 6.0)
	for _i: int in range(60):
		PlantTech.eat(p)
	assert_lt(SupplySystem.daily_output(p), one, "끊기면 서서히 준다")


func test_mine_runs_out_and_tech_finds_more() -> void:
	var eng: TycoonEngine = WorldFixture.flat_world([Vector2i(3, 9), Vector2i(23, 9)], [], 3)
	var p: Dictionary = _plant("coal_mine")
	eng.state["industries"].append(p)
	eng.mark_index_dirty()
	var all: float = p["total"]
	PlantTech.moved(eng, p, all * 0.5)
	assert_almost_eq(float(p["left"]), all * 0.5, 1.0)
	var before: float = SupplySystem.daily_output(p)
	assert_false(eng.dispatch({"type": "INVEST_TECH", "industry_id": "i"})["ok"], "지분이 없으면 못 한다")
	p["owner_shares"]["player"] = 25
	eng.get_player()["cash"] = 9000000
	assert_true(eng.dispatch({"type": "INVEST_TECH", "industry_id": "i"})["ok"])
	assert_eq(PlantTech.tech(p), 1)
	assert_gt(SupplySystem.daily_output(p), before)
	assert_gt(float(p["left"]), all * 0.5, "더 캘 수 있다")
	PlantTech.moved(eng, p, all * 9.0)
	assert_eq(SupplySystem.daily_output(p), 0.0)


func test_busy_seller_leads_and_owner_shares() -> void:
	var eng: TycoonEngine = WorldFixture.flat_world([Vector2i(3, 9), Vector2i(23, 9)], [], 3)
	var made: Array = []
	for i: int in range(3):
		var p: Dictionary = _plant("quarry")
		p["id"] = "q%d" % i
		eng.state["industries"].append(p)
		made.append(p)
	eng.mark_index_dirty()
	made[1]["owner_shares"] = {"player": 60}
	made[2]["owner_shares"] = {"player": 60}
	for _m: int in range(24):
		made[1]["moved_month"] = 900.0
		PlantTech.month(eng)
	assert_gt(PlantTech.tech(made[1]), 0, "잘 파는 곳이 좋아진다")
	assert_eq(PlantTech.tech(made[2]), PlantTech.tech(made[1]), "한 주인은 바로 나눈다")
	assert_lte(PlantTech.tech(made[0]), PlantTech.tech(made[1]))
	assert_true(PlantTech.tech(made[0]) > 0 or float(made[0]["pot"]) > 0.0, "남도 조금씩 배운다")
