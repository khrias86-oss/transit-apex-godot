extends GutTest

# B5 해운·항공 세계 무역 시험:
# 1) 시대별 대형 선박·항공기 제원, 적재량(기차 10~40배), 모형·선폭 목록 등록
# 2) 항구 3단계(수심·크레인) 증설 게이트와 하역 시간 단축
# 3) 대륙별 시세 격차, 운임 차등, 대량 수송 시 격차 완화와 상위 5개 무역 시세 표
# 4) 5년 장기 계약(최대 3건, 연간 달성 덧돈·평판, 미달 위약금, 5년 완주 보너스, 해지)
# 5) 항공 고가·경량·여객/우편 프리미엄, 벌크 비효율, 허브 공항 환승 승객
# 6) 4막 균형 목표(기차 1 : 항공 여객 2~3 : 해운 4~6, 해운 초기비 ~5배, 본전 3~5년)
# 7) 위험 3종(태풍 철 우회, 기름값 급등 완화·수소선 면제, 항구 줄서기 증설 해소)
# 8) 옛 저장 호환성과 씨앗 결정성


func _make_continents_engine(seed_val: int = 202705, era: int = 4) -> TycoonEngine:
	var eng := TycoonEngine.new({
		"seed": seed_val,
		"width": 150,
		"height": 150,
		"preset": Continents.PRESET_ID,
		"start_era": era,
		"ai_count": 0
	})
	eng.get_player()["cash"] = 80000000
	return eng


func _continent_by_id(eng: TycoonEngine, cid: String) -> Dictionary:
	for c: Dictionary in eng.state.get("continents", []):
		if String(c["id"]) == cid:
			return c
	return {}


func _build_port_on(eng: TycoonEngine, cid: String) -> Dictionary:
	var c: Dictionary = _continent_by_id(eng, cid)
	var sites: Array = c.get("port_sites", [])
	for raw_p: Variant in sites:
		var p: Vector2i = Vector2i(raw_p) if raw_p is Vector2 else raw_p
		var res: Dictionary = eng.dispatch({"type": "BUILD_STATION", "kind": "port", "x": p.x, "y": p.y})
		if res["ok"]:
			return eng._find_station(String(res["station_id"]))
	return {}


func _build_airport_on(eng: TycoonEngine, cid: String) -> Dictionary:
	var c: Dictionary = _continent_by_id(eng, cid)
	var sites: Array = c.get("airport_sites", [])
	for raw_p: Variant in sites:
		var p: Vector2i = Vector2i(raw_p) if raw_p is Vector2 else raw_p
		var res: Dictionary = eng.dispatch({"type": "BUILD_STATION", "kind": "airport", "x": p.x, "y": p.y, "axis": "h"})
		if res["ok"]:
			return eng._find_station(String(res["station_id"]))
	# 본토처럼 airport_sites가 비어 있으면 도시 근처 평지를 찾는다
	var r: Rect2i = c["rect"]
	for y: int in range(r.position.y + 10, r.end.y - 10, 4):
		for x: int in range(r.position.x + 10, r.end.x - 10, 4):
			var p := Vector2i(x, y)
			var res: Dictionary = eng.dispatch({"type": "BUILD_STATION", "kind": "airport", "x": p.x, "y": p.y, "axis": "h"})
			if res["ok"]:
				return eng._find_station(String(res["station_id"]))
	return {}


