class_name CalendarSystem
extends RefCounted

# 일·월·시대 진행과 정산. 상태는 TycoonEngine이 갖고, 여기에는 규칙만 둔다.


static func on_new_day(eng: TycoonEngine) -> void:
	eng.state["day"] = int(eng.state["day"]) + 1
	# Produce industry & town cargo into nearby stations (real supply-chain input boost!)
	for ind in eng.state["industries"]:
		var mult: float = 2.2 if int(ind["level"]) == 3 else (1.5 if int(ind["level"]) == 2 else 1.0)
		var supply_boost: float = 1.0
		if ind["accepts"].size() > 0:
			var has_input: bool = false
			for req in ind["accepts"]:
				var buf: float = float(ind["input_buffer"].get(req, 0.0))
				if buf >= 1.5:
					has_input = true
					ind["input_buffer"][req] = maxf(0.0, buf - 1.8 * mult)
			supply_boost = 2.4 if has_input else 0.45

		var out: float = float(ind["base_rate"]) * mult * supply_boost
		for st in eng.state["stations"]:
			if Vector2(st["x"], st["y"]).distance_to(Vector2(ind["x"], ind["y"])) <= float(st["radius"]) + 0.6:
				# Priority access if company owns >=50% equity
				var share_w: float = 1.35 if ind["priority_company"] == st["owner_id"] else 1.0
				for c in ind["produces"]:
					st["waiting"][c] = minf(280.0, float(st["waiting"].get(c, 0.0)) + out * share_w)
				ind["quarterly_profit"] += int(out * float(GameData.CARGOS[ind["produces"][0]]["price"]) * 0.16)

	for town in eng.state["towns"]:
		var pax: float = maxf(2.4, float(town["population"]) / 850.0)
		for st in eng.state["stations"]:
			if Vector2(st["x"], st["y"]).distance_to(Vector2(town["x"], town["y"])) <= float(st["radius"]) + 0.6:
				st["waiting"]["passengers"] = minf(260.0, float(st["waiting"].get("passengers", 0.0)) + pax)
				st["waiting"]["mail"] = minf(180.0, float(st["waiting"].get("mail", 0.0)) + pax * 0.55)

	if int(eng.state["day"]) > TycoonEngine.DAYS_PER_MONTH:
		eng.state["day"] = 1
		eng.state["month"] = int(eng.state["month"]) + 1
		on_new_month(eng)
	if int(eng.state["month"]) > 12:
		eng.state["month"] = 1
		eng.state["year"] = int(eng.state["year"]) + 1
		var new_era: int = GameData.get_era_for_year(int(eng.state["year"]))
		if new_era > int(eng.state["era"]):
			advance_to_era(eng, new_era)


