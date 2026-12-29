class_name FinanceSystem
extends RefCounted

# 기업 가치, 대출·채권, 상장·주식, 인수, 월·분기 정산, 파산. 규칙만 두고 상태는 TycoonEngine이 갖는다.


# ===== 가치 평가 =====
static func hard_assets(eng: TycoonEngine, comp: Dictionary) -> int:
	var cid: String = comp["id"]
	var total: float = 0.0
	for s: Dictionary in eng.state["stations"]:
		if s["owner_id"] == cid:
			total += float(s["cost"]) * Balance.STATION_ASSET_RATE
	for v: Dictionary in eng.state["vehicles"]:
		if v["owner_id"] == cid:
			total += float(OpsSystem.vehicle_value(eng, v))
	total += float(_track_worth(eng).get(cid, 0.0))
	for ind: Dictionary in eng.state["industries"]:
		total += float(ind["valuation"]) * float(ind["owner_shares"].get(cid, 0)) / 100.0
	return int(total)


# 회사마다 깔아 둔 선로와 도로의 값. 지도 전체를 훑으므로 길이 바뀌었을 때만 다시 센다
static func _track_worth(eng: TycoonEngine) -> Dictionary:
	if eng.track_worth.get("version", -1) == eng.infra_version:
		return eng.track_worth
	var out: Dictionary = {"version": eng.infra_version}
	for t: Dictionary in eng.state["tiles"]:
		if t["rail_owner"] != "" and t["station_id"] == "":
			var unit: int = [0, int(GameData.COSTS["rail"]), int(GameData.COSTS["rail"]) + int(GameData.COSTS["rail_double"]), int(GameData.COSTS["hyperloop"])][int(t["rail_level"])] + (int(GameData.COSTS["rail_fast"]) - int(GameData.COSTS["rail"]) - int(GameData.COSTS["rail_double"]) if t.get("fast_rail", false) else 0)
			out[t["rail_owner"]] = float(out.get(t["rail_owner"], 0.0)) + float(unit) * Balance.TRACK_ASSET_RATE
		if t["road_owner"] != "":
			out[t["road_owner"]] = float(out.get(t["road_owner"], 0.0)) + float(GameData.COSTS["road_fast"] if t.get("fast_road", false) else GameData.COSTS["road"]) * Balance.TRACK_ASSET_RATE
	eng.track_worth = out
	return out


static func debt(comp: Dictionary) -> int:
	var total: int = int(comp["loan"])
	for b: Dictionary in comp["bonds"]:
		total += int(b["principal"])
	return total


static func get_valuation(eng: TycoonEngine, comp: Dictionary) -> int:
	return int(comp["cash"]) + hard_assets(eng, comp) - debt(comp) + Ext.worth(eng, comp)


static func loan_limit(eng: TycoonEngine, comp: Dictionary) -> int:
	var raw: int = Balance.LOAN_BASE + int(float(hard_assets(eng, comp)) * Balance.LOAN_ASSET_RATE)
	return mini(Balance.LOAN_MAX, raw / 10000 * 10000)


static func bond_limit(eng: TycoonEngine, comp: Dictionary) -> int:
	var worth: int = maxi(0, get_valuation(eng, comp))
	var outstanding: int = debt(comp) - int(comp["loan"])
	var cap: int = int(float(worth) * float(Balance.BOND_ASSET_RATE[comp["credit_rating"]])) - outstanding
	return maxi(0, cap / 10000 * 10000)


static func credit_rating(eng: TycoonEngine, comp: Dictionary) -> String:
	var ratio: float = float(debt(comp)) / float(maxi(100000, hard_assets(eng, comp) + maxi(0, int(comp["cash"]))))
	if int(comp["cash"]) < 0: return "B"
	if ratio < 0.12: return "AAA"
	if ratio < 0.30: return "AA"
	if ratio < 0.50: return "A"
	if ratio < 0.75: return "BBB"
	return "B"


# 주식 거래의 기준이 되는 시가총액. 주가가 뒤처져 있어도 순자산의 80% 아래로는 치지 않는다.
static func market_cap(eng: TycoonEngine, comp: Dictionary) -> float:
	var listed: float = float(comp["share_price"]) * float(comp["total_shares"])
	return maxf(listed, float(maxi(100000, get_valuation(eng, comp))) * 0.8)