func test_big_ships_catalog_and_visuals() -> void:
	var expected_ships: Dictionary = {
		"sea_bulk_2": [600, 2, "bulk"],
		"sea_tanker_2": [900, 2, "liquid"],
		"sea_liner_2": [800, 2, "pax"],
		"sea_box_2": [1200, 2, "freight"],
		"sea_car_3": [1000, 2, "auto"],
		"sea_box_3": [2400, 3, "freight"],
		"sea_box_4": [4800, 3, "freight"]
	}
	var models: Array = ModelLib.names()
	var small_train_cap: int = int(GameData.get_vehicle_spec("rail_diesel_1")["cap"])
	for sid: String in expected_ships:
		assert_true(GameData.has_vehicle(sid), "차량 목록에 존재해야 함: " + sid)
		var spec: Dictionary = GameData.get_vehicle_spec(sid)
		var want: Array = expected_ships[sid]
		assert_eq(int(spec["cap"]), int(want[0]), "%s 적재량 일치" % sid)
		assert_eq(Trade.ship_port_level(spec), int(want[1]), "%s 요구 항구 단계" % sid)
		assert_eq(String(spec["carries"]), String(want[2]), "%s 취급 화물 종류" % sid)
		assert_true(FleetView.LOOKS.has(sid), "FleetView.LOOKS 등록: " + sid)
		var model_id: String = String(FleetView.LOOKS[sid][0][0])
		assert_true(models.has(model_id), "실제 존재하는 배 모형 사용: " + model_id)
		assert_true(SeaMotion.SHIP_BEAM_M.has(sid), "SeaMotion.SHIP_BEAM_M 등록: " + sid)
	# 초대형 컨테이너선(4800)은 일반 기차(100~230)의 10~40배 이상 물량
	var ultra_cap: int = int(GameData.get_vehicle_spec("sea_box_4")["cap"])
	assert_gte(ultra_cap / small_train_cap, 20, "초대형 컨테이너선은 기차의 수십 배 수송량")
	# 화물 취급 검사
	assert_true(GameData.can_carry(GameData.get_vehicle_spec("sea_bulk_2"), "coal"), "벌크선은 석탄 수송")
	assert_true(GameData.can_carry(GameData.get_vehicle_spec("sea_bulk_2"), "grain"), "벌크선은 곡물 수송")
	assert_false(GameData.can_carry(GameData.get_vehicle_spec("sea_bulk_2"), "passengers"), "벌크선은 여객 불가")
	assert_true(GameData.can_carry(GameData.get_vehicle_spec("sea_tanker_2"), "crude_oil"), "유조선은 원유 수송")
	assert_true(GameData.can_carry(GameData.get_vehicle_spec("sea_car_3"), "evs"), "자동차 운반선은 전기차 수송")
	assert_true(GameData.has_vehicle("air_wide_3"), "장거리 광동체 여객기 존재")
	assert_true(GameData.has_vehicle("air_express_4"), "고가 특송 화물기 존재")
	assert_true(FleetView.LOOKS.has("air_wide_3") and FleetView.LOOKS.has("air_express_4"), "항공기 모형 목록 등록")


func test_port_three_level_upgrade_and_gating() -> void:
	var eng: TycoonEngine = _make_continents_engine(202706, 4)
	var pa: Dictionary = _build_port_on(eng, "resource")
	var pb: Dictionary = _build_port_on(eng, "industrial")
	assert_false(pa.is_empty() or pb.is_empty(), "자원·공업 대륙 항구 건설 성공")
	assert_eq(Trade.port_level(pa), 1, "새 항구는 1단계로 시작")

	# 1단계 항구에서는 2·3단계 대형 선박 견적·구매 차단
	var q_lv2_fail: Dictionary = LinePlanner.quote(eng, "player", {"mode": "sea", "from": Vector2i(pa["x"], pa["y"]), "to": Vector2i(pb["x"], pb["y"]), "spec_id": "sea_box_2"})
	assert_false(q_lv2_fail["valid"], "1단계 항구에서는 2단계 컨테이너선 차단")
	assert_eq(String(q_lv2_fail["code"]), "ERR_PORT_LEVEL", "항구 단계 부족 오류 코드")

	var mk: Dictionary = eng.dispatch({"type": "CREATE_ROUTE", "mode": "sea", "station_ids": [pa["id"], pb["id"]]})
	assert_true(mk["ok"], "바닷길 노선 생성")
	var rid: String = String(mk["route_id"])
	var buy_lv2_fail: Dictionary = eng.dispatch({"type": "BUY_VEHICLE", "route_id": rid, "spec_id": "sea_bulk_2"})
	assert_false(buy_lv2_fail["ok"], "1단계 항구 노선에 2단계 벌크선 구매 차단")
	assert_eq(String(buy_lv2_fail["code"]), "ERR_PORT_LEVEL")
	var buy_lv1_ok: Dictionary = eng.dispatch({"type": "BUY_VEHICLE", "route_id": rid, "spec_id": "sea_container_2"})
	assert_true(buy_lv1_ok["ok"], "1단계 선박은 바로 입항 가능")

	var dwell_lv1: float = Trade.dwell_mult(eng, {"mode": "sea"}, pa)
	# 양쪽 항구를 2단계로 증설
	var cash_before: int = int(eng.get_player()["cash"])
	var up_a2: Dictionary = Trade.cmd_upgrade_port(eng, eng.get_player(), pa["id"])
	var up_b2: Dictionary = Trade.cmd_upgrade_port(eng, eng.get_player(), pb["id"])
	assert_true(up_a2["ok"] and up_b2["ok"], "항구 2단계 증설 성공")
	assert_eq(Trade.port_level(pa), 2)
	assert_lt(int(eng.get_player()["cash"]), cash_before, "증설 비용 차감")
	assert_lt(Trade.dwell_mult(eng, {"mode": "sea"}, pa), dwell_lv1, "크레인 2단계로 하역 시간 단축")

	var buy_lv2_ok: Dictionary = eng.dispatch({"type": "BUY_VEHICLE", "route_id": rid, "spec_id": "sea_box_2"})
	assert_true(buy_lv2_ok["ok"], "2단계 항구에서 1200톤 컨테이너선 투입 성공")
	var buy_lv3_fail: Dictionary = eng.dispatch({"type": "BUY_VEHICLE", "route_id": rid, "spec_id": "sea_box_4"})
	assert_false(buy_lv3_fail["ok"], "2단계 항구에서는 3단계 초대형선 아직 차단")

	# 양쪽 항구를 3단계로 증설
	assert_true(Trade.cmd_upgrade_port(eng, eng.get_player(), pa["id"])["ok"])
	assert_true(Trade.cmd_upgrade_port(eng, eng.get_player(), pb["id"])["ok"])
	assert_eq(Trade.port_level(pa), 3)
	var up_over: Dictionary = Trade.cmd_upgrade_port(eng, eng.get_player(), pa["id"])
	assert_false(up_over["ok"], "3단계 초과 증설 차단")
	assert_eq(String(up_over["code"]), "ERR_PORT_MAX")
	var buy_lv3_ok: Dictionary = eng.dispatch({"type": "BUY_VEHICLE", "route_id": rid, "spec_id": "sea_box_4"})
	assert_true(buy_lv3_ok["ok"], "3단계 항구에서 4800톤 초대형 컨테이너선 투입 성공")


