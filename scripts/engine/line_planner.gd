class_name LinePlanner
extends RefCounted

# 두 곳을 고르면 역 자리, 선로, 차량 수, 비용과 예상 수익까지 한 번에 견적을 낸다.
# 화면의 노선 만들기와 AI 회사가 같은 견적을 쓴다.

const RATING_GUESS: float = 0.66
const MAX_AUTO_VEHICLES: int = 4
const PASSING_CAP_MULT: float = 1.6      # 교행선은 단선 대비 약 1.6배 수송량
const DOUBLE_CAP_MULT: float = 2.4       # 복선은 단선 대비 약 2.4배 수송량
const SINGLE_CONGESTION: float = 0.72    # 단선에서 열차가 늘수록 마주 오는 대기 시간 증가율
const PASSING_CONGESTION: float = 0.16   # 교행선에서는 중간 비켜가기로 대기 시간이 크게 줄어든다


# opts: mode, from, to, via(타일 목록), double, spec_id(비우면 가장 이익이 큰 것), count(0이면 자동), cars(0이면 기본 편성),
#       platforms(역마다 승강장 수, 0이면 기본), loops(교행지 수, -1이면 열차 수에 맞춰 알아서),
#       only("pax"면 승객 차량만, "freight"면 화물 차량만),
#       way("balanced" 싸게 돌아서, "direct" 다리와 터널로 곧게)
static func quote(eng: TycoonEngine, cid: String, opts: Dictionary) -> Dictionary:
	var mode: String = opts["mode"]
	if Trials.banned(eng, cid, mode):
		return _invalid("ERR_BANNED")
	var specs: Array = GameData.get_available_vehicles(mode, int(eng.state["era"]), Lands.world(eng))
	var only: String = opts.get("only", "")
	if only != "":
		specs = specs.filter(func(s: Dictionary) -> bool: return s["carries"] == "all" or (s["carries"] == "pax") == (only == "pax"))
	if specs.is_empty():
		return _invalid("ERR_NO_VEHICLE")
	var wanted: Array = specs.filter(func(s: Dictionary) -> bool: return s["id"] == String(opts.get("spec_id", "")))
	if not wanted.is_empty():
		specs = wanted
	elif bool(opts.get("fast", false)) and mode == "rail":
		# 고속선로를 놓을 때는 그 속도를 낼 수 있는 열차부터 고른다
		var quick: Array = specs.filter(func(s: Dictionary) -> bool: return float(s["speed"]) > Balance.RAIL_LIMIT)
		if not quick.is_empty():
			specs = quick
	var kind: String = RouteSystem.STATION_KIND[mode]
	var a: Dictionary = resolve_target(eng, cid, kind, opts["from"])
	var b: Dictionary = resolve_target(eng, cid, kind, opts["to"])
	if a["pos"] == b["pos"]:
		return _invalid("ERR_SAME_PLACE")
	var cars: int = int(opts.get("cars", 0))
	var via: Array = opts.get("via", [])
	# 육상 노선의 두 끝(또는 경유지)이 서로 다른 대륙이면 짓지 않고 해운·항공을 안내한다
	if Continents.is_land_mode(mode):
		var route_pts: Array = [a["pos"]]
		route_pts.append_array(via)
		route_pts.append(b["pos"])
		if Continents.points_cross_continents(eng.state, route_pts):
			return _invalid(Continents.ERR_CROSS_CONTINENT)
	var fast: bool = bool(opts.get("fast", false)) and GameData.FAST_ERA.has(mode) and int(eng.state["era"]) >= int(GameData.FAST_ERA[mode]) and Lands.world(eng) != "space"
	var is_double: bool = (bool(opts.get("double", false)) or fast) and mode == "rail"
	var strategy: String = String(opts.get("way", "balanced"))
	var toward_a: Vector2i = via[0] if not via.is_empty() else b["pos"]
	var toward_b: Vector2i = via[-1] if not via.is_empty() else a["pos"]
	var reach: int = BuildSystem.reach_of(eng, kind)
	# 후보 차량마다 자기 편성 길이에 맞는 역 자리와 선로를 찾아 미리보기(spec_id="")와 실제 건설(spec_id 지정)이 일치하게 한다
	var layouts: Dictionary = {}
	var fail: Dictionary = _invalid("ERR_NO_SITE")
	var pick: Dictionary = {}
	for spec: Dictionary in specs:
		var length: int = int(GameData.consist(spec, cars)["tiles"]) if (mode == "rail" or mode == "hyperloop") and is_big(eng) else 1
		if not layouts.has(length):
			layouts[length] = _find_layout(eng, cid, mode, kind, a, b, toward_a, toward_b, via, is_double, strategy, fast, length, reach)
		var lay: Dictionary = layouts[length]
		if not lay["ok"]:
			fail = lay["fail"]
			continue
		var best: Dictionary = lay["best"]
		# 대형 선박은 양쪽 항구의 수심·크레인 단계가 맞아야 입항할 수 있다(B5)
		if mode == "sea" and is_big(eng):
			var st_a: Dictionary = eng._find_station(String(best["site_a"]["station_id"]))
			var st_b: Dictionary = eng._find_station(String(best["site_b"]["station_id"]))
			var min_lv: int = mini(Trade.port_level(st_a), Trade.port_level(st_b))
			if Trade.ship_port_level(spec) > min_lv:
				fail = _invalid("ERR_PORT_LEVEL", [Trade.ship_port_level(spec)])
				continue
		var all_flows: Array = _merge_trade_flows(eng, mode, best, lay["flows"])
		var usable: Array = all_flows.filter(func(f: Dictionary) -> bool: return GameData.can_carry(spec, f["cargo"]))
		var want_loops: int = int(opts.get("loops", 0))
		var q: Dictionary = _finish_quote(eng, cid, mode, spec, a, b, best, is_double, int(opts.get("count", 0)), cars, usable, want_loops)
		# 5년 동안 남는 돈이 가장 많은 차량을 고른다(역·선로 길이가 달라질 수 있으므로 총건설비를 반영한다)
		_add_extras(eng, cid, q, int(opts.get("platforms", 0)), want_loops)
		if mode == "rail":
			q["tiers"] = _build_tiers(eng, cid, q, best, spec, usable, int(opts.get("platforms", 0)))
		q["worth"] = int(q["net"]) * 60 - int(q["total_cost"])
		if pick.is_empty() or int(q["worth"]) > int(pick["worth"]):
			pick = q
	return fail if pick.is_empty() else pick


