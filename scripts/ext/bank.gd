extends RefCounted

# 은행업. 우리 노선이 서는 도시의 예금을 모아 빌려준다. 공격적으로 빌려주면 이자가 크지만 불황에 떼인다.
# 예금은 연결된 도시 인구에서 나오므로 운송망이 커져야 은행도 큰다.

const ID: String = "bank"
const RULES: Dictionary = {
	"BANK_OPEN": {},
	"BANK_POLICY": {"stance": ["str", true, ["safe", "even", "bold"]]},
	"BANK_CAPITAL": {"amount": ["int", true, [-1000000000, 1000000000]]}
}
const LICENCE: int = 600000
const MIN_WORTH: int = 2500000
const START_CAPITAL: int = 900000
const DEPOSIT_PER_HEAD: float = 26.0
const RESERVE: float = 0.12        # 예금 가운데 남겨 두는 비율
const CAPITAL_RATIO: float = 0.10  # 대출 대비 자기자본 하한
# rate 연 대출 금리, bad 평상시 달마다 떼이는 비율
const STANCE: Dictionary = {"safe": {"rate": 0.058, "bad": 0.0004}, "even": {"rate": 0.072, "bad": 0.0011}, "bold": {"rate": 0.094, "bad": 0.0026}}
const STRESS: Dictionary = {"boom": 0.6, "stable": 1.0, "tightening": 1.9, "recession": 3.6}


static func fresh(_eng: TycoonEngine) -> Dictionary:
	return {"open": false, "capital": 0, "deposits": 0, "loans": 0, "stance": "even", "last": {}, "log": [], "runs": 0}


static func worth(eng: TycoonEngine) -> int:
	return int(Ext.data(eng, ID)["capital"])


static func handle(eng: TycoonEngine, comp: Dictionary, cmd: Dictionary) -> Dictionary:
	var d: Dictionary = Ext.data(eng, ID)
	if not comp["is_human"]:
		return Msg.fail("ERR_INVALID_COMPANY")
	match String(cmd["type"]):
		"BANK_OPEN":
			if d["open"]:
				return Msg.fail("ERR_BANK_OPEN")
			if eng.get_valuation(comp) < MIN_WORTH:
				return Msg.fail("ERR_BANK_WORTH", [Msg.money(MIN_WORTH)])
			if int(comp["cash"]) < LICENCE + START_CAPITAL:
				return Msg.fail("ERR_NEED_CASH", [Msg.money(LICENCE + START_CAPITAL)])
			comp["cash"] -= LICENCE + START_CAPITAL
			d["open"] = true
			d["capital"] = START_CAPITAL
			return Msg.ok("MSG_BANK_OPEN")
		"BANK_POLICY":
			d["stance"] = cmd["stance"]
			return Msg.ok("MSG_BANK_POLICY", ["@BANK_" + String(cmd["stance"]).to_upper()])
	if not d["open"]:
		return Msg.fail("ERR_BANK_CLOSED")
	var amt: int = cmd["amount"]
	if amt > int(comp["cash"]):
		return Msg.fail("ERR_NEED_CASH", [Msg.money(amt)])
	# 빼낼 때도 대출을 받치는 최소 자본은 남겨야 한다
	if amt < 0 and int(d["capital"]) + amt < maxi(START_CAPITAL / 2, int(float(d["loans"]) * CAPITAL_RATIO)):
		return Msg.fail("ERR_BANK_CAPITAL")
	comp["cash"] -= amt
	d["capital"] += amt
	return Msg.ok("MSG_BANK_CAPITAL", [Msg.money(int(d["capital"]))])


static func month(eng: TycoonEngine) -> void:
	var d: Dictionary = Ext.data(eng, ID)
	if not d["open"]:
		return
	var people: int = 0
	for t: Dictionary in GoalSystem.connected_towns(eng, "player"):
		people += int(t["population"])
	var phase: String = eng.state["economy_phase"]
	# 예금은 목표를 향해 천천히 모인다. 최근에 크게 떼였으면 손님이 떠난다
	var goal: float = float(people) * DEPOSIT_PER_HEAD * (1.0 if phase != "recession" else 0.85) * pow(0.8, float(d["runs"]))
	d["deposits"] = int(lerpf(float(d["deposits"]), goal, 0.10))
	var plan: Dictionary = STANCE[d["stance"]]
	var room: float = minf(float(d["deposits"]) * (1.0 - RESERVE) + float(d["capital"]) * 0.8, float(d["capital"]) / CAPITAL_RATIO)
	var push: float = {"safe": 0.60, "even": 0.78, "bold": 0.95}[d["stance"]]
	d["loans"] = int(lerpf(float(d["loans"]), room * push, 0.12))
	var income: float = float(d["loans"]) * float(plan["rate"]) / 12.0
	var cost: float = float(d["deposits"]) * 0.022 / 12.0 + 4000.0 + float(d["deposits"]) * 0.0006
	var bad: float = float(d["loans"]) * float(plan["bad"]) * float(STRESS.get(phase, 1.0)) * (1.0 + 0.7 * Ext.noise(eng, "bad"))
	var net: int = int(income - cost - bad)
	d["loans"] = int(float(d["loans"]) - bad)
	d["capital"] += net
	d["runs"] = clampi(int(d["runs"]) + (1 if net < -int(d["capital"]) / 40 else -1), 0, 4)
	# 남는 자본은 달마다 본사로 배당한다
	var need: int = maxi(START_CAPITAL, int(float(d["loans"]) * CAPITAL_RATIO * 1.25))
	var dividend: int = clampi(int(d["capital"]) - need, 0, maxi(0, net))
	d["capital"] -= dividend
	if dividend > 0:
		Ext.pay(eng.get_player(), dividend)
	d["last"] = {"income": int(income), "cost": int(cost), "bad": int(bad), "net": net, "dividend": dividend}
	(d["log"] as Array).append(net)
	if (d["log"] as Array).size() > 60:
		(d["log"] as Array).pop_front()
	if int(d["capital"]) <= 0:
		# 은행이 무너지면 예금 일부를 본사가 물어 준다
		var bill: int = int(float(d["deposits"]) * 0.05)
		eng.get_player()["cash"] -= bill
		eng._push_news("NEWS_BANK_FAILED", [Msg.money(bill)], "alert")
		eng.state["ext"][ID] = fresh(eng)
