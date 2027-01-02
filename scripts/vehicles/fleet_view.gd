class_name FleetView
extends Node3D

# 모든 차량. 모형마다 거리별 세 묶음(MultiMesh)으로 그려 수백 량이 달려도 그리기 호출이 늘지 않는다.
# 차 한 량은 앞뒤 대차 두 점을 곡선 위에 놓고 그 사이에 걸친다. 그래서 굽은 길에서 차체가 레일을 가로지르지 않는다.

const LOD_AT: Array = [34.0, 110.0]
const FAR_SKIP: float = 420.0
const MAX_HEADLIGHTS: int = 6
const STRIDE: int = 20                 # 변환 12 + 색 4 + 개체 값 4

# 화물 → 화차
const WAGON_OF: Dictionary = {
	"coal": "wagon_coal", "iron": "wagon_ore", "timber": "wagon_timber", "steel": "wagon_steel", "grain": "wagon_grain", "stone": "wagon_stone", "lithium": "wagon_ore",
	"crude_oil": "wagon_tank", "fuel": "wagon_tank", "hydrogen": "wagon_tank", "containers": "wagon_container", "evs": "wagon_cars", "machinery": "wagon_machine",
	"livestock": "wagon_stock", "mail": "mail_van"
}
# 화물 → 트럭 적재함. 여기 없는 짐은 낮은 널판을 두른 짐칸에 싣는다
const BODY_OF: Dictionary = {
	"coal": "coal", "iron": "ore", "lithium": "stone", "stone": "stone", "regolith": "stone", "ice": "stone", "grain": "stone",
	"crude_oil": "tank", "fuel": "tank", "hydrogen": "tank", "oxygen": "tank", "helium3": "tank",
	"timber": "logs", "steel": "steel", "livestock": "stock", "containers": "container", "evs": "cars"
}
# 트럭 → [운전석 시대, 빈 차일 때 적재함, 길이]
const TRUCKS: Dictionary = {
	"road_truck_1": ["50", "low", 8.0], "road_dump_1": ["50", "coal", 8.0], "road_semi_2": ["75", "low", 10.4], "road_tank_2": ["75", "tank", 10.4],
	"road_cold_3": ["00", "low", 10.5], "road_dump_3": ["00", "stone", 10.5], "road_ev_4": ["00", "container", 10.5]
}
# 차량 → [모형, 길이(m)] 목록. 화물열차의 뒤쪽은 _consist에서 화물에 맞춰 붙인다
const LOOKS: Dictionary = {
	"bus_city_1": [["bus_1950", 9.5]], "bus_city_2": [["bus_1975", 11.0]], "bus_ev_4": [["bus_2020", 18.0]],
	"sea_ferry_1": [["ferry_1950", 70.0]], "sea_bulk_1": [["ship_1950_cargo", 95.0]], "sea_container_2": [["ship_1975_container", 200.0]], "sea_h2_5": [["ship_2035_h2", 180.0]],
	"air_prop_1": [["plane_1950_prop", 35.0]], "air_jet_2": [["plane_1975_narrow", 38.0]], "air_cargo_3": [["plane_2000_cargo", 64.0]], "air_drone_5": [["plane_2035_vtol", 18.0]],
	"space_rover_5": [["rover_hauler", 11.0]], "space_hopper_5": [["space_hopper", 9.0]]
}

var engine: TycoonEngine
var world: WorldBuilder3D
var hidden_vehicle: String = ""

var _shape: int = -1
var _lanes: Dictionary = {}           # 노선 id → LanePath(도로·바다·하늘)
var _seen: Dictionary = {}            # 차량 id → 화면용 기록
var _builds: int = 0
var _prime: int = 0                   # 재질을 미리 만드는 남은 화면 수
var _sets: Dictionary = {}            # "모형/단계" → {node, buf, n}
var _queue: Dictionary = {}           # 이번 프레임에 정류장마다 서 있는 차 수
var _infra: int = -1
var _t: float = 0.0
var _lamps: Array = []
var _smoke: SmokeField
var _center := Vector3.ZERO
var _beacon_sets: Dictionary = {}     # "head"|"tail" → {node, buf, n}


func bind(eng: TycoonEngine, wb: WorldBuilder3D) -> void:
	engine = eng
	world = wb
	engine.world_rebuilt.connect(func() -> void: _lanes.clear(); _seen.clear())
	for _i: int in range(MAX_HEADLIGHTS):
		var l := SpotLight3D.new()
		l.spot_range = 26.0
		l.spot_angle = 24.0
		l.spot_attenuation = 1.1
		l.light_color = Color("#ffe6bd")
		l.visible = false
		add_child(l)
		_lamps.append(l)
	_smoke = SmokeField.new()
	add_child(_smoke)
	world.fleet_smoke = _smoke


# ===== 길 =====
func lane(route: Dictionary) -> LanePath:
	if route["mode"] == "rail":
		return world.tracks.lane_of(route)
	if not _lanes.has(route["id"]):
		match String(route["mode"]):
			"air": _lanes[route["id"]] = _flight(route)
			"sea": _lanes[route["id"]] = LanePath.build(route["path"], _flat(route["path"], 0.10), world.grid_flat, 2.0)
			"road": _lanes[route["id"]] = LanePath.build(route["path"], world.road_heights(route["path"]), world.grid_flat, 0.46)
			_: _lanes[route["id"]] = LanePath.build(route["path"], world.track_heights(route["path"]), world.grid_flat, 2.6)
	return _lanes[route["id"]]


