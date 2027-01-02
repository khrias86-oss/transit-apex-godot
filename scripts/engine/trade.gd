class_name Trade
extends RefCounted

# 세계 무역·해운·항공 핵심 규칙(B5).
# - 항구 3단계(수심·크레인): 단계를 올려야 대형 벌크·유조·컨테이너선이 입항하고 하역이 빨라지며 줄서기가 풀린다.
# - 대륙별 화물 시세 격차: 남는 곳은 싸고 모자란 곳은 비싸며, 많이 실어 나르면 격차가 서서히 줄고 다른 물건이 떠오른다.
# - 5년 장기 계약(최대 3건): 연간 목표 달성 시 덧돈·평판, 미달 시 위약금·평판 하락.
# - 항공: 여객·우편·고가 경량 화물(반도체·의약·특송) 프리미엄과 허브 공항 환승 수요.
# - 위험 3종: 태풍 철(우회 가능), 기름값 오름(원유·정제유 수송·수소선으로 완화), 항구 줄서기(항구 증설로 해소).

# ===== 항구 3단계 상수 (인덱스 = 항구 단계 1..3) =====
const PORT_MAX_LEVEL: int = 3
const PORT_UPGRADE_COST: Array[int] = [0, 0, 420000, 880000]
const PORT_DWELL_MULT: Array[float] = [1.0, 1.0, 0.72, 0.50]
const PORT_BERTHS: Array[int] = [2, 2, 3, 5]
const PORT_YARD_CAP: Array[float] = [480.0, 480.0, 2200.0, 5600.0]
const PORT_EXPORT_MULT: Array[float] = [1.0, 1.0, 2.3, 4.8]

# ===== 대륙 간 운임·시세 상수 =====
const PRICE_MIN: float = 0.52
const PRICE_MAX: float = 1.80
const SPREAD_GAIN: float = 1.65          # 시세 격차 1.0당 운임 가산 배율
const SPREAD_MAX_MULT: float = 3.10
const SPREAD_MIN_MULT: float = 0.55
const PRICE_DRIFT_UNIT: float = 0.000085 # 1톤 대륙 간 수송 시 출발·도착 대륙 시세 변동 폭
const PRICE_REVERT_MONTH: float = 0.05   # 매달 기준 시세로 돌아가는 비율

# 대륙 간 해운·항공 요율(4막 기준: 대륙 안 기차 1, 대륙 간 항공 여객 2~3, 대륙 간 해운 4~6, 해운 초기비 기차의 ~5배)
const SEA_BASE_RATE: float = 0.58
const SEA_OCEAN_RATE: float = 0.46
const SEA_MEGA_RATE: float = 0.34
const SEA_ULTRA_RATE: float = 0.255
const AIR_PAX_RATE: float = 1.25
const AIR_HIGH_RATE: float = 1.75
const AIR_FREIGHT_RATE: float = 0.55
const AIR_BULK_PENALTY: float = 0.18

# ===== 허브 공항 환승 상수 =====
const HUB_PER_CONN: float = 0.35         # 추가 연결 노선·환승역당 승객 가산 비율
const HUB_MAX_BONUS: float = 1.20        # 최대 +120% (총 2.2배)
const HUB_POOL_CAP: float = 640.0

# ===== 5년 장기 계약 상수 =====
const CONTRACT_YEARS: int = 5
const CONTRACT_MAX_ACTIVE: int = 3
const CONTRACT_OFFERS_MAX: int = 4
const CONTRACT_BONUS_RATE: float = 0.35
const CONTRACT_PENALTY_RATE: float = 0.25
const CONTRACT_COMPLETE_MULT: float = 1.50
const CONTRACT_REP_GAIN: int = 8
const CONTRACT_REP_COMPLETE: int = 15
const CONTRACT_REP_LOSS: int = 10

# ===== 위험 3종 상수 =====
const TYPHOON_MONTHS: Array[int] = [7, 8, 9, 10]
const TYPHOON_SHIP_SPEED: float = 0.55
const TYPHOON_AIR_SPEED: float = 0.80
const FUEL_MIN: float = 0.85
const FUEL_MAX: float = 1.55
const FUEL_SURGE_THRESH: float = 1.20
const FUEL_RELIEF_PER_TON: float = 0.00022
const QUEUE_DWELL_STEP: float = 0.35
const QUEUE_DWELL_MAX_ADD: float = 1.20

# 대륙 성격별 기준 시세: 남는 물건은 싸고(0.62~0.72), 모자란 물건은 비싸다(1.36~1.58).
const BASE_CHEAP: Dictionary = {
	"resource": ["coal", "iron", "crude_oil", "stone", "silicon", "lithium", "hydrogen"],
	"industrial": ["steel", "goods", "machinery", "containers", "semiconductors", "pharma", "batteries", "evs", "fuel", "plastics", "glass", "ecommerce"],
	"agri": ["grain", "livestock", "food", "timber", "paper"],
	"home": ["coal", "steel", "timber"]
}
const BASE_DEAR: Dictionary = {
	"resource": ["goods", "food", "machinery", "fuel", "evs", "pharma", "semiconductors", "ecommerce", "containers"],
	"industrial": ["coal", "iron", "crude_oil", "silicon", "lithium", "grain", "food", "timber", "livestock"],
	"agri": ["steel", "goods", "machinery", "containers", "fuel", "semiconductors", "pharma", "evs", "ecommerce", "cement"],
	"home": ["crude_oil", "fuel", "food", "containers", "semiconductors", "pharma", "evs", "lithium", "machinery"]
}

# 대륙 사이 주요 태풍 해협 구역(300×300 지도 기준)
const TYPHOON_ZONES: Dictionary = {
	"east_strait": Rect2i(144, 18, 30, 122),
	"south_strait": Rect2i(18, 144, 122, 30),
	"central_sea": Rect2i(134, 134, 48, 48)
}


# ===== 상태 초기화(옛 저장 호환: 항상 get으로 안전하게 읽고 채운다) =====
static func ensure(eng: TycoonEngine) -> Dictionary:
	var tr: Dictionary = eng.state.get("trade", {})
	if tr.is_empty():
		tr = {
			"prices": {},
			"flow": {},
			"contracts": [],
			"contract_offers": [],
			"contract_seq": 0,
			"reputation": 0,
			"typhoon": {"active": false, "zone": "", "rect": [0, 0, 0, 0]},
			"fuel_index": 1.0,
			"last_day_tick": -1,
			"last_month_no": -1
		}
		eng.state["trade"] = tr
	if Continents.is_expanded(eng.state) and (tr.get("prices", {}) as Dictionary).is_empty():
		_init_continental_prices(eng, tr)
	if (tr.get("contract_offers", []) as Array).is_empty() and LinePlanner.is_big(eng) and not bool(tr.get("offers_seeded", false)):
		tr["offers_seeded"] = true
		_fill_offers(eng, tr)
	return tr


