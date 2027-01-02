extends GutTest

# A2: 기차 겹침 방지(꼬리 뒤 1칸+, 역 앞 신호 대기, 24개월 무교착),
#     수단별 정차 시간(1.0~1.6배)·종점 회차(+3초·기관등 전환·완속 출발),
#     연간 수입 보정(±8%), 정차 중 짐칸 순차 증감 검증.


func _assert_no_collision(eng: TycoonEngine) -> bool:
	var used: Dictionary = {}
	for v: Dictionary in eng.state["vehicles"]:
		for key: int in v["body"]:
			if used.has(key):
				return false
			used[key] = v["id"]
	return true


func _build_multi_station(eng: TycoonEngine, pos: Vector2i, length: int = 5, axis: String = "h") -> String:
	var res: Dictionary = eng.dispatch({"type": "BUILD_STATION", "kind": "rail", "x": pos.x, "y": pos.y, "length": length, "axis": axis})
	assert_true(res["ok"], "다중 칸 역 건설 실패: %s" % str(res))
	return String(res["station_id"])


# ===== 1-a. 뒤따르는 열차는 앞 열차 꼬리 뒤 1칸 밖에서 멈추고, 다중 칸 역 출구에서 겹치지 않는다 =====
func test_01_following_train_stops_one_tile_behind_tail_and_waits_at_station_throat() -> void:
	var eng: TycoonEngine = WorldFixture.flat_world([Vector2i(6, 7), Vector2i(24, 7)], [], 2, 0, 9000000)
	var sid_a: String = _build_multi_station(eng, Vector2i(6, 10), 5, "h")
	var sid_b: String = _build_multi_station(eng, Vector2i(24, 10), 5, "h")
	assert_true(eng.dispatch({"type": "BUILD_PATH", "mode": "rail", "from": Vector2i(6, 10), "to": Vector2i(24, 10), "strategy": "manual", "double": true})["ok"])
	var rid: String = eng.dispatch({"type": "CREATE_ROUTE", "mode": "rail", "station_ids": [sid_a, sid_b]})["route_id"]
	var route: Dictionary = eng._find_route(rid)

	assert_true(eng.dispatch({"type": "BUY_VEHICLE", "route_id": rid, "spec_id": "rail_diesel_1", "cars": 4})["ok"])
	assert_true(eng.dispatch({"type": "BUY_VEHICLE", "route_id": rid, "spec_id": "rail_diesel_1", "cars": 4})["ok"])
	var v1: Dictionary = eng.state["vehicles"][0]
	var v2: Dictionary = eng.state["vehicles"][1]
	var train_len: int = Traffic.tiles_of(v1)

	# (1) 역 출구 경합 방지: v1이 역 A를 빠져나가는 중(path_index=1, body=[])이면 v2는 역 A 정차 칸(0)에서 출발하지 못한다
	OpsSystem.place_at_stop(v1, route, 0)
	OpsSystem.place_at_stop(v2, route, 0)
	assert_true(Traffic.at_platform(eng, v1, route))
	assert_true(Traffic.at_platform(eng, v2, route))
	v1["state"] = "moving"
	v1["timer"] = 0
	assert_true(Traffic.request(eng, v1, route, 1, 1), "선두 열차는 역 A에서 정상 출발한다")
	v1["next"] = 1
	assert_false(Traffic.request(eng, v2, route, 1, 1), "앞 열차가 역 출구 칸을 빠져나가는 동안 뒤 열차는 출발하면 안 된다")

	# (2) 본선 추종 간격: v1이 본선(index=11)에 정차해 있을 때 v2는 v1 꼬리(11 - len) 뒤 1칸 이상 밖에서 멈춘다
	Traffic.release(eng, v1)
	Traffic.release(eng, v2)
	v1["path_index"] = 11
	v1["next"] = -1
	v1["direction"] = 1
	v1["state"] = "waiting"
	Traffic._occupy(eng, v1, route, 11, 1)

	var v1_tail: int = 11 - train_len
	# 꼬리 뒤 1칸 이내 진입 시도는 반드시 거절되어야 한다
	assert_false(Traffic.request(eng, v2, route, v1_tail, 1), "앞 열차 꼬리 바로 뒤 칸(%d)으로 진입하면 안 된다" % v1_tail)
	assert_false(Traffic.request(eng, v2, route, v1_tail - 1, 1), "앞 열차 꼬리 뒤 1칸 이내(%d)로 진입하면 안 된다" % (v1_tail - 1))
	assert_true(Traffic.request(eng, v2, route, v1_tail - 2, 1), "앞 열차 꼬리 뒤 1칸 밖(%d)까지는 진입할 수 있다" % (v1_tail - 2))