# ===== 대출과 채권 =====
static func cmd_take_loan(eng: TycoonEngine, comp: Dictionary, amount: int) -> Dictionary:
	var amt: int = mini(amount, loan_limit(eng, comp) - int(comp["loan"]))
	if amt <= 0:
		return Msg.fail("ERR_LOAN_LIMIT")
	comp["loan"] += amt
	comp["cash"] += amt
	return Msg.ok("MSG_LOAN_TAKEN", [Msg.money(amt)], {"amount": amt})


static func cmd_repay_loan(_eng: TycoonEngine, comp: Dictionary, amount: int) -> Dictionary:
	var rep: int = mini(amount, mini(int(comp["loan"]), int(comp["cash"])))
	if rep <= 0:
		return Msg.fail("ERR_CANNOT_REPAY")
	comp["loan"] -= rep
	comp["cash"] -= rep
	return Msg.ok("MSG_LOAN_REPAID", [Msg.money(rep)], {"amount": rep})


static func cmd_issue_bond(eng: TycoonEngine, comp: Dictionary, principal: int) -> Dictionary:
	if (comp["bonds"] as Array).size() >= Balance.BOND_MAX_COUNT:
		return Msg.fail("ERR_BOND_COUNT", [Balance.BOND_MAX_COUNT])
	if principal < Balance.BOND_MIN:
		return Msg.fail("ERR_BOND_MIN", [Msg.money(Balance.BOND_MIN)])
	var limit: int = bond_limit(eng, comp)
	if principal > limit:
		return Msg.fail("ERR_BOND_LIMIT", [Msg.money(limit)])
	var rate: float = float(Balance.RATING_APR[comp["credit_rating"]]) + Balance.BOND_SPREAD
	comp["bonds"].append({"principal": principal, "rate": rate, "months_left": Balance.BOND_MONTHS})
	comp["cash"] += principal
	return Msg.ok("MSG_BOND_ISSUED", [Msg.money(principal), rate * 100.0])


static func cmd_set_dividend(_eng: TycoonEngine, comp: Dictionary, rate: float) -> Dictionary:
	comp["dividend_rate"] = rate
	return Msg.ok("MSG_DIVIDEND_SET", [roundi(rate * 100.0)])


# ===== 상장과 주식 =====
static func cmd_launch_ipo(eng: TycoonEngine, comp: Dictionary, float_pct: int) -> Dictionary:
	if comp["is_public"]:
		return Msg.fail("ERR_ALREADY_PUBLIC")
	var worth: int = get_valuation(eng, comp)
	if worth < Balance.IPO_MIN_WORTH:
		return Msg.fail("ERR_IPO_WORTH", [Msg.money(Balance.IPO_MIN_WORTH), Msg.money(worth)])
	var mood: float = float(Balance.IPO_MOOD.get(eng.state["economy_phase"], 1.0))
	var proceeds: int = int(float(worth) * float(float_pct) / 100.0 * mood * (1.0 - Balance.IPO_FEE))
	comp["is_public"] = true
	comp["cash"] += proceeds
	comp["shareholders"] = {"self": 100 - float_pct, "public": float_pct}
	comp["share_price"] = snappedf(float(worth) * mood / float(comp["total_shares"]), 0.01)
	comp["share_history"].append(comp["share_price"])
	eng._push_news("NEWS_IPO", ["@" + String(comp["name"]), Msg.money(proceeds)], "corporate")
	return Msg.ok("MSG_IPO_DONE", [Msg.money(proceeds)], {"proceeds": proceeds})


static func cmd_secondary_offering(eng: TycoonEngine, comp: Dictionary, pct: int) -> Dictionary:
	if not comp["is_public"]:
		return Msg.fail("ERR_NOT_PUBLIC")
	var founder: int = int(comp["shareholders"].get("self", 0))
	if founder - pct < Balance.FOUNDER_MIN_STAKE:
		return Msg.fail("ERR_FOUNDER_STAKE", [Balance.FOUNDER_MIN_STAKE])
	var proceeds: int = int(float(comp["share_price"]) * float(comp["total_shares"]) * float(pct) / 100.0 * (1.0 - Balance.TRADE_SPREAD - Balance.SHARE_IMPACT * float(pct)))
	comp["cash"] += proceeds
	comp["shareholders"]["self"] = founder - pct
	comp["shareholders"]["public"] = int(comp["shareholders"].get("public", 0)) + pct
	_move_price(comp, -pct)
	return Msg.ok("MSG_SECONDARY_DONE", [Msg.money(proceeds)], {"proceeds": proceeds})


