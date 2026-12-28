class_name LinePlanner
extends RefCounted

# 두 곳을 고르면 역 자리, 선로, 차량 수, 비용과 예상 수익까지 한 번에 견적을 낸다.
# 화면의 노선 만들기와 AI 회사가 같은 견적을 쓴다.

const RATING_GUESS: float = 0.66
const MAX_AUTO_VEHICLES: int = 4


# opts: mode, from, to, via(타일 목록), double, spec_id, count(0이면 자동)
static func quote(eng: TycoonEngine, cid: String, opts: Dictionary) -> Dictionary:
	var mode: String = opts["mode"]
	var spec: Dictionary = _pick_spec(eng, mode, String(opts.get("spec_id", "")))
	if spec.is_empty():
		return _invalid("ERR_NO_VEHICLE")
	var kind: String = RouteSystem.STATION_KIND[mode]
	var a: Dictionary = resolve_target(eng, cid, kind, opts["from"])
	var b: Dictionary = resolve_target(eng, cid, kind, opts["to"])
	if a["pos"] == b["pos"]:
		return _invalid("ERR_SAME_PLACE")
	var via: Array = opts.get("via", [])
	var is_double: bool = bool(opts.get("double", false)) and mode == "rail"
	var best: Dictionary = {}
	var fail: Dictionary = _invalid("ERR_NO_SITE")
	for sa: Dictionary in _sites(eng, cid, kind, a, b["pos"]):
		for sb: Dictionary in _sites(eng, cid, kind, b, a["pos"]):
			if sa["pos"] == sb["pos"]:
				continue
			var way: Dictionary = _connect(eng, cid, mode, sa["pos"], sb["pos"], via, is_double)
			if not way["valid"]:
				fail = way
				continue
			var total: int = int(way["cost"]) + int(sa["cost"]) + int(sb["cost"])
			if best.is_empty() or total < int(best["infra_cost"]):
				best = {"site_a": sa, "site_b": sb, "way": way, "infra_cost": total}
	if best.is_empty():
		return fail
	return _finish_quote(eng, cid, mode, spec, a, b, best, is_double, int(opts.get("count", 0)))


static func _finish_quote(eng: TycoonEngine, cid: String, mode: String, spec: Dictionary, a: Dictionary, b: Dictionary, best: Dictionary, is_double: bool, count: int) -> Dictionary:
	var sa: Dictionary = best["site_a"]
	var sb: Dictionary = best["site_b"]
	var way: Dictionary = best["way"]
	var radius: int = 4 if (mode == "air" or mode == "hyperloop") else 3
	var steps: int = maxi(1, int(way["steps"]))
	var flows: Array = _flows(eng, cid, sa["pos"], sb["pos"], radius)
	var upkeep: int = int(way["upkeep"]) + int(float(int(sa["cost"]) + int(sb["cost"])) * Balance.UPKEEP_STATION_RATE)
	# 이미 있는 노선이면 새로 더하는 차량 몫만 센다
	var running: int = 0
	if sa["station_id"] != "" and sb["station_id"] != "":
		var rid: String = _same_route(eng, cid, mode, [sa["station_id"], sb["station_id"]])
		if rid != "":
			running = (eng.state["vehicles"] as Array).filter(func(v: Dictionary) -> bool: return v["route_id"] == rid).size()
	var single: bool = mode == "rail" and not is_double and not _has_double(eng, way["tiles"])
	var picks: Array = [count] if count > 0 else range(1, MAX_AUTO_VEHICLES + 1)
	var chosen: Dictionary = {}
	for n: int in picks:
		var est: Dictionary = estimate(flows, steps, float(way["pace"]), spec, n, sa["pos"], sb["pos"], single, running)
		est["net"] = int(est["rev"]) - int(spec["run"]) * n - upkeep
		est["count"] = n
		# 차량을 더 사는 돈이 18개월 안에 돌아올 때만 늘린다
		if chosen.is_empty() or int(est["net"]) - int(chosen["net"]) > int(spec["cost"]) * (n - int(chosen["count"])) / 18:
			chosen = est
	var vehicles_cost: int = int(spec["cost"]) * int(chosen["count"])
	var total: int = int(best["infra_cost"]) + vehicles_cost
	return {
		"valid": true, "code": "", "args": [], "mode": mode, "spec_id": spec["id"], "double": is_double,
		"site_a": sa, "site_b": sb, "target_a": a, "target_b": b,
		"tiles": way["tiles"], "bridges": way["bridges"], "tunnels": way["tunnels"], "max_grade": way["max_grade"],
		"track_cost": way["cost"], "station_cost": int(sa["cost"]) + int(sb["cost"]), "vehicle_cost": vehicles_cost,
		"total_cost": total, "count": chosen["count"], "rev": chosen["rev"],
		"run": int(spec["run"]) * int(chosen["count"]), "upkeep": upkeep, "net": chosen["net"],
		"cargo": chosen["cargo"], "days": chosen["days"],
		"payback": (float(total) / float(chosen["net"])) if int(chosen["net"]) > 0 else -1.0
	}


