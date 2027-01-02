class_name Carry
extends RefCounted

# 한 임무를 마친 회사로 다음 임무를 잇는다. 노선, 차량, 돈, 도시가 그대로 남고, 과제는 지금 회사의 힘에 맞춰 더 높아진다.
#  - 쌓이는 과제(수송량, 무역 등)는 다음 임무를 시작한 때부터 새로 센다.
#  - 그때그때의 과제(한 달 순이익, 노선 수 등)는 지금보다 더 높은 값을 준다.

const MAX_RIVALS: int = 3
# 장별 새 경쟁사의 초기 기업가치 비율(플레이어 가치 대비: 1장 50%, 2장 60%, 3장 70%, 4장 80%, 5장 90%)
const RIVAL_RATIO: Array[float] = [0.5, 0.6, 0.7, 0.8, 0.9]
const SUMS: Array = ["delivered", "freight", "cargo", "mode", "trade_done", "survive", "stock_profit", "goods_profit"]
const GROW: Dictionary = {"net_month": 1.3, "worth": 1.5, "fleet": 1.35, "trains": 1.2, "double": 1.12, "city": 1.15, "tunnels": 1.25, "bridges": 1.25, "track": 1.3, "highway": 1.3, "fastrail": 1.3, "hsr": 1.3, "electric": 1.15, "stations": 1.3, "bank_deposits": 1.5}
const STEP: Dictionary = {"lines": 2, "towns": 2, "airports": 2, "supplied": 2, "takeover": 1, "chain": 1, "plants": 1, "rnd": 1, "techs": 2, "staff": 1}
const SHARE_STEP: int = 5
const SHARE_MAX: int = 75
const LEAD_MAX: int = 24


# 이 세상에서 그대로 이어 갈 수 있는가. 달이나 화성으로 떠나는 편처럼 세상이 다르면 새로 시작한다
static func can(eng: TycoonEngine, m: Dictionary) -> bool:
	if m.is_empty() or eng.state.is_empty() or not (eng.state["game_over"] as Dictionary).is_empty():
		return false
	if Trials.number(String(m["id"])) > 0 or String(Lands.LIST[m["map"]]["world"]) != Lands.world(eng):
		return false
	var now: Dictionary = eng.state.get("mission", {})
	if not now.is_empty() and now["medal"] == "":
		return false
	if int(m["era"]) < int(eng.state["era"]):
		return false
	var will_expand: bool = Campaign.uses_continents(m) and Continents.can_expand(eng)
	for g: Array in m["goals"]:
		if g[0] == "mode" and g[2] in ["sea", "air"] and not will_expand and (eng.state["stations"] as Array).filter(func(s: Dictionary) -> bool: return s["owner_id"] == "player" and s["kind"] == ("port" if g[2] == "sea" else "airport")).size() < 2 and AiSystem.rank_pairs(eng, "player", g[2]).is_empty():
			return false
	return true


static func cmd_next(eng: TycoonEngine, comp: Dictionary, id: String) -> Dictionary:
	var m: Dictionary = Campaign.find(id)
	if comp["id"] != "player" or not can(eng, m):
		return Msg.fail("ERR_CANT_CARRY")
	if int(m["era"]) > int(eng.state["era"]):
		eng.state["year"] = maxi(int(eng.state["year"]), int(GameData.ERAS[int(m["era"])]["start_year"]))
		for e: int in range(int(eng.state["era"]) + 1, int(m["era"]) + 1):
			CalendarSystem.advance_to_era(eng, e)
	# 2막→3막으로 이어 갈 때 세계를 300×300 네 대륙으로 한 번만 넓힌다
	if Campaign.uses_continents(m) and Continents.can_expand(eng):
		Continents.expand(eng)
	# 새 과제에 쓰라고 투자금을 조금 보탠다. 번 돈은 그대로 남는다
	comp["cash"] += int(float(m["cash"]) * 0.3)
	# 새 편에 맞춰 경쟁사를 보충한 뒤 과제를 계산해야 인수 과제 등이 정확해진다
	_sync_rivals(eng, m)
	var goals: Array = raised(eng, m)
	# 필요한 짐을 내는 공장이 이 땅에 없으면 하나 들어선다
	for g: Array in goals:
		if g[0] == "cargo":
			_ensure_source(eng, String(g[2]))
	var base: Array = goals.map(func(g: Array) -> int: return GoalSystem.measure(eng, g[0], _arg(g)) if SUMS.has(g[0]) else 0)
	eng.state["mission"] = {"id": id, "done": [], "medal": "", "months": 0, "from": Ext.month_no(eng), "goals": goals, "base": base}
	MissionSystem.apply_rules(eng, m)
	eng.state["undo_stack"] = []
	eng.structures_changed.emit()
	return Msg.ok("MSG_CARRIED", ["@" + String(comp["name"])], {"mission": id})


static func _living_rivals(eng: TycoonEngine) -> Array:
	return (eng.state["companies"] as Array).filter(func(c: Dictionary) -> bool:
		return not c["is_human"] and bool(c["active"]) and String(c.get("acquired_by", "")) == "")