# 엔진 난수 흐름(eng.rng)을 건드리지 않고 씨앗 기반으로 결정적 0..1 난수를 얻는다.
static func _det_rand(eng: TycoonEngine, tag: Variant) -> float:
	var h: int = hash([int((eng.state.get("config", {}) as Dictionary).get("seed", 1)), tag])
	return float(absi(h) % 100001) / 100000.0


# ===== 항구 3단계 (수심·크레인) =====
static func port_level(st: Dictionary) -> int:
	if st.is_empty():
		return 1
	return clampi(int(st.get("port_level", 1)), 1, PORT_MAX_LEVEL)


static func ship_port_level(spec: Dictionary) -> int:
	return clampi(int(spec.get("port_level", 1)), 1, PORT_MAX_LEVEL)


static func port_upgrade_cost(st: Dictionary) -> int:
	var lv: int = port_level(st)
	if lv >= PORT_MAX_LEVEL:
		return 0
	return PORT_UPGRADE_COST[lv + 1]


static func can_port_dock(eng: TycoonEngine, st: Dictionary, spec: Dictionary) -> bool:
	if String(spec.get("mode", "")) != "sea":
		return true
	if not LinePlanner.is_big(eng):
		return true
	return port_level(st) >= ship_port_level(spec)


static func can_route_dock(eng: TycoonEngine, route: Dictionary, spec: Dictionary) -> bool:
	if String(spec.get("mode", "")) != "sea" or not LinePlanner.is_big(eng):
		return true
	var need: int = ship_port_level(spec)
	if need <= 1:
		return true
	for sid: String in route.get("station_ids", []):
		var st: Dictionary = eng._find_station(sid)
		if st.is_empty() or port_level(st) < need:
			return false
	return true


# 항구의 수심·크레인 단계를 한 단계 올린다(1 → 2 → 3).
static func cmd_upgrade_port(eng: TycoonEngine, comp: Dictionary, station_id: String) -> Dictionary:
	var st: Dictionary = eng._find_station(station_id)
	if st.is_empty():
		return Msg.fail("ERR_STATION_GONE")
	if String(st["owner_id"]) != String(comp["id"]):
		return Msg.fail("ERR_NOT_OWNER")
	if String(st["kind"]) != "port":
		return Msg.fail("ERR_STATION_KIND")
	var lv: int = port_level(st)
	if lv >= PORT_MAX_LEVEL:
		return Msg.fail("ERR_PORT_MAX", [PORT_MAX_LEVEL])
	var cost: int = PORT_UPGRADE_COST[lv + 1]
	if int(comp["cash"]) < cost:
		return Msg.fail("ERR_NEED_CASH", [Msg.money(cost)])
	comp["cash"] = int(comp["cash"]) - cost
	comp["monthly_exp"] = int(comp["monthly_exp"]) + cost
	st["port_level"] = lv + 1
	st["cost"] = int(st["cost"]) + cost
	if bool(comp.get("is_human", false)):
		eng.sfx_requested.emit("build_station")
	eng.structures_changed.emit()
	return Msg.ok("MSG_PORT_UPGRADED", [Names.station(st), lv + 1, Msg.money(cost)], {"port_level": lv + 1, "cost": cost})


# ===== 대륙별 화물 시세와 격차 =====
static func _init_continental_prices(eng: TycoonEngine, tr: Dictionary) -> void:
	var prices: Dictionary = {}
	for c: Dictionary in eng.state.get("continents", []):
		var cid: String = String(c["id"])
		var kind: String = String(c["kind"])
		var table: Dictionary = {}
		for cargo_id: String in GameData.CARGOS:
			if String(GameData.CARGOS[cargo_id].get("world", "earth")) != "earth":
				continue
			table[cargo_id] = _equilibrium_price(eng, cid, kind, cargo_id)
		prices[cid] = table
	tr["prices"] = prices


static func _equilibrium_price(eng: TycoonEngine, cont_id: String, kind: String, cargo_id: String) -> float:
	var base: float = 1.0
	if (BASE_CHEAP.get(kind, []) as Array).has(cargo_id):
		base = 0.66
	elif (BASE_DEAR.get(kind, []) as Array).has(cargo_id):
		base = 1.48
	# 대륙 안 실제 생산·소비 산업 수를 반영해 미세 조정한다
	var prod_n: int = 0
	var cons_n: int = 0
	for ind: Dictionary in eng.state["industries"]:
		if Continents.continent_of(eng.state, Vector2i(int(ind["x"]), int(ind["y"]))) != cont_id:
			continue
		if (ind["produces"] as Array).has(cargo_id):
			prod_n += 1
		if (ind["accepts"] as Array).has(cargo_id):
			cons_n += 1
	base += clampf(float(cons_n - prod_n) * 0.045, -0.14, 0.18)
	var jitter: float = (_det_rand(eng, ["eq", cont_id, cargo_id]) - 0.5) * 0.08
	return snappedf(clampf(base + jitter, PRICE_MIN, PRICE_MAX), 0.01)


static func price_at(eng: TycoonEngine, cont_id: String, cargo_id: String) -> float:
	if not Continents.is_expanded(eng.state) or cont_id == "":
		return 1.0
	var tr: Dictionary = ensure(eng)
	var tbl: Dictionary = (tr.get("prices", {}) as Dictionary).get(cont_id, {})
	return float(tbl.get(cargo_id, 1.0))


static func spread(eng: TycoonEngine, from_cont: String, to_cont: String, cargo_id: String) -> float:
	if not Continents.is_expanded(eng.state) or from_cont == "" or to_cont == "" or from_cont == to_cont:
		return 0.0
	return price_at(eng, to_cont, cargo_id) - price_at(eng, from_cont, cargo_id)


static func spread_mult(eng: TycoonEngine, from_cont: String, to_cont: String, cargo_id: String) -> float:
	var s: float = spread(eng, from_cont, to_cont, cargo_id)
	if absf(s) < 0.001:
		return 1.0
	if s > 0.0:
		return clampf(1.0 + s * SPREAD_GAIN, 1.0, SPREAD_MAX_MULT)
	return clampf(1.0 + s * 0.60, SPREAD_MIN_MULT, 1.0)


