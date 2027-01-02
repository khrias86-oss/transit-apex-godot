class_name OpsSystem
extends RefCounted

# 차량 구매·매각, 움직임, 정차와 운임. 상태는 TycoonEngine이 갖고, 여기에는 규칙만 둔다.

# 1배속 기준 기본 정차 시간(틱, 10틱 = 1초)과 회차·운임 보정 상수(A2)
const DWELL_BASE: Dictionary = {
	"bus": 40,
	"truck": 60,
	"rail": 80,
	"hyperloop": 80,
	"air": 120,
	"sea": 150
}
const DWELL_MAX_MULT: float = 1.6         # 짐이 많을 때 기본 정차의 최대 배율
const TRAIN_TURN_TICKS: int = 30          # 기차 종점 회차 추가 정차(3초)
const TRAIN_DEPART_TICKS: int = 15        # 종점 회차 후 천천히 출발하는 구간(1.5초)
const TRAIN_DEPART_SPEED: float = 0.35    # 회차 직후 출발 속도 비율(이후 1.0까지 완화)
const TRAIN_DEPART_ACCEL: float = 0.45    # 회차 직후 가속도 비율(이후 1.0까지 완화)
# 정차 시간 연장으로 줄어든 회전율을 보정하는 수단별 운임 상수(같은 노선 연수입 ±8% 이내 목표)
const DWELL_FARE_MULT: Dictionary = {
	"bus": 1.24,
	"truck": 1.16,
	"rail": 1.21,
	"hyperloop": 1.35,
	"air": 1.72,
	"sea": 1.12
}


static func dwell_kind(v: Dictionary) -> String:
	var mode: String = String(v.get("mode", "rail"))
	if mode == "road":
		var spec: Dictionary = GameData.get_vehicle_spec(String(v.get("spec_id", "")))
		return "bus" if String(spec.get("look", "")) == "bus" else "truck"
	return mode


# 정차 시간(틱): 기본 정차 × 짐 배율(1.0~1.6) × 승강장 초과 × 특전 + 기차 종점 회차(3초)
static func dwell_ticks(v: Dictionary, handled: int, overhang: float = 1.0, perk: float = 1.0, turnaround: bool = false) -> int:
	var base: int = int(DWELL_BASE.get(dwell_kind(v), DWELL_BASE["rail"]))
	var cap: float = maxf(1.0, float(v.get("capacity", 1)))
	var ratio: float = clampf(float(maxi(0, handled)) / (cap * 1.5), 0.0, 1.0)
	var load_mult: float = 1.0 + (DWELL_MAX_MULT - 1.0) * ratio
	var ticks: int = roundi(float(base) * load_mult * overhang * perk)
	if turnaround and (String(v.get("mode", "")) == "rail" or String(v.get("mode", "")) == "hyperloop"):
		ticks += TRAIN_TURN_TICKS
	return maxi(1, ticks)


static func dwell_fare_mult(v: Dictionary, eng: TycoonEngine = null) -> float:
	if v.is_empty() or (eng != null and not LinePlanner.is_big(eng)):
		return 1.0
	return float(DWELL_FARE_MULT.get(dwell_kind(v), 1.0))


