extends RefCounted

# 임원. 자리는 넷, 사람마다 솜씨(1~5)와 버릇이 다르다. 버릇에는 좋은 점과 나쁜 점이 함께 있다.
# 월급은 솜씨와 회사 크기를 따라 오른다. 작은 회사에서 비싼 사람을 쓰면 손해다. 오래 일하면 솜씨가 는다.

const ID: String = "staff"
const RULES: Dictionary = {
	"STAFF_HIRE": {"person": ["int", true, [0, 1000000]]},
	"STAFF_FIRE": {"seat": ["str", true, ["ops", "tech", "sales", "money"]]},
	"STAFF_RENEW": {"seat": ["str", true, ["ops", "tech", "sales", "money"]]},
	"STAFF_AUTO": {"on": ["bool", true, []]}
}
# 자리마다 솜씨 한 단계가 바꾸는 것
const SEATS: Dictionary = {
	"ops": {"run": -0.010, "load": -0.012},
	"tech": {"build": -0.012, "study": -0.05, "upkeep": -0.010},
	"sales": {"fare_pax": 0.009, "fare_freight": 0.009},
	"money": {"interest": -0.03, "growth": 0.02, "run": -0.004}
}
const TRAITS: Dictionary = {
	"thrifty": {"fx": {"run": 0.97, "growth": 0.94}, "pay": 1.0},
	"exact": {"fx": {"fare_pax": 1.03, "load": 1.05}, "pay": 1.0},
	"social": {"fx": {"growth": 1.12}, "pay": 1.25},
	"gambler": {"fx": {"fare_freight": 1.04, "interest": 1.15}, "pay": 1.0},
	"veteran": {"fx": {"run": 0.98, "study": 1.12}, "pay": 1.0},
	"tireless": {"fx": {"load": 0.94}, "pay": 1.2},
	"builder": {"fx": {"build": 0.95, "run": 1.01}, "pay": 1.0},
	"gentle": {"fx": {"fare_pax": 1.02}, "pay": 1.1},
	"hawk": {"fx": {"fare_freight": 1.04, "fare_pax": 0.99}, "pay": 1.0},
	"inventor": {"fx": {"study": 0.82, "run": 1.01}, "pay": 1.0}
}
const PEOPLE: Array = ["Seo Min-ji", "Park Tae-oh", "Clara Weiss", "Nam Ji-hoon", "Amara Diallo", "Oh Yu-na", "Henrik Dahl", "Jang Mi-rae", "Rafael Souza", "Lim Dong-wook", "Yuki Arai", "Baek Seung-a",
	"Tomas Novak", "Choi Eun-seo", "Layla Haddad", "Ryu Gi-tae", "Greta Lindholm", "Moon Ha-ram", "Samuel Adeyemi", "Kwon So-dam", "Priya Raman", "Hwang In-ho", "Elena Petrova", "Shin Jae-i",
	"Marco Bellini", "Yang Do-yeon", "Noah Whitaker", "Ko Eun-bi", "Farid Azizi", "Song Mu-yeol", "Ingrid Solberg", "Ahn Bo-ra", "Diego Fuentes", "Jeong Ro-un", "Mei-Lin Zhou", "Cho Han-gyeol"]
const TERM: int = 36         # 계약 달수
const SEEK: int = 6          # 이 달수마다 새 지원자
const GROW: int = 30         # 이만큼 일하면 솜씨가 한 단계 는다


static func fresh(eng: TycoonEngine) -> Dictionary:
	var d: Dictionary = {"seats": {}, "pool": [], "auto": true, "fx": {}, "count": 0, "hired": 0}
	_scout(eng, d)
	return d


static func worth(_eng: TycoonEngine) -> int:
	return 0


static func mult(d: Dictionary, kind: String) -> float:
	return float((d["fx"] as Dictionary).get(kind, 1.0))


# 새 지원자 넷. 자리마다 한 사람. 씨앗과 달로 정해져서 다시 불러와도 같다
static func _scout(eng: TycoonEngine, d: Dictionary) -> void:
	var pool: Array = []
	var busy: Array = (d["seats"] as Dictionary).values().map(func(p: Dictionary) -> int: return int(p["who"]))
	var traits: Array = TRAITS.keys()
	for seat: String in SEATS:
		var h: int = absi(hash([int(eng.state["config"]["seed"]), Ext.month_no(eng), "staff", seat]))
		var who: int = h % PEOPLE.size()
		while busy.has(who):
			who = (who + 1) % PEOPLE.size()
		busy.append(who)
		var roll: int = (h / 97) % 100
		d["count"] = int(d["count"]) + 1
		pool.append({"id": int(d["count"]), "who": who, "seat": seat, "skill": 1 if roll < 30 else (2 if roll < 62 else (3 if roll < 86 else 4)), "trait": traits[(h / 9973) % traits.size()]})
	d["pool"] = pool