# 대륙 간 수송량이 쌓이면 출발 대륙 시세는 오르고 도착 대륙 시세는 내려 격차가 천천히 줄어든다.
static func _record_trade_flow(eng: TycoonEngine, from_cont: String, to_cont: String, cargo_id: String, qty: int) -> void:
	if from_cont == "" or to_cont == "" or from_cont == to_cont or qty <= 0:
		return
	var tr: Dictionary = ensure(eng)
	var prices: Dictionary = tr["prices"]
	if not prices.has(from_cont) or not prices.has(to_cont):
		return
	var delta: float = float(qty) * PRICE_DRIFT_UNIT
	prices[from_cont][cargo_id] = snappedf(clampf(float(prices[from_cont].get(cargo_id, 1.0)) + delta, PRICE_MIN, PRICE_MAX), 0.001)
	prices[to_cont][cargo_id] = snappedf(clampf(float(prices[to_cont].get(cargo_id, 1.0)) - delta, PRICE_MIN, PRICE_MAX), 0.001)
	var key: String = "%s>%s:%s" % [from_cont, to_cont, cargo_id]
	var flow: Dictionary = tr["flow"]
	flow[key] = float(flow.get(key, 0.0)) + float(qty)


# 세계 창 '무역 시세' 표: 어디서 어디로 무엇을 나르면 얼마나 남는지 상위 N줄을 돌려준다.
static func top_opportunities(eng: TycoonEngine, limit: int = 5) -> Array:
	if not Continents.is_expanded(eng.state):
		return []
	var tr: Dictionary = ensure(eng)
	var era: int = int(eng.state["era"])
	var conts: Array = eng.state.get("continents", [])
	# 각 대륙에서 실제로 생산되는 화물만 출발 후보로 잡아 헛된 표가 나오지 않게 한다
	var produced_in: Dictionary = {}
	for ind: Dictionary in eng.state["industries"]:
		var cid: String = Continents.continent_of(eng.state, Vector2i(int(ind["x"]), int(ind["y"])))
		if cid == "":
			continue
		var bag: Dictionary = produced_in.get_or_add(cid, {})
		for c_id: String in ind["produces"]:
			bag[c_id] = true
	var rows: Array = []
	for a: Dictionary in conts:
		var fa: String = String(a["id"])
		var bag: Dictionary = produced_in.get(fa, {})
		for b: Dictionary in conts:
			var fb: String = String(b["id"])
			if fa == fb:
				continue
			for cargo_id: String in bag:
				var cdef: Dictionary = GameData.CARGOS.get(cargo_id, {})
				if cdef.is_empty() or int(cdef.get("era", 1)) > era or String(cdef.get("world", "earth")) != "earth":
					continue
				var pf: float = float((tr["prices"][fa] as Dictionary).get(cargo_id, 1.0))
				var pt: float = float((tr["prices"][fb] as Dictionary).get(cargo_id, 1.0))
				var sp: float = pt - pf
				if sp <= 0.05:
					continue
				var sm: float = spread_mult(eng, fa, fb, cargo_id)
				var is_air_best: bool = GameData.AIR_HIGH_CARGO.has(cargo_id)
				var mode_hint: String = "air" if is_air_best else "sea"
				var ref_dist: float = 140.0
				var ref_cap: int = 1200 if mode_hint == "sea" else 100
				var margin_100: int = int(Fare.trade_quote(cargo_id, 100, ref_dist, Fare.par_days(ref_dist), mode_hint, true, sm, ref_cap))
				var spread_pct: int = roundi((pt / maxf(0.2, pf) - 1.0) * 100.0)
				rows.append({
					"from_cont": fa, "to_cont": fb,
					"from_name": String(a["name"]), "to_name": String(b["name"]),
					"cargo": cargo_id, "p_from": pf, "p_to": pt,
					"spread": sp, "spread_pct": spread_pct, "spread_mult": sm,
					"margin_100": margin_100, "mode": mode_hint
				})
	rows.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		if int(x["margin_100"]) != int(y["margin_100"]):
			return int(x["margin_100"]) > int(y["margin_100"])
		return float(x["spread"]) > float(y["spread"]))
	return rows.slice(0, limit)


# ===== 허브 공항 & 항공 특화 =====
static func is_air_priority(cargo_id: String) -> bool:
	return GameData.AIR_HIGH_CARGO.has(cargo_id)


static func airport_connections(eng: TycoonEngine, st: Dictionary) -> int:
	if st.is_empty() or String(st["kind"]) != "airport":
		return 0
	var sid: String = String(st["id"])
	var route_n: int = 0
	for r: Dictionary in eng.state["routes"]:
		if r["status"] == "ok" and (r["station_ids"] as Array).has(sid):
			route_n += 1
	var feeder_n: int = Hub.links(eng, st).size()
	return route_n + feeder_n


static func is_hub_airport(eng: TycoonEngine, st: Dictionary) -> bool:
	return airport_connections(eng, st) >= 2


static func hub_transfer_mult(eng: TycoonEngine, st: Dictionary) -> float:
	var conn: int = airport_connections(eng, st)
	if conn < 2:
		return 1.0
	return 1.0 + minf(HUB_MAX_BONUS, float(conn - 1) * HUB_PER_CONN)


# ===== 위험 3종: 태풍 철, 기름값 오름, 항구 줄서기 =====
static func typhoon_info(eng: TycoonEngine) -> Dictionary:
	var tr: Dictionary = ensure(eng)
	return tr.get("typhoon", {"active": false, "zone": "", "rect": [0, 0, 0, 0]})


static func in_typhoon(eng: TycoonEngine, pos: Vector2) -> bool:
	if not Continents.is_expanded(eng.state):
		return false
	var ty: Dictionary = typhoon_info(eng)
	if not bool(ty.get("active", false)):
		return false
	var r: Array = ty.get("rect", [0, 0, 0, 0])
	if r.size() < 4:
		return false
	return Rect2i(int(r[0]), int(r[1]), int(r[2]), int(r[3])).has_point(Vector2i(pos.round()))


static func route_hits_typhoon(eng: TycoonEngine, route: Dictionary) -> bool:
	if not Continents.is_expanded(eng.state):
		return false
	var ty: Dictionary = typhoon_info(eng)
	if not bool(ty.get("active", false)):
		return false
	for p: Vector2 in route.get("path", []):
		if in_typhoon(eng, p):
			return true
	return false


# 태풍 구역을 지나는 배·비행기만 느려진다. 태풍 밖으로 항로를 돌리면 제 속도를 낸다.
static func speed_mult(eng: TycoonEngine, v: Dictionary, _route: Dictionary) -> float:
	var mode: String = String(v.get("mode", ""))
	if mode != "sea" and mode != "air":
		return 1.0
	if in_typhoon(eng, Vector2(float(v["x"]), float(v["y"]))):
		return TYPHOON_SHIP_SPEED if mode == "sea" else TYPHOON_AIR_SPEED
	return 1.0


