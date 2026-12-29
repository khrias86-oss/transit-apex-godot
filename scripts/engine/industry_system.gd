class_name IndustrySystem
extends RefCounted

# 공장 투자·증설·전환·신설. 상태는 TycoonEngine이 갖고, 여기에는 규칙만 둔다.


static func cmd_invest_industry(eng: TycoonEngine, comp: Dictionary, ind_id: String, step: int) -> Dictionary:
	var ind: Dictionary = eng._find_industry(ind_id)
	if ind.is_empty():
		return Msg.fail("ERR_PLANT_GONE")
	var owned: int = 0
	for k: String in ind["owner_shares"]:
		owned += int(ind["owner_shares"][k])
	var buy: int = mini(step, 100 - owned)
	if buy <= 0:
		return Msg.fail("ERR_PLANT_SOLD_OUT")
	var cost: int = int(float(ind["valuation"]) * float(buy) / 100.0)
	if int(comp["cash"]) < cost:
		return Msg.fail("ERR_NEED_CASH", [Msg.money(cost)])
	comp["cash"] -= cost
	ind["owner_shares"][comp["id"]] = int(ind["owner_shares"].get(comp["id"], 0)) + buy
	if int(ind["owner_shares"][comp["id"]]) >= 50:
		ind["priority_company"] = comp["id"]
	eng.structures_changed.emit()
	return Msg.ok("MSG_PLANT_STAKE", ["@" + String(GameData.INDUSTRIES[ind["kind"]]["name"]), int(ind["owner_shares"][comp["id"]])], {"cost": cost})


static func upgrade_cost(ind: Dictionary) -> int:
	return int(float(ind["valuation"]) * Balance.UPGRADE_COST_RATE)


static func cmd_upgrade_industry(eng: TycoonEngine, comp: Dictionary, ind_id: String) -> Dictionary:
	var ind: Dictionary = eng._find_industry(ind_id)
	if ind.is_empty():
		return Msg.fail("ERR_PLANT_GONE")
	if int(ind["owner_shares"].get(comp["id"], 0)) < 50:
		return Msg.fail("ERR_PLANT_MAJORITY")
	if int(ind["level"]) >= 3:
		return Msg.fail("ERR_PLANT_MAX")
	var cost: int = upgrade_cost(ind)
	if int(comp["cash"]) < cost:
		return Msg.fail("ERR_NEED_CASH", [Msg.money(cost)])
	comp["cash"] -= cost
	comp["monthly_exp"] += cost
	ind["level"] = int(ind["level"]) + 1
	ind["valuation"] = int(float(ind["valuation"]) * Balance.UPGRADE_VALUE_MULT)
	eng.structures_changed.emit()
	if comp["is_human"]:
		eng.sfx_requested.emit("fanfare")
	return Msg.ok("MSG_PLANT_UPGRADED", [int(ind["level"])], {"cost": cost})


static func retrofit_cost(target_kind: String) -> int:
	return int(float(GameData.INDUSTRIES[target_kind]["fund"]) * Balance.RETROFIT_COST_RATE)


static func cmd_retrofit_industry(eng: TycoonEngine, comp: Dictionary, ind_id: String, target_kind: String) -> Dictionary:
	var ind: Dictionary = eng._find_industry(ind_id)
	if ind.is_empty():
		return Msg.fail("ERR_PLANT_GONE")
	if int(ind["owner_shares"].get(comp["id"], 0)) < 50:
		return Msg.fail("ERR_PLANT_MAJORITY")
	if not (GameData.INDUSTRIES[ind["kind"]]["retrofits"] as Array).has(target_kind):
		return Msg.fail("ERR_PLANT_RETROFIT")
	var def: Dictionary = GameData.INDUSTRIES[target_kind]
	if int(def["era"]) > int(eng.state["era"]):
		return Msg.fail("ERR_ERA_LOCKED", [int(def["era"])])
	var cost: int = retrofit_cost(target_kind)
	if int(comp["cash"]) < cost:
		return Msg.fail("ERR_NEED_CASH", [Msg.money(cost)])
	comp["cash"] -= cost
	comp["monthly_exp"] += cost
	Ext.MODULES["mfg"].forget(eng, ind["id"])
	ind["kind"] = target_kind
	ind["name"] = def["name"]
	ind["produces"] = def["produces"].duplicate()
	ind["accepts"] = def["accepts"].duplicate()
	ind["base_rate"] = float(def["rate"])
	ind["input_buffer"] = {}
	ind["valuation"] = maxi(int(ind["valuation"]), int(def["val"]))
	for st: Dictionary in eng.state["stations"]:
		BuildSystem.refresh_station_catchment(eng, st)
	eng.structures_changed.emit()
	return Msg.ok("MSG_PLANT_RETROFIT", ["@" + String(def["name"])], {"cost": cost})


static func cmd_fund_industry(eng: TycoonEngine, comp: Dictionary, cmd: Dictionary) -> Dictionary:
	var kind: String = cmd["kind"]
	if not GameData.INDUSTRIES.has(kind):
		return Msg.fail("ERR_OUT_OF_RANGE", ["kind"])
	var def: Dictionary = GameData.INDUSTRIES[kind]
	if int(def["era"]) > int(eng.state["era"]):
		return Msg.fail("ERR_ERA_LOCKED", [int(def["era"])])
	if String(def.get("world", "earth")) != Lands.world(eng):
		return Msg.fail("ERR_WRONG_WORLD")
	var cost: int = int(def["fund"])
	if int(comp["cash"]) < cost:
		return Msg.fail("ERR_NEED_CASH", [Msg.money(cost)])
	var placed: Dictionary
	if cmd.has("x") and cmd.has("y"):
		var pos := Vector2i(cmd["x"], cmd["y"])
		if not WorldGen.industry_site_ok(eng, pos):
			return Msg.fail("ERR_PLANT_SITE")
		placed = WorldGen.place_industry(eng, kind, pos)
	else:
		placed = WorldGen.try_place_industry(eng, kind)
	if placed.is_empty():
		return Msg.fail("ERR_PLANT_SITE")
	comp["cash"] -= cost
	comp["monthly_exp"] += cost
	placed["owner_shares"][comp["id"]] = 100
	placed["priority_company"] = comp["id"]
	for st: Dictionary in eng.state["stations"]:
		BuildSystem.refresh_station_catchment(eng, st)
	eng.structures_changed.emit()
	if comp["is_human"]:
		eng.sfx_requested.emit("fanfare")
	eng._push_news("NEWS_PLANT_OPENED", ["@" + String(comp["name"]), "@" + String(def["name"])], "corporate")
	return Msg.ok("MSG_PLANT_FUNDED", ["@" + String(def["name"])], {"industry_id": placed["id"], "cost": cost})