static func on_new_month(eng: TycoonEngine) -> void:
	for comp in eng.state["companies"]:
		if not comp["active"]: continue
		var vcost: int = 0
		for v in eng.state["vehicles"]:
			if v["owner_id"] == comp["id"]:
				vcost += int(v["run_cost"])
		vcost = int(float(vcost) * (1.0 - float(comp["cost_discount"])))
		var interest: int = int(float(comp["loan"]) * 0.055 / 12.0)

		# Corporate Bond Coupons & Maturity Repayment
		var bond_coupon: int = 0
		var active_bonds: Array = []
		for b in comp["bonds"]:
			bond_coupon += int(float(b["principal"]) * float(b["rate"]) / 12.0)
			b["months_left"] = int(b["months_left"]) - 1
			if int(b["months_left"]) <= 0:
				comp["cash"] -= int(b["principal"])
			else:
				active_bonds.append(b)
		comp["bonds"] = active_bonds

		comp["cash"] -= (vcost + interest + bond_coupon)
		comp["quarterly_profit"] += int(comp["monthly_rev"]) - int(comp["monthly_exp"]) - (vcost + interest + bond_coupon)
		comp["monthly_rev"] = 0
		comp["monthly_exp"] = 0

		# Dynamic Credit Rating Evaluation
		var val: int = FinanceSystem.get_valuation(eng, comp)
		var debt: int = int(comp["loan"])
		for b in comp["bonds"]: debt += int(b["principal"])
		var ratio: float = float(debt) / float(maxi(100000, val))
		if ratio < 0.15 and int(comp["cash"]) > 300000: comp["credit_rating"] = "AAA"
		elif ratio < 0.35: comp["credit_rating"] = "AA"
		elif ratio < 0.55: comp["credit_rating"] = "A"
		elif ratio < 0.80: comp["credit_rating"] = "BBB"
		else: comp["credit_rating"] = "B"

	for town in eng.state["towns"]:
		town["population"] = int(town["population"]) + int(float(town["population"]) * 0.012 + 30.0)
		town["era_style"] = int(eng.state["era"])

	# Expire & spawn timed Subsidy Contracts
	var alive_subs: Array = []
	for sub in eng.state["subsidies"]:
		sub["months_left"] = int(sub["months_left"]) - 1
		if int(sub["months_left"]) > 0:
			alive_subs.append(sub)
	eng.state["subsidies"] = alive_subs
	if eng.state["subsidies"].size() < 2 and eng.rng.randf() < 0.25:
		var cand_cargos: Array = ["passengers", "steel", "goods", "fuel", "semiconductors", "batteries", "hydrogen"].filter(
			func(c): return int(GameData.CARGOS[c]["era"]) <= int(eng.state["era"])
		)
		if not cand_cargos.is_empty():
			var sc: String = cand_cargos[eng.rng.randi_range(0, cand_cargos.size() - 1)]
			var sub_obj: Dictionary = {"cargo": sc, "months_left": 14, "awarded_to": ""}
			eng.state["subsidies"].append(sub_obj)
			eng._push_news("Global Subsidy Contract: %s (1.85x)" % GameData.CARGOS[sc]["name"], "First carrier delivering %s earns 1.85x bonus payouts for 14 months!" % GameData.CARGOS[sc]["name"], "market")

	# Dynamic Weather Engine & Storm Track Damage
	if int(eng.state["tick"]) >= int(eng.state["weather_until"]):
		var r_w: float = eng.rng.randf()
		var next_w: String = "clear"
		if int(eng.state["month"]) in [12, 1, 2] and r_w < 0.28:
			next_w = "snow"
		elif r_w < 0.16:
			next_w = "rain"
		elif r_w < 0.23:
			next_w = "storm"
		if next_w != eng.state["weather"]:
			eng.state["weather"] = next_w
			eng.weather_changed.emit(next_w)
			if next_w == "storm":
				EventSystem.apply_storm_damage(eng)
		eng.state["weather_until"] = int(eng.state["tick"]) + eng.rng.randi_range(260, 520)

	# Quarterly Financial Settlement (Dividends, Factory Payouts, Macro Cycle)
	if int(eng.state["month"]) % 3 == 1:
		# Pay Quarterly Factory Equity Dividends!
		for ind in eng.state["industries"]:
			var qprof: int = int(ind["quarterly_profit"])
			if qprof > 0:
				for cid in ind["owner_shares"].keys():
					var pct: int = int(ind["owner_shares"][cid])
					var c: Dictionary = eng.get_company(cid)
					if not c.is_empty() and c["active"] and pct > 0:
						var payout: int = int(float(qprof) * (float(pct) / 100.0))
						c["cash"] += payout
						if c["is_human"] and payout >= 2000:
							eng.revenue_popup.emit(Vector2(ind["x"], ind["y"]), "+$%.1fK DIV" % (float(payout) / 1000.0), Color("#38bdf8"))
			ind["quarterly_profit"] = 0

		for comp in eng.state["companies"]:
			if not comp["active"]: continue
			var qp: int = int(comp["quarterly_profit"])
			comp["profit_history"].append(qp)
			if comp["is_public"]:
				# Pay public dividend to boost share price
				if qp > 0 and float(comp["dividend_rate"]) > 0.0:
					var pub_pct: float = float(comp["shareholders"].get("public", 0)) / 100.0
					var div_pay: int = int(float(qp) * float(comp["dividend_rate"]) * pub_pct)
					comp["cash"] -= div_pay
				var val: int = FinanceSystem.get_valuation(eng, comp)
				var div_boost: float = 1.0 + float(comp["dividend_rate"]) * 0.25
				comp["share_price"] = snappedf(maxf(0.3, float(val) / float(comp["total_shares"]) * div_boost * eng.rng.randf_range(0.95, 1.06)), 0.01)
				comp["share_history"].append(comp["share_price"])
			comp["quarterly_profit"] = 0

		# Macroeconomic Cycle & Cargo Market Price Drift
		if eng.rng.randf() < 0.30:
			var phases: Array[String] = ["boom", "stable", "stable", "tightening", "recession"]
			var new_p: String = phases[eng.rng.randi_range(0, phases.size() - 1)]
			if new_p != eng.state["economy_phase"]:
				eng.state["economy_phase"] = new_p
				eng._push_news("Macro Economy: %s" % new_p.capitalize(), "Global freight demand and interest sentiment shifted to %s." % new_p, "market")
		for cid in eng.state["market_mult"].keys():
			var cur_m: float = float(eng.state["market_mult"][cid])
			eng.state["market_mult"][cid] = snappedf(clampf(lerpf(cur_m, 1.0, 0.22) + eng.rng.randf_range(-0.08, 0.09), 0.70, 1.65), 0.01)

	# Rich 6-Event Global Emergent Dilemma Library
	if eng.rng.randf() < 0.14 and eng.state["active_dilemma"].is_empty() and int(eng.state["tick"]) > 260:
		var dilemmas: Array[Dictionary] = [
			{
				"title": "Suez & Panama Canal Disruption",
				"body": "Major maritime bottlenecks have spiked global freight rates. Launch emergency express corridors?",
				"choices": [
					{"id": "surge", "label": "Activate Express Network ($60K)", "cost": 60000, "effect": "canal_surge", "result": "Container & Semiconductor freight prices surged +55~65%!"},
					{"id": "esg", "label": "Sign Global Carbon-Neutral Pact ($0)", "cost": 0, "effect": "esg_grant", "result": "Received +$210K Global ESG Grant & AAA Credit Rating!"}
				]
			},
			{
				"title": "AI Predictive Dispatch Breakthrough",
				"body": "A Zurich robotics consortium offers exclusive autonomous fleet scheduling software to cut operating expenses.",
				"choices": [
					{"id": "ai_buy", "label": "License AI Dispatch Core ($85K)", "cost": 85000, "effect": "ai_buy", "result": "Permanent -12% fleet operating cost discount unlocked!"},
					{"id": "pass", "label": "Decline & Preserve Liquidity ($0)", "cost": 0, "effect": "none", "result": "Retained capital reserves."}
				]
			},
			{
				"title": "Global Sovereign Rail Tender",
				"body": "International infrastructure banks offer matching funds for high-capacity trans-continental expansion.",
				"choices": [
					{"id": "esg", "label": "Accept Sovereign Grant ($0)", "cost": 0, "effect": "esg_grant", "result": "+$210K infrastructure grant & AAA credit rating!"},
					{"id": "surge", "label": "Invest in Express Freight Hub ($60K)", "cost": 60000, "effect": "canal_surge", "result": "High-margin freight spot prices surged across all hubs!"}
				]
			}
		]
		eng.state["active_dilemma"] = dilemmas[eng.rng.randi_range(0, dilemmas.size() - 1)]
		eng.dilemma_triggered.emit(eng.state["active_dilemma"])


static func advance_to_era(eng: TycoonEngine, new_era: int) -> void:
	eng.state["era"] = new_era
	for k in GameData.get_new_era_industries(new_era):
		WorldGen.try_place_industry(eng, k)
	for st in eng.state["stations"]:
		BuildSystem.refresh_station_catchment(eng, st)
	eng.structures_changed.emit()
	eng.sfx_requested.emit("fanfare")
	eng._push_news("New Era: %s" % GameData.ERAS[new_era]["name"], GameData.ERAS[new_era]["desc"], "era")


static func cmd_advance_era(eng: TycoonEngine) -> Dictionary:
	if int(eng.state["era"]) >= 5:
		return Msg.fail("ERR_LAST_ERA")
	var next_era: int = int(eng.state["era"]) + 1
	eng.state["year"] = GameData.ERAS[next_era]["start_year"]
	advance_to_era(eng, next_era)
	return Msg.ok("MSG_ERA", [next_era])