static func fuel_index(eng: TycoonEngine) -> float:
	if not Continents.is_expanded(eng.state):
		return 1.0
	return float(ensure(eng).get("fuel_index", 1.0))


# 기름값 오름은 내연 해운·항공 운영비를 끌어올린다. 수소선·하이브리드기·철도는 영향이 없다.
static func fuel_run_mult(eng: TycoonEngine, spec: Dictionary) -> float:
	var mode: String = String(spec.get("mode", ""))
	if mode != "sea" and mode != "air":
		return 1.0
	if bool(spec.get("clean_fuel", false)):
		return 1.0
	var fi: float = fuel_index(eng)
	if fi <= 1.0:
		return 1.0
	return 1.0 + (fi - 1.0) * 1.1


# 항구 줄서기 상태: 배정된 선박 수가 항구 선석(단계별 2·3·5)을 넘으면 정차 시간이 길어진다.
static func port_queue_info(eng: TycoonEngine, st: Dictionary) -> Dictionary:
	if st.is_empty() or String(st["kind"]) != "port":
		return {"ships": 0, "berths": 2, "excess": 0, "dwell_add": 0.0, "congested": false}
	var sid: String = String(st["id"])
	var ships: int = 0
	for v: Dictionary in eng.state["vehicles"]:
		if String(v.get("mode", "")) != "sea":
			continue
		var r: Dictionary = eng._find_route(String(v.get("route_id", "")))
		if not r.is_empty() and (r["station_ids"] as Array).has(sid):
			ships += 1
	var berths: int = PORT_BERTHS[port_level(st)]
	var excess: int = maxi(0, ships - berths)
	var add: float = minf(QUEUE_DWELL_MAX_ADD, float(excess) * QUEUE_DWELL_STEP)
	return {"ships": ships, "berths": berths, "excess": excess, "dwell_add": add, "congested": excess > 0}


# 항구 크레인 단계(빠름)와 항구 줄서기(느림)를 반영한 정차 시간 배율.
static func dwell_mult(eng: TycoonEngine, v: Dictionary, st: Dictionary) -> float:
	if String(v.get("mode", "")) != "sea" or st.is_empty() or not LinePlanner.is_big(eng):
		return 1.0
	var lv: int = port_level(st)
	var crane_m: float = PORT_DWELL_MULT[lv]
	var q: Dictionary = port_queue_info(eng, st)
	return crane_m * (1.0 + float(q["dwell_add"]))


# ===== 5년 장기 계약 (한 번에 최대 3건) =====
static func active_contracts(eng: TycoonEngine) -> Array:
	return ensure(eng).get("contracts", [])


static func offer_contracts(eng: TycoonEngine) -> Array:
	return ensure(eng).get("contract_offers", [])


static func reputation(eng: TycoonEngine) -> int:
	return int(ensure(eng).get("reputation", 0))


static func refresh_offers(eng: TycoonEngine) -> void:
	_fill_offers(eng, ensure(eng))


static func _fill_offers(eng: TycoonEngine, tr: Dictionary) -> void:
	var offers: Array = tr.get("contract_offers", [])
	var active: Array = tr.get("contracts", [])
	if offers.size() >= CONTRACT_OFFERS_MAX:
		return
	var used_issuers: Dictionary = {}
	for c: Dictionary in active:
		used_issuers[String(c["issuer_id"]) + ":" + String(c["cargo"])] = true
	for o: Dictionary in offers:
		used_issuers[String(o["issuer_id"]) + ":" + String(o["cargo"])] = true
	var era: int = int(eng.state["era"])
	var expanded: bool = Continents.is_expanded(eng.state)
	var cands: Array = []
	# 공장: 원료·중간재 수용 계약
	for ind: Dictionary in eng.state["industries"]:
		var cid: String = Continents.continent_of(eng.state, Vector2i(int(ind["x"]), int(ind["y"])))
		for cargo_id: String in ind.get("accepts", []):
			if used_issuers.has(String(ind["id"]) + ":" + cargo_id):
				continue
			if int((GameData.CARGOS.get(cargo_id, {}) as Dictionary).get("era", 1)) > era:
				continue
			cands.append({"issuer_kind": "industry", "issuer_id": String(ind["id"]), "issuer_name": String(GameData.INDUSTRIES[ind["kind"]]["name"]), "continent": cid, "cargo": cargo_id})
	# 도시: 소비재·식료품·첨단 화물 계약
	var town_cargos: Array = ["goods", "food", "fuel", "containers", "semiconductors", "pharma", "evs"]
	for town: Dictionary in eng.state["towns"]:
		var cid: String = Continents.continent_of(eng.state, Vector2i(int(town["x"]), int(town["y"])))
		for cargo_id: String in town_cargos:
			if int((GameData.CARGOS.get(cargo_id, {}) as Dictionary).get("era", 1)) > era:
				continue
			if used_issuers.has(String(town["id"]) + ":" + cargo_id):
				continue
			cands.append({"issuer_kind": "town", "issuer_id": String(town["id"]), "issuer_name": String(town["name"]), "continent": cid, "cargo": cargo_id})
	if cands.is_empty():
		return
	var rep: int = int(tr.get("reputation", 0))
	var rep_bonus: float = 1.0 + clampf(float(rep), -30.0, 100.0) * 0.004
	var month_tag: int = int(eng.state["year"]) * 12 + int(eng.state["month"])
	while offers.size() < CONTRACT_OFFERS_MAX and not cands.is_empty():
		var idx: int = int(floor(_det_rand(eng, ["offer", month_tag, offers.size()]) * float(cands.size()))) % cands.size()
		var pick: Dictionary = cands[idx]
		cands.remove_at(idx)
		var cargo_id: String = String(pick["cargo"])
		var base_tons: int = (600 + era * 400) if expanded else (240 + era * 120)
		if GameData.AIR_HIGH_CARGO.has(cargo_id):
			base_tons = maxi(120, base_tons / 3)
		var tons: int = roundi(float(base_tons) * (0.85 + 0.35 * _det_rand(eng, ["tons", month_tag, offers.size()])) / 50.0) * 50
		var ref_val: float = float(tons) * Fare.unit_price(cargo_id) * (3.5 if expanded else 1.8)
		var bonus: int = roundi(ref_val * CONTRACT_BONUS_RATE * rep_bonus / 1000.0) * 1000
		var penalty: int = roundi(ref_val * CONTRACT_PENALTY_RATE / 1000.0) * 1000
		tr["contract_seq"] = int(tr.get("contract_seq", 0)) + 1
		offers.append({
			"id": int(tr["contract_seq"]),
			"issuer_kind": pick["issuer_kind"],
			"issuer_id": pick["issuer_id"],
			"issuer_name": pick["issuer_name"],
			"continent": pick["continent"],
			"cargo": cargo_id,
			"annual_tons": maxi(100, tons),
			"years_total": CONTRACT_YEARS,
			"years_done": 0,
			"years_met": 0,
			"year_delivered": 0,
			"months_in_year": 0,
			"annual_bonus": maxi(20000, bonus),
			"annual_penalty": maxi(15000, penalty),
			"completion_bonus": maxi(40000, roundi(float(bonus) * CONTRACT_COMPLETE_MULT / 1000.0) * 1000)
		})
	tr["contract_offers"] = offers


