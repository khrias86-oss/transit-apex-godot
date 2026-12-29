class_name CityView
extends Node3D

# 도시와 산업. 건물 칸마다 시대와 자리에 맞는 모형을 골라 놓는다. 고른 결과는 칸 번호에서 나오므로 다시 그려도 같다.

const HOUSES: Dictionary = {
	1: ["b1950_house_a", "b1950_house_b", "b1950_row_a", "b1950_row_b", "b1950_house_c"],
	2: ["b1950_row_a", "b1975_slab_a", "b1950_house_b", "b1975_slab_b", "b1950_tenement_a"],
	3: ["b1975_slab_a", "b2000_condo_a", "b1950_row_b", "b2000_condo_b", "b1950_house_a"],
	4: ["b2020_eco_a", "b2000_condo_a", "b2020_eco_b", "b1975_slab_b", "b1950_row_a"]
}
const SHOPS: Dictionary = {
	1: ["b1950_shop_a", "b1950_shop_b", "b1950_tenement_a", "b1950_cinema_a", "b1950_hotel_a", "b1950_shop_c"],
	2: ["b1950_shop_a", "b1975_office_a", "b1950_tenement_b", "b1975_parking_a", "b1950_hotel_a"],
	3: ["b1975_office_a", "b2000_office_a", "b1950_shop_b", "b1950_hotel_a", "b1975_parking_a"],
	4: ["b2000_office_a", "b2020_lab_a", "b1950_shop_b", "b2020_eco_a", "b1950_hotel_a"]
}
const OFFICES: Dictionary = {
	1: ["b1950_office_a", "b1950_office_b", "b1950_tenement_b", "b1950_hotel_a", "b1950_office_c"],
	2: ["b1975_tower_a", "b1975_office_a", "b1950_office_a", "b1975_tower_b", "b1975_office_b"],
	3: ["b2000_office_a", "b1975_tower_a", "b2000_office_b", "b1950_office_b", "b2000_condo_a"],
	4: ["b2020_tower_a", "b2000_office_a", "b2020_tower_b", "b1975_tower_a", "b2000_office_b"]
}
const PUBLIC: Array = ["b1950_townhall_a", "b1950_church_a", "b1950_school_a", "plaza_a", "b1950_warehouse_a", "b1950_gas_a"]

var world: WorldBuilder3D
var _sig: Dictionary = {}
var _nodes: Dictionary = {}


# 건물 꼭대기 높이(칸 → y). 카메라가 건물 속으로 들어가지 않게 쓴다
var tops: Dictionary = {}


func setup(wb: WorldBuilder3D) -> void:
	world = wb


func clear() -> void:
	tops.clear()
	for c: Node in get_children():
		c.queue_free()
	_sig.clear()
	_nodes.clear()


func refresh() -> void:
	var eng: TycoonEngine = world.engine
	var alive: Dictionary = {}
	for town: Dictionary in eng.state["towns"]:
		var key: String = town["id"]
		alive[key] = true
		var lots: Array = town.get("lots", [int(town["y"]) * world._grid_w + int(town["x"])])
		if _changed(key, hash([lots, town["era_style"], int(eng.state["era"]), town["x"], town["y"]])):
			_town(_fresh(key), town, lots)
	for ind: Dictionary in eng.state["industries"]:
		var key: String = ind["id"]
		alive[key] = true
		if _changed(key, hash([ind["kind"], ind["x"], ind["y"], ind["level"]])):
			_industry(_fresh(key), ind)
	for key: String in _nodes.keys():
		if not alive.has(key):
			_nodes[key].queue_free()
			_nodes.erase(key)
			_sig.erase(key)


func _changed(key: String, sig: int) -> bool:
	if _sig.get(key, 0) == sig:
		return false
	_sig[key] = sig
	return true


