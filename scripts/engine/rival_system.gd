class_name RivalSystem
extends RefCounted

# 경쟁사의 성격과 태도. 회사마다 잘하는 일이 다르고, 플레이어가 한 선택을 기억한다.
#  modes: 시대가 되었을 때 그 교통을 고를 확률(남은 확률은 철도), mood: 플레이어를 대하는 마음(-3 미움 ~ 3 존중)
const PERSONA: Dictionary = {
	"rail_baron": {"who": "crane", "modes": {}},
	"aero_logistics": {"who": "volk", "modes": {"air": 0.50, "sea": 0.25}},
	"apex_financier": {"who": "roe", "modes": {"road": 0.45}}
}
const MOOD_MAX: int = 3
const TALK_GAP: int = 9 # 같은 사람이 다시 말을 걸기까지(개월)


static func pick_mode(eng: TycoonEngine, comp: Dictionary, budget: int) -> String:
	var modes: Dictionary = PERSONA.get(comp["persona"], {}).get("modes", {})
	var roll: float = eng.rng.randf()
	for mode: String in modes:
		roll -= float(modes[mode])
		if roll < 0.0:
			var can: bool = budget > 800000 if mode == "air" else true
			return mode if can and not GameData.get_available_vehicles(mode, int(eng.state["era"]), Lands.world(eng)).is_empty() else "rail"
	return "rail"


static func active_rival(eng: TycoonEngine, persona: String) -> Dictionary:
	for c: Dictionary in eng.state["companies"]:
		if not c["is_human"] and c["active"] and c["persona"] == persona:
			return c
	return {}


static func change_mood(comp: Dictionary, by: int) -> void:
	comp["mood"] = clampi(int(comp.get("mood", 0)) + by, -MOOD_MAX, MOOD_MAX)


# 달마다: 앞지르거나 따라잡혔을 때, 그리고 가끔 태도에 맞는 말을 건넨다.
static func on_month(eng: TycoonEngine) -> void:
	var me: Dictionary = eng.get_player()
	var month: int = int(eng.state["tick"]) / 300
	var my_worth: int = eng.get_valuation(me)
	for c: Dictionary in eng.state["companies"]:
		if c["is_human"] or not c["active"] or not PERSONA.has(c["persona"]):
			continue
		var ahead: bool = my_worth > eng.get_valuation(c)
		var line: String = ""
		if c.has("behind") and bool(c["behind"]) != ahead:
			line = "PASSED" if ahead else "BACK"
			change_mood(c, 1 if ahead else 0)
		c["behind"] = ahead
		if month - int(c.get("spoke", 0)) < TALK_GAP:
			continue
		if line == "" and month > 5 and eng.rng.randf() < 0.05:
			line = "WARM" if int(c.get("mood", 0)) > 0 else ("COLD" if int(c.get("mood", 0)) < 0 else "PLAIN")
		if line != "":
			say(eng, c, line)
			c["spoke"] = month


static func say(eng: TycoonEngine, comp: Dictionary, line: String) -> void:
	var who: String = PERSONA[comp["persona"]]["who"]
	eng._push_news("RSAY_%s_%s" % [who.to_upper(), line], [], "rival:" + who)
