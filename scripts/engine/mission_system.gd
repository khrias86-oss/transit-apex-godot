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
	return Campaign.find((eng.state.get("mission", {}) as Dictionary).get("id", ""))


static func goal_state(eng: TycoonEngine, m: Dictionary, i: int) -> Dictionary:
	var g: Array = m["goals"][i]
	var done: bool = (eng.state["mission"]["done"] as Array).has(i)
	return {"kind": g[0], "target": int(g[1]), "arg": String(g[2]) if g.size() > 2 else "", "now": int(g[1]) if done else mini(int(g[1]), GoalSystem.measure(eng, g[0], String(g[2]) if g.size() > 2 else "")), "done": done}


# 지금 끝내면 받을 메달
static func medal_now(eng: TycoonEngine, m: Dictionary) -> String:
	var months: int = Ext.month_no(eng)
	return "gold" if months < int(m["gold"]) else ("silver" if months < int(m["silver"]) else "bronze")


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
		rec["months"] = Ext.month_no(eng)
		eng.mission_done.emit({"id": m["id"], "medal": rec["medal"], "months": rec["months"], "talk": m.get("done", [])})
