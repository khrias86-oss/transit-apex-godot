extends GutTest

# 승강장 하나에 열차 하나 (G01)

const A := Vector2i(3, 10)
const B := Vector2i(23, 10)


func _line(trains: int, all_double: bool = false) -> TycoonEngine:
	var eng: TycoonEngine = WorldFixture.flat_world([Vector2i(3, 9), Vector2i(23, 9)], [], 3, 0, 9000000)
	var ids: Array = [WorldFixture.build_station(eng, A), WorldFixture.build_station(eng, B)]
	eng.dispatch({"type": "BUILD_PATH", "mode": "rail", "from": A, "to": B, "strategy": "manual", "double": all_double})
	var rid: String = eng.dispatch({"type": "CREATE_ROUTE", "mode": "rail", "station_ids": ids})["route_id"]
	for _i: int in range(trains):
		eng.dispatch({"type": "BUY_VEHICLE", "route_id": rid, "spec_id": "rail_steam_1"})
	return eng


# 짐을 싣고 내리는 열차(타이머가 줄어드는 열차)가 승강장 수를 넘지 않고, 번호도 겹치지 않는다
func _over_capacity(eng: TycoonEngine) -> bool:
	for sid: String in eng.occ_plat:
		var held: Dictionary = eng.occ_plat[sid]
		var seen: Dictionary = {}
		for no: int in held.values():
			if seen.has(no) or no >= Traffic.platform_count(eng._find_station(sid)):
				return true
			seen[no] = true
	return false


func test_station_never_holds_more_trains_than_platforms() -> void:
	for all_double: bool in [false, true]:
		var eng: TycoonEngine = _line(7, all_double)
		for _i: int in range(6000):
			eng.step_tick()
			if _over_capacity(eng):
				fail_test("승강장보다 많은 열차 (틱 %d)" % int(eng.state["tick"]))
				return
	pass_test("넘친 적 없음")


# 양쪽 역이 모두 꽉 찬 단선에서도 모든 열차가 계속 돈을 번다
func test_full_stations_do_not_deadlock() -> void:
	var eng: TycoonEngine = _line(7)
	WorldFixture.run(eng, 9000)
	var before: Dictionary = {}
	for v: Dictionary in eng.state["vehicles"]:
		before[v["id"]] = int(v["total_profit"])
	WorldFixture.run(eng, 9000)
	for v: Dictionary in eng.state["vehicles"]:
		assert_gt(int(v["total_profit"]), int(before[v["id"]]), "%s 가 멈췄다" % v["id"])


func test_more_platforms_move_more_on_busy_double_track() -> void:
	var delivered: Array = []
	for extra: int in [0, 3]:
		var eng: TycoonEngine = _line(18, true)
		for t: Dictionary in eng.state["towns"]:
			t["population"] = 60000
		for st: Dictionary in eng.state["stations"]:
			st["platforms"] = 1
			for _k: int in range(extra):
				assert_true(eng.dispatch({"type": "ADD_PLATFORM", "station_id": st["id"]})["ok"])
		WorldFixture.run(eng, 6000)
		delivered.append(int(eng.get_player()["lifetime_delivered"]))
	gut.p("승강장 1개 %d · 4개 %d" % delivered)
	assert_gt(delivered[1], delivered[0])


func test_add_platform_checks_owner_kind_limit_and_cash() -> void:
	var eng: TycoonEngine = _line(0)
	var sid: String = eng.state["stations"][0]["id"]
	var cash: int = eng.get_player()["cash"]
	var res: Dictionary = eng.dispatch({"type": "ADD_PLATFORM", "station_id": sid})
	assert_eq(int(eng.get_player()["cash"]), cash - int(res["cost"]))
	assert_eq(int(res["platforms"]), Balance.PLATFORMS_START + 1)
	while int(eng._find_station(sid)["platforms"]) < Balance.PLATFORMS_MAX:
		eng.dispatch({"type": "ADD_PLATFORM", "station_id": sid})
	assert_eq(String(eng.dispatch({"type": "ADD_PLATFORM", "station_id": sid})["code"]), "ERR_PLATFORM_MAX")
	assert_eq(String(eng.dispatch({"type": "ADD_PLATFORM", "station_id": "st_none"})["code"]), "ERR_STATION_GONE")
	var road: String = WorldFixture.build_station(eng, Vector2i(10, 4), "road")
	assert_eq(String(eng.dispatch({"type": "ADD_PLATFORM", "station_id": road})["code"]), "ERR_STATION_KIND")
	eng.get_player()["cash"] = 10
	assert_eq(String(eng.dispatch({"type": "ADD_PLATFORM", "station_id": eng.state["stations"][1]["id"]})["code"]), "ERR_NEED_CASH")


# 저장했다 불러와도 승강장 배정이 이어져 결과가 같다
func test_platforms_survive_save_and_load() -> void:
	var eng: TycoonEngine = _line(6)
	WorldFixture.run(eng, 1234)
	eng.save_to_file("user://test_platforms.save")
	var twin := TycoonEngine.new({"seed": 1})
	assert_true(twin.load_from_file("user://test_platforms.save")["ok"])
	assert_eq(twin.occ_plat.duplicate(true), eng.occ_plat.duplicate(true).merged({}, true))
	WorldFixture.run(eng, 1500)
	WorldFixture.run(twin, 1500)
	assert_eq(int(twin.get_player()["cash"]), int(eng.get_player()["cash"]))
	DirAccess.remove_absolute("user://test_platforms.save")
