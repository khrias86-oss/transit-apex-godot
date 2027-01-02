class_name PressureSystem
extends RefCounted

# 중반 이후 압박 장치: 세기 계산, 경쟁사 정면 대결, 한곳에 몰린 짐의 운임 하락, 커진 회사 관리비.
# 모든 수치는 추후 모의 운영으로 다시 맞출 수 있게 이 파일 맨 위 상수에만 둔다.

const CHAPTER_LEVEL: Dictionary = {1: 0.0, 2: 0.5, 3: 1.0, 4: 1.25, 5: 1.5}
const DIFF_LEVEL: Dictionary = {"passive": 0.0, "balanced": 0.6, "aggressive": 1.0, "cutthroat": 1.4}
const WORTH_MIN: float = 2000000.0
const WORTH_MAX: float = 8000000.0

const CONTEST_PROB_PER_LEVEL: float = 0.30
const CONTEST_PROB_MAX: float = 0.50
const CONTEST_TOP_ROUTES: int = 5
const CONTEST_MAX_RIVALS: int = 2
const CONTEST_COOLDOWN_MONTHS: int = 24

const GLUT_TOWN_PAX_RATE: float = 0.05
const GLUT_TOWN_GOODS_RATE: float = 0.02
const GLUT_IND_BASE: float = 300.0
const GLUT_START_RATIO: float = 1.0
const GLUT_FULL_RATIO: float = 4.0
const GLUT_DROP_PER_LEVEL: float = 0.25
const GLUT_DROP_MAX: float = 0.35
const GLUT_NEWS_DROP: float = 0.15

const OVERHEAD_FREE_VEHICLES: int = 25
const OVERHEAD_PER_VEHICLE: float = 120.0
const OVERHEAD_EXPONENT: float = 0.5
const OVERHEAD_REV_CAP: float = 0.12

const FUND_WORTH_RATIO: float = 0.25
const FUND_COOLDOWN_MONTHS: int = 18
const FUND_GLOBAL_GAP_MONTHS: int = 3
const FUND_PCT_PER_LEVEL: float = 0.12
const FUND_PCT_MAX: float = 0.15
const FUND_PLAYER_STAKE_LIMIT: int = 50

const SHARE_MONTHS: int = 3


# 현재 회사 크기와 임무 장/자유 경영 난이도로 압박 세기를 구한다.
static func level(eng: TycoonEngine) -> float:
	var base: float = 0.0
	var m: Dictionary = MissionSystem.current(eng)
	if not m.is_empty():
		var chapter: int = clampi(int(m.get("chapter", 1)), 1, 5)
		base = float(CHAPTER_LEVEL.get(chapter, 0.0))
	else:
		var diff: String = String((eng.state.get("config", {}) as Dictionary).get("ai_difficulty", "balanced"))
		base = float(DIFF_LEVEL.get(diff, DIFF_LEVEL["balanced"]))
	if base <= 0.0:
		return 0.0
	var worth: float = float(eng.get_valuation(eng.get_player()))
	var scale: float = clampf((worth - WORTH_MIN) / (WORTH_MAX - WORTH_MIN), 0.0, 1.0)
	return base * scale


# 이번 달에 적용 중인 세기(달마다 on_month에서 state["pressure"]에 저장).
static func active_level(eng: TycoonEngine) -> float:
	return float(eng.state.get("pressure", 0.0))


# 달이 바뀔 때 세기를 새로 계산해 state["pressure"]에 두고, 관리비·포화·투자 유치·경쟁 지표를 갱신한다.
static func on_month(eng: TycoonEngine) -> void:
	var lvl: float = level(eng)
	eng.state["pressure"] = lvl
	_apply_overhead(eng, lvl)
	_roll_glut(eng, lvl)
	_roll_funding(eng, lvl)
	_roll_share(eng)
	_roll_lead(eng)


# 최근 석 달 수송 점유율(%). 경쟁사가 없으면 100, 석 달이 안 찼거나 옛 저장이면 0.
static func share_pct(eng: TycoonEngine) -> int:
	if _living_rivals(eng).is_empty():
		return 100
	return clampi(int(eng.state.get("share", 0)), 0, 100)