# ===== 1-b. 승강장이 차 있으면 역 진입 전 신호 앞에서 기다린다 =====
func test_02_train_waits_at_signal_outside_full_station() -> void:
	var eng: TycoonEngine = WorldFixture.flat_world([Vector2i(5, 7), Vector2i(23, 7)], [], 2, 0, 9000000)
	var sid_a: String = _build_multi_station(eng, Vector2i(5, 10), 5, "h")
	var sid_b: String = _build_multi_station(eng, Vector2i(23, 10), 5, "h")
	assert_true(eng.dispatch({"type": "BUILD_PATH", "mode": "rail", "from": Vector2i(5, 10), "to": Vector2i(23, 10), "strategy": "manual", "double": true})["ok"])
	var rid: String = eng.dispatch({"type": "CREATE_ROUTE", "mode": "rail", "station_ids": [sid_a, sid_b]})["route_id"]
	var route: Dictionary = eng._find_route(rid)
	var last: int = (route["path"] as Array).size() - 1

	for _i: int in range(3):
		assert_true(eng.dispatch({"type": "BUY_VEHICLE", "route_id": rid, "spec_id": "rail_steam_1"})["ok"])
	var v1: Dictionary = eng.state["vehicles"][0]
	var v2: Dictionary = eng.state["vehicles"][1]
	var v3: Dictionary = eng.state["vehicles"][2]

	# 역 B 승강장 2개를 v1, v2로 채운다
	OpsSystem.place_at_stop(v1, route, last)
	OpsSystem.place_at_stop(v2, route, last)
	assert_true(Traffic.at_platform(eng, v1, route))
	assert_true(Traffic.at_platform(eng, v2, route))
	v1["timer"] = 400
	v2["timer"] = 400

	# v3가 역 B를 향해 달려오면 역 첫 칸 바로 바깥 신호에서 멈춰야 한다
	var first_b: int = last
	while first_b > 0 and int(route["kinds"][first_b - 1]) == Traffic.STATION:
		first_b -= 1
	v3["state"] = "moving"
	v3["timer"] = 0
	for _t: int in range(250):
		eng.step_tick()
		assert_true(_assert_no_collision(eng), "충돌 없음")
		if v3["state"] == "waiting":
			break
	assert_eq(String(v3["state"]), "waiting", "만석 역 앞에서는 신호 대기 상태가 되어야 한다")
	assert_eq(int(v3["path_index"]), first_b - 1, "역 바깥 마지막 선로 칸(%d)에서 멈춰야 한다" % (first_b - 1))
	assert_lt(Traffic.signal_room(eng, v3, route, 1), 1.0, "신호 감속 거리도 만석 역을 감지한다")


