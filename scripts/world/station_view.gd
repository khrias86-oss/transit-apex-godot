class_name StationView
extends Node3D

# 역·정류장·항구·공항. 철도역은 승강장을 역 길이만큼 이어 붙이고, 승강장 수만큼 옆으로 늘린다.

var world: WorldBuilder3D
var _sig: Dictionary = {}
var _nodes: Dictionary = {}
var _extra_yards: Dictionary = {}  # 역 id → 부속 소품(격납고·기중기·컨테이너)이 차지하는 세계 네모 목록


func setup(wb: WorldBuilder3D) -> void:
	world = wb


func clear() -> void:
	_crowd.clear()
	for c: Node in get_children():
		c.queue_free()
	_sig.clear()
	_nodes.clear()
	_extra_yards.clear()


func refresh() -> void:
	var alive: Dictionary = {}
	for st: Dictionary in world.engine.state["stations"]:
		var key: String = st["id"]
		alive[key] = true
		var axis: String = axis_of(st)
		var sig: int = hash([st["x"], st["y"], st["kind"], st["owner_id"], Traffic.platform_count(st), axis, BuildSystem.cells_of(st).size(), _stop_z(st), world.engine.state["era"], world.station_y(st), world._detail])
		if _sig.get(key, 0) == sig:
			continue
		_sig[key] = sig
		if _nodes.has(key):
			_nodes[key].queue_free()
		var root := Node3D.new()
		add_child(root)
		_nodes[key] = root
		_extra_yards[key] = []
		_build(root, st, axis)
		_crowd.erase(key)
		if st["kind"] in ["rail", "road"] and Lands.world(world.engine) != "space":
			_seat_people(key, root, st)
	for key: String in _nodes.keys():
		if not alive.has(key):
			_nodes[key].queue_free()
			_nodes.erase(key)
			_sig.erase(key)
			_crowd.erase(key)
			_extra_yards.erase(key)


# ===== 기다리는 사람들 =====
# 역에 쌓인 승객 수만큼 승강장에 사람이 선다. 차가 와서 태우면 줄어든다. 보기만 하는 것이라 규칙에는 영향이 없다.
const PEOPLE: Array = ["walker_a", "walker_b", "walker_d", "walker_e"]
const HEADS: int = 32            # 한 역에 가장 많이 서는 사람 수
const PAX_PER_HEAD: float = 5.0
var _crowd: Dictionary = {}      # 역 → {"sets": [MultiMeshInstance3D…], "shown": 실수, "heads": 사람 수}
var _wait: float = 0.0


func _seat_people(key: String, root: Node3D, st: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([key, "people"])
	var heads: int = HEADS if st["kind"] == "rail" else 12
	if OS.has_feature("web"):
		heads /= 2
	var spots: Array = []
	var long: float = float(BuildSystem.cells_of(st).size()) * 4.0
	var xs: Array = platform_xs(Traffic.platform_count(st))
	for i: int in range(heads):
		var p: Vector3
		if st["kind"] == "rail":
			var x: float = xs[i % xs.size()]
			# 가운데에 많이 몰리고, 선로 쪽 노란 줄 안으로는 들어가지 않는다
			p = Vector3(x + rng.randf_range(-0.30, 0.30), 1.35 * 0.25, clampf(rng.randfn(0.0, long * 0.22), -long * 0.44, long * 0.44))
		else:
			var s: float = 1.0 if i % 2 == 0 else -1.0
			p = Vector3(s * (1.52 + rng.randf_range(-0.12, 0.12)), 0.075, -s * _stop_z(st) + rng.randf_range(-0.8, 0.8))
		var turn: float = (PI * 0.5 if p.x > 0.0 else -PI * 0.5) + rng.randf_range(-0.9, 0.9)
		spots.append(Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * 0.25), p))
	var sets: Array = []
	for k: int in range(PEOPLE.size()):
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = ModelLib.mesh(PEOPLE[k], 1)
		var mine: Array = range(k, heads, PEOPLE.size())
		mm.instance_count = mine.size()
		for j: int in range(mine.size()):
			mm.set_instance_transform(j, spots[mine[j]])
			mm.set_instance_color(j, Color.WHITE)
			var c: Color = Color(StreetLife.COATS[rng.randi() % StreetLife.COATS.size()]).srgb_to_linear()
			c.a = rng.randf()
			mm.set_instance_custom_data(j, c)
		mm.visible_instance_count = 0
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		node.material_override = ModelLib.instanced_material()
		node.visibility_range_end = 90.0
		root.add_child(node)
		sets.append(node)
	_crowd[key] = {"sets": sets, "shown": 0.0, "heads": heads}


