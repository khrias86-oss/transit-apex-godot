extends GutTest

# X2: 노선 견적(LinePlanner)이 실제 운임·비용·건설 규칙과 일치하는지 검증 (5, 7, 8, 9번)


func _big_flat_world(towns: Array, industries: Array = [], era: int = 3, cash: int = 90000000) -> TycoonEngine:
	var eng := TycoonEngine.new({"seed": 11, "width": 90, "height": 90, "start_era": era, "ai_count": 0})
	eng.get_player()["cash"] = cash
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
	for pair: Array in industries:
		WorldGen.place_industry(eng, pair[0], pair[1])
	eng.state["weather_until"] = 1 << 40
	return eng


func _confirm_opts(base: Dictionary, q: Dictionary) -> Dictionary:
	var out: Dictionary = base.duplicate(true)
	out.merge({
		"double": q["double"],
		"fast": q["fast"],
		"spec_id": q["spec_id"],
		"count": q["count"],
		"cars": q["cars"],
		"platforms": q["platforms"],
		"loops": q["loops"]
	}, true)
	return out


# ===== 7번: 틀린 지적 확인 — _accepts_at이 이미 외부 무역 수출 계약을 반영함 =====
func test_07_trade_contract_is_already_reflected_in_quote() -> void:
	var eng: TycoonEngine = WorldFixture.flat_world(
		[Vector2i(5, 5), Vector2i(20, 5)],
		[["coal_mine", Vector2i(8, 15)]],
		1, 0, 20000000
	)
	eng.tile_at(Vector2i(20, 24))["terrain"] = "coast"
	assert_ne(WorldFixture.build_station(eng, Vector2i(20, 24), "port"), "")
	var mine: Dictionary = eng.state["industries"][0]
	var q_before: Dictionary = LinePlanner.quote(eng, "player", {"mode": "rail", "from": Vector2i(mine["x"], mine["y"]), "to": Vector2i(20, 24)})
	assert_true(bool(q_before["valid"]))
	assert_eq(int(q_before["rev"]), 0, "계약 전에는 석탄 받는 곳이 없어 매출 0")

	Ext.data(eng, "trade")["offers"].append({"id": 7, "who": "mumbai", "cargo": "coal", "qty": 60, "months": 20, "unit": 50.0, "reward": 40000, "gone": 99})
	assert_true(eng.dispatch({"type": "TRADE_SIGN", "offer": 7})["ok"])
	var q_after: Dictionary = LinePlanner.quote(eng, "player", {"mode": "rail", "from": Vector2i(mine["x"], mine["y"]), "to": Vector2i(20, 24)})
	assert_true(bool(q_after["valid"]))
	assert_gt(int(q_after["rev"]), 0, "수출 계약 후 견적 매출이 0보다 크다")
	assert_gt(int(q_after["net"]), 0, "수출 계약 후 견적 순이익이 흑자다")
	assert_true((q_after["cargo"] as Dictionary).has("coal"), "견적 화물에 계약 화물(석탄)이 포함된다")


# ===== 5번: 시대 2~4 큰 지도에서 미리보기(spec_id="")와 실제 건설(spec_id 지정)이 일치해야 함 =====
func test_05_preview_and_build_match_on_era3_freight_line() -> void:
	var eng: TycoonEngine = _big_flat_world([], [["coal_mine", Vector2i(20, 45)], ["steel_mill", Vector2i(42, 45)]], 3)
	var base: Dictionary = {"mode": "rail", "from": Vector2i(20, 45), "to": Vector2i(42, 45)}
	var q_preview: Dictionary = LinePlanner.quote(eng, "player", base)
	assert_true(bool(q_preview["valid"]), str(q_preview))
	var chosen_len: int = int(GameData.consist(GameData.get_vehicle_spec(q_preview["spec_id"]), int(q_preview["cars"]))["tiles"])
	assert_eq(int(q_preview["site_a"]["length"]), chosen_len, "미리보기 역 길이가 선택 차량 길이에 맞아야 한다")
	assert_eq(int(q_preview["site_b"]["length"]), chosen_len, "미리보기 종착역 길이가 선택 차량 길이에 맞아야 한다")

	var build_opts: Dictionary = _confirm_opts(base, q_preview)
	var q_build: Dictionary = LinePlanner.quote(eng, "player", build_opts)
	assert_true(bool(q_build["valid"]), str(q_build))
	assert_eq(q_preview["site_a"]["pos"], q_build["site_a"]["pos"], "미리보기와 실제 건설의 출발역 위치가 같다")
	assert_eq(q_preview["site_b"]["pos"], q_build["site_b"]["pos"], "미리보기와 실제 건설의 도착역 위치가 같다")
	assert_eq(q_preview["tiles"], q_build["tiles"], "미리보기와 실제 건설의 선로가 같다")
	assert_eq(int(q_preview["station_cost"]), int(q_build["station_cost"]), "미리보기와 실제 건설의 역 건설비가 같다")
	assert_eq(int(q_preview["total_cost"]), int(q_build["total_cost"]), "미리보기와 실제 건설의 총비용이 같다")

	var cash_before: int = int(eng.get_player()["cash"])
	var res: Dictionary = eng.dispatch(build_opts.merged({"type": "BUILD_LINE"}))
	assert_true(bool(res["ok"]), str(res))
	assert_eq(cash_before - int(eng.get_player()["cash"]), int(q_preview["total_cost"]), "실제 차감 현금이 미리보기 총비용과 같다")
	for sid: String in res["station_ids"]:
		assert_eq(BuildSystem.cells_of(eng._find_station(sid)).size(), chosen_len, "실제 지어진 역 칸 수가 선택 차량 길이와 같다")


