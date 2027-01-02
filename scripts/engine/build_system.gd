class_name BuildSystem
extends RefCounted

# 선로·역 건설, 철거, 되돌리기, 수리. 상태는 TycoonEngine이 갖고, 여기에는 규칙만 둔다.

# 되돌릴 때 복원하는 타일 필드
const INFRA_FIELDS: Array = ["rail_owner", "rail_level", "road_owner", "bridge", "tunnel", "terrain", "fast_rail", "fast_road"]


# 건설 전 견적. 화면 미리보기와 실제 건설이 같은 함수를 쓰므로 금액이 어긋나지 않는다.
static func quote_path(eng: TycoonEngine, cid: String, mode: String, points: Array, strategy: String, is_double: bool, fast: bool = false) -> Dictionary:
	if fast and int(eng.state["era"]) < int(GameData.FAST_ERA.get(mode, 9)):
		return {"valid": false, "code": "ERR_ERA_LOCKED", "args": [int(GameData.FAST_ERA.get(mode, 9))], "tiles": [], "bridges": [], "tunnels": [], "cost": 0, "total_cost": 0, "max_grade": 0}
	if Continents.is_land_mode(mode) and Continents.points_cross_continents(eng.state, points):
		return {"valid": false, "code": Continents.ERR_CROSS_CONTINENT, "args": [], "tiles": [], "bridges": [], "tunnels": [], "cost": 0, "total_cost": 0, "max_grade": 0}
	var prev: Dictionary = SmartPathfinder.preview_build_chain(eng.state, mode + ("_fast" if fast else ""), points, cid, strategy)
	prev["cost"] = int(float(prev["cost"]) * Perks.mult(eng, cid, "build"))
	prev["total_cost"] = int(prev["cost"])
	if not prev["valid"] or not is_double or mode != "rail" or fast:
		return prev
	var paid: Dictionary = {}
	for p: Vector2i in prev["tiles"]:
		var t: Dictionary = eng.tile_at(p)
		if t["station_id"] == "" and not t.has("plan") and int(t["rail_level"]) < 2 and not paid.has(p):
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
	var fast: bool = bool(cmd.get("fast", false)) and GameData.FAST_ERA.has(mode)
	var quote: Dictionary = quote_path(eng, comp["id"], mode, points, cmd.get("strategy", "balanced"), is_double, fast)
	if not quote["valid"]:
		return Msg.fail(quote["code"], quote["args"])
	var total: int = quote["total_cost"]
	if int(comp["cash"]) < total:
		return Msg.fail("ERR_NEED_CASH", [Msg.money(total)])
	var record: Dictionary = lay_tiles(eng, comp, mode, quote["tiles"], is_double, total, fast, quote["tunnels"], quote["bridges"])
	if comp["is_human"] and total > 0:
		push_undo(eng, record)
		eng.sfx_requested.emit("build_rail")
	eng.notify_infra_changed(comp["id"])
	return Msg.ok("MSG_TRACK_BUILT", [(quote["tiles"] as Array).size(), Msg.money(total)], {"cost": total})


# 노선에서 아직 외길인 칸과, 모두 복선으로 바꾸는 값
static func quote_double(eng: TycoonEngine, route: Dictionary) -> Dictionary:
	var tiles: Array = []
	var seen: Dictionary = {}
	if route["mode"] == "rail" and route["status"] == "ok":
		for q: Vector2 in route["path"]:
			var p := Vector2i(q)
			var t: Dictionary = eng.tile_at(p)
			if t["station_id"] == "" and int(t["rail_level"]) == 1 and t["rail_owner"] == route["owner_id"] and not seen.has(p):
				seen[p] = true
				tiles.append(p)
	return {"tiles": tiles, "cost": int(float(tiles.size() * int(GameData.COSTS["rail_double"])) * Perks.mult(eng, route["owner_id"], "build"))}


# ===== 교행지: 외길 가운데 두 열차가 비켜 갈 수 있게 놓는 짧은 복선 =====
const LOOP_GAP: int = 3          # 교행지끼리, 또 역과 떨어져야 하는 칸 수
const PASSING_COST_RATE: float = 0.35  # 교행선 추가 비용은 전체 복선화 비용의 35%


