extends GutTest

# 노선: 다정차, 구매 검증, 선로가 끊겼을 때의 동작 (S-03, E-07)

const A := Vector2i(4, 10)
const B := Vector2i(12, 10)
const C := Vector2i(20, 10)


# 도시 셋을 한 줄로 잇는 선로와 역
func _three_towns() -> Dictionary:
	var eng: TycoonEngine = WorldFixture.flat_world([Vector2i(4, 9), Vector2i(12, 9), Vector2i(20, 9)])
	var ids: Array = [WorldFixture.build_station(eng, A), WorldFixture.build_station(eng, B), WorldFixture.build_station(eng, C)]
	eng.dispatch({"type": "BUILD_PATH", "mode": "rail", "waypoints": [A, B, C], "strategy": "manual"})
	return {"eng": eng, "ids": ids}


func _cash(eng: TycoonEngine) -> int:
	return int(eng.get_player()["cash"])


func test_line_uses_every_station_that_was_sent() -> void:
	var fx: Dictionary = _three_towns()
	var eng: TycoonEngine = fx["eng"]
	var res: Dictionary = eng.dispatch({"type": "CREATE_ROUTE", "mode": "rail", "station_ids": fx["ids"], "spec_id": "rail_steam_1"})
	assert_true(res["ok"], res["message"])
	var route: Dictionary = eng.state["routes"][0]
	assert_eq(route["station_ids"], fx["ids"])
	assert_eq(route["stops"], [0, 8, 16], "세 역에 모두 선다")
	WorldFixture.run(eng, 900)
	assert_gte(int(eng._find_station(fx["ids"][1]).get("last_visit", -1)), 0, "가운데 역에도 선다")


func test_passengers_travel_between_middle_and_end_stops() -> void:
	var fx: Dictionary = _three_towns()
	var eng: TycoonEngine = fx["eng"]
	eng.dispatch({"type": "CREATE_ROUTE", "mode": "rail", "station_ids": fx["ids"], "spec_id": "rail_steam_1"})
	var pairs: Dictionary = {}
	for _i: int in range(2500):
		eng.step_tick()
		for b: Dictionary in eng.state["vehicles"][0]["loads"]:
			pairs["%s>%s" % [b["from"], b["to"]]] = true
	assert_gte(pairs.size(), 5, "여섯 가지 구간 중 다섯 이상에서 승객이 오간다: %s" % str(pairs.keys()))


func test_route_rejects_wrong_rival_or_unconnected_stations() -> void:
	var eng: TycoonEngine = WorldFixture.flat_world([Vector2i(4, 9), Vector2i(12, 9)], [], 1, 1)
	var a: String = WorldFixture.build_station(eng, A)
	var road: String = WorldFixture.build_station(eng, B, "road")
	var rival: String = WorldFixture.build_station(eng, C, "rail", "ai_1")
	var far: String = WorldFixture.build_station(eng, Vector2i(12, 14))
	assert_eq(String(eng.dispatch({"type": "CREATE_ROUTE", "mode": "rail", "station_ids": [a, road]})["code"]), "ERR_STATION_KIND")
	assert_eq(String(eng.dispatch({"type": "CREATE_ROUTE", "mode": "rail", "station_ids": [a, rival]})["code"]), "ERR_NOT_OWNER")
	assert_eq(String(eng.dispatch({"type": "CREATE_ROUTE", "mode": "rail", "station_ids": [a, far]})["code"]), "ERR_NOT_CONNECTED")
	assert_eq(String(eng.dispatch({"type": "CREATE_ROUTE", "mode": "rail", "station_ids": [a, "st_none"]})["code"]), "ERR_STATION_GONE")


func test_vehicle_must_match_mode_era_and_catalogue() -> void:
	var fx: Dictionary = _three_towns()
	var eng: TycoonEngine = fx["eng"]
	var rid: String = eng.dispatch({"type": "CREATE_ROUTE", "mode": "rail", "station_ids": fx["ids"]})["route_id"]
	assert_eq(String(eng.dispatch({"type": "BUY_VEHICLE", "route_id": rid, "spec_id": "road_truck_1"})["code"]), "ERR_VEHICLE_MODE")
	assert_eq(String(eng.dispatch({"type": "BUY_VEHICLE", "route_id": rid, "spec_id": "rail_hsr_3"})["code"]), "ERR_ERA_LOCKED")
	assert_eq(String(eng.dispatch({"type": "BUY_VEHICLE", "route_id": rid, "spec_id": "nope"})["code"]), "ERR_UNKNOWN_VEHICLE")
	assert_eq((eng.state["vehicles"] as Array).size(), 0)


