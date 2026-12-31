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
	var land: String = String(eng.state["config"].get("preset", "balanced"))
	var cold: bool = land == "arctic"
	var era: int = clampi(int(eng.state["era"]), 1, 5)
	var low: bool = world.low_detail()
	var used: Dictionary = {}         # 배가 다니는 길과 다리·역은 비켜 준다
	for r: Dictionary in eng.state["routes"]:
		if r["mode"] == "sea":
			for p: Vector2 in r["path"]:
				used[Vector2i(p)] = true
	var station_near: Dictionary = {}
	for st: Dictionary in eng.state["stations"]:
		var pad: int = 4 if st["kind"] == "airport" else 3
		for dy: int in range(-pad, pad + 1):
			for dx: int in range(-pad, pad + 1):
				station_near[Vector2i(int(st["x"]) + dx, int(st["y"]) + dy)] = true
	var spot_idx: int = 0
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
					var boat_era: int = clampi(era, 1, 4)
					var big: bool = _open_sea(p, used, 4) and rng.randf() < 0.45
					var pool: Array = ((BIG if big else SMALL)[boat_era] as Array).filter(func(id: String) -> bool: return ModelLib.names().has(id))
					if pool.is_empty():
						pool = ["sailboat_a"]
					_spots.append({"kind": "boat", "id": pool[rng.randi() % pool.size()], "at": Vector3(c.x, 0.0, c.z), "r": rng.randf_range(9.0, 13.0) if big else rng.randf_range(2.0, 4.2), "u": rng.randf() * TAU, "way": 1.0 if rng.randf() < 0.5 else -1.0, "big": big})
				elif not low or (cx + cy) % 4 == 0:
					if _open_sea(p, used, 3) and roll < 0.80 and ModelLib.names().has("whale_a"):
						_spots.append({"kind": "whale", "at": Vector3(c.x, 0.0, c.z), "r": rng.randf_range(7.0, 11.0), "u": rng.randf() * TAU, "way": 1.0 if rng.randf() < 0.5 else -1.0})
					elif not cold and roll < 0.94 and ModelLib.names().has("dolphin_a"):
						_spots.append({"kind": "dolphin", "at": Vector3(c.x, 0.0, c.z), "r": rng.randf_range(2.4, 4.0), "n": rng.randi_range(2, 3), "u": rng.randf() * TAU, "way": 1.0 if rng.randf() < 0.5 else -1.0})
			elif terr == "coast":
				_spots.append({"kind": "gulls", "at": Vector3(c.x, 0.0, c.z), "n": rng.randi_range(4, 8), "u": rng.randf() * TAU, "seed": rng.randi() % 1000})
			elif terr == "grass" and roll < 0.28:
				spot_idx += 1
				if not low or spot_idx % 4 == 1:
					_herd(p, rng, herds)
			elif terr == "grass" and roll > 0.98:
				_spots.append({"kind": "balloon", "at": Vector3(c.x, world.sample_height(c.x, c.z) + 15.0, c.z), "u": rng.randf() * TAU})
	for id: String in herds:
		ModelPlacer.place(_pasture, id, herds[id], [], 52.0 if low else 90.0)
	_scout_sea_props(eng, used, station_near, cold, era, low)


func _open_sea(p: Vector2i, used: Dictionary, reach: int = 2) -> bool:
	for dy: int in range(-reach, reach + 1):
		for dx: int in range(-reach, reach + 1):
			var q: Vector2i = p + Vector2i(dx, dy)
			if not world.on_map(Vector2(q)) or world.engine.tile_at(q)["terrain"] != "water" or used.has(q) or world._occupied(q.x, q.y):
				return false
	return true