# 현재 임무(또는 자유 경영)에서 플레이어 가치가 모든 살아 있는 경쟁사보다 높은 연속 달수.
static func lead_months(eng: TycoonEngine) -> int:
	var mem: Dictionary = _mem(eng, false)
	if String(mem.get("lead_mission", "")) != _mission_key(eng):
		return 0
	return maxi(0, int(eng.state.get("lead", 0)))


static func _living_rivals(eng: TycoonEngine) -> Array:
	return (eng.state["companies"] as Array).filter(func(c: Dictionary) -> bool:
		return not bool(c.get("is_human", false)) and bool(c.get("active", false)) and String(c.get("acquired_by", "")) == "")


static func _mission_key(eng: TycoonEngine) -> String:
	var m: Dictionary = eng.state.get("mission", {})
	if m.is_empty():
		return ""
	return "%s:%d" % [String(m.get("id", "")), int(m.get("from", 0))]


# 달마다 회사별 수송 증가량을 쌓고, 최근 석 달 합에서 플레이어 점유율(%)을 계산한다.
static func _roll_share(eng: TycoonEngine) -> void:
	var mem: Dictionary = _mem(eng, true)
	var prev_deliv: Dictionary = mem.get_or_add("share_prev", {})
	var history: Array = mem.get_or_add("share_months", [])
	var row: Dictionary = {}
	for c: Dictionary in eng.state["companies"]:
		var cid: String = String(c["id"])
		var cur: int = int(c.get("lifetime_delivered", 0))
		var prev: int = int(prev_deliv.get(cid, 0))
		row[cid] = maxi(0, cur - prev)
		prev_deliv[cid] = cur
	history.append(row)
	while history.size() > SHARE_MONTHS:
		history.remove_at(0)
	mem["share_prev"] = prev_deliv
	mem["share_months"] = history
	var share: int = 0
	if _living_rivals(eng).is_empty():
		share = 100
	elif history.size() >= SHARE_MONTHS:
		var total: int = 0
		var mine: int = 0
		for mrow: Dictionary in history:
			for cid: String in mrow:
				var amt: int = int(mrow[cid])
				total += amt
				if cid == "player":
					mine += amt
		if total > 0:
			share = clampi(roundi(float(mine) * 100.0 / float(total)), 0, 100)
	eng.state["share"] = share


# 임무가 바뀌거나 이어 가면 0부터 다시 세고, 모든 살아 있는 경쟁사보다 가치가 높을 때만 1씩 늘린다.
static func _roll_lead(eng: TycoonEngine) -> void:
	var mem: Dictionary = _mem(eng, true)
	var mkey: String = _mission_key(eng)
	var streak: int = maxi(0, int(eng.state.get("lead", 0))) if String(mem.get("lead_mission", "")) == mkey else 0
	mem["lead_mission"] = mkey
	var me: Dictionary = eng.get_player()
	var leading: bool = not me.is_empty() and bool(me.get("active", false))
	if leading:
		var my_worth: int = eng.get_valuation(me)
		for c: Dictionary in _living_rivals(eng):
			if my_worth <= eng.get_valuation(c):
				leading = false
				break
	eng.state["lead"] = streak + 1 if leading else 0


# 플레이어 차량이 기준 대수를 넘을 때 붙는 달 관리비(지난달 수입 상한 적용).
static func monthly_overhead(eng: TycoonEngine, lvl: float, last_rev: int) -> int:
	if lvl <= 0.0 or last_rev <= 0:
		return 0
	var count: int = 0
	for v: Dictionary in eng.state["vehicles"]:
		if v["owner_id"] == "player":
			count += 1
	var excess: int = count - OVERHEAD_FREE_VEHICLES
	if excess <= 0:
		return 0
	var raw: float = float(excess) * OVERHEAD_PER_VEHICLE * lvl * pow(float(excess), OVERHEAD_EXPONENT)
	var cap: float = float(last_rev) * OVERHEAD_REV_CAP
	return int(minf(raw, cap))


static func _apply_overhead(eng: TycoonEngine, lvl: float) -> void:
	if lvl <= 0.0:
		return
	var me: Dictionary = eng.get_player()
	if me.is_empty() or not bool(me.get("active", false)):
		return
	var report: Dictionary = me.get("report", {})
	if report.is_empty():
		return
	var overhead: int = monthly_overhead(eng, lvl, int(report.get("rev", 0)))
	if overhead <= 0:
		return
	me["cash"] = int(me["cash"]) - overhead
	report["run"] = int(report.get("run", 0)) + overhead
	report["net"] = int(report.get("net", 0)) - overhead
	me["quarterly_profit"] = int(me["quarterly_profit"]) - overhead
	me["credit_rating"] = FinanceSystem.credit_rating(eng, me)
	var worth_log: Array = me.get("worth_history", [])
	if not worth_log.is_empty():
		worth_log[worth_log.size() - 1] = eng.get_valuation(me)