func test_train_stops_earning_when_track_is_removed_and_resumes_after_repair() -> void:
	var fx: Dictionary = _three_towns()
	var eng: TycoonEngine = fx["eng"]
	eng.dispatch({"type": "CREATE_ROUTE", "mode": "rail", "station_ids": fx["ids"], "spec_id": "rail_steam_1"})
	WorldFixture.run(eng, 600)
	eng.dispatch({"type": "BULLDOZE", "x": 8, "y": 10})
	assert_eq(String(eng.state["routes"][0]["status"]), "broken")
	var profit: int = eng.state["routes"][0]["total_profit"]
	WorldFixture.run(eng, 1000)
	assert_eq(int(eng.state["routes"][0]["total_profit"]), profit, "선로가 없으면 벌지 못한다")
	eng.dispatch({"type": "BUILD_PATH", "mode": "rail", "from": Vector2i(7, 10), "to": Vector2i(9, 10), "strategy": "manual"})
	assert_eq(String(eng.state["routes"][0]["status"]), "ok")
	WorldFixture.run(eng, 1000)
	assert_gt(int(eng.state["routes"][0]["total_profit"]), profit, "다시 이으면 운행이 이어진다")


func test_damaged_track_slows_trains() -> void:
	var laps: Array = []
	for damaged: bool in [false, true]:
		var fx: Dictionary = _three_towns()
		var eng: TycoonEngine = fx["eng"]
		if damaged:
			eng.tile_at(Vector2i(8, 10))["damaged"] = true
		eng.dispatch({"type": "CREATE_ROUTE", "mode": "rail", "station_ids": fx["ids"], "spec_id": "rail_steam_1"})
		var ticks: int = 0
		while int(eng.state["vehicles"][0]["path_index"]) < 16 and ticks < 3000:
			eng.step_tick()
			ticks += 1
		laps.append(ticks)
	assert_gt(laps[1], laps[0] + 8, "손상 구간에서 늦어진다: %s" % str(laps))


func test_closing_a_line_sells_vehicles_and_frees_stations() -> void:
	var fx: Dictionary = _three_towns()
	var eng: TycoonEngine = fx["eng"]
	var rid: String = eng.dispatch({"type": "CREATE_ROUTE", "mode": "rail", "station_ids": fx["ids"], "spec_id": "rail_steam_1"})["route_id"]
	var before: int = _cash(eng)
	var res: Dictionary = eng.dispatch({"type": "DELETE_ROUTE", "route_id": rid})
	assert_true(res["ok"])
	assert_eq(_cash(eng), before + int(float(GameData.get_vehicle_spec("rail_steam_1")["cost"]) * Balance.RESALE_RATE))
	assert_eq((eng.state["vehicles"] as Array).size(), 0)
	assert_true(eng.dispatch({"type": "BULLDOZE", "x": A.x, "y": A.y})["ok"], "노선이 없으면 역을 철거할 수 있다")


func test_wait_full_departs_with_more_cargo() -> void:
	var first: Array = []
	for wait: bool in [false, true]:
		var fx: Dictionary = _three_towns()
		var eng: TycoonEngine = fx["eng"]
		var rid: String = eng.dispatch({"type": "CREATE_ROUTE", "mode": "rail", "station_ids": fx["ids"], "spec_id": "rail_steam_1"})["route_id"]
		eng.dispatch({"type": "SET_WAIT_FULL", "route_id": rid, "on": wait})
		while String(eng.state["vehicles"][0]["state"]) != "moving":
			eng.step_tick()
		first.append(OpsSystem.load_total(eng.state["vehicles"][0]))
	assert_gt(first[1], first[0], "기다린 쪽이 더 많이 싣고 떠난다: %s" % str(first))
