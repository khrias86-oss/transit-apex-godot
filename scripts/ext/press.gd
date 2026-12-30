extends RefCounted

# 지역 신문. 석 달마다 한 장이 나온다. 그 사이 회사와 도시에 있었던 일을 기사로 쓰고, 동네 이야기와 광고를 곁들인다.
# 보기만 하는 것이라 돈이나 규칙에는 영향이 없고, 엔진의 난수도 쓰지 않는다.

const ID: String = "press"
const RULES: Dictionary = {}
const KEEP: int = 12             # 모아 두는 신문 수
const MONTHS: int = 3
# 알림 종류 → 기사 종류
const FROM_NEWS: Dictionary = {"NEWS_STORM": "storm", "NEWS_ECONOMY_BOOM": "boom", "NEWS_ECONOMY_RECESSION": "slump", "NEWS_ECONOMY_TIGHTENING": "slump", "NEWS_CASH_WARNING": "debt"}


static func fresh(eng: TycoonEngine) -> Dictionary:
	return {"issues": [], "used": [], "no": 0, "era": int(eng.state["era"]), "modes": {}, "lead": 0, "pop": _pops(eng), "month": maxi(0, Ext.month_no(eng) - 1), "met": []}


static func _pops(eng: TycoonEngine) -> Dictionary:
	var out: Dictionary = {}
	for t: Dictionary in eng.state["towns"]:
		out[t["id"]] = int(t["population"])
	return out


static func handle(_eng: TycoonEngine, _comp: Dictionary, _cmd: Dictionary) -> Dictionary:
	return Msg.fail("ERR_UNKNOWN_COMMAND")


static func worth(_eng: TycoonEngine) -> int:
	return 0


static func month(eng: TycoonEngine) -> void:
	var d: Dictionary = Ext.data(eng, ID)
	# 날마다 바뀌는 날씨는 신문이 나올 때까지 적어 둔다
	var sky: String = {"rain": "rain", "snow": "snow", "storm": "storm"}.get(String(eng.state["weather"]), "")
	if sky != "" and not (d["met"] as Array).has(sky):
		(d["met"] as Array).append(sky)
	if Ext.month_no(eng) - int(d["month"]) < MONTHS:
		return
	_print(eng, d)


# 이번 석 달의 이야깃거리를 큰일부터 늘어놓는다. [기사 종류, 도시]
static func _leads(eng: TycoonEngine, d: Dictionary) -> Array:
	var out: Array = []
	for r: Dictionary in eng.state["routes"]:
		if r["owner_id"] == "player" and not (d["modes"] as Dictionary).has(r["mode"]):
			d["modes"][r["mode"]] = true
			out.append(["first_" + String(r["mode"]), ""])
	if int(eng.state["era"]) > int(d["era"]):
		d["era"] = int(eng.state["era"])
		out.append(["era_%d" % int(d["era"]), ""])
	var me: Dictionary = eng.get_player()
	var mine: int = eng.get_valuation(me)
	var best: int = 0
	for c: Dictionary in eng.state["companies"]:
		if not c["is_human"] and c["active"]:
			best = maxi(best, eng.get_valuation(c))
	if best > 0:
		var lead: int = 1 if mine > best else -1
		if int(d["lead"]) != 0 and lead != int(d["lead"]):
			out.append(["player_ahead" if lead > 0 else "rival_ahead", ""])
		d["lead"] = lead
	var top: String = ""
	var most: float = 0.12
	for t: Dictionary in eng.state["towns"]:
		var before: float = float((d["pop"] as Dictionary).get(t["id"], t["population"]))
		var up: float = float(t["population"]) / maxf(1.0, before) - 1.0
		if up > most:
			most = up
			top = t["id"]
	if top != "":
		out.append(["town_big", top])
	d["pop"] = _pops(eng)
	for n: Dictionary in (eng.state["news"] as Array).slice(0, 12):
		var kind: String = FROM_NEWS.get(n["code"], "")
		if kind != "" and not out.any(func(x: Array) -> bool: return x[0] == kind) and _recent(eng, String(n["date"])):
			out.append([kind, ""])
	var stuck: int = 0
	for v: Dictionary in eng.state["vehicles"]:
		if v["mode"] == "rail" and v["owner_id"] == "player" and int(v.get("waited", 0)) > 40:
			stuck += 1
	if stuck >= 3:
		out.append(["jam", ""])
	if mine > 5000000 and int(me["cash"]) > mine / 3:
		out.append(["rich", ""])
	for k: String in d["met"]:
		if not out.any(func(x: Array) -> bool: return x[0] == k):
			out.append([k, ""])
	d["met"] = []
	return out


static func _recent(eng: TycoonEngine, date: String) -> bool:
	var part: PackedStringArray = date.split(".")
	return int(eng.state["year"]) * 12 + int(eng.state["month"]) - int(part[0]) * 12 - int(part[1]) <= MONTHS


static func _print(eng: TycoonEngine, d: Dictionary) -> void:
	d["month"] = Ext.month_no(eng)
	var era: int = clampi(int(eng.state["era"]), 1, 5)
	var items: Array = []
	for lead: Array in _leads(eng, d):
		if items.size() < 2:
			_add(eng, d, items, lead[0], lead[1])
	var life: String = "life_space" if Lands.world(eng) == "space" else "life_%d" % era
	while items.size() < 3:
		if not _add(eng, d, items, life, ""):
			break
	_add(eng, d, items, "ad_%d" % era, "")
	if items.is_empty():
		return
	d["no"] = int(d["no"]) + 1
	(d["issues"] as Array).push_front({"no": d["no"], "year": eng.state["year"], "month": eng.state["month"], "items": items})
	while (d["issues"] as Array).size() > KEEP:
		(d["issues"] as Array).pop_back()
	eng._push_news("NEWS_PRESS", [], "info")


# 같은 종류에서 아직 싣지 않은 기사를 고른다. 다 실었으면 오래된 절반부터 다시 돈다(막 실은 기사가 바로 또 나오지 않게)
static func _add(eng: TycoonEngine, d: Dictionary, items: Array, kind: String, town: String) -> bool:
	var all: Array = Gazette.of(kind)
	var taken: Array = items.map(func(x: Dictionary) -> String: return x["id"])
	var left: Array = all.filter(func(s: Dictionary) -> bool: return not (d["used"] as Array).has(s["id"]) and not taken.has(s["id"]))
	if left.is_empty():
		var ids: Array = all.map(func(s: Dictionary) -> String: return s["id"])
		var spent: Array = (d["used"] as Array).filter(func(id: String) -> bool: return ids.has(id))
		for id: String in spent.slice(0, ceili(spent.size() * 0.5)):
			(d["used"] as Array).erase(id)
		left = all.filter(func(s: Dictionary) -> bool: return not (d["used"] as Array).has(s["id"]) and not taken.has(s["id"]))
	if left.is_empty():
		return false
	var pick: Dictionary = left[absi(hash([eng.state["config"]["seed"], d["no"], kind, items.size()])) % left.size()]
	(d["used"] as Array).append(pick["id"])
	if town == "":
		var towns: Array = eng.state["towns"]
		town = towns[absi(hash([d["no"], pick["id"]])) % towns.size()]["id"]
	var rivals: Array = (eng.state["companies"] as Array).filter(func(c: Dictionary) -> bool: return not c["is_human"] and c["active"])
	items.append({"id": pick["id"], "when": kind, "town": town, "rival": "" if rivals.is_empty() else rivals[absi(hash([d["no"], "r"])) % rivals.size()]["id"], "year": int(eng.state["year"])})
	return true
