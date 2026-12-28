class_name FinanceSystem
extends RefCounted

# 기업 가치, 채권, 상장, 주식, 인수. 상태는 TycoonEngine이 갖고, 여기에는 규칙만 둔다.


static func get_valuation(eng: TycoonEngine, comp: Dictionary) -> int:
	var cid: String = comp["id"]
	var st_val: int = 0
	for s in eng.state["stations"]:
		if s["owner_id"] == cid:
			st_val += 85000
	var veh_val: int = 0
	for v in eng.state["vehicles"]:
		if v["owner_id"] == cid:
			veh_val += int(GameData.get_vehicle_spec(v["spec_id"])["cost"])
	var ind_val: int = 0
	for ind in eng.state["industries"]:
		var pct: int = int(ind["owner_shares"].get(cid, 0))
		if pct > 0:
			ind_val += int(float(ind["valuation"]) * float(pct) / 100.0)
	var bond_debt: int = 0
	for b in comp["bonds"]:
		bond_debt += int(b["principal"])
	return maxi(150000, int(comp["cash"]) - int(comp["loan"]) - bond_debt + st_val + veh_val + ind_val + maxi(0, int(comp["quarterly_profit"])) * 5)


static func cmd_issue_bond(eng: TycoonEngine, comp: Dictionary, principal: int) -> Dictionary:
	if comp["bonds"].size() >= 3:
		return {"ok": false, "message": "Max 3 active corporate bonds"}
	var rate_map: Dictionary = {"AAA": 0.036, "AA": 0.044, "A": 0.052, "BBB": 0.068, "B": 0.095}
	var rate: float = float(rate_map.get(comp["credit_rating"], 0.06))
	comp["bonds"].append({
		"principal": principal,
		"rate": rate,
		"months_left": 60
	})
	comp["cash"] += principal
	if comp["is_human"]:
		eng.sfx_requested.emit("cash")
	return {"ok": true, "message": "Issued 5-Yr Bond +$%dK at %.1f%% APR" % [principal / 1000, rate * 100.0]}


static func cmd_launch_ipo(eng: TycoonEngine, comp: Dictionary, float_pct: int) -> Dictionary:
	if comp["is_public"]:
		return {"ok": false, "message": "Already publicly traded"}
	var val: int = get_valuation(eng, comp)
	if val < 1000000:
		return {"ok": false, "message": "Need $1.0M valuation for IPO (Current: $%.2fM)" % (float(val) / 1000000.0)}
	var prem: float = 1.25 if eng.state["economy_phase"] == "boom" else (0.88 if eng.state["economy_phase"] == "recession" else 1.08)
	var proceeds: int = int(float(val) * (float(float_pct) / 100.0) * prem)
	comp["is_public"] = true
	comp["cash"] += proceeds
	comp["max_loan"] += 1500000
	comp["shareholders"] = {"self": 100 - float_pct, "public": float_pct}
	comp["share_price"] = snappedf((float(val) * prem) / float(comp["total_shares"]), 0.01)
	comp["share_history"].append(comp["share_price"])
	eng._push_news("%s Goes Public (IPO)!" % comp["name"], "Raised $%.2fM at $%.2f/share (%d%% float)." % [proceeds / 1000000.0, comp["share_price"], float_pct], "corporate")
	return {"ok": true, "message": "IPO Success! +$%.2fM cash raised!" % (proceeds / 1000000.0)}


static func cmd_secondary_offering(eng: TycoonEngine, comp: Dictionary, pct: int) -> Dictionary:
	if not comp["is_public"]:
		return {"ok": false, "message": "Must complete IPO first"}
	var founder: int = int(comp["shareholders"].get("self", 0))
	if founder - pct < 35:
		return {"ok": false, "message": "Must retain at least 35%% controlling stake"}
	var proceeds: int = int(float(comp["share_price"]) * float(comp["total_shares"]) * (float(pct) / 100.0) * 0.94)
	comp["cash"] += proceeds
	comp["shareholders"]["self"] = founder - pct
	comp["shareholders"]["public"] = int(comp["shareholders"].get("public", 0)) + pct
	comp["share_price"] = snappedf(maxf(0.4, float(comp["share_price"]) * 0.94), 0.01)
	comp["share_history"].append(comp["share_price"])
	if comp["is_human"]:
		eng.sfx_requested.emit("cash")
	return {"ok": true, "message": "Secondary offering raised +$%.2fM (-6%% dilution)" % (float(proceeds) / 1000000.0)}


static func cmd_buyback(eng: TycoonEngine, comp: Dictionary, pct: int) -> Dictionary:
	if not comp["is_public"]: return {"ok": false, "message": "IPO required first"}
	var avail: int = int(comp["shareholders"].get("public", 0))
	var buy: int = mini(pct, avail)
	if buy <= 0: return {"ok": false, "message": "No public float available"}
	var cost: int = int(float(comp["share_price"]) * float(comp["total_shares"]) * (float(buy) / 100.0) * 1.05)
	if int(comp["cash"]) < cost: return {"ok": false, "message": "Insufficient cash for buyback"}
	comp["cash"] -= cost
	comp["shareholders"]["public"] = avail - buy
	comp["shareholders"]["self"] = int(comp["shareholders"]["self"]) + buy
	comp["share_price"] = snappedf(float(comp["share_price"]) * 1.06, 0.01)
	comp["share_history"].append(comp["share_price"])
	return {"ok": true, "message": "Bought back %d%% shares (+6%% stock price)" % buy}


