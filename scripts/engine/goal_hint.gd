class_name GoalHint
extends RefCounted

# 목표를 이루려면 어디에서 어디로 이어야 하는지 알려 준다. 목표 줄을 누르면 지도에 핀 두 개가 꽂힌다.


# 원료 없이 캐는 곳이거나, 원료가 들어와 돌아가는 공장
static func _runs(ind: Dictionary) -> bool:
	return (ind["accepts"] as Array).is_empty() or SupplySystem.is_supplied(ind)


static func _served(eng: TycoonEngine, ind: Dictionary) -> bool:
	for st: Dictionary in eng.state["stations"]:
		if st["owner_id"] == "player" and int(st.get("last_visit", -1)) >= 0 and BuildSystem.reaches(st, Vector2(ind["x"], ind["y"])):
			return true
	return false


# 이 화물을 내는 곳과 받는 곳. into: 받을 공장이 정해져 있을 때. 돌아가는 공장이 없으면 그 공장의 원료부터 잇게 한다
static func pair(eng: TycoonEngine, cargo: String, into: Dictionary = {}, depth: int = 0) -> Dictionary:
	var best: Dictionary = {}
	var score: float = INF
	var idle: Array = []
	var ends: Array = []
	if not into.is_empty():
		ends.append([Vector2i(into["x"], into["y"]), Names.industry(into)])
	else:
		for ind: Dictionary in eng.state["industries"]:
			if (ind["accepts"] as Array).has(cargo):
				ends.append([Vector2i(ind["x"], ind["y"]), Names.industry(ind)])
		if GameData.accepted_by_towns(Lands.world(eng)).has(cargo):
			for t: Dictionary in eng.state["towns"]:
				ends.append([Vector2i(t["x"], t["y"]), Names.t(t["name"])])
	for src: Dictionary in eng.state["industries"]:
		if not (src["produces"] as Array).has(cargo) or src["id"] == into.get("id", ""):
			continue
		if not _runs(src):
			idle.append(src)
			continue
		var busy: float = 45.0 if _served(eng, src) else 0.0
		for e: Array in ends:
			var d: float = Vector2(e[0]).distance_to(Vector2(src["x"], src["y"]))
			# 너무 가까우면 운임이 적다
			var s: float = absf(d - 26.0) + busy + (30.0 if d < 8.0 else 0.0)
			if s < score:
				score = s
				best = {"from": Vector2i(src["x"], src["y"]), "to": e[0], "from_name": Names.industry(src), "to_name": e[1], "cargo": cargo}
	if not best.is_empty() or depth >= 3:
		return best
	for src: Dictionary in idle:
		for need: String in src["accepts"]:
			var up: Dictionary = pair(eng, need, src, depth + 1)
			if up.is_empty():
				continue
			var far: float = Vector2(up["from"]).distance_to(Vector2(up["to"]))
			if far < score:
				score = far
				best = up
	return best


# 목표 종류별 도움말 번역 키(없으면 빈 문자열)
static func help_key(kind: String) -> String:
	match kind:
		"share": return "MG_SHARE_HINT"
		"lead": return "MG_LEAD_HINT"
	return ""


# 목표 종류별 도움말 문구(현재 로케일 기준)
static func help(kind: String) -> String:
	var key: String = help_key(kind)
	return String(TranslationServer.translate(key)) if key != "" else ""


# 목표 하나에 맞는 두 곳. mode: 권하는 이동 수단
static func of(eng: TycoonEngine, kind: String, arg: String) -> Dictionary:
	if kind == "cargo" and not arg in ["passengers", "mail"]:
		var p: Dictionary = pair(eng, arg)
		if not p.is_empty():
			return p.merged({"mode": "rail"})
	var mode: String = arg if kind == "mode" else ("air" if kind == "airports" else "rail")
	for m: String in [mode, "rail", "road"]:
		if Trials.banned(eng, "player", m) or GameData.get_available_vehicles(m, int(eng.state["era"]), Lands.world(eng)).is_empty():
			continue
		var list: Array = AiSystem.rank_pairs(eng, "player", m)
		if not list.is_empty():
			return {"from": list[0]["a"], "to": list[0]["b"], "from_name": "", "to_name": "", "cargo": "", "mode": m, "hint": help(kind)}
	return {}
