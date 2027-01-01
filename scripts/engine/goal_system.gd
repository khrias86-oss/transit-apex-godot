class_name GoalSystem
extends RefCounted

# 순서대로 열리는 목표. 진행도와 보상은 엔진이 계산한다.


static func current(eng: TycoonEngine) -> Dictionary:
	var i: int = int(eng.state["goal_index"])
	return GameData.GOALS[i] if i < GameData.GOALS.size() else {}


static func progress(eng: TycoonEngine, goal: Dictionary) -> int:
	return measure(eng, goal["kind"], goal.get("arg", ""))


static func _mine(eng: TycoonEngine, test: Callable) -> int:
	return (eng.state["vehicles"] as Array).filter(func(v: Dictionary) -> bool: return v["owner_id"] == "player" and test.call(v)).size()


# 목표·임무·업적이 함께 쓰는 잣대. 새 종류는 여기에만 더하면 된다.
static func measure(eng: TycoonEngine, kind: String, arg: String = "") -> int:
	var me: Dictionary = eng.get_player()
	match kind:
		"lines":
			var active: Dictionary = {}
			for v: Dictionary in eng.state["vehicles"]:
				if v["owner_id"] == "player":
					active[v["route_id"]] = true
			return active.size()
		"delivered":
			return int(me["lifetime_delivered"])
		"freight":
			return int(me["freight_delivered"])
		"cargo":
			return int((me.get("by_cargo", {}) as Dictionary).get(arg, 0))
		"mode":
			return int((me.get("by_mode", {}) as Dictionary).get(arg, 0))
		"net_month":
			return maxi(0, int(me["report"].get("net", 0)))
		"fleet":
			return _mine(eng, func(_v: Dictionary) -> bool: return true)
		"trains":
			return _mine(eng, func(v: Dictionary) -> bool: return v["mode"] == "rail")
		"hsr":
			return _mine(eng, func(v: Dictionary) -> bool: return v["spec_id"] == "rail_hsr_3")
		"electric":
			return _mine(eng, func(v: Dictionary) -> bool: return v["spec_id"] in ["rail_electric_2", "rail_hsr_3", "rail_ev_4", "bus_ev_4", "road_ev_4"])
		"towns":
			return connected_towns(eng, "player").size()
		"city":
			var top: int = 0
			for t: Dictionary in connected_towns(eng, "player"):
				top = maxi(top, int(t["population"]))
			return top
		"supplied":
			var n: int = 0
			for ind: Dictionary in eng.state["industries"]:
				if ind.get("fed_by", "") == "player" and SupplySystem.is_supplied(ind):
					n += 1
			return n
		"worth":
			return maxi(0, eng.get_valuation(me))
		"tunnels", "double", "bridges", "track":
			var n: int = 0
			for t: Dictionary in eng.state["tiles"]:
				if t["rail_owner"] == "player":
					if kind == "track" or (kind == "tunnels" and t["tunnel"] != "") or (kind == "bridges" and t["bridge"] != "") or (kind == "double" and int(t["rail_level"]) == 2):
						n += 1
			return n
		"highway", "fastrail":
			var key: String = "fast_road" if kind == "highway" else "fast_rail"
			var owner: String = "road_owner" if kind == "highway" else "rail_owner"
			return (eng.state["tiles"] as Array).filter(func(t: Dictionary) -> bool: return t[owner] == "player" and t.get(key, false)).size()
		"airports":
			return (eng.state["stations"] as Array).filter(func(s: Dictionary) -> bool: return s["owner_id"] == "player" and s["kind"] == "airport").size()
		"stations":
			return (eng.state["stations"] as Array).filter(func(s: Dictionary) -> bool: return s["owner_id"] == "player").size()
		"public":
			return 1 if me["is_public"] else 0
		"takeover":
			return (eng.state["companies"] as Array).filter(func(c: Dictionary) -> bool: return c["acquired_by"] == "player").size()
		"plants":
			return Ext.MODULES["mfg"].plants(eng).size()
		"chain":
			var best: int = 0
			for ind: Dictionary in eng.state["industries"]:
				best = maxi(best, Ext.MODULES["mfg"].chain(eng, ind))
			return best
		"rnd":
			return Ext.MODULES["mfg"].level(eng, "yield") + Ext.MODULES["mfg"].level(eng, "quality") + Ext.MODULES["mfg"].level(eng, "green")
		"techs":
			return (Ext.data(eng, "lab")["done"] as Array).size()
		"staff":
			return (Ext.data(eng, "staff")["seats"] as Dictionary).size()
		"trade_done":
			return int(Ext.data(eng, "trade")["done"])
		"side":
			var on: int = 1 if Ext.data(eng, "bank")["open"] else 0
			on += 1 if not (Ext.data(eng, "stock")["own"] as Dictionary).is_empty() else 0
			on += 1 if not (Ext.data(eng, "goods")["own"] as Dictionary).is_empty() else 0
			on += 1 if not Ext.MODULES["mfg"].plants(eng).is_empty() else 0
			on += 1 if int(Ext.data(eng, "trade")["done"]) > 0 else 0
			return on
		"stock_profit":
			return maxi(0, int(Ext.data(eng, "stock")["profit"]))
		"goods_profit":
			return maxi(0, int(Ext.data(eng, "goods")["profit"]))
		"bank_deposits":
			return int(Ext.data(eng, "bank")["deposits"])
		"survive":
			return Ext.month_no(eng) if int(me["cash"]) >= 0 else 0
		"all_modes":
			var modes: Dictionary = {}
			for v: Dictionary in eng.state["vehicles"]:
				if v["owner_id"] == "player":
					modes[v["mode"]] = true
			return modes.size()
		"era":
			return int(eng.state["era"])
		"share":
			return PressureSystem.share_pct(eng)
		"lead":
			return PressureSystem.lead_months(eng)
	return 0


# 이 회사의 운행 노선이 서는 도시들
static func connected_towns(eng: TycoonEngine, cid: String) -> Array:
	var stops: Array = []
	for r: Dictionary in eng.state["routes"]:
		if r["owner_id"] == cid and r["status"] == "ok":
			for sid: String in r["station_ids"]:
				stops.append_array(Hub.whole(eng, eng._find_station(sid)))
	return (eng.state["towns"] as Array).filter(func(town: Dictionary) -> bool:
		for st: Dictionary in stops:
			if not st.is_empty() and (st.get("cover", {}) as Dictionary).has(town["id"]):
				return true
		return false)


static func check(eng: TycoonEngine) -> void:
	if not (eng.state.get("mission", {}) as Dictionary).is_empty():
		MissionSystem.check(eng)
		return
	var goal: Dictionary = current(eng)
	if goal.is_empty() or progress(eng, goal) < int(goal["target"]):
		return
	eng.state["goal_index"] = int(eng.state["goal_index"]) + 1
	eng.get_player()["cash"] += int(goal["reward"])
	eng._push_news("NEWS_GOAL", ["@GOAL_" + String(goal["id"]).to_upper(), Msg.money(int(goal["reward"]))], "goal")
	eng.sfx_requested.emit("fanfare")
	eng.goal_completed.emit(goal)
