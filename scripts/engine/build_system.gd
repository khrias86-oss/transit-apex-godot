class_name BuildSystem
extends RefCounted

# 선로·역 건설, 철거, 되돌리기, 수리. 상태는 TycoonEngine이 갖고, 여기에는 규칙만 둔다.


static func cmd_build_path(eng: TycoonEngine, comp: Dictionary, cmd: Dictionary) -> Dictionary:
	var mode: String = String(cmd["mode"])
	if mode == "hyperloop" and int(eng.state["era"]) < 5:
		return {"ok": false, "message": "Hyperloop unlocks in Era 5 (2035)"}
	var strategy: String = String(cmd.get("strategy", "balanced"))
	var prev: Dictionary
	if cmd.has("waypoints") and (cmd["waypoints"] as Array).size() >= 2:
		prev = eng.preview_path_chain(mode, cmd["waypoints"], comp["id"], strategy)
	else:
		var from_p: Vector2i = cmd["from"]
		var to_p: Vector2i = cmd["to"]
		prev = eng.preview_path(mode, from_p, to_p, comp["id"], strategy)
	if not prev["valid"]:
		return {"ok": false, "message": prev["reason"]}
	var is_double: bool = bool(cmd.get("double", false))
	var total_cost: int = int(prev["cost"]) + (prev["tiles"].size() * int(GameData.COSTS["rail_double"]) if (is_double and mode == "rail") else 0)
	if int(comp["cash"]) < total_cost:
		return {"ok": false, "message": "Insufficient funds ($%dK needed)" % (total_cost / 1000)}

	var w: int = eng.state["width"]
	var undo_snaps: Array[Dictionary] = []
	for p in prev["tiles"]:
		var t: Dictionary = eng.state["tiles"][p.y * w + p.x]
		undo_snaps.append(t.duplicate())
		if t["station_id"] != "":
			continue
		if mode == "rail":
			t["rail_owner"] = comp["id"]
			t["rail_level"] = maxi(int(t["rail_level"]), 2 if is_double else 1)
		elif mode == "hyperloop":
			t["rail_owner"] = comp["id"]
			t["rail_level"] = 3
		else:
			t["road_owner"] = comp["id"]
		if t["terrain"] == "water": t["bridge"] = mode
		if t["terrain"] == "mountain": t["tunnel"] = mode
		if t["terrain"] == "forest": t["terrain"] = "grass"

	comp["cash"] -= total_cost
	comp["monthly_exp"] += total_cost
	if comp["is_human"] and total_cost > 0:
		eng.state["undo_stack"].append({"refund": int(total_cost * 0.85), "tiles": undo_snaps, "station_id": ""})
		if eng.state["undo_stack"].size() > 15:
			eng.state["undo_stack"].pop_front()
	eng.infra_version += 1
	eng.infra_changed.emit()
	if comp["is_human"]:
		eng.sfx_requested.emit("build_rail")
	return {"ok": true, "message": "Built %d tiles (Bridges: %d, Tunnels: %d)" % [prev["tiles"].size(), prev["bridges"].size(), prev["tunnels"].size()]}


static func cmd_build_station(eng: TycoonEngine, comp: Dictionary, cmd: Dictionary) -> Dictionary:
	var kind: String = String(cmd["kind"])
	if kind == "airport" and int(eng.state["era"]) < 2:
		return {"ok": false, "message": "Airports unlock in Era 2 (1975)"}
	if kind == "hyperloop" and int(eng.state["era"]) < 5:
		return {"ok": false, "message": "Hyperloop Hubs unlock in Era 5 (2035)"}
	var pos := Vector2i(cmd["x"], cmd["y"])
	var w: int = eng.state["width"]
	var t: Dictionary = eng.state["tiles"][pos.y * w + pos.x]
	if t["town_id"] != "" or t["industry_id"] != "" or t["station_id"] != "" or t["terrain"] == "mountain":
		return {"ok": false, "message": "Cannot place station here"}
	if kind == "port" and t["terrain"] != "coast":
		return {"ok": false, "message": "Ports must be placed on Coast tiles"}
	if kind != "port" and t["terrain"] == "water":
		return {"ok": false, "message": "Cannot build on water"}

	var cost: int = int(GameData.COSTS["stations"][kind])
	if int(comp["cash"]) < cost:
		return {"ok": false, "message": "Insufficient funds ($%dK needed)" % (cost / 1000)}

	var snap: Dictionary = t.duplicate()
	var sid: String = "st_%d" % eng._next_id()
	var st_name: String = make_station_name(eng, pos, kind)
	var radius: int = 4 if (kind == "airport" or kind == "hyperloop") else 3
	var st: Dictionary = {
		"id": sid, "name": st_name, "owner_id": comp["id"], "kind": kind,
		"x": pos.x, "y": pos.y, "radius": radius,
		"waiting": {}, "accepts": [], "supplies": [], "rating": 78
	}
	refresh_station_catchment(eng, st)
	eng.state["stations"].append(st)
	t["station_id"] = sid
	if kind == "rail":
		t["rail_owner"] = comp["id"]
		t["rail_level"] = maxi(int(t["rail_level"]), 1)
	elif kind == "hyperloop":
		t["rail_owner"] = comp["id"]
		t["rail_level"] = 3
	elif kind == "road":
		t["road_owner"] = comp["id"]
	if t["terrain"] == "forest":
		t["terrain"] = "grass"

	comp["cash"] -= cost
	comp["monthly_exp"] += cost
	if comp["is_human"]:
		eng.state["undo_stack"].append({"refund": int(cost * 0.8), "tiles": [snap], "station_id": sid})
		eng.sfx_requested.emit("build_station")
	eng.infra_version += 1
	eng.structures_changed.emit()
	eng.infra_changed.emit()
	return {"ok": true, "message": "%s completed!" % st_name, "station_id": sid}