func _process(delta: float) -> void:
	_wait += delta
	if _wait < 0.25 or world == null or world.engine == null:
		return
	var dt: float = _wait
	_wait = 0.0
	for st: Dictionary in world.engine.state["stations"]:
		if not _crowd.has(st["id"]):
			continue
		var c: Dictionary = _crowd[st["id"]]
		var want: float = minf(float(c["heads"]), float((st["waiting"] as Dictionary).get("passengers", 0.0)) / PAX_PER_HEAD)
		# 한 사람씩 모이고, 탈 때는 조금 더 빨리 준다
		c["shown"] = move_toward(float(c["shown"]), want, dt * (3.0 if want > float(c["shown"]) else 9.0))
		var n: int = floori(float(c["shown"]))
		for k: int in range(PEOPLE.size()):
			var mm: MultiMesh = (c["sets"][k] as MultiMeshInstance3D).multimesh
			var now: int = mini(mm.instance_count, (n + PEOPLE.size() - 1 - k) / PEOPLE.size())
			if mm.visible_instance_count != now:
				mm.visible_instance_count = now


# 한 칸짜리 옛 역은 이어진 선로 방향을 따른다
func axis_of(st: Dictionary) -> String:
	if String(st.get("axis", "")) != "":
		return st["axis"]
	var field: String = "road_owner" if st["kind"] == "road" else "rail_owner"
	for d: Vector2i in [Vector2i(0, 1), Vector2i(0, -1)]:
		var q: Vector2i = Vector2i(st["x"], st["y"]) + d
		if world.on_map(Vector2(q)) and world.engine.tile_at(q)[field] != "":
			return "v"
	return "h"


static func _era_id(prefix: String, era: int) -> String:
	return "%s_%d" % [prefix, [1950, 1950, 1975, 2000, 2020, 2020][clampi(era, 0, 5)]]


func _build(root: Node3D, st: Dictionary, axis: String) -> void:
	var cells: Array = BuildSystem.cells_of(st)
	var mid := Vector2.ZERO
	for c: Vector2i in cells:
		mid += Vector2(c) / float(cells.size())
	root.position = world.tile_center(mid.x, mid.y)
	root.position.y = world.station_y(st)
	root.rotation.y = 0.0 if axis == "v" else PI * 0.5
	var era: int = int(world.engine.state["era"])
	var col: Color = world.engine.get_company(st["owner_id"]).get("color", Color("#8f1d1d"))
	match String(st["kind"]):
		"rail", "hyperloop": _rail(root, st, cells.size(), era, col)
		"road": _road(root, st, era, col)
		"port": _port(root, st, era, col)
		"airport": _airport(root, st["id"], axis, era, col)


func _put(root: Node3D, id: String, pos: Vector3, turn: float, col: Color, fit: float = 1.0, far: float = 0.0, shadow: bool = true) -> bool:
	if not ModelLib.names().has(id):
		return false
	# ModelPlacer는 부모 좌표계에서 놓는다
	ModelPlacer.place(root, id, [Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * 0.25 * fit), pos)], [col.srgb_to_linear()], far, shadow)
	return true


# 같은 모형을 역 단위로 MultiMesh 한 묶음에 모아 그리기 호출을 줄인다
func _place_group(root: Node3D, groups: Dictionary, col: Color, far: float, shadow: bool = true) -> void:
	var lin: Color = col.srgb_to_linear()
	for id: String in groups:
		if not ModelLib.names().has(id):
			continue
		var list: Array = groups[id]
		var tints: Array = []
		tints.resize(list.size())
		tints.fill(lin)
		ModelPlacer.place(root, id, list, tints, far, shadow)