func test_continental_price_spread_and_dynamic_drift() -> void:
	var eng: TycoonEngine = _make_continents_engine(202707, 4)
	# 대륙별 시세 차이 확인: 자원 대륙은 원료 싸고, 공업 대륙은 원료 비쌈
	var p_res_iron: float = Trade.price_at(eng, "resource", "iron")
	var p_ind_iron: float = Trade.price_at(eng, "industrial", "iron")
	assert_lt(p_res_iron, p_ind_iron, "철광석은 자원 대륙이 공업 대륙보다 싸야 함")
	var sm_fwd: float = Trade.spread_mult(eng, "resource", "industrial", "iron")
	var sm_rev: float = Trade.spread_mult(eng, "industrial", "resource", "iron")
	assert_gt(sm_fwd, 1.5, "순방향 대륙 무역은 높은 시세 격차 배율")
	assert_lt(sm_rev, 1.0, "역방향 수송은 낮은 배율")
	var fare_fwd: float = Fare.trade_quote("iron", 600, 140.0, 90.0, "sea", true, sm_fwd, 600)
	var fare_rev: float = Fare.trade_quote("iron", 600, 140.0, 90.0, "sea", true, sm_rev, 600)
	assert_gt(fare_fwd, fare_rev * 1.8, "격차 큰 방향이 훨씬 높은 운임")

	# 세계 창 무역 시세 상위 5줄
	var top5: Array = Trade.top_opportunities(eng, 5)
	assert_eq(top5.size(), 5, "무역 시세 표 상위 5줄 생성")
	for i: int in range(top5.size() - 1):
		assert_gte(int(top5[i]["margin_100"]), int(top5[i + 1]["margin_100"]), "수익 내림차순 정렬")

	# 1위 노선 물건을 대량 수송하면 시세 격차가 서서히 줄어든다
	var first: Dictionary = top5[0]
	var c_from: String = String(first["from_cont"])
	var c_to: String = String(first["to_cont"])
	var cargo: String = String(first["cargo"])
	var sp_before: float = Trade.spread(eng, c_from, c_to, cargo)
	var pa: Dictionary = _build_port_on(eng, c_from)
	var pb: Dictionary = _build_port_on(eng, c_to)
	var fake_load: Dictionary = {"cargo": cargo, "qty": 4800, "from": pa["id"], "to": pb["id"], "from_ind": "", "tick": 0, "dist": 140.0}
	var fake_veh: Dictionary = {"mode": "sea", "capacity": 4800}
	for _k: int in range(3):
		Trade.adjust_delivery_fare(eng, eng.get_player(), fake_load, pb, fake_veh, 100000.0)
	var sp_after: float = Trade.spread(eng, c_from, c_to, cargo)
	assert_lt(sp_after, sp_before - 0.15, "대량 수송 후 시세 격차가 서서히 줄어듦")


