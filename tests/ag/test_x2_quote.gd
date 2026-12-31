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