func _fresh(key: String) -> Node3D:
	if _nodes.has(key):
		_nodes[key].queue_free()
	var root := Node3D.new()
	add_child(root)
	_nodes[key] = root
	return root


# 이 묶음에서 이미 만들어진 모형만 남긴다
static func _known(list: Array) -> Array:
	var names: Array = ModelLib.names()
	return list.filter(func(id: String) -> bool: return names.has(id))


func _town(root: Node3D, town: Dictionary, lots: Array) -> void:
	var era: int = clampi(int(world.engine.state["era"]), 1, 4)
	var groups: Dictionary = {}
	var w: int = world._grid_w
	for i: int in range(lots.size()):
		var p := Vector2i(int(lots[i]) % w, int(lots[i]) / w)
		var t: Dictionary = world.engine.tile_at(p)
		var kind: String = t.get("lot", "office")
		var roll: int = hash([town["id"], p.x, p.y, 3])
		var pool: Array
		match kind:
			"house": pool = HOUSES[era]
			"shop": pool = SHOPS[era]
			"office": pool = OFFICES[era]
			"public": pool = PUBLIC if i > 1 else [PUBLIC[0]]
			_: pool = ["park_a", "park_b", "plaza_a"]
		if Lands.world(world.engine) == "space":
			pool = {"house": ["colony_dome_a", "colony_dome_b", "colony_tube"], "shop": ["colony_hub", "colony_dome_b"], "office": ["colony_tower", "colony_hub"], "public": ["colony_landing", "colony_hub"]}.get(kind, ["colony_garden"])
			if _known(pool).is_empty():
				pool = ["b2020_lab_a", "b2020_lab_b"]
		pool = _known(pool)
		if pool.is_empty():
			continue
		var c: Vector3 = world.tile_center(p.x, p.y)
		c.y = world.sample_height(c.x, c.z) + 0.03
		# 건물 앞(-Z)이 가장 가까운 길을 보게 돌린다
		var face := Vector3(0, 0, -1)
		for d: Vector2i in SmartPathfinder.DIRS:
			var q: Vector2i = p + d
			if world.on_map(Vector2(q)) and world.engine.tile_at(q)["road_owner"] != "":
				face = Vector3(d.x, 0, d.y)
				break
		(groups.get_or_add(pool[absi(roll) % pool.size()], []) as Array).append(Transform3D(Basis.looking_at(face, Vector3.UP).scaled(Vector3.ONE * 0.25), c))
	for id: String in groups:
		ModelPlacer.place(root, id, groups[id])
		var high: float = ModelLib.mesh(id, 1).get_aabb().end.y * 0.25
		for x: Transform3D in groups[id]:
			tops[world.world_to_grid(x.origin)] = x.origin.y + high


func _industry(root: Node3D, ind: Dictionary) -> void:
	var c: Vector3 = world.tile_center(ind["x"], ind["y"])
	c.y = world.sample_height(c.x, c.z) + 0.02
	var turn: float = float(absi(hash(ind["id"])) % 4) * PI * 0.5
	var small: float = 0.25 if LinePlanner.is_big(world.engine) else 0.085
	var id: String = "ind_" + String(ind["kind"])
	if not ModelLib.names().has(id):
		id = "b1950_warehouse_a"
	var at := Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * small), c)
	ModelPlacer.place(root, id, [at], [GameData.INDUSTRIES[ind["kind"]]["color"]])
	var high: float = c.y + ModelLib.mesh(id, 1).get_aabb().end.y * small
	for p: Vector2i in WorldGen.industry_cells(world.engine, Vector2i(ind["x"], ind["y"])):
		tops[p] = high
	var script: String = "res://scripts/models/industry_models.gd"
	if ResourceLoader.exists(script) and (load(script) as GDScript).has_method("anchors"):
		var marks: Dictionary = (load(script) as GDScript).call("anchors", id)
		for p: Vector3 in marks.get("smoke", []):
			world.add_smoke(root, at * p, 1.0)
