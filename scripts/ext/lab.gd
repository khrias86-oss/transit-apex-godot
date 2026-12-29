extends RefCounted

# 연구소. 네 갈래 서른두 가지 기술을 시대에 맞춰 개발한다. 한 번에 하나만, 앞 기술을 끝내야 다음으로 간다.
# 막 나온 기술은 비싸고, 세월이 지나면 싸진다. 앞서갈지 기다릴지가 고민거리다.
# 새 기술을 더하려면 아래 표에 한 줄을 더하면 된다. fx는 [Perks.mult의 종류, 곱하는 값].

const ID: String = "lab"
const RULES: Dictionary = {
	"LAB_START": {"tech": ["str", true, []]},
	"LAB_AUTO": {"on": ["bool", true, []]}
}
const BRANCHES: Array = ["way", "fleet", "service", "office"]
const COMMON_YEARS: int = 30     # 시작할 때 이보다 오래된 기술은 업계 상식으로 보고 효과 없이 끝난 것으로 친다
const BASE_COST: float = 80000.0
const COST_STEP: float = 1.85
const TECHS: Dictionary = {
	"survey": {"branch": "way", "year": 1950, "name": "Aerial Survey", "fx": {"build": 0.98}},
	"sleeper": {"branch": "way", "year": 1955, "name": "Concrete Sleepers", "fx": {"upkeep": 0.95}},
	"weld": {"branch": "way", "year": 1962, "name": "Welded Rail", "fx": {"speed": 1.02}},
	"tamper": {"branch": "way", "year": 1970, "name": "Repair Train", "fx": {"repair": 2.0}},
	"tbm": {"branch": "way", "year": 1980, "name": "Tunnel Boring Machine", "fx": {"build": 0.95}},
	"slab": {"branch": "way", "year": 1990, "name": "Slab Track", "fx": {"upkeep": 0.92}},
	"sensor": {"branch": "way", "year": 2005, "name": "Sensing Track", "fx": {"storm": 0.5}},
	"heal": {"branch": "way", "year": 2030, "name": "Self-Healing Materials", "fx": {"upkeep": 0.88, "build": 0.97}},
	"standard": {"branch": "fleet", "year": 1950, "name": "Standard Workshops", "fx": {"run": 0.98}},
	"turbo": {"branch": "fleet", "year": 1958, "name": "Turbocharged Engines", "fx": {"speed": 1.02}},
	"bearing": {"branch": "fleet", "year": 1965, "name": "Roller Bearings", "fx": {"run": 0.97}},
	"alloy": {"branch": "fleet", "year": 1975, "name": "Aluminium Bodies", "fx": {"speed": 1.02, "run": 0.99}},
	"regen": {"branch": "fleet", "year": 1988, "name": "Regenerative Braking", "fx": {"run": 0.96}},
	"predict": {"branch": "fleet", "year": 2002, "name": "Predictive Maintenance", "fx": {"age": 0.55}},
	"cell": {"branch": "fleet", "year": 2018, "name": "Next-Gen Batteries", "fx": {"run": 0.95}},
	"auto": {"branch": "fleet", "year": 2032, "name": "Self-Driving Fleet", "fx": {"run": 0.94, "load": 0.92}},
	"timetable": {"branch": "service", "year": 1950, "name": "Printed Timetables", "fx": {"fare_pax": 1.02}},
	"through": {"branch": "service", "year": 1960, "name": "Through Tickets", "fx": {"fare_pax": 1.02}},
	"box": {"branch": "service", "year": 1968, "name": "Container Standard", "fx": {"fare_freight": 1.03, "load": 0.95}},
	"booking": {"branch": "service", "year": 1978, "name": "Computer Booking", "fx": {"fare_pax": 1.03}},
	"cold": {"branch": "service", "year": 1986, "name": "Cold Chain", "fx": {"fare_freight": 1.04}},
	"tapcard": {"branch": "service", "year": 1998, "name": "Tap Cards", "fx": {"load": 0.92}},
	"live": {"branch": "service", "year": 2012, "name": "Live Arrivals", "fx": {"fare_pax": 1.04}},
	"door": {"branch": "service", "year": 2028, "name": "Door-to-Door Network", "fx": {"fare_freight": 1.05}},
	"punch": {"branch": "office", "year": 1952, "name": "Punch-Card Ledgers", "fx": {"interest": 0.95}},
	"council": {"branch": "office", "year": 1960, "name": "City Council Ties", "fx": {"growth": 1.08}},
	"opres": {"branch": "office", "year": 1972, "name": "Operations Research", "fx": {"run": 0.98, "load": 0.98}},
	"credit": {"branch": "office", "year": 1984, "name": "Credit Desk", "fx": {"interest": 0.88}},
	"district": {"branch": "office", "year": 1994, "name": "Station Districts", "fx": {"growth": 1.12}},
	"dataset": {"branch": "office", "year": 2004, "name": "One Company, One Database", "fx": {"load": 0.95}},
	"carbon": {"branch": "office", "year": 2019, "name": "Carbon Ledger", "fx": {"run": 0.97}},
	"oracle": {"branch": "office", "year": 2033, "name": "Forecasting AI", "fx": {"speed": 1.03, "growth": 1.1}}
}


static func line(branch: String) -> Array:
	return TECHS.keys().filter(func(t: String) -> bool: return TECHS[t]["branch"] == branch)