static func _flat(path: Array, y: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(path.size())
	out.fill(y)
	return out


# 하늘길: 활주로를 달려 떠오르고, 순항하다가, 활주로 방향으로 내려앉는다.
func _flight(route: Dictionary) -> LanePath:
	var ids: Array = route["station_ids"]
	var lp := LanePath.new()
	var n: int = (route["path"] as Array).size()
	var a: Vector3 = _runway(ids[0], true, ids[-1])
	var b: Vector3 = _runway(ids[-1], false, ids[0])
	var da: Vector3 = _runway_dir(ids[0], ids[-1])
	var db: Vector3 = -_runway_dir(ids[-1], ids[0])
	var dist: float = a.distance_to(b)
	var roll: float = 9.0
	var p1: Vector3 = a + da * roll
	var p2: Vector3 = b - db * roll
	var pull: float = clampf(dist * 0.4, 12.0, 90.0)
	var top: float = clampf(dist * 0.16, 10.0, 42.0)
	var raw: Array = []
	for i: int in range(161):
		var u: float = float(i) / 160.0
		var p: Vector3
		if u < 0.05:
			p = a.lerp(p1, u / 0.05)
		elif u > 0.95:
			p = p2.lerp(b, (u - 0.95) / 0.05)
		else:
			var k: float = (u - 0.05) / 0.9
			p = p1.bezier_interpolate(p1 + da * pull, p2 - db * pull, p2, k)
			p.y = lerpf(p1.y, p2.y, k) + top * _climb(k / 0.40) * _climb((1.0 - k) / 0.46)
		raw.append(p)
	var acc: Array = [0.0]
	for i: int in range(1, raw.size()):
		acc.append(float(acc[-1]) + (raw[i] as Vector3).distance_to(raw[i - 1]))
	lp.length = acc[-1]
	var j: int = 0
	for k: int in range(ceili(lp.length / LanePath.STEP) + 1):
		var s: float = minf(lp.length, float(k) * LanePath.STEP)
		while j < raw.size() - 2 and float(acc[j + 1]) < s:
			j += 1
		lp.pos.append((raw[j] as Vector3).lerp(raw[j + 1], (s - float(acc[j])) / maxf(0.0001, float(acc[j + 1]) - float(acc[j]))))
	for i: int in range(n):
		lp.index_s.append(lp.length * float(i) / float(maxi(1, n - 1)))
	return lp


# 바퀴가 뜨자마자 오르기 시작해서 위에서 천천히 눕는다. 활주로 끝의 나무를 스치지 않게
static func _climb(x: float) -> float:
	x = clampf(x, 0.0, 1.0)
	return lerpf(x * x * (3.0 - 2.0 * x), 1.0 - (1.0 - x) * (1.0 - x), 0.55)


func _runway_dir(sid: String, other: String) -> Vector3:
	var st: Dictionary = engine._find_station(sid)
	var to: Dictionary = engine._find_station(other)
	if st.is_empty() or to.is_empty():
		return Vector3.RIGHT
	var d := Vector2(float(to["x"]) - float(st["x"]), float(to["y"]) - float(st["y"]))
	if String(st.get("axis", "h")) == "v":
		return Vector3(0, 0, signf(d.y) if d.y != 0.0 else 1.0)
	return Vector3(signf(d.x) if d.x != 0.0 else 1.0, 0, 0)


func _runway(sid: String, _start: bool, other: String) -> Vector3:
	var st: Dictionary = engine._find_station(sid)
	if st.is_empty():
		return Vector3.ZERO
	var c: Vector3 = world.tile_center(st["x"], st["y"])
	var d: Vector3 = _runway_dir(sid, other)
	var side: Vector3 = Vector3(-d.z, 0, d.x)
	var p: Vector3 = c - d * 6.0 + side * 0.0
	p.y = world.station_y(st) + 0.08
	return p


# ===== 편성 =====
func _consist(v: Dictionary) -> Array:
	var spec: Dictionary = GameData.get_vehicle_spec(v["spec_id"])
	if LOOKS.has(v["spec_id"]):
		return LOOKS[v["spec_id"]]
	if TRUCKS.has(v["spec_id"]):
		# 트럭은 이 노선에서 마지막으로 실은 짐에 맞는 적재함을 단다
		var body: String = _seen.get(v["id"], {}).get("body", TRUCKS[v["spec_id"]][1])
		for b: Dictionary in v["loads"]:
			body = BODY_OF.get(b["cargo"], "low")
		if _seen.has(v["id"]):
			_seen[v["id"]]["body"] = body
		return [["truck_%s_%s" % [TRUCKS[v["spec_id"]][0], body], TRUCKS[v["spec_id"]][2]]]
	var n: int = int(v.get("cars", spec["cars"]))
	var out: Array = []
	match String(spec.get("look", "")):
		"steam", "diesel", "electric": out = _loco(v, spec, n)
		"space": out = [["space_loco", 18.4]]
		"hsr":
			out = [["hsr_head", 25.0]]
			for _i: int in range(maxi(0, n - 1)):
				out.append(["hsr_car", 24.5])
			out.append(["hsr_head", 25.0, true])
			return out
		_:
			for _i: int in range(n):
				out.append(["hsr_car", 24.5])
			return out
	# 싣고 있는 화물의 비율대로 화차를 나눈다. 비어 있으면 마지막에 날랐던 구성을 지킨다
	var want: Dictionary = {}
	var total: int = 0
	for b: Dictionary in v["loads"]:
		var kind: String = _kind_of(b["cargo"], spec)
		want[kind] = int(want.get(kind, 0)) + int(b["qty"])
		total += int(b["qty"])
	if want.is_empty():
		want = _seen.get(v["id"], {}).get("want", {})
		if want.is_empty():
			want = {_kind_of(_likely(v), spec): 1}
		for k: String in want:
			total += int(want[k])
	var kinds: Array = want.keys()
	kinds.sort_custom(func(x: String, y: String) -> bool: return int(want[x]) > int(want[y]) if int(want[x]) != int(want[y]) else x < y)
	var left: int = n
	for i: int in range(kinds.size()):
		var part: int = left if i == kinds.size() - 1 else clampi(roundi(float(n) * float(want[kinds[i]]) / float(maxi(1, total))), 1 if left > 0 else 0, left)
		left -= part
		for k: int in range(part):
			var id: String = _coach(kinds[i], k, part, hash(v["id"]))
			out.append([id, 20.4 if id.begins_with("coach_") or id == "mail_van" else (16.5 if id.begins_with("space_") else 13.6)])
	if String(out[-1][0]) == "coach_2000_b":
		out[-1].append(true)      # 운전실이 바깥을 보게 돌려 단다
	# 2000년부터는 손님만 태우는 짧은 전기 열차 가운데 절반이 앞뒤에 운전실이 달린 전동차다
	if spec.get("look", "") == "electric" and int(engine.state["era"]) >= 3 and n >= 2 and n <= 6 and want.keys() == ["coach_1975"] and hash(v["id"]) % 2 == 0 and ModelLib.names().has("emu_head_a"):
		out = [["emu_head_a", 20.0]]
		for _k: int in range(n - 1):
			out.append(["emu_car_a", 20.0])
		out.append(["emu_head_a", 20.0, true])
	# 1950년 화물열차는 맨 뒤에 차장차를 단다
	if int(spec["era"]) == 1 and int(engine.state["era"]) == 1 and n >= 3 and not String(out[-1][0]).begins_with("coach_") and ModelLib.names().has("caboose_a"):
		out.append(["caboose_a", 9.0])
	_fit(out, float(GameData.consist(spec, n)["tiles"]) * 16.0 + 3.0)
	if _seen.has(v["id"]):
		_seen[v["id"]]["want"] = want
	return out


func _kind_of(cargo: String, spec: Dictionary) -> String:
	if spec.get("look", "") == "space":
		return _space_wagon(cargo)
	if cargo == "passengers":
		return "coach_1950" if int(engine.state["era"]) < 2 else "coach_1975"
	return String(WAGON_OF.get(cargo, "wagon_low"))


# 아직 아무것도 싣지 않은 열차가 이 노선에서 실을 짐. 역에서 기다리는 짐 가운데 가장 많은 것
func _likely(v: Dictionary) -> String:
	var route: Dictionary = engine._find_route(v["route_id"])
	var best: String = "passengers"
	var most: float = 0.0
	for sid: String in route.get("station_ids", []):
		var st: Dictionary = engine._find_station(sid)
		for c: String in st.get("waiting", {}):
			if float(st["waiting"][c]) > most:
				most = float(st["waiting"][c])
				best = c
	return best


# 객차 모형은 규칙이 셈하는 차 한 량보다 길다. 그대로 이으면 열차 꼬리가 승강장을 벗어나 옆 선로를 막으므로 객차 길이를 줄여 맞춘다
static func _fit(cars: Array, room: float) -> void:
	var long: float = 0.0
	var fixed: float = 0.0
	for c: Array in cars:
		if String(c[0]).begins_with("coach_") or String(c[0]).begins_with("emu_") or c[0] == "mail_van":
			long += float(c[1])
		else:
			fixed += float(c[1])
	if long <= 0.0 or long + fixed <= room:
		return
	var k: float = clampf((room - fixed) / long, 0.74, 1.0)
	for c: Array in cars:
		if String(c[0]).begins_with("coach_") or String(c[0]).begins_with("emu_") or c[0] == "mail_van":
			c[1] = float(c[1]) * k
			if c.size() < 3:
				c.append(false)
			c.append(k)


# 같은 차종이라도 열차마다 다른 기관차가 끈다. 차 번호로 정하므로 한 열차의 기관차는 늘 같다
static func _loco(v: Dictionary, spec: Dictionary, n: int) -> Array:
	var pool: Array = []
	match String(spec["look"]):
		"steam": pool = [[["steam_tank_a", 10.5]]] if n <= 2 else [[["steam_loco", 12.6], ["steam_tender", 7.6]], [["steam_loco_b", 14.0], ["steam_tender_b", 8.0]]]
		"diesel": pool = [[["diesel_loco_c", 13.0]], [["diesel_loco_b", 18.0]]] if n <= 3 else [[["diesel_loco", 17.0]], [["diesel_loco_b", 18.0]]]
		_: pool = [[["electric_loco_c", 18.5]]] if int(spec["era"]) >= 4 else [[["electric_loco", 17.6]], [["electric_loco_b", 17.6]]]
	pool = pool.filter(func(p: Array) -> bool: return p.all(func(c: Array) -> bool: return ModelLib.names().has(c[0])))
	if pool.is_empty():
		pool = {"steam": [[["steam_loco", 12.6], ["steam_tender", 7.6]]], "diesel": [[["diesel_loco", 17.0]]]}.get(spec["look"], [[["electric_loco", 17.6]]])
	return (pool[hash(v["id"]) % pool.size()] as Array).duplicate(true)


# 객차를 섞는다: 긴 급행에는 식당차와 침대차, 1975년에는 이층 객차 열차, 2000년부터는 큰 창 객차
func _coach(kind: String, k: int, count: int, salt: int) -> String:
	var id: String = kind
	if kind == "coach_1950" and count >= 4:
		id = "coach_1950_b" if k == count / 2 else ("coach_1950_c" if k >= count - 1 else kind)
	elif kind == "coach_1975" and int(engine.state["era"]) >= 3:
		id = "coach_2000_b" if k == count - 1 else "coach_2000_a"
	elif kind == "coach_1975" and salt % 3 == 0:
		id = "coach_1975_b"
	elif kind == "wagon_timber" and k % 2 == 1:
		id = "wagon_log_a"
	return id if ModelLib.names().has(id) else kind


static func _space_wagon(cargo: String) -> String:
	if GameData.LIQUID.has(cargo):
		return "space_tank"
	return "space_flat" if cargo in ["habitat", "machinery", "steel", "regolith", "ice", "food"] else "space_car"


# ===== 짐 =====
# 짐칸마다 [짐 모형 자리, 크기]. 자리는 차체 좌표(m)
static func _beds(id: String) -> Array:
	if id.begins_with("wagon_") or id == "space_flat" or id == "space_tank":
		return [["l", Vector3(0, 1.24 if id == "wagon_tank" else 1.27, 0), Vector3(1.16, 1.0, 1.0) if id == "space_tank" else Vector3.ONE]]
	if id.begins_with("truck_"):
		var old: bool = id.begins_with("truck_50")
		var y: float = 1.06 if old else 1.14
		y += -0.12 if id.ends_with("tank") else (0.17 if id.ends_with("coal") or id.ends_with("ore") or id.ends_with("stone") else 0.06)
		return [["s" if old else "m", Vector3(0, y, 1.58 if old else 1.52), Vector3.ONE]]
	if id == "ship_1950_cargo":
		# 갑판 화물창 뚜껑 네 곳에 쌓는다
		return [-27.2, -15.6, 15.6, 26.8].map(func(z: float) -> Array: return ["s", Vector3(0, 5.75, z), Vector3(3.0, 1.9, 1.85)])
	return []


static func _any_load(rec: Dictionary) -> bool:
	return (rec.get("piles", []) as Array).any(func(p: Array) -> bool: return p[0] != "" and float(p[1]) > 0.01)


static func _pile_sum(piles: Array) -> float:
	var total: float = 0.0
	for p: Array in piles:
		if p.size() >= 2 and String(p[0]) != "":
			total += float(p[1])
	return total


# 내릴 짐이 모두 비워졌는지 확인한다(중간 정차로 남은 짐은 유지한다)
static func _unload_done(piles: Array, goal: Array) -> bool:
	for i: int in range(piles.size()):
		var p: Array = piles[i]
		if String(p[0]) == "" or float(p[1]) <= 0.01:
			continue
		var g: Array = goal[i] if i < goal.size() else ["", 0.0]
		if String(p[0]) != String(g[0]) or float(p[1]) > float(g[1]) + 0.02:
			return false
	return true


static func _same_cars(a: Array, b: Array) -> bool:
	return a.size() == b.size() and range(a.size()).all(func(i: int) -> bool: return a[i][0] == b[i][0])


# 실은 짐을 짐칸에 나눈다. 반만 실었으면 짐칸도 반만 찬다. [화물, 찬 정도]
func _cargo_plan(v: Dictionary, list: Array) -> Array:
	var out: Array = list.map(func(_c: Array) -> Array: return ["", 0.0])
	var spec: Dictionary = GameData.get_vehicle_spec(v["spec_id"])
	var sum: Dictionary = {}
	for b: Dictionary in v["loads"]:
		sum[b["cargo"]] = int(sum.get(b["cargo"], 0)) + int(b["qty"])
	if list.size() == 1:
		var most: String = ""
		var all: int = 0
		for c: String in sum:
			all += int(sum[c])
			if most == "" or int(sum[c]) > int(sum[most]):
				most = c
		if most != "":
			out[0] = [most, clampf(float(all) / maxf(1.0, float(v.get("capacity", all))), 0.35, 1.0)]
		return out
	for kind: String in list.map(func(c: Array) -> String: return c[0]):
		if _beds(kind).is_empty() or out[range(list.size()).filter(func(i: int) -> bool: return list[i][0] == kind)[0]][0] != "":
			continue
		var seats: Array = range(list.size()).filter(func(i: int) -> bool: return list[i][0] == kind)
		var here: Array = sum.keys().filter(func(c: String) -> bool: return _kind_of(c, spec) == kind or (kind == "wagon_log_a" and c == "timber"))
		here.sort_custom(func(x: String, y: String) -> bool: return int(sum[x]) > int(sum[y]) if int(sum[x]) != int(sum[y]) else x < y)
		var room: float = maxf(1.0, float(v.get("capacity", 1)) / float(maxi(1, int(v.get("cars", seats.size())))))
		var at: int = 0
		for ci: int in range(here.size()):
			var left: float = float(sum[here[ci]])
			while left > 0.5 and at < seats.size() - (here.size() - 1 - ci):
				out[seats[at]] = [here[ci], clampf(left / room, 0.35, 1.0)]
				left -= room
				at += 1
	return out


# 서 있는 동안 한 칸씩 내리고 한 칸씩 싣는다
func _work_loads(rec: Dictionary, delta: float, leaving: bool) -> void:
	var goal: Array = rec.get("cargo", [])
	var piles: Array = rec.get("piles", [])
	var n: int = (rec["list"] as Array).size()
	if piles.size() != n:
		piles = range(n).map(func(i: int) -> Array: return piles[i] if i < piles.size() else ["", 0.0])
	var speed: float = float(engine.state["speed"])
	var rate: float = float(n) / 0.35 if leaving else float(rec.get("work_rate", float(n) / 0.8))
	var work: float = delta * maxf(1.0, speed) * rate
	if speed <= 0.0 and not rec["piles"].is_empty():
		return
	# 앞 칸부터: 내릴 것을 다 내린 다음 싣는다
	for i: int in range(n):
		var to: String = goal[i][0] if i < goal.size() else ""
		if piles[i][0] != "" and (piles[i][0] != to or float(piles[i][1]) > float(goal[i][1]) + 0.01) and work > 0.0:
			var cut: float = minf(work, float(piles[i][1]) - (float(goal[i][1]) if piles[i][0] == to else 0.0))
			work -= cut
			piles[i] = [piles[i][0], float(piles[i][1]) - cut]
			if float(piles[i][1]) <= 0.01:
				piles[i] = ["", 0.0]
	for i: int in range(mini(n, goal.size())):
		if work <= 0.0:
			break
		if goal[i][0] != "" and (piles[i][0] == "" or piles[i][0] == goal[i][0]) and float(piles[i][1]) < float(goal[i][1]):
			var put: float = minf(work, float(goal[i][1]) - float(piles[i][1]))
			work -= put
			piles[i] = [goal[i][0], float(piles[i][1]) + put]
	rec["piles"] = piles


# 쏟는 짐은 바닥에서 차오르고, 상자와 통나무는 위에서 내려앉는다
func _draw_load(id: String, pile: Array, t: Transform3D, col: Color, far: float, seen: float) -> void:
	var full: float = pile[1]
	if id == "ship_1975_container":
		_add("ship_1975_stack", t.scaled_local(Vector3(1.0, clampf(full, 0.05, 1.0), 1.0)) if full < 0.3 else t, col, 0.5, far, seen)
		return
	var pour: bool = LoadModels.HEAPS.has(pile[0])
	for bed: Array in _beds(id):
		var size: Vector3 = bed[2]
		var at: Vector3 = bed[1]
		var show: float = seen
		if pour:
			size.y *= lerpf(0.35, 1.0, full)
			at.y -= (1.0 - smoothstep(0.0, 0.3, full)) * 0.6
		else:
			var set_down: float = smoothstep(0.0, 0.34, full)
			at.y += (1.0 - set_down) * 2.4
			show = minf(seen, set_down)
		_add("load_%s_%s" % [bed[0], pile[0]], t * Transform3D(Basis.from_scale(size), at), col, 0.5, far, show)


# ===== 매 프레임 =====
func _process(delta: float) -> void:
	poses.clear()
	if engine == null or world == null or engine.state.is_empty() or world.tracks == null:
		return
	_t += delta
	if _builds != world.builds:
		_builds = world.builds
		for key: String in _sets:
			(_sets[key]["node"] as Node).queue_free()
		_sets.clear()
		for bkey: String in _beacon_sets:
			(_beacon_sets[bkey]["node"] as Node).queue_free()
		_beacon_sets.clear()
		_seen.clear()
		_prime = 3
	# 길 높이는 땅을 다시 고른 뒤에 정해진다. 그 전에 만든 곡선을 쓰면 굴 위 산등성이를 달린다
	if _infra != engine.infra_version or _shape != world.shape_version:
		_infra = engine.infra_version
		_shape = world.shape_version
		_lanes.clear()
	var cam: Camera3D = get_viewport().get_camera_3d()
	var eye: Vector3 = cam.global_position if cam != null else Vector3.ZERO
	for key: String in _sets:
		_sets[key]["n"] = 0
	for bkey: String in _beacon_sets:
		_beacon_sets[bkey]["n"] = 0
	var night: float = world._night_factor
	var lamp_list: Array = []
	_queue.clear()
	_parked = _parking
	_parking = []
	var alive: Dictionary = {}
	for v: Dictionary in engine.state["vehicles"]:
		var route: Dictionary = engine._find_route(v["route_id"])
		if route.is_empty() or (route["path"] as Array).size() < 2:
			continue
		alive[v["id"]] = true
		_draw(v, route, delta, eye, night, lamp_list)
	if _prime > 0 and cam != null:
		# 솎아 그리는 재질을 판을 시작할 때 미리 만들어, 놀다가 멈칫하지 않게 한다
		_prime -= 1
		_add("car_a" if ModelLib.names().has("car_a") else ModelLib.names()[0], Transform3D(Basis.from_scale(Vector3.ONE * 0.001), eye - cam.global_basis.z * 5.0), Color.WHITE, 0.0, 0.0, 0.0)
	for vid: String in _seen.keys():
		if not alive.has(vid):
			_seen.erase(vid)
	for key: String in _sets:
		var s: Dictionary = _sets[key]
		var mm: MultiMesh = (s["node"] as MultiMeshInstance3D).multimesh
		if int(s["n"]) > 0:
			mm.buffer = s["buf"]
		mm.visible_instance_count = s["n"]
	for bkey: String in _beacon_sets:
		var bs: Dictionary = _beacon_sets[bkey]
		var bmm: MultiMesh = (bs["node"] as MultiMeshInstance3D).multimesh
		if int(bs["n"]) > 0:
			bmm.buffer = bs["buf"]
		bmm.visible_instance_count = bs["n"]
	lamp_list.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for i: int in range(_lamps.size()):
		var l: SpotLight3D = _lamps[i]
		l.visible = i < lamp_list.size() and night > 0.25
		if l.visible:
			l.look_at_from_position(lamp_list[i][1], lamp_list[i][1] + lamp_list[i][2], Vector3.UP)
			l.light_energy = 5.0 * night


const PASS_ROOM: float = 0.40    # 길가에 선 차 옆을 지날 때. 선 차도 길가로 붙으므로 맞은편 차로를 넘지 않는다
const CURB: float = 0.30
const SLOW_ROOM: float = 0.76    # 서 있는 차를 비켜 갈 때 옆으로 옮기는 거리
var _parked: Array = []          # 지난 화면의 도로 차마다 [번호, 자리, 앞, 길이, 빠르기(서 있으면 -1)]
var _parking: Array = []

# 움직임 검사(tests/visual/move_audit.gd)가 켠다. 그 화면에서 그린 차마다 [자리, 앞, 길이]
var trace: bool = false
var poses: Dictionary = {}


func _draw(v: Dictionary, route: Dictionary, delta: float, eye: Vector3, night: float, lamp_list: Array) -> void:
	var lp: LanePath = lane(route)
	if lp.length < 0.3:
		return
	var dir: int = int(v["direction"])
	var n: int = (route["path"] as Array).size()
	var i: int = int(v["path_index"])
	var j: int = clampi(i + dir, 0, n - 1)
	var pa: Vector2 = route["path"][i]
	var pb: Vector2 = route["path"][j]
	var gone: float = clampf(pa.distance_to(Vector2(v["x"], v["y"])) / maxf(0.001, pa.distance_to(pb)), 0.0, 1.0)
	var goal: float = lp.dist_at(float(i) + float(j - i) * gone)
	var rec: Dictionary = _seen.get_or_add(v["id"], {"s": goal, "face": dir, "lamp_dir": dir, "want": {}, "sig": -1, "list": [], "speed": 0.0, "puff": 0.0})
	var stop_seq: int = int(v.get("stop_seq", 0))
	var new_stop: bool = rec.has("stop_seq") and int(rec["stop_seq"]) != stop_seq
	rec["stop_seq"] = stop_seq
	var sig: int = hash([v["loads"].map(func(b: Dictionary) -> Array: return [b["cargo"], b["qty"]]), v.get("cars", 0), int(engine.state["era"]), v["spec_id"]])
	# 짐은 떠나는 순간에 실린다. 역에 서 있는 동안과 막 움직이기 시작한 때에 차량 구성을 다시 본다
	var at_stop: bool = v["state"] == "loading" or ((route["stops"] as Array).has(i) and gone < 0.25)
	if rec.get("spec", "") != v["spec_id"]:
		rec["spec"] = v["spec_id"]
		rec["sig"] = -1
		rec["list"] = []
	if new_stop and v["state"] == "loading" and not (rec["list"] as Array).is_empty():
		# 정차 시간(회차 3초 제외)에 맞춰 먼저 내리고 차례로 싣는 속도를 계산한다
		var dwell_work: int = maxi(4, int(v.get("dwell_total", Balance.LOAD_TICKS)) - int(v.get("turn_ticks", 0)))
		var dwell_sec: float = float(dwell_work) * 0.1
		var stop_no: int = (route["stops"] as Array).find(i)
		var cur_sid: String = String(route["station_ids"][stop_no]) if stop_no >= 0 and stop_no < (route["station_ids"] as Array).size() else ""
		var kept_v: Dictionary = v.duplicate()
		kept_v["loads"] = (v["loads"] as Array).filter(func(b: Dictionary) -> bool: return String(b.get("from", "")) != cur_sid)
		var unload_goal: Array = _cargo_plan(kept_v, rec["list"])
		var cur_sum: float = _pile_sum(rec.get("piles", []))
		var kept_sum: float = _pile_sum(unload_goal)
		var next_list: Array = _consist(v)
		var next_plan: Array = _cargo_plan(v, next_list)
		var next_sum: float = _pile_sum(next_plan)
		var will_unload: bool = int(v.get("dwell_unload", 0)) > 0 and cur_sum > kept_sum + 0.01
		var unload_work: float = maxf(0.0, cur_sum - kept_sum) if will_unload else 0.0
		var load_work: float = maxf(0.0, next_sum - (kept_sum if will_unload else cur_sum))
		var total_work: float = unload_work + load_work
		rec["work_rate"] = maxf(0.12, total_work / maxf(0.6, dwell_sec * 0.88))
		if will_unload:
			rec["unloading"] = true
			rec["cargo"] = unload_goal
			rec["sig"] = -1
		else:
			rec["unloading"] = false
			rec["sig"] = sig
			rec["list"] = next_list
			rec["cargo"] = next_plan
			if not rec.has("piles"):
				rec["piles"] = next_plan.duplicate(true)
	if v["state"] != "loading":
		rec["unloading"] = false
	elif bool(rec.get("unloading", false)) and _unload_done(rec.get("piles", []), rec.get("cargo", [])):
		rec["unloading"] = false
	if not bool(rec.get("unloading", false)) and rec["sig"] != sig and (at_stop or (rec["list"] as Array).is_empty()):
		var next_list: Array = _consist(v)
		if (rec["list"] as Array).is_empty() or _same_cars(rec["list"], next_list) or not _any_load(rec):
			rec["sig"] = sig
			rec["list"] = next_list
			rec["cargo"] = _cargo_plan(v, next_list)
			if not rec.has("piles"):
				rec["piles"] = (rec["cargo"] as Array).duplicate(true)
		else:
			rec["cargo"] = []      # 다른 짐칸으로 바꾸기 전에 먼저 다 내린다
	_work_loads(rec, delta, v["state"] != "loading")
	# 엔진은 0.1초마다 움직이므로 화면은 그 사이를 부드럽게 잇는다
	var before: float = rec["s"]
	# 남은 거리를 화면마다 조금씩 줄이면 0.1초마다 빨라졌다 느려졌다 떨린다. 엔진이 한 번 움직일 때 빠르기를 정하고 그동안 고르게 간다
	if int(rec.get("tick", -1)) != int(engine.state["tick"]):
		rec["tick"] = int(engine.state["tick"])
		rec["pace"] = (goal - before) / (1.5 * maxf(0.1 / maxf(1.0, float(engine.state["speed"])), delta))
	var next: float = before + float(rec.get("pace", 0.0)) * delta
	if (goal - before) * (goal - next) <= 0.0:
		next = goal      # 지나치지 않는다
	rec["s"] = goal if absf(goal - before) > 14.0 else next
	var moved: float = float(rec["s"]) - before
	rec["speed"] = lerpf(float(rec["speed"]), absf(moved) / maxf(0.0001, delta), clampf(delta * 4.0, 0.0, 1.0))
	rec["at"] = lp.at(clampf(float(rec["s"]), 0.0, lp.length))
	if v["id"] == hidden_vehicle:
		return
	var mode: String = route["mode"]
	var list: Array = rec["list"]
	var rail: bool = mode == "rail"
	var scale: float = 0.25 * (0.28 if mode == "sea" and float(list[0][1]) > 100.0 else (0.7 if mode == "sea" else ((0.6 if float(list[0][1]) < 50.0 else 0.42) if mode == "air" else 1.0)))
	var total: float = 0.0
	for c: Array in list:
		total += float(c[1]) * scale
	var half: float = total * 0.5
	# 열차는 끝 역에서 뒤집지 않는다. 돌아올 때는 뒤에서 밀고, 객차 끝에 운전실이 있는 것으로 본다(실제 밀고 끄는 열차)
	if not rail:
		rec["face"] = dir
	var face: int = rec["face"]
	# 종점 회차 중인 열차는 회차 후반(출발 1.5초 전)에 기관등이 새 진행 방향으로 바뀐다
	if rail or mode == "hyperloop":
		var turn_ticks: int = int(v.get("turn_ticks", 0))
		if v["state"] == "loading" and turn_ticks > 0 and int(v.get("timer", 0)) > turn_ticks / 2:
			rec["lamp_dir"] = -dir
		else:
			rec["lamp_dir"] = dir
	else:
		rec["lamp_dir"] = dir
	var lamp_dir: int = int(rec.get("lamp_dir", dir))
	# 엔진의 위치는 열차 머리다. 역에서는 열차 가운데가 역 가운데에 오도록 승강장 안에서 조금씩 앞으로 밀어 준다
	var mid: float = float(rec["s"])
	if mode == "road":
		mid += _line_up(v, route, rec, i, n, total, delta)
	if mode == "sea":
		mid = clampf(mid, minf(half + 3.0, lp.length * 0.5), maxf(lp.length - half - 3.0, lp.length * 0.5))
		rec["half"] = half
		if int(v.get("berth", -1)) >= 0:
			rec["slot"] = PIER_AT[int(v["berth"]) % PIER_AT.size()]
		_dodge = _steer(v["id"], rec, delta)
	if mode == "air":
		if v["mode"] == "air":
			# 짐을 다루는 동안은 주기장에 선다
			var parked: bool = v["state"] == "loading" and int(v.get("berth", -1)) >= 0
			if parked:
				rec["stand"] = int(v["berth"])
			rec["park"] = move_toward(float(rec.get("park", 1.0 if parked else 0.0)), 1.0 if parked else 0.0, delta * float(engine.state["speed"]) / 1.35)
		var circling: float = 1.0 if bool(v.get("hold", false)) and mode == "air" else 0.0
		rec["orbit"] = move_toward(float(rec.get("orbit", 0.0)), circling, delta * 0.5 * maxf(1.0, float(engine.state["speed"])))
		rec["orbit_at"] = float(rec.get("orbit_at", 0.0)) + delta * 0.9 * float(engine.state["speed"])
	if rail:
		# 만석 역 앞 신호에서 기다릴 때는 머리가 역 안쪽으로 파고들지 않게 역 진입 보정을 끈다
		var hold_ahead: bool = false
		var cur_slot: Dictionary = v.get("plats", {})
		if route.has("kinds") and route.has("halts"):
			if v["state"] == "waiting" and int(route["kinds"][i]) != Traffic.STATION:
				hold_ahead = true
			elif int(route["kinds"][i]) != Traffic.STATION:
				var ahead_stop: int = OpsSystem._next_stop(route, i, dir)
				var ahead_sid: String = String(route["halts"][ahead_stop])
				if ahead_sid != "" and not cur_slot.has(ahead_sid) and Traffic.trains_at(engine, ahead_sid) >= Traffic.platform_count(engine._find_station(ahead_sid)):
					hold_ahead = true
		if bool(rec.get("hold_ahead", false)) != hold_ahead:
			rec["hold_ahead"] = hold_ahead
			rec["soft"] = true
		var off: float = _middle(route, lp, float(rec["s"]), dir, half, hold_ahead and dir < 0, hold_ahead and dir > 0) - float(rec["s"])
		if int(rec.get("rail_dir", dir)) != dir:
			rec["soft"] = true
		if rec.has("soft"):
			var was: float = float(rec.get("off", off))
			if absf(was - off) < 0.03:
				rec.erase("soft")
			else:
				off = lerpf(was, off, clampf(delta * 6.0, 0.0, 1.0))
		rec["off"] = off
		mid = float(rec["s"]) + off
	var far: float = lp.at(clampf(mid, 0.0, lp.length)).distance_to(eye)
	if far > FAR_SKIP:
		return
	var slot: Dictionary = v.get("plats", {})
	# 되돌아 나갈 때 반대쪽 선로로 한 번에 건너뛰지 않고, 나아가면서 건너간다
	var lane_side: float = float(dir)
	if rail:
		if int(rec.get("rail_dir", dir)) != dir:
			rec["cross"] = 0.0
		elif rec.has("cross"):
			rec["cross"] = float(rec["cross"]) + absf(moved)
			if float(rec["cross"]) > half + 8.0:
				rec.erase("cross")
		rec["rail_dir"] = dir
		if rec.has("cross"):
			lane_side = float(dir) * lerpf(-1.0, 1.0, smoothstep(0.0, half + 8.0, float(rec["cross"])))
	elif mode == "road":
		# 서 있거나 느린 차를 뚫지 않고 길 가운데 쪽으로 비켜 지나간다
		var here: Vector3 = _point(route, lp, clampf(mid, 0.0, lp.length), lane_side, mode, Callable())
		var parked: bool = v["state"] == "loading" or v["state"] == "waiting"
		var pace: float = -1.0 if parked else snappedf(float(rec["speed"]), 0.05)
		var want: float = 0.0 if parked else _pass_by(v["id"], here, lp.ahead(clampf(mid, 0.0, lp.length)) * float(dir), total, pace)
		rec["pass"] = lerpf(float(rec.get("pass", want)), want, clampf(delta * 5.0, 0.0, 1.0))
		rec["curb"] = lerpf(float(rec.get("curb", 0.0)), 1.0 if parked else 0.0, clampf(delta * 3.0, 0.0, 1.0))
		lane_side *= 1.0 + (float(rec["curb"]) * CURB - float(rec["pass"])) / _lane_off(route, lp, clampf(mid, 0.0, lp.length))
		_parking.append([v["id"], here, lp.ahead(clampf(mid, 0.0, lp.length)) * float(dir), total, pace])
	if rail and v["state"] in ["waiting", "loading"] and not slot.has(route["halts"][i] if route.has("halts") else "") and route["kinds"][i] == Traffic.STATION and (v["body"] as Array).is_empty():
		# 승강장이 없어 차량기지로 물러난 열차. 한순간에 없어지지 않고 스르르 사라진다
		rec["shown"] = maxf(0.0, float(rec.get("shown", 0.0)) - delta * 1.6)
		rec["yard"] = mid
	elif mode == "sea" and v["state"] == "moving" and int(v.get("berth", -1)) < 0 and v.get("lane", "") != "" and minf(mid, lp.length - mid) < half * 2.0 + 4.0:
		rec["shown"] = 0.0      # 선석 없이 떠난 배는 먼바다에서 나타난다
	elif (mode == "sea" or mode == "air") and v["state"] == "loading" and int(v.get("berth", -1)) < 0 and v.get("lane", "") == "":
		rec["shown"] = maxf(0.0, float(rec.get("shown", 0.0)) - delta * 1.6)      # 빈자리가 없어 격납고나 먼바다에 있다
	else:
		if slot.has(route["halts"][i]) if route.has("halts") else true:
			rec.erase("yard")
		rec["shown"] = minf(1.0, float(rec.get("shown", 1.0)) + delta * 1.6)
	if float(rec["shown"]) <= 0.0:
		return
	# 차량기지에서 바로 떠나는 열차는 승강장에 선 다른 열차 위에 겹쳐 나타나지 않고, 역 끝에서 한 량씩 나온다
	var gate: float = -1.0
	if rec.has("yard"):
		gate = maxf(half + 4.0, 12.0)
		if absf(mid - float(rec["yard"])) > gate + half + 4.0:
			rec.erase("yard")
			gate = -1.0
	# 엔진이 승강장을 놓은 뒤에도 꼬리는 아직 그 선로 위에 있다. 다음에 다시 받을 때까지 마지막 번호를 기억한다
	var kept: Dictionary = rec.get_or_add("plats", {})
	kept.merge(slot, true)
	var slot_of := func(k: int) -> int:
		return int(kept.get(route["halts"][k], 0)) if route.has("halts") else 0
	var col: Color = engine.get_company(v["owner_id"]).get("color", Color.WHITE)
	var spec: Dictionary = GameData.get_vehicle_spec(v["spec_id"])
	col = (spec["color"] as Color).lerp(col, 0.12) if v["owner_id"] == "player" else col.darkened(0.25)
	col = col.srgb_to_linear()
	var along: float = half
	var head_ci: int = 0 if lamp_dir == face else list.size() - 1
	var head_sign: float = 1.0 if lamp_dir == face else -1.0
	var tail_ci: int = list.size() - 1 if lamp_dir == face else 0
	var tail_sign: float = -head_sign
	for ci: int in range(list.size()):
		var car: Array = list[ci]
		var len: float = float(car[1]) * scale
		var s: float = mid + float(face) * (along - len * 0.5)
		along -= len
		var front: Vector3
		var back: Vector3
		if mode == "sea" or mode == "air":
			front = _point(route, lp, s + float(face) * len * 0.2, lane_side, mode, slot_of)
			back = _point(route, lp, s - float(face) * len * 0.2, lane_side, mode, slot_of)
		else:
			front = _point(route, lp, s + float(face) * len * 0.34, lane_side, mode, slot_of)
			back = _point(route, lp, s - float(face) * len * 0.34, lane_side, mode, slot_of)
		var fwd: Vector3 = front - back
		if fwd.length_squared() < 0.0001:
			fwd = lp.ahead(s) * float(face)
		fwd = fwd.normalized()
		var up := Vector3.UP
		var at: Vector3 = (front + back) * 0.5
		if mode == "sea":
			var roll: float = sin(_t * 0.8 + float(hash(v["id"]) % 60)) * 0.018
			at.y += sin(_t * 0.7 + float(hash(v["id"]) % 60)) * 0.025
			up = (Vector3.UP + fwd.cross(Vector3.UP) * roll).normalized()
		elif mode == "air":
			# 도는 쪽으로 기울인다
			var bend: float = lp.ahead(s + 6.0).cross(lp.ahead(s - 6.0)).y
			up = (Vector3.UP + fwd.cross(Vector3.UP) * clampf(-bend * 1.6 * float(face) * float(face), -0.55, 0.55)).normalized()
		elif rail:
			# 주행 진동과 굽은 길의 캔트
			var cant: float = lp.ahead(s + 2.0).cross(lp.ahead(s - 2.0)).y
			var sway: float = sin(s * 1.7 + float(ci)) * 0.0035 * clampf(float(rec["speed"]) / 8.0, 0.0, 1.0)
			up = (Vector3.UP + lp.right(s) * (cant * 0.10 + sway)).normalized()
		if mode == "road" and float(rec.get("turn", 0.0)) > 0.0:
			# 끝 정류장에서 차를 돌린다: 건너편 차로까지 반원을 그린다
			var u: float = smoothstep(0.0, 1.0, float(rec["turn"]))
			var hub: Vector3 = at - lp.right(clampf(s, 0.0, lp.length)) * _lane_off(route, lp, clampf(s, 0.0, lp.length)) * float(dir)
			at = hub + (at - hub).rotated(Vector3.UP, u * PI) - fwd * sin(u * PI) * 0.9
			fwd = fwd.rotated(Vector3.UP, u * PI)
		if mode == "sea":
			var berthed: Array = _moor(route, lp, rec, mid, half, dir, at, fwd)
			at = berthed[0]
			fwd = berthed[1]
			# 큰 배는 갑자기 꺾거나 옆으로 튀지 못한다
			var pace_now: float = maxf(1.0, float(engine.state["speed"])) * delta
			if rec.has("sea_yaw") and (rec["sea_at"] as Vector3).distance_to(at) < 8.0:
				rec["sea_yaw"] = rotate_toward(float(rec["sea_yaw"]), atan2(fwd.x, fwd.z), pace_now * 1.2)
				at = (rec["sea_at"] as Vector3).move_toward(at, pace_now * 16.0)
			else:
				rec["sea_yaw"] = atan2(fwd.x, fwd.z)
			fwd = Vector3(sin(rec["sea_yaw"]), 0, cos(rec["sea_yaw"]))
		if mode == "air":
			# 땅에서는 기수를 한 번에 꺾지 않고 천천히 돌린다
			var k: float = float(rec.get("park", 0.0))
			var aim: float = atan2(fwd.x, fwd.z)
			if k > 0.0 and rec.has("stand"):
				var spot: Array = _stand(route["station_ids"][maxi(0, (route["stops"] as Array).find(i))], int(rec["stand"]))
				if not spot.is_empty():
					# 활주로를 따라 제 자리 앞까지 간 다음 옆으로 들어간다. 다른 비행기 앞을 가로지르지 않는다
					var gap3: Vector3 = (spot[0] as Vector3) - at
					var side3: Vector3 = (spot[1] as Vector3) * gap3.dot(spot[1])
					at += (gap3 - side3) * smoothstep(0.0, 0.55, k) + side3 * smoothstep(0.45, 1.0, k)
					if k > 0.45:
						aim = atan2((spot[1] as Vector3).x, (spot[1] as Vector3).z)
				rec["nose"] = rotate_toward(float(rec.get("nose", aim)), aim, delta * 3.4 * float(engine.state["speed"]))
				fwd = Vector3(sin(rec["nose"]), 0, cos(rec["nose"]))
			elif rec.has("nose") and absf(angle_difference(rec["nose"], aim)) > 0.02:
				rec["nose"] = rotate_toward(float(rec["nose"]), aim, delta * 3.4 * float(engine.state["speed"]))
				fwd = Vector3(sin(rec["nose"]) * Vector2(fwd.x, fwd.z).length(), fwd.y, cos(rec["nose"]) * Vector2(fwd.x, fwd.z).length()).normalized()
			else:
				rec["nose"] = aim
			if float(rec["orbit"]) > 0.0:
				# 차례를 기다리며 하늘에서 크게 맴돈다
				var a: float = rec["orbit_at"]
				var w: float = smoothstep(0.0, 1.0, float(rec["orbit"]))
				at += (Vector3(cos(a), 0, sin(a)) * 9.0 + Vector3(0, 3.0, 0)) * w
				fwd = fwd.lerp(Vector3(-sin(a), 0, cos(a)), w).normalized()
				up = (Vector3.UP + Vector3(-cos(a), 0, -sin(a)) * 0.45 * w).normalized()
		var b := Basis.looking_at(-fwd if car.size() > 2 and car[2] else fwd, up) * Basis.from_scale(Vector3(scale, scale, scale * (float(car[3]) if car.size() > 3 else 1.0)))
		var seen: float = float(rec["shown"])
		if gate > 0.0:
			seen = smoothstep(gate, gate + 3.0, absf(s - float(rec["yard"])))
			if seen <= 0.0:
				continue
		if mode == "sea" and ci == 0:
			rec["sea_at"] = at
			rec["sea_fwd"] = fwd
		if ci == 0:
			rec["pose"] = [at, fwd, up, len, float(TALL.get(mode, 0.9))]
		if trace:
			(poses.get_or_add(v["id"], []) as Array).append([at, fwd, len])
		_add(car[0], Transform3D(b, at), col, float(hash([v["id"], ci]) % 97) / 97.0, far, seen)
		var piles: Array = rec.get("piles", [])
		if ci < piles.size() and piles[ci][0] != "" and float(piles[ci][1]) > 0.01:
			_draw_load(car[0], piles[ci], Transform3D(b, at), col, far, seen)
		if ci == head_ci and night > 0.25 and far < 120.0 and mode != "sea":
			var beam_fwd: Vector3 = fwd * head_sign
			lamp_list.append([far, at + beam_fwd * len * 0.55 + Vector3(0, 0.45, 0), beam_fwd + Vector3(0, -0.12, 0)])
		if (rail or mode == "hyperloop") and far < 140.0 and seen >= 0.99:
			if ci == head_ci:
				_add_beacon("head", at + fwd * (head_sign * len * 0.51) + up * 0.42)
			if ci == tail_ci:
				_add_beacon("tail", at + fwd * (tail_sign * len * 0.51) + up * 0.42)
		if ci == 0 and far < 210.0 and delta > 0.0:
			_puff(rec, v, spec, at, fwd, up, scale, delta, far)
	if mode == "sea" and far < 170.0:
		_smoke.wake(v["id"], lp, float(rec["s"]), dir, float(rec["speed"]), total)


var _dodge: float = 0.0          # 지금 그리는 배가 오른쪽으로 더 비킨 거리


# 다른 배와 가까워지면 옆으로 더 비킨다. 이미 어느 쪽에 있는지 보고 그 반대쪽으로 벌린다. 지난 화면의 자리로 살핀다
func _steer(id: String, rec: Dictionary, delta: float) -> float:
	var now: float = float(rec.get("dodge", 0.0))
	var push: float = 0.0
	if rec.has("sea_at"):
		var at: Vector3 = rec["sea_at"]
		var fwd: Vector3 = rec["sea_fwd"]
		var right: Vector3 = fwd.cross(Vector3.UP).normalized()
		for other: String in _seen:
			var o: Dictionary = _seen[other]
			if other == id or not o.has("sea_at"):
				continue
			var d: Vector3 = (o["sea_at"] as Vector3) - at
			if absf(d.dot(fwd)) > float(rec.get("half", 8.0)) + float(o.get("half", 8.0)) + 16.0:
				continue
			var side: float = d.dot(right)
			if absf(side) < 6.0:
				# 마주 오면 되도록 오른쪽으로. 상대가 뚜렷이 오른쪽에 있으면 왼쪽으로
				push += -1.0 if side > 1.6 or (fwd.dot(o["sea_fwd"]) > 0.0 and side > 0.0) else 1.0
	rec["dodge"] = clampf(now + signf(push) * delta * 1.8, -8.5, 6.0) if push != 0.0 else move_toward(now, 0.0, delta * 0.35)
	return rec["dodge"]


# 서 있거나 느린 차 옆을 지나며 옆으로 비키는 거리. 다가가며 서서히 비키고 지나치면 돌아온다
func _pass_by(id: String, at: Vector3, fwd: Vector3, len: float, pace: float) -> float:
	var most: float = 0.0
	for p: Array in _parked:
		# 빠른 쪽이 비켜 앞지른다. 빠르기가 같으면 번호가 뒤인 쪽
		if p[0] == id or fwd.dot(p[2]) < 0.6 or float(p[4]) > pace or (float(p[4]) == pace and String(p[0]) > id):
			continue
		var d: Vector3 = (p[1] as Vector3) - at
		var reach: float = (len + float(p[3])) * 0.5
		if absf(d.y) < 0.8 and absf(d.dot(fwd.cross(Vector3.UP))) < 0.6:
			most = maxf(most, (1.0 - smoothstep(reach, reach + 1.8, absf(d.dot(fwd)))) * (PASS_ROOM if float(p[4]) < 0.0 else SLOW_ROOM))
	return most


# 정류장에 먼저 온 차가 있으면 그 뒤에 줄을 선다. 방향이 바뀌면 차를 돌리기 시작한다.
func _line_up(v: Dictionary, route: Dictionary, rec: Dictionary, i: int, n: int, len: float, delta: float) -> float:
	var dir: int = int(v["direction"])
	if int(rec.get("last_dir", dir)) != dir:
		rec["turn"] = 1.0
	rec["last_dir"] = dir
	rec["turn"] = maxf(0.0, float(rec.get("turn", 0.0)) - delta / 1.6 * clampf(float(engine.state["speed"]), 0.0, 2.0))
	var want: float = 0.0
	if v["state"] == "loading" or v["state"] == "waiting":
		var spot: Vector2 = route["path"][i]
		var key: String = "%d,%d,%d" % [int(spot.x), int(spot.y), 0 if i == 0 or i == n - 1 else dir]
		var k: int = int(_queue.get(key, 0))
		_queue[key] = k + 1
		# 끝 정류장에서는 온 길 쪽으로, 중간 정류장에서는 뒤로 물러선다
		var back: float = 1.0 if i == 0 else (-1.0 if i == n - 1 else -float(dir))
		want = back * float(k) * (len + 0.55)
	rec["line"] = lerpf(float(rec.get("line", want)), want, clampf(delta * 3.0, 0.0, 1.0))
	return float(rec["line"])


# 역 근처에서 머리 위치를 열차 가운데 위치로 바꾼다
func _middle(route: Dictionary, lp: LanePath, s: float, dir: int, half: float, hold_a: bool = false, hold_b: bool = false) -> float:
	var stops: Array = route["stops"]
	if stops.is_empty():
		return s - float(dir) * half
	# 현재 위치를 사이에 둔 앞뒤 두 역을 찾아, 짧은 구간에서는 불필요하게 뒤로 물러났다가 급가속하지 않게 잇는다
	var a: int = stops[0]
	var b: int = stops[-1]
	var sa: float = lp.dist_at(float(a))
	var sb: float = lp.dist_at(float(b))
	if s <= sa:
		b = a
		sb = sa
	elif s >= sb:
		a = b
		sa = sb
	else:
		for k: int in range(stops.size() - 1):
			var s0: float = lp.dist_at(float(stops[k]))
			var s1: float = lp.dist_at(float(stops[k + 1]))
			if s <= s1:
				a = stops[k]
				b = stops[k + 1]
				sa = s0
				sb = s1
				break
	for stop: int in [a, b]:
		if not lp.mids.has(stop):
			lp.mids[stop] = _platform_mid(route, lp, stop) - lp.dist_at(float(stop))
	var ma: float = float(lp.mids[a])
	var mb: float = float(lp.mids[b])
	var leg: float = sb - sa
	if leg <= 0.001:
		return s + ma
	# 나가는 쪽은 기존 거리(1.8배)를 지켜 앞차·대기선과 겹치지 않게 하고, 들어오는 쪽은 넉넉히(3.6배) 나누어 역 앞 급커브에서 속도가 두 배로 튀지 않게 한다
	var span_a: float = minf(maxf(half, 4.0) * (1.8 if dir > 0 else 3.6), leg)
	var span_b: float = minf(maxf(half, 4.0) * (3.6 if dir > 0 else 1.8), leg)
	var wa: float = 0.0 if hold_a else (1.0 - smoothstep(0.0, span_a, s - sa))
	var wb: float = 0.0 if hold_b else (1.0 - smoothstep(0.0, span_b, sb - s))
	var wsum: float = wa + wb
	if wsum > 1.0:
		wa /= wsum
		wb /= wsum
		wsum = 1.0
	var rest: float = 1.0 - wsum
	return s + wa * ma + wb * mb - float(dir) * half * rest


# 승강장의 한가운데. 멈추는 칸은 칸 수가 짝수이면 가운데에서 반 칸 비켜 있어, 그대로 세우면 꼬리가 승강장 밖으로 나온다
static func _platform_mid(route: Dictionary, lp: LanePath, at: int) -> float:
	var kinds: PackedByteArray = route["kinds"]
	var a: int = at
	var b: int = at
	while a > 0 and kinds[a - 1] == Traffic.STATION:
		a -= 1
	while b < kinds.size() - 1 and kinds[b + 1] == Traffic.STATION:
		b += 1
	if a == 0:
		a = -lp.lead
	if b == kinds.size() - 1:
		b = lp.index_s.size() - 1 - lp.lead
	return (lp.dist_at(float(a)) + lp.dist_at(float(b))) * 0.5


# 도로 가운데에서 차로까지의 거리. 고속도로는 더 넓고, 이어지는 곳에서 부드럽게 옮겨 간다
static func _lane_off(route: Dictionary, lp: LanePath, s: float) -> float:
	var fast: PackedByteArray = route.get("fast", PackedByteArray())
	if fast.is_empty():
		return RoadView.LANE
	var m: float = clampf(lp.index_at(s), 0.0, float(fast.size()) - 0.001)
	var i: int = floori(m)
	var x: float = m - float(i)
	var j: int = clampi(i - 1 if x < 0.5 else i + 1, 0, fast.size() - 1)
	var here: float = RoadView.FAST_LANE if fast[i] == 1 else RoadView.LANE
	var there: float = RoadView.FAST_LANE if fast[j] == 1 else RoadView.LANE
	return lerpf(here, there, absf(x - 0.5))


func _point(route: Dictionary, lp: LanePath, s: float, dir: float, mode: String, slot_of: Callable) -> Vector3:
	var q: float = clampf(s, 0.0, lp.length)
	var p: Vector3 = lp.at(q)
	if q != s:
		p += lp.ahead(q) * (s - q)
	if mode == "rail":
		p += lp.right(q) * world.tracks.side_at(route, lp, q, dir, slot_of)
	elif mode == "road":
		p += lp.right(q) * _lane_off(route, lp, q) * dir + Vector3(0, RoadView.LIFT, 0)
	elif mode == "sea":
		# 넓은 바다에서는 오른쪽으로 비켜 다닌다. 항구 앞 움직임은 _moor가 맡는다
		p += lp.right(q) * (4.2 + _dodge) * dir * smoothstep(12.0, PIER, minf(q, lp.length - q))
	elif mode == "air":
		# 오는 비행기와 가는 비행기는 옆으로도 위아래로도 떨어져 난다
		var d: float = minf(q, lp.length - q)
		var out: float = smoothstep(14.0, 46.0, d)
		p += lp.right(q) * 5.0 * dir * out + Vector3(0, (2.6 if dir > 0.0 else 0.0) * out, 0)
	return p


const PIER: float = 39.0             # 항구 앞에서 한 척만 드나드는 거리(화면 단위)
const PIER_AT: Array = [-3.1, 3.1]   # 선석 둘은 부두 가운데에서 이만큼씩 떨어져 있다


# 항구 앞바다. 어느 노선에서 오든 부두 앞 곧은 물길로 들어와 뱃머리를 대고, 떠날 때는 뒤로 물러 나와 넓은 데서 돈다
func _moor(route: Dictionary, lp: LanePath, rec: Dictionary, mid: float, half: float, dir: int, at: Vector3, fwd: Vector3) -> Array:
	var first: bool = mid < lp.length * 0.5
	var d: float = mid if first else lp.length - mid
	var w: float = 1.0 - smoothstep(minf(half + 10.0, PIER - 14.0), PIER, d)
	if w <= 0.0:
		return [at, fwd]
	var st: Dictionary = engine._find_station(route["station_ids"][0 if first else -1])
	if st.is_empty():
		return [at, fwd]
	var sea := Vector2i(0, -1)
	for c: Vector2i in SmartPathfinder.DIRS:
		var q: Vector2i = Vector2i(st["x"], st["y"]) + c
		if world.on_map(Vector2(q)) and engine.tile_at(q)["terrain"] == "water":
			sea = c
	var out := Vector3(sea.x, 0, sea.y)
	var there: Vector3 = world.tile_center(st["x"], st["y"]) + out * d + out.cross(Vector3.UP) * float(rec.get("slot", PIER_AT[0]))
	there.y = at.y
	var coming: bool = (dir < 0) == first
	var go: Vector3 = -out if coming else out
	var a: float = lerp_angle(atan2(fwd.x, fwd.z), atan2(go.x, go.z), w)
	if not coming:
		# 옆 선석에 댄 배와 부딪히지 않게 바깥쪽으로 뱃머리를 돌린다
		var side: Vector3 = out.cross(Vector3.UP) * signf(float(rec.get("slot", PIER_AT[0])))
		a += PI * signf(angle_difference(atan2(out.x, out.z), atan2(side.x, side.z))) * (1.0 - smoothstep(minf(half * 2.0 + 6.0, PIER - 14.0), PIER - 1.0, d))
	return [at.lerp(there, w), Vector3(sin(a), 0, cos(a))]


# 주기장 자리: 활주로에서 옆으로 나와 앞뒤로 나뉘어 선다. [자리, 기수 방향]
func _stand(sid: String, k: int) -> Array:
	var st: Dictionary = engine._find_station(sid)
	if st.is_empty():
		return []
	var c: Vector3 = world.tile_center(st["x"], st["y"])
	c.y = world.station_y(st) + 0.08
	var v_way: bool = String(st.get("axis", "h")) == "v"
	var out: Vector3 = Vector3.RIGHT if v_way else Vector3.BACK
	var along: Vector3 = Vector3.BACK if v_way else Vector3.RIGHT
	return [c + out * 4.4 + along * [0.0, -6.4, 6.4][clampi(k, 0, 2)], out]


func _add(id: String, t: Transform3D, col: Color, seed_val: float, far: float, shown: float = 1.0) -> void:
	var lod: int = 0 if far < LOD_AT[0] else (1 if far < LOD_AT[1] else 2)
	var key: String = "%s/%d" % [id, lod]
	if shown < 1.0:
		key += "/ghost"
		seed_val = shown
	if not _sets.has(key):
		if not ModelLib.names().has(id):
			return
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = ModelLib.mesh(id, lod)
		mm.instance_count = 16
		mm.visible_instance_count = 0
		mm.custom_aabb = AABB(Vector3(-2000, -50, -2000), Vector3(4000, 200, 4000))
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		node.material_override = ModelLib.instanced_material() if shown >= 1.0 else ModelLib.ghost_material()
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if lod < 2 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
		var buf := PackedFloat32Array()
		buf.resize(16 * STRIDE)
		_sets[key] = {"node": node, "buf": buf, "n": 0}
	var set_rec: Dictionary = _sets[key]
	var k: int = set_rec["n"]
	var mm2: MultiMesh = (set_rec["node"] as MultiMeshInstance3D).multimesh
	if k >= mm2.instance_count:
		mm2.instance_count *= 2
		var grown: PackedFloat32Array = set_rec["buf"]
		grown.resize(mm2.instance_count * STRIDE)
		set_rec["buf"] = grown
	var o: int = k * STRIDE
	var buf2: PackedFloat32Array = set_rec["buf"]
	var x: Vector3 = t.basis.x
	var y: Vector3 = t.basis.y
	var z: Vector3 = t.basis.z
	var row: Array = [x.x, y.x, z.x, t.origin.x, x.y, y.y, z.y, t.origin.y, x.z, y.z, z.z, t.origin.z, 1.0, 1.0, 1.0, 1.0, col.r, col.g, col.b, seed_val]
	for q: int in range(STRIDE):
		buf2[o + q] = row[q]
	set_rec["buf"] = buf2
	set_rec["n"] = k + 1


# 열차 앞 기관등(백색)·뒤 미등(적색)을 2개 MultiMesh(draw call 2)로 그린다
func _add_beacon(kind: String, pos: Vector3) -> void:
	if not _beacon_sets.has(kind):
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		var mesh := SphereMesh.new()
		mesh.radius = 0.085
		mesh.height = 0.17
		mesh.radial_segments = 6
		mesh.rings = 4
		mm.mesh = mesh
		mm.instance_count = 16
		mm.visible_instance_count = 0
		mm.custom_aabb = AABB(Vector3(-2000, -50, -2000), Vector3(4000, 200, 4000))
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = Color(2.4, 2.15, 1.55, 1.0) if kind == "head" else Color(2.0, 0.22, 0.18, 1.0)
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		node.material_override = mat
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
		var buf := PackedFloat32Array()
		buf.resize(16 * 12)
		_beacon_sets[kind] = {"node": node, "buf": buf, "n": 0}
	var rec_b: Dictionary = _beacon_sets[kind]
	var k: int = int(rec_b["n"])
	var mm2: MultiMesh = (rec_b["node"] as MultiMeshInstance3D).multimesh
	if k >= mm2.instance_count:
		mm2.instance_count *= 2
		var grown: PackedFloat32Array = rec_b["buf"]
		grown.resize(mm2.instance_count * 12)
		rec_b["buf"] = grown
	var o: int = k * 12
	var buf2: PackedFloat32Array = rec_b["buf"]
	buf2[o + 0] = 1.0; buf2[o + 1] = 0.0; buf2[o + 2] = 0.0; buf2[o + 3] = pos.x
	buf2[o + 4] = 0.0; buf2[o + 5] = 1.0; buf2[o + 6] = 0.0; buf2[o + 7] = pos.y
	buf2[o + 8] = 0.0; buf2[o + 9] = 0.0; buf2[o + 10] = 1.0; buf2[o + 11] = pos.z
	rec_b["buf"] = buf2
	rec_b["n"] = k + 1


# ===== 연기 =====
# 힘을 쓸 때(출발, 오르막) 짙고 자주, 미끄러질 때는 옅다.
func _puff(rec: Dictionary, v: Dictionary, spec: Dictionary, at: Vector3, fwd: Vector3, up: Vector3, scale: float, delta: float, _far: float) -> void:
	var look: String = spec.get("look", "")
	var speed: float = rec["speed"]
	var top: float = float(v["speed"]) * 4.0
	var effort: float = clampf(1.2 - speed / maxf(0.1, top), 0.15, 1.0) if speed > 0.05 else 0.05
	var steam: bool = look == "steam"
	if not steam and look != "diesel" and look != "truck" and look != "ferry" and look != "ship":
		return
	rec["puff"] = float(rec["puff"]) + delta * ((3.0 + speed * 1.5) if steam else 5.0) * (0.35 + effort)
	if float(rec["puff"]) < 1.0:
		return
	rec["puff"] = 0.0
	match look:
		"steam":
			var stack: Vector2 = {"steam_loco_b": Vector2(4.55, 4.3), "steam_tank_a": Vector2(3.25, 4.1)}.get(rec["list"][0][0], Vector2(5.35, 4.3))
			_smoke.emit(at + fwd * stack.x * scale + up * stack.y * scale, fwd * speed * 0.35 + Vector3(0, 2.2 + effort * 1.6, 0), 0.32 + 0.30 * effort, Color(0.86, 0.86, 0.87, 0.55).lerp(Color(0.20, 0.19, 0.18, 0.75), effort * 0.75), 2.6)
		"diesel": _smoke.emit(at + up * 4.2 * scale, fwd * speed * 0.3 + Vector3(0, 1.8, 0), 0.18, Color(0.16, 0.16, 0.17, 0.42 * effort), 1.3)
		"truck": _smoke.emit(at + fwd * 1.5 * scale + up * 2.6 * scale, Vector3(0, 0.8, 0), 0.07, Color(0.3, 0.3, 0.3, 0.30 * effort), 0.8)
		_: _smoke.emit(at + up * 16.0 * scale - fwd * 4.0 * scale, Vector3(0, 1.2, 0), 0.45, Color(0.30, 0.29, 0.28, 0.40), 3.4)


# ===== 다른 화면에서 쓰는 값 =====
func get_route_curve(route_id: String) -> LanePath:
	return lane(engine._find_route(route_id))


func curve_position(vehicle_id: String) -> float:
	return float(_seen[vehicle_id]["s"]) if _seen.has(vehicle_id) else 0.0


# 함께 타기 화면이 따라갈 자세: [자리, 앞, 위, 길이, 눈높이]
const TALL: Dictionary = {"rail": 0.95, "road": 0.72, "sea": 2.2, "air": 1.0, "hyperloop": 0.8}

func pose_of(vehicle_id: String) -> Array:
	if not _seen.has(vehicle_id):
		return []
	var rec: Dictionary = _seen[vehicle_id]
	return rec.get("pose", [rec["at"], Vector3.FORWARD, Vector3.UP, 3.0, 1.0] if rec.has("at") else [])


func side_offset(vehicle_id: String) -> Vector3:
	for v: Dictionary in engine.state["vehicles"]:
		if v["id"] == vehicle_id and _seen.has(vehicle_id):
			var route: Dictionary = engine._find_route(v["route_id"])
			if route["mode"] != "rail":
				return Vector3.ZERO
			var lp: LanePath = lane(route)
			var s: float = _seen[vehicle_id]["s"]
			return lp.right(s) * world.tracks.side_at(route, lp, s, float(v["direction"]), func(k: int) -> int: return int((v["plats"] as Dictionary).get(route["halts"][k], 0)))
	return Vector3.ZERO


# 차량의 화면 위치(카메라 따라가기용)
func speed_of(id: String) -> float:
	return float((_seen.get(id, {}) as Dictionary).get("speed", 0.0))


func position_of(vehicle_id: String) -> Vector3:
	return (_seen.get(vehicle_id, {}) as Dictionary).get("at", Vector3.INF)


# 현재 열차 기관등이 향한 방향(+1 또는 -1)
func lamp_dir_of(vehicle_id: String) -> int:
	return int((_seen.get(vehicle_id, {}) as Dictionary).get("lamp_dir", 0))
