class_name RouteSystem
extends RefCounted

# 노선 만들기·없애기와, 선로가 바뀔 때 노선 상태를 다시 맞추는 일.

const STATION_KIND: Dictionary = {"rail": "rail", "road": "road", "sea": "port", "air": "airport", "hyperloop": "hyperloop"}


static func cmd_create_route(eng: TycoonEngine, comp: Dictionary, cmd: Dictionary) -> Dictionary:
	var mode: String = cmd["mode"]
	var ids: Array = cmd["station_ids"]
	for i: int in range(ids.size()):
		var st: Dictionary = eng._find_station(ids[i])
		if st.is_empty():
			return Msg.fail("ERR_STATION_GONE")
		if st["owner_id"] != comp["id"]:
			return Msg.fail("ERR_NOT_OWNER")
		if st["kind"] != STATION_KIND[mode]:
			return Msg.fail("ERR_STATION_KIND")
		if i > 0 and ids[i] == ids[i - 1]:
			return Msg.fail("ERR_SAME_STATION")
	var route: Dictionary = {
		"id": "rt_%d" % eng._next_id(), "owner_id": comp["id"], "mode": mode,
		"station_ids": ids.duplicate(), "path": [], "stops": [], "status": "ok",
		"wait_full": false, "total_profit": 0,
		"rev": 0, "cost": 0, "waits": 0, "last_rev": 0, "last_cost": 0, "last_waits": 0
	}
	if not _trace(eng, route):
		return Msg.fail("ERR_NOT_CONNECTED")
	eng.state["routes"].append(route)
	eng.mark_index_dirty()
	eng.notify_routes_changed()

	var spec_id: String = cmd.get("spec_id", "")
	if spec_id != "":
		var bought: Dictionary = OpsSystem.cmd_buy_vehicle(eng, comp, route["id"], spec_id)
		if not bought["ok"]:
			bought["route_id"] = route["id"]
			return bought
	return Msg.ok("MSG_LINE_OPENED", [], {"route_id": route["id"]})


static func cmd_delete_route(eng: TycoonEngine, comp: Dictionary, route_id: String) -> Dictionary:
	var route: Dictionary = eng._find_route(route_id)
	if route.is_empty() or route["owner_id"] != comp["id"]:
		return Msg.fail("ERR_ROUTE_GONE")
	var refund: int = 0
	var kept: Array = []
	for v: Dictionary in eng.state["vehicles"]:
		if v["route_id"] == route_id:
			refund += OpsSystem.resale_value(eng, v)
			Traffic.release(eng, v)
		else:
			kept.append(v)
	eng.state["vehicles"] = kept
	eng.state["routes"] = eng.state["routes"].filter(func(r: Dictionary) -> bool: return r["id"] != route_id)
	comp["cash"] += refund
	eng.mark_index_dirty()
	eng.notify_routes_changed()
	return Msg.ok("MSG_LINE_CLOSED", [Msg.money(refund)], {"refund": refund})


static func cmd_set_wait_full(eng: TycoonEngine, comp: Dictionary, route_id: String, on: bool) -> Dictionary:
	var route: Dictionary = eng._find_route(route_id)
	if route.is_empty() or route["owner_id"] != comp["id"]:
		return Msg.fail("ERR_ROUTE_GONE")
	route["wait_full"] = on
	return Msg.ok("MSG_WAIT_FULL_ON" if on else "MSG_WAIT_FULL_OFF")


# 역 순서대로 길을 찾아 path와 stops를 채운다. 끊겨 있으면 false.
static func _trace(eng: TycoonEngine, route: Dictionary) -> bool:
	var path: Array[Vector2] = []
	var stops: Array = []
	var ids: Array = route["station_ids"]
	for i: int in range(ids.size()):
		var st: Dictionary = eng._find_station(ids[i])
		if st.is_empty():
			return false
		var here := Vector2i(st["x"], st["y"])
		if i == 0:
			path.append(Vector2(here))
		else:
			var prev: Dictionary = eng._find_station(ids[i - 1])
			var leg: Array[Vector2] = SmartPathfinder.find_operational_path(
				eng.state, route["mode"], Vector2i(prev["x"], prev["y"]), here, route["owner_id"])
			if leg.size() < 2:
				return false
			leg.remove_at(0)
			path.append_array(leg)
		stops.append(path.size() - 1)
	route["path"] = path
	route["stops"] = stops
	var slow := PackedFloat32Array()
	for i: int in range(path.size() - 1):
		slow.append(_segment_speed(eng, route["mode"], Vector2i(path[i].round()), Vector2i(path[i + 1].round())))
	route["pace"] = slow
	var fast := PackedByteArray()
	var key: String = "fast_" + String(route["mode"])
	for i: int in range(path.size() - 1):
		fast.append(1 if eng.tile_at(Vector2i(path[i].round())).get(key, false) and eng.tile_at(Vector2i(path[i + 1].round())).get(key, false) else 0)
	route["fast"] = fast
	route["bend"] = bend_caps(path, func(p: Vector2i) -> bool: return eng.tile_at(p)["station_id"] != "") if route["mode"] in ["rail", "hyperloop"] else PackedFloat32Array()
	if Traffic.applies_to(route):
		Traffic.describe_path(eng, route)
	return true


