extends GutTest

# 고속도로, 고속선로, 언덕을 뚫는 터널


func _world(era: int = 3) -> TycoonEngine:
	var eng := TycoonEngine.new({"seed": 7, "width": 40, "height": 40, "start_era": era, "ai_count": 0})
	for t: Dictionary in eng.state["tiles"]:
		if int(t["y"]) == 20:
			t.merge({"terrain": "grass", "elevation": 1, "town_id": "", "industry_id": "", "station_id": "", "road_owner": "", "rail_owner": "", "lot": "", "lot_town": ""}, true)
	eng.get_player()["cash"] = 50000000
	return eng


func test_fast_ways_open_with_their_era() -> void:
	var eng: TycoonEngine = _world(1)
	assert_eq(String(eng.dispatch({"type": "BUILD_PATH", "mode": "road", "fast": true, "waypoints": [Vector2i(5, 20), Vector2i(15, 20)], "strategy": "manual"})["code"]), "ERR_ERA_LOCKED")


func test_motorway_costs_more_and_upgrades_and_undoes() -> void:
	var eng: TycoonEngine = _world()
	var pts: Array = [Vector2i(5, 20), Vector2i(15, 20)]
	var plain: Dictionary = BuildSystem.quote_path(eng, "player", "road", pts, "manual", false)
	var quick: Dictionary = BuildSystem.quote_path(eng, "player", "road", pts, "manual", false, true)
	assert_eq(int(quick["total_cost"]) - int(plain["total_cost"]), 11 * (int(GameData.COSTS["road_fast"]) - int(GameData.COSTS["road"])))
	eng.dispatch({"type": "BUILD_PATH", "mode": "road", "waypoints": pts, "strategy": "manual"})
	assert_eq(int(BuildSystem.quote_path(eng, "player", "road", pts, "manual", false, true)["total_cost"]), int(quick["total_cost"]) - int(plain["total_cost"]), "놓인 도로를 고속도로로 넓힐 때는 차액만 낸다")
	var cash: int = eng.get_player()["cash"]
	assert_true(eng.dispatch({"type": "BUILD_PATH", "mode": "road", "fast": true, "waypoints": pts, "strategy": "manual"})["ok"])
	assert_true(eng.tile_at(Vector2i(10, 20))["fast_road"])
	eng.dispatch({"type": "UNDO"})
	assert_false(eng.tile_at(Vector2i(10, 20))["fast_road"], "되돌리면 보통 도로로")
	assert_eq(int(eng.get_player()["cash"]), cash, "낸 돈도 돌아온다")


func test_speed_depends_on_the_way() -> void:
	assert_almost_eq(RouteSystem.cruise("rail", 5.21, true), 5.21, 0.001, "고속선로에서는 시속 300km")
	assert_almost_eq(RouteSystem.cruise("rail", 5.21, false), Balance.RAIL_LIMIT, 0.001, "보통 선로에서는 시속 200km까지")
	assert_almost_eq(RouteSystem.cruise("rail", 1.39, false), 1.39, 0.001, "느린 열차는 그대로")
	assert_gt(RouteSystem.cruise("road", 0.9, true), 1.4, "고속도로에서 버스가 빨라진다")
	assert_lte(RouteSystem.cruise("road", 1.6, true), Balance.ROAD_FAST_MAX)


func test_straight_way_bores_through_hills() -> void:
	var eng: TycoonEngine = _world()
	for x: int in [9, 10, 11]:
		eng.tile_at(Vector2i(x, 20)).merge({"terrain": "hill", "elevation": 3}, true)
	for t: Dictionary in eng.state["tiles"]:
		if int(t["y"]) in [19, 21]:
			t["town_id"] = "block" # 돌아가지 못하게
	var pts: Array = [Vector2i(5, 20), Vector2i(15, 20)]
	assert_eq((BuildSystem.quote_path(eng, "player", "rail", pts, "balanced", false)["tunnels"] as Array).size(), 0)
	var q: Dictionary = BuildSystem.quote_path(eng, "player", "rail", pts, "direct", false)
	assert_eq((q["tunnels"] as Array).size(), 3, "언덕 세 칸을 뚫는다")
	assert_true(eng.dispatch({"type": "BUILD_PATH", "mode": "rail", "waypoints": pts, "strategy": "direct"})["ok"])
	assert_eq(String(eng.tile_at(Vector2i(10, 20))["tunnel"]), "rail")
	assert_eq(RouteSystem._segment_speed(eng, "rail", Vector2i(8, 20), Vector2i(9, 20)), 1.0, "굴 안은 평평하다")
	assert_true(eng.dispatch({"type": "BULLDOZE", "x": 10, "y": 20})["ok"])
	assert_eq(String(eng.tile_at(Vector2i(10, 20))["tunnel"]), "")


func test_trains_slow_down_for_sharp_bends() -> void:
	var none := func(_p: Vector2i) -> bool: return false
	var straight: Array = range(12).map(func(i: int) -> Vector2i: return Vector2i(i, 0))
	for cap: float in RouteSystem.bend_caps(straight, none):
		assert_gt(cap, 90.0, "곧은 길에는 제한이 없다")
	var wide: Array = straight + range(1, 12).map(func(i: int) -> Vector2i: return Vector2i(11, i))
	var tight: Array = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(2, 1), Vector2i(2, 2), Vector2i(3, 2)]
	var w: PackedFloat32Array = RouteSystem.bend_caps(wide, none)
	var t: PackedFloat32Array = RouteSystem.bend_caps(tight, none)
	assert_gt(w[11], t[2] * 1.5, "크게 도는 길이 훨씬 빠르다")
	assert_gt(w[6], w[9], "굽이에 가까울수록 미리 줄인다")
	assert_gt(t[2], 1.4, "증기기관차는 좁은 굽이도 제 속도로 돈다")
