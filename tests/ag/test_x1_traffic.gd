extends GutTest

# X1: 기차가 서로 막혀 멈추는 문제 (#1, #2, #3, #12) 재현 및 회귀 시험


func _assert_no_collision(eng: TycoonEngine) -> bool:
	var used: Dictionary = {}
	for v: Dictionary in eng.state["vehicles"]:
		for key: int in v["body"]:
			if used.has(key):
				return false
			used[key] = v["id"]
	return true


func _over_capacity(eng: TycoonEngine) -> bool:
	for sid: String in eng.occ_plat:
		var held: Dictionary = eng.occ_plat[sid]
		var seen: Dictionary = {}
		for no: int in held.values():
			if seen.has(no) or no >= Traffic.platform_count(eng._find_station(sid)):
				return true
			seen[no] = true
	return false


func _build_multi_station(eng: TycoonEngine, pos: Vector2i, length: int = 5, axis: String = "h") -> String:
	var res: Dictionary = eng.dispatch({"type": "BUILD_STATION", "kind": "rail", "x": pos.x, "y": pos.y, "length": length, "axis": axis})
	assert_true(res["ok"], "다중 칸 역 건설 실패: %s" % str(res))
	return String(res["station_id"])


# ===== #1: 다중 칸 역에서 대기선 탈출(waited > KNOT_AFTER)한 열차가 둘째 역 칸에서 멈추지 않는다 =====
func test_1_multi_tile_station_yard_escape_exits_single_and_double() -> void:
	for is_double: bool in [false, true]:
		var eng: TycoonEngine = WorldFixture.flat_world([Vector2i(6, 7), Vector2i(24, 7)], [], 2, 0, 9000000)
		var sid_a: String = _build_multi_station(eng, Vector2i(6, 10), 5, "h")
		var sid_b: String = _build_multi_station(eng, Vector2i(24, 10), 5, "h")
		assert_true(eng.dispatch({"type": "BUILD_PATH", "mode": "rail", "from": Vector2i(6, 10), "to": Vector2i(24, 10), "strategy": "manual", "double": is_double})["ok"])
		var rid: String = eng.dispatch({"type": "CREATE_ROUTE", "mode": "rail", "station_ids": [sid_a, sid_b]})["route_id"]
		var route: Dictionary = eng._find_route(rid)
		# 역 A 가운데(0) 뒤에 역 칸이 둘(1, 2) 더 있고 3부터 바깥 선로다
		assert_eq(int(route["kinds"][0]), Traffic.STATION)
		assert_eq(int(route["kinds"][1]), Traffic.STATION)
		assert_eq(int(route["kinds"][2]), Traffic.STATION)
		assert_ne(int(route["kinds"][3]), Traffic.STATION)

		for _i: int in range(3):
			assert_true(eng.dispatch({"type": "BUY_VEHICLE", "route_id": rid, "spec_id": "rail_steam_1"})["ok"])
		var v1: Dictionary = eng.state["vehicles"][0]
		var v2: Dictionary = eng.state["vehicles"][1]
		var v3: Dictionary = eng.state["vehicles"][2]

		# v2, v3가 역 A 승강장 2개를 모두 점유한 채 적재 중이고, v1은 승강장을 비운 대기선 상태에서 KNOT_AFTER를 넘긴다
		assert_true(Traffic.at_platform(eng, v2, route))
		assert_true(Traffic.at_platform(eng, v3, route))
		v2["state"] = "loading"
		v2["timer"] = 400
		v3["state"] = "loading"
		v3["timer"] = 400
		v1["state"] = "waiting"
		v1["waited"] = Traffic.KNOT_AFTER + 4
		v1["plats"] = {}
		v1["body"] = []

		for _t: int in range(220):
			eng.step_tick()
			assert_true(_assert_no_collision(eng), "충돌 없음")
			assert_false(_over_capacity(eng), "승강장 정원 초과 없음")
		# v1은 역 A의 둘째 칸(1)에서 멈추지 않고 바깥 선로(>= 3)로 빠져나가야 한다
		assert_gt(int(v1["path_index"]), 2, "복선=%s: 대기선 탈출 열차가 역 안(index=%d, state=%s)에 갇히면 안 된다" % [str(is_double), int(v1["path_index"]), String(v1["state"])])