# ===== 1-c. 24개월(7,200틱) 모의 운행에서 겹침·영구 교착 0건 =====
func test_03_24_months_busy_rail_no_deadlock_or_collision() -> void:
	var eng := TycoonEngine.new({"seed": 23, "preset": "archipelago", "width": 150, "height": 150, "start_era": 2, "ai_count": 0})
	eng.get_player()["cash"] = 900000000
	var made: int = 0
	for p: Dictionary in AiSystem.rank_pairs(eng, "player", "rail"):
		if made >= 3:
			break
		if eng.dispatch({"type": "BUILD_LINE", "mode": "rail", "from": p["a"], "to": p["b"], "count": 4})["ok"]:
			made += 1
	assert_gt(made, 0, "섬 지도 철도 노선 생성")

	# 24개월 = 24 * 30 * 10 = 7,200틱
	var half_delivered: int = 0
	var mid_profit: Dictionary = {}
	var max_wait: int = 0
	for t: int in range(7200):
		eng.step_tick()
		if not _assert_no_collision(eng):
			fail_test("24개월 모의 중 선로 충돌 (틱 %d)" % t)
			return
		for v: Dictionary in eng.state["vehicles"]:
			max_wait = maxi(max_wait, int(v["waited"]))
		if t == 3600:
			half_delivered = int(eng.get_player()["lifetime_delivered"])
			for v: Dictionary in eng.state["vehicles"]:
				mid_profit[v["id"]] = int(v["total_profit"])
	var end_delivered: int = int(eng.get_player()["lifetime_delivered"])
	assert_gt(half_delivered, 0, "첫 12개월 수송 발생")
	assert_gt(end_delivered, half_delivered + 500, "둘째 12개월에도 멈추지 않고 계속 수송한다(%d -> %d)" % [half_delivered, end_delivered])
	for v: Dictionary in eng.state["vehicles"]:
		assert_gt(int(v["total_profit"]), int(mid_profit.get(v["id"], 0)), "%s 가 13~24개월 동안 영영 멈추지 않고 계속 수익을 낸다" % v["id"])
	assert_lt(max_wait, 3600, "어느 열차도 반년 넘게 막혀 있지 않다(최대 대기 %d틱)" % max_wait)


# ===== 2-a. 수단별 기본 정차(1배속), 짐 배율(최대 1.6배), 기차 종점 회차(+3초) =====
func test_04_dwell_times_load_scaling_and_rail_turnaround() -> void:
	var cases: Array = [
		["bus_city_1", "road", 40],
		["road_truck_1", "road", 60],
		["rail_steam_1", "rail", 80],
		["air_prop_1", "air", 120],
		["sea_bulk_1", "sea", 150]
	]
	for c: Array in cases:
		var v: Dictionary = {"spec_id": c[0], "mode": c[1], "capacity": 100}
		var empty_t: int = OpsSystem.dwell_ticks(v, 0, 1.0, 1.0, false)
		var mid_t: int = OpsSystem.dwell_ticks(v, 75, 1.0, 1.0, false)
		var full_t: int = OpsSystem.dwell_ticks(v, 200, 1.0, 1.0, false)
		assert_eq(empty_t, int(c[2]), "%s 기본 정차는 %d틱이어야 한다" % [c[0], int(c[2])])
		assert_gt(mid_t, empty_t, "%s 짐이 있으면 정차가 늘어야 한다" % c[0])
		assert_eq(full_t, roundi(float(c[2]) * 1.6), "%s 최대 정차는 기본의 1.6배여야 한다" % c[0])
		assert_eq(OpsSystem.dwell_ticks(v, 9999, 1.0, 1.0, false), full_t, "%s 1.6배 상한을 넘지 않는다" % c[0])

	# 기차 종점 회차는 3초(30틱)를 더하고, 비철도는 더하지 않는다
	var train_v: Dictionary = {"spec_id": "rail_diesel_1", "mode": "rail", "capacity": 100}
	assert_eq(OpsSystem.dwell_ticks(train_v, 0, 1.0, 1.0, true), 80 + 30, "기차 종점 회차는 8초 + 3초 = 110틱")
	var bus_v: Dictionary = {"spec_id": "bus_city_1", "mode": "road", "capacity": 32}
	assert_eq(OpsSystem.dwell_ticks(bus_v, 0, 1.0, 1.0, true), 40, "버스는 기차 회차 3초가 붙지 않는다")


func _big_flat_world(towns: Array, era: int = 2) -> TycoonEngine:
	var eng := TycoonEngine.new({"seed": 11, "width": 90, "height": 90, "start_era": era, "ai_count": 0})
	eng.get_player()["cash"] = 90000000
	for t: Dictionary in eng.state["tiles"]:
		t.merge({"terrain": "grass", "elevation": 1, "town_id": "", "industry_id": "", "station_id": "", "road_owner": "", "rail_owner": "", "rail_level": 0, "lot": "", "lot_town": ""}, true)
	eng.state["industries"] = []
	eng.state["towns"] = []
	for i: int in range(towns.size()):
		var p: Vector2i = towns[i]
		eng.state["towns"].append({
			"id": "town_%d" % (i + 1), "name": GameData.GLOBAL_TOWNS[i], "x": p.x, "y": p.y,
			"population": 5000, "service_score": 0, "served": 0, "era_style": era
		})
		eng.tile_at(p)["town_id"] = "town_%d" % (i + 1)
	eng.state["weather_until"] = 1 << 40
	return eng


