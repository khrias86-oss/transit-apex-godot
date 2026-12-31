class_name StreetLife
extends Node3D

# 도시의 숨결: 거리를 오가는 자동차와 걷는 사람들. 보기만 하는 것이라 게임 규칙과는 상관없다.
# 카메라 가까이의 도시 두 곳만 움직인다.

const REACH: float = 95.0
const CARS: Dictionary = {1: ["car_1950", "car_1950", "car_1950", "car_1950_pickup", "car_1950_van", "moto_a"], 2: ["car_1975", "car_1975", "car_1975", "car_1975_taxi", "car_1950_van", "car_1950_pickup", "moto_a"], 3: ["car_2000", "car_2000", "car_2000_suv", "car_2000_van", "car_1975_taxi", "car_1975", "moto_a"], 4: ["car_2020", "car_2020_ev", "car_2020", "car_2020_ev", "car_2000_suv", "car_2000_van", "car_1975_taxi", "moto_a"]}
const PAINTS: Array = ["#7f1d1d", "#1e3a5f", "#e7e5dc", "#1c1f22", "#6b7075", "#2f5d4a", "#b08d57", "#8fa7b5"]
const COATS: Array = ["#8a3b32", "#2e4a6b", "#c9b48a", "#3b3f46", "#5a7a56", "#a56a3a", "#6b4a78", "#d8d4c8"]
const SPACE_ACCENTS: Array = ["#c63d28", "#2d6896", "#c48a2a", "#2e7a68", "#6b4a8c", "#9da4b0"]
const CAR_SPEED: float = 2.7       # 시속 약 39km
const WALK_SPEED: float = 0.36     # 시속 약 5km

var world: WorldBuilder3D
var fleet: FleetView
var _towns: Dictionary = {}        # 도시 id → {cars, people, roads, sig}
var _nodes: Array[Node] = []
var _sets: Dictionary = {}         # 모형 → MultiMesh
var _t: float = 0.0
var _look_in: float = 0.0


func setup(wb: WorldBuilder3D) -> void:
	world = wb


func clear() -> void:
	_towns.clear()
	for node: Node in _nodes:
		node.queue_free()
	_nodes.clear()
	_sets.clear()
	PeopleModels.forget()


func _exit_tree() -> void:
	_sets.clear()
	PeopleModels.forget()


func _process(delta: float) -> void:
	if world == null or world.engine == null or world.engine.state.is_empty():
		return
	var cam: Camera3D = get_viewport().get_camera_3d()
	if cam == null:
		return
	_look_in -= delta
	if _look_in <= 0.0:
		_look_in = 0.7
		_choose_towns(cam)
	var pace: float = clampf(float(world.engine.state["speed"]), 0.0, 2.0) * minf(delta, 0.05)
	_t += pace
	var put: Dictionary = {}
	for id: String in _towns:
		_drive(_towns[id], pace, put)
	for id: String in _sets:
		var mm: MultiMesh = _sets[id]
		var list: Array = put.get(id, [])
		var n: int = mini(list.size(), mm.instance_count)
		for i: int in range(n):
			mm.set_instance_transform(i, list[i][0])
			mm.set_instance_custom_data(i, list[i][1])
		mm.visible_instance_count = n


func _choose_towns(cam: Camera3D) -> void:
	var near: Array = []
	for town: Dictionary in world.engine.state["towns"]:
		var c: Vector3 = world.tile_center(town["x"], town["y"])
		var d: float = cam.global_position.distance_to(c)
		if d < REACH + 30.0 and (town.get("roads", []) as Array).size() > 3:
			near.append([d, town])
	near.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var keep: Dictionary = {}
	for e: Array in near.slice(0, 2):
		var town: Dictionary = e[1]
		var sig: int = hash([town["roads"], world.engine.state["era"], world.engine.infra_version, Lands.world(world.engine)])
		if not _towns.has(town["id"]) or _towns[town["id"]]["sig"] != sig:
			_towns[town["id"]] = _populate(town, sig, _towns.get(town["id"], {}))
		keep[town["id"]] = true
	for id: String in _towns.keys():
		if not keep.has(id):
			_towns.erase(id)