static func cmd_buyback(eng: TycoonEngine, comp: Dictionary, pct: int) -> Dictionary:
	if not comp["is_public"]:
		return Msg.fail("ERR_NOT_PUBLIC")
	var buy: int = mini(pct, int(comp["shareholders"].get("public", 0)))
	if buy <= 0:
		return Msg.fail("ERR_NO_FLOAT")
	var cost: int = int(market_cap(eng, comp) * float(buy) / 100.0 * (1.0 + Balance.TRADE_SPREAD + Balance.SHARE_IMPACT * float(buy)))
	if int(comp["cash"]) < cost:
		return Msg.fail("ERR_NEED_CASH", [Msg.money(cost)])
	comp["cash"] -= cost
	comp["shareholders"]["public"] = int(comp["shareholders"]["public"]) - buy
	comp["shareholders"]["self"] = int(comp["shareholders"]["self"]) + buy
	_move_price(comp, buy)
	return Msg.ok("MSG_BUYBACK_DONE", [buy, Msg.money(cost)], {"cost": cost})


# 다른 회사 주식을 사거나(양수) 판다(음수). 많이 살수록 비싸고, 많이 팔수록 싸다.
static func cmd_trade_stock(eng: TycoonEngine, comp: Dictionary, target_id: String, delta_pct: int) -> Dictionary:
	var target: Dictionary = eng.get_company(target_id)
	if target.is_empty() or not target["active"] or not target["is_public"] or target_id == comp["id"]:
		return Msg.fail("ERR_TARGET_NOT_PUBLIC")
	var holders: Dictionary = target["shareholders"]
	var held: int = int(holders.get(comp["id"], 0))
	if delta_pct == 0:
		return Msg.fail("ERR_OUT_OF_RANGE", ["delta_pct"])
	if delta_pct < 0:
		var sell: int = mini(-delta_pct, held)
		if sell <= 0:
			return Msg.fail("ERR_NO_SHARES")
		var income: int = trade_quote(eng, target, -sell)
		comp["cash"] += income
		holders[comp["id"]] = held - sell
		holders["public"] = int(holders.get("public", 0)) + sell
		_move_price(target, -sell)
		return Msg.ok("MSG_STOCK_SOLD", [sell, Msg.money(income)], {"amount": income})
	var from_public: int = mini(delta_pct, int(holders.get("public", 0)))
	var from_founder: int = delta_pct - from_public
	if from_founder > int(holders.get("self", 0)):
		return Msg.fail("ERR_NO_SHARES")
	var cost: int = trade_quote(eng, target, delta_pct)
	if int(comp["cash"]) < cost:
		return Msg.fail("ERR_NEED_CASH", [Msg.money(cost)])
	comp["cash"] -= cost
	holders["public"] = int(holders.get("public", 0)) - from_public
	holders["self"] = int(holders.get("self", 0)) - from_founder
	holders[comp["id"]] = held + delta_pct
	_move_price(target, delta_pct)
	return Msg.ok("MSG_STOCK_BOUGHT", [delta_pct, held + delta_pct], {"amount": -cost})


# 지분을 살 때 내는 돈 또는 팔 때 받는 돈. 창업주 지분은 웃돈을 더 준다.
static func trade_quote(eng: TycoonEngine, target: Dictionary, delta_pct: int) -> int:
	var cap: float = market_cap(eng, target) if delta_pct > 0 else float(target["share_price"]) * float(target["total_shares"])
	var n: int = absi(delta_pct)
	var friction: float = Balance.TRADE_SPREAD + Balance.SHARE_IMPACT * float(n)
	if delta_pct < 0:
		return int(cap * float(n) / 100.0 * (1.0 - friction))
	var from_founder: int = maxi(0, n - int(target["shareholders"].get("public", 0)))
	return int(cap * (float(n) + float(from_founder) * 0.3) / 100.0 * (1.0 + friction))


