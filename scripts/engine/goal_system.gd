class_name GoalSystem
extends RefCounted

# 순서대로 열리는 목표. 진행도와 보상은 엔진이 계산한다.


static func current(eng: TycoonEngine) -> Dictionary:
	var i: int = int(eng.state["goal_index"])
	return GameData.GOALS[i] if i < GameData.GOALS.size() else {}


static func progress(eng: TycoonEngine, goal: Dictionary) -> int:
	var me: Dictionary = eng.get_player()
	match String(goal["kind"]):
		"lines":
			var active: Dictionary = {}
			for v: Dictionary in eng.state["vehicles"]:
				if v["owner_id"] == "player":
					active[v["route_id"]] = true
			return active.size()
		"delivered":
			return int(me["lifetime_delivered"])
		"freight":
			return int(me["freight_delivered"])
		"net_month":
			return maxi(0, int(me["report"].get("net", 0)))
		"fleet":
			return (eng.state["vehicles"] as Array).filter(func(v: Dictionary) -> bool: return v["owner_id"] == "player").size()
		"towns":
			return connected_towns(eng, "player").size()
		"supplied":
			var n: int = 0
			for ind: Dictionary in eng.state["industries"]:
				if ind.get("fed_by", "") == "player" and SupplySystem.is_supplied(ind):
					n += 1
			return n
		"worth":
			return maxi(0, eng.get_valuation(me))
	return 0


# 이 회사의 운행 노선이 서는 도시들
static func connected_towns(eng: TycoonEngine, cid: String) -> Array:
	var stops: Array = []
	for r: Dictionary in eng.state["routes"]:
		if r["owner_id"] == cid and r["status"] == "ok":
			for sid: String in r["station_ids"]:
				stops.append(eng._find_station(sid))
	return (eng.state["towns"] as Array).filter(func(town: Dictionary) -> bool:
		for st: Dictionary in stops:
			if not st.is_empty() and Vector2(st["x"], st["y"]).distance_to(Vector2(town["x"], town["y"])) <= float(st["radius"]) + 0.6:
				return true
		return false)


static func check(eng: TycoonEngine) -> void:
	var goal: Dictionary = current(eng)
	if goal.is_empty() or progress(eng, goal) < int(goal["target"]):
		return
	eng.state["goal_index"] = int(eng.state["goal_index"]) + 1
	eng.get_player()["cash"] += int(goal["reward"])
	eng._push_news("NEWS_GOAL", ["@GOAL_" + String(goal["id"]).to_upper(), Msg.money(int(goal["reward"]))], "goal")
	eng.sfx_requested.emit("fanfare")
	eng.goal_completed.emit(goal)