static func cmd_sign_contract(eng: TycoonEngine, comp: Dictionary, offer_id: int) -> Dictionary:
	if not bool(comp.get("is_human", false)):
		return Msg.fail("ERR_INVALID_COMPANY")
	var tr: Dictionary = ensure(eng)
	var active: Array = tr["contracts"]
	if active.size() >= CONTRACT_MAX_ACTIVE:
		return Msg.fail("ERR_CONTRACT_MAX", [CONTRACT_MAX_ACTIVE])
	var offers: Array = tr["contract_offers"]
	for i: int in range(offers.size()):
		if int(offers[i]["id"]) == offer_id:
			var c: Dictionary = offers[i]
			offers.remove_at(i)
			c["start_year"] = int(eng.state["year"])
			c["start_month"] = int(eng.state["month"])
			c["years_done"] = 0
			c["years_met"] = 0
			c["year_delivered"] = 0
			c["months_in_year"] = 0
			active.append(c)
			return Msg.ok("MSG_CONTRACT_SIGNED", ["@" + String(c["issuer_name"]), "@" + String(GameData.CARGOS[c["cargo"]]["name"]), int(c["annual_tons"])], {"contract_id": int(c["id"])})
	return Msg.fail("ERR_CONTRACT_GONE")


static func cmd_cancel_contract(eng: TycoonEngine, comp: Dictionary, contract_id: int) -> Dictionary:
	if not bool(comp.get("is_human", false)):
		return Msg.fail("ERR_INVALID_COMPANY")
	var tr: Dictionary = ensure(eng)
	var active: Array = tr["contracts"]
	for i: int in range(active.size()):
		if int(active[i]["id"]) == contract_id:
			var c: Dictionary = active[i]
			active.remove_at(i)
			var pen: int = int(c["annual_penalty"])
			comp["cash"] = int(comp["cash"]) - pen
			comp["monthly_exp"] = int(comp["monthly_exp"]) + pen
			tr["reputation"] = maxi(-50, int(tr.get("reputation", 0)) - CONTRACT_REP_LOSS)
			return Msg.ok("MSG_CONTRACT_CANCELLED", [Msg.money(pen)], {"penalty": pen})
	return Msg.fail("ERR_CONTRACT_GONE")


static func _record_contract_delivery(eng: TycoonEngine, comp: Dictionary, st: Dictionary, cargo_id: String, qty: int) -> void:
	if not bool(comp.get("is_human", false)) or qty <= 0:
		return
	var tr: Dictionary = eng.state.get("trade", {})
	var active: Array = tr.get("contracts", [])
	if active.is_empty():
		return
	var st_cont: String = Continents.continent_of(eng.state, Vector2i(int(st["x"]), int(st["y"])))
	for c: Dictionary in active:
		if String(c["cargo"]) != cargo_id:
			continue
		var match_ok: bool = false
		var want_cont: String = String(c.get("continent", ""))
		if want_cont != "" and st_cont == want_cont and String(st["kind"]) in ["port", "airport"]:
			match_ok = true
		elif String(c["issuer_kind"]) == "industry":
			var ind: Dictionary = eng._find_industry(String(c["issuer_id"]))
			if not ind.is_empty() and Hub.reaches(eng, st, Vector2(float(ind["x"]), float(ind["y"]))):
				match_ok = true
		elif String(c["issuer_kind"]) == "town":
			var tid: String = String(c["issuer_id"])
			for s: Dictionary in Hub.whole(eng, st):
				if (s.get("cover", {}) as Dictionary).has(tid):
					match_ok = true
					break
		if match_ok:
			c["year_delivered"] = int(c.get("year_delivered", 0)) + qty


# ===== 시뮬레이션 훅 (OpsSystem에서 한두 줄로 호출) =====
static func on_tick(eng: TycoonEngine) -> void:
	if not LinePlanner.is_big(eng):
		return
	var tr: Dictionary = ensure(eng)
	var tick: int = int(eng.state["tick"])
	var day_no: int = tick / TycoonEngine.TICKS_PER_DAY
	if day_no != int(tr.get("last_day_tick", -1)):
		tr["last_day_tick"] = day_no
		_on_day(eng)
	var month_no: int = int(eng.state["year"]) * 12 + int(eng.state["month"])
	if month_no != int(tr.get("last_month_no", -1)):
		var first_init: bool = int(tr.get("last_month_no", -1)) < 0
		tr["last_month_no"] = month_no
		if not first_init:
			_on_month(eng, tr)
		else:
			_update_typhoon(eng, tr)