static func cmd_buy_vehicle(eng: TycoonEngine, comp: Dictionary, route_id: String, spec_id: String, cars: int = 0) -> Dictionary:
	var route: Dictionary = eng._find_route(route_id)
	if route.is_empty() or route["owner_id"] != comp["id"]:
		return Msg.fail("ERR_ROUTE_GONE")
	if not GameData.has_vehicle(spec_id):
		return Msg.fail("ERR_UNKNOWN_VEHICLE")
	var spec: Dictionary = GameData.get_vehicle_spec(spec_id)
	if spec["mode"] != route["mode"]:
		return Msg.fail("ERR_VEHICLE_MODE")
	if int(spec["era"]) > int(eng.state["era"]):
		return Msg.fail("ERR_ERA_LOCKED", [int(spec["era"])])
	if not GameData.at_home(spec, Lands.world(eng)):
		return Msg.fail("ERR_WRONG_WORLD")
	if Trials.banned(eng, comp["id"], spec["mode"]):
		return Msg.fail("ERR_BANNED")
	if not Trade.can_route_dock(eng, route, spec):
		return Msg.fail("ERR_PORT_LEVEL", [Trade.ship_port_level(spec)])
	var set_up: Dictionary = GameData.consist(spec, cars)
	if int(comp["cash"]) < int(set_up["cost"]):
		return Msg.fail("ERR_NEED_CASH", [Msg.money(int(set_up["cost"]))])
	var num: int = int(comp.get("vehicles_bought", 0)) + 1
	comp["vehicles_bought"] = num
	var v: Dictionary = {
		"id": "veh_%d" % eng._next_id(), "spec_id": spec_id, "num": num, "owner_id": comp["id"],
		"mode": spec["mode"], "route_id": route_id, "x": 0.0, "y": 0.0,
		"path_index": 0, "next": -1, "direction": 1, "state": "loading", "timer": 10,
		"v": 0.0, "loads": [], "capacity": int(set_up["cap"]), "speed": float(set_up["speed"]),
		"cars": int(set_up["cars"]), "len": int(set_up["room"]), "price": int(set_up["cost"]), "accel": float(set_up["accel"]),
		"run_cost": int(set_up["run"]), "born": int(eng.state["tick"]), "waited": 0,
		"body": [], "ahead": [], "run": [], "run_key": "", "plats": {}, "total_profit": 0
	}
	place_at_stop(v, route, 0)
	if route["status"] != "ok":
		v["state"] = "stranded"
	eng.state["vehicles"].append(v)
	comp["cash"] -= int(set_up["cost"])
	comp["monthly_exp"] += int(set_up["cost"])
	return Msg.ok("MSG_VEHICLE_BOUGHT", ["@" + String(spec["name"])], {"vehicle_id": v["id"]})


static func cmd_sell_vehicle(eng: TycoonEngine, comp: Dictionary, vehicle_id: String) -> Dictionary:
	for i: int in range((eng.state["vehicles"] as Array).size()):
		var v: Dictionary = eng.state["vehicles"][i]
		if v["id"] == vehicle_id and v["owner_id"] == comp["id"]:
			var refund: int = resale_value(eng, v)
			Traffic.release(eng, v)
			comp["cash"] += refund
			eng.state["vehicles"].remove_at(i)
			if comp["is_human"]:
				eng.sfx_requested.emit("cash")
			return Msg.ok("MSG_VEHICLE_SOLD", [Msg.money(refund)], {"refund": refund})
	return Msg.fail("ERR_VEHICLE_GONE")


static func price_of(v: Dictionary) -> int:
	return int(v.get("price", GameData.get_vehicle_spec(v["spec_id"])["cost"]))


# 나이를 반영한 현재 가치
static func vehicle_value(eng: TycoonEngine, v: Dictionary) -> int:
	var years: float = float(int(eng.state["tick"]) - int(v["born"])) / float(TycoonEngine.TICKS_PER_DAY * TycoonEngine.DAYS_PER_MONTH * 12)
	var keep: float = maxf(Balance.VEHICLE_MIN_VALUE, 1.0 - Balance.VEHICLE_AGING * years)
	return int(float(price_of(v)) * keep)


static func resale_value(eng: TycoonEngine, v: Dictionary) -> int:
	return int(float(vehicle_value(eng, v)) * Balance.RESALE_RATE)


static func place_at_stop(v: Dictionary, route: Dictionary, stop_index: int) -> void:
	var p: Vector2 = route["path"][stop_index]
	v["x"] = p.x
	v["y"] = p.y
	v["path_index"] = stop_index
	v["next"] = -1
	v["v"] = 0.0
	v["state"] = "loading"
	v["timer"] = Balance.LOAD_TICKS
	v["dwell_total"] = Balance.LOAD_TICKS
	v["dwell_unload"] = 0
	v["dwell_load"] = 0
	v["turn_ticks"] = 0
	v["depart_slow"] = 0
	v["waited"] = 0
	if stop_index == 0:
		v["direction"] = 1
	elif stop_index == (route["path"] as Array).size() - 1:
		v["direction"] = -1
	Renew.apply(v)
	var ids: Array = route["station_ids"]
	v["loads"] = (v["loads"] as Array).filter(func(b: Dictionary) -> bool: return ids.has(b["to"]))