func test_05_era3_freight_succeeds_when_only_6_tile_site_fits() -> void:
	# 화물 노선에 6칸 평지만 있고 8칸(여객 전용 고속열차) 평지가 전혀 없어도 견적이 성공해야 한다
	var eng: TycoonEngine = _big_flat_world([], [["coal_mine", Vector2i(20, 45)], ["steel_mill", Vector2i(42, 45)]], 3)
	for t: Dictionary in eng.state["tiles"]:
		t["elevation"] = 2 if (int(t["x"]) + int(t["y"])) % 2 == 0 else 3
	# 탄광·제철소 옆에 정확히 6칸(x=17..22, x=40..45) 평지와 그 사이 선로 길만 열어 둔다
	for x: int in range(17, 23):
		eng.tile_at(Vector2i(x, 47))["elevation"] = 1
	for x: int in range(40, 46):
		eng.tile_at(Vector2i(x, 47))["elevation"] = 1
	for x: int in range(23, 40):
		eng.tile_at(Vector2i(x, 47))["elevation"] = 2 if x % 2 == 0 else 1

	var q: Dictionary = LinePlanner.quote(eng, "player", {"mode": "rail", "from": Vector2i(20, 45), "to": Vector2i(42, 45)})
	assert_true(bool(q["valid"]), "8칸 평지가 없어도 6칸 이하 화물 열차로 견적이 성공해야 한다: %s" % str(q["code"]))
	assert_lte(int(q["site_a"]["length"]), 6)
	assert_lte(int(q["site_b"]["length"]), 6)


func test_05_preview_and_build_match_on_era2_rail_line() -> void:
	var eng: TycoonEngine = _big_flat_world([Vector2i(20, 45), Vector2i(35, 45)], [], 2)
	# 짧은 노선·낮은 수요에서 5칸 디젤/증기가 뽑히더라도 미리보기와 실제 건설이 일치해야 한다
	eng.state["towns"][0]["population"] = 1200
	eng.state["towns"][1]["population"] = 1200
	var base: Dictionary = {"mode": "rail", "from": Vector2i(20, 45), "to": Vector2i(35, 45)}
	var q_preview: Dictionary = LinePlanner.quote(eng, "player", base)
	assert_true(bool(q_preview["valid"]), str(q_preview))
	var q_build: Dictionary = LinePlanner.quote(eng, "player", _confirm_opts(base, q_preview))
	assert_eq(int(q_preview["site_a"]["length"]), int(q_build["site_a"]["length"]))
	assert_eq(int(q_preview["site_b"]["length"]), int(q_build["site_b"]["length"]))
	assert_eq(int(q_preview["total_cost"]), int(q_build["total_cost"]))