# 뒤처진 경쟁사의 투자 유치. 세기 > 0일 때 플레이어 가치 25% 미만인 회사에 18개월 쿨다운·석 달 1사 제한으로 현금을 지원한다.
static func _roll_funding(eng: TycoonEngine, lvl: float) -> void:
	if lvl <= 0.0:
		return
	var me: Dictionary = eng.get_player()
	if me.is_empty() or not bool(me.get("active", false)):
		return
	var player_worth: int = eng.get_valuation(me)
	if player_worth <= 0:
		return
	var mem: Dictionary = _mem(eng, false)
	var now_month: int = Ext.month_no(eng)
	if mem.has("fund_last_month") and now_month - int(mem["fund_last_month"]) < FUND_GLOBAL_GAP_MONTHS:
		return
	var fund_at: Dictionary = mem.get("fund_at", {})
	var cutoff: float = float(player_worth) * FUND_WORTH_RATIO
	var pick: Dictionary = {}
	var pick_worth: int = 0
	for c: Dictionary in _living_rivals(eng):
		var cid: String = String(c["id"])
		# 플레이어가 절반 넘게 지분을 가진 회사는 인수 직전 상태이므로 지원하지 않는다
		if int((c.get("shareholders", {}) as Dictionary).get("player", 0)) > FUND_PLAYER_STAKE_LIMIT:
			continue
		if fund_at.has(cid) and now_month - int(fund_at[cid]) < FUND_COOLDOWN_MONTHS:
			continue
		var rworth: int = eng.get_valuation(c)
		if float(rworth) >= cutoff:
			continue
		if pick.is_empty() or rworth < pick_worth or (rworth == pick_worth and cid < String(pick["id"])):
			pick = c
			pick_worth = rworth
	if pick.is_empty():
		return
	var pct: float = minf(FUND_PCT_MAX, FUND_PCT_PER_LEVEL * lvl)
	var amount: int = roundi(float(player_worth) * pct)
	if amount <= 0:
		return
	pick["cash"] = int(pick["cash"]) + amount
	pick["credit_rating"] = FinanceSystem.credit_rating(eng, pick)
	var worth_log: Array = pick.get("worth_history", [])
	if not worth_log.is_empty():
		worth_log[worth_log.size() - 1] = eng.get_valuation(pick)
	var wmem: Dictionary = _mem(eng, true)
	wmem["fund_last_month"] = now_month
	var wfund_at: Dictionary = wmem.get_or_add("fund_at", {})
	wfund_at[String(pick["id"])] = now_month
	eng._push_news("NEWS_RIVAL_FUNDED", ["@" + String(pick["name"])], "rival")


# 플레이어가 화물을 내릴 때 이번 달 해당 곳·화물의 배달량을 누적한다.
static func record_delivery(eng: TycoonEngine, comp: Dictionary, st: Dictionary, cargo_id: String, qty: int) -> void:
	if not bool(comp.get("is_human", false)) or qty <= 0:
		return
	var places: Array = _delivery_places(eng, st, cargo_id)
	if places.is_empty():
		return
	var mem: Dictionary = _mem(eng, true)
	var deliv: Dictionary = mem.get_or_add("month_deliv", {})
	var share: float = float(qty) / float(places.size())
	for p: Dictionary in places:
		var key: String = "%s/%s" % [String(p["id"]), cargo_id]
		deliv[key] = float(deliv.get(key, 0.0)) + share


# 역 도착 시 적용되는 포화 운임 배율(실제 운임과 견적이 같은 state["glut"] 값을 쓴다).
static func glut_mult(eng: TycoonEngine, st: Dictionary, cargo_id: String) -> float:
	var glut: Dictionary = eng.state.get("glut", {})
	if glut.is_empty():
		return 1.0
	var mult: float = 1.0
	for p: Dictionary in _delivery_places(eng, st, cargo_id):
		mult = minf(mult, float(glut.get("%s/%s" % [String(p["id"]), cargo_id], 1.0)))
	return mult