static func _invalid(code: String, args: Array = []) -> Dictionary:
	return {"valid": false, "code": code, "args": args, "tiles": [], "bridges": [], "tunnels": []}


static func _pick_spec(eng: TycoonEngine, mode: String, wanted: String) -> Dictionary:
	var options: Array = GameData.get_available_vehicles(mode, int(eng.state["era"]))
	for s: Dictionary in options:
		if s["id"] == wanted:
			return s
	return {} if options.is_empty() else options[options.size() - 1]


# 손가락으로 대충 눌러도 가까운 도시·공장·우리 역을 목표로 잡는다.
static func resolve_target(eng: TycoonEngine, cid: String, kind: String, tile: Vector2i) -> Dictionary:
	var best: Dictionary = {"kind": "tile", "pos": tile, "name": ""}
	var best_d: float = 2.3
	for st: Dictionary in eng.state["stations"]:
		var d: float = Vector2(st["x"], st["y"]).distance_to(Vector2(tile)) + 0.05
		if st["owner_id"] == cid and st["kind"] == kind and d < best_d:
			best_d = d
			best = {"kind": "station", "pos": Vector2i(st["x"], st["y"]), "name": Names.station(st), "id": st["id"]}
	for town: Dictionary in eng.state["towns"]:
		var d: float = Vector2(town["x"], town["y"]).distance_to(Vector2(tile))
		if d < best_d:
			best_d = d
			best = {"kind": "town", "pos": Vector2i(town["x"], town["y"]), "name": Names.t(town["name"]), "id": town["id"]}
	for ind: Dictionary in eng.state["industries"]:
		var d: float = Vector2(ind["x"], ind["y"]).distance_to(Vector2(tile))
		if d < best_d:
			best_d = d
			best = {"kind": "industry", "pos": Vector2i(ind["x"], ind["y"]), "name": Names.industry(ind), "id": ind["id"]}
	return best


# 역 후보. 쓸 수 있는 우리 역이 이미 있으면 그것을 쓰고, 없으면 상대 쪽에 가까운 빈칸 셋을 본다.
static func _sites(eng: TycoonEngine, cid: String, kind: String, target: Dictionary, toward: Vector2i) -> Array:
	var center: Vector2i = target["pos"]
	var cost: int = int(GameData.COSTS["stations"][kind])
	if target["kind"] == "station":
		return [{"pos": center, "cost": 0, "station_id": target["id"]}]
	var reach: float = 4.6 if (kind == "airport" or kind == "hyperloop") else 3.6
	for st: Dictionary in eng.state["stations"]:
		if st["owner_id"] == cid and st["kind"] == kind and Vector2(st["x"], st["y"]).distance_to(Vector2(center)) <= reach:
			return [{"pos": Vector2i(st["x"], st["y"]), "cost": 0, "station_id": st["id"]}]
	if target["kind"] == "tile":
		if BuildSystem.station_error(eng, cid, kind, center) == "":
			return [{"pos": center, "cost": cost, "station_id": ""}]
		return []
	var span: int = 3 if kind == "port" else 2
	var spots: Array = []
	for dy: int in range(-span, span + 1):
		for dx: int in range(-span, span + 1):
			var p := center + Vector2i(dx, dy)
			if p.x < 1 or p.y < 1 or p.x >= int(eng.state["width"]) - 1 or p.y >= int(eng.state["height"]) - 1:
				continue
			if BuildSystem.station_error(eng, cid, kind, p) != "":
				continue
			var near: float = Vector2(dx, dy).length()
			spots.append([Vector2(p).distance_to(Vector2(toward)) + near * 1.6, p])
	spots.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0] if x[0] != y[0] else x[1] < y[1])
	return spots.slice(0, 3).map(func(s: Array) -> Dictionary: return {"pos": s[1], "cost": cost, "station_id": ""})