static func _move_price(comp: Dictionary, pct: int) -> void:
	comp["share_price"] = snappedf(maxf(0.05, float(comp["share_price"]) * (1.0 + Balance.SHARE_IMPACT * float(pct))), 0.01)
	comp["share_history"].append(comp["share_price"])


static func takeover_price(eng: TycoonEngine, buyer: Dictionary, target: Dictionary) -> int:
	var held: int = int(target["shareholders"].get(buyer["id"], 0))
	return int(market_cap(eng, target) * float(100 - held) / 100.0 * Balance.TAKEOVER_PREMIUM)


static func cmd_hostile_takeover(eng: TycoonEngine, comp: Dictionary, target_id: String) -> Dictionary:
	var target: Dictionary = eng.get_company(target_id)
	if target.is_empty() or not target["active"] or target_id == comp["id"]:
		return Msg.fail("ERR_INVALID_COMPANY")
	var held: int = int(target["shareholders"].get(comp["id"], 0))
	if held < Balance.TAKEOVER_STAKE:
		return Msg.fail("ERR_TAKEOVER_STAKE", [Balance.TAKEOVER_STAKE, held])
	var price: int = takeover_price(eng, comp, target)
	if int(comp["cash"]) < price:
		return Msg.fail("ERR_NEED_CASH", [Msg.money(price)])
	comp["cash"] -= price
	comp["cash"] += maxi(0, int(target["cash"]))
	comp["loan"] += int(target["loan"])
	comp["bonds"].append_array(target["bonds"])
	for t: Dictionary in eng.state["tiles"]:
		if t["rail_owner"] == target_id: t["rail_owner"] = comp["id"]
		if t["road_owner"] == target_id: t["road_owner"] = comp["id"]
	for list_name: String in ["stations", "routes", "vehicles"]:
		for x: Dictionary in eng.state[list_name]:
			if x["owner_id"] == target_id:
				x["owner_id"] = comp["id"]
	for ind: Dictionary in eng.state["industries"]:
		var stake: int = int(ind["owner_shares"].get(target_id, 0))
		if stake > 0:
			ind["owner_shares"].erase(target_id)
			ind["owner_shares"][comp["id"]] = int(ind["owner_shares"].get(comp["id"], 0)) + stake
		if ind["priority_company"] == target_id or (stake > 0 and int(ind["owner_shares"][comp["id"]]) >= 50):
			ind["priority_company"] = comp["id"]
	_hand_over_subsidies(eng, target_id, comp["id"])
	_retire(target, comp["id"])
	eng.structures_changed.emit()
	eng.notify_infra_changed(comp["id"])
	eng._push_news("NEWS_TAKEOVER", ["@" + String(comp["name"]), "@" + String(target["name"])], "corporate")
	return Msg.ok("MSG_TAKEOVER_DONE", ["@" + String(target["name"])], {"cost": price})


# 없어진 회사가 따낸 보조금은 인수한 회사로 넘기거나 다시 누구나 딸 수 있게 한다
static func _hand_over_subsidies(eng: TycoonEngine, from: String, to: String) -> void:
	for sub: Dictionary in eng.state["subsidies"]:
		if sub["awarded_to"] == from:
			sub["awarded_to"] = to


static func _retire(target: Dictionary, acquired_by: String) -> void:
	target.merge({"active": false, "acquired_by": acquired_by, "cash": 0, "loan": 0, "bonds": [], "is_public": false}, true)


# ===== 월말 정산 =====
static func monthly_upkeep(eng: TycoonEngine, cid: String) -> int:
	var total: float = 0.0
	for t: Dictionary in eng.state["tiles"]:
		if t["rail_owner"] == cid and t["station_id"] == "":
			total += [0, Balance.UPKEEP_RAIL, Balance.UPKEEP_DOUBLE, Balance.UPKEEP_HYPERLOOP][int(t["rail_level"])]
			total += Balance.UPKEEP_FAST if t.get("fast_rail", false) else 0
			total += (Balance.UPKEEP_BRIDGE if t["bridge"] != "" else 0) + (Balance.UPKEEP_TUNNEL if t["tunnel"] != "" else 0)
		if t["road_owner"] == cid:
			total += Balance.UPKEEP_ROAD + (Balance.UPKEEP_FAST if t.get("fast_road", false) else 0)
	for s: Dictionary in eng.state["stations"]:
		if s["owner_id"] == cid:
			total += float(s["cost"]) * Balance.UPKEEP_STATION_RATE
	return int(total * Perks.mult(eng, cid, "upkeep"))


