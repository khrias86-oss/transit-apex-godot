class_name BuildSystem
extends RefCounted

# 선로·역 건설, 철거, 되돌리기, 수리. 상태는 TycoonEngine이 갖고, 여기에는 규칙만 둔다.

# 되돌릴 때 복원하는 타일 필드
const INFRA_FIELDS: Array = ["rail_owner", "rail_level", "road_owner", "bridge", "tunnel", "terrain"]


# 건설 전 견적. 화면 미리보기와 실제 건설이 같은 함수를 쓰므로 금액이 어긋나지 않는다.
static func quote_path(eng: TycoonEngine, cid: String, mode: String, points: Array, strategy: String, is_double: bool) -> Dictionary:
	var prev: Dictionary = SmartPathfinder.preview_build_chain(eng.state, mode, points, cid, strategy)
	prev["total_cost"] = int(prev["cost"])
	if not prev["valid"] or not is_double or mode != "rail":
		return prev
	var paid: Dictionary = {}
	for p: Vector2i in prev["tiles"]:
		var t: Dictionary = eng.tile_at(p)
		if t["station_id"] == "" and int(t["rail_level"]) < 2 and not paid.has(p):
			paid[p] = true
			prev["total_cost"] += int(GameData.COSTS["rail_double"])
	return prev


static func cmd_build_path(eng: TycoonEngine, comp: Dictionary, cmd: Dictionary) -> Dictionary:
	var mode: String = cmd["mode"]
	if mode == "hyperloop" and int(eng.state["era"]) < 5:
		return Msg.fail("ERR_ERA_LOCKED", [5])
	var points: Array = cmd.get("waypoints", [])
	if points.is_empty():
		if not cmd.has("from") or not cmd.has("to"):
			return Msg.fail("ERR_MISSING_FIELD", ["from/to"])
		points = [cmd["from"], cmd["to"]]
	var is_double: bool = bool(cmd.get("double", false)) and mode == "rail"
	var quote: Dictionary = quote_path(eng, comp["id"], mode, points, cmd.get("strategy", "balanced"), is_double)
	if not quote["valid"]:
		return Msg.fail(quote["code"], quote["args"])
	var total: int = quote["total_cost"]
	if int(comp["cash"]) < total:
		return Msg.fail("ERR_NEED_CASH", [Msg.money(total)])
	var record: Dictionary = lay_tiles(eng, comp, mode, quote["tiles"], is_double, total)
	if comp["is_human"] and total > 0:
		push_undo(eng, record)
		eng.sfx_requested.emit("build_rail")
	eng.notify_infra_changed(comp["id"])
	return Msg.ok("MSG_TRACK_BUILT", [(quote["tiles"] as Array).size(), Msg.money(total)], {"cost": total})


# 타일에 선로·도로를 놓고 돈을 낸 뒤, 되돌리기에 쓸 기록을 돌려준다.
static func lay_tiles(eng: TycoonEngine, comp: Dictionary, mode: String, tiles: Array, is_double: bool, total: int) -> Dictionary:
	var snaps: Array = []
	var seen: Dictionary = {}
	for p: Vector2i in tiles:
		var t: Dictionary = eng.tile_at(p)
		if t["station_id"] != "" or seen.has(p):
			continue
		seen[p] = true
		var before: Dictionary = _infra_of(t)
		match mode:
			"rail":
				t["rail_owner"] = comp["id"]
				t["rail_level"] = maxi(int(t["rail_level"]), 2 if is_double else 1)
			"hyperloop":
				t["rail_owner"] = comp["id"]
				t["rail_level"] = 3
			_:
				t["road_owner"] = comp["id"]
		if t["terrain"] == "water":
			t["bridge"] = mode
		elif t["terrain"] == "mountain":
			t["tunnel"] = mode
		elif t["terrain"] == "forest":
			t["terrain"] = "grass"
		var after: Dictionary = _infra_of(t)
		if after != before:
			snaps.append({"pos": p, "before": before, "after": after})
	comp["cash"] -= total
	comp["monthly_exp"] += total
	return {"tick": int(eng.state["tick"]), "cost": total, "tiles": snaps, "stations": [], "route_id": ""}