# 역·항구·공항 옆 평평한 빈 땅인지 확인하고, 맞으면 바닥 높이에 맞춘 지역 좌표를 돌려준다
func _land_spot(root: Node3D, local_pos: Vector3, max_diff: float = 0.55, allow_coast: bool = false, taken: Dictionary = {}) -> Variant:
	var at: Vector3 = root.transform * local_pos
	var g: Vector2i = world.world_to_grid(at)
	if not world.on_map(Vector2(g)) or taken.has(g) or world._occupied(g.x, g.y):
		return null
	var terr: String = String(world.engine.tile_at(g)["terrain"])
	if terr == "water" or terr == "mountain" or (terr == "coast" and not allow_coast):
		return null
	var ground: float = world.sample_height(at.x, at.z)
	if ground < 0.25 or absf(ground - root.position.y) > max_diff:
		return null
	return Vector3(local_pos.x, ground - root.position.y, local_pos.z)


# 항구 앞 뱃길을 가리지 않는 물 칸인지 확인하고, 수면 높이(세계 y=0)의 지역 좌표를 돌려준다
func _water_spot(root: Node3D, local_pos: Vector3, sea_used: Dictionary, taken: Dictionary = {}) -> Variant:
	var at: Vector3 = root.transform * local_pos
	var g: Vector2i = world.world_to_grid(at)
	if not world.on_map(Vector2(g)) or taken.has(g) or sea_used.has(g) or world._occupied(g.x, g.y):
		return null
	if String(world.engine.tile_at(g)["terrain"]) != "water":
		return null
	return Vector3(local_pos.x, -root.position.y, local_pos.z)


func _sea_lane_tiles() -> Dictionary:
	var used: Dictionary = {}
	for r: Dictionary in world.engine.state["routes"]:
		if r["mode"] == "sea":
			for p: Vector2 in r["path"]:
				used[Vector2i(p)] = true
	return used


# 역 건물이 땅에서 차지하는 네모들(세계 좌표). 나무와 시골 풍경이 건물을 뚫고 자라지 않게 한다.
func yards() -> Array:
	var out: Array = []
	for st: Dictionary in world.engine.state["stations"]:
		if not _nodes.has(st["id"]):
			continue
		var r: Rect2
		match String(st["kind"]):
			"rail", "hyperloop":
				var bx: float = 3.6 if Traffic.platform_count(st) <= 4 else 6.6
				r = Rect2(-bx, -5.0, bx * 2.0 + 3.6, 10.0)   # 역 앞 광장까지
			"port": r = Rect2(-5.75, -5.2, 11.5, 7.0)
			"airport": r = Rect2(-10.0, -7.9, 20.0, 15.8)
			_: r = Rect2(-2.4, -1.8, 4.8, 3.6)
		var root: Node3D = _nodes[st["id"]]
		var a: Vector3 = root.transform * Vector3(r.position.x, 0, r.position.y)
		var b: Vector3 = root.transform * Vector3(r.end.x, 0, r.end.y)
		var box := Rect2(Vector2(minf(a.x, b.x), minf(a.z, b.z)), Vector2(absf(a.x - b.x), absf(a.z - b.z)))
		out.append(Rect2(box.position.snapped(Vector2.ONE * 0.01), box.size.snapped(Vector2.ONE * 0.01)))
		for extra: Rect2 in _extra_yards.get(st["id"], []):
			out.append(extra)
	return out


func _reserve_yard(st_id: String, root: Node3D, local_pos: Vector3, half_size: float) -> void:
	var at: Vector3 = root.transform * local_pos
	var box := Rect2(Vector2(at.x - half_size, at.z - half_size), Vector2.ONE * half_size * 2.0)
	(_extra_yards.get_or_add(st_id, []) as Array).append(Rect2(box.position.snapped(Vector2.ONE * 0.01), box.size.snapped(Vector2.ONE * 0.01)))


