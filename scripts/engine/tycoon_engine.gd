class_name TycoonEngine
extends RefCounted

# Signals for decoupled 3D World & UI reactivity (multiplayer-ready architecture)
signal world_rebuilt
signal infra_changed
signal structures_changed
signal revenue_popup(grid_pos: Vector2, text: String, color: Color)
signal news_posted(item: Dictionary)
signal dilemma_triggered(dilemma: Dictionary)

const TICKS_PER_DAY: int = 10
const DAYS_PER_MONTH: int = 30

var state: Dictionary = {}
var rng := RandomNumberGenerator.new()

func _init(config: Dictionary = {}) -> void:
	new_game(config)

func new_game(partial: Dictionary = {}) -> void:
	var cfg: Dictionary = {
		"seed": int(partial.get("seed", 202604)),
		"width": int(partial.get("width", 28)),
		"height": int(partial.get("height", 28)),
		"preset": String(partial.get("preset", "balanced")),
		"start_era": int(partial.get("start_era", 1)),
		"ai_count": clampi(int(partial.get("ai_count", 2)), 0, 3),
		"ai_difficulty": String(partial.get("ai_difficulty", "balanced")),
		"company_name": String(partial.get("company_name", "Apex Global Transit"))
	}
	rng.seed = cfg["seed"]
	var start_era: int = cfg["start_era"]
	var start_year: int = GameData.ERAS[start_era]["start_year"]

	var market_mult: Dictionary = {}
	for cid in GameData.CARGOS.keys():
		market_mult[cid] = 1.0

	var companies: Array[Dictionary] = [
		_make_company("player", cfg["company_name"], Color("#0ea5e9"), true, "", "", 720000 + (start_era - 1) * 220000)
	]
	for i in range(int(cfg["ai_count"])):
		var preset: Dictionary = GameData.AI_PRESETS[i]
		companies.append(_make_company("ai_%d" % (i + 1), preset["name"], preset["color"], false, preset["persona"], cfg["ai_difficulty"], 680000 + (start_era - 1) * 200000))

	state = {
		"config": cfg,
		"tick": 0,
		"year": start_year,
		"month": 1,
		"day": 1,
		"era": start_era,
		"speed": 1,
		"economy_phase": "stable",
		"weather": "clear",
		"weather_until": 0,
		"market_mult": market_mult,
		"width": cfg["width"],
		"height": cfg["height"],
		"tiles": [],
		"towns": [],
		"industries": [],
		"stations": [],
		"routes": [],
		"vehicles": [],
		"companies": companies,
		"news": [],
		"subsidies": [],
		"active_dilemma": {},
		"undo_stack": [],
		"next_id": 100
	}

	_generate_world()
	_push_news(
		"%s Begins" % GameData.ERAS[start_era]["name"],
		"%s has launched global operations. Build two stations, connect them with smart rail, and launch your first train!" % cfg["company_name"],
		"era"
	)
	world_rebuilt.emit()

func _make_company(id: String, cname: String, col: Color, is_human: bool, persona: String, diff: String, start_cash: int) -> Dictionary:
	return {
		"id": id,
		"name": cname,
		"color": col,
		"is_human": is_human,
		"persona": persona,
		"difficulty": diff,
		"cash": start_cash,
		"loan": 200000,
		"max_loan": 1400000,
		"bonds": [],
		"credit_rating": "A",
		"is_public": false,
		"total_shares": 1000000,
		"share_price": 1.0,
		"share_history": [1.0],
		"shareholders": {"self": 100, "public": 0},
		"dividend_rate": 0.10,
		"monthly_rev": 0,
		"monthly_exp": 0,
		"quarterly_profit": 0,
		"profit_history": [0],
		"lifetime_delivered": 0,
		"cost_discount": 0.0,
		"active": true,
		"acquired_by": ""
	}

