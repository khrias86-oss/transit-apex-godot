class_name MissionSystem
extends RefCounted

# 캠페인 한 편의 진행. 목표는 순서 없이 이룰 수 있고, 다 이루면 걸린 달수로 메달이 정해진다. 그 뒤에도 계속 경영할 수 있다.


static func begin(eng: TycoonEngine) -> void:
	var m: Dictionary = Campaign.find(eng.state["config"].get("mission", ""))
	if m.is_empty():
		eng.get_player()["cash"] = int(int(eng.get_player()["cash"]) * Perks.mult(eng, "player", "start_cash"))
		return
	eng.state["mission"] = {"id": m["id"], "done": [], "medal": "", "months": 0}
	eng.get_player()["cash"] = int(int(m["cash"]) * Perks.mult(eng, "player", "start_cash"))
	apply_rules(eng, m)
	# 3막 이후 지구 본편을 새로 시작할 때도 이어 가기와 같은 함수로 300×300 네 대륙을 만든다
	if Campaign.uses_continents(m) and Continents.can_expand(eng):
		Continents.expand(eng)
	# 3장부터는 새로 시작하는 임무에서도 경쟁사가 장별 비율 자금과 초기 노선을 갖추고 출발한다
	var chapter: int = int(m.get("chapter", 1))
	if chapter >= 3:
		var ratio: float = Carry.RIVAL_RATIO[clampi(chapter - 1, 0, Carry.RIVAL_RATIO.size() - 1)]
		var start_cash: int = roundi(float(m["cash"]) * ratio) + 200000
		for c: Dictionary in eng.state["companies"]:
			if not bool(c.get("is_human", false)) and bool(c.get("active", false)):
				c["cash"] = start_cash
				Carry.seed_rival_lines(eng, c, chapter)


static func apply_rules(eng: TycoonEngine, m: Dictionary) -> void:
	var rules: Dictionary = m.get("rules", {})
	if rules.has("phase"):
		eng.state["economy_phase"] = rules["phase"]
	if rules.has("run_mult"):
		EventSystem.add_modifier(eng, "player", "run", float(rules["run_mult"]), 24)
	for kind: String in rules.get("mods", {}):
		EventSystem.add_modifier(eng, "player", kind, float(rules["mods"][kind]), 2400)
	if rules.has("debt"):
		eng.get_player()["loan"] = int(eng.get_player()["loan"]) + int(rules["debt"])


static func current(eng: TycoonEngine) -> Dictionary:
	var rec: Dictionary = eng.state.get("mission", {})
	var m: Dictionary = Campaign.find(rec.get("id", ""))
	# 이어서 하는 편은 회사에 맞춰 높인 과제를 쓴다
	return m if m.is_empty() or not rec.has("goals") else m.merged({"goals": rec["goals"]}, true)


# 이 편을 시작한 뒤 지난 달수
static func months(eng: TycoonEngine) -> int:
	return Ext.month_no(eng) - int((eng.state["mission"] as Dictionary).get("from", 0))


static func goal_state(eng: TycoonEngine, m: Dictionary, i: int) -> Dictionary:
	var g: Array = m["goals"][i]
	var bases: Array = eng.state["mission"].get("base", [])
	var base: int = int(bases[i]) if i < bases.size() else 0
	var done: bool = (eng.state["mission"]["done"] as Array).has(i)
	return {"kind": g[0], "target": int(g[1]), "arg": String(g[2]) if g.size() > 2 else "", "now": int(g[1]) if done else clampi(GoalSystem.measure(eng, g[0], String(g[2]) if g.size() > 2 else "") - base, 0, int(g[1])), "done": done}


# 지금 끝내면 받을 메달
static func medal_now(eng: TycoonEngine, m: Dictionary) -> String:
	var n: int = months(eng)
	return "gold" if n < int(m["gold"]) else ("silver" if n < int(m["silver"]) else "bronze")


static func check(eng: TycoonEngine) -> void:
	var m: Dictionary = current(eng)
	if m.is_empty():
		return
	var rec: Dictionary = eng.state["mission"]
	if rec["medal"] != "":
		return
	var goals: Array = m["goals"]
	for i: int in range(goals.size()):
		if (rec["done"] as Array).has(i) or int(goal_state(eng, m, i)["now"]) < int(goals[i][1]):
			continue
		rec["done"].append(i)
		eng.sfx_requested.emit("fanfare")
		if (rec["done"] as Array).size() < goals.size():
			var lines: Array = m.get("mid", [])
			var k: int = (rec["done"] as Array).size() - 1
			eng.mission_step.emit({"goal": i, "talk": [lines[k]] if k < lines.size() else []})
	if (rec["done"] as Array).size() == goals.size():
		rec["medal"] = medal_now(eng, m)
		rec["months"] = months(eng)
		eng.mission_done.emit({"id": m["id"], "medal": rec["medal"], "months": rec["months"], "talk": m.get("done", [])})