# 주어진 역 길이에 맞춰 역 후보와 선로를 고르고 화물 흐름까지 함께 구한다.
static func _find_layout(eng: TycoonEngine, cid: String, mode: String, kind: String, a: Dictionary, b: Dictionary, toward_a: Vector2i, toward_b: Vector2i, via: Array, is_double: bool, strategy: String, fast: bool, length: int, reach: int) -> Dictionary:
	var best: Dictionary = {}
	var fail: Dictionary = _invalid("ERR_NO_SITE")
	for sa: Dictionary in _sites(eng, cid, kind, a, toward_a, length):
		for sb: Dictionary in _sites(eng, cid, kind, b, toward_b, length):
			if sa["pos"] == sb["pos"] or _overlap(sa["cells"], sb["cells"]):
				continue
			if Continents.is_land_mode(mode) and Continents.crosses_continents(eng.state, sa["pos"], sb["pos"]):
				fail = _invalid(Continents.ERR_CROSS_CONTINENT)
				continue
			var way: Dictionary = _connect(eng, cid, mode, sa, sb, via, is_double, strategy, fast)
			if not way["valid"]:
				fail = way
				continue
			# 조금 비싸도 도시를 더 많이 덮는 자리가 낫다
			var total: int = int(way["cost"]) + int(sa["cost"]) + int(sb["cost"])
			var rank: float = float(total) * (1.6 - 0.3 * (float(sa.get("cover", 1.0)) + float(sb.get("cover", 1.0))))
			if mode == "rail" or mode == "hyperloop":
				rank += _awkward(eng, way["tiles"], sa["cells"], sb["cells"])
			if best.is_empty() or rank < float(best["rank"]):
				best = {"site_a": sa, "site_b": sb, "way": way, "infra_cost": total, "rank": rank}
	if best.is_empty():
		return {"ok": false, "fail": fail}
	var flows: Array = _flows(eng, cid, best["site_a"]["cells"], best["site_b"]["cells"], reach)
	return {"ok": true, "best": best, "flows": flows}


# 승강장과 교행지 값을 견적에 더한다
static func _add_extras(eng: TycoonEngine, cid: String, q: Dictionary, platforms: int, loops: int) -> void:
	q["platforms"] = Balance.PLATFORMS_START
	q["loops"] = 0
	q["loop_tiles"] = []
	var extra_plat: int = 0
	if q["mode"] in ["rail", "hyperloop"]:
		var want: int = clampi(platforms if platforms > 0 else Balance.PLATFORMS_START, Balance.PLATFORMS_START, Balance.PLATFORMS_MAX)
		q["platforms"] = want
		for key: String in ["site_a", "site_b"]:
			var sid: String = q[key]["station_id"]
			var have: int = Balance.PLATFORMS_START if sid == "" else Traffic.platform_count(eng._find_station(sid))
			extra_plat += maxi(0, want - have) * int(GameData.COSTS["platform"])
	var extra: int = extra_plat
	if q["mode"] == "rail" and not bool(q["double"]) and loops != 0:
		var track_tiles: Array = _non_station_tiles(q["tiles"], q["site_a"]["cells"], q["site_b"]["cells"])
		var room: int = int(q["train_tiles"])
		var single_n: int = BuildSystem.single_track_count(eng, track_tiles)
		var n: int = loops if loops > 0 else BuildSystem.passing_loop_count(single_n, room)
		var spots: Array = BuildSystem.loop_spots(eng, track_tiles, n, room) if n > 0 else []
		q["loops"] = spots.size()
		for s: Array in spots:
			(q["loop_tiles"] as Array).append_array(s)
		extra += BuildSystem.passing_extra_cost(eng, cid, track_tiles, q["loop_tiles"], spots.size(), room)
	var extra_upkeep: int = int((float(extra_plat) * Balance.UPKEEP_STATION_RATE + float((q["loop_tiles"] as Array).size() * (Balance.UPKEEP_DOUBLE - Balance.UPKEEP_RAIL))) * Perks.mult(eng, cid, "upkeep"))
	q["upkeep"] = int(q["upkeep"]) + extra_upkeep
	q["net"] = int(q["net"]) - extra_upkeep
	q["extra_cost"] = extra
	q["total_cost"] = int(q["total_cost"]) + extra
	q["track_tier"] = "double" if bool(q["double"]) else ("passing" if int(q["loops"]) > 0 else "single")
	q["payback"] = (float(q["total_cost"]) / float(q["net"])) if int(q["net"]) > 0 else -1.0


static func _non_station_tiles(tiles: Array, cells_a: Array, cells_b: Array) -> Array:
	return tiles.filter(func(p: Vector2i) -> bool: return not cells_a.has(p) and not cells_b.has(p))


