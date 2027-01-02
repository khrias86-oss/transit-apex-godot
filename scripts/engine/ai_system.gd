class_name AiSystem
extends RefCounted

# AI 경쟁사. 플레이어와 같은 명령만 쓴다. 난이도는 얼마나 자주, 얼마나 잘 고르느냐로 갈린다.
#  every: 판단 간격(틱), pool: 상위 몇 개 후보에서 고르나, payback: 허용 회수 기간(개월), lines: 최대 노선, lend: 대출로 투자하는지
const LEVELS: Dictionary = {
	"passive": {"every": 260, "pool": 10, "payback": 60.0, "lines": 4, "lend": false},
	"balanced": {"every": 170, "pool": 5, "payback": 40.0, "lines": 7, "lend": false},
	"aggressive": {"every": 110, "pool": 3, "payback": 34.0, "lines": 18, "lend": true},
	"cutthroat": {"every": 70, "pool": 1, "payback": 30.0, "lines": 28, "lend": true}
}


static func run(eng: TycoonEngine) -> void:
	var i: int = 0
	for comp: Dictionary in eng.state["companies"]:
		i += 1
		if comp["is_human"] or not comp["active"]:
			continue
		var level: Dictionary = LEVELS.get(comp["difficulty"], LEVELS["balanced"])
		if (int(eng.state["tick"]) + i * 17) % int(level["every"]) == 0:
			_think(eng, comp, level)


static func _think(eng: TycoonEngine, comp: Dictionary, level: Dictionary) -> void:
	_repair(eng, comp)
	_manage_lines(eng, comp)
	if not comp["is_public"] and eng.get_valuation(comp) >= Balance.IPO_MIN_WORTH * 5 / 4:
		eng.dispatch({"type": "LAUNCH_IPO", "float_pct": 35}, comp["id"])
	if comp["persona"] == "apex_financier" and int(comp["cash"]) > 450000 and eng.rng.randf() < 0.35:
		_invest(eng, comp)
		return
	var mine: int = (eng.state["routes"] as Array).filter(func(r: Dictionary) -> bool: return r["owner_id"] == comp["id"]).size()
	_renew(eng, comp)
	# 큰 회사는 노선을 더 거느린다. 돈만 쌓아 두고 멈춰 서지 않는다
	if mine < int(level["lines"]) + clampi(int(comp["cash"]) / 6000000, 0, 10):
		_open_line(eng, comp, level)


# 새 시대의 차가 나오면 옛 차를 한 대씩 바꾼다. 2020년에 증기 기관차가 다니지 않게 한다
static func _renew(eng: TycoonEngine, comp: Dictionary) -> void:
	var era: int = int(eng.state["era"])
	for v: Dictionary in eng.state["vehicles"]:
		if v["owner_id"] != comp["id"]:
			continue
		var old: Dictionary = GameData.get_vehicle_spec(v["spec_id"])
		if int(old["era"]) >= era:
			continue
		var best: Dictionary = {}
		for spec: Dictionary in GameData.get_available_vehicles(v["mode"], era, Lands.world(eng)):
			if int(spec["era"]) > int(best.get("era", old["era"])) and spec["carries"] == old["carries"] and (v["loads"] as Array).all(func(b: Dictionary) -> bool: return GameData.can_carry(spec, b["cargo"])):
				best = spec
		if best.is_empty() or int(comp["cash"]) < int(best["cost"]) * 4:
			continue
		var rid: String = v["route_id"]
		var cars: int = int(v.get("cars", 0))
		eng.dispatch({"type": "SELL_VEHICLE", "vehicle_id": v["id"]}, comp["id"])
		eng.dispatch({"type": "BUY_VEHICLE", "route_id": rid, "spec_id": best["id"], "cars": cars}, comp["id"])
		return


static func _repair(eng: TycoonEngine, comp: Dictionary) -> void:
	for t: Dictionary in eng.state["tiles"]:
		if bool(t["damaged"]) and t["rail_owner"] == comp["id"]:
			eng.dispatch({"type": "REPAIR_TRACK", "x": t["x"], "y": t["y"]}, comp["id"])