# 승강장 가운데 자리: 선로 0·1 바깥, 2·3과 4·5 사이
static func platform_xs(count: int) -> Array:
	var out: Array = [1.51]
	if count >= 2:
		out.append(-1.51)
	if count >= 5:
		out.append(4.55)
	if count >= 6:
		out.append(-4.55)
	return out


func _rail(root: Node3D, st: Dictionary, length: int, era: int, col: Color) -> void:
	var plats: Array = platform_xs(Traffic.platform_count(st))
	var seg: Array = []
	var roof: Array = []
	for x: float in plats:
		for i: int in range(length):
			var z: float = (float(i) - float(length - 1) * 0.5) * 4.0
			var t := Transform3D(Basis(Vector3.UP, 0.0 if x > 0.0 else PI).scaled(Vector3.ONE * 0.25), Vector3(x, 0, z))
			seg.append(t)
			if absf(z) <= float(length) * 1.5:
				roof.append(t)
	var tint: Array = []
	tint.resize(seg.size())
	tint.fill(col)
	if Lands.world(world.engine) == "space":
		ModelPlacer.place(root, "space_platform_seg", seg, tint)
	elif ModelLib.names().has("platform_seg"):
		ModelPlacer.place(root, "platform_seg", seg, tint)
		ModelPlacer.place(root, _era_id("canopy", era), roof, tint)
	else:
		_plain_platforms(root, plats, length, col)
	var bx: float = 3.6 if plats.size() <= 2 else 6.6
	if Lands.world(world.engine) == "space":
		_put(root, "colony_hub", Vector3(bx + 0.4, 0, 0), -PI * 0.5, col)
	elif not _put(root, _era_id("station", era), Vector3(bx, 0, 0), 0.0, col):
		_put(root, "b1950_townhall_a", Vector3(bx + 0.4, 0, 0), -PI * 0.5, col)
	if Lands.world(world.engine) != "space":
		_forecourt(root, bx, float(length) * 2.0, era, col, Traffic.platform_count(st))


# 역 앞과 선로 끝의 소품. 옆 칸에 다른 것이 있으면 놓지 않는다
func _forecourt(root: Node3D, bx: float, half: float, era: int, col: Color, tracks: int = 2) -> void:
	# 역 건물 반대편에서 가장 바깥 선로. 급수탑과 신호소는 그 너머에 선다
	var rim: float = 0.0
	for no: int in range(tracks):
		rim = minf(rim, TrackView.slot_offset(no))
	var front: float = bx + 2.15
	var items: Array = [["taxi_rank_a", Vector3(front + 0.1, 0, 1.4), PI * 0.5], ["bike_rack_a", Vector3(front, 0, -1.2), PI * 0.5], ["fountain_a" if hash(root.position) % 2 == 0 else "flower_bed_a", Vector3(front + 0.35, 0, -3.0), PI * 0.5], ["clock_post_a", Vector3(front - 0.2, 0, 0.1), PI * 0.5], ["flower_bed_a", Vector3(front, 0, 3.3), PI * 0.5]]
	if era <= 2:
		items.append(["newsstand_a", Vector3(front, 0, 4.4), PI * 0.5])
		items.append(["signal_box_a", Vector3(minf(-3.1, rim - 1.5), 0, half - 1.2), PI * 0.5])
	if era == 1:
		items.append(["water_crane_a", Vector3(minf(-2.35, rim - 0.75), 0, half - 0.2), PI * 0.5])
		items.append(["coal_stage_a", Vector3(minf(-3.3, rim - 1.5), 0, 1.2 - half), PI * 0.5])
	var low: bool = world.low_detail()
	var groups: Dictionary = {}
	var idx: int = 0
	for e: Array in items:
		var at: Vector3 = root.transform * (e[1] as Vector3)
		var g: Vector2i = world.world_to_grid(at)
		if not world.on_map(Vector2(g)) or world._occupied(g.x, g.y) or world.engine.tile_at(g)["terrain"] in ["water", "mountain", "coast"]:
			continue
		var ground: float = world.sample_height(at.x, at.z)
		if absf(ground - root.position.y) > 0.5:
			continue
		idx += 1
		if low and idx % 4 != 1:
			continue
		(groups.get_or_add(e[0], []) as Array).append(Transform3D(Basis(Vector3.UP, float(e[2])).scaled(Vector3.ONE * 0.25), Vector3(e[1].x, ground - root.position.y, e[1].z)))
	# 승강장 끝의 짐꾼과 짐수레
	if half >= 6.0 and not low:
		(groups.get_or_add("porter_a" if era <= 2 else "luggage_cart_a", []) as Array).append(Transform3D(Basis(Vector3.UP, 0.0).scaled(Vector3.ONE * 0.25), Vector3(1.75, 1.35 * 0.25, -half + 1.2)))
		(groups.get_or_add("luggage_cart_a", []) as Array).append(Transform3D(Basis(Vector3.UP, 0.4).scaled(Vector3.ONE * 0.25), Vector3(1.75, 1.35 * 0.25, half - 1.6)))
	_place_group(root, groups, col, 44.0 if low else 120.0)