# 철도 견적에서 단선·교행선·복선 세 가지의 비용과 수송량 비교 표를 한 번에 만든다
static func _build_tiers(eng: TycoonEngine, cid: String, q: Dictionary, best: Dictionary, spec: Dictionary, flows: Array, platforms: int) -> Dictionary:
	var track_tiles: Array = _non_station_tiles(q["tiles"], q["site_a"]["cells"], q["site_b"]["cells"])
	var single_n: int = BuildSystem.single_track_count(eng, track_tiles)
	var room: int = int(q["train_tiles"])
	var perk: float = Perks.mult(eng, cid, "build")
	var double_extra: int = int(round(float(single_n * int(GameData.COSTS["rail_double"])) * perk))
	var single_track_cost: int = int(q["track_cost"])
	if bool(q["fast"]):
		single_track_cost = maxi(0, single_track_cost - int(round(float(single_n * (int(GameData.COSTS["rail_fast"]) - int(GameData.COSTS["rail"]))) * perk)))
	elif bool(q["double"]):
		single_track_cost = maxi(0, single_track_cost - single_n * int(GameData.COSTS["rail_double"]))
	var extra_plat: int = 0
	var want_plat: int = clampi(platforms if platforms > 0 else Balance.PLATFORMS_START, Balance.PLATFORMS_START, Balance.PLATFORMS_MAX)
	for key: String in ["site_a", "site_b"]:
		var sid: String = q[key]["station_id"]
		var have: int = Balance.PLATFORMS_START if sid == "" else Traffic.platform_count(eng._find_station(sid))
		extra_plat += maxi(0, want_plat - have) * int(GameData.COSTS["platform"])
	var base_cost: int = single_track_cost + int(q["station_cost"]) + int(q["vehicle_cost"]) + extra_plat
	var auto_loops: int = BuildSystem.passing_loop_count(single_n, room)
	var spots: Array = BuildSystem.loop_spots(eng, track_tiles, auto_loops, room) if auto_loops > 0 else []
	var loop_tiles: Array = []
	for s: Array in spots:
		loop_tiles.append_array(s)
	var pass_extra: int = BuildSystem.passing_extra_cost(eng, cid, track_tiles, loop_tiles, spots.size(), room)
	# 기준 수송량(월간): 같은 노선·같은 차량 기준으로 단선 1.0x, 교행선 ~1.6x, 복선 ~2.4x 비교
	var unit: Dictionary = GameData.consist(spec, int(q["cars"]))
	var steps: int = maxi(1, int(q["steps"]))
	var pace: float = float((best["way"] as Dictionary).get("pace", 1.0))
	var ref_n: int = maxi(2, int(q["count"]))
	var base_travel: float = float(steps) / maxf(0.1, float(unit["speed"]) * pace) + 1.6
	var single_trips: float = 30.0 / (2.0 * (base_travel * (1.0 + SINGLE_CONGESTION * float(ref_n - 1)) + 1.2)) * float(ref_n)
	var single_cap: int = maxi(1, roundi(single_trips * float(unit["cap"]) * 2.0))
	var pass_cap: int = roundi(float(single_cap) * PASSING_CAP_MULT) if not spots.is_empty() else single_cap
	var double_cap: int = roundi(float(single_cap) * DOUBLE_CAP_MULT)
	# 현재 차량 수 기준 예상 순이익도 각 선택지마다 함께 계산한다
	var sa: Dictionary = best["site_a"]
	var sb: Dictionary = best["site_b"]
	var count: int = int(q["count"])
	var run_cost: int = int(q["run"])
	var base_upkeep: int = int(q["upkeep"])
	if bool(q["double"]):
		base_upkeep -= int(float(single_n * (Balance.UPKEEP_DOUBLE - Balance.UPKEEP_RAIL)) * Perks.mult(eng, cid, "upkeep"))
	elif int(q["loops"]) > 0:
		base_upkeep -= int(float((q["loop_tiles"] as Array).size() * (Balance.UPKEEP_DOUBLE - Balance.UPKEEP_RAIL)) * Perks.mult(eng, cid, "upkeep"))
	var pass_upkeep: int = base_upkeep + int(float(loop_tiles.size() * (Balance.UPKEEP_DOUBLE - Balance.UPKEEP_RAIL)) * Perks.mult(eng, cid, "upkeep"))
	var double_upkeep: int = base_upkeep + int(float(single_n * (Balance.UPKEEP_DOUBLE - Balance.UPKEEP_RAIL)) * Perks.mult(eng, cid, "upkeep"))
	var est_s: Dictionary = estimate(flows, steps, pace, unit, count, sa["pos"], sb["pos"], true, 0, eng, cid, 0)
	var est_p: Dictionary = estimate(flows, steps, pace, unit, count, sa["pos"], sb["pos"], true, 0, eng, cid, maxi(1, spots.size()))
	var est_d: Dictionary = estimate(flows, steps, pace, unit, count, sa["pos"], sb["pos"], false, 0, eng, cid, 0)
	var ratio: float = float(pass_extra) / float(maxi(1, double_extra)) if not spots.is_empty() else 0.0
	return {
		"single": {
			"available": true, "total_cost": base_cost, "upgrade_cost": 0, "upgrade_ratio": 0.0,
			"capacity": single_cap, "cap_ratio": 1.0, "loops": 0,
			"net": int(est_s["rev"]) - run_cost - base_upkeep
		},
		"passing": {
			"available": not spots.is_empty(), "total_cost": base_cost + pass_extra, "upgrade_cost": pass_extra, "upgrade_ratio": ratio,
			"capacity": pass_cap, "cap_ratio": PASSING_CAP_MULT if not spots.is_empty() else 1.0, "loops": spots.size(),
			"net": int(est_p["rev"]) - run_cost - pass_upkeep
		},
		"double": {
			"available": true, "total_cost": base_cost + double_extra, "upgrade_cost": double_extra, "upgrade_ratio": 1.0,
			"capacity": double_cap, "cap_ratio": DOUBLE_CAP_MULT, "loops": 0,
			"net": int(est_d["rev"]) - run_cost - double_upkeep
		}
	}


# 보기 어색한 선로에 매기는 벌점: 시내 찻길을 따라 달리는 칸, 승강장 문 바로 앞에서 꺾는 곳
static func _awkward(eng: TycoonEngine, tiles: Array, a: Array, b: Array) -> float:
	var bad: float = 0.0
	for i: int in range(1, tiles.size() - 1):
		var here: Dictionary = eng.tile_at(tiles[i])
		var turns: bool = Vector2i(tiles[i]) - Vector2i(tiles[i - 1]) != Vector2i(tiles[i + 1]) - Vector2i(tiles[i])
		if int(here["rail_level"]) == 0 and here["road_owner"] == TownSystem.PUBLIC and (turns or eng.tile_at(tiles[i + 1])["road_owner"] == TownSystem.PUBLIC):
			bad += 30000.0
		if turns and (a.has(tiles[i - 1]) or a.has(tiles[i + 1]) or b.has(tiles[i - 1]) or b.has(tiles[i + 1])):
			bad += 25000.0
	return bad


# 큰 지도(실제 게임)인가. 작은 지도는 규칙 시험용이라 역과 공항을 한 칸으로 둔다.
static func is_big(eng: TycoonEngine) -> bool:
	return int(eng.state["width"]) > 60


static func _overlap(a: Array, b: Array) -> bool:
	for p: Vector2i in a:
		if b.has(p):
			return true
	return false


