extends GutTest

# 트럭: 짐에 맞는 차만 싣고, 공장 사이 노선에서 실제로 돈을 번다


func _spec(id: String) -> Dictionary:
	return GameData.get_vehicle_spec(id)


func test_each_truck_carries_only_its_cargo() -> void:
	assert_true(GameData.can_carry(_spec("road_dump_1"), "coal"))
	assert_false(GameData.can_carry(_spec("road_dump_1"), "goods"), "덤프트럭은 상자 짐을 싣지 않는다")
	assert_true(GameData.can_carry(_spec("road_tank_2"), "fuel"))
	assert_false(GameData.can_carry(_spec("road_tank_2"), "coal"))
	assert_false(GameData.can_carry(_spec("road_truck_1"), "passengers"), "트럭에 승객을 태우지 않는다")


func test_every_freight_has_a_body_model() -> void:
	for c: String in GameData.CARGOS:
		if c in ["passengers", "mail"]:
			continue
		for cab: String in ["50", "75", "00"]:
			assert_true(ModelLib.names().has("truck_%s_%s" % [cab, FleetView.BODY_OF.get(c, "box")]), c)


func test_truck_lines_are_found_and_pay() -> void:
	var eng := TycoonEngine.new({"seed": 71, "start_era": 1, "ai_count": 0, "width": 150, "height": 150})
	var me: Dictionary = eng.get_player()
	me["cash"] = 5000000
	var pairs: Array = AiSystem.rank_pairs(eng, "player", "road")
	assert_gt(pairs.size(), 3, "도로 노선 후보에 공장이 들어 있다")
	var opened: int = 0
	for p: Dictionary in pairs:
		var o: Dictionary = {"mode": "road", "from": p["a"], "to": p["b"], "only": "freight"}
		var q: Dictionary = LinePlanner.quote(eng, "player", o)
		if opened >= 3 or not q["valid"] or int(q["net"]) <= 0:
			continue
		assert_ne(String(_spec(q["spec_id"])["carries"]), "pax")
		o.erase("only")
		o.merge({"type": "BUILD_LINE", "spec_id": q["spec_id"], "count": q["count"]})
		opened += int(eng.dispatch(o)["ok"])
	assert_eq(opened, 3)
	var total: int = 0
	for m: int in range(12):
		for _t: int in range(300):
			eng.step_tick()
		if m >= 6:
			for r: Dictionary in eng.state["routes"]:
				total += int(r["last_rev"]) - int(r["last_cost"])
	assert_gt(total, 0, "여섯 달 합쳐 이익이 난다")
	assert_gt(int(me["by_mode"].get("road", 0)), 100)