static func _on_day(eng: TycoonEngine) -> void:
	var expanded: bool = Continents.is_expanded(eng.state)
	# 대륙 확장 시 항구 야적장(대륙 배후지 수출 물량)과 허브 공항 환승 승객을 모은다
	var served_ports: Dictionary = {}
	var served_airports: Dictionary = {}
	for v: Dictionary in eng.state["vehicles"]:
		var r: Dictionary = eng._find_route(String(v.get("route_id", "")))
		if r.is_empty() or r["status"] != "ok":
			continue
		if String(r["mode"]) == "sea":
			for sid: String in r["station_ids"]:
				served_ports[sid] = true
		elif String(r["mode"]) == "air":
			for sid: String in r["station_ids"]:
				served_airports[sid] = true
	if expanded and not served_ports.is_empty():
		var cont_supply: Dictionary = _continent_daily_supply(eng)
		for sid: String in served_ports:
			var st: Dictionary = eng._find_station(sid)
			if st.is_empty() or String(st["kind"]) != "port":
				continue
			var cid: String = Continents.continent_of(eng.state, Vector2i(int(st["x"]), int(st["y"])))
			var sup: Dictionary = cont_supply.get(cid, {})
			if sup.is_empty():
				continue
			var lv: int = port_level(st)
			var yard: Dictionary = st.get_or_add("trade_yard", {})
			var cap: float = PORT_YARD_CAP[lv]
			var rate_m: float = PORT_EXPORT_MULT[lv]
			for cargo_id: String in sup:
				var add: float = float(sup[cargo_id]) * 0.24 * rate_m
				yard[cargo_id] = minf(cap, float(yard.get(cargo_id, 0.0)) + add)
	for sid: String in served_airports:
		var st: Dictionary = eng._find_station(sid)
		if st.is_empty() or String(st["kind"]) != "airport":
			continue
		var conn: int = airport_connections(eng, st)
		if conn < 2 and not expanded:
			continue
		var pool: Dictionary = st.get_or_add("hub_pool", {})
		var mult: float = hub_transfer_mult(eng, st) - 1.0
		var base_pax: float = _continent_pax_base(eng, st)
		if mult > 0.0:
			pool["passengers"] = minf(HUB_POOL_CAP, float(pool.get("passengers", 0.0)) + base_pax * mult)
			pool["mail"] = minf(HUB_POOL_CAP * 0.4, float(pool.get("mail", 0.0)) + base_pax * 0.28 * mult)
		if expanded:
			# 대륙 공항은 도시권 원거리 출장객과 첨단 특송 물량을 모은다
			pool["passengers"] = minf(HUB_POOL_CAP, float(pool.get("passengers", 0.0)) + base_pax * 0.55)
			pool["mail"] = minf(HUB_POOL_CAP * 0.4, float(pool.get("mail", 0.0)) + base_pax * 0.20)
			var cid: String = Continents.continent_of(eng.state, Vector2i(int(st["x"]), int(st["y"])))
			var sup: Dictionary = _continent_daily_supply(eng).get(cid, {})
			for hi: String in ["semiconductors", "pharma", "ecommerce"]:
				if float(sup.get(hi, 0.0)) > 0.0:
					pool[hi] = minf(220.0, float(pool.get(hi, 0.0)) + float(sup[hi]) * 0.22)


static func _continent_pax_base(eng: TycoonEngine, st: Dictionary) -> float:
	var cid: String = Continents.continent_of(eng.state, Vector2i(int(st["x"]), int(st["y"])))
	var best: float = 8.0
	for town: Dictionary in eng.state["towns"]:
		if cid != "" and Continents.continent_of(eng.state, Vector2i(int(town["x"]), int(town["y"]))) != cid:
			continue
		var d: float = Vector2(float(town["x"]), float(town["y"])).distance_to(Vector2(float(st["x"]), float(st["y"])))
		if d <= 28.0:
			best = maxf(best, SupplySystem.daily_passengers(town) * 0.35)
	return best


static func _continent_daily_supply(eng: TycoonEngine) -> Dictionary:
	var out: Dictionary = {}
	for ind: Dictionary in eng.state["industries"]:
		var cid: String = Continents.continent_of(eng.state, Vector2i(int(ind["x"]), int(ind["y"])))
		if cid == "":
			continue
		var bag: Dictionary = out.get_or_add(cid, {})
		var rate: float = SupplySystem.daily_output(ind, eng)
		for cargo_id: String in ind.get("produces", []):
			bag[cargo_id] = float(bag.get(cargo_id, 0.0)) + rate
	for town: Dictionary in eng.state["towns"]:
		var cid: String = Continents.continent_of(eng.state, Vector2i(int(town["x"]), int(town["y"])))
		if cid == "":
			continue
		var bag: Dictionary = out.get_or_add(cid, {})
		var pax: float = SupplySystem.daily_passengers(town)
		bag["passengers"] = float(bag.get("passengers", 0.0)) + pax * 0.22
		bag["mail"] = float(bag.get("mail", 0.0)) + pax * 0.08
	return out


static func _on_month(eng: TycoonEngine, tr: Dictionary) -> void:
	if Continents.is_expanded(eng.state):
		_roll_prices_month(eng, tr)
		_update_typhoon(eng, tr)
		_update_fuel_month(eng, tr)
	_settle_contracts_month(eng, tr)
	_fill_offers(eng, tr)


static func _roll_prices_month(eng: TycoonEngine, tr: Dictionary) -> void:
	var prices: Dictionary = tr.get("prices", {})
	var month_no: int = int(eng.state["year"]) * 12 + int(eng.state["month"])
	for c: Dictionary in eng.state.get("continents", []):
		var cid: String = String(c["id"])
		var kind: String = String(c["kind"])
		var tbl: Dictionary = prices.get_or_add(cid, {})
		for cargo_id: String in GameData.CARGOS:
			if String(GameData.CARGOS[cargo_id].get("world", "earth")) != "earth":
				continue
			var eq: float = _equilibrium_price(eng, cid, kind, cargo_id)
			var cur: float = float(tbl.get(cargo_id, eq))
			var wave: float = (_det_rand(eng, ["wave", month_no, cid, cargo_id]) - 0.5) * 0.06
			tbl[cargo_id] = snappedf(clampf(lerpf(cur, eq, PRICE_REVERT_MONTH) + wave, PRICE_MIN, PRICE_MAX), 0.001)


static func _update_typhoon(eng: TycoonEngine, tr: Dictionary) -> void:
	if not Continents.is_expanded(eng.state):
		tr["typhoon"] = {"active": false, "zone": "", "rect": [0, 0, 0, 0]}
		return
	var month: int = int(eng.state["month"])
	var year: int = int(eng.state["year"])
	var was_active: bool = bool((tr.get("typhoon", {}) as Dictionary).get("active", false))
	if TYPHOON_MONTHS.has(month):
		var keys: Array = TYPHOON_ZONES.keys()
		keys.sort()
		var zname: String = String(keys[absi(hash([int(eng.state["config"]["seed"]), year, month])) % keys.size()])
		var r: Rect2i = TYPHOON_ZONES[zname]
		tr["typhoon"] = {"active": true, "zone": zname, "rect": [r.position.x, r.position.y, r.size.x, r.size.y]}
		if not was_active:
			eng._push_news("NEWS_TYPHOON_START", [], "alert")
	else:
		tr["typhoon"] = {"active": false, "zone": "", "rect": [0, 0, 0, 0]}