# 선로 목록에서 역·계획 칸을 뺀 외길(단선) 칸 수
static func single_track_count(eng: TycoonEngine, tiles: Array) -> int:
	var seen: Dictionary = {}
	var count: int = 0
	for raw: Variant in tiles:
		var p := Vector2i(raw)
		if seen.has(p):
			continue
		seen[p] = true
		var t: Dictionary = eng.tile_at(p)
		if t["station_id"] == "" and not t.has("plan") and int(t["rail_level"]) < 2:
			count += 1
	return count


# 교행선(자동) 선택 시 선로 길이에 맞춰 놓을 교행지 개수
static func passing_loop_count(single_tiles: int, room: int) -> int:
	var min_run: int = room + 2 + LOOP_GAP * 2
	if single_tiles < min_run:
		return 0
	var unit_len: float = float(maxi(room + 2, 6))
	return clampi(roundi(float(single_tiles) * PASSING_COST_RATE / unit_len), 1, 6)


# 교행선 추가 건설비: 기본 교행선 구간은 전체 복선화 비용의 35%를 기준으로 셈한다
static func passing_extra_cost(eng: TycoonEngine, cid: String, track_tiles: Array, loop_tiles: Array, loop_count: int, room: int) -> int:
	if loop_tiles.is_empty():
		return 0
	var perk: float = Perks.mult(eng, cid, "build")
	var single_n: int = single_track_count(eng, track_tiles)
	var double_extra: float = float(single_n * int(GameData.COSTS["rail_double"])) * perk
	if double_extra <= 0.0:
		return 0
	var base_n: int = maxi(1, passing_loop_count(single_n, room))
	var base_cost: float = double_extra * PASSING_COST_RATE
	if loop_count <= base_n:
		return int(round(base_cost))
	# 기본 교행선보다 교행지를 더 늘린 경우 비례해 올리되 전체 복선화 비용의 85%를 넘지 않는다
	var scaled: float = base_cost * float(loop_count) / float(base_n)
	return int(round(minf(double_extra * 0.85, scaled)))


# 길 위에 교행지 n곳을 고르게 놓을 칸들. room: 열차가 차지하는 칸. 놓을 자리가 모자라면 되는 만큼만 돌려준다
static func loop_spots(eng: TycoonEngine, tiles: Array, n: int, room: int) -> Array:
	var long: int = room + 2
	# 외길만 이어지는 구간을 찾는다
	var runs: Array = []
	var from: int = -1
	for i: int in range(tiles.size() + 1):
		var free: bool = false
		if i < tiles.size():
			var t: Dictionary = eng.tile_at(Vector2i(tiles[i]))
			free = t["station_id"] == "" and not t.has("plan") and int(t["rail_level"]) < 2
		if free and from < 0:
			from = i
		elif not free and from >= 0:
			runs.append([from, i - from])
			from = -1
	var out: Array = []
	# 가장 긴 구간부터 하나씩 나누어 맡긴다
	var share: Array = runs.map(func(_r: Array) -> int: return 0)
	for _k: int in range(n):
		var best: int = -1
		var gap: float = 0.0
		for i: int in range(runs.size()):
			var left: float = float(int(runs[i][1]) - (int(share[i]) + 1) * long) / float(int(share[i]) + 2)
			if left >= float(LOOP_GAP) and left > gap:
				gap = left
				best = i
		if best < 0:
			break
		share[best] = int(share[best]) + 1
	for i: int in range(runs.size()):
		var k: int = share[i]
		if k == 0:
			continue
		var space: float = float(int(runs[i][1]) - k * long) / float(k + 1)
		for j: int in range(k):
			var at: int = int(runs[i][0]) + roundi(space * float(j + 1)) + long * j
			var one: Array = []
			for q: int in range(long):
				one.append(Vector2i(tiles[at + q]))
			out.append(one)
	return out