# 역 모형이 아직 없을 때 쓰는 승강장
func _plain_platforms(root: Node3D, xs: Array, length: int, col: Color) -> void:
	var k := MeshKit.new(0)
	var half: float = float(length) * 8.0
	for x: float in xs:
		var m: float = x * 4.0
		k.paint(Color("#8d8a83"), 0.92, 0.0, 0.5).box(Vector3(4.2, 1.35, half * 2.0), Vector3(m, 0.675, 0), 0.05)
		for s: float in [-1.0, 1.0]:
			k.paint(Color("#c9c4b6"), 0.85, 0.0, 0.4).box(Vector3(0.35, 0.12, half * 2.0), Vector3(m + s * 1.98, 1.32, 0), 0.02)
			k.paint(Color("#c79a22"), 0.8, 0.0, 0.4).box(Vector3(0.3, 0.02, half * 2.0), Vector3(m + s * 1.55, 1.36, 0), 0.0)
		var n: int = maxi(2, length * 2)
		for i: int in range(n):
			var z: float = (float(i) + 0.5) / float(n) * half * 1.7 - half * 0.85
			k.iron().cyl(0.09, 3.1, Vector3(m, 2.9, z), "y", 10)
			k.glow(Color("#ffe2ae"), 0.9, true).box(Vector3(0.16, 0.08, 1.2), Vector3(m, 4.2, z + 2.0), 0.02)
			k.wood().box(Vector3(0.5, 0.06, 1.8), Vector3(m, 1.8, z + 3.0), 0.01)
		k.livery(1, 0.5).box(Vector3(4.0, 0.16, half * 1.75), Vector3(m, 4.55, 0), 0.04)
		k.paint(Color("#4a4d50"), 0.7, 0.2, 0.5).box(Vector3(4.3, 0.10, half * 1.75), Vector3(m, 4.68, 0), 0.03)
	var mi := MeshInstance3D.new()
	mi.mesh = k.commit()
	mi.scale = Vector3.ONE * 0.25
	mi.material_override = ModelLib.material().duplicate()
	(mi.material_override as ShaderMaterial).set_shader_parameter("livery_a", Vector3(col.r, col.g, col.b))
	root.add_child(mi)


# 네거리에 있는 정류장은 횡단보도를 비켜 옆 보도로 물러난다
func _stop_z(st: Dictionary) -> float:
	if st["kind"] != "road":
		return 0.0
	for d: Vector2i in ([Vector2i(1, 0), Vector2i(-1, 0)] if axis_of(st) == "v" else [Vector2i(0, 1), Vector2i(0, -1)]):
		var q: Vector2i = Vector2i(st["x"], st["y"]) + d
		if world.on_map(Vector2(q)) and world.engine.tile_at(q)["road_owner"] != "":
			return 2.35
	return 0.6