# ===== 8번: 유지비 증가분·공공 도로·역 칸·기존 언덕 터널 반영 =====
func test_08_existing_line_quote_charges_no_duplicate_upkeep() -> void:
	var eng: TycoonEngine = WorldFixture.flat_world([Vector2i(4, 10), Vector2i(20, 10)], [], 5, 0, 90000000)
	var base: Dictionary = {"mode": "hyperloop", "from": Vector2i(4, 10), "to": Vector2i(20, 10), "count": 1}
	assert_true(bool(eng.dispatch(base.merged({"type": "BUILD_LINE"}))["ok"]))
	var upkeep_before: int = FinanceSystem.monthly_upkeep(eng, "player")

	var q_add: Dictionary = LinePlanner.quote(eng, "player", base)
	assert_true(bool(q_add["valid"]), str(q_add))
	assert_eq(int(q_add["upkeep"]), 0, "이미 보유한 선로·역에 차량만 증차할 때 유지비 증가분은 0이어야 한다")
	assert_true(bool(eng.dispatch(base.merged({"type": "BUILD_LINE"}))["ok"]))
	assert_eq(FinanceSystem.monthly_upkeep(eng, "player") - upkeep_before, 0)


func test_08_upgrade_single_to_double_quotes_exact_upkeep_delta() -> void:
	var eng: TycoonEngine = WorldFixture.flat_world([Vector2i(4, 10), Vector2i(20, 10)], [], 2, 0, 90000000)
	assert_true(bool(eng.dispatch({"type": "BUILD_LINE", "mode": "rail", "from": Vector2i(4, 10), "to": Vector2i(20, 10), "double": false, "loops": 0, "count": 1})["ok"]))
	var upkeep_before: int = FinanceSystem.monthly_upkeep(eng, "player")

	var opts: Dictionary = {"mode": "rail", "from": Vector2i(4, 10), "to": Vector2i(20, 10), "double": true, "loops": 0, "count": 1}
	var q_up: Dictionary = LinePlanner.quote(eng, "player", opts)
	assert_true(bool(q_up["valid"]), str(q_up))
	assert_true(bool(eng.dispatch(opts.merged({"type": "BUILD_LINE"}))["ok"]))
	var actual_delta: int = FinanceSystem.monthly_upkeep(eng, "player") - upkeep_before
	assert_eq(int(q_up["upkeep"]), actual_delta, "단선→복선 업그레이드 견적 유지비가 실제 월 유지비 증가분과 일치해야 한다")


func test_08_public_road_and_station_tiles_match_actual_upkeep() -> void:
	# (1) 큰 지도 철도 신규 건설 시 역 칸(station_id)에는 선로 유지비가 붙지 않아야 한다
	var big: TycoonEngine = _big_flat_world([Vector2i(20, 45), Vector2i(42, 45)], [], 1)
	var rail_opts: Dictionary = {"mode": "rail", "from": Vector2i(20, 45), "to": Vector2i(42, 45), "loops": 0, "count": 1}
	var q_rail: Dictionary = LinePlanner.quote(big, "player", rail_opts)
	assert_true(bool(q_rail["valid"]), str(q_rail))
	var rail_before: int = FinanceSystem.monthly_upkeep(big, "player")
	assert_true(bool(big.dispatch(_confirm_opts(rail_opts, q_rail).merged({"type": "BUILD_LINE"}))["ok"]))
	assert_eq(int(q_rail["upkeep"]), FinanceSystem.monthly_upkeep(big, "player") - rail_before, "신규 철도 견적 유지비가 실제 월 유지비 증가분(역 칸 선로비 제외)과 같아야 한다")

	# (2) 시내 공공 도로(TownSystem.PUBLIC) 칸은 유지비 $0이어야 한다
	var eng: TycoonEngine = WorldFixture.flat_world([Vector2i(5, 10), Vector2i(15, 10)], [], 1, 0, 90000000)
	for x: int in range(5, 16):
		eng.tile_at(Vector2i(x, 11))["road_owner"] = TownSystem.PUBLIC
	var sa: String = WorldFixture.build_station(eng, Vector2i(5, 11), "road")
	var sb: String = WorldFixture.build_station(eng, Vector2i(15, 11), "road")
	assert_ne(sa, "")
	assert_ne(sb, "")
	var road_before: int = FinanceSystem.monthly_upkeep(eng, "player")
	var road_opts: Dictionary = {"mode": "road", "from": Vector2i(5, 11), "to": Vector2i(15, 11), "count": 1}
	var q_road: Dictionary = LinePlanner.quote(eng, "player", road_opts)
	assert_true(bool(q_road["valid"]), str(q_road))
	assert_eq(int(q_road["upkeep"]), 0, "공공 시내 도로와 기존 역만 쓰는 노선의 추가 유지비는 0이어야 한다")
	assert_true(bool(eng.dispatch(road_opts.merged({"type": "BUILD_LINE"}))["ok"]))
	assert_eq(FinanceSystem.monthly_upkeep(eng, "player") - road_before, 0)


