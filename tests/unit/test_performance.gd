extends GutTest

# 큰 회사에서도 한 틱이 예산(4ms) 안에 끝난다


func test_tick_budget_with_200_vehicles() -> void:
	var eng: TycoonEngine = WorldFixture.flat_world([Vector2i(3, 4), Vector2i(24, 4), Vector2i(3, 14), Vector2i(24, 14), Vector2i(3, 23), Vector2i(24, 23)], [], 3, 0, 900000000)
	for y: int in [4, 14, 23]:
		for k: int in range(2):
			var row: int = y + 1 + k
			var a: String = WorldFixture.build_station(eng, Vector2i(3, row))
			var b: String = WorldFixture.build_station(eng, Vector2i(24, row))
			eng.dispatch({"type": "BUILD_PATH", "mode": "rail", "from": Vector2i(3, row), "to": Vector2i(24, row), "strategy": "manual", "double": true})
			var rid: String = eng.dispatch({"type": "CREATE_ROUTE", "mode": "rail", "station_ids": [a, b]})["route_id"]
			for _i: int in range(34):
				eng.dispatch({"type": "BUY_VEHICLE", "route_id": rid, "spec_id": "rail_steam_1"})
	assert_gte((eng.state["vehicles"] as Array).size(), 200)
	WorldFixture.run(eng, 300)
	var t0: int = Time.get_ticks_usec()
	WorldFixture.run(eng, 600)
	var ms: float = float(Time.get_ticks_usec() - t0) / 600000.0
	gut.p("차량 %d대 틱당 %.2f ms" % [(eng.state["vehicles"] as Array).size(), ms])
	assert_lt(ms, 8.0, "CI 기계 기준 8ms(목표 기기 4ms)")