# 이미 있는 노선에 교행지 한 곳을 더하는 값
static func quote_loop(eng: TycoonEngine, route: Dictionary) -> Dictionary:
	if route["mode"] != "rail" or route["status"] != "ok":
		return {"tiles": [], "cost": 0}
	var room: int = 3
	for v: Dictionary in eng.state["vehicles"]:
		if v["route_id"] == route["id"]:
			room = maxi(room, int(v["len"]))
	var spots: Array = loop_spots(eng, route["path"], 1, room)
	if spots.is_empty():
		return {"tiles": [], "cost": 0}
	return {"tiles": spots[0], "cost": int(float((spots[0] as Array).size() * int(GameData.COSTS["rail_double"])) * Perks.mult(eng, route["owner_id"], "build"))}


static func cmd_add_loop(eng: TycoonEngine, comp: Dictionary, route_id: String) -> Dictionary:
	var route: Dictionary = eng._find_route(route_id)
	if route.is_empty() or route["owner_id"] != comp["id"]:
		return Msg.fail("ERR_ROUTE_GONE")
	var q: Dictionary = quote_loop(eng, route)
	if (q["tiles"] as Array).is_empty():
		return Msg.fail("ERR_NO_LOOP")
	if int(comp["cash"]) < int(q["cost"]):
		return Msg.fail("ERR_NEED_CASH", [Msg.money(int(q["cost"]))])
	for p: Vector2i in q["tiles"]:
		eng.tile_at(p)["rail_level"] = 2
	comp["cash"] -= int(q["cost"])
	comp["monthly_exp"] += int(q["cost"])
	if comp["is_human"]:
		eng.sfx_requested.emit("build_rail")
	eng.notify_infra_changed(comp["id"])
	return Msg.ok("MSG_LOOP_ADDED", [Msg.money(int(q["cost"]))], {"cost": int(q["cost"]), "tiles": q["tiles"]})


# 달리는 노선을 통째로 복선으로 바꾼다. 열차는 멈추지 않는다
static func cmd_double_line(eng: TycoonEngine, comp: Dictionary, route_id: String) -> Dictionary:
	var route: Dictionary = eng._find_route(route_id)
	if route.is_empty() or route["owner_id"] != comp["id"]:
		return Msg.fail("ERR_ROUTE_GONE")
	var q: Dictionary = quote_double(eng, route)
	if (q["tiles"] as Array).is_empty():
		return Msg.fail("ERR_ALREADY_DOUBLE")
	if int(comp["cash"]) < int(q["cost"]):
		return Msg.fail("ERR_NEED_CASH", [Msg.money(int(q["cost"]))])
	for p: Vector2i in q["tiles"]:
		eng.tile_at(p)["rail_level"] = 2
	comp["cash"] -= int(q["cost"])
	comp["monthly_exp"] += int(q["cost"])
	if comp["is_human"]:
		eng.sfx_requested.emit("build_rail")
	eng.notify_infra_changed(comp["id"])
	return Msg.ok("MSG_LINE_DOUBLED", [(q["tiles"] as Array).size(), Msg.money(int(q["cost"]))], {"cost": int(q["cost"])})


# 타일에 선로·도로를 놓고 돈을 낸 뒤, 되돌리기에 쓸 기록을 돌려준다.
static func lay_tiles(eng: TycoonEngine, comp: Dictionary, mode: String, tiles: Array, is_double: bool, total: int, fast: bool = false, tunnels: Array = [], bridges: Array = []) -> Dictionary:
	var bridge_list: Array = bridges
	if bridge_list.is_empty() and WorldGen.is_relief(eng.state) and tiles.size() >= 3:
		# LinePlanner처럼 bridges를 넘기지 않는 호출에서도 협곡 다리가 빠지지 않게 계산한다
		var rel: Dictionary = SmartPathfinder.relief_structures(eng.state, tiles, false)
		if bool(rel.get("valid", false)):
			bridge_list = rel["bridges"]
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
				t["rail_level"] = maxi(int(t["rail_level"]), 2 if is_double or fast else 1)
				if fast:
					t["fast_rail"] = true
			"hyperloop":
				t["rail_owner"] = comp["id"]
				t["rail_level"] = 3
			_:
				# 도시 길은 시의 것이라 그대로 빌려 쓴다
				if t["road_owner"] != TownSystem.PUBLIC:
					t["road_owner"] = comp["id"]
					if fast:
						t["fast_road"] = true
		if t["terrain"] == "water" or bridge_list.has(p):
			t["bridge"] = mode
		elif t["terrain"] == "mountain" or tunnels.has(p):
			t["tunnel"] = mode
		elif t["terrain"] == "forest":
			t["terrain"] = "grass"
		var after: Dictionary = _infra_of(t)
		if after != before:
			snaps.append({"pos": p, "before": before, "after": after})
	comp["cash"] -= total
	comp["monthly_exp"] += total
	return {"tick": int(eng.state["tick"]), "cost": total, "tiles": snaps, "stations": [], "route_id": ""}