static func load_total(v: Dictionary) -> int:
	var n: int = 0
	for b: Dictionary in v["loads"]:
		n += int(b["qty"])
	return n


# ===== 움직임 =====
static func update_vehicles(eng: TycoonEngine, dt: float) -> void:
	Trade.on_tick(eng)
	Crossings.update(eng)
	var weather: float = Balance.WEATHER_SPEED.get(eng.state["weather"], 1.0)
	var pace: Dictionary = {}
	for comp: Dictionary in eng.state["companies"]:
		pace[comp["id"]] = EventSystem.modifier(eng, comp["id"], "speed")
	var lanes: Dictionary = _road_lanes(eng)
	var ships: Array = (eng.state["vehicles"] as Array).filter(func(v: Dictionary) -> bool: return v["mode"] == "sea" and v["state"] == "moving")
	var books: Dictionary = Terminals.survey(eng)
	for v: Dictionary in eng.state["vehicles"]:
		if v["state"] == "stranded":
			continue
		var route: Dictionary = eng._find_route(v["route_id"])
		if route.is_empty():
			continue
		var docks: bool = Terminals.applies(v)
		if v["state"] == "backing":
			Unstick.move(eng, v, route, dt)
			continue
		if v["state"] == "loading":
			if Traffic.applies_to(route) and not Traffic.at_platform(eng, v, route):
				route["plat_waits"] = int(route.get("plat_waits", 0)) + 1
				continue
			if docks:
				Terminals.seat(v, route, books)
			v["timer"] = int(v["timer"]) - 1
			if int(v["timer"]) <= 0 and (not docks or Terminals.may_leave(eng, v, route, books)):
				_finish_loading(eng, v, route)
			continue
		var most: float = INF
		if docks:
			most = Terminals.limit(eng, v, route, books)
			if v["mode"] == "sea" and ships.size() > 1 and v.get("lane", "") == "":
				most = minf(most, _give_way(eng, v, route, ships))
		elif v["mode"] == "road":
			most = _headway(v, route, lanes)
		_move(eng, v, route, dt, (1.0 if v["mode"] == "hyperloop" else weather) * float(pace[v["owner_id"]]) * Trade.speed_mult(eng, v, route), most)
	Unstick.watch(eng)


const KEEP_BACK: float = 1.15     # 달리는 앞차와 두는 거리(칸, 가운데에서 가운데)


# 달리는 버스와 트럭을 어느 칸에서 어느 칸으로 가는지로 묶는다: [나아간 정도, 빠르기, 번호]
static func _road_lanes(eng: TycoonEngine) -> Dictionary:
	var out: Dictionary = {}
	for v: Dictionary in eng.state["vehicles"]:
		if v["mode"] != "road" or v["state"] != "moving" or int(v["next"]) < 0:
			continue
		var path: Array = eng._find_route(v["route_id"])["path"]
		var a: Vector2 = path[v["path_index"]]
		var b: Vector2 = path[v["next"]]
		(out.get_or_add(Vector4i(int(a.x), int(a.y), int(b.x), int(b.y)), []) as Array).append([a.distance_to(Vector2(v["x"], v["y"])), float(v["v"]), v["id"]])
	return out


const SEA_ROOM: float = 6.5      # 배끼리 살피는 거리(칸)


# 배가 향한 쪽. 부두 앞에서는 다음 칸이 아직 없을 수 있다
static func _heading(eng: TycoonEngine, v: Dictionary) -> Vector2:
	var path: Array = eng._find_route(v["route_id"])["path"]
	var i: int = int(v["path_index"])
	return ((path[clampi(i + 3 * int(v["direction"]), 0, path.size() - 1)] as Vector2) - (path[i] as Vector2)).normalized()