# 길의 종류에 따른 차의 순항 속도. 고속선로가 아니면 열차는 시속 200km까지만, 고속도로에서는 버스와 트럭이 더 빨리 달린다
static func cruise(mode: String, speed: float, fast: bool) -> float:
	if mode == "rail":
		return speed if fast else minf(speed, Balance.RAIL_LIMIT)
	if mode == "road" and fast:
		return maxf(speed, minf(speed * Balance.ROAD_BOOST, Balance.ROAD_FAST_MAX))
	return speed


# 굽이마다 [칸 번호, 도는 반경(칸)]. 화면의 곡선(LanePath)과 같은 셈이다
static func bend_turns(cells: Array, in_station: Callable) -> Array:
	var out: Array = []
	var n: int = cells.size()
	var corners: Array[int] = []
	for i: int in range(1, n - 1):
		if absf((Vector2(cells[i]) - Vector2(cells[i - 1])).dot(Vector2(cells[i + 1]) - Vector2(cells[i]))) < 0.1:
			corners.append(i)
	for k: int in range(corners.size()):
		var c: int = corners[k]
		var turn: float = minf(Balance.BEND_MAX, minf(float(c - corners[k - 1]) * 0.5 if k > 0 else float(c), float(corners[k + 1] - c) * 0.5 if k < corners.size() - 1 else float(n - 1 - c)))
		for q: int in range(1, ceili(turn) + 1):
			if (c - q >= 0 and in_station.call(Vector2i(cells[c - q]))) or (c + q < n and in_station.call(Vector2i(cells[c + q]))):
				turn = minf(turn, float(q) - 0.5)
				break
		out.append([c, turn])
	return out


# 굽은 선로의 제한 속도(칸과 칸 사이마다, 칸/초). 곧은 구간이 길수록 크게 돌 수 있어 덜 줄인다.
# 굽이 앞에서 미리 줄이도록 앞뒤 칸의 제한을 제동 거리만큼 이어 준다. 화면의 곡선(LanePath)과 같은 반경을 쓴다.
static func bend_caps(cells: Array, in_station: Callable) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var n: int = cells.size()
	if n < 2:
		return out
	out.resize(n - 1)
	out.fill(99.0)
	for turn: Array in bend_turns(cells, in_station):
		var c: int = turn[0]
		var cap: float = Balance.BEND_BASE + Balance.BEND_SPEED * sqrt(maxf(0.45, turn[1]))
		out[c - 1] = minf(out[c - 1], cap)
		out[c] = minf(out[c], cap)
	for i: int in range(1, n - 1):
		out[i] = minf(out[i], sqrt(out[i - 1] * out[i - 1] + 2.0 * Balance.BRAKE))
	for i: int in range(n - 3, -1, -1):
		out[i] = minf(out[i], sqrt(out[i + 1] * out[i + 1] + 2.0 * Balance.BRAKE))
	return out


# 경사와 손상 때문에 느려지는 비율(칸과 칸 사이)
static func _segment_speed(eng: TycoonEngine, mode: String, a: Vector2i, b: Vector2i) -> float:
	if mode == "air" or mode == "sea":
		return 1.0
	var ta: Dictionary = eng.tile_at(a)
	var tb: Dictionary = eng.tile_at(b)
	var flat_a: bool = ta["bridge"] != "" or ta["tunnel"] != ""
	var flat_b: bool = tb["bridge"] != "" or tb["tunnel"] != ""
	var rise: int = 0 if flat_a or flat_b else absi(int(ta["elevation"]) - int(tb["elevation"]))
	var pace: float = 1.0 / (1.0 + Balance.GRADE_PENALTY * float(rise))
	if bool(ta["damaged"]) or bool(tb["damaged"]):
		pace *= Balance.DAMAGED_SPEED
	return pace