func _road(root: Node3D, st: Dictionary, era: int, col: Color) -> void:
	# 도시 손님이 없는 곳이면 트럭이 짐을 싣는 화물 터미널이다
	if (st.get("cover", {}) as Dictionary).is_empty():
		_put(root, "truck_dock_2000" if era >= 3 else "truck_dock_1950", Vector3(1.75, 0.03, 0.0), 0.0, col)
		return
	var id: String = "bus_stop_2000" if era >= 3 else "bus_stop_1950"
	for s: float in [1.0, -1.0]:
		_put(root, id, Vector3(s * 1.62, 0.05, -s * _stop_z(st)), 0.0 if s > 0.0 else PI, col)


func _port(root: Node3D, st: Dictionary, era: int, col: Color) -> void:
	# 물 쪽을 앞으로
	var sea := Vector2i(0, -1)
	for d: Vector2i in SmartPathfinder.DIRS:
		var q: Vector2i = Vector2i(st["x"], st["y"]) + d
		if world.on_map(Vector2(q)) and world.engine.tile_at(q)["terrain"] == "water":
			sea = d
	root.rotation.y = atan2(-float(sea.x), -float(sea.y))
	_put(root, "port_1975" if era >= 2 else "port_1950", Vector3.ZERO, 0.0, col, 0.8)
	var low: bool = world.low_detail()
	var groups: Dictionary = {}
	var water_groups: Dictionary = {}
	var quay_items: Array = [
		["bollard_row_a", Vector3(1.5 if era >= 2 else 0.0, 0.24, -16.4), 0.0],
	]
	if era >= 2:
		quay_items.append_array([
			["container_stack_a", Vector3(-19.5, 0.24, -9.0), 0.0],
			["reach_truck_a", Vector3(18.5, 0.24, -8.5), 2.4],
			["forklift_a", Vector3(20.5, 0.24, -4.0), 0.6],
		])
	else:
		quay_items.append_array([
			["barrel_stack_a", Vector3(-20.0, 0.24, -9.0), 0.4],
			["crate_stack_a", Vector3(-17.0, 0.24, -7.0), 0.0],
			["crate_stack_a", Vector3(20.0, 0.24, -9.5), 1.2],
		])
	var idx: int = 0
	for e: Array in quay_items:
		idx += 1
		if low and idx % 4 != 1:
			continue
		(groups.get_or_add(e[0], []) as Array).append(Transform3D(Basis(Vector3.UP, float(e[2])).scaled(Vector3.ONE * 0.2), (e[1] as Vector3) * 0.2))
	# 부두 뒤·옆 빈 땅에 대형 컨테이너 더미와 소형 문형 기중기 배치(건물·길·물과 겹치지 않을 때만)
	var taken_land: Dictionary = {}
	var yard_list: Array = [
		["container_stack_b", [Vector3(-13.0, 0, 14.5), Vector3(13.0, 0, 14.5), Vector3(0.0, 0, 14.5), Vector3(-28.0, 0, -2.0), Vector3(28.0, 0, -2.0)], 0.0] if era >= 2 else [],
		["gantry_small_a", [Vector3(13.0, 0, 14.5), Vector3(-13.0, 0, 14.5), Vector3(28.0, 0, -5.0), Vector3(-28.0, 0, -5.0)], 0.0],
	]
	for entry: Array in yard_list:
		if entry.is_empty():
			continue
		idx += 1
		if low and idx % 4 != 1:
			continue
		for cand: Vector3 in entry[1]:
			var spot: Variant = _land_spot(root, cand * 0.2, 0.55, true, taken_land)
			if spot != null:
				var g: Vector2i = world.world_to_grid(root.transform * (spot as Vector3))
				taken_land[g] = true
				_reserve_yard(st["id"], root, spot, 1.8)
				(groups.get_or_add(entry[0], []) as Array).append(Transform3D(Basis(Vector3.UP, float(entry[2])).scaled(Vector3.ONE * 0.2), spot))
				break
	# 항구 앞 수로의 부표·방파제·나무 부두(뱃길과 겹치지 않는 물 칸에만 배치)
	var sea_used: Dictionary = _sea_lane_tiles()
	var taken_water: Dictionary = {}
	var harbor_water: Array = [
		["buoy_red_a", [Vector3(15.0, 0, -32.0), Vector3(18.0, 0, -26.0)], 0.0],
		["buoy_green_a", [Vector3(-15.0, 0, -32.0), Vector3(-18.0, 0, -26.0)], 0.0],
		["breakwater_a", [Vector3(-34.0, 0, -24.0), Vector3(34.0, 0, -24.0)], 0.0],
		["pier_wood_a", [Vector3(32.0, 0, -14.0), Vector3(-32.0, 0, -14.0)], 0.0],
	]
	for entry: Array in harbor_water:
		idx += 1
		if low and idx % 4 != 1:
			continue
		for cand: Vector3 in entry[1]:
			var spot: Variant = _water_spot(root, cand * 0.2, sea_used, taken_water)
			if spot != null:
				var g: Vector2i = world.world_to_grid(root.transform * (spot as Vector3))
				taken_water[g] = true
				(water_groups.get_or_add(entry[0], []) as Array).append(Transform3D(Basis(Vector3.UP, float(entry[2])).scaled(Vector3.ONE * 0.25), spot))
				break
	_place_group(root, groups, col, 52.0 if low else 140.0)
	_place_group(root, water_groups, col, 60.0 if low else 160.0, false)