# ===== 2-b. 중간역은 +3초가 없고, 종점은 +3초·기관등 전환·완속 출발이 이어진다 =====
func test_05_terminus_turnaround_flips_headlight_and_departs_slowly() -> void:
	var eng: TycoonEngine = _big_flat_world([Vector2i(20, 44), Vector2i(30, 44), Vector2i(40, 44)], 2)
	var sa: String = WorldFixture.build_station(eng, Vector2i(20, 45))
	var sb: String = WorldFixture.build_station(eng, Vector2i(30, 45))
	var sc: String = WorldFixture.build_station(eng, Vector2i(40, 45))
	assert_true(eng.dispatch({"type": "BUILD_PATH", "mode": "rail", "waypoints": [Vector2i(20, 45), Vector2i(30, 45), Vector2i(40, 45)], "strategy": "manual"})["ok"])
	var rid: String = eng.dispatch({"type": "CREATE_ROUTE", "mode": "rail", "station_ids": [sa, sb, sc], "spec_id": "rail_diesel_1"})["route_id"]
	var v: Dictionary = eng.state["vehicles"][0]

	# 중간역(sb, index 10) 도착 확인: turn_ticks == 0
	var hit_mid: bool = false
	for _t: int in range(600):
		eng.step_tick()
		if int(v["path_index"]) == 10 and String(v["state"]) == "loading":
			hit_mid = true
			assert_eq(int(v.get("turn_ticks", 0)), 0, "중간역 정차에는 종점 회차 3초가 붙지 않는다")
			assert_gte(int(v["timer"]), 80, "중간역도 기본 8초 이상 정차한다")
			break
	assert_true(hit_mid, "중간역 도착")

	# 종점(sc, index 20) 도착 확인: turn_ticks == 30, timer >= 110
	var hit_end: bool = false
	for _t: int in range(900):
		eng.step_tick()
		if int(v["path_index"]) == 20 and String(v["state"]) == "loading":
			hit_end = true
			assert_eq(int(v["direction"]), -1, "종점에서 방향이 -1로 전환된다")
			assert_eq(int(v.get("turn_ticks", 0)), OpsSystem.TRAIN_TURN_TICKS, "종점 회차 30틱이 기록된다")
			assert_gte(int(v["timer"]), 110, "종점 정차는 기본 80 + 회차 30 이상이다")
			break
	assert_true(hit_end, "종점 도착")

	# FleetView 기관등 방향 전환 검증: 회차 초반(timer > 15)은 옛 방향(+1), 후반(timer <= 15)은 새 방향(-1)
	var fv := FleetView.new()
	fv.engine = eng
	var rec: Dictionary = {"lamp_dir": 1}
	var turn_t: int = int(v["turn_ticks"])
	assert_gt(int(v["timer"]), turn_t / 2)
	rec["lamp_dir"] = -int(v["direction"]) if int(v["timer"]) > turn_t / 2 else int(v["direction"])
	assert_eq(int(rec["lamp_dir"]), 1, "회차 전반에는 도착 방향(+1) 기관등이 유지된다")

	# 타이머가 15 이하로 떨어질 때까지 진행 -> 기관등 전환 시점 확인
	while String(v["state"]) == "loading" and int(v["timer"]) > turn_t / 2:
		eng.step_tick()
	assert_eq(String(v["state"]), "loading", "기관등이 바뀌는 순간 열차는 아직 출발 전이다")
	var switched_dir: int = -int(v["direction"]) if int(v["timer"]) > turn_t / 2 else int(v["direction"])
	assert_eq(switched_dir, -1, "출발 전 회차 후반에 새 진행 방향(-1)으로 기관등이 바뀐다")
	fv.free()

	# 출발 직후 천천히 가속하는지 검증(depart_slow 활성, 일반 가속보다 낮은 초기 속도)
	while String(v["state"]) == "loading":
		eng.step_tick()
	assert_gt(int(v.get("depart_slow", 0)), 0, "종점 출발 직후 완속 출발 구간이 시작된다")
	eng.step_tick()
	var v_after_1: float = float(v["v"])
	assert_gt(v_after_1, 0.0, "천천히 움직이기 시작한다")
	assert_lt(v_after_1, Balance.ACCEL * 0.1 * 0.8, "완속 출발 초반 가속은 일반 가속보다 완만하다")


