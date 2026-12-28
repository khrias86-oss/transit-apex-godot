class_name TycoonEngine
extends RefCounted

# Signals for decoupled 3D World & UI reactivity (multiplayer-ready architecture)
signal world_rebuilt
signal infra_changed
signal structures_changed
signal revenue_popup(grid_pos: Vector2, text: String, color: Color)
signal news_posted(item: Dictionary)
signal dilemma_triggered(dilemma: Dictionary)
signal weather_changed(weather: String)
signal sfx_requested(sfx_name: String)

const TICKS_PER_DAY: int = 10
const DAYS_PER_MONTH: int = 30
const SAVE_PATH: String = "user://transit_apex_save.json"

var state: Dictionary = {}
var rng := RandomNumberGenerator.new()
var infra_version: int = 0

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

	WorldGen.generate_world(self)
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

func preview_path(mode: String, from_pos: Vector2i, to_pos: Vector2i, company_id: String = "player", strategy: String = "balanced") -> Dictionary:
	return SmartPathfinder.preview_build_path(state, mode, from_pos, to_pos, company_id, strategy)

func preview_path_chain(mode: String, points: Array, company_id: String = "player", strategy: String = "balanced") -> Dictionary:
	return SmartPathfinder.preview_build_chain(state, mode, points, company_id, strategy)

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
			return BuildSystem.cmd_build_path(self, comp, cmd)
		"BUILD_STATION":
			return BuildSystem.cmd_build_station(self, comp, cmd)
		"BULLDOZE":
			return BuildSystem.cmd_bulldoze(self, comp, Vector2i(cmd["x"], cmd["y"]))
		"UNDO":
			return BuildSystem.cmd_undo(self, comp)
		"CREATE_ROUTE":
			return OpsSystem.cmd_create_route(self, comp, cmd)
		"BUY_VEHICLE":
			return OpsSystem.cmd_buy_vehicle(self, comp, String(cmd["route_id"]), String(cmd["spec_id"]))
		"SELL_VEHICLE":
			return OpsSystem.cmd_sell_vehicle(self, comp, String(cmd["vehicle_id"]))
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
		"ISSUE_BOND":
			return FinanceSystem.cmd_issue_bond(self, comp, int(cmd.get("principal", 500000)))
		"SET_DIVIDEND":
			comp["dividend_rate"] = clampf(float(cmd.get("rate", 0.10)), 0.0, 0.35)
			return {"ok": true, "message": "Dividend policy set to %d%% of quarterly profit" % int(round(float(comp["dividend_rate"]) * 100.0))}
		"LAUNCH_IPO":
			return FinanceSystem.cmd_launch_ipo(self, comp, int(cmd["float_pct"]))
		"SECONDARY_OFFERING":
			return FinanceSystem.cmd_secondary_offering(self, comp, int(cmd.get("percent", 10)))
		"BUYBACK_SHARES":
			return FinanceSystem.cmd_buyback(self, comp, int(cmd["percent"]))
		"TRADE_STOCK":
			return FinanceSystem.cmd_trade_stock(self, comp, String(cmd["target_id"]), int(cmd["delta_pct"]))
		"HOSTILE_TAKEOVER":
			return FinanceSystem.cmd_hostile_takeover(self, comp, String(cmd["target_id"]))
		"INVEST_INDUSTRY":
			return IndustrySystem.cmd_invest_industry(self, comp, String(cmd["industry_id"]), int(cmd["step"]))
		"UPGRADE_INDUSTRY":
			return IndustrySystem.cmd_upgrade_industry(self, comp, String(cmd["industry_id"]))
		"RETROFIT_INDUSTRY":
			return IndustrySystem.cmd_retrofit_industry(self, comp, String(cmd["industry_id"]), String(cmd["target_kind"]))
		"FUND_INDUSTRY":
			return IndustrySystem.cmd_fund_industry(self, comp, String(cmd["kind"]))
		"REPAIR_TRACK":
			return BuildSystem.cmd_repair_track(self, comp, Vector2i(int(cmd["x"]), int(cmd["y"])))
		"COMPLETE_DRIVING_SESSION":
			return OpsSystem.cmd_complete_driving(self, comp, cmd)
		"RESOLVE_DILEMMA":
			return EventSystem.cmd_resolve_dilemma(self, comp, String(cmd["choice_id"]))
		"ADVANCE_ERA":
			if int(state["era"]) < 5:
				var next_e: int = int(state["era"]) + 1
				state["year"] = GameData.ERAS[next_e]["start_year"]
				CalendarSystem.advance_to_era(self, next_e)
				return {"ok": true, "message": "Advanced to %s!" % GameData.ERAS[next_e]["name"]}
			return {"ok": false, "message": "Already in final era"}
		_:
			return {"ok": false, "message": "Unknown command"}

func step_tick() -> void:
	if int(state["speed"]) == 0:
		return
	state["tick"] = int(state["tick"]) + 1
	OpsSystem.update_vehicles(self, 0.1)
	AiSystem.run_ai_competitors(self)
	if int(state["tick"]) % TICKS_PER_DAY == 0:
		CalendarSystem.on_new_day(self)

func save_to_file() -> Dictionary:
	var snap: Dictionary = state.duplicate(true)
	for c in snap["companies"]:
		var col: Color = c["color"]
		c["color"] = col.to_html()
	for r in snap["routes"]:
		var pts: Array = []
		for p in r["path"]:
			pts.append([p.x, p.y])
		r["path"] = pts
	snap["undo_stack"] = []
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		return {"ok": false, "message": "Failed to open save file"}
	f.store_string(JSON.stringify(snap))
	f.close()
	return {"ok": true, "message": "Game saved to local storage!"}

func load_from_file() -> Dictionary:
	if not FileAccess.file_exists(SAVE_PATH):
		return {"ok": false, "message": "No saved game found yet"}
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return {"ok": false, "message": "Failed to read save file"}
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if not (parsed is Dictionary):
		return {"ok": false, "message": "Corrupted save file"}
	var loaded: Dictionary = parsed
	for c in loaded["companies"]:
		c["color"] = Color(String(c["color"]))
	for r in loaded["routes"]:
		var pts: Array[Vector2] = []
		for p in r["path"]:
			pts.append(Vector2(float(p[0]), float(p[1])))
		r["path"] = pts
	state = loaded
	infra_version += 1
	world_rebuilt.emit()
	weather_changed.emit(String(state.get("weather", "clear")))
	return {"ok": true, "message": "Saved global empire loaded!"}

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

func get_valuation(comp: Dictionary) -> int:
	return FinanceSystem.get_valuation(self, comp)