func test_long_term_contracts_five_year_lifecycle() -> void:
	var eng: TycoonEngine = _make_continents_engine(202708, 4)
	var offers: Array = Trade.offer_contracts(eng)
	assert_gte(offers.size(), 3, "장기 계약 제안이 3건 이상 존재")
	# 최대 3건까지만 체결 가능
	for i: int in range(3):
		var res: Dictionary = Trade.cmd_sign_contract(eng, eng.get_player(), int(offers[0]["id"]))
		assert_true(res["ok"], "장기 계약 %d번 체결" % (i + 1))
	assert_eq(Trade.active_contracts(eng).size(), 3)
	if not Trade.offer_contracts(eng).is_empty():
		var fourth: Dictionary = Trade.cmd_sign_contract(eng, eng.get_player(), int(Trade.offer_contracts(eng)[0]["id"]))
		assert_false(fourth["ok"], "4번째 장기 계약은 차단")
		assert_eq(String(fourth["code"]), "ERR_CONTRACT_MAX")

	# 1건 해지: 위약금 차감 + 평판 하락
	var c_drop: Dictionary = Trade.active_contracts(eng)[2]
	var cash0: int = int(eng.get_player()["cash"])
	var rep0: int = Trade.reputation(eng)
	var drop_res: Dictionary = Trade.cmd_cancel_contract(eng, eng.get_player(), int(c_drop["id"]))
	assert_true(drop_res["ok"], "계약 중도 해지")
	assert_lt(int(eng.get_player()["cash"]), cash0, "해지 위약금 차감")
	assert_lt(Trade.reputation(eng), rep0, "해지 시 평판 하락")

	# 남은 2건 중 1번은 연간 목표 달성, 2번은 미달 상태로 1년(12개월) 정산
	var c_meet: Dictionary = Trade.active_contracts(eng)[0]
	var c_miss: Dictionary = Trade.active_contracts(eng)[1]
	c_meet["year_delivered"] = int(c_meet["annual_tons"])
	c_meet["months_in_year"] = 11
	c_miss["year_delivered"] = 0
	c_miss["months_in_year"] = 11
	var expected_delta: int = int(c_meet["annual_bonus"]) - int(c_miss["annual_penalty"])
	var cash_pre: int = int(eng.get_player()["cash"])
	Trade._settle_contracts_month(eng, Trade.ensure(eng))
	assert_eq(int(eng.get_player()["cash"]) - cash_pre, expected_delta, "연간 달성 덧돈 및 미달 위약금 정확 정산")
	assert_eq(int(c_meet["years_met"]), 1)
	assert_eq(int(c_miss["years_met"]), 0)

	# 5년 전부 완주 시 완주 덧돈 지급 후 계약 종료
	c_meet["years_done"] = 4
	c_meet["years_met"] = 4
	c_meet["months_in_year"] = 11
	c_meet["year_delivered"] = int(c_meet["annual_tons"])
	var cash_fin: int = int(eng.get_player()["cash"])
	var rep_fin: int = Trade.reputation(eng)
	Trade._settle_contracts_month(eng, Trade.ensure(eng))
	assert_eq(int(eng.get_player()["cash"]) - cash_fin, int(c_meet["annual_bonus"]) + int(c_meet["completion_bonus"]), "5년 완주 시 연간+완주 덧돈 지급")
	assert_gt(Trade.reputation(eng), rep_fin + 10, "5년 완주 시 큰 평판 상승")
	assert_eq(Trade.active_contracts(eng).size(), 1, "완주된 계약은 활성 목록에서 종료")


