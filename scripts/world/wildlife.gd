class_name Wildlife
extends Node3D

# 들과 바다의 움직임: 바닷가를 도는 갈매기, 천천히 도는 돛단배와 고깃배, 풀밭의 소와 양, 하늘의 열기구.
# 보기만 하는 것이라 게임 규칙과는 상관없다. 카메라 가까이만 움직인다.

const REACH: float = 170.0
# 시대마다 다른 배. 큰 배는 사방 네 칸이 바다인 곳에서만 넓게 돈다
const SMALL: Dictionary = {1: ["sailboat_a", "fishboat_a", "rowboat_a", "trawler_a"], 2: ["sailboat_a", "yacht_a", "fishboat_a", "trawler_a", "rowers_a"], 3: ["yacht_a", "yacht_b", "trawler_a", "sailboat_a", "rowers_a"], 4: ["yacht_a", "yacht_b", "yacht_b", "sailboat_a", "trawler_a"]}
const BIG: Dictionary = {1: ["steamer_a", "oldship_a", "tug_a"], 2: ["tug_a", "barge_a", "steamer_a"], 3: ["cruise_a", "barge_a", "tug_a"], 4: ["cruise_a", "barge_a", "oldship_a"]}
const TIGHT: Dictionary = {"cruise_a": 0.12, "barge_a": 0.18, "steamer_a": 0.18, "oldship_a": 0.18, "tug_a": 0.20}   # 우리 회사 배와 같은 비율로 줄인다
const CELL: int = 9               # 이만한 칸마다 하나씩 살펴본다

var world: WorldBuilder3D
var _spots: Array = []            # {kind, at, seed, …}
var _nodes: Array[Node] = []
var _sets: Dictionary = {}
var _t: float = 0.0
var _sig: int = 0
var _pasture: Node3D             # 풀 뜯는 가축. 제자리에 있으므로 한 번만 놓는다
var _skip: bool = false


func setup(wb: WorldBuilder3D) -> void:
	world = wb


func clear() -> void:
	_spots.clear()
	_sig = 0
	if _pasture != null:
		_pasture.queue_free()
		_pasture = null
	for node: Node in _nodes:
		node.queue_free()
	_nodes.clear()
	_sets.clear()


# 땅의 생김새에서 자리를 정한다. 같은 지도면 언제나 같은 자리다
func _scout() -> void:
	_spots.clear()
	if _pasture != null:
		_pasture.queue_free()
	_pasture = Node3D.new()
	add_child(_pasture)
	var herds: Dictionary = {}
	var eng: TycoonEngine = world.engine
	var w: int = world._grid_w
	var h: int = world._grid_h
	var used: Dictionary = {}         # 배가 다니는 길은 비켜 준다
	for r: Dictionary in eng.state["routes"]:
		if r["mode"] == "sea":
			for p: Vector2 in r["path"]:
				used[Vector2i(p)] = true
	for cy: int in range(h / CELL):
		for cx: int in range(w / CELL):
			var rng := RandomNumberGenerator.new()
			rng.seed = hash([eng.state["config"]["seed"], cx, cy, "life"])
			var p := Vector2i(cx * CELL + rng.randi_range(2, CELL - 3), cy * CELL + rng.randi_range(2, CELL - 3))
			var terr: String = eng.tile_at(p)["terrain"]
			var c: Vector3 = world.tile_center(p.x, p.y)
			var roll: float = rng.randf()
			if terr == "water" and _open_sea(p, used):
				if roll < 0.70:
					var era: int = clampi(int(eng.state["era"]), 1, 4)
					var big: bool = _open_sea(p, used, 4) and rng.randf() < 0.45
					var pool: Array = ((BIG if big else SMALL)[era] as Array).filter(func(id: String) -> bool: return ModelLib.names().has(id))
					if pool.is_empty():
						pool = ["sailboat_a"]
					_spots.append({"kind": "boat", "id": pool[rng.randi() % pool.size()], "at": Vector3(c.x, 0.0, c.z), "r": rng.randf_range(9.0, 13.0) if big else rng.randf_range(2.0, 4.2), "u": rng.randf() * TAU, "way": 1.0 if rng.randf() < 0.5 else -1.0, "big": big})
			elif terr == "coast":
				_spots.append({"kind": "gulls", "at": Vector3(c.x, 0.0, c.z), "n": rng.randi_range(4, 8), "u": rng.randf() * TAU, "seed": rng.randi() % 1000})
			elif terr == "grass" and roll < 0.28:
				_herd(p, rng, herds)
			elif terr == "grass" and roll > 0.98:
				_spots.append({"kind": "balloon", "at": Vector3(c.x, world.sample_height(c.x, c.z) + 15.0, c.z), "u": rng.randf() * TAU})
	for id: String in herds:
		ModelPlacer.place(_pasture, id, herds[id], [], 90.0)


func _open_sea(p: Vector2i, used: Dictionary, reach: int = 2) -> bool:
	for dy: int in range(-reach, reach + 1):
		for dx: int in range(-reach, reach + 1):
			var q: Vector2i = p + Vector2i(dx, dy)
			if not world.on_map(Vector2(q)) or world.engine.tile_at(q)["terrain"] != "water" or used.has(q):
				return false
	return true