static func _connect(eng: TycoonEngine, cid: String, mode: String, a: Vector2i, b: Vector2i, via: Array, is_double: bool) -> Dictionary:
	if mode == "air" or mode == "sea":
		var lane: Array[Vector2] = SmartPathfinder.find_operational_path(eng.state, mode, a, b, cid)
		if lane.size() < 2:
			return _invalid("ERR_NO_CORRIDOR")
		var spots: Array = []
		for p: Vector2 in lane:
			spots.append(Vector2i(p.round()))
		return {"valid": true, "tiles": spots, "bridges": [], "tunnels": [], "max_grade": 0, "cost": 0, "steps": lane.size() - 1, "pace": 1.0, "upkeep": 0}
	var way: Dictionary = BuildSystem.quote_path(eng, cid, mode, [a] + via + [b], "balanced", is_double)
	if not way["valid"]:
		return way
	var pace_sum: float = 0.0
	var upkeep: int = 0
	var tiles: Array = way["tiles"]
	for i: int in range(tiles.size()):
		var t: Dictionary = eng.tile_at(tiles[i])
		if i > 0:
			var before: Dictionary = eng.tile_at(tiles[i - 1])
			var level: bool = t["terrain"] in ["water", "mountain"] or before["terrain"] in ["water", "mountain"]
			var rise: int = 0 if level else absi(int(t["elevation"]) - int(before["elevation"]))
			pace_sum += 1.0 + Balance.GRADE_PENALTY * float(rise)
		upkeep += Balance.UPKEEP_ROAD if mode == "road" else (Balance.UPKEEP_HYPERLOOP if mode == "hyperloop" else (Balance.UPKEEP_DOUBLE if is_double else Balance.UPKEEP_RAIL))
		if mode != "road":
			upkeep += (Balance.UPKEEP_BRIDGE if t["terrain"] == "water" else 0) + (Balance.UPKEEP_TUNNEL if t["terrain"] == "mountain" else 0)
	way["cost"] = way["total_cost"]
	way["steps"] = tiles.size() - 1
	way["pace"] = float(tiles.size() - 1) / maxf(1.0, pace_sum)
	way["upkeep"] = upkeep
	return way


static func _has_double(eng: TycoonEngine, tiles: Array) -> bool:
	var n: int = 0
	for p: Vector2i in tiles:
		n += 1 if int(eng.tile_at(p)["rail_level"]) >= 2 else 0
	return n * 2 > tiles.size()


# ===== 예상 수익 =====
# 두 자리 사이에 오갈 수 있는 화물: [{cargo, per_day, dir(0: a→b, 1: b→a)}]
static func _flows(eng: TycoonEngine, cid: String, a: Vector2i, b: Vector2i, radius: int) -> Array:
	var out: Array = []
	for dir: int in range(2):
		var from: Vector2i = a if dir == 0 else b
		var to: Vector2i = b if dir == 0 else a
		var takes: Dictionary = _accepts_at(eng, to, radius)
		var gives: Dictionary = _supplies_at(eng, cid, from, radius)
		for cargo_id: String in gives:
			if takes.has(cargo_id):
				out.append({"cargo": cargo_id, "per_day": gives[cargo_id], "dir": dir})
	out.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		var px: int = GameData.CARGOS[x["cargo"]]["price"]
		var py: int = GameData.CARGOS[y["cargo"]]["price"]
		return px > py if px != py else String(x["cargo"]) < String(y["cargo"]))
	return out


static func _in_reach(x: Dictionary, p: Vector2i, radius: int) -> bool:
	return Vector2(x["x"], x["y"]).distance_to(Vector2(p)) <= float(radius) + 0.6


static func _accepts_at(eng: TycoonEngine, p: Vector2i, radius: int) -> Dictionary:
	var out: Dictionary = {}
	for town: Dictionary in eng.state["towns"]:
		if _in_reach(town, p, radius):
			for c: String in GameData.TOWN_ACCEPTED:
				if int(GameData.CARGOS[c]["era"]) <= int(eng.state["era"]):
					out[c] = true
	for ind: Dictionary in eng.state["industries"]:
		if _in_reach(ind, p, radius):
			for c: String in ind["accepts"]:
				out[c] = true
	return out


static func _supplies_at(eng: TycoonEngine, cid: String, p: Vector2i, radius: int) -> Dictionary:
	var out: Dictionary = {}
	# 이미 우리 노선이 서는 역이면 남는 화물만 센다
	var spare: float = 1.0
	var here: Dictionary = eng._find_station(eng.tile_at(p)["station_id"])
	if not here.is_empty() and here["owner_id"] == cid:
		spare = maxf(0.08, SupplySystem.spare_ratio(here))
	for town: Dictionary in eng.state["towns"]:
		if _in_reach(town, p, radius):
			var pax: float = SupplySystem.daily_passengers(town) * _share(eng, town, p) * spare
			out["passengers"] = float(out.get("passengers", 0.0)) + pax
			out["mail"] = float(out.get("mail", 0.0)) + pax * Balance.TOWN_MAIL_RATIO
	for ind: Dictionary in eng.state["industries"]:
		if _in_reach(ind, p, radius):
			for c: String in ind["produces"]:
				out[c] = float(out.get(c, 0.0)) + SupplySystem.daily_output(ind) * _share(eng, ind, p) * spare
	return out