func test_air_high_value_premium_and_hub_airport() -> void:
	var eng: TycoonEngine = _make_continents_engine(202709, 4)
	# 항공은 여객·우편·고가 경량 화물(반도체·의약·이커머스)에 강하고 벌크에는 약하다
	var m_chip: float = Fare.mode_trade_mult("air", "semiconductors", true, 1.4, 95)
	var m_pharma: float = Fare.mode_trade_mult("air", "pharma", true, 1.4, 95)
	var m_pax: float = Fare.mode_trade_mult("air", "passengers", true, 1.0, 140)
	var m_coal: float = Fare.mode_trade_mult("air", "coal", true, 1.4, 110)
	assert_gt(m_chip, m_coal * 3.5, "항공 반도체 단가가 석탄보다 압도적으로 높음")
	assert_gt(m_pharma, m_coal * 3.5, "항공 바이오의약 단가가 석탄보다 압도적으로 높음")
	assert_gt(m_pax, m_coal * 2.0, "항공 여객 단가가 벌크보다 높음")
	assert_false(GameData.can_carry(GameData.get_vehicle_spec("air_express_4"), "coal"), "특송기는 석탄 수송 불가")
	assert_true(GameData.can_carry(GameData.get_vehicle_spec("air_express_4"), "semiconductors"), "특송기는 반도체 수송 가능")

	# 허브 공항: 노선 1개일 때는 일반 공항, 노선 2개 이상이면 허브 공항으로 환승 승객 추가
	var a_home: Dictionary = _build_airport_on(eng, "home")
	var a_ind: Dictionary = _build_airport_on(eng, "industrial")
	var a_agri: Dictionary = _build_airport_on(eng, "agri")
	assert_false(a_home.is_empty() or a_ind.is_empty() or a_agri.is_empty(), "세 대륙에 공항 건설")
	var r1: Dictionary = eng.dispatch({"type": "CREATE_ROUTE", "mode": "air", "station_ids": [a_home["id"], a_ind["id"]], "spec_id": "air_wide_3"})
	assert_true(r1["ok"], "첫 대륙 간 항공 노선")
	assert_false(Trade.is_hub_airport(eng, a_home), "노선 1개 공항은 아직 허브 아님")
	assert_almost_eq(Trade.hub_transfer_mult(eng, a_home), 1.0, 0.001)

	var r2: Dictionary = eng.dispatch({"type": "CREATE_ROUTE", "mode": "air", "station_ids": [a_home["id"], a_agri["id"]], "spec_id": "air_wide_3"})
	assert_true(r2["ok"], "둘째 대륙 간 항공 노선 연결")
	assert_true(Trade.is_hub_airport(eng, a_home), "노선 2개 공항은 허브 공항")
	assert_gt(Trade.hub_transfer_mult(eng, a_home), 1.3, "허브 공항 환승 승객 배율 증가")
	# 10일 시뮬레이션 후 허브 공항에 환승 승객 풀이 쌓임
	for _t: int in range(50):
		eng.step_tick()
	var pool: Dictionary = a_home.get("hub_pool", {})
	assert_gt(float(pool.get("passengers", 0.0)), 10.0, "허브 공항에 환승 승객 축적")