static func _update_fuel_month(eng: TycoonEngine, tr: Dictionary) -> void:
	var month_no: int = int(eng.state["year"]) * 12 + int(eng.state["month"])
	var cur: float = float(tr.get("fuel_index", 1.0))
	var shock: float = _det_rand(eng, ["fuel", month_no])
	var target: float = 1.0
	if int(eng.state["era"]) >= 2 and shock > 0.84:
		target = 1.42
	elif shock < 0.18:
		target = 0.88
	var next_fi: float = snappedf(clampf(lerpf(cur, target, 0.25) + (shock - 0.5) * 0.08, FUEL_MIN, FUEL_MAX), 0.01)
	if next_fi >= FUEL_SURGE_THRESH and cur < FUEL_SURGE_THRESH:
		eng._push_news("NEWS_FUEL_SURGE", [roundi(next_fi * 100.0)], "alert")
	tr["fuel_index"] = next_fi
	# 유가 상승분을 내연 선박·항공기 월 운영비에 반영한다
	if next_fi > 1.01:
		for comp: Dictionary in eng.state["companies"]:
			if not bool(comp.get("active", true)):
				continue
			var extra_total: int = 0
			for v: Dictionary in eng.state["vehicles"]:
				if String(v["owner_id"]) != String(comp["id"]):
					continue
				var spec: Dictionary = GameData.get_vehicle_spec(String(v["spec_id"]))
				var fm: float = fuel_run_mult(eng, spec)
				if fm <= 1.0:
					continue
				var add_c: int = int(float(v["run_cost"]) * (fm - 1.0))
				extra_total += add_c
				var r: Dictionary = eng._find_route(String(v["route_id"]))
				if not r.is_empty():
					r["cost"] = int(r["cost"]) + add_c
			if extra_total > 0:
				comp["cash"] = int(comp["cash"]) - extra_total
				comp["monthly_exp"] = int(comp["monthly_exp"]) + extra_total


static func _settle_contracts_month(eng: TycoonEngine, tr: Dictionary) -> void:
	var active: Array = tr.get("contracts", [])
	if active.is_empty():
		return
	var comp: Dictionary = eng.get_player()
	var kept: Array = []
	for c: Dictionary in active:
		c["months_in_year"] = int(c.get("months_in_year", 0)) + 1
		if int(c["months_in_year"]) < 12:
			kept.append(c)
			continue
		# 1년 정산: 목표 달성 시 덧돈·평판, 미달 시 위약금·평판 하락
		c["months_in_year"] = 0
		var delivered: int = int(c.get("year_delivered", 0))
		var target: int = int(c["annual_tons"])
		if delivered >= target:
			var bonus: int = int(c["annual_bonus"])
			comp["cash"] = int(comp["cash"]) + bonus
			comp["side_income"] = int(comp.get("side_income", 0)) + bonus
			tr["reputation"] = mini(100, int(tr.get("reputation", 0)) + CONTRACT_REP_GAIN)
			c["years_met"] = int(c.get("years_met", 0)) + 1
			eng._push_news("NEWS_CONTRACT_YEAR_MET", ["@" + String(c["issuer_name"]), Msg.money(bonus)], "market")
		else:
			var pen: int = int(c["annual_penalty"])
			comp["cash"] = int(comp["cash"]) - pen
			comp["monthly_exp"] = int(comp["monthly_exp"]) + pen
			tr["reputation"] = maxi(-50, int(tr.get("reputation", 0)) - CONTRACT_REP_LOSS)
			eng._push_news("NEWS_CONTRACT_YEAR_MISS", ["@" + String(c["issuer_name"]), Msg.money(pen)], "alert")
		c["year_delivered"] = 0
		c["years_done"] = int(c.get("years_done", 0)) + 1
		if int(c["years_done"]) >= int(c["years_total"]):
			if int(c["years_met"]) >= int(c["years_total"]):
				var fin: int = int(c["completion_bonus"])
				comp["cash"] = int(comp["cash"]) + fin
				comp["side_income"] = int(comp.get("side_income", 0)) + fin
				tr["reputation"] = mini(100, int(tr.get("reputation", 0)) + CONTRACT_REP_COMPLETE)
				eng._push_news("NEWS_CONTRACT_COMPLETE", ["@" + String(c["issuer_name"]), Msg.money(fin)], "market")
				eng.sfx_requested.emit("fanfare")
		else:
			kept.append(c)
	tr["contracts"] = kept


# ===== 적재·하역 훅 (OpsSystem._load, OpsSystem._settle_fare) =====
# 대형 선박이 항구 야적장(trade_yard)의 대륙 수출 물량을, 항공기가 허브 환승 풀(hub_pool)을 싣는다.
static func load_extra(eng: TycoonEngine, v: Dictionary, route: Dictionary, st: Dictionary, stop_no: int, room: int) -> int:
	if room <= 0 or not LinePlanner.is_big(eng):
		return 0
	var mode: String = String(v.get("mode", ""))
	if mode != "sea" and mode != "air":
		return 0
	var pool_key: String = "trade_yard" if mode == "sea" else "hub_pool"
	var pool: Dictionary = st.get(pool_key, {})
	if pool.is_empty():
		return 0
	var ids: Array = route["station_ids"]
	var ahead: Array = []
	var k: int = stop_no + int(v["direction"])
	var from_cont: String = Continents.continent_of(eng.state, Vector2i(int(st["x"]), int(st["y"])))
	while k >= 0 and k < ids.size():
		var other: Dictionary = eng._find_station(ids[k])
		if not other.is_empty() and other["id"] != st["id"]:
			var to_cont: String = Continents.continent_of(eng.state, Vector2i(int(other["x"]), int(other["y"])))
			# 항구 수출 물량은 다른 대륙 항구로 보낼 때만 싣는다
			if mode == "air" or (from_cont != "" and to_cont != "" and from_cont != to_cont):
				ahead.append(other)
		k += int(v["direction"])
	if ahead.is_empty():
		return 0
	var spec: Dictionary = GameData.get_vehicle_spec(String(v["spec_id"]))
	var cands: Array = []
	for cargo_id: String in pool:
		var avail: int = int(pool[cargo_id])
		if avail < 1 or not GameData.can_carry(spec, cargo_id):
			continue
		var best_dest: Dictionary = {}
		var best_score: float = -1.0
		for dest: Dictionary in ahead:
			var dc: String = Continents.continent_of(eng.state, Vector2i(int(dest["x"]), int(dest["y"])))
			var sc: float = spread_mult(eng, from_cont, dc, cargo_id) * float(GameData.CARGOS[cargo_id]["price"])
			if sc > best_score:
				best_score = sc
				best_dest = dest
		if not best_dest.is_empty():
			cands.append({"cargo": cargo_id, "avail": avail, "dest": best_dest, "score": best_score})
	cands.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["score"]) > float(b["score"]))
	var taken_total: int = 0
	for item: Dictionary in cands:
		if room <= 0:
			break
		var cargo_id: String = String(item["cargo"])
		var take: int = mini(room, int(item["avail"]))
		if take <= 0:
			continue
		var dest: Dictionary = item["dest"]
		var fresh: Dictionary = OpsSystem._make_load(eng, st, dest, cargo_id, take)
		var same: Array = (v["loads"] as Array).filter(func(b: Dictionary) -> bool: return b["cargo"] == cargo_id and b["from"] == fresh["from"] and b["to"] == fresh["to"])
		if same.is_empty():
			v["loads"].append(fresh)
		else:
			same[0]["qty"] = int(same[0]["qty"]) + take
		pool[cargo_id] = maxf(0.0, float(pool[cargo_id]) - float(take))
		st["taken"] = float(st.get("taken", 0.0)) + float(take)
		room -= take
		taken_total += take
	return taken_total