# 역이 차지하는 칸. 가운데가 pos이고, 짝수 길이면 뒤쪽이 한 칸 길다.
static func strip(pos: Vector2i, length: int, axis: String) -> Array:
	var d := Vector2i(1, 0) if axis == "h" else Vector2i(0, 1)
	var out: Array = []
	for i: int in range(length):
		out.append(pos + d * (i - (length - 1) / 2))
	return out


# 역 종류마다 차지하는 땅. 공항은 큰 지도에서 활주로가 들어가는 넓이를 쓴다.
static func footprint(eng: TycoonEngine, kind: String, pos: Vector2i, length: int, axis: String) -> Array:
	if kind == "airport" and LinePlanner.is_big(eng):
		var out: Array = []
		var size := Vector2i(5, 4) if axis != "v" else Vector2i(4, 5)
		for dy: int in range(size.y):
			for dx: int in range(size.x):
				out.append(pos + Vector2i(dx - (size.x - 1) / 2, dy - (size.y - 1) / 2))
		return out
	return strip(pos, length, axis)


static func strip_error(eng: TycoonEngine, cid: String, kind: String, cells: Array) -> String:
	var level: int = int(eng.tile_at(cells[cells.size() / 2])["elevation"]) if _on_map(eng, cells[cells.size() / 2]) else 0
	for p: Vector2i in cells:
		if not _on_map(eng, p):
			return "ERR_OFF_MAP"
		var err: String = station_error(eng, cid, kind, p)
		if err != "":
			return err
		var t: Dictionary = eng.tile_at(p)
		if cells.size() > 1 and (t["rail_owner"] != "" or t["road_owner"] != "" or int(t["elevation"]) != level):
			return "ERR_SITE_BLOCKED"
	# 높낮이 지도(relief): 역·공항·항구는 평평한 자리에만 세운다
	if WorldGen.is_relief(eng.state) and cells.size() == 1:
		var p0: Vector2i = cells[0]
		if kind == "airport":
			for d: Vector2i in SmartPathfinder.DIRS:
				var q: Vector2i = p0 + d
				if not _on_map(eng, q):
					return "ERR_SITE_BLOCKED"
				var nt: Dictionary = eng.tile_at(q)
				if nt["terrain"] == "water" or int(nt["elevation"]) != level:
					return "ERR_SITE_BLOCKED"
		elif kind == "rail" or kind == "hyperloop":
			var gentle: int = 0
			for d: Vector2i in SmartPathfinder.DIRS:
				var q: Vector2i = p0 + d
				if _on_map(eng, q):
					var nt: Dictionary = eng.tile_at(q)
					if nt["terrain"] != "water" and absi(int(nt["elevation"]) - level) <= 1:
						gentle += 1
			if gentle == 0:
				return "ERR_SITE_BLOCKED"
	return ""


static func _on_map(eng: TycoonEngine, p: Vector2i) -> bool:
	return p.x >= 0 and p.y >= 0 and p.x < int(eng.state["width"]) and p.y < int(eng.state["height"])


static func station_cost(kind: String, length: int) -> int:
	return int(GameData.COSTS["stations"][kind]) + int(GameData.COSTS["station_tile"]) * (length - 1)