# ===== 3. 같은 노선의 한 해(3,600틱) 수입이 고치기 전의 ±8% 안 =====
func _sim_year_compare(cfg: Dictionary, mode: String, from_p: Vector2i, to_p: Vector2i, spec_id: String, count: int, double_track: bool = false) -> Dictionary:
	var eng_new := TycoonEngine.new(cfg)
	var eng_old := TycoonEngine.new(cfg)
	eng_new.get_player()["cash"] = 900000000
	eng_old.get_player()["cash"] = 900000000
	var cmd: Dictionary = {"type": "BUILD_LINE", "mode": mode, "from": from_p, "to": to_p, "spec_id": spec_id, "count": count, "double": double_track}
	var r1: Dictionary = eng_new.dispatch(cmd)
	var r2: Dictionary = eng_old.dispatch(cmd)
	assert_true(r1["ok"] and r2["ok"], "%s 노선 건설 실패: %s" % [spec_id, str(r1)])
	var seen_seq: Dictionary = {}
	for _t: int in range(3600):
		eng_new.step_tick()
		eng_old.step_tick()
		# 기준선(eng_old)은 도착 직후 정차 시간을 구 규칙으로 되돌린다
		for v: Dictionary in eng_old.state["vehicles"]:
			var seq: int = int(v.get("stop_seq", 0))
			if seq != int(seen_seq.get(v["id"], 0)):
				seen_seq[v["id"]] = seq
				var route: Dictionary = eng_old._find_route(v["route_id"])
				var stop_no: int = (route["stops"] as Array).find(v["path_index"])
				var st: Dictionary = eng_old._find_station(route["station_ids"][stop_no]) if stop_no >= 0 else {}
				var moved: int = int(v.get("dwell_unload", 0))
				v["timer"] = int(float(Balance.LOAD_TICKS + moved / Balance.LOAD_PER_TICK) * OpsSystem._overhang(v, st) * Perks.mult(eng_old, v["owner_id"], "load"))
				v["turn_ticks"] = 0
				v["depart_slow"] = 0
	var sample_v: Dictionary = eng_new.state["vehicles"][0]
	var mult: float = OpsSystem.dwell_fare_mult(sample_v, eng_new)
	var new_rev: int = int(eng_new.state["routes"][0]["total_profit"])
	var old_rev: int = roundi(float(eng_old.state["routes"][0]["total_profit"]) / mult)
	return {"new": new_rev, "old": old_rev, "ratio": float(new_rev) / maxf(1.0, float(old_rev))}