static func _finish_quote(eng: TycoonEngine, cid: String, mode: String, spec: Dictionary, a: Dictionary, b: Dictionary, best: Dictionary, is_double: bool, count: int, cars: int, flows: Array, want_loops: int = 0) -> Dictionary:
	var sa: Dictionary = best["site_a"]
	var sb: Dictionary = best["site_b"]
	var way: Dictionary = best["way"]
	var unit: Dictionary = GameData.consist(spec, cars)
	var share: float = float(way.get("fast_share", 0.0))
	var own: float = unit["speed"]
	var spd_mult: float = maxf(0.05, EventSystem.modifier(eng, cid, "speed"))
	unit["speed"] = 1.0 / (share / (RouteSystem.cruise(mode, own, true) * spd_mult) + (1.0 - share) / (RouteSystem.cruise(mode, own, false) * spd_mult))
	# 굽이에서 줄이는 만큼 평균 속도를 낮춰 잡는다
	var bend: PackedFloat32Array = way.get("bend", PackedFloat32Array())
	if not bend.is_empty():
		var time: float = 0.0
		for cap: float in bend:
			time += maxf(1.0, float(unit["speed"]) / cap)
		unit["speed"] = float(unit["speed"]) * float(bend.size()) / time
	var steps: int = maxi(1, int(way["steps"]))
	var upkeep: int = int((float(int(way["upkeep"])) + float(int(sa["cost"]) + int(sb["cost"])) * Balance.UPKEEP_STATION_RATE) * Perks.mult(eng, cid, "upkeep"))
	var comp: Dictionary = eng.get_company(cid)
	var run_each: int = int(float(unit["run"]) * (1.0 - float(comp.get("cost_discount", 0.0))) * EventSystem.modifier(eng, cid, "run") * Trade.fuel_run_mult(eng, spec))
	unit["mode"] = mode
	# 이미 있는 노선이면 새로 더하는 차량 몫만 센다
	var running: int = 0
	if sa["station_id"] != "" and sb["station_id"] != "":
		var rid: String = _same_route(eng, cid, mode, [sa["station_id"], sb["station_id"]])
		if rid != "":
			running = (eng.state["vehicles"] as Array).filter(func(v: Dictionary) -> bool: return v["route_id"] == rid).size()
	var single: bool = mode == "rail" and not is_double and not _has_double(eng, way["tiles"])
	var passing_loops: int = 0
	if single and want_loops != 0:
		var track_tiles: Array = _non_station_tiles(way["tiles"], sa["cells"], sb["cells"])
		var single_n: int = BuildSystem.single_track_count(eng, track_tiles)
		var n_want: int = want_loops if want_loops > 0 else BuildSystem.passing_loop_count(single_n, int(unit["room"]))
		passing_loops = BuildSystem.loop_spots(eng, track_tiles, n_want, int(unit["room"])).size() if n_want > 0 else 0
	var picks: Array = [count] if count > 0 else range(1, MAX_AUTO_VEHICLES + 1)
	var chosen: Dictionary = {}
	for n: int in picks:
		var est: Dictionary = estimate(flows, steps, float(way["pace"]), unit, n, sa["pos"], sb["pos"], single, running, eng, cid, passing_loops)
		est["net"] = int(est["rev"]) - run_each * n - upkeep
		est["count"] = n
		# 차량을 더 사는 돈이 18개월 안에 돌아올 때만 늘린다
		if chosen.is_empty() or int(est["net"]) - int(chosen["net"]) > int(unit["cost"]) * (n - int(chosen["count"])) / 18:
			chosen = est
	var vehicles_cost: int = int(unit["cost"]) * int(chosen["count"])
	var total: int = int(best["infra_cost"]) + vehicles_cost
	return {
		"valid": true, "code": "", "args": [], "mode": mode, "spec_id": spec["id"], "double": is_double, "fast": bool(way.get("fast", false)), "steps": steps,
		"cars": int(unit["cars"]), "train_tiles": int(unit["room"]), "cap": int(unit["cap"]),
		"site_a": sa, "site_b": sb, "target_a": a, "target_b": b,
		"tiles": way["tiles"], "bridges": way["bridges"], "tunnels": way["tunnels"], "max_grade": way["max_grade"],
		"track_cost": way["cost"], "station_cost": int(sa["cost"]) + int(sb["cost"]), "vehicle_cost": vehicles_cost,
		"total_cost": total, "count": chosen["count"], "rev": chosen["rev"],
		"run": run_each * int(chosen["count"]), "upkeep": upkeep, "net": chosen["net"],
		"cargo": chosen["cargo"], "days": chosen["days"],
		"payback": (float(total) / float(chosen["net"])) if int(chosen["net"]) > 0 else -1.0
	}


static func _invalid(code: String, args: Array = []) -> Dictionary:
	return {"valid": false, "code": code, "args": args, "tiles": [], "bridges": [], "tunnels": []}


static func _pick_spec(eng: TycoonEngine, mode: String, wanted: String) -> Dictionary:
	var options: Array = GameData.get_available_vehicles(mode, int(eng.state["era"]), Lands.world(eng))
	for s: Dictionary in options:
		if s["id"] == wanted:
			return s
	return {} if options.is_empty() else options[options.size() - 1]


# 손가락으로 대충 눌러도 가까운 도시·공장·우리 역을 목표로 잡는다.
static func resolve_target(eng: TycoonEngine, cid: String, kind: String, tile: Vector2i) -> Dictionary:
	var best: Dictionary = {"kind": "tile", "pos": tile, "name": ""}
	var best_d: float = 2.3
	for st: Dictionary in eng.state["stations"]:
		if st["owner_id"] != cid or st["kind"] != kind:
			continue
		for c: Vector2i in BuildSystem.cells_of(st):
			var d: float = Vector2(c).distance_to(Vector2(tile)) + 0.05
			if d < best_d:
				best_d = d
				best = {"kind": "station", "pos": Vector2i(st["x"], st["y"]), "name": Names.station(st), "id": st["id"]}
	# 기차나 트럭으로 우리 항구·공항을 누르면 그 부두 옆에 역을 둔다
	if kind in ["road", "rail"] and best_d >= 1.2:
		for st: Dictionary in eng.state["stations"]:
			if st["owner_id"] == cid and st["kind"] in ["port", "airport"] and BuildSystem.cells_of(st).has(tile):
				return {"kind": "gate", "pos": Vector2i(st["x"], st["y"]), "name": Names.station(st), "id": st["id"]}
	# 버스와 트럭은 도시 안 아무 길가에나 선다. 같은 도시 안에서도 노선을 만들 수 있다
	var here: Dictionary = TownSystem.at_tile(eng, tile)
	if kind == "road":
		if best["kind"] == "station" and best_d < 1.2:
			return best
		var street: Vector2i = TownSystem.nearest_street(eng, tile)
		if street.x >= 0:
			var home: Dictionary = TownSystem.at_tile(eng, street)
			return {"kind": "stop", "pos": street, "name": Names.t(home["name"]), "id": home["id"]}
	if best["kind"] == "station":
		return best
	if not here.is_empty():
		return {"kind": "town", "pos": Vector2i(here["x"], here["y"]), "name": Names.t(here["name"]), "id": here["id"]}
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