# 다음 편에서 요구하는 경쟁사 수와 난이도를 맞춘다(살아 있는 경쟁사는 최대 3곳, 난이도는 오르기만 한다)
static func _sync_rivals(eng: TycoonEngine, m: Dictionary) -> void:
	var chapter: int = int(m.get("chapter", 1))
	var target_diff: String = Campaign.difficulty_of(chapter)
	for c: Dictionary in _living_rivals(eng):
		c["difficulty"] = Campaign.max_difficulty(String(c.get("difficulty", "passive")), target_diff)
	if eng.state.has("config"):
		eng.state["config"]["ai_difficulty"] = Campaign.max_difficulty(String(eng.state["config"].get("ai_difficulty", "passive")), target_diff)
	var want: int = mini(MAX_RIVALS, int(m.get("rivals", 0)))
	if want <= 0:
		return
	var alive: int = _living_rivals(eng).size()
	var need: int = maxi(0, mini(MAX_RIVALS - alive, want - alive))
	if need <= 0:
		return
	var player_worth: int = eng.get_valuation(eng.get_player())
	for _i: int in range(need):
		var ai_id: String = _next_ai_id(eng)
		var preset: Dictionary = _pick_preset(eng, ai_id)
		var start_cash: int = _rival_start_cash(eng, chapter, player_worth)
		var rival: Dictionary = eng.make_company(ai_id, String(preset["name"]), preset["color"], false, String(preset["persona"]), target_diff, start_cash)
		eng.state["companies"].append(rival)
		seed_rival_lines(eng, rival, chapter)
		eng._push_news("NEWS_RIVAL_ENTERED", ["@" + String(rival["name"])], "corporate")


# 사라진(파산·인수된) 회사를 포함한 모든 회사와 겹치지 않는 다음 ai_n 번호를 돌려준다
static func _next_ai_id(eng: TycoonEngine) -> String:
	var max_n: int = 0
	for c: Dictionary in eng.state["companies"]:
		var cid: String = String(c["id"])
		if cid.begins_with("ai_") and cid.substr(3).is_valid_int():
			max_n = maxi(max_n, int(cid.substr(3)))
	return "ai_%d" % (max_n + 1)


# 사라진 회사를 포함해 이미 쓰인 이름과 겹치지 않는 경쟁사 프리셋을 고른다
static func _pick_preset(eng: TycoonEngine, ai_id: String) -> Dictionary:
	var used_names: Dictionary = {}
	for c: Dictionary in eng.state["companies"]:
		used_names[String(c["name"])] = true
	for p: Dictionary in GameData.AI_PRESETS:
		if not used_names.has(String(p["name"])):
			return p
	var n: int = int(ai_id.substr(3)) if ai_id.begins_with("ai_") and ai_id.substr(3).is_valid_int() else (eng.state["companies"] as Array).size()
	var base: Dictionary = GameData.AI_PRESETS[(n - 1) % GameData.AI_PRESETS.size()].duplicate()
	var cand: String = "%s #%d" % [String(base["name"]), n]
	while used_names.has(cand):
		n += 1
		base = GameData.AI_PRESETS[(n - 1) % GameData.AI_PRESETS.size()].duplicate()
		cand = "%s #%d" % [String(base["name"]), n]
	base["name"] = cand
	return base


static func _rival_start_cash(eng: TycoonEngine, chapter: int, player_worth: int) -> int:
	var ratio: float = RIVAL_RATIO[clampi(chapter - 1, 0, RIVAL_RATIO.size() - 1)]
	var base_cash: int = 680000 + (int(eng.state["era"]) - 1) * 200000
	# make_company가 기본 대출 200,000으로 시작하므로 가치(현금 - 대출)가 목표치에 맞도록 대출금을 더해 준다
	var target_worth: int = int(float(player_worth) * ratio) if player_worth > 0 else base_cash - 200000
	return maxi(base_cash, target_worth + 200000)


static func _route_count(eng: TycoonEngine, cid: String) -> int:
	var n: int = 0
	for r: Dictionary in eng.state["routes"]:
		if r["owner_id"] == cid:
			n += 1
	return n


# 새 경쟁사가 들어오자마자 AiSystem의 노선 개설 경로로 2~3개 노선을 갖게 한다. 지을 곳이 없으면 돈만 갖고 남는다.
static func seed_rival_lines(eng: TycoonEngine, rival: Dictionary, chapter: int) -> void:
	var base_level: Dictionary = AiSystem.LEVELS.get(String(rival["difficulty"]), AiSystem.LEVELS["balanced"])
	# 초기 설립 시에는 공짜 돈을 주지 않고 정상 대출 한도까지만 활용해 2~3개 노선을 확보한다
	var seed_level: Dictionary = base_level.merged({"lend": true}, true)
	var want_lines: int = 2 if chapter <= 2 else 3
	var tries: int = 0
	var misses: int = 0
	while _route_count(eng, String(rival["id"])) < want_lines and tries < 18:
		var budget: int = int(rival["cash"]) - 60000 + maxi(0, FinanceSystem.loan_limit(eng, rival) - int(rival["loan"]))
		if budget < 150000:
			break
		var before: int = _route_count(eng, String(rival["id"]))
		# pool이 1인 cutthroat에서 최상위 후보가 막혀 반복 실패하지 않도록 실패 시 후보 폭만 넓힌다
		var lvl: Dictionary = seed_level if misses == 0 else seed_level.merged({"pool": maxi(int(seed_level["pool"]), 8)}, true)
		AiSystem._open_line(eng, rival, lvl)
		tries += 1
		if _route_count(eng, String(rival["id"])) > before:
			misses = 0
		else:
			misses += 1


