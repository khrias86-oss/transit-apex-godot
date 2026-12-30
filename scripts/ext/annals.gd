extends RefCounted

# 기록실. 달마다 회사들의 형편, 화물 시세, 도시 인구를 적고, 회사마다 큰일을 연혁으로 남긴다.
# 보기만 하는 것이라 돈이나 규칙에는 영향이 없고, 엔진의 난수도 쓰지 않는다.

const ID: String = "annals"
const RULES: Dictionary = {}
const KEEP: int = 60             # 달 기록을 남기는 달 수
const LINES_AT: Array = [5, 10, 20, 40, 80]
const FLEET_AT: Array = [10, 30, 60, 120, 250]
const WORTH_AT: Array = [1000000, 3000000, 10000000, 30000000, 100000000, 300000000, 1000000000]


static func fresh(eng: TycoonEngine) -> Dictionary:
	var d: Dictionary = {"log": [], "firms": {}, "fare": {}, "towns": {}, "top": ""}
	for c: Dictionary in eng.state["companies"]:
		_note(eng, d, c["id"], "ANN_START", ["@" + String(c["name"])])
		if Ext.month_no(eng) <= 1:
			d["log"][-1]["date"] = "%d.01" % int(eng.state["year"])
		var rich: int = WORTH_AT.filter(func(w: int) -> bool: return FinanceSystem.get_valuation(eng, c) >= w).size()
		d["firms"][c["id"]] = {"worth": [], "rev": [], "modes": [], "lines": 0, "fleet": 0, "rich": rich, "public": bool(c.get("is_public", false)), "gone": not bool(c.get("active", true)), "mission": ""}
	return d


static func handle(_eng: TycoonEngine, _comp: Dictionary, _cmd: Dictionary) -> Dictionary:
	return Msg.fail("ERR_UNKNOWN_COMMAND")


static func worth(_eng: TycoonEngine) -> int:
	return 0


static func _note(eng: TycoonEngine, d: Dictionary, who: String, code: String, args: Array = []) -> void:
	(d["log"] as Array).append({"date": "%d.%02d" % [int(eng.state["year"]), int(eng.state["month"])], "who": who, "code": code, "args": args})


static func _push(book: Dictionary, key: String, value: Variant) -> void:
	var a: Array = book.get_or_add(key, [])
	a.append(value)
	if a.size() > KEEP:
		a.pop_front()


# 지금 이 화물의 값이 기본 운임의 몇 배인가(시세 × 경기 × 탄소 부담)
static func index(eng: TycoonEngine, cargo: String) -> float:
	var m: float = float(eng.state["market_mult"].get(cargo, 1.0)) * float(Balance.ECONOMY_MULT.get(eng.state["economy_phase"], 1.0))
	if int(eng.state["era"]) >= 4:
		m *= 1.0 - float(GameData.CARGOS[cargo]["carbon"]) * 0.9
	return m


static func month(eng: TycoonEngine) -> void:
	var d: Dictionary = Ext.data(eng, ID)
	for c: String in GameData.CARGOS:
		if int(GameData.CARGOS[c]["era"]) <= int(eng.state["era"]):
			_push(d["fare"], c, snappedf(index(eng, c), 0.001))
	for t: Dictionary in eng.state["towns"]:
		_push(d["towns"], t["id"], int(t["population"]))
	var best: String = ""
	var most: int = 0
	for c: Dictionary in eng.state["companies"]:
		var id: String = c["id"]
		if not d["firms"].has(id):
			_note(eng, d, id, "ANN_START", ["@" + String(c["name"])])
			d["firms"][id] = {"worth": [], "rev": [], "modes": [], "lines": 0, "fleet": 0, "rich": 0, "public": false, "gone": false, "mission": ""}
		var f: Dictionary = d["firms"][id]
		if not bool(c.get("active", true)) and not c["is_human"]:
			if not f["gone"]:
				f["gone"] = true
				var by: Dictionary = eng.get_company(String(c.get("acquired_by", ""))) if String(c.get("acquired_by", "")) != "" else {}
				_note(eng, d, id, "ANN_CLOSED" if by.is_empty() else "ANN_BOUGHT", [] if by.is_empty() else ["@" + String(by["name"])])
				if not by.is_empty():
					_note(eng, d, by["id"], "ANN_TOOK", ["@" + String(c["name"])])
			continue
		var value: int = FinanceSystem.get_valuation(eng, c)
		_push(f, "worth", value)
		_push(f, "rev", int((c["report"] as Dictionary).get("rev", 0)))
		if value > most:
			most = value
			best = id
		var lines: Array = (eng.state["routes"] as Array).filter(func(r: Dictionary) -> bool: return r["owner_id"] == id)
		for r: Dictionary in lines:
			if not (f["modes"] as Array).has(r["mode"]):
				f["modes"].append(r["mode"])
				_note(eng, d, id, "ANN_FIRST_" + String(r["mode"]).to_upper())
		_step(eng, d, id, f, "lines", lines.size(), LINES_AT, "ANN_LINES", false)
		_step(eng, d, id, f, "fleet", (eng.state["vehicles"] as Array).filter(func(v: Dictionary) -> bool: return v["owner_id"] == id).size(), FLEET_AT, "ANN_FLEET", false)
		_step(eng, d, id, f, "rich", value, WORTH_AT, "ANN_WORTH", true)
		if bool(c.get("is_public", false)) and not f["public"]:
			f["public"] = true
			_note(eng, d, id, "ANN_PUBLIC")
	if best != "" and best != d["top"]:
		# 처음 재는 달은 순위가 바뀐 것이 아니다
		if d["top"] != "" and (eng.state["companies"] as Array).size() > 1:
			_note(eng, d, best, "ANN_TOP")
		d["top"] = best
	var now: Dictionary = eng.state.get("mission", {})
	var me: Dictionary = d["firms"].get("player", {})
	if not now.is_empty() and now["medal"] != "" and not me.is_empty() and me["mission"] != now["id"]:
		me["mission"] = now["id"]
		_note(eng, d, "player", "ANN_MISSION_" + String(now["medal"]).to_upper(), [now["id"]])


static func _step(eng: TycoonEngine, d: Dictionary, id: String, f: Dictionary, key: String, now: int, marks: Array, code: String, money: bool) -> void:
	# 한 달에 여러 고비를 넘었으면 가장 높은 것만 적는다
	var got: int = -1
	while int(f[key]) < marks.size() and now >= int(marks[int(f[key])]):
		got = int(marks[int(f[key])])
		f[key] = int(f[key]) + 1
	if got >= 0:
		_note(eng, d, id, code, [Msg.money(got) if money else got])


static func story(eng: TycoonEngine, who: String = "") -> Array:
	var all: Array = Ext.data(eng, ID)["log"]
	return all.filter(func(e: Dictionary) -> bool: return who == "" or e["who"] == who)
