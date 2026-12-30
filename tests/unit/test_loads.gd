extends GutTest

# 짐칸: 실으면 차고 내리면 빈다. 화물마다 모양이 있다

var view: FleetView


func before_each() -> void:
	view = FleetView.new()
	view.engine = TycoonEngine.new()
	view.engine.state = {"speed": 1, "era": 1, "companies": [], "routes": [], "stations": []}


func after_each() -> void:
	view.free()


func test_every_cargo_has_its_own_shape() -> void:
	for c: String in GameData.CARGOS:
		if c == "passengers":
			continue
		assert_true(LoadModels.CARGO.has(c), c)
		assert_gt(ModelLib.build("load_l_%s" % c, 1).triangles(), 0, c)


func test_half_a_load_fills_half_the_wagons() -> void:
	var v := {"spec_id": "rail_steam_1", "loads": [{"cargo": "coal", "qty": 40}], "capacity": 80, "cars": 4}
	var list: Array = [["steam_loco", 12.6], ["steam_tender", 7.6], ["wagon_coal", 13.6], ["wagon_coal", 13.6], ["wagon_coal", 13.6], ["wagon_coal", 13.6]]
	var plan: Array = view._cargo_plan(v, list)
	assert_eq(plan.map(func(p: Array) -> String: return p[0]), ["", "", "coal", "coal", "", ""])
	v["loads"] = []
	assert_true(view._cargo_plan(v, list).all(func(p: Array) -> bool: return p[0] == ""))


func test_unloading_empties_then_loading_fills() -> void:
	var rec := {"list": [["wagon_coal", 13.6], ["wagon_coal", 13.6]], "piles": [["coal", 1.0], ["coal", 1.0]], "cargo": [["", 0.0], ["", 0.0]]}
	view._work_loads(rec, 0.2, false)
	assert_true(view._any_load(rec), "한 번에 사라지지 않는다")
	for _i: int in range(20):
		view._work_loads(rec, 0.1, false)
	assert_false(view._any_load(rec))
	rec["cargo"] = [["iron", 1.0], ["iron", 0.5]]
	for _i: int in range(20):
		view._work_loads(rec, 0.1, false)
	assert_eq(rec["piles"][0], ["iron", 1.0])
	assert_almost_eq(float(rec["piles"][1][1]), 0.5, 0.01)


func test_train_leaves_with_what_it_loaded() -> void:
	var eng := TycoonEngine.new()
	eng.new_game(Campaign.config_of(Campaign.find("m01")).merged({"width": 150, "height": 150}))
	var p: Dictionary = AiSystem.rank_pairs(eng, "player", "rail")[0]
	assert_true(eng.dispatch({"type": "BUILD_LINE", "mode": "rail", "from": p["a"], "to": p["b"]})["ok"])
	var seen: bool = false
	for _i: int in range(900):
		eng.step_tick()
		for v: Dictionary in eng.state["vehicles"]:
			if v["owner_id"] == "player":
				assert_lte(OpsSystem.load_total(v), int(v["capacity"]))
				var keys: Array = (v["loads"] as Array).map(func(b: Dictionary) -> String: return "%s/%s/%s" % [b["cargo"], b["from"], b["to"]])
				for k: String in keys:
					if keys.count(k) > 1:
						assert_eq(keys.count(k), 1, "같은 짐은 한 묶음이다")
				seen = seen or not keys.is_empty()
	assert_true(seen)