static func vehicle_run_cost(eng: TycoonEngine, comp: Dictionary, v: Dictionary) -> int:
	var years: float = float(int(eng.state["tick"]) - int(v["born"])) / float(TycoonEngine.TICKS_PER_DAY * TycoonEngine.DAYS_PER_MONTH * 12)
	return int(float(v["run_cost"]) * (1.0 + Balance.VEHICLE_AGE_COST * years * Perks.mult(eng, comp["id"], "age")) * (1.0 - float(comp["cost_discount"])) * EventSystem.modifier(eng, comp["id"], "run"))


static func settle_month(eng: TycoonEngine) -> void:
	for comp: Dictionary in eng.state["companies"]:
		if not comp["active"]:
			continue
		var run: int = 0
		for v: Dictionary in eng.state["vehicles"]:
			if v["owner_id"] == comp["id"]:
				var c: int = vehicle_run_cost(eng, comp, v)
				run += c
				var route: Dictionary = eng._find_route(v["route_id"])
				if not route.is_empty():
					route["cost"] += c
		var upkeep: int = monthly_upkeep(eng, comp["id"])
		var interest: int = int(float(comp["loan"]) * float(Balance.RATING_APR[comp["credit_rating"]]) / 12.0 * Perks.mult(eng, comp["id"], "interest"))
		var due: int = 0
		var active_bonds: Array = []
		for b: Dictionary in comp["bonds"]:
			interest += int(float(b["principal"]) * float(b["rate"]) / 12.0)
			b["months_left"] = int(b["months_left"]) - 1
			if int(b["months_left"]) <= 0:
				due += int(b["principal"])
			else:
				active_bonds.append(b)
		comp["bonds"] = active_bonds
		comp["cash"] -= run + upkeep + interest + due
		var operating: int = int(comp["monthly_rev"]) - run - upkeep - interest
		comp["report"] = {"rev": int(comp["monthly_rev"]), "run": run, "upkeep": upkeep, "interest": interest, "build": int(comp["monthly_exp"]), "net": operating, "side": int(comp.get("side_income", 0))}
		comp["side_income"] = 0
		comp["quarterly_profit"] += operating
		comp["monthly_rev"] = 0
		comp["monthly_exp"] = 0
		comp["credit_rating"] = credit_rating(eng, comp)
		var worth_log: Array = comp["worth_history"]
		worth_log.append(get_valuation(eng, comp))
		if worth_log.size() > 60:
			worth_log.pop_front()
		_check_solvency(eng, comp)
	for r: Dictionary in eng.state["routes"]:
		r["bad_months"] = int(r.get("bad_months", 0)) + 1 if int(r["rev"]) < int(r["cost"]) else 0
		r["last_rev"] = r["rev"]
		r["last_cost"] = r["cost"]
		r["last_waits"] = r["waits"]
		r["last_plat_waits"] = int(r.get("plat_waits", 0))
		r["plat_waits"] = 0
		r["rev"] = 0
		r["cost"] = 0
		r["waits"] = 0


# 현금이 몇 달 연속 마이너스면 파산한다. 그 전에는 매달 경고한다.
static func _check_solvency(eng: TycoonEngine, comp: Dictionary) -> void:
	if int(comp["cash"]) >= 0:
		comp["red_months"] = 0
		return
	comp["red_months"] = int(comp["red_months"]) + 1
	if int(comp["red_months"]) < Balance.BANKRUPT_MONTHS:
		if comp["is_human"]:
			eng._push_news("NEWS_CASH_WARNING", [Balance.BANKRUPT_MONTHS - int(comp["red_months"])], "alert")
		return
	if comp["is_human"]:
		eng.state["game_over"] = {"reason": "bankrupt", "year": int(eng.state["year"]), "delivered": int(comp["lifetime_delivered"])}
		eng.game_ended.emit(eng.state["game_over"])
		return
	_liquidate(eng, comp)