# 손님이 밀리면 차량을 늘리고, 여섯 달 넘게 적자면 노선을 닫는다.
static func _manage_lines(eng: TycoonEngine, comp: Dictionary) -> void:
	for r: Dictionary in (eng.state["routes"] as Array).duplicate():
		if r["owner_id"] != comp["id"]:
			continue
		var fleet: Array = (eng.state["vehicles"] as Array).filter(func(v: Dictionary) -> bool: return v["route_id"] == r["id"])
		if fleet.is_empty():
			eng.dispatch({"type": "DELETE_ROUTE", "route_id": r["id"]}, comp["id"])
			continue
		if int(r.get("bad_months", 0)) >= 6 and int(eng.state["tick"]) - int(fleet[0]["born"]) > 3600:
			eng.dispatch({"type": "DELETE_ROUTE", "route_id": r["id"]}, comp["id"])
			continue
		var spec: Dictionary = GameData.get_vehicle_spec(fleet[0]["spec_id"])
		# 승강장이 모자라 줄을 서면 큰 역부터 늘린다
		if int(r.get("last_plat_waits", 0)) > 60 and int(comp["cash"]) > int(GameData.COSTS["platform"]) * 6:
			for sid: String in r["station_ids"]:
				if Traffic.trains_at(eng, sid) >= Traffic.platform_count(eng._find_station(sid)):
					eng.dispatch({"type": "ADD_PLATFORM", "station_id": sid}, comp["id"])
					break
		var piled: float = 0.0
		for sid: String in r["station_ids"]:
			for c: String in eng._find_station(sid)["waiting"]:
				piled = maxf(piled, float(eng._find_station(sid)["waiting"][c]))
		if int(r["last_waits"]) > fleet.size() * 90 and r["mode"] == "rail":
			var twin: Dictionary = BuildSystem.quote_double(eng, r)
			if not (twin["tiles"] as Array).is_empty() and int(comp["cash"]) > int(twin["cost"]) * 2:
				eng.dispatch({"type": "DOUBLE_LINE", "route_id": r["id"]}, comp["id"])
				return
		if piled > float(spec["cap"]) * 1.6 and fleet.size() < 5 and int(r["last_waits"]) < fleet.size() * 45 and int(comp["cash"]) > int(spec["cost"]) * 2 and int(r["last_rev"]) > int(r["last_cost"]) * 2:
			eng.dispatch({"type": "BUY_VEHICLE", "route_id": r["id"], "spec_id": spec["id"]}, comp["id"])


static func _invest(eng: TycoonEngine, comp: Dictionary) -> void:
	var best: Dictionary = {}
	for ind: Dictionary in eng.state["industries"]:
		var sold: int = 0
		for k: String in ind["owner_shares"]:
			sold += int(ind["owner_shares"][k])
		if sold < 100 and int(ind["quarterly_profit"]) > 0 and (best.is_empty() or float(ind["quarterly_profit"]) / float(ind["valuation"]) > float(best["quarterly_profit"]) / float(best["valuation"])):
			best = ind
	if not best.is_empty():
		eng.dispatch({"type": "INVEST_INDUSTRY", "industry_id": best["id"], "step": 25}, comp["id"])