static func _arg(g: Array) -> String:
	return String(g[2]) if g.size() > 2 else ""


# 지금 지도에서 터널을 더 뚫을 수 있는 칸 수(물이 아니고 높이 2 이상이며 도시·공장·역·길이 없는 칸)
static func diggable_tunnels(eng: TycoonEngine) -> int:
	var n: int = 0
	for t: Dictionary in eng.state["tiles"]:
		if t["terrain"] != "water" and int(t["elevation"]) >= 2 \
			and t["town_id"] == "" and t["industry_id"] == "" \
			and t["station_id"] == "" and t["rail_owner"] == "" and t["road_owner"] == "":
			n += 1
	return n


# 지금 회사에 맞춰 높인 과제
static func raised(eng: TycoonEngine, m: Dictionary) -> Array:
	var months: float = maxf(6.0, float(Ext.month_no(eng)))
	var out: Array = []
	for g: Array in m["goals"]:
		var kind: String = g[0]
		var arg: String = _arg(g)
		var now: int = GoalSystem.measure(eng, kind, arg)
		var want: int = int(g[1])
		var cap: int = -1
		if kind == "tunnels":
			var diggable: int = diggable_tunnels(eng)
			if diggable < 3:
				# 더 팔 곳이 3칸도 안 되면 다리 과제로 바꾼다
				kind = "bridges"
				arg = ""
				now = GoalSystem.measure(eng, kind)
			else:
				cap = now + int(float(diggable) * 0.4)
		if kind == "survive" or kind == "public" or kind == "side" or kind == "all_modes" or kind == "era":
			if kind != "survive" and now >= want:
				# 이미 이룬 일은 다시 시키지 않는다. 회사를 더 키우는 과제로 바꾼다
				kind = "worth" if not m["goals"].any(func(x: Array) -> bool: return x[0] == "worth") else "net_month"
				arg = ""
				now = GoalSystem.measure(eng, kind)
				want = 300000 if kind == "worth" else 30000
		if kind == "share":
			# 점유율 목표는 지금 값 + 5와 기본 목표 중 큰 쪽(최대 75%)
			want = mini(SHARE_MAX, maxi(want, now + SHARE_STEP))
			cap = SHARE_MAX
		elif kind == "lead":
			# 연속 1등 목표는 기본 목표 그대로(최대 24개월)
			want = mini(LEAD_MAX, want)
			cap = LEAD_MAX
		elif SUMS.has(kind):
			# 지금까지의 속도로 금메달 기한 동안 나를 양보다 더 많이
			var pace: float = float(now) / months * float(m["gold"])
			want = maxi(ceili(float(want) * 1.25), roundi(pace * 0.95)) if kind != "survive" else want
		elif STEP.has(kind):
			var top: int = 99
			if kind == "towns":
				top = (eng.state["towns"] as Array).size()
			elif kind == "airports":
				top = int(float((eng.state["towns"] as Array).size()) * 0.75)      # 도시마다 다 지으라고는 하지 않는다
			elif kind == "takeover":
				top = now + _living_rivals(eng).size()
			var next: int = maxi(want, now + int(STEP[kind])) if now >= want else want
			if next > top:
				kind = "net_month"
				arg = ""
				want = maxi(30000, int(float(GoalSystem.measure(eng, kind)) * 1.35))
			else:
				want = next
		else:
			want = maxi(want, ceili(float(now) * float(GROW.get(kind, 1.3))))
		var target: int = _round(want)
		if cap >= 0:
			target = mini(target, cap)
		if out.any(func(x: Array) -> bool: return x[0] == kind and _arg(x) == arg):
			continue
		out.append([kind, target] + ([arg] if arg != "" else []))
	return out


# 보기 좋은 수로 올린다
static func _round(n: int) -> int:
	if n < 60:
		return n
	var unit: int = int(pow(10.0, floorf(log(float(n)) / log(10.0)) - 1.0))
	return ceili(float(n) / float(unit)) * unit


static func _ensure_source(eng: TycoonEngine, cargo: String) -> void:
	for ind: Dictionary in eng.state["industries"]:
		if (ind["produces"] as Array).has(cargo):
			return
	for kind: String in GameData.INDUSTRIES:
		var def: Dictionary = GameData.INDUSTRIES[kind]
		if (def["produces"] as Array).has(cargo) and int(def["era"]) <= int(eng.state["era"]) and String(def.get("world", "earth")) == Lands.world(eng):
			for _i: int in range(2):
				WorldGen.try_place_industry(eng, kind)
			return