# 역 양옆에서 길이나 건물이 붙은 칸 수. 승강장을 늘리면 선로가 옆 칸까지 나가므로 비어 있는 자리를 고른다
static func _cramped(eng: TycoonEngine, cells: Array, axis: String) -> int:
	var side: Vector2i = Vector2i(0, 1) if axis == "h" else Vector2i(1, 0)
	var n: int = 0
	for c: Vector2i in cells:
		for s: int in [-1, 1]:
			var p: Vector2i = c + side * s
			if BuildSystem._on_map(eng, p):
				var t: Dictionary = eng.tile_at(p)
				n += 1 if t["road_owner"] != "" or t["rail_owner"] != "" or t["town_id"] != "" or t["industry_id"] != "" or t["station_id"] != "" or t["terrain"] == "water" else 0
	return n


# 역 후보. 쓸 수 있는 우리 역이 이미 있으면 그것을 쓰고, 없으면 도시를 많이 덮고 상대 쪽에 가까운 자리를 본다.
static func _sites(eng: TycoonEngine, cid: String, kind: String, target: Dictionary, toward: Vector2i, length: int) -> Array:
	var center: Vector2i = target["pos"]
	if target["kind"] == "station":
		return [_own_site(eng._find_station(target["id"]))]
	var reach: float = float(BuildSystem.reach_of(eng, kind)) + 0.6 if target["kind"] != "gate" else Ext.MODULES["trade"].WHARF
	var town: Dictionary = {}
	for t: Dictionary in eng.state["towns"]:
		if target["kind"] in ["town", "stop"] and t["id"] == target.get("id", ""):
			town = t
	if target["kind"] == "stop":
		if eng.tile_at(center)["station_id"] != "":
			var old: Dictionary = eng._find_station(eng.tile_at(center)["station_id"])
			if old["owner_id"] == cid and old["kind"] == kind:
				return [_own_site(old)]
		var stops: Array = []
		for d: Vector2i in [Vector2i.ZERO] + SmartPathfinder.DIRS + [Vector2i(1, 1), Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1)]:
			var p: Vector2i = center + d
			if eng.tile_at(p)["road_owner"] == TownSystem.PUBLIC and BuildSystem.station_error(eng, cid, kind, p) == "":
				stops.append(_new_site(kind, p, 1, "", 1.0))
				break
		return stops
	for st: Dictionary in eng.state["stations"]:
		if st["owner_id"] == cid and st["kind"] == kind:
			var good: bool = float((st.get("cover", {}) as Dictionary).get(town["id"], 0.0)) > 0.25 if town.has("lots") else BuildSystem.reaches(st, Vector2(center)) or Vector2(st["x"], st["y"]).distance_to(Vector2(center)) <= reach
			if good:
				return [_own_site(st)]
	var delta := toward - center
	var axes: Array = ["h", "v"] if absi(delta.x) >= absi(delta.y) else ["v", "h"]
	if length == 1 and kind != "airport":
		axes = [""]
	if target["kind"] == "tile":
		for axis: String in axes:
			for n: int in range(length, 0, -1):
				if (n > 1 or length == 1) and BuildSystem.strip_error(eng, cid, kind, BuildSystem.footprint(eng, kind, center, n, axis)) == "":
					return [_new_site(kind, center, n, axis, 1.0, eng)]
		return []
	var far: int = ceili(TownSystem.radius_of(town))
	var span: int = far + 3 if town.has("lots") else (3 if kind == "port" else 2)
	if kind == "airport" and is_big(eng):
		span = far + 6
	elif kind == "port" and is_big(eng):
		span = far + 6
	if target["kind"] == "gate":
		span = 9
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
	var out: Array = []
	for s: Array in spots.slice(0, 90 if is_big(eng) else 3):
		for i: int in range(axes.size()):
			var cells: Array = BuildSystem.footprint(eng, kind, s[1], length, axes[i])
			if cells.size() > 1 and BuildSystem.strip_error(eng, cid, kind, cells) != "":
				continue
			var cover: float = 1.0
			if town.has("lots"):
				cover = TownSystem.cover(town, cells, reach - 0.6, int(eng.state["width"]))
			elif target["kind"] in ["industry", "gate"]:
				cover = 0.0
				for c: Vector2i in cells:
					cover = 1.0 if Vector2(c).distance_to(Vector2(center)) <= reach else cover
			if cover <= 0.0:
				continue
			var site: Dictionary = _new_site(kind, s[1], length, axes[i], cover, eng)
			site["score"] = float(s[0]) - cover * 22.0 + float(i) * 2.0 + (float(_cramped(eng, cells, axes[i])) * 0.5 if kind == "rail" and cells.size() > 1 else 0.0)
			out.append(site)
			break
	out.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return x["score"] < y["score"] if x["score"] != y["score"] else x["pos"] < y["pos"])
	return out.slice(0, 4 if is_big(eng) and kind in ["rail", "hyperloop"] else (2 if is_big(eng) else 3))


static func _own_site(st: Dictionary) -> Dictionary:
	return {"pos": Vector2i(st["x"], st["y"]), "cost": 0, "station_id": st["id"], "cells": BuildSystem.cells_of(st), "axis": st.get("axis", ""), "length": BuildSystem.cells_of(st).size(), "cover": 1.0}


