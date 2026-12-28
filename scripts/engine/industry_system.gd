class_name IndustrySystem
extends RefCounted

# 공장 투자·증설·전환·신설. 상태는 TycoonEngine이 갖고, 여기에는 규칙만 둔다.


static func cmd_invest_industry(eng: TycoonEngine, comp: Dictionary, ind_id: String, step: int) -> Dictionary:
	var ind: Dictionary = eng._find_industry(ind_id)
	if ind.is_empty(): return {"ok": false, "message": "Facility not found"}
	var owned_total: int = 0
	for k in ind["owner_shares"].keys():
		owned_total += int(ind["owner_shares"][k])
	var buy: int = mini(step, 100 - owned_total)
	if buy <= 0: return {"ok": false, "message": "Fully owned"}
	var cost: int = int(float(ind["valuation"]) * float(buy) / 100.0)
	if int(comp["cash"]) < cost: return {"ok": false, "message": "Need $%dK" % (cost / 1000)}
	comp["cash"] -= cost
	ind["owner_shares"][comp["id"]] = int(ind["owner_shares"].get(comp["id"], 0)) + buy
	if int(ind["owner_shares"][comp["id"]]) >= 50:
		ind["priority_company"] = comp["id"]
	eng.structures_changed.emit()
	return {"ok": true, "message": "Acquired +%d%% stake in %s" % [buy, ind["name"]]}


static func cmd_upgrade_industry(eng: TycoonEngine, comp: Dictionary, ind_id: String) -> Dictionary:
	var ind: Dictionary = eng._find_industry(ind_id)
	if ind.is_empty() or int(ind["owner_shares"].get(comp["id"], 0)) < 50:
		return {"ok": false, "message": "Need >=50% equity to expand plant"}
	if int(ind["level"]) >= 3: return {"ok": false, "message": "Already Max Tier (Lv.3)"}
	var cost: int = int(float(ind["valuation"]) * 0.55)
	if int(comp["cash"]) < cost: return {"ok": false, "message": "Need $%dK" % (cost / 1000)}
	comp["cash"] -= cost
	ind["level"] = int(ind["level"]) + 1
	ind["valuation"] = int(float(ind["valuation"]) * 1.45)
	eng.structures_changed.emit()
	return {"ok": true, "message": "%s upgraded to Lv.%d!" % [ind["name"], ind["level"]]}


static func cmd_retrofit_industry(eng: TycoonEngine, comp: Dictionary, ind_id: String, target_kind: String) -> Dictionary:
	var ind: Dictionary = eng._find_industry(ind_id)
	if ind.is_empty() or int(ind["owner_shares"].get(comp["id"], 0)) < 50:
		return {"ok": false, "message": "Need >=50% equity to modernize"}
	var tdef: Dictionary = GameData.INDUSTRIES[target_kind]
	if int(tdef["era"]) > int(eng.state["era"]): return {"ok": false, "message": "Unlocks in Era %d" % tdef["era"]}
	var cost: int = int(float(tdef["fund"]) * 0.65)
	if int(comp["cash"]) < cost: return {"ok": false, "message": "Need $%dK" % (cost / 1000)}
	comp["cash"] -= cost
	ind["kind"] = target_kind
	ind["name"] = "%s %s" % [String(ind["name"]).split(" ")[0], tdef["name"]]
	ind["produces"] = tdef["produces"].duplicate()
	ind["accepts"] = tdef["accepts"].duplicate()
	ind["base_rate"] = float(tdef["rate"])
	for st in eng.state["stations"]:
		BuildSystem.refresh_station_catchment(eng, st)
	eng.structures_changed.emit()
	return {"ok": true, "message": "Modernized into %s!" % tdef["name"]}


static func cmd_fund_industry(eng: TycoonEngine, comp: Dictionary, kind: String) -> Dictionary:
	if not GameData.INDUSTRIES.has(kind):
		return {"ok": false, "message": "Unknown industry"}
	var def: Dictionary = GameData.INDUSTRIES[kind]
	if int(def["era"]) > int(eng.state["era"]):
		return {"ok": false, "message": "Unlocks in Era %d" % int(def["era"])}
	var cost: int = int(def["fund"])
	if int(comp["cash"]) < cost:
		return {"ok": false, "message": "Need $%dK to fund %s" % [cost / 1000, def["name"]]}
	var placed: Dictionary = WorldGen.try_place_industry(eng, kind)
	if placed.is_empty():
		return {"ok": false, "message": "No suitable land available"}
	comp["cash"] -= cost
	comp["monthly_exp"] += cost
	placed["owner_shares"][comp["id"]] = 100
	placed["priority_company"] = comp["id"]
	for st in eng.state["stations"]:
		BuildSystem.refresh_station_catchment(eng, st)
	eng.structures_changed.emit()
	if comp["is_human"]:
		eng.sfx_requested.emit("fanfare")
	eng._push_news("%s Funded New %s!" % [comp["name"], placed["name"]], "100%% wholly owned vertical-integration plant opened.", "corporate")
	return {"ok": true, "message": "Built %s (100%% Owned)!" % placed["name"]}