func _populate(town: Dictionary, sig: int, old: Dictionary) -> Dictionary:
	var w: int = world._grid_w
	var tiles: Array = []
	for r: Variant in town["roads"]:
		var p := Vector2i(int(r) % w, int(r) / w)
		if world.engine.tile_at(p)["station_id"] == "" and _exits(p) != 0:
			tiles.append(p)
	var out: Dictionary = {"sig": sig, "cars": [], "people": []}
	var through: Array = tiles.filter(func(p: Vector2i) -> bool: return _dirs(p).size() > 1)
	if not through.is_empty():
		tiles = through
	if tiles.is_empty():
		return out
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([town["id"], tiles.size()])
	var light: float = 0.5 if OS.has_feature("web") else 1.0
	var space: bool = Lands.world(world.engine) == "space"
	var era: int = clampi(int(world.engine.state["era"]), 1, 5)
	var kinds: Array = [] if space else CARS[clampi(era, 1, 4)]
	var people_pool: Array = PeopleModels.pool_for(era, space)
	var coat_palette: Array = SPACE_ACCENTS if space else COATS
	# 길이 바뀌어도 달리던 차와 사람은 그 자리에서 계속 간다(시대·행성이 바뀌면 새 옷차림으로 교체)
	var used: Dictionary = {}
	for kind: String in ["cars", "people"]:
		var allowed: Array = kinds if kind == "cars" else people_pool
		for a: Dictionary in old.get(kind, []):
			if tiles.has(a["tile"]) and _dirs(a["tile"]).has(a["out"]) and allowed.has(a["model"]):
				out[kind].append(a)
				used[[a["tile"], a["in"]]] = true
	if not space:
		for i: int in range(int(minf(tiles.size() * 0.85, 100.0) * light) - (out["cars"] as Array).size()):
			var fresh: Dictionary = _agent(rng, tiles, kinds[rng.randi() % kinds.size()], Color(PAINTS[rng.randi() % PAINTS.size()]), 1.0, 0.56, CAR_SPEED * rng.randf_range(0.8, 1.15))
			if not used.has([fresh["tile"], fresh["in"]]):
				used[[fresh["tile"], fresh["in"]]] = true
				out["cars"].append(fresh)
	var want_people: int = int(minf(tiles.size() * (0.9 if space else 1.6), 48.0 if space else 110.0) * light)
	for i: int in range(want_people - (out["people"] as Array).size()):
		out["people"].append(_agent(rng, tiles, people_pool[rng.randi() % people_pool.size()], Color(coat_palette[rng.randi() % coat_palette.size()]), 1.0 if rng.randf() < 0.5 else -1.0, rng.randf_range(1.42, 1.86), WALK_SPEED * rng.randf_range(0.75, 1.25)))
	return out


# side: 1이면 진행 방향 오른쪽, -1이면 왼쪽. off: 길 가운데에서 떨어진 거리
func _agent(rng: RandomNumberGenerator, tiles: Array, model: String, tint: Color, side: float, off: float, speed: float) -> Dictionary:
	var p: Vector2i = tiles[rng.randi() % tiles.size()]
	var from: Array = _dirs(p)
	var out_dir: Vector2i = from[rng.randi() % from.size()]
	tint = tint.srgb_to_linear()
	tint.a = rng.randf()
	var a: Dictionary = {"tile": p, "in": out_dir, "out": out_dir, "u": rng.randf(), "model": model, "tint": tint, "off": off * side, "speed": speed, "v": speed, "phase": rng.randf() * TAU, "rng": rng.randi()}
	if not from.has(-out_dir):
		a["in"] = -(from[(from.find(out_dir) + 1) % from.size()] as Vector2i)
	return a


func _exits(p: Vector2i) -> int:
	var m: int = 0
	for i: int in range(4):
		var q: Vector2i = p + SmartPathfinder.DIRS[i]
		if world.on_map(Vector2(q)):
			var t: Dictionary = world.engine.tile_at(q)
			if t.get("lot", "") == "road" and t["station_id"] == "":
				m |= 1 << i
	return m


