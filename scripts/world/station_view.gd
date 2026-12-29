class_name StationView
extends Node3D

# 역·정류장·항구·공항. 철도역은 승강장을 역 길이만큼 이어 붙이고, 승강장 수만큼 옆으로 늘린다.

var world: WorldBuilder3D
var _sig: Dictionary = {}
var _nodes: Dictionary = {}


func setup(wb: WorldBuilder3D) -> void:
	world = wb


func clear() -> void:
	for c: Node in get_children():
		c.queue_free()
	_sig.clear()
	_nodes.clear()


func refresh() -> void:
	var alive: Dictionary = {}
	for st: Dictionary in world.engine.state["stations"]:
		var key: String = st["id"]
		alive[key] = true
		var axis: String = axis_of(st)
		var sig: int = hash([st["x"], st["y"], st["kind"], st["owner_id"], Traffic.platform_count(st), axis, BuildSystem.cells_of(st).size(), world.engine.state["era"], world.station_y(st)])
		if _sig.get(key, 0) == sig:
			continue
		_sig[key] = sig
		if _nodes.has(key):
			_nodes[key].queue_free()
		var root := Node3D.new()
		add_child(root)
		_nodes[key] = root
		_build(root, st, axis)
	for key: String in _nodes.keys():
		if not alive.has(key):
			_nodes[key].queue_free()
			_nodes.erase(key)
			_sig.erase(key)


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
		"airport": _airport(root, axis, era, col)


func _put(root: Node3D, id: String, pos: Vector3, turn: float, col: Color, fit: float = 1.0) -> bool:
	if not ModelLib.names().has(id):
		return false
	# ModelPlacer는 부모 좌표계에서 놓는다
	ModelPlacer.place(root, id, [Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * 0.25 * fit), pos)], [col.srgb_to_linear()])
	return true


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


func _road(root: Node3D, st: Dictionary, era: int, col: Color) -> void:
	# 도시 손님이 없는 곳이면 트럭이 짐을 싣는 화물 터미널이다
	if (st.get("cover", {}) as Dictionary).is_empty():
		_put(root, "truck_dock_2000" if era >= 3 else "truck_dock_1950", Vector3(1.75, 0.03, 0.0), 0.0, col)
		return
	var id: String = "bus_stop_2000" if era >= 3 else "bus_stop_1950"
	for s: float in [1.0, -1.0]:
		_put(root, id, Vector3(s * 1.62, 0.05, -s * 0.6), 0.0 if s > 0.0 else PI, col)


func _port(root: Node3D, st: Dictionary, era: int, col: Color) -> void:
	# 물 쪽을 앞으로
	var sea := Vector2i(0, -1)
	for d: Vector2i in SmartPathfinder.DIRS:
		var q: Vector2i = Vector2i(st["x"], st["y"]) + d
		if world.on_map(Vector2(q)) and world.engine.tile_at(q)["terrain"] == "water":
			sea = d
	root.rotation.y = atan2(-float(sea.x), -float(sea.y))
	_put(root, "port_1975" if era >= 2 else "port_1950", Vector3.ZERO, 0.0, col, 0.8)


func _airport(root: Node3D, axis: String, era: int, col: Color) -> void:
	if Lands.world(world.engine) == "space":
		_put(root, "space_port", Vector3.ZERO, PI * 0.5 if axis == "v" else -PI * 0.5, col)
		return
	# 활주로(모형의 z=-8)가 역의 기준 칸 위에 오도록 놓는다
	_put(root, "airport_1975" if era >= 2 else "airport_1950", Vector3.ZERO, PI * 0.5 if axis == "v" else -PI * 0.5, col)
