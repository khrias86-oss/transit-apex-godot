extends GutTest

# E-04: 남의 시설을 부수거나 되돌리기로 이득을 보는 방법이 없다.


func _cash(eng: TycoonEngine) -> int:
	return int(eng.get_player()["cash"])


func _tile(eng: TycoonEngine, p: Vector2i) -> Dictionary:
	return eng.state["tiles"][p.y * int(eng.state["width"]) + p.x]


# AI가 지은 역과 선로가 있는 세계
func _world_with_rival() -> TycoonEngine:
	var eng: TycoonEngine = WorldFixture.create_era3_world()
	var t: Array = eng.state["towns"]
	var a: Vector2i = eng._find_free_adj(Vector2i(int(t[0]["x"]), int(t[0]["y"])))
	var b: Vector2i = eng._find_free_adj(Vector2i(int(t[1]["x"]), int(t[1]["y"])))
	eng.dispatch({"type": "BUILD_STATION", "kind": "rail", "x": a.x, "y": a.y}, "ai_1")
	eng.dispatch({"type": "BUILD_STATION", "kind": "rail", "x": b.x, "y": b.y}, "ai_1")
	eng.dispatch({"type": "BUILD_PATH", "mode": "rail", "from": a, "to": b}, "ai_1")
	return eng


func test_cannot_demolish_rival_station_or_track() -> void:
	var eng: TycoonEngine = _world_with_rival()
	var st: Dictionary = eng.state["stations"][0]
	var before: String = eng.state_hash()
	assert_false(eng.dispatch({"type": "BULLDOZE", "x": st["x"], "y": st["y"]})["ok"], "경쟁사 역 철거 거부")
	for t: Dictionary in eng.state["tiles"]:
		if t["rail_owner"] == "ai_1" and t["station_id"] == "":
			assert_false(eng.dispatch({"type": "BULLDOZE", "x": t["x"], "y": t["y"]})["ok"], "경쟁사 선로 철거 거부")
			break
	assert_eq(eng.state_hash(), before, "아무것도 바뀌지 않는다")


func test_cannot_place_station_on_rival_track() -> void:
	var eng: TycoonEngine = _world_with_rival()
	for t: Dictionary in eng.state["tiles"]:
		if t["rail_owner"] == "ai_1" and t["station_id"] == "" and t["terrain"] != "water" and t["terrain"] != "mountain":
			var res: Dictionary = eng.dispatch({"type": "BUILD_STATION", "kind": "rail", "x": t["x"], "y": t["y"]})
			assert_false(res["ok"], "경쟁사 선로 위에 역을 지어 빼앗을 수 없다")
			assert_eq(String(t["rail_owner"]), "ai_1")
			return
	fail_test("픽스처에 경쟁사 선로가 없다")


func test_build_and_undo_never_makes_money() -> void:
	var eng: TycoonEngine = WorldFixture.create_era3_world()
	var t0: Dictionary = eng.state["towns"][0]
	var a: Vector2i = eng._find_free_adj(Vector2i(int(t0["x"]), int(t0["y"])))
	var start: int = _cash(eng)
	for i: int in range(20):
		var built: Dictionary = eng.dispatch({"type": "BUILD_STATION", "kind": "rail", "x": a.x, "y": a.y})
		assert_true(built["ok"])
		if i % 2 == 0:
			for _t: int in range(60):
				eng.step_tick()
		eng.dispatch({"type": "UNDO"})
	assert_lte(_cash(eng), start, "건설과 되돌리기를 반복해도 돈이 늘지 않는다")


func test_undo_refunds_only_what_is_still_standing() -> void:
	var eng: TycoonEngine = WorldFixture.create_era3_world()
	var t0: Dictionary = eng.state["towns"][0]
	var t1: Dictionary = eng.state["towns"][1]
	var a: Vector2i = eng._find_free_adj(Vector2i(int(t0["x"]), int(t0["y"])))
	var b: Vector2i = eng._find_free_adj(Vector2i(int(t1["x"]), int(t1["y"])))
	var start: int = _cash(eng)
	var tiles: Array = eng.preview_path("rail", a, b)["tiles"]
	eng.dispatch({"type": "BUILD_PATH", "mode": "rail", "from": a, "to": b})
	var spent: int = start - _cash(eng)
	for p: Vector2i in tiles:
		eng.dispatch({"type": "BULLDOZE", "x": p.x, "y": p.y})
	eng.dispatch({"type": "UNDO"})
	assert_lt(_cash(eng), start - spent / 2, "이미 철거한 선로는 되돌리기로 돈을 돌려받지 못한다")


func test_track_used_by_a_route_cannot_be_undone() -> void:
	var fx: Dictionary = WorldFixture.create_connected_rail_world()
	var eng: TycoonEngine = fx["engine"]
	var res: Dictionary = eng.dispatch({"type": "UNDO"})
	assert_false(res["ok"], "노선이 쓰는 선로는 되돌릴 수 없다")
	assert_eq(String(res["code"]), "ERR_IN_USE")


func test_station_used_by_a_route_cannot_be_demolished() -> void:
	var fx: Dictionary = WorldFixture.create_connected_rail_world()
	var eng: TycoonEngine = fx["engine"]
	var res: Dictionary = eng.dispatch({"type": "BULLDOZE", "x": fx["s0"].x, "y": fx["s0"].y})
	assert_false(res["ok"])
	assert_eq(String(res["code"]), "ERR_IN_USE")
	assert_eq((eng.state["stations"] as Array).size(), 2)


func test_double_track_upgrade_charges_only_for_missing_tracks() -> void:
	var eng: TycoonEngine = WorldFixture.create_era3_world()
	var t0: Dictionary = eng.state["towns"][0]
	var t1: Dictionary = eng.state["towns"][1]
	var a: Vector2i = eng._find_free_adj(Vector2i(int(t0["x"]), int(t0["y"])))
	var b: Vector2i = eng._find_free_adj(Vector2i(int(t1["x"]), int(t1["y"])))
	eng.dispatch({"type": "BUILD_PATH", "mode": "rail", "from": a, "to": b, "double": true})
	var after_first: int = _cash(eng)
	eng.dispatch({"type": "BUILD_PATH", "mode": "rail", "from": a, "to": b, "double": true})
	assert_eq(_cash(eng), after_first, "이미 복선인 구간에는 다시 돈을 내지 않는다")
	assert_gt(int(_tile(eng, a)["rail_level"]), 1)