# 같은 쪽으로 가거나 앞을 가로지르는 배에게 길을 내준다. 마주 오는 배는 서로 오른쪽으로 비켜 지나간다
static func _give_way(eng: TycoonEngine, v: Dictionary, _route: Dictionary, ships: Array) -> float:
	var here := Vector2(v["x"], v["y"])
	var way: Vector2 = Vector2.INF
	for u: Dictionary in ships:
		if u["id"] == v["id"] or u.get("hold", false):
			continue
		var gap: Vector2 = Vector2(u["x"], u["y"]) - here
		if gap.length() > SEA_ROOM:
			continue
		if way == Vector2.INF:
			way = _heading(eng, v)
		var other: Vector2 = _heading(eng, u)
		if way.dot(other) < -0.85 or absf(gap.cross(way)) > 5.0 and way.dot(other) > 0.6:
			continue
		var i_see: bool = gap.dot(way) > 0.0
		var it_sees: bool = (-gap).dot(other) > 0.0
		if i_see and (not it_sees or String(v["id"]) > String(u["id"])) or (gap.length() < 0.5 and String(v["id"]) > String(u["id"])):
			# 바로 앞이면 거의 서서 기다린다. 아주 멈추지는 않아 서로 물려도 풀린다
			return maxf(0.12, float(v["speed"]) * (0.25 if gap.length() < SEA_ROOM * 0.6 else 0.6))
	return INF


# 앞차를 뚫고 지나가지 않게 하는 빠르기의 위끝. 아주 멈추지는 않으므로 길이 막히지 않는다
static func _headway(v: Dictionary, route: Dictionary, lanes: Dictionary) -> float:
	if int(v["next"]) < 0 or v["state"] != "moving":
		return INF
	var path: Array = route["path"]
	var i: int = int(v["path_index"])
	var dir: int = int(v["next"]) - i
	var mine: float = (path[i] as Vector2).distance_to(Vector2(v["x"], v["y"]))
	var near: float = INF
	var ahead: float = 0.0
	var base: float = 0.0
	for k: int in range(2):
		var from: int = i + dir * k
		var to: int = from + dir
		if to < 0 or to >= path.size():
			break
		var a: Vector2 = path[from]
		var b: Vector2 = path[to]
		for u: Array in lanes.get(Vector4i(int(a.x), int(a.y), int(b.x), int(b.y)), []):
			var gap: float = base + float(u[0]) - mine
			# 나란히 겹쳐 있으면 번호가 뒤인 차가 물러난다
			if u[2] == v["id"] or gap < 0.0 or (gap < 0.02 and String(u[2]) > String(v["id"])) or gap >= near:
				continue
			near = gap
			ahead = u[1]
		base += a.distance_to(b)
	if near >= KEEP_BACK + 0.35:
		return INF
	return maxf(0.25, ahead * clampf((near - KEEP_BACK) / 0.35 * 0.35 + 1.0, 0.35, 1.35))