func test_08_existing_hill_tunnel_keeps_flat_pace_and_tunnel_upkeep() -> void:
	var eng: TycoonEngine = WorldFixture.flat_world([Vector2i(4, 10), Vector2i(20, 10)], [], 3, 0, 90000000)
	for t: Dictionary in eng.state["tiles"]:
		if int(t["y"]) in [9, 11] and int(t["x"]) >= 8 and int(t["x"]) <= 16:
			t["town_id"] = "block"
	for x: int in [11, 12, 13]:
		eng.tile_at(Vector2i(x, 10)).merge({"terrain": "hill", "elevation": 3}, true)
	var sa: String = WorldFixture.build_station(eng, Vector2i(5, 10), "rail")
	var sb: String = WorldFixture.build_station(eng, Vector2i(19, 10), "rail")
	assert_ne(sa, "")
	assert_ne(sb, "")

	var direct_opts: Dictionary = {"mode": "rail", "from": Vector2i(5, 10), "to": Vector2i(19, 10), "way": "direct", "double": true, "spec_id": "rail_electric_2", "count": 1, "loops": 0}
	var q_direct: Dictionary = LinePlanner.quote(eng, "player", direct_opts)
	assert_true(bool(q_direct["valid"]), str(q_direct))
	assert_eq((q_direct["tunnels"] as Array).size(), 3, "직선 경로는 언덕 3칸을 터널로 뚫는다")
	assert_true(bool(eng.dispatch(direct_opts.merged({"type": "BUILD_LINE"}))["ok"]))
	assert_eq(String(eng.tile_at(Vector2i(12, 10))["tunnel"]), "rail")

	# 이미 뚫린 언덕 터널을 balanced로 다시 견적 내도 경사 감속이 없어야 한다
	var bal_opts: Dictionary = {"mode": "rail", "from": Vector2i(5, 10), "to": Vector2i(19, 10), "way": "balanced", "double": true, "spec_id": "rail_electric_2", "count": 1, "loops": 0}
	var q_bal: Dictionary = LinePlanner.quote(eng, "player", bal_opts)
	assert_true(bool(q_bal["valid"]), str(q_bal))
	assert_almost_eq(float(q_bal["days"]), float(q_direct["days"]), 0.001, "기존 언덕 터널을 지날 때 경사 감속이 붙지 않아야 한다")
	assert_eq(int(q_bal["upkeep"]), 0, "이미 보유한 터널 선로 재견적의 추가 유지비는 0이어야 한다")

	# 기존 도로 터널(rail_owner=="") 위에 새 철도를 놓을 때는 터널 유지비가 실제와 일치해야 한다
	var eng2: TycoonEngine = WorldFixture.flat_world([Vector2i(4, 10), Vector2i(20, 10)], [], 3, 0, 90000000)
	for t: Dictionary in eng2.state["tiles"]:
		if int(t["y"]) in [9, 11] and int(t["x"]) >= 8 and int(t["x"]) <= 16:
			t["town_id"] = "block"
	for x: int in [11, 12, 13]:
		eng2.tile_at(Vector2i(x, 10)).merge({"terrain": "hill", "elevation": 3, "tunnel": "road"}, true)
	WorldFixture.build_station(eng2, Vector2i(5, 10), "rail")
	WorldFixture.build_station(eng2, Vector2i(19, 10), "rail")
	var before2: int = FinanceSystem.monthly_upkeep(eng2, "player")
	var opts2: Dictionary = {"mode": "rail", "from": Vector2i(5, 10), "to": Vector2i(19, 10), "way": "balanced", "spec_id": "rail_electric_2", "count": 1, "loops": 0}
	var q2: Dictionary = LinePlanner.quote(eng2, "player", opts2)
	assert_true(bool(q2["valid"]), str(q2))
	assert_true(bool(eng2.dispatch(opts2.merged({"type": "BUILD_LINE"}))["ok"]))
	assert_eq(int(q2["upkeep"]), FinanceSystem.monthly_upkeep(eng2, "player") - before2, "기존 언덕 터널 위 신규 철도 견적 유지비가 실제와 같아야 한다")