static func station_error(eng: TycoonEngine, cid: String, kind: String, pos: Vector2i) -> String:
	var t: Dictionary = eng.tile_at(pos)
	if kind == "hyperloop" and int(eng.state["era"]) < 5:
		return "ERR_HYPERLOOP_ERA"
	if t["town_id"] != "" or t["industry_id"] != "" or t["station_id"] != "" or t["terrain"] == "mountain":
		return "ERR_SITE_BLOCKED"
	if kind == "port" and t["terrain"] != "coast":
		return "ERR_PORT_COAST"
	if kind == "port" and WorldGen.is_relief(eng.state):
		# 해안 절벽(높이 2 이상)에는 항구를 세우지 못하고, 같은 높이의 배후 평지가 하나 이상 붙어야 한다
		if int(t["elevation"]) > 1:
			return "ERR_SITE_BLOCKED"
		var flat_back: bool = false
		for d: Vector2i in SmartPathfinder.DIRS:
			var q: Vector2i = pos + d
			if _on_map(eng, q):
				var nt: Dictionary = eng.tile_at(q)
				if nt["terrain"] != "water" and int(nt["elevation"]) == int(t["elevation"]):
					flat_back = true
					break
		if not flat_back:
			return "ERR_SITE_BLOCKED"
	if kind == "port" and LinePlanner.is_big(eng) and WorldGen.open_water(eng, pos) < WorldGen.PORT_WATER:
		return "ERR_PORT_SMALL_WATER"
	if kind != "port" and t["terrain"] == "water":
		return "ERR_SITE_WATER"
	if (t["rail_owner"] != "" and t["rail_owner"] != cid) or (t["road_owner"] != "" and t["road_owner"] != cid and not (kind == "road" and t["road_owner"] == TownSystem.PUBLIC)):
		return "ERR_RIVAL_LAND"
	return ""


static func cmd_build_station(eng: TycoonEngine, comp: Dictionary, cmd: Dictionary) -> Dictionary:
	var kind: String = cmd["kind"]
	var pos := Vector2i(cmd["x"], cmd["y"])
	var length: int = int(cmd.get("length", 1)) if kind == "rail" or kind == "hyperloop" else 1
	var axis: String = cmd.get("axis", "h") if length > 1 or kind == "airport" else ""
	var err: String = strip_error(eng, comp["id"], kind, footprint(eng, kind, pos, length, axis))
	if err != "":
		return Msg.fail(err)
	var cost: int = station_cost(kind, length)
	if int(comp["cash"]) < cost:
		return Msg.fail("ERR_NEED_CASH", [Msg.money(cost)])
	var record: Dictionary = {"tick": int(eng.state["tick"]), "cost": 0, "tiles": [], "stations": [], "route_id": ""}
	var st: Dictionary = place_station(eng, comp, kind, pos, record, length, axis)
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
static func place_station(eng: TycoonEngine, comp: Dictionary, kind: String, pos: Vector2i, record: Dictionary, length: int = 1, axis: String = "") -> Dictionary:
	var cells: Array = footprint(eng, kind, pos, length, axis)
	var cost: int = station_cost(kind, length)
	var base: String = _nearest_place_name(eng, pos)
	var st: Dictionary = {
		"id": "st_%d" % eng._next_id(), "base": base, "name": "%s %s" % [base, kind.capitalize()],
		"owner_id": comp["id"], "kind": kind, "x": pos.x, "y": pos.y,
		"radius": reach_of(eng, kind),
		"cost": cost, "waiting": {}, "accepts": [], "supplies": [], "rating": 60, "platforms": Balance.PLATFORMS_START,
		"cells": cells, "axis": axis
	}
	refresh_station_catchment(eng, st)
	eng.state["stations"].append(st)
	var befores: Array = []
	for p: Vector2i in cells:
		var t: Dictionary = eng.tile_at(p)
		befores.append(_infra_of(t))
		t["station_id"] = st["id"]
		if length > 1:
			t["st_axis"] = axis
		match kind:
			"rail":
				t["rail_owner"] = comp["id"]
				t["rail_level"] = maxi(int(t["rail_level"]), 1)
			"hyperloop":
				t["rail_owner"] = comp["id"]
				t["rail_level"] = 3
			"road":
				if t["road_owner"] == "":
					t["road_owner"] = comp["id"]
		if t["terrain"] == "forest":
			t["terrain"] = "grass"
	comp["cash"] -= cost
	comp["monthly_exp"] += cost
	record["cost"] += cost
	record["stations"].append({"id": st["id"], "pos": pos, "cells": cells, "befores": befores, "cost": cost})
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
				refund += (float(OpsSystem.price_of(v)) if fresh else float(OpsSystem.resale_value(eng, v)) / rate)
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
		for i: int in range((s["cells"] as Array).size()):
			var t: Dictionary = eng.tile_at(s["cells"][i])
			t.merge(s["befores"][i], true)
			t["station_id"] = ""
			t.erase("st_axis")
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
		var sid: String = st["id"]
		# 여러 칸짜리 역은 노선이 지나지 않는 칸을 눌러도 역 전체가 없어진다. 그래서 노선이 이 역에 서는지로 본다
		if not routes_using(eng, pos).is_empty() or (eng.state["routes"] as Array).any(func(r: Dictionary) -> bool: return (r["station_ids"] as Array).has(sid)):
			return Msg.fail("ERR_IN_USE")
		eng.state["stations"] = eng.state["stations"].filter(func(s: Dictionary) -> bool: return s["id"] != sid)
		for p: Vector2i in cells_of(st):
			var c: Dictionary = eng.tile_at(p)
			c.merge({"station_id": "", "rail_owner": "", "rail_level": 0, "road_owner": TownSystem.PUBLIC if c.get("lot", "") == "road" else "", "fast_rail": false, "fast_road": false, "damaged": false}, true)
			c.erase("st_axis")
		eng.mark_index_dirty()
		eng.structures_changed.emit()
		eng.notify_infra_changed(comp["id"])
		return Msg.ok("MSG_STATION_DEMOLISHED")
	if t["rail_owner"] == comp["id"]:
		t.merge({"rail_owner": "", "rail_level": 0, "damaged": false, "fast_rail": false}, true)
		if t["road_owner"] == "":
			t["tunnel"] = ""
		if t["road_owner"] == "":
			t["bridge"] = ""
		eng.notify_infra_changed(comp["id"])
		return Msg.ok("MSG_TRACK_DEMOLISHED")
	if t["road_owner"] == comp["id"]:
		t["road_owner"] = ""
		t["fast_road"] = false
		if t["rail_owner"] == "":
			t["bridge"] = ""
			t["tunnel"] = ""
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


