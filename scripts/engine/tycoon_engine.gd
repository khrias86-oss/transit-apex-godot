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
signal routes_changed
signal goal_completed(goal: Dictionary)
signal mission_step(info: Dictionary)
signal mission_done(info: Dictionary)
signal game_ended(info: Dictionary)
signal month_passed

const TICKS_PER_DAY: int = 10
const DAYS_PER_MONTH: int = 30
const SAVE_PATH: String = "user://transit_apex.save"
const AUTOSAVE_PATH: String = "user://transit_apex_auto.save"
const LEGACY_SAVE_PATH: String = "user://transit_apex_save.json"

var state: Dictionary = {}
var rng := RandomNumberGenerator.new()
var infra_version: int = 0
var track_worth: Dictionary = {}  # 회사 -> 깔아 둔 길의 값(길이 바뀌면 다시 센다)
var water_size := PackedInt32Array()   # 물웅덩이 넓이 표(WorldGen.open_water)

# 선로 점유(저장하지 않고 차량 기록에서 다시 만든다). traffic.gd 참고
var occ_body: Dictionary = {}
var occ_run: Dictionary = {}
var crossings: Dictionary = {}    # 건널목 칸 번호(crossings.gd)
var crossing_version: int = -1
var crossing_near: Dictionary = {}   # 선로가 치우쳐 지나는 쪽의 찻길 칸 → 건널목 칸
var shut: Dictionary = {}         # 지금 닫힌 건널목
var occ_plat: Dictionary = {}  # 역 id -> {차량 id: 승강장 번호}

var wishes: Dictionary = {}     # 칸 -> 다음 차례를 맡은 차량 id

var _index_dirty: bool = true
var _station_index: Dictionary = {}
var _route_index: Dictionary = {}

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
		"company_name": String(partial.get("company_name", "Newway Transport")),
		"mission": String(partial.get("mission", "")),
		"perks": (partial.get("perks", []) as Array).duplicate()
	}
	rng.seed = cfg["seed"]
	var start_era: int = cfg["start_era"]
	var start_year: int = GameData.ERAS[start_era]["start_year"]

	var market_mult: Dictionary = {}
	for cid in GameData.CARGOS.keys():
		market_mult[cid] = 1.0

	var companies: Array[Dictionary] = [
		make_company("player", cfg["company_name"], Color("#0ea5e9"), true, "", "", 720000 + (start_era - 1) * 220000)
	]
	for i in range(int(cfg["ai_count"])):
		var preset: Dictionary = GameData.AI_PRESETS[i]
		companies.append(make_company("ai_%d" % (i + 1), preset["name"], preset["color"], false, preset["persona"], cfg["ai_difficulty"], 680000 + (start_era - 1) * 200000))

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
		"modifiers": [],
		"goal_index": 0,
		"game_over": {},
		"driving": {},
		"ext": {},
		"next_id": 100
	}

	mark_index_dirty()
	water_size = PackedInt32Array()
	occ_body.clear()
	crossing_version = -1
	shut.clear()
	occ_run.clear()
	occ_plat.clear()
	wishes.clear()
	track_worth = {}
	WorldGen.generate_world(self)
	MissionSystem.begin(self)
	_push_news("NEWS_WELCOME", [], "era")
	world_rebuilt.emit()