static func cmd_trade_stock(eng: TycoonEngine, comp: Dictionary, target_id: String, delta_pct: int) -> Dictionary:
	var target: Dictionary = eng.get_company(target_id)
	if target.is_empty() or not target["active"] or not target["is_public"]:
		return {"ok": false, "message": "Rival must be publicly listed (IPO) first"}
	var mcap: float = float(target["share_price"]) * float(target["total_shares"])
	var held: int = int(target["shareholders"].get(comp["id"], 0))
	var pub: int = int(target["shareholders"].get("public", 0))
	if delta_pct > 0:
		var from_pub: int = mini(delta_pct, pub)
		var from_self: int = maxi(0, delta_pct - from_pub)
		var founder: int = int(target["shareholders"].get("self", 0))
		if from_self > founder: return {"ok": false, "message": "No shares left"}
		var cost: int = int(mcap * (float(from_pub) / 100.0) * 1.04 + mcap * (float(from_self) / 100.0) * 1.35)
		if int(comp["cash"]) < cost: return {"ok": false, "message": "Need $%dK to buy shares" % (cost / 1000)}
		comp["cash"] -= cost
		target["shareholders"]["public"] = pub - from_pub
		target["shareholders"]["self"] = founder - from_self
		target["shareholders"][comp["id"]] = held + delta_pct
		target["share_price"] = snappedf(float(target["share_price"]) * 1.04, 0.01)
		return {"ok": true, "message": "Acquired +%d%% of %s (Total: %d%%)" % [delta_pct, target["name"], held + delta_pct]}
	return {"ok": false, "message": "Unsupported trade"}


static func cmd_hostile_takeover(eng: TycoonEngine, comp: Dictionary, target_id: String) -> Dictionary:
	var target: Dictionary = eng.get_company(target_id)
	if target.is_empty() or not target["active"]: return {"ok": false, "message": "Invalid target"}
	var held: int = int(target["shareholders"].get(comp["id"], 0))
	if held < 50: return {"ok": false, "message": "Hold at least 50%% shares first (Current: %d%%)" % held}
	var buyout: int = int(float(target["share_price"]) * float(target["total_shares"]) * (float(100 - held) / 100.0) * 1.25)
	if int(comp["cash"]) < buyout: return {"ok": false, "message": "Need $%dK to complete buyout" % (buyout / 1000)}
	comp["cash"] -= buyout
	for t in eng.state["tiles"]:
		if t["rail_owner"] == target_id: t["rail_owner"] = comp["id"]
		if t["road_owner"] == target_id: t["road_owner"] = comp["id"]
	for s in eng.state["stations"]:
		if s["owner_id"] == target_id: s["owner_id"] = comp["id"]
	for r in eng.state["routes"]:
		if r["owner_id"] == target_id: r["owner_id"] = comp["id"]
	for v in eng.state["vehicles"]:
		if v["owner_id"] == target_id: v["owner_id"] = comp["id"]
	target["active"] = false
	target["acquired_by"] = comp["id"]
	eng.structures_changed.emit()
	eng.infra_changed.emit()
	eng._push_news("Hostile M&A: %s Acquires %s!" % [comp["name"], target["name"]], "All stations, rail corridors, and fleet assets absorbed.", "corporate")
	return {"ok": true, "message": "Hostile Takeover Complete! Absorbed %s!" % target["name"]}


static func cmd_take_loan(_eng: TycoonEngine, comp: Dictionary, amount: int) -> Dictionary:
	var amt: int = mini(amount, int(comp["max_loan"]) - int(comp["loan"]))
	if amt <= 0:
		return Msg.fail("ERR_LOAN_LIMIT")
	comp["loan"] += amt
	comp["cash"] += amt
	return Msg.ok("MSG_LOAN_TAKEN", [Msg.money(amt)])


static func cmd_repay_loan(_eng: TycoonEngine, comp: Dictionary, amount: int) -> Dictionary:
	var rep: int = mini(amount, mini(int(comp["loan"]), int(comp["cash"])))
	if rep <= 0:
		return Msg.fail("ERR_CANNOT_REPAY")
	comp["loan"] -= rep
	comp["cash"] -= rep
	return Msg.ok("MSG_LOAN_REPAID", [Msg.money(rep)])


static func cmd_set_dividend(_eng: TycoonEngine, comp: Dictionary, rate: float) -> Dictionary:
	comp["dividend_rate"] = rate
	return Msg.ok("MSG_DIVIDEND_SET", [roundi(rate * 100.0)])