func _airport(root: Node3D, st_id: String, axis: String, era: int, col: Color) -> void:
	if Lands.world(world.engine) == "space":
		_put(root, "space_port", Vector3.ZERO, PI * 0.5 if axis == "v" else -PI * 0.5, col)
		return
	# 활주로(모형의 z=-8)가 역의 기준 칸 위에 오도록 놓는다
	var turn: float = PI * 0.5 if axis == "v" else -PI * 0.5
	_put(root, "airport_1975" if era >= 2 else "airport_1950", Vector3.ZERO, turn, col)
	var low: bool = world.low_detail()
	var groups: Dictionary = {}
	# 주기장의 일하는 차들과 활주로 옆 풍향계·레이더(모형 좌표, 미터)
	var items: Array = [
		["fuel_truck_a", Vector3(8.0, 0, 9.5), 1.2],
		["baggage_tug_a", Vector3(-10.0, 0, 11.5), 1.6],
		["stairs_truck_a", Vector3(22.0, 0, 8.5), 0.3],
		["windsock_a", Vector3(26.0, 0.03, -24.5), 0.0],
		["radar_a", Vector3(-12.0, 0.03, -25.0), 0.4],
	]
	var idx: int = 0
	for e: Array in items:
		idx += 1
		if low and idx % 4 != 1:
			continue
		(groups.get_or_add(e[0], []) as Array).append(Transform3D(Basis(Vector3.UP, turn + float(e[2])).scaled(Vector3.ONE * 0.25), Vector3(e[1]).rotated(Vector3.UP, turn) * 0.25))
	# 소형 격납고: 터미널 옆이나 활주로 너머 빈 땅이 평평할 때만 놓는다
	idx += 1
	if not low or idx % 4 == 1:
		for cand: Vector3 in [Vector3(-39.0, 0, 23.0), Vector3(47.0, 0, 23.0), Vector3(-24.0, 0, -39.0), Vector3(24.0, 0, -39.0)]:
			var local_p: Vector3 = cand.rotated(Vector3.UP, turn) * 0.25
			var spot: Variant = _land_spot(root, local_p, 0.55)
			if spot != null:
				var face_turn: float = turn + (PI if cand.z < 0.0 else 0.0)
				_reserve_yard(st_id, root, spot, 2.2)
				(groups.get_or_add("hangar_small_a", []) as Array).append(Transform3D(Basis(Vector3.UP, face_turn).scaled(Vector3.ONE * 0.25), spot))
				break
	_place_group(root, groups, col, 58.0 if low else 155.0)