func _generate_world() -> void:
	var w: int = state["width"]
	var h: int = state["height"]
	var preset: String = state["config"]["preset"]
	var start_era: int = state["era"]

	var noise := FastNoiseLite.new()
	noise.seed = rng.randi()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.085
	noise.fractal_octaves = 4

	var fnoise := FastNoiseLite.new()
	fnoise.seed = rng.randi()
	fnoise.frequency = 0.14

	var water_thr: float = -0.05 if preset == "archipelago" else (-0.34 if preset == "highland" else -0.22)
	var hill_thr: float = 0.14 if preset == "highland" else 0.28
	var mtn_thr: float = 0.36 if preset == "highland" else 0.50

	var river_horiz: bool = rng.randf() < 0.5
	var river_center: float = rng.randf_range(0.38, 0.62)
	var river_phase: float = rng.randf_range(0.0, TAU)

	var tiles: Array[Dictionary] = []
	for y in range(h):
		for x in range(w):
			var n: float = noise.get_noise_2d(float(x), float(y))
			var nx: float = (float(x) / float(w - 1)) * 2.0 - 1.0
			var ny: float = (float(y) / float(h - 1)) * 2.0 - 1.0
			var edge: float = maxf(absf(nx), absf(ny))
			if preset == "archipelago":
				n -= pow(edge, 2.2) * 0.45
			elif edge > 0.80:
				n -= (edge - 0.80) * 1.9

			var is_river: bool = false
			if preset != "archipelago":
				if river_horiz:
					var ty: float = float(h) * river_center + sin(float(x) * 0.23 + river_phase) * 2.3
					is_river = absf(float(y) - ty) < 0.9
				else:
					var tx: float = float(w) * river_center + sin(float(y) * 0.23 + river_phase) * 2.3
					is_river = absf(float(x) - tx) < 0.9

			var terrain: String = "grass"
			var elev: int = 1
			if is_river or n < water_thr:
				terrain = "water"
				elev = 0
			elif n >= mtn_thr:
				terrain = "mountain"
				elev = 4
			elif n >= hill_thr:
				terrain = "hill"
				elev = 3 if n > (hill_thr + mtn_thr) * 0.5 else 2
			else:
				if fnoise.get_noise_2d(float(x), float(y)) > 0.14:
					terrain = "forest"
				elev = 1

			tiles.append({
				"x": x, "y": y,
				"terrain": terrain, "elevation": elev,
				"rail_owner": "", "rail_level": 0, "road_owner": "",
				"bridge": "", "tunnel": "", "damaged": false,
				"town_id": "", "industry_id": "", "station_id": ""
			})

	# Mark beaches adjacent to water
	for y in range(h):
		for x in range(w):
			var t: Dictionary = tiles[y * w + x]
			if t["terrain"] == "grass":
				for d in SmartPathfinder.DIRS:
					var nx: int = x + d.x
					var ny: int = y + d.y
					if nx >= 0 and ny >= 0 and nx < w and ny < h and tiles[ny * w + nx]["terrain"] == "water":
						t["terrain"] = "coast"
						break
	state["tiles"] = tiles

	# Place 6 Global Cities
	var city_names: Array[String] = GameData.GLOBAL_TOWNS.duplicate()
	for i in range(city_names.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var tmp: String = city_names[i]
		city_names[i] = city_names[j]
		city_names[j] = tmp

	var attempts: int = 0
	while state["towns"].size() < 6 and attempts < 450:
		attempts += 1
		var x: int = rng.randi_range(3, w - 4)
		var y: int = rng.randi_range(3, h - 4)
		var t: Dictionary = tiles[y * w + x]
		if t["terrain"] == "water" or t["terrain"] == "mountain" or t["town_id"] != "":
			continue
		var too_close: bool = false
		for existing in state["towns"]:
			if Vector2(existing["x"], existing["y"]).distance_to(Vector2(x, y)) < 6.8:
				too_close = true
				break
		if too_close:
			continue
		var tid: String = "town_%d" % (state["towns"].size() + 1)
		state["towns"].append({
			"id": tid,
			"name": city_names[state["towns"].size()],
			"x": x, "y": y,
			"population": rng.randi_range(1600, 5200) + (start_era - 1) * 2000,
			"service_score": 35,
			"era_style": start_era
		})
		t["town_id"] = tid
		t["terrain"] = "grass"
		t["elevation"] = 1

	# Place balanced starter supply chains
	var kinds: Array[String] = ["coal_mine", "coal_mine", "iron_mine", "forest_camp", "steel_mill", "goods_factory", "goods_factory"]
	for e in range(2, start_era + 1):
		for k in GameData.get_new_era_industries(e):
			kinds.append(k)
	for kind in kinds:
		_try_place_industry(kind)

func _try_place_industry(kind: String) -> Dictionary:
	var w: int = state["width"]
	var h: int = state["height"]
	var def: Dictionary = GameData.INDUSTRIES[kind]
	for _a in range(220):
		var x: int = rng.randi_range(2, w - 3)
		var y: int = rng.randi_range(2, h - 3)
		var t: Dictionary = state["tiles"][y * w + x]
		if t["terrain"] == "water" or t["terrain"] == "mountain" or t["town_id"] != "" or t["industry_id"] != "" or t["station_id"] != "" or t["rail_owner"] != "" or t["road_owner"] != "":
			continue
		var ok_dist: bool = true
		for town in state["towns"]:
			if Vector2(town["x"], town["y"]).distance_to(Vector2(x, y)) < 3.2:
				ok_dist = false
				break
		if not ok_dist:
			continue
		for ind in state["industries"]:
			if Vector2(ind["x"], ind["y"]).distance_to(Vector2(x, y)) < 3.4:
				ok_dist = false
				break
		if not ok_dist:
			continue

		var nearest_city: String = "Global"
		var best_d: float = INF
		for town in state["towns"]:
			var d: float = Vector2(town["x"], town["y"]).distance_to(Vector2(x, y))
			if d < best_d:
				best_d = d
				nearest_city = town["name"]

		var iid: String = "ind_%d" % _next_id()
		var ind_obj: Dictionary = {
			"id": iid,
			"kind": kind,
			"name": "%s %s" % [nearest_city, def["name"]],
			"x": x, "y": y,
			"level": 1,
			"produces": def["produces"].duplicate(),
			"accepts": def["accepts"].duplicate(),
			"input_buffer": {},
			"base_rate": float(def["rate"]),
			"owner_shares": {},
			"priority_company": "",
			"valuation": int(def["val"]),
			"quarterly_profit": 0
		}
		t["industry_id"] = iid
		if t["terrain"] == "forest" and kind != "forest_camp":
			t["terrain"] = "grass"
		state["industries"].append(ind_obj)
		return ind_obj
	return {}

func _next_id() -> int:
	state["next_id"] = int(state["next_id"]) + 1
	return int(state["next_id"])

func get_company(cid: String) -> Dictionary:
	for c in state["companies"]:
		if c["id"] == cid:
			return c
	return {}

func get_player() -> Dictionary:
	return state["companies"][0]

func get_valuation(comp: Dictionary) -> int:
	var cid: String = comp["id"]
	var st_val: int = 0
	for s in state["stations"]:
		if s["owner_id"] == cid:
			st_val += 85000
	var veh_val: int = 0
	for v in state["vehicles"]:
		if v["owner_id"] == cid:
			veh_val += int(GameData.get_vehicle_spec(v["spec_id"])["cost"])
	var ind_val: int = 0
	for ind in state["industries"]:
		var pct: int = int(ind["owner_shares"].get(cid, 0))
		if pct > 0:
			ind_val += int(float(ind["valuation"]) * float(pct) / 100.0)
	var bond_debt: int = 0
	for b in comp["bonds"]:
		bond_debt += int(b["principal"])
	return maxi(150000, int(comp["cash"]) - int(comp["loan"]) - bond_debt + st_val + veh_val + ind_val + maxi(0, int(comp["quarterly_profit"])) * 5)

func preview_path(mode: String, from_pos: Vector2i, to_pos: Vector2i, company_id: String = "player") -> Dictionary:
	return SmartPathfinder.preview_build_path(state, mode, from_pos, to_pos, company_id)

# ===== Central Multiplayer-Ready Command Bus =====
func dispatch(cmd: Dictionary) -> Dictionary:
	var cid: String = String(cmd.get("company_id", "player"))
	var comp: Dictionary = get_company(cid)
	if comp.is_empty() or not comp["active"]:
		return {"ok": false, "message": "Invalid company"}

	match String(cmd.get("type", "")):
		"SET_SPEED":
			state["speed"] = int(cmd["speed"])
			return {"ok": true, "message": "Speed updated"}
		"BUILD_PATH":
			return _cmd_build_path(comp, cmd)
		"BUILD_STATION":
			return _cmd_build_station(comp, cmd)
		"BULLDOZE":
			return _cmd_bulldoze(comp, Vector2i(cmd["x"], cmd["y"]))
		"UNDO":
			return _cmd_undo(comp)
		"CREATE_ROUTE":
			return _cmd_create_route(comp, cmd)
		"BUY_VEHICLE":
			return _cmd_buy_vehicle(comp, String(cmd["route_id"]), String(cmd["spec_id"]))
		"TAKE_LOAN":
			var amt: int = mini(int(cmd["amount"]), int(comp["max_loan"]) - int(comp["loan"]))
			if amt <= 0: return {"ok": false, "message": "Loan limit reached"}
			comp["loan"] += amt
			comp["cash"] += amt
			return {"ok": true, "message": "Borrowed $%dK" % (amt / 1000)}
		"REPAY_LOAN":
			var rep: int = mini(int(cmd["amount"]), mini(int(comp["loan"]), int(comp["cash"])))
			if rep <= 0: return {"ok": false, "message": "Cannot repay loan"}
			comp["loan"] -= rep
			comp["cash"] -= rep
			return {"ok": true, "message": "Repaid $%dK" % (rep / 1000)}
		"LAUNCH_IPO":
			return _cmd_launch_ipo(comp, int(cmd["float_pct"]))
		"BUYBACK_SHARES":
			return _cmd_buyback(comp, int(cmd["percent"]))
		"TRADE_STOCK":
			return _cmd_trade_stock(comp, String(cmd["target_id"]), int(cmd["delta_pct"]))
		"HOSTILE_TAKEOVER":
			return _cmd_hostile_takeover(comp, String(cmd["target_id"]))
		"INVEST_INDUSTRY":
			return _cmd_invest_industry(comp, String(cmd["industry_id"]), int(cmd["step"]))
		"UPGRADE_INDUSTRY":
			return _cmd_upgrade_industry(comp, String(cmd["industry_id"]))
		"RETROFIT_INDUSTRY":
			return _cmd_retrofit_industry(comp, String(cmd["industry_id"]), String(cmd["target_kind"]))
		"COMPLETE_DRIVING_SESSION":
			return _cmd_complete_driving(comp, cmd)
		"RESOLVE_DILEMMA":
			return _cmd_resolve_dilemma(comp, String(cmd["choice_id"]))
		"ADVANCE_ERA":
			if int(state["era"]) < 5:
				var next_e: int = int(state["era"]) + 1
				state["year"] = GameData.ERAS[next_e]["start_year"]
				_advance_to_era(next_e)
				return {"ok": true, "message": "Advanced to %s!" % GameData.ERAS[next_e]["name"]}
			return {"ok": false, "message": "Already in final era"}
		_:
			return {"ok": false, "message": "Unknown command"}

func _cmd_build_path(comp: Dictionary, cmd: Dictionary) -> Dictionary:
	var mode: String = String(cmd["mode"])
	if mode == "hyperloop" and int(state["era"]) < 5:
		return {"ok": false, "message": "Hyperloop unlocks in Era 5 (2035)"}
	var from_p: Vector2i = cmd["from"]
	var to_p: Vector2i = cmd["to"]
	var prev: Dictionary = preview_path(mode, from_p, to_p, comp["id"])
	if not prev["valid"]:
		return {"ok": false, "message": prev["reason"]}
	var is_double: bool = bool(cmd.get("double", false))
	var total_cost: int = int(prev["cost"]) + (prev["tiles"].size() * int(GameData.COSTS["rail_double"]) if (is_double and mode == "rail") else 0)
	if int(comp["cash"]) < total_cost:
		return {"ok": false, "message": "Insufficient funds ($%dK needed)" % (total_cost / 1000)}

	var w: int = state["width"]
	var undo_snaps: Array[Dictionary] = []
	for p in prev["tiles"]:
		var t: Dictionary = state["tiles"][p.y * w + p.x]
		undo_snaps.append(t.duplicate())
		if t["station_id"] != "":
			continue
		if mode == "rail":
			t["rail_owner"] = comp["id"]
			t["rail_level"] = maxi(int(t["rail_level"]), 2 if is_double else 1)
		elif mode == "hyperloop":
			t["rail_owner"] = comp["id"]
			t["rail_level"] = 3
		else:
			t["road_owner"] = comp["id"]
		if t["terrain"] == "water": t["bridge"] = mode
		if t["terrain"] == "mountain": t["tunnel"] = mode
		if t["terrain"] == "forest": t["terrain"] = "grass"

	comp["cash"] -= total_cost
	comp["monthly_exp"] += total_cost
	if comp["is_human"] and total_cost > 0:
		state["undo_stack"].append({"refund": int(total_cost * 0.85), "tiles": undo_snaps, "station_id": ""})
		if state["undo_stack"].size() > 15:
			state["undo_stack"].pop_front()
	infra_changed.emit()
	return {"ok": true, "message": "Built %d tiles (Bridges: %d, Tunnels: %d)" % [prev["tiles"].size(), prev["bridges"].size(), prev["tunnels"].size()]}

func _cmd_build_station(comp: Dictionary, cmd: Dictionary) -> Dictionary:
	var kind: String = String(cmd["kind"])
	if kind == "airport" and int(state["era"]) < 2:
		return {"ok": false, "message": "Airports unlock in Era 2 (1975)"}
	if kind == "hyperloop" and int(state["era"]) < 5:
		return {"ok": false, "message": "Hyperloop Hubs unlock in Era 5 (2035)"}
	var pos := Vector2i(cmd["x"], cmd["y"])
	var w: int = state["width"]
	var t: Dictionary = state["tiles"][pos.y * w + pos.x]
	if t["town_id"] != "" or t["industry_id"] != "" or t["station_id"] != "" or t["terrain"] == "mountain":
		return {"ok": false, "message": "Cannot place station here"}
	if kind == "port" and t["terrain"] != "coast":
		return {"ok": false, "message": "Ports must be placed on Coast tiles"}
	if kind != "port" and t["terrain"] == "water":
		return {"ok": false, "message": "Cannot build on water"}

	var cost: int = int(GameData.COSTS["stations"][kind])
	if int(comp["cash"]) < cost:
		return {"ok": false, "message": "Insufficient funds ($%dK needed)" % (cost / 1000)}

	var snap: Dictionary = t.duplicate()
	var sid: String = "st_%d" % _next_id()
	var st_name: String = _make_station_name(pos, kind)
	var radius: int = 4 if (kind == "airport" or kind == "hyperloop") else 3
	var st: Dictionary = {
		"id": sid, "name": st_name, "owner_id": comp["id"], "kind": kind,
		"x": pos.x, "y": pos.y, "radius": radius,
		"waiting": {}, "accepts": [], "supplies": [], "rating": 78
	}
	_refresh_station_catchment(st)
	state["stations"].append(st)
	t["station_id"] = sid
	if kind == "rail":
		t["rail_owner"] = comp["id"]
		t["rail_level"] = maxi(int(t["rail_level"]), 1)
	elif kind == "hyperloop":
		t["rail_owner"] = comp["id"]
		t["rail_level"] = 3
	elif kind == "road":
		t["road_owner"] = comp["id"]
	if t["terrain"] == "forest":
		t["terrain"] = "grass"

	comp["cash"] -= cost
	comp["monthly_exp"] += cost
	if comp["is_human"]:
		state["undo_stack"].append({"refund": int(cost * 0.8), "tiles": [snap], "station_id": sid})
	structures_changed.emit()
	infra_changed.emit()
	return {"ok": true, "message": "%s completed!" % st_name, "station_id": sid}

func _make_station_name(pos: Vector2i, kind: String) -> String:
	var suffix: String = {"rail": "Station", "road": "Depot", "port": "Harbor", "airport": "Int'l Airport", "hyperloop": "HyperHub"}[kind]
	for ind in state["industries"]:
		if Vector2(ind["x"], ind["y"]).distance_to(Vector2(pos)) <= 3.5:
			return "%s %s" % [ind["name"], suffix]
	var best_town: String = "Central"
	var best_d: float = INF
	for town in state["towns"]:
		var d: float = Vector2(town["x"], town["y"]).distance_to(Vector2(pos))
		if d < best_d:
			best_d = d
			best_town = town["name"]
	return "%s %s" % [best_town, suffix]

func _refresh_station_catchment(st: Dictionary) -> void:
	var acc: Dictionary = {}
	var sup: Dictionary = {}
	var sp := Vector2(st["x"], st["y"])
	var r: float = float(st["radius"]) + 0.6
	for town in state["towns"]:
		if Vector2(town["x"], town["y"]).distance_to(sp) <= r:
			sup["passengers"] = true
			sup["mail"] = true
			for c in GameData.TOWN_ACCEPTED:
				if int(GameData.CARGOS[c]["era"]) <= int(state["era"]):
					acc[c] = true
	for ind in state["industries"]:
		if Vector2(ind["x"], ind["y"]).distance_to(sp) <= r:
			for c in ind["produces"]: sup[c] = true
			for c in ind["accepts"]: acc[c] = true
	st["accepts"] = acc.keys()
	st["supplies"] = sup.keys()

func _cmd_bulldoze(comp: Dictionary, pos: Vector2i) -> Dictionary:
	var w: int = state["width"]
	var t: Dictionary = state["tiles"][pos.y * w + pos.x]
	if t["station_id"] != "":
		var sid: String = t["station_id"]
		state["stations"] = state["stations"].filter(func(s): return s["id"] != sid or s["owner_id"] != comp["id"])
		t["station_id"] = ""
		t["rail_owner"] = ""
		t["rail_level"] = 0
		t["road_owner"] = ""
		structures_changed.emit()
		infra_changed.emit()
		return {"ok": true, "message": "Station demolished"}
	if t["rail_owner"] == comp["id"]:
		t["rail_owner"] = ""
		t["rail_level"] = 0
		t["bridge"] = ""
		t["tunnel"] = ""
		infra_changed.emit()
		return {"ok": true, "message": "Track demolished"}
	if t["road_owner"] == comp["id"]:
		t["road_owner"] = ""
		t["bridge"] = ""
		infra_changed.emit()
		return {"ok": true, "message": "Road demolished"}
	return {"ok": false, "message": "Nothing owned here to demolish"}

func _cmd_undo(comp: Dictionary) -> Dictionary:
	if not comp["is_human"] or state["undo_stack"].is_empty():
		return {"ok": false, "message": "Nothing to undo"}
	var rec: Dictionary = state["undo_stack"].pop_back()
	var w: int = state["width"]
	for snap in rec["tiles"]:
		state["tiles"][int(snap["y"]) * w + int(snap["x"])] = snap
	if rec["station_id"] != "":
		var sid: String = rec["station_id"]
		state["stations"] = state["stations"].filter(func(s): return s["id"] != sid)
	comp["cash"] += int(rec["refund"])
	structures_changed.emit()
	infra_changed.emit()
	return {"ok": true, "message": "Undid last build (+$%dK)" % (int(rec["refund"]) / 1000)}

func _cmd_create_route(comp: Dictionary, cmd: Dictionary) -> Dictionary:
	var mode: String = String(cmd["mode"])
	var st_ids: Array = cmd["station_ids"]
	if st_ids.size() < 2:
		return {"ok": false, "message": "Select at least 2 stations"}
	var st_a: Dictionary = _find_station(st_ids[0])
	var st_b: Dictionary = _find_station(st_ids[1])
	if st_a.is_empty() or st_b.is_empty():
		return {"ok": false, "message": "Stations not found"}

	var path: Array[Vector2] = SmartPathfinder.find_operational_path(
		state, mode, Vector2i(st_a["x"], st_a["y"]), Vector2i(st_b["x"], st_b["y"]), comp["id"]
	)
	if path.size() < 2:
		return {"ok": false, "message": "Stations are not connected by %s yet!" % mode}

	var rid: String = "rt_%d" % _next_id()
	var route: Dictionary = {
		"id": rid,
		"name": "%s ↔ %s" % [st_a["name"], st_b["name"]],
		"owner_id": comp["id"],
		"mode": mode,
		"station_ids": [st_a["id"], st_b["id"]],
		"path": path,
		"total_profit": 0
	}
	state["routes"].append(route)
	infra_changed.emit()

	var spec_id: String = String(cmd.get("spec_id", ""))
	if spec_id != "":
		var vres: Dictionary = _cmd_buy_vehicle(comp, rid, spec_id)
		return {"ok": true, "message": "Route & vehicle launched!" if vres["ok"] else vres["message"], "route_id": rid}
	return {"ok": true, "message": "Route created!", "route_id": rid}

func _cmd_buy_vehicle(comp: Dictionary, route_id: String, spec_id: String) -> Dictionary:
	var route: Dictionary = _find_route(route_id)
	if route.is_empty() or route["owner_id"] != comp["id"]:
		return {"ok": false, "message": "Route not found"}
	var spec: Dictionary = GameData.get_vehicle_spec(spec_id)
	if int(comp["cash"]) < int(spec["cost"]):
		return {"ok": false, "message": "Insufficient funds ($%dK)" % (int(spec["cost"]) / 1000)}

	var start_pt: Vector2 = route["path"][0]
	var vid: String = "veh_%d" % _next_id()
	state["vehicles"].append({
		"id": vid,
		"spec_id": spec_id,
		"name": "%s #%d" % [spec["name"], state["vehicles"].size() + 1],
		"owner_id": comp["id"],
		"mode": spec["mode"],
		"route_id": route_id,
		"x": start_pt.x, "y": start_pt.y,
		"path_index": 0, "direction": 1,
		"state": "loading", "timer": 10,
		"cargo": "", "qty": 0,
		"capacity": int(spec["cap"]),
		"speed": float(spec["speed"]),
		"run_cost": int(spec["run"]),
		"trip_start": int(state["tick"]),
		"origin_ind": "",
		"total_profit": 0
	})
	comp["cash"] -= int(spec["cost"])
	comp["monthly_exp"] += int(spec["cost"])
	return {"ok": true, "message": "Deployed %s!" % spec["name"], "vehicle_id": vid}

func _cmd_launch_ipo(comp: Dictionary, float_pct: int) -> Dictionary:
	if comp["is_public"]:
		return {"ok": false, "message": "Already publicly traded"}
	var val: int = get_valuation(comp)
	if val < 1000000:
		return {"ok": false, "message": "Need $1.0M valuation for IPO (Current: $%.2fM)" % (float(val) / 1000000.0)}
	var prem: float = 1.25 if state["economy_phase"] == "boom" else (0.88 if state["economy_phase"] == "recession" else 1.08)
	var proceeds: int = int(float(val) * (float(float_pct) / 100.0) * prem)
	comp["is_public"] = true
	comp["cash"] += proceeds
	comp["max_loan"] += 1500000
	comp["shareholders"] = {"self": 100 - float_pct, "public": float_pct}
	comp["share_price"] = snappedf((float(val) * prem) / float(comp["total_shares"]), 0.01)
	comp["share_history"].append(comp["share_price"])
	_push_news("%s Goes Public (IPO)!" % comp["name"], "Raised $%.2fM at $%.2f/share (%d%% float)." % [proceeds / 1000000.0, comp["share_price"], float_pct], "corporate")
	return {"ok": true, "message": "IPO Success! +$%.2fM cash raised!" % (proceeds / 1000000.0)}

func _cmd_buyback(comp: Dictionary, pct: int) -> Dictionary:
	if not comp["is_public"]: return {"ok": false, "message": "IPO required first"}
	var avail: int = int(comp["shareholders"].get("public", 0))
	var buy: int = mini(pct, avail)
	if buy <= 0: return {"ok": false, "message": "No public float available"}
	var cost: int = int(float(comp["share_price"]) * float(comp["total_shares"]) * (float(buy) / 100.0) * 1.05)
	if int(comp["cash"]) < cost: return {"ok": false, "message": "Insufficient cash for buyback"}
	comp["cash"] -= cost
	comp["shareholders"]["public"] = avail - buy
	comp["shareholders"]["self"] = int(comp["shareholders"]["self"]) + buy
	comp["share_price"] = snappedf(float(comp["share_price"]) * 1.06, 0.01)
	comp["share_history"].append(comp["share_price"])
	return {"ok": true, "message": "Bought back %d%% shares (+6%% stock price)" % buy}

func _cmd_trade_stock(comp: Dictionary, target_id: String, delta_pct: int) -> Dictionary:
	var target: Dictionary = get_company(target_id)
	if target.is_empty() or not target["active"] or not target["is_public"]:
		return {"ok": false, "message": "Rival must be publicly listed (IPO) first"}
	var mcap: float = float(target["share_price"]) * float(target["total_shares"])
	var held: int = int(target["shareholders"].get(comp["id"], 0))
	var pub: int = int(target["shareholders"].get("public", 0))
	if delta_pct > 0:
		var from_pub: int = mini(delta_pct, pub)
		var from_self: int = maxi(0, delta_pct - from_pub)
		var founder: int = int(target["shareholders"].get("self", 0))
		if from_self > founder: return {"ok": false, "message": "No shares left"}
		var cost: int = int(mcap * (float(from_pub) / 100.0) * 1.04 + mcap * (float(from_self) / 100.0) * 1.35)
		if int(comp["cash"]) < cost: return {"ok": false, "message": "Need $%dK to buy shares" % (cost / 1000)}
		comp["cash"] -= cost
		target["shareholders"]["public"] = pub - from_pub
		target["shareholders"]["self"] = founder - from_self
		target["shareholders"][comp["id"]] = held + delta_pct
		target["share_price"] = snappedf(float(target["share_price"]) * 1.04, 0.01)
		return {"ok": true, "message": "Acquired +%d%% of %s (Total: %d%%)" % [delta_pct, target["name"], held + delta_pct]}
	return {"ok": false, "message": "Unsupported trade"}

func _cmd_hostile_takeover(comp: Dictionary, target_id: String) -> Dictionary:
	var target: Dictionary = get_company(target_id)
	if target.is_empty() or not target["active"]: return {"ok": false, "message": "Invalid target"}
	var held: int = int(target["shareholders"].get(comp["id"], 0))
	if held < 50: return {"ok": false, "message": "Hold at least 50%% shares first (Current: %d%%)" % held}
	var buyout: int = int(float(target["share_price"]) * float(target["total_shares"]) * (float(100 - held) / 100.0) * 1.25)
	if int(comp["cash"]) < buyout: return {"ok": false, "message": "Need $%dK to complete buyout" % (buyout / 1000)}
	comp["cash"] -= buyout
	for t in state["tiles"]:
		if t["rail_owner"] == target_id: t["rail_owner"] = comp["id"]
		if t["road_owner"] == target_id: t["road_owner"] = comp["id"]
	for s in state["stations"]:
		if s["owner_id"] == target_id: s["owner_id"] = comp["id"]
	for r in state["routes"]:
		if r["owner_id"] == target_id: r["owner_id"] = comp["id"]
	for v in state["vehicles"]:
		if v["owner_id"] == target_id: v["owner_id"] = comp["id"]
	target["active"] = false
	target["acquired_by"] = comp["id"]
	structures_changed.emit()
	infra_changed.emit()
	_push_news("Hostile M&A: %s Acquires %s!" % [comp["name"], target["name"]], "All stations, rail corridors, and fleet assets absorbed.", "corporate")
	return {"ok": true, "message": "Hostile Takeover Complete! Absorbed %s!" % target["name"]}

func _cmd_invest_industry(comp: Dictionary, ind_id: String, step: int) -> Dictionary:
	var ind: Dictionary = _find_industry(ind_id)
	if ind.is_empty(): return {"ok": false, "message": "Facility not found"}
	var owned_total: int = 0
	for k in ind["owner_shares"].keys():
		owned_total += int(ind["owner_shares"][k])
	var buy: int = mini(step, 100 - owned_total)
	if buy <= 0: return {"ok": false, "message": "Fully owned"}
	var cost: int = int(float(ind["valuation"]) * float(buy) / 100.0)
	if int(comp["cash"]) < cost: return {"ok": false, "message": "Need $%dK" % (cost / 1000)}
	comp["cash"] -= cost
	ind["owner_shares"][comp["id"]] = int(ind["owner_shares"].get(comp["id"], 0)) + buy
	if int(ind["owner_shares"][comp["id"]]) >= 50:
		ind["priority_company"] = comp["id"]
	structures_changed.emit()
	return {"ok": true, "message": "Acquired +%d%% stake in %s" % [buy, ind["name"]]}

func _cmd_upgrade_industry(comp: Dictionary, ind_id: String) -> Dictionary:
	var ind: Dictionary = _find_industry(ind_id)
	if ind.is_empty() or int(ind["owner_shares"].get(comp["id"], 0)) < 50:
		return {"ok": false, "message": "Need >=50% equity to expand plant"}
	if int(ind["level"]) >= 3: return {"ok": false, "message": "Already Max Tier (Lv.3)"}
	var cost: int = int(float(ind["valuation"]) * 0.55)
	if int(comp["cash"]) < cost: return {"ok": false, "message": "Need $%dK" % (cost / 1000)}
	comp["cash"] -= cost
	ind["level"] = int(ind["level"]) + 1
	ind["valuation"] = int(float(ind["valuation"]) * 1.45)
	structures_changed.emit()
	return {"ok": true, "message": "%s upgraded to Lv.%d!" % [ind["name"], ind["level"]]}

func _cmd_retrofit_industry(comp: Dictionary, ind_id: String, target_kind: String) -> Dictionary:
	var ind: Dictionary = _find_industry(ind_id)
	if ind.is_empty() or int(ind["owner_shares"].get(comp["id"], 0)) < 50:
		return {"ok": false, "message": "Need >=50% equity to modernize"}
	var tdef: Dictionary = GameData.INDUSTRIES[target_kind]
	if int(tdef["era"]) > int(state["era"]): return {"ok": false, "message": "Unlocks in Era %d" % tdef["era"]}
	var cost: int = int(float(tdef["fund"]) * 0.65)
	if int(comp["cash"]) < cost: return {"ok": false, "message": "Need $%dK" % (cost / 1000)}
	comp["cash"] -= cost
	ind["kind"] = target_kind
	ind["name"] = "%s %s" % [String(ind["name"]).split(" ")[0], tdef["name"]]
	ind["produces"] = tdef["produces"].duplicate()
	ind["accepts"] = tdef["accepts"].duplicate()
	ind["base_rate"] = float(tdef["rate"])
	for st in state["stations"]:
		_refresh_station_catchment(st)
	structures_changed.emit()
	return {"ok": true, "message": "Modernized into %s!" % tdef["name"]}

func _cmd_complete_driving(comp: Dictionary, cmd: Dictionary) -> Dictionary:
	var bonus: int = clampi(int(cmd.get("bonus_revenue", 0)), 0, 250000)
	comp["cash"] += bonus
	comp["monthly_rev"] += bonus
	for st in state["stations"]:
		if st["owner_id"] == comp["id"]:
			st["rating"] = mini(100, int(st["rating"]) + clampi(int(cmd.get("rating_boost", 0)), 0, 12))
	return {"ok": true, "message": String(cmd.get("summary", "Cab drive complete! +$%dK" % (bonus / 1000)))}

func _cmd_resolve_dilemma(comp: Dictionary, choice_id: String) -> Dictionary:
	if state["active_dilemma"].is_empty(): return {"ok": false, "message": "No active dilemma"}
	for ch in state["active_dilemma"]["choices"]:
		if ch["id"] == choice_id:
			if int(ch["cost"]) > int(comp["cash"]): return {"ok": false, "message": "Insufficient cash"}
			comp["cash"] -= int(ch["cost"])
			match String(ch["effect"]):
				"ai_buy": comp["cost_discount"] = minf(0.35, float(comp["cost_discount"]) + 0.12)
				"esg_grant":
					comp["cash"] += 210000
					comp["credit_rating"] = "AAA"
				"canal_surge":
					state["market_mult"]["containers"] = 1.65
					state["market_mult"]["semiconductors"] = 1.55
			state["active_dilemma"] = {}
			return {"ok": true, "message": String(ch["result"])}
	return {"ok": false, "message": "Invalid choice"}

# ===== Fixed-Tick Simulation Step =====
func step_tick() -> void:
	if int(state["speed"]) == 0:
		return
	state["tick"] = int(state["tick"]) + 1
	_update_vehicles(0.1)
	_run_ai_competitors()
	if int(state["tick"]) % TICKS_PER_DAY == 0:
		_on_new_day()

func _update_vehicles(dt: float) -> void:
	var w_mult: float = 0.72 if state["weather"] == "storm" else (0.85 if state["weather"] == "snow" else (0.92 if state["weather"] == "rain" else 1.0))
	for v in state["vehicles"]:
		var route: Dictionary = _find_route(v["route_id"])
		if route.is_empty() or route["path"].size() < 2:
			continue
		if v["state"] == "loading":
			v["timer"] = int(v["timer"]) - 1
			if int(v["timer"]) <= 0:
				_process_stop(v, route)
				v["state"] = "moving"
			continue

		# Realistic station acceleration & braking inertia S-curve
		var total_pts: int = maxi(1, route["path"].size() - 1)
		var near_end: float = float(mini(int(v["path_index"]), total_pts - int(v["path_index"])))
		var accel_zone: float = 2.4 if v["mode"] == "rail" else 1.6
		var inertia: float = 1.0
		if near_end < accel_zone:
			var r: float = clampf(near_end / accel_zone, 0.25, 1.0)
			inertia = 0.28 + 0.72 * (r * r * (3.0 - 2.0 * r))

		var spd: float = float(v["speed"]) * inertia * (1.0 if v["mode"] == "hyperloop" else w_mult)
		var step: float = spd * dt
		var next_idx: int = int(v["path_index"]) + int(v["direction"])
		if next_idx < 0 or next_idx >= route["path"].size():
			v["direction"] = -int(v["direction"])
			v["state"] = "loading"
			v["timer"] = 8
			continue

		var target: Vector2 = route["path"][next_idx]
		var cur := Vector2(float(v["x"]), float(v["y"]))
		var dist: float = cur.distance_to(target)
		if dist <= step:
			v["x"] = target.x
			v["y"] = target.y
			v["path_index"] = next_idx
			if next_idx == 0 or next_idx == route["path"].size() - 1:
				v["direction"] = 1 if next_idx == 0 else -1
				v["state"] = "loading"
				v["timer"] = 8
		else:
			var next_pos: Vector2 = cur.move_toward(target, step)
			v["x"] = next_pos.x
			v["y"] = next_pos.y

func _process_stop(v: Dictionary, route: Dictionary) -> void:
	var st: Dictionary = {}
	for s in state["stations"]:
		if s["owner_id"] == v["owner_id"] and Vector2(s["x"], s["y"]).distance_to(Vector2(v["x"], v["y"])) <= 1.2:
			st = s
			break
	if st.is_empty(): return
	var comp: Dictionary = get_company(v["owner_id"])
	if comp.is_empty(): return

	# 1. Unload & Revenue
	if v["cargo"] != "" and int(v["qty"]) > 0 and st["accepts"].has(v["cargo"]):
		var cdef: Dictionary = GameData.CARGOS[v["cargo"]]
		var m_mult: float = float(state["market_mult"].get(v["cargo"], 1.0))
		var e_mult: float = 1.18 if state["economy_phase"] == "boom" else (0.85 if state["economy_phase"] == "recession" else 1.0)
		var dist: float = maxf(4.0, float(route["path"].size()))
		var dist_f: float = pow(dist / 6.0, 1.12)
		var carbon_f: float = (1.0 - float(cdef["carbon"]) * 0.9) if (int(state["era"]) >= 4 and float(cdef["carbon"]) > 0.0) else 1.0
		var rev: int = int(float(v["qty"]) * float(cdef["price"]) * m_mult * e_mult * dist_f * carbon_f)
		comp["cash"] += rev
		comp["monthly_rev"] += rev
		comp["lifetime_delivered"] += int(v["qty"])
		route["total_profit"] += rev
		v["total_profit"] += rev
		if comp["is_human"]:
			revenue_popup.emit(Vector2(st["x"], st["y"]), "+$%.1fK" % (float(rev) / 1000.0), Color("#34d399"))
		v["cargo"] = ""
		v["qty"] = 0

	# 2. Load cargo accepted at destination
	var other_id: String = route["station_ids"][1] if route["station_ids"][0] == st["id"] else route["station_ids"][0]
	var other: Dictionary = _find_station(other_id)
	if other.is_empty(): return
	var best_c: String = ""
	var best_q: float = 0.0
	for cid in st["waiting"].keys():
		var q: float = float(st["waiting"][cid])
		if q > best_q and other["accepts"].has(cid):
			best_q = q
			best_c = cid
	if best_c != "" and best_q >= 1.0:
		var take: int = mini(int(v["capacity"]), int(best_q))
		v["cargo"] = best_c
		v["qty"] = take
		st["waiting"][best_c] = maxf(0.0, best_q - float(take))
		v["trip_start"] = int(state["tick"])

func _on_new_day() -> void:
	state["day"] = int(state["day"]) + 1
	# Produce industry & town cargo into nearby stations
	for ind in state["industries"]:
		var mult: float = 2.2 if int(ind["level"]) == 3 else (1.5 if int(ind["level"]) == 2 else 1.0)
		var out: float = float(ind["base_rate"]) * mult
		for st in state["stations"]:
			if Vector2(st["x"], st["y"]).distance_to(Vector2(ind["x"], ind["y"])) <= float(st["radius"]) + 0.6:
				for c in ind["produces"]:
					st["waiting"][c] = minf(260.0, float(st["waiting"].get(c, 0.0)) + out)
				ind["quarterly_profit"] += int(out * float(GameData.CARGOS[ind["produces"][0]]["price"]) * 0.14)
	for town in state["towns"]:
		var pax: float = maxf(2.4, float(town["population"]) / 850.0)
		for st in state["stations"]:
			if Vector2(st["x"], st["y"]).distance_to(Vector2(town["x"], town["y"])) <= float(st["radius"]) + 0.6:
				st["waiting"]["passengers"] = minf(240.0, float(st["waiting"].get("passengers", 0.0)) + pax)
				st["waiting"]["mail"] = minf(160.0, float(st["waiting"].get("mail", 0.0)) + pax * 0.55)

	if int(state["day"]) > DAYS_PER_MONTH:
		state["day"] = 1
		state["month"] = int(state["month"]) + 1
		_on_new_month()
	if int(state["month"]) > 12:
		state["month"] = 1
		state["year"] = int(state["year"]) + 1
		var new_era: int = GameData.get_era_for_year(int(state["year"]))
		if new_era > int(state["era"]):
			_advance_to_era(new_era)

func _on_new_month() -> void:
	for comp in state["companies"]:
		if not comp["active"]: continue
		var vcost: int = 0
		for v in state["vehicles"]:
			if v["owner_id"] == comp["id"]:
				vcost += int(v["run_cost"])
		vcost = int(float(vcost) * (1.0 - float(comp["cost_discount"])))
		var interest: int = int(float(comp["loan"]) * 0.055 / 12.0)
		comp["cash"] -= (vcost + interest)
		comp["quarterly_profit"] += int(comp["monthly_rev"]) - int(comp["monthly_exp"]) - (vcost + interest)
		comp["monthly_rev"] = 0
		comp["monthly_exp"] = 0

	for town in state["towns"]:
		town["population"] = int(town["population"]) + int(float(town["population"]) * 0.012 + 30.0)
		town["era_style"] = int(state["era"])

	if int(state["month"]) % 3 == 1:
		for comp in state["companies"]:
			if not comp["active"]: continue
			comp["profit_history"].append(int(comp["quarterly_profit"]))
			if comp["is_public"]:
				var val: int = get_valuation(comp)
				comp["share_price"] = snappedf(maxf(0.3, float(val) / float(comp["total_shares"]) * rng.randf_range(0.95, 1.06)), 0.01)
				comp["share_history"].append(comp["share_price"])
			comp["quarterly_profit"] = 0

	# Dynamic Global Events
	if rng.randf() < 0.12 and state["active_dilemma"].is_empty() and int(state["tick"]) > 300:
		state["active_dilemma"] = {
			"title": "Suez & Panama Canal Disruption",
			"body": "Major maritime bottlenecks have spiked global freight rates. Launch emergency express corridors?",
			"choices": [
				{"id": "surge", "label": "Activate Express Network ($60K)", "cost": 60000, "effect": "canal_surge", "result": "Container & Semiconductor freight prices surged +55~65%!"},
				{"id": "esg", "label": "Sign Global Carbon-Neutral Pact ($0)", "cost": 0, "effect": "esg_grant", "result": "Received +$210K Global ESG Grant & AAA Credit Rating!"}
			]
		}
		dilemma_triggered.emit(state["active_dilemma"])

func _advance_to_era(new_era: int) -> void:
	state["era"] = new_era
	for k in GameData.get_new_era_industries(new_era):
		_try_place_industry(k)
	for st in state["stations"]:
		_refresh_station_catchment(st)
	structures_changed.emit()
	_push_news("New Era: %s" % GameData.ERAS[new_era]["name"], GameData.ERAS[new_era]["desc"], "era")

func _run_ai_competitors() -> void:
	for comp in state["companies"]:
		if comp["is_human"] or not comp["active"]: continue
		var interval: int = 85 if comp["difficulty"] == "cutthroat" else (120 if comp["difficulty"] == "aggressive" else (180 if comp["difficulty"] == "balanced" else 280))
		if int(state["tick"]) % interval != 0: continue
		if not comp["is_public"] and get_valuation(comp) >= 1350000:
			dispatch({"type": "LAUNCH_IPO", "company_id": comp["id"], "float_pct": 35})
			continue
		var my_routes: int = state["routes"].filter(func(r): return r["owner_id"] == comp["id"]).size()
		if my_routes < 4 and int(comp["cash"]) >= 240000 and state["towns"].size() >= 2:
			var t_a: Dictionary = state["towns"][rng.randi_range(0, state["towns"].size() - 1)]
			var t_b: Dictionary = state["towns"][rng.randi_range(0, state["towns"].size() - 1)]
			if t_a["id"] == t_b["id"]: continue
			var s_a: Vector2i = _find_free_adj(Vector2i(t_a["x"], t_a["y"]))
			var s_b: Vector2i = _find_free_adj(Vector2i(t_b["x"], t_b["y"]))
			if s_a.x >= 0 and s_b.x >= 0:
				var prev: Dictionary = preview_path("rail", s_a, s_b, comp["id"])
				if prev["valid"] and int(comp["cash"]) >= int(prev["cost"]) + 180000:
					var r1: Dictionary = dispatch({"type": "BUILD_STATION", "company_id": comp["id"], "kind": "rail", "x": s_a.x, "y": s_a.y})
					var r2: Dictionary = dispatch({"type": "BUILD_STATION", "company_id": comp["id"], "kind": "rail", "x": s_b.x, "y": s_b.y})
					if r1["ok"] and r2["ok"]:
						dispatch({"type": "BUILD_PATH", "company_id": comp["id"], "mode": "rail", "from": s_a, "to": s_b})
						var specs := GameData.get_available_vehicles("rail", int(state["era"]))
						if specs.size() > 0:
							dispatch({"type": "CREATE_ROUTE", "company_id": comp["id"], "mode": "rail", "station_ids": [r1["station_id"], r2["station_id"]], "spec_id": specs[0]["id"]})

func _find_free_adj(center: Vector2i) -> Vector2i:
	var w: int = state["width"]
	var h: int = state["height"]
	for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, -1)]:
		var p: Vector2i = center + d
		if p.x >= 1 and p.y >= 1 and p.x < w - 1 and p.y < h - 1:
			var t: Dictionary = state["tiles"][p.y * w + p.x]
			if t["terrain"] != "water" and t["terrain"] != "mountain" and t["town_id"] == "" and t["industry_id"] == "" and t["station_id"] == "" and t["rail_owner"] == "":
				return p
	return Vector2i(-1, -1)

func _find_station(sid: String) -> Dictionary:
	for s in state["stations"]:
		if s["id"] == sid: return s
	return {}

func _find_route(rid: String) -> Dictionary:
	for r in state["routes"]:
		if r["id"] == rid: return r
	return {}

func _find_industry(iid: String) -> Dictionary:
	for i in state["industries"]:
		if i["id"] == iid: return i
	return {}

func _push_news(title: String, body: String, cat: String) -> void:
	var item: Dictionary = {"date": "%d.%02d" % [state["year"], state["month"]], "title": title, "body": body, "cat": cat}
	state["news"].push_front(item)
	if state["news"].size() > 30:
		state["news"].pop_back()
	news_posted.emit(item)