static func cells_of(st: Dictionary) -> Array:
	return st.get("cells", [Vector2i(st["x"], st["y"])])


static func _infra_of(t: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for k: String in INFRA_FIELDS:
		out[k] = t.get(k, false)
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
	var cells: Array = cells_of(st)
	var covers: Dictionary = {}
	for town: Dictionary in eng.state["towns"]:
		var share: float = TownSystem.cover(town, cells, float(st["radius"]), int(eng.state["width"]))
		if share > 0.0:
			covers[town["id"]] = share
			supplies["passengers"] = true
			supplies["mail"] = true
			for c: String in GameData.accepted_by_towns(Lands.world(eng)):
				if int(GameData.CARGOS[c]["era"]) <= int(eng.state["era"]):
					accepts[c] = true
	for ind: Dictionary in eng.state["industries"]:
		if reaches(st, Vector2(ind["x"], ind["y"])):
			for c: String in ind["produces"]:
				supplies[c] = true
			for c: String in ind["accepts"]:
				accepts[c] = true
	for c: String in Ext.MODULES["trade"].extra_accepts(eng, st):
		accepts[c] = true
	st["cover"] = covers
	st["accepts"] = accepts.keys()
	st["supplies"] = supplies.keys()


# 역이 손님과 짐을 모으는 반경(칸). 항구는 뒤쪽 넓은 땅의 짐을 모은다.
static func reach_of(eng: TycoonEngine, kind: String) -> int:
	if kind == "port" and int(eng.state["width"]) > 60:
		return 7
	return 4 if kind == "airport" or kind == "hyperloop" else 3


# 이 자리가 역의 반경 안인가. 긴 역은 어느 칸에서 재도 된다.
static func reaches(st: Dictionary, at: Vector2) -> bool:
	var reach: float = float(st["radius"]) + 0.6
	# 큰 지도(300×300)에서 먼 역을 제곱근 계산 없이 바로 걸러 낸다
	var span: float = reach + 5.0
	if absf(float(st["x"]) - at.x) > span or absf(float(st["y"]) - at.y) > span:
		return false
	var reach_sq: float = reach * reach
	for c: Vector2i in cells_of(st):
		if Vector2(c).distance_squared_to(at) <= reach_sq:
			return true
	return false