# 물가와 바다에 부두·마리나·해변·양식장·방파제·암초 등대·부표·시추대·해상풍력·빙산·물새를 씨앗으로 놓는다
func _scout_sea_props(eng: TycoonEngine, used: Dictionary, port_near: Dictionary, cold: bool, era: int, low: bool) -> void:
	var w: int = world._grid_w
	var h: int = world._grid_h
	var map_seed: int = int(eng.state["config"]["seed"])
	var props: Dictionary = {}
	var taken: Dictionary = {}
	var step: int = 10
	var water_bird_idx: int = 0
	for ry: int in range(1, (h - 2) / step):
		for rx: int in range(1, (w - 2) / step):
			var rng := RandomNumberGenerator.new()
			rng.seed = hash([map_seed, rx, ry, "sea_prop"])
			var x0: int = rx * step
			var y0: int = ry * step
			# 1) 이 구역에서 해안선(물 칸 + 이웃 해안 칸) 후보 하나를 결정적으로 고른다
			var shore_pair: Array = []
			var off_water := Vector2i(-1, -1)
			var deep_water := Vector2i(-1, -1)
			for oy: int in range(step):
				for ox: int in range(step):
					var p := Vector2i(x0 + ox, y0 + oy)
					if not world.on_map(Vector2(p)) or used.has(p) or port_near.has(p) or taken.has(p) or world._occupied(p.x, p.y):
						continue
					var terr: String = String(eng.tile_at(p)["terrain"])
					if terr != "water":
						continue
					if shore_pair.is_empty():
						for d: Vector2i in SmartPathfinder.DIRS:
							var q: Vector2i = p + d
							if not world.on_map(Vector2(q)) or port_near.has(q) or taken.has(q) or world._occupied(q.x, q.y):
								continue
							var qt: Dictionary = eng.tile_at(q)
							if String(qt["terrain"]) == "coast" and world._country_at(q.x, q.y, qt) == "":
								var sea_front: Vector2i = p - d
								if world.on_map(Vector2(sea_front)) and String(eng.tile_at(sea_front)["terrain"]) == "water" and not used.has(sea_front) and not world._occupied(sea_front.x, sea_front.y):
									shore_pair = [p, q, -d]  # [물 칸, 해안 칸, 바다 쪽 방향]
									break
					if off_water.x < 0 and _open_sea(p, used, 1):
						# 육지에서 1~2칸 떨어진 연안 수역
						var near_land: bool = false
						for d2: Vector2i in SmartPathfinder.DIRS:
							var q2: Vector2i = p + d2 * 2
							if world.on_map(Vector2(q2)) and String(eng.tile_at(q2)["terrain"]) != "water":
								near_land = true
								break
						if near_land:
							off_water = p
					if deep_water.x < 0 and _open_sea(p, used, 3):
						deep_water = p
			# 2) 해안선 소품: 나무 부두, 요트 마리나, 해변, 백조·오리
			if not shore_pair.is_empty():
				var wp: Vector2i = shore_pair[0]
				var cp: Vector2i = shore_pair[1]
				var sd: Vector2i = shore_pair[2]
				var face := Vector3(sd.x, 0, sd.y)
				var wc: Vector3 = world.tile_center(wp.x, wp.y)
				var cc: Vector3 = world.tile_center(cp.x, cp.y)
				var ch: float = world.sample_height(cc.x, cc.z)
				var roll: float = rng.randf()
				if roll < 0.24 and ch > 0.14:
					taken[wp] = true
					taken[cp] = true
					(props.get_or_add("pier_wood_a", []) as Array).append(Transform3D(Basis.looking_at(face, Vector3.UP).scaled(Vector3.ONE * 0.25), Vector3(wc.x, 0.0, wc.z) - face * 0.55))
				elif roll < 0.42 and era >= 2:
					taken[wp] = true
					taken[cp] = true
					(props.get_or_add("marina_a", []) as Array).append(Transform3D(Basis.looking_at(face, Vector3.UP).scaled(Vector3.ONE * 0.25), Vector3(wc.x, 0.0, wc.z) + face * 0.2))
				elif roll < 0.64 and not cold and ch > 0.12 and ch < 0.68:
					taken[cp] = true
					(props.get_or_add("beach_a", []) as Array).append(Transform3D(Basis.looking_at(face, Vector3.UP).scaled(Vector3.ONE * 0.25), Vector3(cc.x, maxf(0.05, ch - 0.08), cc.z)))
				elif not cold and roll < 0.88:
					water_bird_idx += 1
					if not low or water_bird_idx % 4 == 1:
						var kind: String = "swan" if roll < 0.76 else "duck"
						if ModelLib.names().has(kind + "_a"):
							_spots.append({"kind": kind, "at": Vector3(wc.x, 0.0, wc.z) + face * 0.8, "r": rng.randf_range(0.7, 1.3), "n": rng.randi_range(2, 4), "u": rng.randf() * TAU, "way": 1.0 if rng.randf() < 0.5 else -1.0})
			# 3) 연안 수역 소품: 양식장, 방파제, 암초 등대, 항로 부표, 북극 빙산
			if off_water.x >= 0 and not taken.has(off_water):
				var oc: Vector3 = world.tile_center(off_water.x, off_water.y)
				var oroll: float = rng.randf()
				var rot: float = rng.randf() * TAU
				if cold and oroll < 0.42:
					taken[off_water] = true
					(props.get_or_add("iceberg_a", []) as Array).append(Transform3D(Basis(Vector3.UP, rot).scaled(Vector3.ONE * 0.25), Vector3(oc.x, 0.0, oc.z)))
				elif not cold and oroll < 0.20:
					taken[off_water] = true
					(props.get_or_add("fishfarm_a", []) as Array).append(Transform3D(Basis(Vector3.UP, rot).scaled(Vector3.ONE * 0.25), Vector3(oc.x, 0.0, oc.z)))
				elif oroll < 0.34:
					taken[off_water] = true
					(props.get_or_add("breakwater_a", []) as Array).append(Transform3D(Basis(Vector3.UP, rot).scaled(Vector3.ONE * 0.25), Vector3(oc.x, 0.0, oc.z)))
				elif oroll < 0.40:
					taken[off_water] = true
					(props.get_or_add("lighthouse_b", []) as Array).append(Transform3D(Basis(Vector3.UP, rot).scaled(Vector3.ONE * 0.25), Vector3(oc.x, 0.0, oc.z)))
				elif oroll < 0.62:
					taken[off_water] = true
					var side := Vector3(cos(rot), 0.0, sin(rot)) * 1.4
					(props.get_or_add("buoy_red_a", []) as Array).append(Transform3D(Basis(Vector3.UP, rot).scaled(Vector3.ONE * 0.25), Vector3(oc.x, 0.0, oc.z) + side))
					(props.get_or_add("buoy_green_a", []) as Array).append(Transform3D(Basis(Vector3.UP, rot).scaled(Vector3.ONE * 0.25), Vector3(oc.x, 0.0, oc.z) - side))
			# 4) 먼바다 소품: 북극 쌍봉 빙산, 해상 시추대(1975+), 해상 풍력(2020+, 날개 회전)
			if deep_water.x >= 0 and not taken.has(deep_water):
				var dc: Vector3 = world.tile_center(deep_water.x, deep_water.y)
				var droll: float = rng.randf()
				var drot: float = rng.randf() * TAU
				if cold and droll < 0.30:
					taken[deep_water] = true
					(props.get_or_add("iceberg_b", []) as Array).append(Transform3D(Basis(Vector3.UP, drot).scaled(Vector3.ONE * 0.25), Vector3(dc.x, 0.0, dc.z)))
				elif era >= 4 and droll < 0.26:
					# 해상 풍력 단지는 2~3기가 나란히 서서 바람을 맞는다(Spinner가 offshore_rotor_a를 자동으로 붙인다)
					var wind_dir: float = 0.55
					for k: int in range(3):
						var wp2 := deep_water + Vector2i(k * 3 - 3, (k % 2) * 2)
						if _open_sea(wp2, used, 1) and not taken.has(wp2):
							taken[wp2] = true
							var wc2: Vector3 = world.tile_center(wp2.x, wp2.y)
							(props.get_or_add("offshore_wind_a", []) as Array).append(Transform3D(Basis(Vector3.UP, wind_dir).scaled(Vector3.ONE * 0.25), Vector3(wc2.x, 0.0, wc2.z)))
				elif era >= 2 and droll > 0.88:
					taken[deep_water] = true
					(props.get_or_add("oilrig_a", []) as Array).append(Transform3D(Basis(Vector3.UP, drot).scaled(Vector3.ONE * 0.25), Vector3(dc.x, 0.0, dc.z)))
	# 같은 모형은 MultiMesh로 묶어 한 번에 배치. 휴대폰 화질에서는 4분의 1로 줄이고 먼 곳을 그리지 않는다
	for id: String in props:
		var list: Array = props[id]
		if low:
			var reduced: Array = []
			for i: int in range(0, list.size(), 4):
				reduced.append(list[i])
			list = reduced
		if list.is_empty():
			continue
		var small: bool = id in ["buoy_red_a", "buoy_green_a"]
		var tall: bool = id in ["lighthouse_b", "oilrig_a", "offshore_wind_a", "iceberg_a", "iceberg_b"]
		var far: float = (58.0 if small else (120.0 if tall else 85.0)) if low else (110.0 if small else (240.0 if tall else 170.0))
		ModelPlacer.place(_pasture, id, list, [], far, not small)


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
	var sig: int = hash([world.engine.state["config"]["seed"], world.engine.state["config"].get("preset", ""), int(world.engine.state["era"]), world._detail, world.engine.infra_version, world.shape_version])
	if sig != _sig:
		_sig = sig
		_scout()
	_t += minf(delta, 0.05)
	# 웹은 자리표를 보낼 때마다 메모리를 새로 쓰므로 두 화면에 한 번만 보낸다
	_skip = not _skip
	if _skip and OS.has_feature("web"):
		return
	var eye: Vector3 = cam.global_position
	var reach: float = REACH * (0.55 if world.low_detail() else 1.0)
	var put: Dictionary = {}
	for s: Dictionary in _spots:
		var at: Vector3 = s["at"]
		var d: float = eye.distance_to(at)
		if d > (reach * 2.0 if s["kind"] == "balloon" else reach):
			continue
		match String(s["kind"]):
			"boat":
				var u: float = float(s["u"]) + _t * (0.018 if s["big"] else 0.05) * float(s["way"])
				var fwd := Vector3(-sin(u), 0, cos(u)) * float(s["way"])
				var up := Vector3(sin(_t * 0.9 + u) * 0.05, 1, cos(_t * 0.7 + u) * 0.05).normalized()
				_put(put, s["id"], Transform3D(Basis.looking_at(fwd, up).scaled(Vector3.ONE * float(TIGHT.get(s["id"], 0.25))), at + Vector3(cos(u), 0, sin(u)) * float(s["r"]) + Vector3(0, sin(_t * 1.1 + u) * 0.02, 0)))
			"dolphin":
				for i: int in range(int(s["n"])):
					var u: float = float(s["u"]) + _t * 0.14 * float(s["way"]) + float(i) * 0.75
					var r: float = float(s["r"]) + float(i) * 0.45
					var fwd := Vector3(-sin(u), 0, cos(u)) * float(s["way"])
					var leap: float = maxf(-0.18, sin(_t * 1.8 + float(i) * 1.9) * 0.22)
					_put(put, "dolphin_a", Transform3D(Basis.looking_at(fwd, Vector3.UP).scaled(Vector3.ONE * 0.25), at + Vector3(cos(u) * r, leap, sin(u) * r)))
			"whale":
				var u: float = float(s["u"]) + _t * 0.015 * float(s["way"])
				var fwd := Vector3(-sin(u), 0, cos(u)) * float(s["way"])
				var rise: float = sin(_t * 0.45 + float(s["u"])) * 0.16 - 0.04
				_put(put, "whale_a", Transform3D(Basis.looking_at(fwd, Vector3.UP).scaled(Vector3.ONE * 0.25), at + Vector3(cos(u), 0, sin(u)) * float(s["r"]) + Vector3(0, rise, 0)))
			"swan", "duck":
				var id: String = String(s["kind"]) + "_a"
				for i: int in range(int(s["n"])):
					var u: float = float(s["u"]) + _t * (0.08 if s["kind"] == "swan" else 0.11) * float(s["way"]) + float(i) * (TAU / float(s["n"]))
					var r: float = float(s["r"]) + 0.18 * sin(float(i) * 2.1)
					var fwd := Vector3(-sin(u), 0, cos(u)) * float(s["way"])
					_put(put, id, Transform3D(Basis.looking_at(fwd, Vector3.UP).scaled(Vector3.ONE * 0.25), at + Vector3(cos(u) * r, sin(_t * 1.4 + float(i)) * 0.015, sin(u) * r)))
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
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if id.begins_with("gull") or id in ["dolphin_a", "swan_a", "duck_a"] else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		add_child(node)
		_nodes.append(node)
		_sets[id] = mm
	(put.get_or_add(id, []) as Array).append(at)