# 화물 하역 시 대륙 간 시세 격차·해운/항공 요율을 반영하고 시세 변동·유가 완화·장기 계약을 기록한다.
static func adjust_delivery_fare(eng: TycoonEngine, comp: Dictionary, b: Dictionary, st: Dictionary, v: Dictionary, amount: float) -> float:
	var cargo_id: String = String(b["cargo"])
	var qty: int = int(b["qty"])
	_record_contract_delivery(eng, comp, st, cargo_id, qty)
	if not Continents.is_expanded(eng.state) or v.is_empty():
		return amount
	var from_st: Dictionary = eng._find_station(String(b.get("from", "")))
	if from_st.is_empty():
		return amount
	var from_cont: String = Continents.continent_of(eng.state, Vector2i(int(from_st["x"]), int(from_st["y"])))
	var to_cont: String = Continents.continent_of(eng.state, Vector2i(int(st["x"]), int(st["y"])))
	if from_cont == "" or to_cont == "" or from_cont == to_cont:
		return amount
	var mode: String = String(v.get("mode", ""))
	var sm: float = spread_mult(eng, from_cont, to_cont, cargo_id)
	var mult: float = Fare.mode_trade_mult(mode, cargo_id, true, sm, int(v.get("capacity", 0)))
	_record_trade_flow(eng, from_cont, to_cont, cargo_id, qty)
	# 원유·정제유를 대륙 간 실어 나르면 유가 급등이 서서히 풀린다
	if cargo_id == "crude_oil" or cargo_id == "fuel":
		var tr: Dictionary = ensure(eng)
		tr["fuel_index"] = snappedf(maxf(0.90, float(tr.get("fuel_index", 1.0)) - float(qty) * FUEL_RELIEF_PER_TON), 0.01)
	return amount * mult


# ===== LinePlanner 연동: 대륙 간 해운·항공 예상 물량과 노선 요약 =====
static func continental_flows(eng: TycoonEngine, mode: String, pos_a: Vector2i, pos_b: Vector2i, port_lv_a: int = 1, port_lv_b: int = 1, st_a: Dictionary = {}, st_b: Dictionary = {}) -> Array:
	if not Continents.is_expanded(eng.state) or (mode != "sea" and mode != "air"):
		return []
	var ca: String = Continents.continent_of(eng.state, pos_a)
	var cb: String = Continents.continent_of(eng.state, pos_b)
	if ca == "" or cb == "" or ca == cb:
		return []
	var sup_all: Dictionary = _continent_daily_supply(eng)
	var era: int = int(eng.state["era"])
	var out: Array = []
	for dir: int in range(2):
		var fc: String = ca if dir == 0 else cb
		var tc: String = cb if dir == 0 else ca
		var lv: int = port_lv_a if dir == 0 else port_lv_b
		var src_st: Dictionary = st_a if dir == 0 else st_b
		var sup: Dictionary = sup_all.get(fc, {})
		for cargo_id: String in sup:
			var cdef: Dictionary = GameData.CARGOS.get(cargo_id, {})
			if cdef.is_empty() or int(cdef.get("era", 1)) > era:
				continue
			if mode == "sea":
				var per_day: float = float(sup[cargo_id]) * 0.24 * PORT_EXPORT_MULT[clampi(lv, 1, PORT_MAX_LEVEL)]
				if per_day >= 0.5:
					out.append({"cargo": cargo_id, "per_day": per_day, "dir": dir})
			else:
				if cargo_id == "passengers" or cargo_id == "mail":
					var hm: float = hub_transfer_mult(eng, src_st)
					var base_p: float = _continent_pax_base(eng, src_st if not src_st.is_empty() else {"x": (pos_a if dir == 0 else pos_b).x, "y": (pos_a if dir == 0 else pos_b).y})
					var per_day: float = base_p * (0.55 if cargo_id == "passengers" else 0.20) * hm
					out.append({"cargo": cargo_id, "per_day": per_day, "dir": dir})
				elif GameData.AIR_HIGH_CARGO.has(cargo_id):
					var per_day: float = float(sup[cargo_id]) * 0.22
					if per_day >= 0.3:
						out.append({"cargo": cargo_id, "per_day": per_day, "dir": dir})
	return out


# 노선 창에 붙일 요약 정보(항구 단계, 줄서기, 태풍, 유가, 허브 공항)
static func route_summary(eng: TycoonEngine, route: Dictionary) -> Dictionary:
	var mode: String = String(route.get("mode", ""))
	var info: Dictionary = {
		"intercontinental": false, "min_port_level": 1, "upgradable_port": "",
		"congested_port": "", "typhoon": false, "fuel_surge": false, "hub_bonus_pct": 0
	}
	var conts: Dictionary = {}
	var min_lv: int = PORT_MAX_LEVEL
	for sid: String in route.get("station_ids", []):
		var st: Dictionary = eng._find_station(sid)
		if st.is_empty():
			continue
		var cid: String = Continents.continent_of(eng.state, Vector2i(int(st["x"]), int(st["y"])))
		if cid != "":
			conts[cid] = true
		if mode == "sea" and String(st["kind"]) == "port":
			var lv: int = port_level(st)
			min_lv = mini(min_lv, lv)
			if lv < PORT_MAX_LEVEL and info["upgradable_port"] == "" and String(st["owner_id"]) == "player":
				info["upgradable_port"] = sid
			var q: Dictionary = port_queue_info(eng, st)
			if bool(q["congested"]) and info["congested_port"] == "":
				info["congested_port"] = sid
				if lv < PORT_MAX_LEVEL and String(st["owner_id"]) == "player":
					info["upgradable_port"] = sid
		elif mode == "air" and String(st["kind"]) == "airport":
			var pct: int = roundi((hub_transfer_mult(eng, st) - 1.0) * 100.0)
			info["hub_bonus_pct"] = maxi(int(info["hub_bonus_pct"]), pct)
	info["intercontinental"] = conts.size() >= 2
	info["min_port_level"] = min_lv if mode == "sea" else 1
	info["typhoon"] = (mode == "sea" or mode == "air") and route_hits_typhoon(eng, route)
	info["fuel_surge"] = (mode == "sea" or mode == "air") and fuel_index(eng) >= FUEL_SURGE_THRESH
	return info