static func pay_of(eng: TycoonEngine, p: Dictionary) -> int:
	var rev: int = int((eng.get_player()["report"] as Dictionary).get("rev", 0))
	return int((350.0 * pow(float(p["skill"]), 1.4) + float(maxi(0, rev)) * 0.0016 * float(p["skill"])) * float(TRAITS[p["trait"]]["pay"]) * float(p.get("raise", 1.0)))


static func effects(p: Dictionary) -> Dictionary:
	var fx: Dictionary = (TRAITS[p["trait"]]["fx"] as Dictionary).duplicate()
	for k: String in SEATS[p["seat"]]:
		fx[k] = float(fx.get(k, 1.0)) * (1.0 + float(SEATS[p["seat"]][k]) * float(p["skill"]))
	return fx


static func handle(eng: TycoonEngine, comp: Dictionary, cmd: Dictionary) -> Dictionary:
	if not comp["is_human"]:
		return Msg.fail("ERR_INVALID_COMPANY")
	var d: Dictionary = Ext.data(eng, ID)
	match String(cmd["type"]):
		"STAFF_AUTO":
			d["auto"] = cmd["on"]
			return Msg.ok("MSG_STAFF_AUTO_ON" if cmd["on"] else "MSG_STAFF_AUTO_OFF")
		"STAFF_HIRE":
			for p: Dictionary in d["pool"]:
				if int(p["id"]) != int(cmd["person"]):
					continue
				var fee: int = pay_of(eng, p) * 2
				if int(comp["cash"]) < fee:
					return Msg.fail("ERR_NEED_CASH", [Msg.money(fee)])
				comp["cash"] -= fee
				d["pool"].erase(p)
				d["seats"][p["seat"]] = p.merged({"left": TERM, "served": 0, "raise": 1.0})
				d["hired"] = int(d["hired"]) + 1
				_refresh(d)
				return Msg.ok("MSG_STAFF_HIRED", ["@" + String(PEOPLE[p["who"]])])
			return Msg.fail("ERR_STAFF_GONE")
	var seat: String = cmd["seat"]
	if not (d["seats"] as Dictionary).has(seat):
		return Msg.fail("ERR_STAFF_EMPTY")
	var who: Dictionary = d["seats"][seat]
	if cmd["type"] == "STAFF_FIRE":
		comp["cash"] -= pay_of(eng, who) * 3
		d["seats"].erase(seat)
		_refresh(d)
		return Msg.ok("MSG_STAFF_LEFT", ["@" + String(PEOPLE[who["who"]])])
	_renew(who)
	return Msg.ok("MSG_STAFF_RENEWED", ["@" + String(PEOPLE[who["who"]])])


static func _renew(p: Dictionary) -> void:
	p["left"] = TERM
	p["raise"] = minf(1.6, float(p["raise"]) * 1.06)


static func _refresh(d: Dictionary) -> void:
	var fx: Dictionary = {}
	for seat: String in d["seats"]:
		var one: Dictionary = effects(d["seats"][seat])
		for k: String in one:
			fx[k] = float(fx.get(k, 1.0)) * float(one[k])
	d["fx"] = fx


static func month(eng: TycoonEngine) -> void:
	var d: Dictionary = Ext.data(eng, ID)
	var me: Dictionary = eng.get_player()
	var changed: bool = false
	for seat: String in (d["seats"] as Dictionary).keys():
		var p: Dictionary = d["seats"][seat]
		Ext.pay(me, -pay_of(eng, p))
		p["served"] = int(p["served"]) + 1
		p["left"] = int(p["left"]) - 1
		if int(p["served"]) % GROW == 0 and int(p["skill"]) < 5:
			p["skill"] = int(p["skill"]) + 1
			changed = true
			eng._push_news("NEWS_STAFF_GROW", ["@" + String(PEOPLE[p["who"]]), int(p["skill"])], "corporate")
		if int(p["left"]) <= 0:
			if d["auto"] and int(me["cash"]) > 0:
				_renew(p)
			else:
				d["seats"].erase(seat)
				changed = true
				eng._push_news("NEWS_STAFF_LEFT", ["@" + String(PEOPLE[p["who"]])], "corporate")
		elif int(p["left"]) == 3 and not d["auto"]:
			eng._push_news("NEWS_STAFF_TERM", ["@" + String(PEOPLE[p["who"]])], "alert")
	if changed:
		_refresh(d)
	if Ext.month_no(eng) % SEEK == 0:
		_scout(eng, d)
