class_name PressureSystem
extends RefCounted

# 중반 이후 압박 장치: 세기 계산, 경쟁사 정면 대결, 한곳에 몰린 짐의 운임 하락, 커진 회사 관리비.
# 모든 수치는 추후 모의 운영으로 다시 맞출 수 있게 이 파일 맨 위 상수에만 둔다.

const CHAPTER_LEVEL: Dictionary = {1: 0.0, 2: 0.5, 3: 1.0, 4: 1.25, 5: 1.5}
const DIFF_LEVEL: Dictionary = {"passive": 0.0, "balanced": 0.6, "aggressive": 1.0, "cutthroat": 1.4}
const WORTH_MIN: float = 2000000.0
const WORTH_MAX: float = 15000000.0

const CONTEST_PROB_PER_LEVEL: float = 0.30
const CONTEST_PROB_MAX: float = 0.50
const CONTEST_TOP_ROUTES: int = 5
const CONTEST_MAX_RIVALS: int = 2
const CONTEST_COOLDOWN_MONTHS: int = 24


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


# 달이 바뀔 때 세기를 새로 계산해 state["pressure"]에 둔다.
static func on_month(eng: TycoonEngine) -> void:
	var lvl: float = level(eng)
	eng.state["pressure"] = lvl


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