static func _move(eng: TycoonEngine, v: Dictionary, route: Dictionary, dt: float, weather: float, most: float = INF) -> void:
	var path: Array = route["path"]
	var dir: int = v["direction"]
	var pos := Vector2(v["x"], v["y"])
	if int(v["next"]) < 0 and not _enter_next(eng, v, route, dir):
		return
	var seg: int = mini(int(v["path_index"]), int(v["next"]))
	var fast: PackedByteArray = route.get("fast", PackedByteArray())
	var cruise: float = RouteSystem.cruise(v["mode"], float(v["speed"]), seg < fast.size() and fast[seg] == 1) * weather * float(route["pace"][seg])
	var bend: PackedFloat32Array = route.get("bend", PackedFloat32Array())
	if seg < bend.size():
		cruise = minf(cruise, bend[seg])
	cruise = minf(cruise, most)
	var to_stop: float = float(absi(_next_stop(route, int(v["path_index"]), dir) - int(v["next"]))) + pos.distance_to(path[v["next"]])
	if v["mode"] == "road":
		to_stop = minf(to_stop, Crossings.room(eng, v, route, dir) + pos.distance_to(path[v["next"]]))
	elif Traffic.applies_to(route):
		to_stop = minf(to_stop, Traffic.signal_room(eng, v, route, dir) + pos.distance_to(path[v["next"]]))
	var depart_accel: float = 1.0
	var depart_left: int = int(v.get("depart_slow", 0))
	if depart_left > 0:
		# 종점 회차 직후에는 기관등 전환 뒤 천천히 속도를 올리며 떠난다
		var ramp: float = 1.0 - float(depart_left) / float(TRAIN_DEPART_TICKS)
		cruise = minf(cruise, float(v["speed"]) * lerpf(TRAIN_DEPART_SPEED, 1.0, ramp))
		depart_accel = lerpf(TRAIN_DEPART_ACCEL, 1.0, ramp)
		v["depart_slow"] = depart_left - 1
	var braking: float = sqrt(2.0 * Balance.BRAKE * to_stop) + Balance.CREEP
	var speed: float = float(v["v"])
	if DriveSystem.is_driven(eng, v):
		speed = DriveSystem.next_speed(eng, v, cruise, braking, dt)
	else:
		var target: float = minf(cruise, braking)
		speed = minf(target, speed + Balance.ACCEL * float(v.get("accel", 1.0)) * depart_accel * dt) if speed < target else maxf(target, speed - Balance.BRAKE * dt * 2.0)
	v["v"] = speed

	var step: float = speed * dt
	while step > 0.0:
		var goal: Vector2 = path[v["next"]]
		var dist: float = pos.distance_to(goal)
		if dist > step:
			pos = pos.move_toward(goal, step)
			break
		pos = goal
		step -= dist
		v["path_index"] = v["next"]
		v["next"] = -1
		if (route["stops"] as Array).has(v["path_index"]):
			v["x"] = pos.x
			v["y"] = pos.y
			_arrive(eng, v, route)
			return
		if not _enter_next(eng, v, route, dir):
			break
	v["x"] = pos.x
	v["y"] = pos.y


# 다음 칸에 들어갈 자리를 잡는다. 막혀 있으면 멈춰서 기다린다.
static func _enter_next(eng: TycoonEngine, v: Dictionary, route: Dictionary, dir: int) -> bool:
	var j: int = int(v["path_index"]) + dir
	# 오래 막힌 열차는 간격을 두고 길을 묻되, 역 출발 대기(KNOT_AFTER 초과) 열차는 더 자주 확인해 차례를 놓치지 않게 한다
	var w: int = int(v["waited"])
	var ask: bool = w < 20 or (w % 2 == 0 if w > Traffic.KNOT_AFTER else w % 4 == 0)
	if Traffic.applies_to(route) and not (ask and Traffic.request(eng, v, route, j, dir)):
		v["state"] = "waiting"
		v["v"] = 0.0
		v["waited"] = int(v["waited"]) + 1
		route["waits"] = int(route["waits"]) + 1
		Traffic.yield_platform(eng, v, route)
		return false
	if v["mode"] == "road" and Crossings.shut_for(eng, v, route, j):
		v["v"] = 0.0
		return false
	v["state"] = "moving"
	v["waited"] = 0
	v["next"] = j
	return true


static func _next_stop(route: Dictionary, from_index: int, dir: int) -> int:
	var best: int = (route["path"] as Array).size() - 1 if dir > 0 else 0
	for s: int in route["stops"]:
		if dir > 0 and s > from_index and s < best:
			best = s
		elif dir < 0 and s < from_index and s > best:
			best = s
	return best