# 다른 역과 나눠 갖는 몫
static func _share(eng: TycoonEngine, source: Dictionary, p: Vector2i) -> float:
	var others: float = 0.0
	for st: Dictionary in eng.state["stations"]:
		if Vector2i(st["x"], st["y"]) != p and int(st.get("last_visit", -1)) >= 0 and _in_reach(source, Vector2i(st["x"], st["y"]), int(st["radius"])):
			others += float(st["rating"]) / 100.0
	return RATING_GUESS * RATING_GUESS / (RATING_GUESS + others)


static func estimate(flows: Array, steps: int, pace: float, spec: Dictionary, count: int, a: Vector2i, b: Vector2i, single: bool = false, running: int = 0) -> Dictionary:
	var dist: float = Vector2(a).distance_to(Vector2(b))
	var travel: float = float(steps) / maxf(0.1, float(spec["speed"]) * pace) + 1.6
	if single:
		travel *= 1.0 + Balance.SINGLE_TRACK_DELAY * float(count + running - 1)
	var trips: float = 30.0 / (2.0 * (travel + 1.2)) * float(count)
	var room: Array = [trips * float(spec["cap"]), trips * float(spec["cap"])]
	var rev: float = 0.0
	var cargo: Dictionary = {}
	for f: Dictionary in flows:
		var moved: float = minf(room[f["dir"]], float(f["per_day"]) * 30.0)
		if moved < 1.0:
			continue
		room[f["dir"]] -= moved
		rev += Fare.quote(f["cargo"], 1, dist, travel) * moved
		cargo[f["cargo"]] = int(cargo.get(f["cargo"], 0)) + int(moved)
	return {"rev": int(rev * 0.92), "cargo": cargo, "days": travel}


# ===== 건설 =====
static func cmd_build_line(eng: TycoonEngine, comp: Dictionary, cmd: Dictionary) -> Dictionary:
	var q: Dictionary = quote(eng, comp["id"], cmd)
	if not q["valid"]:
		return Msg.fail(q["code"], q["args"])
	if int(comp["cash"]) < int(q["total_cost"]):
		return Msg.fail("ERR_NEED_CASH", [Msg.money(q["total_cost"])])
	var record: Dictionary = {"tick": int(eng.state["tick"]), "cost": 0, "tiles": [], "stations": [], "route_id": ""}
	var kind: String = RouteSystem.STATION_KIND[q["mode"]]
	var ids: Array = []
	for key: String in ["site_a", "site_b"]:
		var site: Dictionary = q[key]
		if site["station_id"] == "":
			ids.append(BuildSystem.place_station(eng, comp, kind, site["pos"], record)["id"])
		else:
			ids.append(site["station_id"])
	if q["mode"] != "air" and q["mode"] != "sea":
		var laid: Dictionary = BuildSystem.lay_tiles(eng, comp, q["mode"], q["tiles"], q["double"], int(q["track_cost"]))
		record["tiles"] = laid["tiles"]
		record["cost"] += int(q["track_cost"])
	eng.structures_changed.emit()
	eng.notify_infra_changed(comp["id"])

	var route_id: String = _same_route(eng, comp["id"], q["mode"], ids)
	if route_id == "":
		var made: Dictionary = RouteSystem.cmd_create_route(eng, comp, {"mode": q["mode"], "station_ids": ids})
		if not made["ok"]:
			return made
		route_id = made["route_id"]
		record["route_id"] = route_id
	for _i: int in range(int(q["count"])):
		OpsSystem.cmd_buy_vehicle(eng, comp, route_id, q["spec_id"])
	_spread_out(eng, route_id)
	if comp["is_human"]:
		BuildSystem.push_undo(eng, record)
		eng.sfx_requested.emit("fanfare")
	return Msg.ok("MSG_LINE_BUILT", [Msg.money(q["total_cost"])], {"route_id": route_id, "cost": q["total_cost"], "station_ids": ids})


static func _same_route(eng: TycoonEngine, cid: String, mode: String, ids: Array) -> String:
	var back: Array = ids.duplicate()
	back.reverse()
	for r: Dictionary in eng.state["routes"]:
		if r["owner_id"] == cid and r["mode"] == mode and (r["station_ids"] == ids or r["station_ids"] == back):
			return r["id"]
	return ""


# 함께 산 차량이 줄줄이 붙어 다니지 않게 양 끝에 나눠 놓고 출발 시간을 벌린다.
static func _spread_out(eng: TycoonEngine, route_id: String) -> void:
	var route: Dictionary = eng._find_route(route_id)
	var fresh: Array = (eng.state["vehicles"] as Array).filter(func(v: Dictionary) -> bool:
		return v["route_id"] == route_id and int(v["born"]) == int(eng.state["tick"]))
	var last: int = (route["path"] as Array).size() - 1
	for i: int in range(fresh.size()):
		OpsSystem.place_at_stop(fresh[i], route, 0 if i % 2 == 0 else last)
		fresh[i]["timer"] = Balance.LOAD_TICKS + (i / 2) * 35