func _dirs(p: Vector2i) -> Array:
	var m: int = _exits(p)
	var out: Array = []
	for i: int in range(4):
		if (m >> i) & 1:
			out.append(SmartPathfinder.DIRS[i])
	return out


func _drive(town: Dictionary, dt: float, put: Dictionary) -> void:
	# 같은 칸, 같은 방향으로 가는 차끼리 간격을 지킨다
	var lanes: Dictionary = {}
	var exits: Dictionary = {}     # 같은 쪽으로 나가는 차끼리는 한 줄로 합쳐진다
	for a: Dictionary in town["cars"]:
		(lanes.get_or_add([a["tile"], a["in"]], []) as Array).append(a)
		(exits.get_or_add([a["tile"], a["out"]], []) as Array).append(a)
	var buses: Array = _buses()
	for a: Dictionary in town["cars"]:
		var room: float = 9.0
		for b: Dictionary in lanes[[a["tile"], a["in"]]]:
			if b != a and float(b["u"]) > float(a["u"]):
				room = minf(room, (float(b["u"]) - float(a["u"])) * 4.0)
		if float(a["u"]) > 0.3:
			for b: Dictionary in exits[[a["tile"], a["out"]]]:
				if b["in"] != a["in"] and (float(b["u"]) > float(a["u"]) or (b["u"] == a["u"] and int(b["rng"]) > int(a["rng"]))):
					room = minf(room, (float(b["u"]) - float(a["u"])) * 4.0)
		var next: Vector2i = (a["tile"] as Vector2i) + (a["out"] as Vector2i)
		for b: Dictionary in lanes.get([next, a["out"]], []):
			room = minf(room, (1.0 - float(a["u"]) + float(b["u"])) * 4.0)
		# 네거리 신호: 8초마다 바뀐다. 이미 들어선 차는 지나간다
		if float(a["u"]) < 0.93 and _is_cross(next) and not _green(next, a["out"]):
			room = minf(room, (0.95 - float(a["u"])) * 4.0 + 1.35)
		# 빠져나갈 자리가 있을 때만 네거리와 막다른 길에 들어선다(안에서 엉켜 멈추지 않게)
		if float(a["u"]) < 0.95:
			var full: bool = false
			if _dirs(next).size() <= 1:
				full = not (lanes.get([next, a["out"]], []) as Array).is_empty()
			elif _is_cross(next):
				var way: Vector2i = _plan(a)
				for b: Dictionary in lanes.get([next + way, way], []):
					full = full or float(b["u"]) < 0.36
				for d: Vector2i in SmartPathfinder.DIRS:
					for b: Dictionary in lanes.get([next, d], []):
						full = full or (d != a["out"] and float(b["u"]) < 0.8)
			if full:
				room = minf(room, (0.95 - float(a["u"])) * 4.0 + 1.35)
		if a.has("at"):
			var f: Vector3 = a["fwd"]
			for b: Vector3 in buses:
				var d: Vector3 = b - (a["at"] as Vector3)
				d.y = 0.0
				var ahead: float = d.dot(f)
				if ahead > 0.0 and ahead < 5.0 and absf(d.dot(f.cross(Vector3.UP))) < 0.5:
					room = minf(room, ahead - 1.0)
		# 서로 기다리다 엉키면 한 대가 먼저 나간다
		a["wait"] = float(a.get("wait", 0.0)) + dt if float(a["v"]) < 0.04 else (0.0 if float(a["v"]) > 1.2 else float(a.get("wait", 0.0)))
		if float(a["wait"]) > 22.0 + float(int(a["rng"]) % 9):
			room = maxf(room, 2.2)
		var want: float = float(a["speed"]) * clampf((room - 1.35) / 1.6, 0.0, 1.0)
		if a["in"] != a["out"]:
			want *= 0.6
		a["v"] = move_toward(float(a["v"]), want, dt * (5.0 if want < float(a["v"]) else 2.2))
		_step(a, float(a["v"]) * dt, put, 0.0)
	for a: Dictionary in town["people"]:
		_step(a, float(a["speed"]) * dt, put, absf(sin(_t * 7.0 + float(a["phase"]))) * 0.012)