static func fresh(eng: TycoonEngine) -> Dictionary:
	var start: int = int(GameData.ERAS[int(eng.state["config"]["start_era"])]["start_year"])
	return {"done": [], "common": TECHS.keys().filter(func(t: String) -> bool: return int(TECHS[t]["year"]) + COMMON_YEARS <= start), "job": {}, "auto": false, "fx": {}}


static func worth(_eng: TycoonEngine) -> int:
	return 0


static func mult(d: Dictionary, kind: String) -> float:
	return float((d["fx"] as Dictionary).get(kind, 1.0))


static func known(d: Dictionary, tech: String) -> bool:
	return (d["done"] as Array).has(tech) or (d["common"] as Array).has(tech)


# 이 갈래에서 다음에 개발할 기술. 다 끝났으면 빈 글자
static func next_of(d: Dictionary, branch: String) -> String:
	for t: String in line(branch):
		if not known(d, t):
			return t
	return ""


static func cost_of(eng: TycoonEngine, tech: String) -> int:
	var tier: int = line(TECHS[tech]["branch"]).find(tech)
	var old: float = float(maxi(0, int(eng.state["year"]) - int(TECHS[tech]["year"])))
	return int(BASE_COST * pow(COST_STEP, float(tier)) * maxf(0.5, 1.0 - old * 0.03)) / 1000 * 1000


static func months_of(eng: TycoonEngine, tech: String) -> int:
	var tier: int = line(TECHS[tech]["branch"]).find(tech)
	return maxi(3, roundi(float(6 + tier * 2) * Perks.mult(eng, "player", "study")))


static func handle(eng: TycoonEngine, comp: Dictionary, cmd: Dictionary) -> Dictionary:
	if not comp["is_human"]:
		return Msg.fail("ERR_INVALID_COMPANY")
	var d: Dictionary = Ext.data(eng, ID)
	if cmd["type"] == "LAB_AUTO":
		d["auto"] = cmd["on"]
		return Msg.ok("MSG_LAB_AUTO_ON" if cmd["on"] else "MSG_LAB_AUTO_OFF")
	return _start(eng, comp, d, cmd["tech"])


static func _start(eng: TycoonEngine, comp: Dictionary, d: Dictionary, tech: String) -> Dictionary:
	if not TECHS.has(tech) or next_of(d, TECHS[tech]["branch"]) != tech:
		return Msg.fail("ERR_LAB_ORDER")
	if not (d["job"] as Dictionary).is_empty():
		return Msg.fail("ERR_RND_BUSY")
	if int(eng.state["year"]) < int(TECHS[tech]["year"]):
		return Msg.fail("ERR_LAB_YEAR", [int(TECHS[tech]["year"])])
	var cost: int = cost_of(eng, tech)
	if int(comp["cash"]) < cost:
		return Msg.fail("ERR_NEED_CASH", [Msg.money(cost)])
	comp["cash"] -= cost
	comp["monthly_exp"] += cost
	var months: int = months_of(eng, tech)
	d["job"] = {"tech": tech, "left": months, "all": months}
	return Msg.ok("MSG_LAB_START", ["@" + String(TECHS[tech]["name"]), months])


static func _refresh(d: Dictionary) -> void:
	var fx: Dictionary = {}
	for t: String in d["done"]:
		for k: String in TECHS[t]["fx"]:
			fx[k] = float(fx.get(k, 1.0)) * float(TECHS[t]["fx"][k])
	d["fx"] = fx


static func month(eng: TycoonEngine) -> void:
	var d: Dictionary = Ext.data(eng, ID)
	var job: Dictionary = d["job"]
	if not job.is_empty():
		job["left"] = int(job["left"]) - 1
		if int(job["left"]) <= 0:
			d["done"].append(job["tech"])
			d["job"] = {}
			_refresh(d)
			eng.sfx_requested.emit("fanfare")
			eng._push_news("NEWS_LAB_DONE", ["@" + String(TECHS[job["tech"]]["name"])], "corporate")
	elif d["auto"]:
		# 맡겨 두기: 지금 할 수 있는 것 가운데 가장 싼 기술을, 현금이 값의 네 배를 넘을 때만 시작한다
		var best: String = ""
		for b: String in BRANCHES:
			var t: String = next_of(d, b)
			if t != "" and int(TECHS[t]["year"]) <= int(eng.state["year"]) and (best == "" or cost_of(eng, t) < cost_of(eng, best)):
				best = t
		if best != "" and int(eng.get_player()["cash"]) > cost_of(eng, best) * 4:
			_start(eng, eng.get_player(), d, best)
	if mult(d, "repair") > 1.0:
		_repair(eng)


# 자동 보수 열차: 폭풍에 상한 우리 선로를 달마다 고친다. 값은 손으로 고칠 때와 같다
static func _repair(eng: TycoonEngine) -> void:
	var me: Dictionary = eng.get_player()
	var fixed: int = 0
	for t: Dictionary in eng.state["tiles"]:
		if t["damaged"] and t["rail_owner"] == "player" and int(me["cash"]) >= int(GameData.COSTS["repair"]):
			t["damaged"] = false
			me["cash"] -= int(GameData.COSTS["repair"])
			me["monthly_exp"] += int(GameData.COSTS["repair"])
			fixed += 1
	if fixed > 0:
		eng.notify_infra_changed("player")
