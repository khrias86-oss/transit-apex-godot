class_name EventSystem
extends RefCounted

# 날씨 피해와 딜레마 이벤트. 상태는 TycoonEngine이 갖고, 여기에는 규칙만 둔다.


static func cmd_resolve_dilemma(eng: TycoonEngine, comp: Dictionary, choice_id: String) -> Dictionary:
	if eng.state["active_dilemma"].is_empty(): return {"ok": false, "message": "No active dilemma"}
	for ch in eng.state["active_dilemma"]["choices"]:
		if ch["id"] == choice_id:
			if int(ch["cost"]) > int(comp["cash"]): return {"ok": false, "message": "Insufficient cash"}
			comp["cash"] -= int(ch["cost"])
			match String(ch["effect"]):
				"ai_buy": comp["cost_discount"] = minf(0.35, float(comp["cost_discount"]) + 0.12)
				"esg_grant":
					comp["cash"] += 210000
					comp["credit_rating"] = "AAA"
				"canal_surge":
					eng.state["market_mult"]["containers"] = 1.65
					eng.state["market_mult"]["semiconductors"] = 1.55
			eng.state["active_dilemma"] = {}
			return {"ok": true, "message": String(ch["result"])}
	return {"ok": false, "message": "Invalid choice"}


static func apply_storm_damage(eng: TycoonEngine) -> void:
	var candidates: Array[Dictionary] = []
	for t in eng.state["tiles"]:
		if t["rail_owner"] == "player" and t["station_id"] == "" and not bool(t["damaged"]):
			candidates.append(t)
	if candidates.is_empty():
		return
	var target: Dictionary = candidates[eng.rng.randi_range(0, candidates.size() - 1)]
	target["damaged"] = true
	eng.infra_version += 1
	eng.infra_changed.emit()
	eng._push_news("Severe Storm Damaged Track (%d, %d)!" % [int(target["x"]), int(target["y"])], "Tap the flashing red hazard tile to dispatch repair crews ($12K).", "weather")