# ===== 정차 =====
static func _arrive(eng: TycoonEngine, v: Dictionary, route: Dictionary) -> void:
	if Traffic.applies_to(route):
		Traffic.release_track(eng, v)
	var stop_no: int = (route["stops"] as Array).find(v["path_index"])
	var st: Dictionary = eng._find_station(route["station_ids"][stop_no])
	v["state"] = "loading"
	v["v"] = 0.0
	v["waited"] = 0
	v["depart_slow"] = 0
	var old_dir: int = int(v["direction"])
	var last: int = (route["path"] as Array).size() - 1
	if int(v["path_index"]) == 0:
		v["direction"] = 1
	elif int(v["path_index"]) == last:
		v["direction"] = -1
	var is_turn: bool = (v["mode"] == "rail" or v["mode"] == "hyperloop") and old_dir != int(v["direction"])
	var unloaded: int = 0 if st.is_empty() else _unload(eng, v, route, st)
	Renew.apply(v)
	var loaded: int = 0 if st.is_empty() else _load(eng, v, route, st, stop_no)      # 내린 다음 바로 싣기 시작한다. 떠날 때 그동안 더 온 짐을 채운다
	if Terminals.applies(v):
		Terminals.dock(eng, v, st)
	var wait_ticks: int
	if LinePlanner.is_big(eng):
		wait_ticks = maxi(1, roundi(float(dwell_ticks(v, unloaded + loaded, _overhang(v, st), Perks.mult(eng, v["owner_id"], "load"), is_turn)) * Trade.dwell_mult(eng, v, st)))
	else:
		# 60칸 이하 옛 단위 시험용 소형 지도는 기존 정차 규칙 유지(_G.md)
		is_turn = false
		wait_ticks = int(float(Balance.LOAD_TICKS + unloaded / Balance.LOAD_PER_TICK) * _overhang(v, st) * Perks.mult(eng, v["owner_id"], "load"))
	v["timer"] = wait_ticks
	v["dwell_total"] = wait_ticks
	v["dwell_unload"] = unloaded
	v["dwell_load"] = loaded
	v["turn_ticks"] = TRAIN_TURN_TICKS if is_turn else 0
	v["stop_seq"] = int(v.get("stop_seq", 0)) + 1
	if not st.is_empty():
		st["last_visit"] = int(eng.state["tick"])
		st["last_speed"] = float(v["speed"])


# 열차가 승강장보다 길면 나눠서 여러 번 대야 하므로 그만큼 오래 선다. 한 칸짜리 옛 역은 따지지 않는다.
static func _overhang(v: Dictionary, st: Dictionary) -> float:
	var n: int = BuildSystem.cells_of(st).size() if not st.is_empty() else 1
	return 1.0 if n <= 1 else maxf(1.0, float(GameData.consist(GameData.get_vehicle_spec(v["spec_id"]), int(v["cars"]))["tiles"]) / float(n))


static func _unload(eng: TycoonEngine, v: Dictionary, route: Dictionary, st: Dictionary) -> int:
	var comp: Dictionary = eng.get_company(v["owner_id"])
	var rest: Array = []
	var moved: int = 0
	var earned: int = 0
	var bonus_tag: String = ""
	for b: Dictionary in v["loads"]:
		if b["to"] != st["id"]:
			rest.append(b)
			continue
		moved += int(b["qty"])
		if not Hub.takes(eng, st, b["cargo"]) and Hub.passes_on(eng, st, b["cargo"], route["id"]):
			# 갈아 싣기: 이 구간의 운임만 받고 짐은 터미널에 내려 둔다
			var pile: Dictionary = st.get_or_add("xfer", {})
			pile[b["cargo"]] = minf(Balance.WAITING_CAP * 2.0, float(pile.get(b["cargo"], 0.0)) + float(b["qty"]))
		var pay: Dictionary = _settle_fare(eng, comp, b, st, v)
		earned += int(pay["amount"])
		if pay["tag"] != "":
			bonus_tag = pay["tag"]
	v["loads"] = rest
	if moved == 0:
		return 0
	earned += DriveSystem.arrival_bonus(eng, v, earned)
	comp["cash"] += earned
	comp["monthly_rev"] += earned
	comp["lifetime_delivered"] += moved
	var by_mode: Dictionary = comp.get_or_add("by_mode", {})
	by_mode[route["mode"]] = int(by_mode.get(route["mode"], 0)) + moved
	route["total_profit"] += earned
	route["rev"] += earned
	v["total_profit"] += earned
	if comp["is_human"]:
		eng.revenue_popup.emit(Vector2(st["x"], st["y"]), "+%s%s" % [Msg.money(earned), bonus_tag], Color("#fbbf24") if bonus_tag != "" else Color("#34d399"))
		eng.sfx_requested.emit("cash")
	return moved