# 선로·역이 바뀐 회사의 노선을 다시 잇는다. 끊긴 노선의 차량은 멈추고 돈을 벌지 못한다.
static func refresh(eng: TycoonEngine, company_id: String = "") -> void:
	var redo: Array = []
	for route: Dictionary in eng.state["routes"]:
		if company_id != "" and route["owner_id"] != company_id:
			continue
		var old_path: Array = route["path"]
		var old_kinds: PackedByteArray = route.get("kinds", PackedByteArray())
		if not _trace(eng, route):
			if route["status"] != "broken":
				route["status"] = "broken"
				_strand(eng, route)
				if route["owner_id"] == "player":
					eng._push_news("NEWS_LINE_BROKEN", [_end_name(eng, route, 0), _end_name(eng, route, -1)], "alert")
			continue
		if route["status"] == "broken" or old_path != route["path"]:
			route["status"] = "ok"
			_return_to_stops(eng, route)
		elif route.has("kinds") and old_kinds != route["kinds"]:
			redo.append(route["id"])
	if redo.is_empty():
		return
	# 선로가 바뀐 노선의 열차는 자리를 모두 놓은 뒤에 다시 잡는다. 한 대씩 하면 옛 기준과 새 기준이 섞여 마주 선다
	var trains: Array = eng.state["vehicles"].filter(func(v: Dictionary) -> bool: return redo.has(v["route_id"]))
	for v: Dictionary in trains:
		Traffic.release_track(eng, v)
	# 외길에 이미 들어선 열차부터 자리를 잡는다
	trains.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["waited"]) < int(b["waited"]) if int(a["waited"]) != int(b["waited"]) else int(a["num"]) < int(b["num"]))
	for v: Dictionary in trains:
		Traffic.reseat(eng, v, eng._find_route(v["route_id"]))


static func _strand(eng: TycoonEngine, route: Dictionary) -> void:
	for v: Dictionary in eng.state["vehicles"]:
		if v["route_id"] == route["id"]:
			Traffic.release(eng, v)
			v["state"] = "stranded"
			v["v"] = 0.0
			v["next"] = -1


# 길이 달라지면 차량을 가장 가까운 정차역으로 보내 다시 출발시킨다.
static func _return_to_stops(eng: TycoonEngine, route: Dictionary) -> void:
	for v: Dictionary in eng.state["vehicles"]:
		if v["route_id"] != route["id"]:
			continue
		Traffic.release(eng, v)
		var here := Vector2(v["x"], v["y"])
		var best: int = route["stops"][0]
		for s: int in route["stops"]:
			if (route["path"][s] as Vector2).distance_to(here) < (route["path"][best] as Vector2).distance_to(here):
				best = s
		OpsSystem.place_at_stop(v, route, best)


static func _end_name(eng: TycoonEngine, route: Dictionary, idx: int) -> String:
	var ids: Array = route["station_ids"]
	var st: Dictionary = eng._find_station(ids[idx])
	return "" if st.is_empty() else "@" + String(st["base"])


static func _industry_by(eng: TycoonEngine, sid: String) -> String:
	var st: Dictionary = eng._find_station(sid)
	if st.is_empty():
		return ""
	var best: int = int(st["radius"]) + 1
	var out: String = ""
	for ind: Dictionary in eng.state["industries"]:
		var d: int = maxi(absi(int(ind["x"]) - int(st["x"])), absi(int(ind["y"]) - int(st["y"])))
		if d < best:
			best = d
			out = Names.industry(ind)
	return out


static func display_name(eng: TycoonEngine, route: Dictionary) -> String:
	var a: String = Names.t(_end_name(eng, route, 0).trim_prefix("@"))
	var b: String = Names.t(_end_name(eng, route, -1).trim_prefix("@"))
	# 같은 도시 둘레의 공장과 광산을 이으면 양쪽 이름이 같아진다. 그때는 곁에 있는 산업 이름을 쓴다
	if a == b:
		var near: String = _industry_by(eng, route["station_ids"][-1])
		if near != "":
			b = near
		else:
			near = _industry_by(eng, route["station_ids"][0])
			a = near if near != "" else a
	return "%s – %s" % [a, b]