# ===== #2: 1칸 역 사이의 짧은 복선에서 _room_beyond가 작동해 교착·후진 없이 달린다 =====
func test_2_one_tile_stations_short_double_track_respects_room_beyond() -> void:
	var eng: TycoonEngine = WorldFixture.flat_world([Vector2i(5, 8), Vector2i(11, 8)], [], 2, 0, 9000000)
	var sid_a: String = WorldFixture.build_station(eng, Vector2i(5, 10))
	var sid_b: String = WorldFixture.build_station(eng, Vector2i(11, 10))
	assert_true(eng.dispatch({"type": "BUILD_PATH", "mode": "rail", "from": Vector2i(5, 10), "to": Vector2i(11, 10), "strategy": "manual", "double": true})["ok"])
	var rid: String = eng.dispatch({"type": "CREATE_ROUTE", "mode": "rail", "station_ids": [sid_a, sid_b]})["route_id"]
	var route: Dictionary = eng._find_route(rid)
	assert_eq(int(route["kinds"][0]), Traffic.STATION)
	assert_eq(int(route["kinds"][1]), Traffic.DOUBLE)
	assert_eq(int(route["kinds"][6]), Traffic.STATION)

	# 5칸 길이 열차 4대: 2대는 A, 2대는 B. 복선 5칸 < need(5 + 3 + 2 = 10)
	for _i: int in range(4):
		assert_true(eng.dispatch({"type": "BUY_VEHICLE", "route_id": rid, "spec_id": "rail_electric_2", "cars": 8})["ok"])
	var v_a1: Dictionary = eng.state["vehicles"][0]
	var v_a2: Dictionary = eng.state["vehicles"][1]
	var v_b1: Dictionary = eng.state["vehicles"][2]
	var v_b2: Dictionary = eng.state["vehicles"][3]
	OpsSystem.place_at_stop(v_b1, route, 6)
	OpsSystem.place_at_stop(v_b2, route, 6)

	# B 승강장 2개가 모두 찼을 때 A에서 1칸 역을 떠나는 열차는 짧은 복선으로 미리 진입하면 안 된다
	assert_true(Traffic.at_platform(eng, v_a1, route))
	assert_true(Traffic.at_platform(eng, v_a2, route))
	assert_true(Traffic.at_platform(eng, v_b1, route))
	assert_true(Traffic.at_platform(eng, v_b2, route))
	assert_false(Traffic.request(eng, v_a1, route, 1, 1), "짧은 복선 너머 역이 만석이면 1칸 역에서도 출발하면 안 된다")

	# 4대 모두 동시에 출발을 시도하게 둔 뒤 3,000틱 운행: 후진(Unstick) 개입·충돌·장기 정체 없이 모든 열차가 돈을 번다
	for v: Dictionary in eng.state["vehicles"]:
		v["state"] = "moving"
		v["timer"] = 0
	var backed: int = 0
	var worst_wait: int = 0
	for _t: int in range(3000):
		eng.step_tick()
		if not _assert_no_collision(eng):
			fail_test("짧은 복선에서 충돌 (틱 %d)" % int(eng.state["tick"]))
			return
		for v: Dictionary in eng.state["vehicles"]:
			if v["state"] == "backing":
				backed += 1
			worst_wait = maxi(worst_wait, int(v["waited"]))
	assert_eq(backed, 0, "짧은 복선 교착으로 Unstick 후진이 일어나면 안 된다(backed=%d)" % backed)
	assert_lt(worst_wait, 300, "어떤 열차도 오래 막히지 않는다(최장 %d틱)" % worst_wait)
	for v: Dictionary in eng.state["vehicles"]:
		assert_gt(int(v["total_profit"]), 0, "%s 가 운행을 못 했다" % v["id"])