static func make_station_name(eng: TycoonEngine, pos: Vector2i, kind: String) -> String:
	var suffix: String = {"rail": "Station", "road": "Depot", "port": "Harbor", "airport": "Int'l Airport", "hyperloop": "HyperHub"}[kind]
	for ind in eng.state["industries"]:
		if Vector2(ind["x"], ind["y"]).distance_to(Vector2(pos)) <= 3.5:
			return "%s %s" % [ind["name"], suffix]
	var best_town: String = "Central"
	var best_d: float = INF
	for town in eng.state["towns"]:
		var d: float = Vector2(town["x"], town["y"]).distance_to(Vector2(pos))
		if d < best_d:
			best_d = d
			best_town = town["name"]
	return "%s %s" % [best_town, suffix]


static func refresh_station_catchment(eng: TycoonEngine, st: Dictionary) -> void:
	var acc: Dictionary = {}
	var sup: Dictionary = {}
	var sp := Vector2(st["x"], st["y"])
	var r: float = float(st["radius"]) + 0.6
	for town in eng.state["towns"]:
		if Vector2(town["x"], town["y"]).distance_to(sp) <= r:
			sup["passengers"] = true
			sup["mail"] = true
			for c in GameData.TOWN_ACCEPTED:
				if int(GameData.CARGOS[c]["era"]) <= int(eng.state["era"]):
					acc[c] = true
	for ind in eng.state["industries"]:
		if Vector2(ind["x"], ind["y"]).distance_to(sp) <= r:
			for c in ind["produces"]: sup[c] = true
			for c in ind["accepts"]: acc[c] = true
	st["accepts"] = acc.keys()
	st["supplies"] = sup.keys()


static func cmd_bulldoze(eng: TycoonEngine, comp: Dictionary, pos: Vector2i) -> Dictionary:
	var w: int = eng.state["width"]
	var t: Dictionary = eng.state["tiles"][pos.y * w + pos.x]
	if t["station_id"] != "":
		var sid: String = t["station_id"]
		eng.state["stations"] = eng.state["stations"].filter(func(s): return s["id"] != sid or s["owner_id"] != comp["id"])
		t["station_id"] = ""
		t["rail_owner"] = ""
		t["rail_level"] = 0
		t["road_owner"] = ""
		eng.structures_changed.emit()
		eng.infra_changed.emit()
		return {"ok": true, "message": "Station demolished"}
	if t["rail_owner"] == comp["id"]:
		t["rail_owner"] = ""
		t["rail_level"] = 0
		t["bridge"] = ""
		t["tunnel"] = ""
		eng.infra_changed.emit()
		return {"ok": true, "message": "Track demolished"}
	if t["road_owner"] == comp["id"]:
		t["road_owner"] = ""
		t["bridge"] = ""
		eng.infra_changed.emit()
		return {"ok": true, "message": "Road demolished"}
	return {"ok": false, "message": "Nothing owned here to demolish"}


static func cmd_undo(eng: TycoonEngine, comp: Dictionary) -> Dictionary:
	if not comp["is_human"] or eng.state["undo_stack"].is_empty():
		return {"ok": false, "message": "Nothing to undo"}
	var rec: Dictionary = eng.state["undo_stack"].pop_back()
	var w: int = eng.state["width"]
	for snap in rec["tiles"]:
		eng.state["tiles"][int(snap["y"]) * w + int(snap["x"])] = snap
	if rec["station_id"] != "":
		var sid: String = rec["station_id"]
		eng.state["stations"] = eng.state["stations"].filter(func(s): return s["id"] != sid)
	comp["cash"] += int(rec["refund"])
	eng.structures_changed.emit()
	eng.infra_changed.emit()
	return {"ok": true, "message": "Undid last build (+$%dK)" % (int(rec["refund"]) / 1000)}


static func cmd_repair_track(eng: TycoonEngine, comp: Dictionary, pos: Vector2i) -> Dictionary:
	var w: int = eng.state["width"]
	var t: Dictionary = eng.state["tiles"][pos.y * w + pos.x]
	if not bool(t["damaged"]):
		return {"ok": false, "message": "Track is not damaged"}
	var cost: int = int(GameData.COSTS["repair"])
	if int(comp["cash"]) < cost:
		return {"ok": false, "message": "Need $%dK to repair" % (cost / 1000)}
	comp["cash"] -= cost
	t["damaged"] = false
	eng.infra_version += 1
	eng.infra_changed.emit()
	if comp["is_human"]:
		eng.sfx_requested.emit("build_rail")
	return {"ok": true, "message": "Track repaired (-$%dK)!" % (cost / 1000)}
