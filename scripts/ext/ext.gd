class_name Ext
extends RefCounted

# 부속 사업과 앞으로 더할 확장의 등록소. 확장 하나는 파일 하나이며 아래 함수를 갖는다(없으면 건너뛴다).
#   const ID, const RULES(명령 형식), static fresh(eng) -> Dictionary(처음 상태)
#   static handle(eng, comp, cmd) -> Dictionary, static month(eng), static quarter(eng), static worth(eng, comp) -> int
# 상태는 state["ext"][ID]에만 둔다. 그래서 확장을 더하거나 빼도 다른 저장 내용이 상하지 않는다.

const MODULES: Dictionary = {
	"stock": preload("res://scripts/ext/stock_market.gd"),
	"bank": preload("res://scripts/ext/bank.gd"),
	"goods": preload("res://scripts/ext/commodity_desk.gd"),
	"trade": preload("res://scripts/ext/foreign_trade.gd"),
	"mfg": preload("res://scripts/ext/manufacturing.gd"),
	"lab": preload("res://scripts/ext/lab.gd"),
	"staff": preload("res://scripts/ext/staff.gd"),
	"press": preload("res://scripts/ext/press.gd"),
	"annals": preload("res://scripts/ext/annals.gd")
}


static func data(eng: TycoonEngine, id: String) -> Dictionary:
	var all: Dictionary = eng.state.get_or_add("ext", {})
	if not all.has(id):
		all[id] = MODULES[id].fresh(eng)
	return all[id]


static func rule_for(type: String) -> Variant:
	for id: String in MODULES:
		if (MODULES[id].RULES as Dictionary).has(type):
			return MODULES[id].RULES[type]
	return null


static func handle(eng: TycoonEngine, comp: Dictionary, cmd: Dictionary) -> Dictionary:
	for id: String in MODULES:
		if (MODULES[id].RULES as Dictionary).has(cmd["type"]):
			return MODULES[id].handle(eng, comp, cmd)
	return Msg.fail("ERR_UNKNOWN_COMMAND")


static func month(eng: TycoonEngine) -> void:
	for id: String in MODULES:
		data(eng, id)
		MODULES[id].month(eng)


# 부속 사업에 들어 있는 플레이어 재산(순자산에 더한다)
static func worth(eng: TycoonEngine, comp: Dictionary) -> int:
	if not comp["is_human"]:
		return 0
	var sum: int = 0
	for id: String in MODULES:
		if (eng.state.get("ext", {}) as Dictionary).has(id):
			sum += int(MODULES[id].worth(eng))
	return sum


# 씨앗·달·이름으로 정해지는 -1~1 난수. 엔진의 난수 흐름을 건드리지 않아 확장을 더해도 본게임 결과가 그대로다.
static func noise(eng: TycoonEngine, key: Variant) -> float:
	var h: int = hash([int(eng.state["config"]["seed"]), month_no(eng), key])
	return float(absi(h) % 20001) / 10000.0 - 1.0


static func month_no(eng: TycoonEngine) -> int:
	return int(eng.state["tick"]) / (TycoonEngine.TICKS_PER_DAY * TycoonEngine.DAYS_PER_MONTH)


static func pay(comp: Dictionary, amount: int) -> void:
	comp["cash"] = int(comp["cash"]) + amount
	comp["side_income"] = int(comp.get("side_income", 0)) + amount