# 견적용 포화 운임 배율. 해당 칸에 역이 있으면 그 역을, 없으면 새 역 자리 기준으로 같은 배율을 구한다.
static func glut_mult_at(eng: TycoonEngine, dest: Vector2i, cargo_id: String) -> float:
	var glut: Dictionary = eng.state.get("glut", {})
	if glut.is_empty() or not BuildSystem._on_map(eng, dest):
		return 1.0
	var sid: String = String(eng.tile_at(dest).get("station_id", ""))
	if sid != "":
		var st: Dictionary = eng._find_station(sid)
		if not st.is_empty():
			return glut_mult(eng, st, cargo_id)
	var mult: float = 1.0
	for p: Dictionary in _delivery_places_at(eng, dest, cargo_id):
		mult = minf(mult, float(glut.get("%s/%s" % [String(p["id"]), cargo_id], 1.0)))
	return mult


static func _roll_glut(eng: TycoonEngine, lvl: float) -> void:
	var mem: Dictionary = _mem(eng, false)
	var deliv: Dictionary = mem.get("month_deliv", {})
	var next_glut: Dictionary = {}
	if lvl > 0.0 and not deliv.is_empty():
		var max_drop: float = minf(GLUT_DROP_MAX, GLUT_DROP_PER_LEVEL * lvl)
		var keys: Array = deliv.keys()
		keys.sort()
		for key: String in keys:
			var parts: PackedStringArray = key.split("/", false, 1)
			if parts.size() != 2:
				continue
			var place_id: String = parts[0]
			var cargo_id: String = parts[1]
			var quota: float = _glut_quota(eng, place_id, cargo_id)
			if quota <= 0.0:
				continue
			var ratio: float = float(deliv[key]) / quota
			if ratio <= GLUT_START_RATIO:
				continue
			var t: float = clampf((ratio - GLUT_START_RATIO) / (GLUT_FULL_RATIO - GLUT_START_RATIO), 0.0, 1.0)
			var drop: float = max_drop * t
			if drop <= 0.0:
				continue
			next_glut[key] = 1.0 - drop
			if drop > GLUT_NEWS_DROP:
				var notified: Dictionary = _mem(eng, true).get_or_add("glut_notified", {})
				if not notified.has(key):
					notified[key] = true
					var place_name: String = _place_name_key(eng, place_id)
					if place_name != "" and GameData.CARGOS.has(cargo_id):
						eng._push_news("NEWS_GLUT", ["@" + place_name, "@" + String(GameData.CARGOS[cargo_id]["name"])], "market")
	eng.state["glut"] = next_glut
	if mem.has("month_deliv"):
		mem["month_deliv"] = {}


static func _glut_quota(eng: TycoonEngine, place_id: String, cargo_id: String) -> float:
	for town: Dictionary in eng.state["towns"]:
		if String(town["id"]) == place_id:
			var rate: float = GLUT_TOWN_PAX_RATE if (cargo_id == "passengers" or cargo_id == "mail") else GLUT_TOWN_GOODS_RATE
			return maxf(1.0, float(town["population"]) * rate)
	for ind: Dictionary in eng.state["industries"]:
		if String(ind["id"]) == place_id:
			return GLUT_IND_BASE * float(maxi(1, int(ind.get("level", 1))))
	return 0.0


static func _place_name_key(eng: TycoonEngine, place_id: String) -> String:
	for town: Dictionary in eng.state["towns"]:
		if String(town["id"]) == place_id:
			return String(town["name"])
	for ind: Dictionary in eng.state["industries"]:
		if String(ind["id"]) == place_id:
			return String(GameData.INDUSTRIES[ind["kind"]]["name"])
	return ""


static func _delivery_places(eng: TycoonEngine, st: Dictionary, cargo_id: String) -> Array:
	var out: Array = []
	for ind: Dictionary in eng.state["industries"]:
		if (ind["accepts"] as Array).has(cargo_id) and Hub.reaches(eng, st, Vector2(int(ind["x"]), int(ind["y"]))):
			out.append({"id": String(ind["id"]), "kind": "industry"})
	if GameData.accepted_by_towns(Lands.world(eng)).has(cargo_id):
		var whole: Array = Hub.whole(eng, st)
		for town: Dictionary in eng.state["towns"]:
			var tid: String = String(town["id"])
			if whole.any(func(s: Dictionary) -> bool: return (s.get("cover", {}) as Dictionary).has(tid)):
				out.append({"id": tid, "kind": "town"})
	return out