func test_era4_balance_targets_rail_air_sea() -> void:
	var eng: TycoonEngine = _make_continents_engine(202710, 4)
	# 1) 대륙 안 잘 놓은 표준 4막 기차 노선(2편성, 복선)
	var rail_pairs: Array = AiSystem.rank_pairs(eng, "player", "rail")
	var best_rail: Dictionary = {}
	for pair: Dictionary in rail_pairs.slice(0, 6):
		var rq: Dictionary = LinePlanner.quote(eng, "player", {"mode": "rail", "from": pair["a"], "to": pair["b"], "double": true, "count": 2})
		if rq["valid"] and (best_rail.is_empty() or int(rq["net"]) > int(best_rail["net"])):
			best_rail = rq
	assert_false(best_rail.is_empty(), "4막 대륙 안 기차 견적 존재")
	var rail_yr: float = float(int(best_rail["net"]) * 12)
	var rail_cost: float = float(int(best_rail["total_cost"]))

	# 2) 대륙 사이 항공 여객 노선 1개(광동체 여객기 2대)
	var a_home: Dictionary = _build_airport_on(eng, "home")
	var a_ind: Dictionary = _build_airport_on(eng, "industrial")
	var air_q: Dictionary = LinePlanner.quote(eng, "player", {"mode": "air", "from": Vector2i(a_home["x"], a_home["y"]), "to": Vector2i(a_ind["x"], a_ind["y"]), "spec_id": "air_wide_3", "count": 2})
	assert_true(air_q["valid"], "4막 대륙 간 항공 여객 견적 성공")
	var air_yr: float = float(int(air_q["net"]) * 12)

	# 3) 대륙 사이 해운 노선 1개(항구 3단계 증설 + 초대형 컨테이너선 4800)
	var p_res: Dictionary = _build_port_on(eng, "resource")
	var p_ind: Dictionary = _build_port_on(eng, "industrial")
	var port_capex: int = int(p_res["cost"]) + int(p_ind["cost"])
	for st: Dictionary in [p_res, p_ind]:
		port_capex += int(Trade.cmd_upgrade_port(eng, eng.get_player(), st["id"])["cost"])
		port_capex += int(Trade.cmd_upgrade_port(eng, eng.get_player(), st["id"])["cost"])
	var sea_q: Dictionary = LinePlanner.quote(eng, "player", {"mode": "sea", "from": Vector2i(p_res["x"], p_res["y"]), "to": Vector2i(p_ind["x"], p_ind["y"]), "spec_id": "sea_box_4", "count": 1})
	assert_true(sea_q["valid"], "4막 3단계 항구 대륙 간 초대형 해운 견적 성공")
	var sea_yr: float = float(int(sea_q["net"]) * 12)
	var sea_total_capex: float = float(int(sea_q["total_cost"]) + port_capex)
	var sea_payback_yr: float = sea_total_capex / maxf(1.0, sea_yr)

	var air_ratio: float = air_yr / maxf(1.0, rail_yr)
	var sea_ratio: float = sea_yr / maxf(1.0, rail_yr)
	var capex_ratio: float = sea_total_capex / maxf(1.0, rail_cost)
	var rail_payback_yr: float = rail_cost / maxf(1.0, rail_yr)
	assert_gt(rail_yr, 0.0, "기차 노선 흑자 (rail_yr=%.0f rail_cost=%.0f)" % [rail_yr, rail_cost])
	assert_between(air_ratio, 1.8, 3.4, "4막 항공 여객 연이익은 기차의 2~3배 (air=%.0f rail=%.0f)" % [air_yr, rail_yr])
	assert_between(sea_ratio, 3.8, 6.4, "4막 대형 해운 연이익은 기차의 4~6배 (sea=%.0f rail=%.0f)" % [sea_yr, rail_yr])
	assert_between(capex_ratio, 4.0, 6.5, "해운 초기 투자금은 기차의 약 5배 (sea=%.0f rail=%.0f)" % [sea_total_capex, rail_cost])
	assert_gt(sea_payback_yr, rail_payback_yr, "해운 본전 회수 기간이 기차보다 김 (sea=%.2fyr rail=%.2fyr)" % [sea_payback_yr, rail_payback_yr])


