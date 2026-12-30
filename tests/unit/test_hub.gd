extends GutTest

# 환승 터미널: 붙어 있는 다른 종류의 역은 손님과 짐을 함께 쓰고, 짐을 갈아 실을 수 있다


func test_neighbours_share_waiting_and_pass_cargo_on() -> void:
	var eng: TycoonEngine = WorldFixture.flat_world([Vector2i(3, 9), Vector2i(23, 9)], [], 3)
	eng.get_player()["cash"] = 90000000
	var a: Dictionary = eng.dispatch({"type": "BUILD_STATION", "kind": "road", "x": 12, "y": 14})
	var b: Dictionary = eng.dispatch({"type": "BUILD_STATION", "kind": "rail", "x": 13, "y": 14})
	var c: Dictionary = eng.dispatch({"type": "BUILD_STATION", "kind": "rail", "x": 18, "y": 14})
	assert_true(a["ok"] and b["ok"] and c["ok"], str([a, b, c]))
	var road: Dictionary = eng._find_station(a["station_id"])
	var rail: Dictionary = eng._find_station(b["station_id"])
	var far: Dictionary = eng._find_station(c["station_id"])
	assert_eq(Hub.links(eng, road).map(func(s: Dictionary) -> String: return s["id"]), [rail["id"]])
	assert_true(Hub.links(eng, far).is_empty(), "떨어져 있으면 따로다")
	road["waiting"] = {"coal": 30.0}
	rail["waiting"] = {"coal": 20.0}
	assert_eq(Hub.stock(eng, rail, "coal", false), 50)
	Hub.draw(eng, rail, "coal", 35, false)
	assert_almost_eq(float(road["waiting"]["coal"]) + float(rail["waiting"]["coal"]), 15.0, 0.01)
	# 갈아 싣는 짐은 정말로 받는 곳으로 갈 때만 보인다
	rail["xfer"] = {"coal": 8.0}
	assert_eq(Hub.stock(eng, road, "coal", false), 15)
	assert_eq(Hub.stock(eng, road, "coal", true), 23)
	# 기차 노선이 석탄을 받는 역에 닿으면, 트럭 정류장도 석탄을 받아 넘긴다
	far["accepts"] = ["coal"]
	eng.state["routes"].append({"id": "r1", "owner_id": "player", "status": "ok", "mode": "rail", "station_ids": [rail["id"], far["id"]], "stops": [0, 5], "path": []})
	assert_true(Hub.passes_on(eng, road, "coal", "r0"))
	assert_false(Hub.passes_on(eng, road, "coal", "r1"), "제 노선으로 되돌아가지 않는다")
	assert_false(Hub.passes_on(eng, road, "passengers", "r0"))