static func station_error(eng: TycoonEngine, cid: String, kind: String, pos: Vector2i) -> String:
	var t: Dictionary = eng.tile_at(pos)
	if kind == "airport" and int(eng.state["era"]) < 2:
		return "ERR_AIRPORT_ERA"
	if kind == "hyperloop" and int(eng.state["era"]) < 5:
		return "ERR_HYPERLOOP_ERA"
	if t["town_id"] != "" or t["industry_id"] != "" or t["station_id"] != "" or t["terrain"] == "mountain":
		return "ERR_SITE_BLOCKED"
	if kind == "port" and t["terrain"] != "coast":
		return "ERR_PORT_COAST"
	if kind != "port" and t["terrain"] == "water":
		return "ERR_SITE_WATER"
	if (t["rail_owner"] != "" and t["rail_owner"] != cid) or (t["road_owner"] != "" and t["road_owner"] != cid):
		return "ERR_RIVAL_LAND"
	return ""


static func cmd_build_station(eng: TycoonEngine, comp: Dictionary, cmd: Dictionary) -> Dictionary:
	var kind: String = cmd["kind"]
	var pos := Vector2i(cmd["x"], cmd["y"])
	var err: String = station_error(eng, comp["id"], kind, pos)
	if err != "":
		return Msg.fail(err)
	var cost: int = int(GameData.COSTS["stations"][kind])
	if int(comp["cash"]) < cost:
		return Msg.fail("ERR_NEED_CASH", [Msg.money(cost)])
	var record: Dictionary = {"tick": int(eng.state["tick"]), "cost": 0, "tiles": [], "stations": [], "route_id": ""}
	var st: Dictionary = place_station(eng, comp, kind, pos, record)
	if comp["is_human"]:
		push_undo(eng, record)
		eng.sfx_requested.emit("build_station")
	eng.structures_changed.emit()
	eng.notify_infra_changed(comp["id"])
	return Msg.ok("MSG_STATION_BUILT", [Names.station(st)], {"station_id": st["id"], "cost": cost})


static func cmd_add_platform(eng: TycoonEngine, comp: Dictionary, sid: String) -> Dictionary:
	var st: Dictionary = eng._find_station(sid)
	if st.is_empty():
		return Msg.fail("ERR_STATION_GONE")
	if st["owner_id"] != comp["id"]:
		return Msg.fail("ERR_NOT_OWNER")
	if st["kind"] != "rail" and st["kind"] != "hyperloop":
		return Msg.fail("ERR_STATION_KIND")
	var n: int = Traffic.platform_count(st)
	if n >= Balance.PLATFORMS_MAX:
		return Msg.fail("ERR_PLATFORM_MAX", [Balance.PLATFORMS_MAX])
	var cost: int = int(GameData.COSTS["platform"])
	if int(comp["cash"]) < cost:
		return Msg.fail("ERR_NEED_CASH", [Msg.money(cost)])
	comp["cash"] -= cost
	comp["monthly_exp"] += cost
	st["platforms"] = n + 1
	st["cost"] = int(st["cost"]) + cost
	if comp["is_human"]:
		eng.sfx_requested.emit("build_station")
	eng.structures_changed.emit()
	return Msg.ok("MSG_PLATFORM_ADDED", [n + 1, Msg.money(cost)], {"platforms": n + 1, "cost": cost})


# 검사를 마친 자리에 역을 놓는다. 비용과 원래 타일 모습은 record에 더한다.
static func place_station(eng: TycoonEngine, comp: Dictionary, kind: String, pos: Vector2i, record: Dictionary) -> Dictionary:
	var t: Dictionary = eng.tile_at(pos)
	var before: Dictionary = _infra_of(t)
	var cost: int = int(GameData.COSTS["stations"][kind])
	var base: String = _nearest_place_name(eng, pos)
	var st: Dictionary = {
		"id": "st_%d" % eng._next_id(), "base": base, "name": "%s %s" % [base, kind.capitalize()],
		"owner_id": comp["id"], "kind": kind, "x": pos.x, "y": pos.y,
		"radius": 4 if (kind == "airport" or kind == "hyperloop") else 3,
		"cost": cost, "waiting": {}, "accepts": [], "supplies": [], "rating": 60, "platforms": Balance.PLATFORMS_START
	}
	refresh_station_catchment(eng, st)
	eng.state["stations"].append(st)
	t["station_id"] = st["id"]
	match kind:
		"rail":
			t["rail_owner"] = comp["id"]
			t["rail_level"] = maxi(int(t["rail_level"]), 1)
		"hyperloop":
			t["rail_owner"] = comp["id"]
			t["rail_level"] = 3
		"road":
			t["road_owner"] = comp["id"]
	if t["terrain"] == "forest":
		t["terrain"] = "grass"
	comp["cash"] -= cost
	comp["monthly_exp"] += cost
	record["cost"] += cost
	record["stations"].append({"id": st["id"], "pos": pos, "before": before, "cost": cost})
	eng.mark_index_dirty()
	return st