static func _liquidate(eng: TycoonEngine, comp: Dictionary) -> void:
	var cid: String = comp["id"]
	for t: Dictionary in eng.state["tiles"]:
		var gone: bool = false
		if t["rail_owner"] == cid:
			t.merge({"rail_owner": "", "rail_level": 0, "damaged": false, "fast_rail": false}, true)
			gone = true
		if t["road_owner"] == cid:
			t.merge({"road_owner": TownSystem.PUBLIC if t.get("lot", "") == "road" else "", "fast_road": false}, true)
			gone = true
		# 다리와 굴은 다른 회사 길이 함께 쓰고 있으면 남긴다
		if gone and t["rail_owner"] == "" and t["road_owner"] == "":
			t.merge({"bridge": "", "tunnel": ""}, true)
	for s: Dictionary in eng.state["stations"]:
		if s["owner_id"] == cid:
			for p: Vector2i in BuildSystem.cells_of(s):
				eng.tile_at(p)["station_id"] = ""
				eng.tile_at(p).erase("st_axis")
	for v: Dictionary in eng.state["vehicles"]:
		if v["owner_id"] == cid:
			Traffic.release(eng, v)
	for list_name: String in ["stations", "routes", "vehicles"]:
		eng.state[list_name] = eng.state[list_name].filter(func(x: Dictionary) -> bool: return x["owner_id"] != cid)
	for ind: Dictionary in eng.state["industries"]:
		ind["owner_shares"].erase(cid)
		if ind["priority_company"] == cid:
			ind["priority_company"] = ""
	_hand_over_subsidies(eng, cid, "")
	_retire(comp, "")
	eng.mark_index_dirty()
	eng.structures_changed.emit()
	eng.notify_infra_changed("")  # 남의 도로를 빌려 달리던 회사들도 길을 다시 본다
	eng._push_news("NEWS_BANKRUPT", ["@" + String(comp["name"])], "corporate")


# ===== 분기 정산: 공장 배당, 주식 배당, 주가 =====
static func settle_quarter(eng: TycoonEngine) -> void:
	for ind: Dictionary in eng.state["industries"]:
		var profit: int = int(ind["quarterly_profit"])
		ind["quarterly_profit"] = 0
		if profit <= 0:
			continue
		profit = int(float(profit) * Ext.MODULES["mfg"].profit_mult(eng, ind))
		for cid: String in ind["owner_shares"]:
			var owner: Dictionary = eng.get_company(cid)
			var payout: int = int(float(profit) * float(ind["owner_shares"][cid]) / 100.0)
			if owner.is_empty() or not owner["active"] or payout <= 0:
				continue
			owner["cash"] += payout
			owner["quarterly_profit"] += payout
			if owner["is_human"]:
				eng.revenue_popup.emit(Vector2(ind["x"], ind["y"]), "+" + Msg.money(payout), Color("#38bdf8"))
	for comp: Dictionary in eng.state["companies"]:
		if not comp["active"]:
			continue
		var qp: int = int(comp["quarterly_profit"])
		comp["profit_history"].append(qp)
		if (comp["profit_history"] as Array).size() > 40:
			comp["profit_history"].pop_front()
		comp["quarterly_profit"] = 0
		if not comp["is_public"]:
			continue
		var paid: int = maxi(0, int(float(qp) * float(comp["dividend_rate"])))
		for holder: String in comp["shareholders"]:
			var share: int = int(float(paid) * float(comp["shareholders"][holder]) / 100.0)
			if holder == "self" or share <= 0:
				continue
			var h: Dictionary = eng.get_company(holder)
			if not h.is_empty() and not h["active"]:
				continue
			comp["cash"] -= share
			if not h.is_empty():
				h["cash"] += share
		# 주가는 순자산과 연간 이익을 함께 본다. 배당을 많이 할수록 조금 더 쳐 준다.
		var worth: float = float(maxi(100000, get_valuation(eng, comp))) + float(maxi(0, qp)) * 8.0
		var mood: float = 1.0 + float(comp["dividend_rate"]) * 0.2
		var target: float = worth / float(comp["total_shares"]) * mood * eng.rng.randf_range(0.96, 1.05)
		comp["share_price"] = snappedf(maxf(0.05, lerpf(float(comp["share_price"]), target, 0.6)), 0.01)
		comp["share_history"].append(comp["share_price"])
		if (comp["share_history"] as Array).size() > 60:
			comp["share_history"].pop_front()