static func _delivery_places_at(eng: TycoonEngine, dest: Vector2i, cargo_id: String) -> Array:
	var reaches: Array = [3, 4]
	if String(eng.tile_at(dest).get("terrain", "")) == "coast" and LinePlanner.is_big(eng):
		reaches.append(7)
	var town_ok: bool = GameData.accepted_by_towns(Lands.world(eng)).has(cargo_id)
	var width: int = int(eng.state["width"])
	for r: int in reaches:
		var out: Array = []
		for ind: Dictionary in eng.state["industries"]:
			if (ind["accepts"] as Array).has(cargo_id) and Vector2(int(ind["x"]), int(ind["y"])).distance_to(Vector2(dest)) <= float(r) + 0.6:
				out.append({"id": String(ind["id"]), "kind": "industry"})
		if town_ok:
			for town: Dictionary in eng.state["towns"]:
				if TownSystem.cover(town, [dest], float(r), width) > 0.0:
					out.append({"id": String(town["id"]), "kind": "town"})
		if not out.is_empty():
			return out
	return []


# 경쟁사가 새 노선을 열 때 정면 대결 대상을 고른다. 세기 0이면 난수를 쓰지 않고 빈 사전을 돌려준다.
static func pick_contest(eng: TycoonEngine, comp: Dictionary, mode: String) -> Dictionary:
	var lvl: float = active_level(eng)
	if lvl <= 0.0:
		return {}
	var prob: float = minf(CONTEST_PROB_MAX, CONTEST_PROB_PER_LEVEL * lvl)
	if eng.rng.randf() >= prob:
		return {}
	var top: Array = _top_player_routes(eng)
	if top.is_empty():
		return {}
	var mem: Dictionary = _mem(eng, false)
	var cooldowns: Dictionary = mem.get("contest_at", {})
	var now_month: int = Ext.month_no(eng)
	var world: String = Lands.world(eng)
	var era: int = int(eng.state["era"])
	var candidates: Array = []
	for r: Dictionary in top:
		var ids: Array = r.get("station_ids", [])
		if ids.size() < 2:
			continue
		var st_a: Dictionary = eng._find_station(String(ids[0]))
		var st_b: Dictionary = eng._find_station(String(ids[ids.size() - 1]))
		if st_a.is_empty() or st_b.is_empty():
			continue
		var pa: Dictionary = _station_place(eng, st_a)
		var pb: Dictionary = _station_place(eng, st_b)
		if pa.is_empty() or pb.is_empty() or pa["id"] == pb["id"]:
			continue
		var pair_key: String = _pair_key(String(pa["id"]), String(pb["id"]))
		if cooldowns.has(pair_key) and now_month - int(cooldowns[pair_key]) < CONTEST_COOLDOWN_MONTHS:
			continue
		var rivals: Dictionary = _rivals_linking(eng, pa, pb)
		if rivals.has(comp["id"]) or rivals.size() >= CONTEST_MAX_RIVALS:
			continue
		var cmode: String = _choose_contest_mode(eng, comp, mode, String(r["mode"]), pa, pb, era, world)
		if cmode == "":
			continue
		candidates.append({
			"route_id": String(r["id"]),
			"pair_key": pair_key,
			"mode": cmode,
			"a": pa["pos"],
			"b": pb["pos"],
			"name_a": String(pa["name_key"]),
			"name_b": String(pb["name_key"])
		})
	if candidates.is_empty():
		return {}
	return candidates[eng.rng.randi_range(0, candidates.size() - 1)]


# 정면 대결 노선을 실제로 지었을 때 24개월 쿨다운을 기록하고 소식을 띄운다.
static func on_contest_built(eng: TycoonEngine, comp: Dictionary, contest: Dictionary) -> void:
	var mem: Dictionary = _mem(eng, true)
	var cooldowns: Dictionary = mem.get_or_add("contest_at", {})
	cooldowns[String(contest["pair_key"])] = Ext.month_no(eng)
	var line_name: String = "%s–%s" % [Names.t(String(contest["name_a"])), Names.t(String(contest["name_b"]))]
	eng._push_news("NEWS_RIVAL_CONTEST", ["@" + String(comp["name"]), line_name], "rival")