# 다음 칸에서 나갈 쪽. 들어서기 전에 미리 정해 둔다
func _plan(a: Dictionary, arrived: bool = false) -> Vector2i:
	var din: Vector2i = a["in"] if arrived else a["out"]
	var at: Vector2i = (a["tile"] as Vector2i) + (Vector2i.ZERO if arrived else din)
	var fresh: Array = _dirs(at).filter(func(d: Vector2i) -> bool: return d != -din)
	if fresh.is_empty():
		return -din
	# 막다른 골목에는 되도록 들어가지 않는다(정류장이 많아 길이 막힌다)
	var open: Array = fresh.filter(func(d: Vector2i) -> bool: return _dirs(at + d).size() > 1)
	if not open.is_empty():
		fresh = open
	return fresh[absi(hash([a["rng"], at])) % fresh.size()]


func _is_cross(p: Vector2i) -> bool:
	var m: int = _exits(p)
	return (m & 1) + ((m >> 1) & 1) + ((m >> 2) & 1) + ((m >> 3) & 1) >= 3


func _green(p: Vector2i, d: Vector2i) -> bool:
	var beat: float = fposmod(_t + float(absi(hash(p)) % 16), 16.0)
	return beat < 6.8 if d.x != 0 else (beat > 8.0 and beat < 14.8)


func _buses() -> Array:
	var out: Array = []
	if fleet == null:
		return out
	for v: Dictionary in world.engine.state["vehicles"]:
		if v["mode"] == "road" and out.size() < 60:
			var p: Vector3 = fleet.position_of(v["id"])
			if p != Vector3.INF:
				out.append(p)
	return out


func _step(a: Dictionary, dist: float, put: Dictionary, bob: float) -> void:
	var din: Vector2i = a["in"]
	var dout: Vector2i = a["out"]
	var span: float = 4.0 if din == dout else (8.4 if din == -dout else 3.2)
	a["u"] = float(a["u"]) + dist / span
	if float(a["u"]) >= 1.0:
		a["u"] = float(a["u"]) - 1.0
		a["tile"] = (a["tile"] as Vector2i) + dout
		a["in"] = dout
		a["out"] = _plan(a, true)
		din = dout
		dout = a["out"]
	var t: Dictionary = world.engine.tile_at(a["tile"])
	var c: Vector3 = world.tile_center(t["x"], t["y"])
	c.y = world.road_y(t) + RoadView.LIFT
	var off: float = a["off"]
	var fi := Vector3(din.x, 0, din.y)
	var fo := Vector3(dout.x, 0, dout.y)
	var ri := Vector3(-fi.z, 0, fi.x) * off
	var ro := Vector3(-fo.z, 0, fo.x) * off
	var p0: Vector3 = c - fi * 2.0 + ri
	var p2: Vector3 = c + fo * 2.0 + ro
	var p1: Vector3 = (p0 + p2) * 0.5
	if din == -dout:
		p1 = c + fi * 2.0
	elif din != dout:
		p1 = c + ri + ro
	var u: float = a["u"]
	var at: Vector3 = p0.lerp(p1, u).lerp(p1.lerp(p2, u), u)
	var f: Vector3 = (p1 - p0).lerp(p2 - p1, u)
	if f.length_squared() < 0.0001:
		f = fi
	f = f.normalized()
	at.y += bob
	a["at"] = at
	a["fwd"] = f
	_ready_set(a["model"])
	(put.get_or_add(a["model"], []) as Array).append([Transform3D(Basis.looking_at(f, Vector3.UP).scaled(Vector3.ONE * 0.25), at), a["tint"]])


func _ready_set(id: String) -> void:
	if _sets.has(id):
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	var lod: int = 1 if OS.has_feature("web") else 0
	mm.mesh = PeopleModels.mesh(id, lod) if PeopleModels.has_model(id) else ModelLib.mesh(id, lod)
	mm.instance_count = 160
	for i: int in range(160):
		mm.set_instance_color(i, Color.WHITE)
	mm.visible_instance_count = 0
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = ModelLib.instanced_material()
	node.custom_aabb = AABB(Vector3(-400, -5, -400), Vector3(800, 30, 800))
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if id.begins_with("car") else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	_nodes.append(node)
	_sets[id] = mm