static func push_undo(eng: TycoonEngine, record: Dictionary) -> void:
	eng.state["undo_stack"].append(record)
	if (eng.state["undo_stack"] as Array).size() > Balance.UNDO_DEPTH:
		eng.state["undo_stack"].pop_front()


# 직전 건설을 되돌린다. 지금도 서 있는 것만 환불하고, 다른 노선이 쓰고 있으면 거부한다.
static func cmd_undo(eng: TycoonEngine, comp: Dictionary) -> Dictionary:
	var stack: Array = eng.state["undo_stack"]
	if not comp["is_human"] or stack.is_empty():
		return Msg.fail("ERR_NOTHING_TO_UNDO")
	var rec: Dictionary = stack[stack.size() - 1]
	var own_route: String = rec["route_id"]
	var standing_tiles: Array = []
	for snap: Dictionary in rec["tiles"]:
		var t: Dictionary = eng.tile_at(snap["pos"])
		if t["station_id"] == "" and _infra_of(t) == snap["after"]:
			standing_tiles.append(snap)
			if not routes_using(eng, snap["pos"], own_route).is_empty():
				return Msg.fail("ERR_IN_USE")
	var standing_stations: Array = []
	for s: Dictionary in rec["stations"]:
		if not eng._find_station(s["id"]).is_empty():
			standing_stations.append(s)
			if not routes_using(eng, s["pos"], own_route).is_empty():
				return Msg.fail("ERR_IN_USE")
	stack.pop_back()

	var fresh: bool = int(eng.state["tick"]) - int(rec["tick"]) <= Balance.UNDO_GRACE_TICKS
	var rate: float = 1.0 if fresh else Balance.UNDO_LATE_REFUND
	var station_cost: int = 0
	for s: Dictionary in rec["stations"]:
		station_cost += int(s["cost"])
	var refund: float = 0.0
	if own_route != "" and not eng._find_route(own_route).is_empty():
		var kept: Array = []
		for v: Dictionary in eng.state["vehicles"]:
			if v["route_id"] == own_route:
				Traffic.release(eng, v)
				refund += (float(GameData.get_vehicle_spec(v["spec_id"])["cost"]) if fresh else float(OpsSystem.resale_value(eng, v)) / rate)
			else:
				kept.append(v)
		eng.state["vehicles"] = kept
		eng.state["routes"] = eng.state["routes"].filter(func(r: Dictionary) -> bool: return r["id"] != own_route)
		eng.mark_index_dirty()
	if not (rec["tiles"] as Array).is_empty():
		refund += float(int(rec["cost"]) - station_cost) * float(standing_tiles.size()) / float((rec["tiles"] as Array).size())
	for snap: Dictionary in standing_tiles:
		eng.tile_at(snap["pos"]).merge(snap["before"], true)
	for s: Dictionary in standing_stations:
		refund += float(s["cost"])
		var sid: String = s["id"]
		eng.state["stations"] = eng.state["stations"].filter(func(x: Dictionary) -> bool: return x["id"] != sid)
		var t: Dictionary = eng.tile_at(s["pos"])
		t.merge(s["before"], true)
		t["station_id"] = ""
	var paid_back: int = int(refund * rate)
	comp["cash"] += paid_back
	comp["monthly_exp"] -= paid_back
	eng.mark_index_dirty()
	eng.structures_changed.emit()
	eng.notify_infra_changed(comp["id"])
	return Msg.ok("MSG_UNDONE", [Msg.money(paid_back)], {"refund": paid_back})