static func _top_player_routes(eng: TycoonEngine) -> Array:
	var mine: Array = []
	for r: Dictionary in eng.state["routes"]:
		if r["owner_id"] == "player" and int(r.get("last_rev", 0)) > 0:
			mine.append(r)
	mine.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		var rx: int = int(x.get("last_rev", 0))
		var ry: int = int(y.get("last_rev", 0))
		return rx > ry if rx != ry else String(x["id"]) < String(y["id"]))
	return mine.slice(0, CONTEST_TOP_ROUTES)


static func _choose_contest_mode(eng: TycoonEngine, comp: Dictionary, mode: String, player_mode: String, pa: Dictionary, pb: Dictionary, era: int, world: String) -> String:
	var cmode: String = mode
	if player_mode == "sea":
		cmode = "sea"
	elif cmode == "air" and (pa["kind"] == "industry" or pb["kind"] == "industry"):
		cmode = player_mode
	if not Trials.banned(eng, comp["id"], cmode) and not GameData.get_available_vehicles(cmode, era, world).is_empty():
		return cmode
	if not Trials.banned(eng, comp["id"], player_mode) and not GameData.get_available_vehicles(player_mode, era, world).is_empty():
		return player_mode
	return ""


# 역이 대표하는 도시 또는 공장 하나를 찾는다(닿는 곳 중 역 중심과 가장 가까운 곳).
static func _station_place(eng: TycoonEngine, st: Dictionary) -> Dictionary:
	var here := Vector2(int(st["x"]), int(st["y"]))
	var best: Dictionary = {}
	var best_d: float = INF
	var whole: Array = Hub.whole(eng, st)
	for town: Dictionary in eng.state["towns"]:
		var tid: String = String(town["id"])
		if whole.any(func(s: Dictionary) -> bool: return (s.get("cover", {}) as Dictionary).has(tid)):
			var d: float = here.distance_to(Vector2(int(town["x"]), int(town["y"])))
			if d < best_d or (d == best_d and (best.is_empty() or tid < String(best["id"]))):
				best_d = d
				best = {"id": tid, "kind": "town", "pos": Vector2i(int(town["x"]), int(town["y"])), "name_key": String(town["name"])}
	for ind: Dictionary in eng.state["industries"]:
		if Hub.reaches(eng, st, Vector2(int(ind["x"]), int(ind["y"]))):
			var iid: String = String(ind["id"])
			var d: float = here.distance_to(Vector2(int(ind["x"]), int(ind["y"])))
			if d < best_d or (d == best_d and (best.is_empty() or iid < String(best["id"]))):
				best_d = d
				best = {"id": iid, "kind": "industry", "pos": Vector2i(int(ind["x"]), int(ind["y"])), "name_key": String(GameData.INDUSTRIES[ind["kind"]]["name"])}
	return best


static func _station_touches_place(eng: TycoonEngine, st: Dictionary, place: Dictionary) -> bool:
	if place["kind"] == "town":
		var tid: String = String(place["id"])
		return Hub.whole(eng, st).any(func(s: Dictionary) -> bool: return (s.get("cover", {}) as Dictionary).has(tid))
	return Hub.reaches(eng, st, Vector2(place["pos"]))


static func _rivals_linking(eng: TycoonEngine, pa: Dictionary, pb: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for r: Dictionary in eng.state["routes"]:
		if r["owner_id"] == "player":
			continue
		var has_a: bool = false
		var has_b: bool = false
		for sid: String in r.get("station_ids", []):
			var st: Dictionary = eng._find_station(sid)
			if st.is_empty():
				continue
			if _station_touches_place(eng, st, pa):
				has_a = true
			if _station_touches_place(eng, st, pb):
				has_b = true
		if has_a and has_b:
			out[r["owner_id"]] = true
	return out


static func _pair_key(a: String, b: String) -> String:
	return "%s|%s" % [a, b] if a <= b else "%s|%s" % [b, a]


static func _mem(eng: TycoonEngine, create: bool) -> Dictionary:
	var ext: Dictionary = eng.state.get("ext", {})
	if not ext.has("pressure"):
		if not create:
			return {}
		if not eng.state.has("ext"):
			eng.state["ext"] = ext
		ext["pressure"] = {}
	return ext["pressure"]
