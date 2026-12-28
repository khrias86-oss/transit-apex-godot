extends GutTest

# 운임은 거리와 시간으로 정해지고, 역을 늘려도 화물이 복제되지 않는다 (E-03, S-05)

const A := Vector2i(4, 10)
const B := Vector2i(16, 10)


func _line(waypoints: Array) -> TycoonEngine:
	var eng: TycoonEngine = WorldFixture.flat_world([Vector2i(4, 9), Vector2i(16, 9)])
	var ids: Array = [WorldFixture.build_station(eng, A), WorldFixture.build_station(eng, B)]
	eng.dispatch({"type": "BUILD_PATH", "mode": "rail", "waypoints": waypoints, "strategy": "manual"})
	assert_true(eng.dispatch({"type": "CREATE_ROUTE", "mode": "rail", "station_ids": ids, "spec_id": "rail_steam_1"})["ok"])
	return eng


func test_straight_track_earns_more_than_a_detour() -> void:
	var straight: TycoonEngine = _line([A, B])
	var detour: TycoonEngine = _line([A, Vector2i(4, 18), Vector2i(16, 18), B])
	assert_gt((detour.state["routes"][0]["path"] as Array).size(), (straight.state["routes"][0]["path"] as Array).size() + 10)
	WorldFixture.run(straight, 6000)
	WorldFixture.run(detour, 6000)
	assert_gt(int(straight.state["routes"][0]["total_profit"]), int(detour.state["routes"][0]["total_profit"]), "곧은 노선이 더 번다")


func test_fare_depends_on_distance_and_punctuality_not_track_length() -> void:
	var quick: float = Fare.quote("passengers", 10, 12.0, 5.0)
	var slow: float = Fare.quote("passengers", 10, 12.0, 25.0)
	assert_gt(quick, slow, "늦으면 덜 받는다")
	assert_almost_eq(Fare.quote("coal", 10, 24.0, Fare.par_days(24.0)), 2.0 * Fare.quote("coal", 10, 12.0, Fare.par_days(12.0)), 0.5, "제시간이면 거리에 비례한다")
	var coal_loss: float = 1.0 - Fare.time_factor("coal", 12.0, 20.0)
	var chip_loss: float = 1.0 - Fare.time_factor("semiconductors", 12.0, 20.0)
	assert_gt(chip_loss, coal_loss * 2.0, "반도체는 석탄보다 지연에 민감하다")


func test_extra_stations_do_not_multiply_production() -> void:
	var totals: Array = []
	for extra: int in [0, 3]:
		var eng: TycoonEngine = WorldFixture.flat_world([Vector2i(20, 20)], [["coal_mine", Vector2i(6, 6)], ["steel_mill", Vector2i(18, 6)]])
		var ids: Array = [WorldFixture.build_station(eng, Vector2i(6, 7)), WorldFixture.build_station(eng, Vector2i(18, 7))]
		var spots: Array = [Vector2i(5, 7), Vector2i(7, 7), Vector2i(8, 7)]
		for i: int in range(extra):
			ids.insert(0, WorldFixture.build_station(eng, spots[i]))
		eng.dispatch({"type": "BUILD_PATH", "mode": "rail", "from": Vector2i(5, 7), "to": Vector2i(18, 7), "strategy": "manual"})
		var made: Dictionary = eng.dispatch({"type": "CREATE_ROUTE", "mode": "rail", "station_ids": ids, "spec_id": "rail_steam_1"})
		assert_true(made["ok"], made["message"])
		# 하루치 생산만 비교한다
		for st: Dictionary in eng.state["stations"]:
			st["waiting"] = {}
		SupplySystem.produce_daily(eng)
		var total: float = 0.0
		for st: Dictionary in eng.state["stations"]:
			total += float(st["waiting"].get("coal", 0.0))
		totals.append(total)
	assert_gt(totals[0], 0.0)
	assert_almost_eq(totals[1], totals[0], 0.01, "역이 4개여도 탄광 생산량은 같다")


func test_unserved_station_collects_nothing() -> void:
	var eng: TycoonEngine = WorldFixture.flat_world([Vector2i(4, 9)])
	WorldFixture.build_station(eng, A)
	WorldFixture.run(eng, 300)
	assert_true((eng.state["stations"][0]["waiting"] as Dictionary).is_empty(), "차가 안 다니는 역에는 화물이 쌓이지 않는다")


func test_rating_rises_with_service_and_falls_when_neglected() -> void:
	var eng: TycoonEngine = _line([A, B])
	WorldFixture.run(eng, 2000)
	var served: int = eng.state["stations"][0]["rating"]
	eng.dispatch({"type": "SELL_VEHICLE", "vehicle_id": eng.state["vehicles"][0]["id"]})
	WorldFixture.run(eng, 900)
	assert_lt(int(eng.state["stations"][0]["rating"]), served, "방치하면 평점이 떨어진다")


func test_served_town_grows_faster() -> void:
	var eng: TycoonEngine = WorldFixture.flat_world([Vector2i(4, 9), Vector2i(16, 9), Vector2i(10, 22)])
	eng.dispatch({"type": "BUILD_LINE", "mode": "rail", "from": Vector2i(4, 9), "to": Vector2i(16, 9), "count": 2})
	WorldFixture.run(eng, 300 * 14)
	assert_gt(int(eng.state["towns"][0]["population"]), int(eng.state["towns"][2]["population"]) + 200, "교통이 있는 도시가 더 자란다")