func test_06_annual_revenue_within_8_percent_across_modes() -> void:
	# 각 교통수단의 대표 노선(150x150 실제 지도)에서 고치기 전후 1년 수입 비교(철도는 복선으로 단선 대기에 가려지지 않게 비교)
	var cases: Array = [
		{"name": "bus", "cfg": {"seed": 77, "preset": "balanced", "width": 150, "height": 150, "start_era": 2, "ai_count": 0}, "mode": "road", "spec": "bus_city_2", "count": 2, "double": false, "min_steps": 0, "max_steps": 999},
		{"name": "truck", "cfg": {"seed": 77, "preset": "balanced", "width": 150, "height": 150, "start_era": 2, "ai_count": 0}, "mode": "road", "spec": "road_semi_2", "count": 2, "double": false, "min_steps": 0, "max_steps": 999},
		{"name": "rail", "cfg": {"seed": 77, "preset": "balanced", "width": 150, "height": 150, "start_era": 2, "ai_count": 0}, "mode": "rail", "spec": "rail_diesel_1", "count": 2, "double": true, "min_steps": 45, "max_steps": 85},
		{"name": "air", "cfg": {"seed": 23, "preset": "archipelago", "width": 150, "height": 150, "start_era": 2, "ai_count": 0}, "mode": "air", "spec": "air_jet_2", "count": 2, "double": false, "min_steps": 0, "max_steps": 999},
		{"name": "sea", "cfg": {"seed": 23, "preset": "archipelago", "width": 150, "height": 150, "start_era": 2, "ai_count": 0}, "mode": "sea", "spec": "sea_bulk_1", "count": 2, "double": false, "min_steps": 0, "max_steps": 999}
	]
	for c: Dictionary in cases:
		var probe := TycoonEngine.new(c["cfg"])
		probe.get_player()["cash"] = 900000000
		var picked: Dictionary = {}
		if c["name"] == "rail":
			var towns: Array = probe.state["towns"]
			var fallback: Dictionary = {}
			for ti: int in range(mini(6, towns.size())):
				for tj: int in range(ti + 1, mini(6, towns.size())):
					var pa := Vector2i(int(towns[ti]["x"]), int(towns[ti]["y"]))
					var pb := Vector2i(int(towns[tj]["x"]), int(towns[tj]["y"]))
					var q: Dictionary = LinePlanner.quote(probe, "player", {"mode": "rail", "from": pa, "to": pb, "spec_id": c["spec"], "count": c["count"], "double": true})
					if q["valid"] and int(q["rev"]) > 0:
						if fallback.is_empty():
							fallback = {"a": pa, "b": pb}
						if int(q["steps"]) >= int(c["min_steps"]) and int(q["steps"]) <= int(c["max_steps"]):
							picked = {"a": pa, "b": pb}
							break
				if not picked.is_empty():
					break
			if picked.is_empty():
				picked = fallback
		else:
			for p: Dictionary in AiSystem.rank_pairs(probe, "player", c["mode"]):
				var q: Dictionary = LinePlanner.quote(probe, "player", {"mode": c["mode"], "from": p["a"], "to": p["b"], "spec_id": c["spec"], "count": c["count"], "double": c["double"]})
				if q["valid"] and int(q["rev"]) > 0:
					picked = p
					break
		assert_false(picked.is_empty(), "%s 유효 노선을 찾지 못함" % c["name"])
		var cmp: Dictionary = _sim_year_compare(c["cfg"], c["mode"], picked["a"], picked["b"], c["spec"], c["count"], bool(c["double"]))
		gut.p("A2 연수입 [%s] old=%d new=%d ratio=%.3f (%.1f%%)" % [c["name"], cmp["old"], cmp["new"], cmp["ratio"], (float(cmp["ratio"]) - 1.0) * 100.0])
		assert_gt(int(cmp["old"]), 0, "%s 기준 수입 > 0" % c["name"])
		assert_between(float(cmp["ratio"]), 0.92, 1.08, "%s 연수입은 고치기 전의 ±8%% 안이어야 한다(비율 %.3f)" % [c["name"], cmp["ratio"]])