func _herd(p: Vector2i, rng: RandomNumberGenerator, herds: Dictionary) -> void:
	var kind: Array = [["cow_a", "cow_b", "cow_a"], ["sheep_a", "sheep_a", "sheep_a"], ["horse_a", "horse_a", "horse_a"]][rng.randi() % 3]
	var c: Vector3 = world.tile_center(p.x, p.y)
	for _i: int in range(rng.randi_range(4, 9)):
		var a := Vector2(c.x + rng.randf_range(-3.4, 3.4), c.z + rng.randf_range(-3.4, 3.4))
		var g: Vector2i = world.world_to_grid(Vector3(a.x, 0, a.y))
		if not world.on_map(Vector2(g)) or world._occupied(g.x, g.y) or world.engine.tile_at(g)["terrain"] != "grass" or world._country_at(g.x, g.y, world.engine.tile_at(g)) != "":
			continue
		(herds.get_or_add("%s" % kind[rng.randi() % 3], []) as Array).append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * 0.25), Vector3(a.x, world.sample_height(a.x, a.y), a.y)))


func _process(delta: float) -> void:
	if world == null or world.engine == null or world.engine.state.is_empty() or Lands.world(world.engine) == "space":
		return
	var cam: Camera3D = get_viewport().get_camera_3d()
	if cam == null or not ModelLib.names().has("gull_a"):
		return
	var sig: int = hash([world.engine.state["config"]["seed"], world.engine.state["config"].get("preset", ""), world.engine.infra_version, world.shape_version])
	if sig != _sig:
		_sig = sig
		_scout()
	_t += minf(delta, 0.05)
	# 웹은 자리표를 보낼 때마다 메모리를 새로 쓰므로 두 화면에 한 번만 보낸다
	_skip = not _skip
	if _skip and OS.has_feature("web"):
		return
	var eye: Vector3 = cam.global_position
	var put: Dictionary = {}
	for s: Dictionary in _spots:
		var at: Vector3 = s["at"]
		var d: float = eye.distance_to(at)
		if d > (REACH * 2.0 if s["kind"] == "balloon" else REACH):
			continue
		match String(s["kind"]):
			"boat":
				var u: float = float(s["u"]) + _t * (0.018 if s["big"] else 0.05) * float(s["way"])
				var fwd := Vector3(-sin(u), 0, cos(u)) * float(s["way"])
				var up := Vector3(sin(_t * 0.9 + u) * 0.05, 1, cos(_t * 0.7 + u) * 0.05).normalized()
				_put(put, s["id"], Transform3D(Basis.looking_at(fwd, up).scaled(Vector3.ONE * float(TIGHT.get(s["id"], 0.25))), at + Vector3(cos(u), 0, sin(u)) * float(s["r"]) + Vector3(0, sin(_t * 1.1 + u) * 0.02, 0)))
			"gulls":
				for i: int in range(int(s["n"])):
					var k: float = float(i) * 1.7 + float(s["seed"])
					var u: float = float(s["u"]) + _t * (0.42 + 0.05 * sin(k)) + k
					var r: float = 2.6 + 1.7 * sin(k * 2.1) + 0.6 * sin(_t * 0.3 + k)
					var pos: Vector3 = at + Vector3(cos(u) * r, 3.2 + 0.9 * sin(k * 3.3) + 0.35 * sin(_t * 0.8 + k), sin(u) * r * 0.8)
					var fwd := Vector3(-sin(u), 0.12 * cos(_t * 0.8 + k), cos(u) * 0.8).normalized()
					# 몇 번 치고 한참 미끄러진다
					var beat: bool = fposmod(_t * 0.45 + k, 1.0) < 0.45 and fposmod(_t * 3.6 + k, 1.0) < 0.5
					var up: Vector3 = (Vector3.UP - Vector3(cos(u), 0, sin(u)) * 0.45).normalized()
					_put(put, "gull_b" if beat else "gull_a", Transform3D(Basis.looking_at(fwd, up).scaled(Vector3.ONE * 0.36), pos))
			"balloon":
				var u: float = float(s["u"]) + _t * 0.02
				_put(put, "balloon_a", Transform3D(Basis(Vector3.UP, u).scaled(Vector3.ONE * 0.25), at + Vector3(cos(u) * 6.0, sin(_t * 0.2) * 0.8, sin(u) * 6.0)))
	for id: String in _sets:
		var mm: MultiMesh = _sets[id]
		var list: Array = put.get(id, [])
		var n: int = mini(list.size(), mm.instance_count)
		for i: int in range(n):
			mm.set_instance_transform(i, list[i])
		mm.visible_instance_count = n


func _put(put: Dictionary, id: String, at: Transform3D) -> void:
	if not _sets.has(id):
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = ModelLib.mesh(id, 1 if OS.has_feature("web") or id.begins_with("gull") else 0)
		mm.instance_count = 40
		for i: int in range(40):
			mm.set_instance_color(i, Color.WHITE)
			mm.set_instance_custom_data(i, Color(0.55, 0.42, 0.34, float(i % 17) / 17.0))
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		node.material_override = ModelLib.instanced_material()
		node.custom_aabb = AABB(Vector3(-400, -5, -400), Vector3(800, 60, 800))
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if id.begins_with("gull") else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		add_child(node)
		_nodes.append(node)
		_sets[id] = mm
	(put.get_or_add(id, []) as Array).append(at)