static func cmd_bulldoze(eng: TycoonEngine, comp: Dictionary, pos: Vector2i) -> Dictionary:
	var t: Dictionary = eng.tile_at(pos)
	if t["station_id"] != "":
		var st: Dictionary = eng._find_station(t["station_id"])
		if st.is_empty() or st["owner_id"] != comp["id"]:
			return Msg.fail("ERR_NOT_OWNER")
		if not routes_using(eng, pos).is_empty():
			return Msg.fail("ERR_IN_USE")
		var sid: String = st["id"]
		eng.state["stations"] = eng.state["stations"].filter(func(s: Dictionary) -> bool: return s["id"] != sid)
		t.merge({"station_id": "", "rail_owner": "", "rail_level": 0, "road_owner": ""}, true)
		eng.mark_index_dirty()
		eng.structures_changed.emit()
		eng.notify_infra_changed(comp["id"])
		return Msg.ok("MSG_STATION_DEMOLISHED")
	if t["rail_owner"] == comp["id"]:
		t.merge({"rail_owner": "", "rail_level": 0, "tunnel": "", "damaged": false}, true)
		if t["road_owner"] == "":
			t["bridge"] = ""
		eng.notify_infra_changed(comp["id"])
		return Msg.ok("MSG_TRACK_DEMOLISHED")
	if t["road_owner"] == comp["id"]:
		t["road_owner"] = ""
		if t["rail_owner"] == "":
			t["bridge"] = ""
		eng.notify_infra_changed(comp["id"])
		return Msg.ok("MSG_ROAD_DEMOLISHED")
	return Msg.fail("ERR_NOT_OWNER" if (t["rail_owner"] != "" or t["road_owner"] != "") else "ERR_NOTHING_HERE")


static func cmd_repair_track(eng: TycoonEngine, comp: Dictionary, pos: Vector2i) -> Dictionary:
	var t: Dictionary = eng.tile_at(pos)
	if not bool(t["damaged"]):
		return Msg.fail("ERR_NOT_DAMAGED")
	if t["rail_owner"] != comp["id"]:
		return Msg.fail("ERR_NOT_OWNER")
	var cost: int = int(GameData.COSTS["repair"])
	if int(comp["cash"]) < cost:
		return Msg.fail("ERR_NEED_CASH", [Msg.money(cost)])
	comp["cash"] -= cost
	comp["monthly_exp"] += cost
	t["damaged"] = false
	if comp["is_human"]:
		eng.sfx_requested.emit("build_rail")
	eng.notify_infra_changed(comp["id"])
	return Msg.ok("MSG_REPAIRED", [Msg.money(cost)])


# 이 타일을 지나는 노선 목록. except로 준 노선은 뺀다.
static func routes_using(eng: TycoonEngine, pos: Vector2i, except: String = "") -> Array:
	var target := Vector2(pos)
	return eng.state["routes"].filter(func(r: Dictionary) -> bool:
		return r["id"] != except and (r["path"] as Array).has(target))


static func _infra_of(t: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for k: String in INFRA_FIELDS:
		out[k] = t[k]
	return out


static func _nearest_place_name(eng: TycoonEngine, pos: Vector2i) -> String:
	var best: String = "Central"
	var best_d: float = INF
	for ind: Dictionary in eng.state["industries"]:
		var d: float = Vector2(ind["x"], ind["y"]).distance_to(Vector2(pos))
		if d <= 2.5 and d < best_d:
			best_d = d
			best = String(GameData.INDUSTRIES[ind["kind"]]["name"])
	if best_d < INF:
		return best
	for town: Dictionary in eng.state["towns"]:
		var d: float = Vector2(town["x"], town["y"]).distance_to(Vector2(pos))
		if d < best_d:
			best_d = d
			best = town["name"]
	return best


# 역이 받을 수 있는 화물과 공급받는 화물을 다시 계산한다.
static func refresh_station_catchment(eng: TycoonEngine, st: Dictionary) -> void:
	var accepts: Dictionary = {}
	var supplies: Dictionary = {}
	var sp := Vector2(st["x"], st["y"])
	var reach: float = float(st["radius"]) + 0.6
	for town: Dictionary in eng.state["towns"]:
		if Vector2(town["x"], town["y"]).distance_to(sp) <= reach:
			supplies["passengers"] = true
			supplies["mail"] = true
			for c: String in GameData.TOWN_ACCEPTED:
				if int(GameData.CARGOS[c]["era"]) <= int(eng.state["era"]):
					accepts[c] = true
	for ind: Dictionary in eng.state["industries"]:
		if Vector2(ind["x"], ind["y"]).distance_to(sp) <= reach:
			for c: String in ind["produces"]:
				supplies[c] = true
			for c: String in ind["accepts"]:
				accepts[c] = true
	st["accepts"] = accepts.keys()
	st["supplies"] = supplies.keys()
