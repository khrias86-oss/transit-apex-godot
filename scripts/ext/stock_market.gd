extends RefCounted

# 증권 투자. 지도 밖 상장사 여덟 곳. 업종마다 경기에 다르게 반응하고, 가끔 사건이 난다.
# 공짜 돈이 되지 않게: 살 때와 팔 때 값이 다르고(수수료), 오래 들고 있을 때의 평균 수익은 대출 이자와 비슷하다.

const ID: String = "stock"
const RULES: Dictionary = {"STOCK_TRADE": {"sym": ["str", true, []], "qty": ["int", true, [-1000000, 1000000]]}}
const FEE: float = 0.008
const MAX_SHARE: float = 0.35   # 순자산 가운데 주식에 넣을 수 있는 한도
# drift 달마다 기대 수익, vol 흔들림, beta 경기 민감도, div 연 배당률
const FIRMS: Dictionary = {
	"HAEN": {"name": "Haeon Shipyards", "sector": "ship", "price": 42.0, "drift": 0.0020, "vol": 0.060, "beta": 1.3, "div": 0.030},
	"ORBT": {"name": "Orbit Radio", "sector": "tech", "price": 18.0, "drift": 0.0042, "vol": 0.095, "beta": 1.5, "div": 0.0},
	"GRNF": {"name": "Greenfield Foods", "sector": "food", "price": 27.0, "drift": 0.0016, "vol": 0.028, "beta": 0.4, "div": 0.045},
	"VLKA": {"name": "Velka Chemicals", "sector": "chem", "price": 35.0, "drift": 0.0022, "vol": 0.055, "beta": 1.1, "div": 0.028},
	"LUMN": {"name": "Lumen Power", "sector": "utility", "price": 51.0, "drift": 0.0012, "vol": 0.022, "beta": 0.3, "div": 0.055},
	"MRDS": {"name": "Meridian Motors", "sector": "auto", "price": 24.0, "drift": 0.0026, "vol": 0.070, "beta": 1.4, "div": 0.022},
	"SOLB": {"name": "Solberg Steel", "sector": "steel", "price": 31.0, "drift": 0.0016, "vol": 0.062, "beta": 1.2, "div": 0.034},
	"AURA": {"name": "Auralis Pharma", "sector": "pharma", "price": 22.0, "drift": 0.0034, "vol": 0.080, "beta": 0.7, "div": 0.008}
}
const PULL: Dictionary = {"boom": 0.014, "stable": 0.002, "tightening": -0.008, "recession": -0.020}


static func fresh(_eng: TycoonEngine) -> Dictionary:
	var price: Dictionary = {}
	var log: Dictionary = {}
	for s: String in FIRMS:
		price[s] = float(FIRMS[s]["price"])
		log[s] = [float(FIRMS[s]["price"])]
	return {"price": price, "log": log, "own": {}, "profit": 0, "news": []}


static func value(eng: TycoonEngine) -> int:
	var d: Dictionary = Ext.data(eng, ID)
	var sum: float = 0.0
	for s: String in d["own"]:
		sum += float(d["own"][s]["qty"]) * float(d["price"][s])
	return int(sum)


static func worth(eng: TycoonEngine) -> int:
	return value(eng)


static func room(eng: TycoonEngine, comp: Dictionary) -> int:
	return maxi(0, int(float(maxi(0, eng.get_valuation(comp))) * MAX_SHARE) - value(eng))


static func handle(eng: TycoonEngine, comp: Dictionary, cmd: Dictionary) -> Dictionary:
	var sym: String = cmd["sym"]
	var qty: int = cmd["qty"]
	if not FIRMS.has(sym) or qty == 0 or not comp["is_human"]:
		return Msg.fail("ERR_OUT_OF_RANGE", ["sym"])
	var d: Dictionary = Ext.data(eng, ID)
	var price: float = d["price"][sym]
	var own: Dictionary = d["own"].get(sym, {"qty": 0, "cost": 0.0})
	if qty > 0:
		var cost: int = ceili(float(qty) * price * (1.0 + FEE))
		if cost > int(comp["cash"]):
			return Msg.fail("ERR_NEED_CASH", [Msg.money(cost)])
		if int(float(qty) * price) > room(eng, comp):
			return Msg.fail("ERR_STOCK_LIMIT", [roundi(MAX_SHARE * 100.0)])
		comp["cash"] -= cost
		own["qty"] += qty
		own["cost"] += float(cost)
		d["own"][sym] = own
		return Msg.ok("MSG_SEC_BOUGHT", ["@" + String(FIRMS[sym]["name"]), qty, Msg.money(cost)])
	var n: int = mini(-qty, int(own["qty"]))
	if n <= 0:
		return Msg.fail("ERR_STOCK_NONE")
	var got: int = int(float(n) * price * (1.0 - FEE))
	var basis: float = float(own["cost"]) * float(n) / float(own["qty"])
	comp["cash"] += got
	d["profit"] += int(float(got) - basis)
	own["qty"] -= n
	own["cost"] -= basis
	if int(own["qty"]) <= 0:
		d["own"].erase(sym)
	return Msg.ok("MSG_SEC_SOLD", ["@" + String(FIRMS[sym]["name"]), n, Msg.money(got)], {"gain": int(float(got) - basis)})


static func month(eng: TycoonEngine) -> void:
	var d: Dictionary = Ext.data(eng, ID)
	var mood: float = float(PULL.get(eng.state["economy_phase"], 0.0))
	var wind: float = Ext.noise(eng, "index") * 0.022
	for s: String in FIRMS:
		var f: Dictionary = FIRMS[s]
		var step: float = float(f["drift"]) + (mood + wind) * float(f["beta"]) + Ext.noise(eng, s) * float(f["vol"])
		# 달마다 1.5% 확률로 회사 사정이 크게 바뀐다
		var roll: float = Ext.noise(eng, [s, "event"])
		if absf(roll) > 0.985:
			step += 0.22 if roll > 0.0 else -0.22
			(d["news"] as Array).push_front({"sym": s, "up": roll > 0.0, "date": "%d.%02d" % [eng.state["year"], eng.state["month"]]})
			d["news"] = (d["news"] as Array).slice(0, 12)
			if (d["own"] as Dictionary).has(s):
				eng._push_news("NEWS_STOCK_UP" if roll > 0.0 else "NEWS_STOCK_DOWN", ["@" + String(f["name"])], "market")
		# 처음 값에서 너무 멀어지면 되돌아오려는 힘
		var far: float = log(float(d["price"][s]) / float(f["price"])) - float(f["drift"]) * float(Ext.month_no(eng))
		d["price"][s] = snappedf(clampf(float(d["price"][s]) * exp(step - far * 0.012), 0.5, 99999.0), 0.01)
		var log_arr: Array = d["log"][s]
		log_arr.append(d["price"][s])
		if log_arr.size() > 72:
			log_arr.pop_front()
	if int(eng.state["month"]) % 3 == 1:
		var paid: float = 0.0
		for s: String in d["own"]:
			paid += float(d["own"][s]["qty"]) * float(d["price"][s]) * float(FIRMS[s]["div"]) / 4.0
		if paid >= 1.0:
			Ext.pay(eng.get_player(), int(paid))
			d["profit"] += int(paid)