static func _new_site(kind: String, p: Vector2i, length: int, axis: String, cover: float, eng: TycoonEngine = null) -> Dictionary:
	var cells: Array = [p] if eng == null else BuildSystem.footprint(eng, kind, p, length, axis)
	return {"pos": p, "cost": BuildSystem.station_cost(kind, length), "station_id": "", "cells": cells, "axis": axis, "length": length, "cover": cover}


static func _connect(eng: TycoonEngine, cid: String, mode: String, sa: Dictionary, sb: Dictionary, via: Array, is_double: bool, strategy: String = "balanced", fast: bool = false) -> Dictionary:
	var a: Vector2i = sa["pos"]
	var b: Vector2i = sb["pos"]
	if mode == "air" or mode == "sea":
		var lane: Array[Vector2] = SmartPathfinder.find_operational_path(eng.state, mode, a, b, cid)
		if lane.size() < 2:
			return _invalid("ERR_NO_CORRIDOR")
		var spots: Array = []
		for p: Vector2 in lane:
			spots.append(Vector2i(p.round()))
		return {"valid": true, "tiles": spots, "bridges": [], "tunnels": [], "max_grade": 0, "cost": 0, "steps": lane.size() - 1, "pace": 1.0, "upkeep": 0}
	# 아직 짓지 않은 역 자리를 잠깐 표시해 두면 길찾기가 방향을 지키고 역 칸에는 복선 값을 이중 청구하지 않는다
	var marked: Array = []
	for s: Dictionary in [sa, sb]:
		if s["station_id"] == "":
			for p: Vector2i in s["cells"]:
				if (s["cells"] as Array).size() > 1:
					eng.tile_at(p)["st_axis"] = s["axis"]
				eng.tile_at(p)["plan"] = true
				marked.append(p)
	var way: Dictionary = BuildSystem.quote_path(eng, cid, mode, [a] + via + [b], strategy, is_double, fast)
	for p: Vector2i in marked:
		eng.tile_at(p).erase("st_axis")
		eng.tile_at(p).erase("plan")
	if not way["valid"]:
		return way
	var pace_sum: float = 0.0
	var upkeep: int = 0
	var tiles: Array = way["tiles"]
	var holes: Dictionary = {}
	for p: Vector2i in way["tunnels"]:
		holes[p] = true
	var planned_st: Dictionary = {}
	for p: Vector2i in sa["cells"]:
		planned_st[p] = true
	for p: Vector2i in sb["cells"]:
		planned_st[p] = true
	var seen_upkeep: Dictionary = {}
	var quick: int = 0
	for i: int in range(tiles.size()):
		var p: Vector2i = tiles[i]
		var t: Dictionary = eng.tile_at(p)
		var is_tunnel: bool = t["tunnel"] != "" or holes.has(p) or t["terrain"] == "mountain"
		if i > 0:
			var bp: Vector2i = tiles[i - 1]
			var before: Dictionary = eng.tile_at(bp)
			var b_tunnel: bool = before["tunnel"] != "" or holes.has(bp) or before["terrain"] == "mountain"
			var level: bool = t["terrain"] == "water" or t["bridge"] != "" or before["terrain"] == "water" or before["bridge"] != "" or is_tunnel or b_tunnel
			var rise: int = 0 if level else absi(int(t["elevation"]) - int(before["elevation"]))
			pace_sum += 1.0 + Balance.GRADE_PENALTY * float(rise)
		var is_station: bool = t["station_id"] != "" or planned_st.has(p)
		if t.get("fast_" + mode, false) or (fast and not is_station and t["road_owner"] != TownSystem.PUBLIC):
			quick += 1
		if not seen_upkeep.has(p):
			seen_upkeep[p] = true
			upkeep += _tile_upkeep_delta(cid, mode, t, is_station, is_double, fast, is_tunnel)
	way["cost"] = way["total_cost"]
	way["steps"] = tiles.size() - 1
	way["pace"] = float(tiles.size() - 1) / maxf(1.0, pace_sum)
	way["upkeep"] = upkeep
	if mode == "rail" or mode == "hyperloop":
		way["bend"] = RouteSystem.bend_caps(tiles, func(p: Vector2i) -> bool: return eng.tile_at(p)["station_id"] != "" or (sa["cells"] as Array).has(p) or (sb["cells"] as Array).has(p))
	way["fast"] = fast
	way["fast_share"] = float(quick) / float(maxi(1, tiles.size()))
	return way


# 이 칸에 선로·도로를 새로 놓거나 업그레이드할 때 실제로 늘어나는 월 유지비(FinanceSystem.monthly_upkeep 기준)
static func _tile_upkeep_delta(cid: String, mode: String, t: Dictionary, is_station: bool, is_double: bool, fast: bool, is_tunnel: bool) -> int:
	if mode == "road":
		if t["road_owner"] == TownSystem.PUBLIC:
			return 0
		var before_road: int = (Balance.UPKEEP_ROAD + (Balance.UPKEEP_FAST if t.get("fast_road", false) else 0)) if t["road_owner"] == cid else 0
		if is_station:
			if t["station_id"] != "":
				return 0
			# 빈 땅에 새 도로 정류장을 지으면 place_station이 road_owner를 회사로 바꾼다
			var after_st: int = Balance.UPKEEP_ROAD + (Balance.UPKEEP_FAST if t.get("fast_road", false) else 0)
			return maxi(0, after_st - before_road)
		var after_road: int = Balance.UPKEEP_ROAD + (Balance.UPKEEP_FAST if (t.get("fast_road", false) or fast) else 0)
		return maxi(0, after_road - before_road)
	if is_station:
		return 0
	var levels: Array = [0, Balance.UPKEEP_RAIL, Balance.UPKEEP_DOUBLE, Balance.UPKEEP_HYPERLOOP]
	var before_rail: int = 0
	if t["rail_owner"] == cid:
		before_rail = int(levels[int(t["rail_level"])])
		before_rail += Balance.UPKEEP_FAST if t.get("fast_rail", false) else 0
		before_rail += (Balance.UPKEEP_BRIDGE if t["bridge"] != "" else 0) + (Balance.UPKEEP_TUNNEL if t["tunnel"] != "" else 0)
	var after_level: int = 3 if mode == "hyperloop" else maxi(int(t["rail_level"]), 2 if is_double or fast else 1)
	var after_rail: int = int(levels[after_level])
	after_rail += Balance.UPKEEP_FAST if (t.get("fast_rail", false) or (mode == "rail" and fast)) else 0
	after_rail += (Balance.UPKEEP_BRIDGE if (t["bridge"] != "" or t["terrain"] == "water") else 0) + (Balance.UPKEEP_TUNNEL if is_tunnel else 0)
	return maxi(0, after_rail - before_rail)