# 화물 한 묶음의 운임을 계산하고, 받는 공장과 도시에 결과를 반영한다.
static func _settle_fare(eng: TycoonEngine, comp: Dictionary, b: Dictionary, st: Dictionary, v: Dictionary = {}) -> Dictionary:
	var cargo_id: String = b["cargo"]
	var cdef: Dictionary = GameData.CARGOS[cargo_id]
	var qty: int = b["qty"]
	var days: float = float(int(eng.state["tick"]) - int(b["tick"])) / float(TycoonEngine.TICKS_PER_DAY)
	var amount: float = Fare.quote(cargo_id, qty, float(b["dist"]), days) * dwell_fare_mult(v, eng)
	amount = Trade.adjust_delivery_fare(eng, comp, b, st, v, amount)
	amount *= float(eng.state["market_mult"].get(cargo_id, 1.0)) * float(Balance.ECONOMY_MULT.get(eng.state["economy_phase"], 1.0))
	if int(eng.state["era"]) >= 4:
		amount *= 1.0 - float(cdef["carbon"]) * 0.9 * (Ext.MODULES["mfg"].carbon_mult(eng) if comp["is_human"] else 1.0)

	var is_freight: bool = cargo_id != "passengers" and cargo_id != "mail"
	amount *= EventSystem.modifier(eng, comp["id"], "fare_freight" if is_freight else "fare_pax")
	amount *= PressureSystem.glut_mult(eng, st, cargo_id)
	if is_freight:
		comp["freight_delivered"] += qty

	var synergy: float = 0.0
	for ind: Dictionary in eng.state["industries"]:
		if ind["accepts"].has(cargo_id) and Hub.reaches(eng, st, Vector2(ind["x"], ind["y"])):
			ind["input_buffer"][cargo_id] = minf(300.0, float(ind["input_buffer"].get(cargo_id, 0.0)) + float(qty))
			ind["fed_by"] = comp["id"]
			if comp["is_human"]:
				Ext.MODULES["mfg"].on_delivery(eng, b["from_ind"], ind)
			synergy = maxf(synergy, float(ind["owner_shares"].get(comp["id"], 0)) / 100.0)
	if b["from_ind"] != "":
		var src: Dictionary = eng._find_industry(b["from_ind"])
		if not src.is_empty():
			synergy = maxf(synergy, float(src["owner_shares"].get(comp["id"], 0)) / 100.0)
			if comp["is_human"]:
				amount *= Ext.MODULES["mfg"].fare_mult(eng, src)
	if comp["is_human"]:
		amount += float(Ext.MODULES["trade"].on_delivery(eng, st, cargo_id, qty))
	amount *= 1.0 + Balance.VERTICAL_BONUS * synergy
	SupplySystem.credit_town(eng, st, cargo_id, qty)
	PressureSystem.record_delivery(eng, comp, st, cargo_id, qty)
	var by_cargo: Dictionary = comp.get_or_add("by_cargo", {})
	by_cargo[cargo_id] = int(by_cargo.get(cargo_id, 0)) + qty

	var tag: String = ""
	for sub: Dictionary in eng.state["subsidies"]:
		if sub["cargo"] == cargo_id and (sub["awarded_to"] == "" or sub["awarded_to"] == comp["id"]):
			sub["awarded_to"] = comp["id"]
			amount *= Balance.SUBSIDY_MULT
			tag = " ★"
			break
	return {"amount": int(amount), "tag": tag}


# 화물을 싣고 출발한다. 노선이 '가득 찰 때까지 대기'면 잠시 더 기다린다.
static func _finish_loading(eng: TycoonEngine, v: Dictionary, route: Dictionary) -> void:
	var stop_no: int = (route["stops"] as Array).find(v["path_index"])
	if stop_no < 0:
		v["state"] = "moving"
		return
	var st: Dictionary = eng._find_station(route["station_ids"][stop_no])
	if not st.is_empty():
		_load(eng, v, route, st, stop_no)
		for b: Dictionary in v["loads"]:
			if b["from"] == st["id"]:
				b["tick"] = int(eng.state["tick"])      # 걸린 날은 떠날 때부터 센다
		if route["wait_full"] and not (st["supplies"] as Array).is_empty() \
				and load_total(v) < int(float(v["capacity"]) * Balance.WAIT_FULL_RATIO) \
				and int(v["waited"]) < Balance.WAIT_FULL_LIMIT:
			v["waited"] = int(v["waited"]) + 5
			v["timer"] = 5
			return
	if int(v.get("turn_ticks", 0)) > 0:
		v["depart_slow"] = TRAIN_DEPART_TICKS
		v["turn_ticks"] = 0
	v["waited"] = 0
	v["state"] = "moving"


