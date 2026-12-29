extends RefCounted

# 상품 거래(트레이딩). 화물 시세가 쌀 때 사서 창고에 두었다가 비쌀 때 판다.
# 같은 시세가 그 화물의 운임에도 걸리므로, 운송을 알면 거래도 보인다.

const ID: String = "goods"
const RULES: Dictionary = {
	"GOODS_TRADE": {"cargo": ["str", true, []], "lots": ["int", true, [-1000, 1000]]},
	"GOODS_STORE": {}
}
const LOT: int = 100               # 한 묶음의 수량
const SPREAD: float = 0.025
const RENT: float = 0.006          # 달마다 보관료(가치 대비)
const STORE_SIZE: int = 20         # 창고 한 동이 담는 묶음
const STORE_COST: int = 90000
const TRADED: Array = ["coal", "iron", "timber", "steel", "goods", "crude_oil", "fuel", "silicon", "lithium", "hydrogen", "grain", "cement"]


static func fresh(_eng: TycoonEngine) -> Dictionary:
	return {"stores": 1, "own": {}, "log": {}, "profit": 0}


static func options(eng: TycoonEngine) -> Array:
	return TRADED.filter(func(c: String) -> bool: return GameData.CARGOS.has(c) and int(GameData.CARGOS[c]["era"]) <= int(eng.state["era"]))


# 한 묶음 값
static func price(eng: TycoonEngine, cargo: String) -> float:
	return float(GameData.CARGOS[cargo]["price"]) * 0.45 * float(LOT) * float(eng.state["market_mult"].get(cargo, 1.0))


static func held(d: Dictionary) -> int:
	var n: int = 0
	for c: String in d["own"]:
		n += int(d["own"][c]["lots"])
	return n


static func worth(eng: TycoonEngine) -> int:
	var d: Dictionary = Ext.data(eng, ID)
	var sum: float = 0.0
	for c: String in d["own"]:
		sum += float(d["own"][c]["lots"]) * price(eng, c)
	return int(sum) + (int(d["stores"]) - 1) * STORE_COST / 2


static func handle(eng: TycoonEngine, comp: Dictionary, cmd: Dictionary) -> Dictionary:
	if not comp["is_human"]:
		return Msg.fail("ERR_INVALID_COMPANY")
	var d: Dictionary = Ext.data(eng, ID)
	if cmd["type"] == "GOODS_STORE":
		var bill: int = STORE_COST * int(d["stores"])
		if int(comp["cash"]) < bill:
			return Msg.fail("ERR_NEED_CASH", [Msg.money(bill)])
		comp["cash"] -= bill
		d["stores"] += 1
		return Msg.ok("MSG_GOODS_STORE", [int(d["stores"]) * STORE_SIZE])
	var cargo: String = cmd["cargo"]
	var lots: int = cmd["lots"]
	if lots == 0 or not options(eng).has(cargo):
		return Msg.fail("ERR_OUT_OF_RANGE", ["cargo"])
	var unit: float = price(eng, cargo)
	var own: Dictionary = d["own"].get(cargo, {"lots": 0, "cost": 0.0})
	if lots > 0:
		if held(d) + lots > int(d["stores"]) * STORE_SIZE:
			return Msg.fail("ERR_GOODS_FULL", [int(d["stores"]) * STORE_SIZE])
		var cost: int = ceili(unit * float(lots) * (1.0 + SPREAD))
		if cost > int(comp["cash"]):
			return Msg.fail("ERR_NEED_CASH", [Msg.money(cost)])
		comp["cash"] -= cost
		own["lots"] += lots
		own["cost"] += float(cost)
		d["own"][cargo] = own
		return Msg.ok("MSG_GOODS_BOUGHT", ["@" + String(GameData.CARGOS[cargo]["name"]), lots, Msg.money(cost)])
	var n: int = mini(-lots, int(own["lots"]))
	if n <= 0:
		return Msg.fail("ERR_GOODS_NONE")
	var got: int = int(unit * float(n) * (1.0 - SPREAD))
	var basis: float = float(own["cost"]) * float(n) / float(own["lots"])
	comp["cash"] += got
	comp["side_income"] = int(comp.get("side_income", 0)) + int(float(got) - basis)
	d["profit"] += int(float(got) - basis)
	own["lots"] -= n
	own["cost"] -= basis
	if int(own["lots"]) <= 0:
		d["own"].erase(cargo)
	return Msg.ok("MSG_GOODS_SOLD", ["@" + String(GameData.CARGOS[cargo]["name"]), n, Msg.money(got)], {"gain": int(float(got) - basis)})


static func month(eng: TycoonEngine) -> void:
	var d: Dictionary = Ext.data(eng, ID)
	var rent: float = 0.0
	for c: String in d["own"]:
		rent += float(d["own"][c]["lots"]) * price(eng, c) * RENT
	if rent >= 1.0:
		Ext.pay(eng.get_player(), -int(rent))
		d["profit"] -= int(rent)
	for c: String in options(eng):
		var log_arr: Array = (d["log"] as Dictionary).get_or_add(c, [])
		log_arr.append(snappedf(float(eng.state["market_mult"].get(c, 1.0)), 0.01))
		if log_arr.size() > 48:
			log_arr.pop_front()
