extends GutTest

# X1: 기차가 서로 막혀 멈추는 문제 (#1, #2, #3, #12) 재현 및 회귀 시험

const SAVE_PATH: String = "user://gut_x1_legacy.save"


func after_each() -> void:
	for suffix: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(SAVE_PATH + suffix):
			DirAccess.remove_absolute(SAVE_PATH + suffix)


func _write_raw_save(st: Dictionary, version: int, rng_state: int = 7) -> void:
	var f: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	f.store_buffer(SaveCodec.MAGIC.to_ascii_buffer())
	f.store_32(version)
	var raw: PackedByteArray = var_to_bytes({"state": st, "rng_state": rng_state})
	f.store_32(raw.size())
	f.store_buffer(raw.compress(FileAccess.COMPRESSION_DEFLATE))
	f.close()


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


# ===== #3(틀린 지적 검증): 역 출구 앞 교차에서 _way_out에 _crosses 예외를 두지 않아도 교착하지 않고 겹침도 막는다 =====
func test_3_station_exit_crossing_yields_without_deadlock_or_overlap() -> void:
	var eng: TycoonEngine = WorldFixture.flat_world([Vector2i(6, 7), Vector2i(22, 7), Vector2i(9, 3), Vector2i(9, 17)], [], 2, 0, 9000000)
	var sid_a: String = _build_multi_station(eng, Vector2i(6, 10), 5, "h")
	var sid_b: String = _build_multi_station(eng, Vector2i(22, 10), 5, "h")
	var sid_c: String = WorldFixture.build_station(eng, Vector2i(9, 4))
	var sid_d: String = WorldFixture.build_station(eng, Vector2i(9, 16))
	# 역 A 출구 바로 앞 (9,10)에서 두 노선이 직교한다
	assert_true(eng.dispatch({"type": "BUILD_PATH", "mode": "rail", "from": Vector2i(6, 10), "to": Vector2i(22, 10), "strategy": "manual", "double": false})["ok"])
	assert_true(eng.dispatch({"type": "BUILD_PATH", "mode": "rail", "from": Vector2i(9, 4), "to": Vector2i(9, 16), "strategy": "manual", "double": false})["ok"])
	assert_true(eng.dispatch({"type": "BUILD_PATH", "mode": "rail", "waypoints": [Vector2i(9, 16), Vector2i(2, 16), Vector2i(2, 10), Vector2i(4, 10)], "strategy": "manual", "double": false})["ok"])
	var r1_id: String = eng.dispatch({"type": "CREATE_ROUTE", "mode": "rail", "station_ids": [sid_a, sid_b]})["route_id"]
	var r2_id: String = eng.dispatch({"type": "CREATE_ROUTE", "mode": "rail", "station_ids": [sid_c, sid_d, sid_a]})["route_id"]
	var r1: Dictionary = eng._find_route(r1_id)
	var r2: Dictionary = eng._find_route(r2_id)
	eng._find_station(sid_a)["platforms"] = 1

	assert_true(eng.dispatch({"type": "BUY_VEHICLE", "route_id": r1_id, "spec_id": "rail_steam_1"})["ok"])
	assert_true(eng.dispatch({"type": "BUY_VEHICLE", "route_id": r2_id, "spec_id": "rail_steam_1"})["ok"])
	var v1: Dictionary = eng.state["vehicles"][0]
	var v2: Dictionary = eng.state["vehicles"][1]

	# 직접 재현: v2가 역 A 출구 교차 칸 (9,10)에 걸쳐 있고, v1은 역 A 정차 칸에서 KNOT_AFTER 넘게 대기 중이다
	var cross_idx_r1: int = 3
	var cross_idx_r2: int = (r2["path"] as Array).find(Vector2(9, 10))
	assert_eq(Vector2i(r1["path"][cross_idx_r1]), Vector2i(9, 10))
	assert_gt(cross_idx_r2, 0)
	v2["path_index"] = cross_idx_r2
	v2["next"] = -1
	v2["direction"] = 1
	v2["state"] = "waiting"
	Traffic._occupy(eng, v2, r2, cross_idx_r2, 1)
	assert_true(Traffic._crosses(eng, v2["id"], r1, cross_idx_r1, 1), "직교 교차로 판정되어야 한다")

	assert_true(Traffic.at_platform(eng, v1, r1))
	v1["state"] = "waiting"
	v1["waited"] = Traffic.KNOT_AFTER + 4
	# _way_out은 교차 칸에 다른 열차가 걸쳐 있을 때 역 밖으로 성급히 밀어내지 않으며(겹침·선점 방지),
	# 대기 중이던 v1은 역 승강장을 비워(yield_platform) v2 진입을 절대 막지 않는다
	assert_false(Traffic.request(eng, v1, r1, 1, 1), "교차 칸에 열차가 있으면 역에서 미리 출발하지 않는다")
	assert_true((v1["run"] as Array).is_empty(), "바깥 단선을 미리 선점하지 않는다")
	Traffic.yield_platform(eng, v1, r1)
	assert_eq(Traffic.trains_at(eng, sid_a), 0, "오래 막힌 출발 열차는 승강장을 비워 교차 열차의 역 진입을 막지 않는다")

	# 이어서 2,500틱 실제 운행: 교착도 열차 겹침도 없이 두 열차 모두 정상 운행한다
	var worst_wait: int = 0
	for _t: int in range(2500):
		eng.step_tick()
		if not _assert_no_collision(eng):
			fail_test("역 출구 교차에서 열차 겹침 (틱 %d)" % int(eng.state["tick"]))
			return
		for v: Dictionary in eng.state["vehicles"]:
			worst_wait = maxi(worst_wait, int(v["waited"]))
	assert_lt(worst_wait, 400, "역 출구 교차에서 영영 막히지 않는다(최장 %d틱)" % worst_wait)
	for v: Dictionary in eng.state["vehicles"]:
		assert_gt(int(v["total_profit"]), 0, "%s 가 정상 운행했다" % v["id"])