static func _has_double(eng: TycoonEngine, tiles: Array) -> bool:
	var n: int = 0
	for p: Vector2i in tiles:
		n += 1 if int(eng.tile_at(p)["rail_level"]) >= 2 else 0
	return n * 2 > tiles.size()


# ===== 예상 수익 =====
# 두 자리 사이에 오갈 수 있는 화물: [{cargo, per_day, dir(0: a→b, 1: b→a)}]
static func _flows(eng: TycoonEngine, cid: String, a: Array, b: Array, radius: int) -> Array:
	return match_flows([_accepts_at(eng, cid, a, radius), _supplies_at(eng, cid, a, radius)], [_accepts_at(eng, cid, b, radius), _supplies_at(eng, cid, b, radius)])


# 두 곳의 [받는 것, 내는 것]을 맞춰 본다. 짝을 많이 따질 때 곳마다 한 번만 살피려고 나눠 두었다
static func match_flows(a: Array, b: Array) -> Array:
	var out: Array = []
	for dir: int in range(2):
		var takes: Dictionary = (b if dir == 0 else a)[0]
		var gives: Dictionary = (a if dir == 0 else b)[1]
		for cargo_id: String in gives:
			if takes.has(cargo_id):
				out.append({"cargo": cargo_id, "per_day": gives[cargo_id], "dir": dir})
	out.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		var px: int = GameData.CARGOS[x["cargo"]]["price"]
		var py: int = GameData.CARGOS[y["cargo"]]["price"]
		return px > py if px != py else String(x["cargo"]) < String(y["cargo"]))
	return out


static func _in_reach(x: Dictionary, cells: Array, radius: int) -> bool:
	var reach: float = float(radius) + 0.6
	var reach_sq: float = reach * reach
	var xx: float = float(x["x"])
	var xy: float = float(x["y"])
	for c: Vector2i in cells:
		if absf(xx - float(c.x)) > reach or absf(xy - float(c.y)) > reach:
			continue
		if Vector2(xx, xy).distance_squared_to(Vector2(c)) <= reach_sq:
			return true
	return false


static func _accepts_at(eng: TycoonEngine, cid: String, cells: Array, radius: int) -> Dictionary:
	var out: Dictionary = {}
	var town_cargos: Array[String] = GameData.accepted_by_towns(Lands.world(eng))
	var era: int = int(eng.state["era"])
	var w: int = int(eng.state["width"])
	for town: Dictionary in eng.state["towns"]:
		if TownSystem.cover(town, cells, float(radius), w) > 0.0:
			for c: String in town_cargos:
				if int(GameData.CARGOS[c]["era"]) <= era:
					out[c] = true
	for ind: Dictionary in eng.state["industries"]:
		if _in_reach(ind, cells, radius):
			for c: String in ind["accepts"]:
				out[c] = true
	if cid == "player":
		for c: String in Ext.MODULES["trade"].wanted_at(eng, cells):
			out[c] = true
	return out


static func _supplies_at(eng: TycoonEngine, cid: String, cells: Array, radius: int) -> Dictionary:
	var out: Dictionary = {}
	# 이미 우리 노선이 서는 역이면 남는 화물만 센다
	var spare: float = 1.0
	var here: Dictionary = eng._find_station(eng.tile_at(cells[0])["station_id"])
	if not here.is_empty() and here["owner_id"] == cid:
		spare = maxf(0.08, SupplySystem.spare_ratio(here))
	for town: Dictionary in eng.state["towns"]:
		var part: float = TownSystem.cover(town, cells, float(radius), int(eng.state["width"]))
		if part > 0.0:
			var pax: float = SupplySystem.daily_passengers(town) * part * _share(eng, town, cells) * spare
			out["passengers"] = float(out.get("passengers", 0.0)) + pax
			out["mail"] = float(out.get("mail", 0.0)) + pax * Balance.TOWN_MAIL_RATIO
	for ind: Dictionary in eng.state["industries"]:
		if _in_reach(ind, cells, radius):
			for c: String in ind["produces"]:
				out[c] = float(out.get(c, 0.0)) + SupplySystem.daily_output(ind, eng) * _share(eng, ind, cells) * spare
	return out


# 다른 역과 나눠 갖는 몫
static func _share(eng: TycoonEngine, source: Dictionary, cells: Array) -> float:
	var others: float = 0.0
	for st: Dictionary in eng.state["stations"]:
		if cells.has(Vector2i(st["x"], st["y"])) or int(st.get("last_visit", -1)) < 0:
			continue
		if source.has("population"):
			others += float(st["rating"]) / 100.0 * float((st.get("cover", {}) as Dictionary).get(source["id"], 0.0))
		elif BuildSystem.reaches(st, Vector2(source["x"], source["y"])):
			others += float(st["rating"]) / 100.0
	return RATING_GUESS * RATING_GUESS / (RATING_GUESS + others)


# OpsSystem._settle_fare와 같은 경기·시세·시대 4+ 탄소세·회사 운임 배율을 구한다
static func _fare_mult(eng: TycoonEngine, cid: String, cargo_id: String, dest: Vector2i = Vector2i(-1, -1)) -> float:
	var mult: float = float(eng.state["market_mult"].get(cargo_id, 1.0)) * float(Balance.ECONOMY_MULT.get(eng.state["economy_phase"], 1.0))
	if int(eng.state["era"]) >= 4:
		var comp: Dictionary = eng.get_company(cid)
		var carbon_scale: float = Ext.MODULES["mfg"].carbon_mult(eng) if bool(comp.get("is_human", cid == "player")) else 1.0
		mult *= 1.0 - float(GameData.CARGOS[cargo_id]["carbon"]) * 0.9 * carbon_scale
	var is_freight: bool = cargo_id != "passengers" and cargo_id != "mail"
	mult *= EventSystem.modifier(eng, cid, "fare_freight" if is_freight else "fare_pax")
	mult *= PressureSystem.glut_mult_at(eng, dest, cargo_id)
	return mult


