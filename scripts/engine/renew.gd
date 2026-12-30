class_name Renew
extends RefCounted

# 노선의 차량을 한꺼번에 새 차로 바꾼다. 헌 차 값을 쳐 주고 차액만 받는다.
# 역에 선 차와 새 차가 더 길지 않은 차는 그 자리에서, 나머지는 다음 역에 닿는 순간 바뀐다(길에서 길어지면 뒤 선로를 막는다).


# n: 바꿀 대수, cost: 차액(음수면 돌려받는다)
static func quote(eng: TycoonEngine, route_id: String, spec_id: String, cars: int) -> Dictionary:
	var want: Dictionary = GameData.consist(GameData.get_vehicle_spec(spec_id), cars)
	var n: int = 0
	var cost: int = 0
	for v: Dictionary in _others(eng, route_id, spec_id, int(want["cars"])):
		n += 1
		cost += int(want["cost"]) - OpsSystem.resale_value(eng, v)
	return {"n": n, "cost": cost}


# 이 차종·편성이 아닌 차량. 이미 바꾸기로 한 차는 뺀다
static func _others(eng: TycoonEngine, route_id: String, spec_id: String, cars: int) -> Array:
	return (eng.state["vehicles"] as Array).filter(func(v: Dictionary) -> bool:
		var to: Array = v.get("swap", [v["spec_id"], int(v["cars"])])
		return v["route_id"] == route_id and (to[0] != spec_id or int(to[1]) != cars))


# 노선에 차종이나 칸 수가 섞여 있는가
static func mixed(fleet: Array) -> bool:
	var seen: Dictionary = {}
	for v: Dictionary in fleet:
		var to: Array = v.get("swap", [v["spec_id"], v["cars"]])
		seen["%s %d" % [to[0], int(to[1])]] = true
	return seen.size() > 1


static func cmd_line(eng: TycoonEngine, comp: Dictionary, route_id: String, spec_id: String, cars: int) -> Dictionary:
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
	var want: Dictionary = GameData.consist(spec, cars)
	var fleet: Array = _others(eng, route_id, spec_id, int(want["cars"]))
	if fleet.is_empty():
		return Msg.fail("ERR_ALL_SAME")
	for v: Dictionary in fleet:
		for b: Dictionary in v["loads"]:
			if not GameData.can_carry(spec, b["cargo"]):
				return Msg.fail("ERR_CANT_HAUL", ["@" + String(GameData.CARGOS[b["cargo"]]["name"])])
	var cost: int = quote(eng, route_id, spec_id, cars)["cost"]
	if int(comp["cash"]) < cost:
		return Msg.fail("ERR_NEED_CASH", [Msg.money(cost)])
	comp["cash"] -= cost
	comp["monthly_exp"] += maxi(cost, 0)
	for v: Dictionary in fleet:
		# 값은 지금 치렀으므로 나이와 값도 지금부터 새 차다
		v["price"] = int(want["cost"])
		v["born"] = int(eng.state["tick"])
		v["swap"] = [spec_id, int(want["cars"])]
		if v["state"] == "loading" or int(want["room"]) <= int(v["len"]):
			apply(v)
	return Msg.ok("MSG_LINE_RENEWED", [fleet.size(), "@" + String(spec["name"])], {"cost": cost})


static func apply(v: Dictionary) -> void:
	if not v.has("swap"):
		return
	var to: Array = v["swap"]
	v.erase("swap")
	var want: Dictionary = GameData.consist(GameData.get_vehicle_spec(to[0]), int(to[1]))
	v["spec_id"] = to[0]
	v["cars"] = int(want["cars"])
	v["len"] = int(want["room"])
	v["capacity"] = int(want["cap"])
	v["speed"] = float(want["speed"])
	v["accel"] = float(want["accel"])
	v["run_cost"] = int(want["run"])