# ===== #12: 옛 저장(v2 및 bend/fast 없는 v3)을 불러올 때 노선의 bend·fast가 복원된다 =====
func test_12_legacy_save_restores_bend_and_fast() -> void:
	var eng: TycoonEngine = WorldFixture.flat_world([Vector2i(4, 8), Vector2i(16, 18)], [], 3, 0, 9000000)
	var sid_a: String = WorldFixture.build_station(eng, Vector2i(4, 10))
	var sid_b: String = WorldFixture.build_station(eng, Vector2i(16, 16))
	var pts: Array = [Vector2i(4, 10), Vector2i(10, 10), Vector2i(10, 16), Vector2i(16, 16)]
	assert_true(eng.dispatch({"type": "BUILD_PATH", "mode": "rail", "waypoints": pts, "strategy": "manual", "fast": true})["ok"])
	var rid: String = eng.dispatch({"type": "CREATE_ROUTE", "mode": "rail", "station_ids": [sid_a, sid_b], "spec_id": "rail_hsr_3"})["route_id"]
	var orig_route: Dictionary = eng._find_route(rid)
	var orig_bend: PackedFloat32Array = (orig_route["bend"] as PackedFloat32Array).duplicate()
	var orig_fast: PackedByteArray = (orig_route["fast"] as PackedByteArray).duplicate()
	assert_gt(orig_bend.size(), 0)
	assert_lt(orig_bend[6], 5.0, "90도 굽이에 감속 제한이 있어야 한다")
	assert_true(orig_fast.has(1), "고속선로 표시가 있어야 한다")

	WorldFixture.run(eng, 150)

	# (a) bend 도입 이전 v3 저장
	var st_v3: Dictionary = eng.state.duplicate(true)
	st_v3["routes"][0].erase("bend")
	st_v3["routes"][0].erase("fast")
	_write_raw_save(st_v3, 3, eng.rng.state)
	var loaded_v3 := TycoonEngine.new({"seed": 1})
	assert_true(loaded_v3.load_from_file(SAVE_PATH)["ok"])
	var r_v3: Dictionary = loaded_v3.state["routes"][0]
	assert_true(r_v3.has("bend"), "옛 v3 저장에서도 bend가 복원되어야 한다")
	assert_true(r_v3.has("fast"), "옛 v3 저장에서도 fast가 복원되어야 한다")
	assert_eq(r_v3.get("bend", PackedFloat32Array()), orig_bend, "복원된 bend가 원래와 같아야 한다")
	assert_eq(r_v3.get("fast", PackedByteArray()), orig_fast, "복원된 fast가 원래와 같아야 한다")

	# (b) v2 저장
	var st_v2: Dictionary = eng.state.duplicate(true)
	st_v2["routes"][0].erase("bend")
	st_v2["routes"][0].erase("fast")
	for k: String in ["ext", "mission"]:
		st_v2.erase(k)
	_write_raw_save(st_v2, 2, eng.rng.state)
	var loaded_v2 := TycoonEngine.new({"seed": 1})
	assert_true(loaded_v2.load_from_file(SAVE_PATH)["ok"])
	var r_v2: Dictionary = loaded_v2.state["routes"][0]
	assert_true(r_v2.has("bend"), "v2 저장에서도 bend가 복원되어야 한다")
	assert_true(r_v2.has("fast"), "v2 저장에서도 fast가 복원되어야 한다")
	assert_eq(r_v2.get("bend", PackedFloat32Array()), orig_bend)
	assert_eq(r_v2.get("fast", PackedByteArray()), orig_fast)

	# 같은 씨앗·상태에서 불러온 v3와 원본이 1,000틱 뒤 완전히 같은 상태여야 한다(결정성)
	WorldFixture.run(eng, 1000)
	WorldFixture.run(loaded_v3, 1000)
	assert_eq(loaded_v3.state_hash(), eng.state_hash(), "불러온 뒤 굽이 감속과 고속선로 속도가 원본과 완전히 같아야 한다")