# 대륙 간 해운·항공 견적에 대륙 수출 야적장·허브 환승 수요를 합친다(단일 대륙 지도에서는 그대로 반환).
static func _merge_trade_flows(eng: TycoonEngine, mode: String, best: Dictionary, base_flows: Array) -> Array:
	if (mode != "sea" and mode != "air") or not Continents.is_expanded(eng.state):
		return base_flows
	var sa: Dictionary = best["site_a"]
	var sb: Dictionary = best["site_b"]
	var st_a: Dictionary = eng._find_station(String(sa["station_id"]))
	var st_b: Dictionary = eng._find_station(String(sb["station_id"]))
	var extra: Array = Trade.continental_flows(eng, mode, sa["pos"], sb["pos"], Trade.port_level(st_a), Trade.port_level(st_b), st_a, st_b)
	if extra.is_empty():
		return base_flows
	var merged: Dictionary = {}
	for f: Dictionary in base_flows:
		var k: String = "%s:%d" % [String(f["cargo"]), int(f["dir"])]
		merged[k] = f.duplicate()
	for ef: Dictionary in extra:
		var k: String = "%s:%d" % [String(ef["cargo"]), int(ef["dir"])]
		if merged.has(k):
			merged[k]["per_day"] = float(merged[k]["per_day"]) + float(ef["per_day"])
		else:
			merged[k] = ef.duplicate()
	var out: Array = merged.values()
	var ca: String = Continents.continent_of(eng.state, sa["pos"])
	var cb: String = Continents.continent_of(eng.state, sb["pos"])
	out.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		var fx: String = ca if int(x["dir"]) == 0 else cb
		var tx: String = cb if int(x["dir"]) == 0 else ca
		var fy: String = ca if int(y["dir"]) == 0 else cb
		var ty: String = cb if int(y["dir"]) == 0 else ca
		var sx: float = float(GameData.CARGOS[x["cargo"]]["price"]) * Trade.spread_mult(eng, fx, tx, x["cargo"])
		var sy: float = float(GameData.CARGOS[y["cargo"]]["price"]) * Trade.spread_mult(eng, fy, ty, y["cargo"])
		return sx > sy if sx != sy else String(x["cargo"]) < String(y["cargo"]))
	return out


static func estimate(flows: Array, steps: int, pace: float, spec: Dictionary, count: int, a: Vector2i, b: Vector2i, single: bool = false, running: int = 0, eng: TycoonEngine = null, cid: String = "", passing_loops: int = 0) -> Dictionary:
	var dist: float = Vector2(a).distance_to(Vector2(b))
	var travel: float = float(steps) / maxf(0.1, float(spec["speed"]) * pace) + 1.6
	var total_trains: int = count + running
	if single and total_trains > 1:
		if passing_loops > 0:
			# 교행선은 단선 중간에 비켜 갈 곳이 있어 단선보다 약 1.6배 수송량을 낸다
			travel *= 1.0 + PASSING_CONGESTION * float(total_trains - 1) / float(maxi(1, passing_loops))
		else:
			travel *= 1.0 + SINGLE_CONGESTION * float(total_trains - 1)
	var trips: float = 30.0 / (2.0 * (travel + 1.2)) * float(count)
	var room: Array = [trips * float(spec["cap"]), trips * float(spec["cap"])]
	var rev: float = 0.0
	var cargo: Dictionary = {}
	var mode: String = String(spec.get("mode", ""))
	var intercont: bool = eng != null and (mode == "sea" or mode == "air") and Continents.crosses_continents(eng.state, a, b)
	var ca: String = Continents.continent_of(eng.state, a) if intercont else ""
	var cb: String = Continents.continent_of(eng.state, b) if intercont else ""
	for f: Dictionary in flows:
		var moved: float = minf(room[f["dir"]], float(f["per_day"]) * 30.0)
		if moved < 1.0:
			continue
		room[f["dir"]] -= moved
		var mult: float = 1.0 if eng == null else _fare_mult(eng, cid, f["cargo"], b if int(f["dir"]) == 0 else a)
		var unit_rev: float
		if intercont:
			var fc: String = ca if int(f["dir"]) == 0 else cb
			var tc: String = cb if int(f["dir"]) == 0 else ca
			var sm: float = Trade.spread_mult(eng, fc, tc, f["cargo"])
			unit_rev = Fare.trade_quote(f["cargo"], 1, dist, travel, mode, true, sm, int(spec["cap"]))
		else:
			unit_rev = Fare.quote(f["cargo"], 1, dist, travel)
		rev += unit_rev * mult * moved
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
			ids.append(BuildSystem.place_station(eng, comp, kind, site["pos"], record, int(site["length"]), site["axis"])["id"])
		else:
			ids.append(site["station_id"])
	if q["mode"] != "air" and q["mode"] != "sea":
		var laid: Dictionary = BuildSystem.lay_tiles(eng, comp, q["mode"], q["tiles"], q["double"], int(q["track_cost"]), q["fast"], q["tunnels"])
		record["tiles"] = laid["tiles"]
		record["cost"] += int(q["track_cost"])
	for p: Vector2i in q["loop_tiles"]:
		eng.tile_at(p)["rail_level"] = 2
	for sid: String in ids:
		var st: Dictionary = eng._find_station(sid)
		if q["mode"] in ["rail", "hyperloop"] and Traffic.platform_count(st) < int(q["platforms"]):
			st["cost"] = int(st["cost"]) + (int(q["platforms"]) - Traffic.platform_count(st)) * int(GameData.COSTS["platform"])
			st["platforms"] = int(q["platforms"])
	comp["cash"] -= int(q["extra_cost"])
	comp["monthly_exp"] += int(q["extra_cost"])
	record["cost"] += int(q["extra_cost"])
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
		OpsSystem.cmd_buy_vehicle(eng, comp, route_id, q["spec_id"], int(q["cars"]))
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
		# 같은 정류장을 쓰는 다른 노선과도 나란히 겹쳐 출발하지 않게 노선마다 조금씩 어긋나게 한다
		fresh[i]["timer"] = Balance.LOAD_TICKS + (i / 2) * 35 + (absi(hash(route_id)) % 9) * 5