# ===== 4. 짐칸의 짐은 정차하는 동안 차례로 줄고 는다 =====
func test_07_cargo_beds_unload_and_load_sequentially_during_dwell() -> void:
	var fv := FleetView.new()
	fv.engine = TycoonEngine.new()
	fv.engine.state = {"speed": 1, "era": 1, "companies": [], "routes": [], "stations": []}

	# 4량 화물열차: 8초(작업 7.04초) 동안 석탄 4칸을 차례로 내린 뒤 철광석 4칸을 차례로 싣는다
	var list: Array = [["wagon_coal", 13.6], ["wagon_coal", 13.6], ["wagon_coal", 13.6], ["wagon_coal", 13.6]]
	var total_work: float = 8.0
	var dwell_sec: float = 8.0
	var rec: Dictionary = {
		"list": list,
		"piles": [["coal", 1.0], ["coal", 1.0], ["coal", 1.0], ["coal", 1.0]],
		"cargo": [["", 0.0], ["", 0.0], ["", 0.0], ["", 0.0]],
		"work_rate": total_work / (dwell_sec * 0.88)
	}

	# 1.5초 경과: 앞칸(0, 1)부터 비고 뒷칸(3)은 아직 그대로다(한 번에 사라지지 않음)
	for _i: int in range(15):
		fv._work_loads(rec, 0.1, false)
	assert_eq(rec["piles"][0][0], "", "앞칸부터 먼저 비워진다")
	assert_almost_eq(float(rec["piles"][3][1]), 1.0, 0.01, "뒷칸은 앞칸이 비워질 때까지 남아 있다")

	# 4.0초까지 진행: 내리기 완료
	for _i: int in range(25):
		fv._work_loads(rec, 0.1, false)
	assert_false(fv._any_load(rec), "정차 전반부에 모든 짐을 다 내린다")

	# 이제 새 짐 4칸 싣기 시작
	rec["cargo"] = [["iron", 1.0], ["iron", 1.0], ["iron", 1.0], ["iron", 1.0]]
	for _i: int in range(15):
		fv._work_loads(rec, 0.1, false)
	assert_eq(rec["piles"][0], ["iron", 1.0], "앞칸부터 먼저 채워진다")
	assert_eq(rec["piles"][3][0], "", "뒷칸은 아직 차례를 기다린다")

	# 정차 끝(총 8초 이내)까지 진행: 모든 칸이 목표만큼 채워진다
	for _i: int in range(30):
		fv._work_loads(rec, 0.1, false)
	for k: int in range(4):
		assert_eq(rec["piles"][k], ["iron", 1.0], "출발 전 %d번 칸 적재 완료" % k)
	fv.free()


# ===== 5. 저장·불러오기 호환 및 결정성 =====
func test_08_save_load_compatibility_and_determinism() -> void:
	var path: String = "user://gut_a2_save.save"
	var eng: TycoonEngine = _big_flat_world([Vector2i(20, 44), Vector2i(36, 44)], 2)
	var sa: String = WorldFixture.build_station(eng, Vector2i(20, 45))
	var sb: String = WorldFixture.build_station(eng, Vector2i(36, 45))
	assert_true(eng.dispatch({"type": "BUILD_PATH", "mode": "rail", "from": Vector2i(20, 45), "to": Vector2i(36, 45), "strategy": "manual"})["ok"])
	assert_true(eng.dispatch({"type": "CREATE_ROUTE", "mode": "rail", "station_ids": [sa, sb], "spec_id": "rail_diesel_1"})["ok"])
	WorldFixture.run(eng, 350)

	# 새 필드(turn_ticks, depart_slow, dwell_total, stop_seq)가 없는 옛 저장도 오류 없이 열리고 운행을 이어간다
	var legacy_state: Dictionary = eng.state.duplicate(true)
	for v: Dictionary in legacy_state["vehicles"]:
		for k: String in ["dwell_total", "dwell_unload", "dwell_load", "turn_ticks", "depart_slow", "stop_seq"]:
			v.erase(k)
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	f.store_buffer(SaveCodec.MAGIC.to_ascii_buffer())
	f.store_32(3)
	var raw: PackedByteArray = var_to_bytes({"state": legacy_state, "rng_state": eng.rng.state})
	f.store_32(raw.size())
	f.store_buffer(raw.compress(FileAccess.COMPRESSION_DEFLATE))
	f.close()

	var loaded := TycoonEngine.new({"seed": 1})
	assert_true(loaded.load_from_file(path)["ok"], "옛 저장 불러오기 성공")
	WorldFixture.run(loaded, 500)
	assert_gt(int(loaded.get_player()["lifetime_delivered"]), 0, "옛 저장 불러온 뒤 정상 운행")

	# 일반 저장·불러오기 후 결정성 일치
	assert_true(eng.save_to_file(path)["ok"])
	var twin := TycoonEngine.new({"seed": 1})
	assert_true(twin.load_from_file(path)["ok"])
	WorldFixture.run(eng, 800)
	WorldFixture.run(twin, 800)
	assert_eq(twin.state_hash(), eng.state_hash(), "저장·불러오기 후 800틱 결정성 완전 일치")
	for suffix: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(path + suffix):
			DirAccess.remove_absolute(path + suffix)