func test_risks_typhoon_fuel_and_port_queue_counterplay() -> void:
	var eng: TycoonEngine = _make_continents_engine(202711, 4)
	# 1) 태풍 철: 태풍 구역 안 배는 감속, 우회한 배는 정상 속도
	eng.state["month"] = 8
	var tr: Dictionary = Trade.ensure(eng)
	Trade._update_typhoon(eng, tr)
	var ty: Dictionary = Trade.typhoon_info(eng)
	assert_true(bool(ty["active"]), "8월에는 태풍 철 활성")
	var r: Array = ty["rect"]
	var inside_pos := Vector2(float(int(r[0]) + int(r[2]) / 2), float(int(r[1]) + int(r[3]) / 2))
	var outside_pos := Vector2(5.0, 5.0)
	assert_lt(Trade.speed_mult(eng, {"mode": "sea", "x": inside_pos.x, "y": inside_pos.y}, {}), 0.65, "태풍 해협 안 배는 크게 감속")
	assert_almost_eq(Trade.speed_mult(eng, {"mode": "sea", "x": outside_pos.x, "y": outside_pos.y}, {}), 1.0, 0.001, "태풍 구역 밖으로 돌리면 정상 속도")

	# 2) 기름값 오름: 내연선 운영비 상승, 수소선 면제, 원유 수송으로 완화
	tr["fuel_index"] = 1.45
	assert_gt(Trade.fuel_run_mult(eng, GameData.get_vehicle_spec("sea_box_4")), 1.35, "기름값 급등 시 내연선 운영비 상승")
	assert_almost_eq(Trade.fuel_run_mult(eng, GameData.get_vehicle_spec("sea_h2_5")), 1.0, 0.001, "수소선은 기름값 급등 면제")
	var p_res: Dictionary = _build_port_on(eng, "resource")
	var p_ind: Dictionary = _build_port_on(eng, "industrial")
	var oil_load: Dictionary = {"cargo": "crude_oil", "qty": 900, "from": p_res["id"], "to": p_ind["id"], "from_ind": "", "tick": 0, "dist": 140.0}
	Trade.adjust_delivery_fare(eng, eng.get_player(), oil_load, p_ind, {"mode": "sea", "capacity": 900}, 100000.0)
	assert_lt(Trade.fuel_index(eng), 1.45, "원유 대륙 간 수송으로 기름값 지수 완화")

	# 3) 항구 줄서기: 1단계 항구(선석 2)에 배 4척 투입 시 혼잡·정차 지연 -> 3단계 증설로 해소
	var mk: Dictionary = eng.dispatch({"type": "CREATE_ROUTE", "mode": "sea", "station_ids": [p_res["id"], p_ind["id"]]})
	assert_true(mk["ok"])
	for _i: int in range(4):
		assert_true(eng.dispatch({"type": "BUY_VEHICLE", "route_id": mk["route_id"], "spec_id": "sea_container_2"})["ok"])
	var q1: Dictionary = Trade.port_queue_info(eng, p_res)
	assert_true(bool(q1["congested"]), "1단계 항구에 배 4척이면 항구 줄서기 발생")
	var d_congested: float = Trade.dwell_mult(eng, {"mode": "sea"}, p_res)
	assert_gt(d_congested, 1.4, "줄서기로 하역 대기 시간 증가")
	assert_true(Trade.cmd_upgrade_port(eng, eng.get_player(), p_res["id"])["ok"])
	assert_true(Trade.cmd_upgrade_port(eng, eng.get_player(), p_res["id"])["ok"])
	var q3: Dictionary = Trade.port_queue_info(eng, p_res)
	assert_false(bool(q3["congested"]), "3단계 항구(선석 5)로 증설하면 줄서기 해소")
	assert_lt(Trade.dwell_mult(eng, {"mode": "sea"}, p_res), d_congested * 0.45, "항구 증설 후 하역 시간 대폭 단축")


func test_legacy_save_compat_and_determinism() -> void:
	var a: TycoonEngine = _make_continents_engine(202712, 4)
	var b: TycoonEngine = _make_continents_engine(202712, 4)
	assert_eq(Trade.top_opportunities(a, 5), Trade.top_opportunities(b, 5), "같은 씨앗이면 무역 시세 표 동일")
	assert_eq(Trade.offer_contracts(a), Trade.offer_contracts(b), "같은 씨앗이면 장기 계약 제안 동일")

	# 옛 저장처럼 state["trade"]·st["port_level"]가 없어도 안전하게 복원·동작
	a.state.erase("trade")
	var p_res: Dictionary = _build_port_on(a, "resource")
	p_res.erase("port_level")
	assert_eq(Trade.port_level(p_res), 1, "port_level 없는 옛 항구 기본 1단계")
	Trade.on_tick(a)
	assert_eq(Trade.top_opportunities(a, 5).size(), 5, "옛 저장 복원 후 무역 시세 정상 재생성")


func test_world_and_lines_panels_render_trade_info() -> void:
	var eng: TycoonEngine = _make_continents_engine(202713, 4)
	eng.state["month"] = 8
	var tr: Dictionary = Trade.ensure(eng)
	Trade._update_typhoon(eng, tr)
	tr["fuel_index"] = 1.35
	var p_res: Dictionary = _build_port_on(eng, "resource")
	var p_ind: Dictionary = _build_port_on(eng, "industrial")
	var mk: Dictionary = eng.dispatch({"type": "CREATE_ROUTE", "mode": "sea", "station_ids": [p_res["id"], p_ind["id"]], "spec_id": "sea_container_2"})
	assert_true(mk["ok"], "UI 점검용 해운 노선 생성")
	var hud := HudController.new()
	add_child_autofree(hud)
	hud.bind_engine(eng)
	var world_box := VBoxContainer.new()
	add_child_autofree(world_box)
	Panels.fill(hud, "world", world_box)
	assert_gt(world_box.get_child_count(), 4, "세계 창 무역 시세·위험·장기 계약 섹션 렌더링")
	hud.open_line = String(mk["route_id"])
	var lines_box := VBoxContainer.new()
	add_child_autofree(lines_box)
	Panels.fill(hud, "lines", lines_box)
	assert_gt(lines_box.get_child_count(), 2, "노선 창 항구 단계·증설 단추 렌더링")