static func _load(eng: TycoonEngine, v: Dictionary, route: Dictionary, st: Dictionary, stop_no: int) -> int:
	var room: int = int(v["capacity"]) - load_total(v)
	if room <= 0:
		return 0
	var start_room: int = room
	var ids: Array = route["station_ids"]
	var ahead: Array = []
	var k: int = stop_no + int(v["direction"])
	while k >= 0 and k < ids.size():
		var other: Dictionary = eng._find_station(ids[k])
		if not other.is_empty() and other["id"] != st["id"]:
			ahead.append(other)
		k += int(v["direction"])
	# 값나가는 화물부터 싣는다
	var offers: Array = []
	var spec: Dictionary = GameData.get_vehicle_spec(v["spec_id"])
	for cargo_id: String in Hub.waiting(eng, st):
		if not GameData.can_carry(spec, cargo_id):
			continue
		var takers: Array = ahead.filter(func(o: Dictionary) -> bool: return Hub.takes(eng, o, cargo_id))
		var onward: bool = not takers.is_empty()
		if not onward:
			takers = ahead.filter(func(o: Dictionary) -> bool: return Hub.passes_on(eng, o, cargo_id, route["id"]))
		if not takers.is_empty() and Hub.stock(eng, st, cargo_id, onward) >= 1:
			offers.append({"cargo": cargo_id, "takers": takers, "onward": onward, "price": int(GameData.CARGOS[cargo_id]["price"])})
	offers.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return a["price"] > b["price"] if a["price"] != b["price"] else String(a["cargo"]) < String(b["cargo"]))
	for offer: Dictionary in offers:
		if room <= 0:
			return start_room - room
		var cargo_id: String = offer["cargo"]
		var take: int = mini(room, Hub.stock(eng, st, cargo_id, offer["onward"]))
		# 승객·우편은 앞으로 설 역에 고루 내리고, 화물은 가장 멀리 있는 받는 역으로 간다
		var dests: Array = offer["takers"]
		if cargo_id != "passengers" and cargo_id != "mail":
			dests = [_farthest(st, dests)]
		var left: int = take
		for i: int in range(dests.size()):
			var part: int = left if i == dests.size() - 1 else take / dests.size()
			if part <= 0:
				continue
			left -= part
			var fresh: Dictionary = _make_load(eng, st, dests[i], cargo_id, part)
			var same: Array = (v["loads"] as Array).filter(func(b: Dictionary) -> bool: return b["cargo"] == cargo_id and b["from"] == fresh["from"] and b["to"] == fresh["to"])
			if same.is_empty():
				v["loads"].append(fresh)
			else:
				same[0]["qty"] = int(same[0]["qty"]) + part
		Hub.draw(eng, st, cargo_id, take, offer["onward"])
		st["taken"] = float(st.get("taken", 0.0)) + float(take)
		room -= take
	room -= Trade.load_extra(eng, v, route, st, stop_no, room)
	return start_room - room


static func _farthest(st: Dictionary, options: Array) -> Dictionary:
	var here := Vector2(st["x"], st["y"])
	var best: Dictionary = options[0]
	for o: Dictionary in options:
		if Vector2(o["x"], o["y"]).distance_to(here) > Vector2(best["x"], best["y"]).distance_to(here):
			best = o
	return best


static func _make_load(eng: TycoonEngine, from: Dictionary, to: Dictionary, cargo_id: String, qty: int) -> Dictionary:
	var here := Vector2(from["x"], from["y"])
	var origin: String = ""
	for ind: Dictionary in eng.state["industries"]:
		if ind["produces"].has(cargo_id) and Hub.reaches(eng, from, Vector2(ind["x"], ind["y"])):
			origin = ind["id"]
			break
	SupplySystem.credit_town(eng, from, cargo_id, qty)
	return {
		"cargo": cargo_id, "qty": qty, "from": from["id"], "to": to["id"], "from_ind": origin,
		"tick": int(eng.state["tick"]), "dist": here.distance_to(Vector2(to["x"], to["y"]))
	}