# 새 회사 사전을 만든다. Carry 등 외부 시스템에서도 같은 형식으로 경쟁사를 추가할 수 있게 공개한다.
func make_company(id: String, cname: String, col: Color, is_human: bool, persona: String, diff: String, start_cash: int) -> Dictionary:
	return {
		"id": id,
		"name": cname,
		"color": col,
		"is_human": is_human,
		"persona": persona,
		"difficulty": diff,
		"cash": start_cash,
		"loan": 200000,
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
		"acquired_by": "",
		"red_months": 0,
		"report": {},
		"worth_history": [],
		"vehicles_bought": 0,
		"freight_delivered": 0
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


# ===== 명령 버스 =====
# 게임 상태는 이 함수로만 바뀐다. actor는 호출한 쪽의 신원이고, 명령 안의 값으로 바꿀 수 없다.
func dispatch(cmd: Dictionary, actor: String = "player") -> Dictionary:
	if cmd.has("company_id") and String(cmd["company_id"]) != actor:
		return Msg.fail("ERR_IDENTITY")
	var comp: Dictionary = get_company(actor)
	if comp.is_empty() or not comp["active"]:
		return Msg.fail("ERR_INVALID_COMPANY")
	var checked: Dictionary = CommandSchema.check(cmd, int(state["width"]), int(state["height"]))
	if not checked["ok"]:
		return checked
	var kind: String = String(checked["clean"].get("mode", {"rail": "rail", "road": "road", "port": "sea", "airport": "air", "hyperloop": "hyperloop"}.get(checked["clean"].get("kind", ""), "")))
	if kind != "" and Trials.banned(self, actor, kind):
		return Msg.fail("ERR_BANNED")
	var res: Dictionary = _execute(comp, checked["clean"])
	DriveSystem.check(self)
	return res


func _execute(comp: Dictionary, cmd: Dictionary) -> Dictionary:
	match String(cmd["type"]):
		"SET_SPEED":
			state["speed"] = cmd["speed"]
			return Msg.ok("MSG_SPEED", [cmd["speed"]])
		"BUILD_PATH":
			return BuildSystem.cmd_build_path(self, comp, cmd)
		"BUILD_STATION":
			return BuildSystem.cmd_build_station(self, comp, cmd)
		"ADD_PLATFORM":
			return BuildSystem.cmd_add_platform(self, comp, cmd["station_id"])
		"BULLDOZE":
			return BuildSystem.cmd_bulldoze(self, comp, Vector2i(cmd["x"], cmd["y"]))
		"UNDO":
			return BuildSystem.cmd_undo(self, comp)
		"REPAIR_TRACK":
			return BuildSystem.cmd_repair_track(self, comp, Vector2i(cmd["x"], cmd["y"]))
		"BUILD_LINE":
			return LinePlanner.cmd_build_line(self, comp, cmd)
		"CREATE_ROUTE":
			return RouteSystem.cmd_create_route(self, comp, cmd)
		"DELETE_ROUTE":
			return RouteSystem.cmd_delete_route(self, comp, cmd["route_id"])
		"NEXT_MISSION":
			return Carry.cmd_next(self, comp, cmd["mission"])
		"ADD_LOOP":
			return BuildSystem.cmd_add_loop(self, comp, cmd["route_id"])
		"DOUBLE_LINE":
			return BuildSystem.cmd_double_line(self, comp, cmd["route_id"])
		"SET_WAIT_FULL":
			return RouteSystem.cmd_set_wait_full(self, comp, cmd["route_id"], cmd["on"])
		"BUY_VEHICLE":
			return OpsSystem.cmd_buy_vehicle(self, comp, cmd["route_id"], cmd["spec_id"], int(cmd.get("cars", 0)))
		"SELL_VEHICLE":
			return OpsSystem.cmd_sell_vehicle(self, comp, cmd["vehicle_id"])
		"TRAIN_BACK":
			return Unstick.cmd_back(self, comp, cmd["vehicle_id"])
		"TRAIN_HOME":
			return Unstick.cmd_home(self, comp, cmd["vehicle_id"])
		"LINE_RENEW":
			return Renew.cmd_line(self, comp, cmd["route_id"], cmd["spec_id"], int(cmd.get("cars", 0)))
		"LINE_HOME":
			return Unstick.cmd_line(self, comp, cmd["route_id"])
		"START_DRIVING":
			return DriveSystem.cmd_start(self, comp, cmd["vehicle_id"])
		"DRIVE_CONTROL":
			return DriveSystem.cmd_control(self, comp, cmd["throttle"], cmd["brake"])
		"STOP_DRIVING":
			return DriveSystem.cmd_stop(self, comp)
		"TAKE_LOAN":
			return FinanceSystem.cmd_take_loan(self, comp, cmd["amount"])
		"REPAY_LOAN":
			return FinanceSystem.cmd_repay_loan(self, comp, cmd["amount"])
		"ISSUE_BOND":
			return FinanceSystem.cmd_issue_bond(self, comp, cmd["principal"])
		"SET_DIVIDEND":
			return FinanceSystem.cmd_set_dividend(self, comp, cmd["rate"])
		"LAUNCH_IPO":
			return FinanceSystem.cmd_launch_ipo(self, comp, cmd["float_pct"])
		"SECONDARY_OFFERING":
			return FinanceSystem.cmd_secondary_offering(self, comp, cmd["percent"])
		"BUYBACK_SHARES":
			return FinanceSystem.cmd_buyback(self, comp, cmd["percent"])
		"TRADE_STOCK":
			return FinanceSystem.cmd_trade_stock(self, comp, cmd["target_id"], cmd["delta_pct"])
		"HOSTILE_TAKEOVER":
			return FinanceSystem.cmd_hostile_takeover(self, comp, cmd["target_id"])
		"INVEST_TECH":
			return PlantTech.cmd_invest(self, comp, cmd["industry_id"])
		"INVEST_INDUSTRY":
			return IndustrySystem.cmd_invest_industry(self, comp, cmd["industry_id"], cmd["step"])
		"UPGRADE_INDUSTRY":
			return IndustrySystem.cmd_upgrade_industry(self, comp, cmd["industry_id"])
		"RETROFIT_INDUSTRY":
			return IndustrySystem.cmd_retrofit_industry(self, comp, cmd["industry_id"], cmd["target_kind"])
		"FUND_INDUSTRY":
			return IndustrySystem.cmd_fund_industry(self, comp, cmd)
		"RESOLVE_DILEMMA":
			return EventSystem.cmd_resolve_dilemma(self, comp, cmd["choice_id"])
		"ADVANCE_ERA":
			return CalendarSystem.cmd_advance_era(self)
	return Ext.handle(self, comp, cmd)


# ===== 시뮬레이션 한 틱 =====
func step_tick() -> void:
	if int(state["speed"]) == 0 or not (state["game_over"] as Dictionary).is_empty():
		return
	state["tick"] = int(state["tick"]) + 1
	OpsSystem.update_vehicles(self, 0.1)
	AiSystem.run(self)
	if int(state["tick"]) % TICKS_PER_DAY == 0:
		CalendarSystem.on_new_day(self)
		DriveSystem.check(self)


# ===== 저장 =====
func save_to_file(path: String = SAVE_PATH) -> Dictionary:
	return SaveCodec.write(self, path)


func load_from_file(path: String = SAVE_PATH) -> Dictionary:
	return SaveCodec.read(self, path)


# 결정성 확인용 상태 요약. 화면 속도와 되돌리기 목록은 결과에 영향을 주지 않아 뺀다.
func state_hash() -> String:
	var view: Dictionary = state.duplicate()
	view.erase("speed")
	view.erase("undo_stack")
	view["rng_state"] = str(rng.state)
	return var_to_str(view).sha256_text()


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

func tile_at(p: Vector2i) -> Dictionary:
	return state["tiles"][p.y * int(state["width"]) + p.x]


# 역·노선은 매 틱 여러 번 찾으므로 색인을 두고, 목록이 바뀌면 다시 만든다.
func mark_index_dirty() -> void:
	_index_dirty = true


func _refresh_index() -> void:
	_station_index.clear()
	_route_index.clear()
	for s: Dictionary in state["stations"]:
		_station_index[s["id"]] = s
	for r: Dictionary in state["routes"]:
		_route_index[r["id"]] = r
	_index_dirty = false


# 선로·역이 바뀐 뒤 한 번 부른다. 화면은 신호를 받아 바뀐 곳만 다시 그린다.
func notify_infra_changed(company_id: String = "") -> void:
	RouteSystem.refresh(self, company_id)
	infra_version += 1
	infra_changed.emit()


func notify_routes_changed() -> void:
	infra_version += 1
	routes_changed.emit()


func _find_station(sid: String) -> Dictionary:
	if _index_dirty:
		_refresh_index()
	return _station_index.get(sid, {})


func _find_route(rid: String) -> Dictionary:
	if _index_dirty:
		_refresh_index()
	return _route_index.get(rid, {})


func _find_industry(iid: String) -> Dictionary:
	for i: Dictionary in state["industries"]:
		if i["id"] == iid:
			return i
	return {}


func _push_news(code: String, args: Array = [], cat: String = "info") -> void:
	var item: Dictionary = {"date": "%d.%02d" % [state["year"], state["month"]], "code": code, "args": args, "cat": cat}
	state["news"].push_front(item)
	if (state["news"] as Array).size() > 30:
		state["news"].pop_back()
	news_posted.emit(item)

func get_valuation(comp: Dictionary) -> int:
	return FinanceSystem.get_valuation(self, comp)
