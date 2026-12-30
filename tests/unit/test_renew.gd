extends GutTest

# 노선의 차를 한꺼번에 바꾸면 옛 차와 새 차가 섞여 남지 않는다. 화물 열차는 화물칸으로 보인다


func _line(n: int, cars: int) -> Array:
	var eng: TycoonEngine = WorldFixture.flat_world([Vector2i(3, 9), Vector2i(23, 9)], [], 3)
	eng.get_player()["cash"] = 90000000
	var ids: Array = [WorldFixture.build_station(eng, Vector2i(3, 10)), WorldFixture.build_station(eng, Vector2i(23, 10))]
	eng.dispatch({"type": "BUILD_PATH", "mode": "rail", "from": Vector2i(3, 10), "to": Vector2i(23, 10), "strategy": "manual", "double": true})
	var r: String = eng.dispatch({"type": "CREATE_ROUTE", "mode": "rail", "station_ids": ids})["route_id"]
	for _i: int in range(n):
		eng.dispatch({"type": "BUY_VEHICLE", "route_id": r, "spec_id": "rail_steam_1", "cars": cars})
		WorldFixture.run(eng, 150)
	return [eng, r]


func _newer(eng: TycoonEngine) -> String:
	for s: Dictionary in GameData.get_available_vehicles("rail", int(eng.state["era"])):
		if s["id"] != "rail_steam_1" and s["carries"] == "all":
			return s["id"]
	return ""


func test_whole_line_swaps_and_nothing_old_is_left() -> void:
	for cars: int in [3, 8]:
		var made: Array = _line(3, cars)
		var eng: TycoonEngine = made[0]
		eng.state["era"] = 3
		var to: String = _newer(eng)
		var quote: Dictionary = Renew.quote(eng, made[1], to, 5)
		assert_eq(int(quote["n"]), 3)
		var cash: int = int(eng.get_player()["cash"])
		var res: Dictionary = eng.dispatch({"type": "LINE_RENEW", "route_id": made[1], "spec_id": to, "cars": 5})
		assert_true(res["ok"], str(res))
		assert_eq(cash - int(eng.get_player()["cash"]), int(quote["cost"]), "견적과 치른 값이 같다")
		WorldFixture.run(eng, 1500)
		var want: Dictionary = GameData.consist(GameData.get_vehicle_spec(to), 5)
		for v: Dictionary in eng.state["vehicles"]:
			assert_eq(v["spec_id"], to)
			assert_eq(int(v["cars"]), int(want["cars"]))
			assert_eq(int(v["len"]), int(want["room"]))
			assert_eq(int(v["capacity"]), int(want["cap"]))
			assert_false(v.has("swap"))
		assert_false(Renew.mixed(eng.state["vehicles"]))
		assert_false(eng.dispatch({"type": "LINE_RENEW", "route_id": made[1], "spec_id": to, "cars": 5})["ok"], "두 번 값을 받지 않는다")


func test_swap_needs_money_and_ownership() -> void:
	var made: Array = _line(2, 4)
	var eng: TycoonEngine = made[0]
	eng.state["era"] = 3
	eng.get_player()["cash"] = 10
	assert_false(eng.dispatch({"type": "LINE_RENEW", "route_id": made[1], "spec_id": _newer(eng), "cars": 5})["ok"])
	assert_eq(eng.state["vehicles"][0]["spec_id"], "rail_steam_1")
	assert_eq(int(eng.get_player()["cash"]), 10)


func test_freight_shows_as_wagons() -> void:
	var made: Array = _line(1, 4)
	var eng: TycoonEngine = made[0]
	var view := FleetView.new()
	view.engine = eng
	var v: Dictionary = eng.state["vehicles"][0]
	v["loads"] = [{"cargo": "coal", "qty": 40}]
	var names: Array = view._consist(v).map(func(c: Array) -> String: return c[0])
	assert_true(names.any(func(n: String) -> bool: return n.begins_with("wagon")), str(names))
	assert_false(names.any(func(n: String) -> bool: return n.begins_with("coach")), str(names))
	# 아직 비어 있으면 역에서 기다리는 짐을 보고 미리 화물칸을 단다
	v["loads"] = []
	for st: Dictionary in eng.state["stations"]:
		st["waiting"] = {"coal": 90.0, "passengers": 3.0}
	names = view._consist(v).map(func(c: Array) -> String: return c[0])
	assert_false(names.any(func(n: String) -> bool: return n.begins_with("coach")), str(names))
	view.free()