static func _open_line(eng: TycoonEngine, comp: Dictionary, level: Dictionary) -> void:
	var budget: int = int(comp["cash"]) - 60000
	if level["lend"]:
		budget += maxi(0, FinanceSystem.loan_limit(eng, comp) - int(comp["loan"]))
	if budget < 150000:
		return
	var mode: String = RivalSystem.pick_mode(eng, comp, budget)
	var contest: Dictionary = PressureSystem.pick_contest(eng, comp, mode)
	var pick: Dictionary = {}
	if not contest.is_empty():
		mode = String(contest["mode"])
		pick = {"a": contest["a"], "b": contest["b"]}
	else:
		var ranked: Array = rank_pairs(eng, comp["id"], mode)
		if ranked.is_empty():
			return
		pick = ranked[eng.rng.randi_range(0, mini(int(level["pool"]), ranked.size()) - 1)]
	var opts: Dictionary = {"mode": mode, "from": pick["a"], "to": pick["b"]}
	var q: Dictionary = LinePlanner.quote(eng, comp["id"], opts)
	if not q["valid"] or float(q["payback"]) < 0.0 or float(q["payback"]) > float(level["payback"]) or int(q["total_cost"]) > budget:
		return
	if int(comp["cash"]) < int(q["total_cost"]) + 30000:
		eng.dispatch({"type": "TAKE_LOAN", "amount": int(q["total_cost"]) + 30000 - int(comp["cash"])}, comp["id"])
	opts.merge({"type": "BUILD_LINE", "spec_id": q["spec_id"], "count": q["count"]})
	var res: Dictionary = eng.dispatch(opts, comp["id"])
	if res["ok"] and not contest.is_empty():
		PressureSystem.on_contest_built(eng, comp, contest)


# 도시·공장 짝을 대략적인 투자 대비 수익으로 줄 세운다.
static func rank_pairs(eng: TycoonEngine, cid: String, mode: String) -> Array:
	var spots: Array = []
	for town: Dictionary in eng.state["towns"]:
		spots.append(Vector2i(town["x"], town["y"]))
	if mode != "air":
		for ind: Dictionary in eng.state["industries"]:
			spots.append(Vector2i(ind["x"], ind["y"]))
	var specs: Array = GameData.get_available_vehicles(mode, int(eng.state["era"]), Lands.world(eng))
	if specs.is_empty():
		return []
	var ends: Array = []
	for r: Dictionary in eng.state["routes"]:
		if r["owner_id"] == cid:
			var sa: Dictionary = eng._find_station(r["station_ids"][0])
			var sb: Dictionary = eng._find_station(r["station_ids"][-1])
			ends.append([Vector2(sa["x"], sa["y"]), Vector2(sb["x"], sb["y"])])
	var wares: Array = spots.map(func(p: Vector2i) -> Array: return [LinePlanner._accepts_at(eng, cid, [p], 3), LinePlanner._supplies_at(eng, cid, [p], 3)])
	var out: Array = []
	for i: int in range(spots.size()):
		for j: int in range(i + 1, spots.size()):
			var a: Vector2i = spots[i]
			var b: Vector2i = spots[j]
			var dist: float = Vector2(a).distance_to(Vector2(b))
			if dist < 5.0 or dist > ((40.0 if mode == "air" else 20.0) if not LinePlanner.is_big(eng) else (120.0 if mode == "air" else 45.0)):
				continue
			if _already_linked(ends, Vector2(a), Vector2(b)):
				continue
			var flows: Array = LinePlanner.match_flows(wares[i], wares[j])
			if flows.is_empty():
				continue
			var steps: int = roundi(dist * 1.25)
			var top: float = 0.0
			for spec: Dictionary in specs:
				var mine: Array = flows.filter(func(f: Dictionary) -> bool: return GameData.can_carry(spec, f["cargo"]))
				if mine.is_empty():
					continue
				var est: Dictionary = LinePlanner.estimate(mine, steps, 0.85, spec, 1, a, b)
				var cost: float = float(spec["cost"]) + float(GameData.COSTS["stations"][RouteSystem.STATION_KIND[mode]]) * 2.0 + (0.0 if mode in ["air", "sea"] else float(steps) * (4500.0 if mode == "road" else 8500.0))
				top = maxf(top, (float(est["rev"]) - float(spec["run"]) - float(steps) * 70.0) / cost)
			if top > 0.0:
				out.append({"a": a, "b": b, "score": top})
	out.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return x["score"] > y["score"] if x["score"] != y["score"] else x["a"] < y["a"])
	return out


static func _already_linked(ends: Array, a: Vector2, b: Vector2) -> bool:
	for e: Array in ends:
		if (a.distance_to(e[0]) <= 3.0 and b.distance_to(e[1]) <= 3.0) or (a.distance_to(e[1]) <= 3.0 and b.distance_to(e[0]) <= 3.0):
			return true
	return false
