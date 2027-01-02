class_name CityView
extends Node3D

# 도시와 산업. 건물 칸마다 시대와 자리에 맞는 모형을 골라 놓는다. 고른 결과는 칸 번호에서 나오므로 다시 그려도 같다.

const HOUSES: Dictionary = {
	1: ["b1950_house_a", "b1950_house_b", "b1950_row_a", "b1950_row_b", "b1950_house_c", "b1950_row_c"],
	2: ["b1950_row_a", "b1975_slab_a", "b1950_house_b", "b1975_slab_b", "b1950_tenement_a", "b1975_house_a", "b1975_house_b", "b1975_house_a", "b1975_slab_c", "b1950_row_c"],
	3: ["b1975_slab_a", "b2000_condo_a", "b1950_row_b", "b2000_condo_b", "b1975_house_a", "b2000_house_a", "b2000_villa_a", "b2000_house_a", "b2000_villa_a", "b2000_condo_c"],
	4: ["b2020_eco_a", "b2000_condo_a", "b2020_eco_b", "b2000_villa_a", "b2020_house_a", "b2020_condo_a", "b2020_condo_b", "b2000_house_a", "b2020_house_a", "b2020_eco_c"],
	5: ["b2035_house_a", "b2035_slab_a", "b2035_house_b", "b2035_slab_b", "b2020_eco_a", "b2035_house_a", "b2020_condo_a", "b2035_house_b", "b2020_eco_c"]
}
const SHOPS: Dictionary = {
	1: ["b1950_shop_a", "b1950_shop_b", "b1950_tenement_a", "b1950_cinema_a", "b1950_hotel_a", "b1950_shop_c", "b1950_tenement_c", "b1950_hotel_b", "b1950_cinema_b"],
	2: ["b1950_shop_a", "b1975_office_a", "b1950_tenement_b", "b1975_parking_a", "b1950_hotel_a", "b1975_shop_a", "b1975_mart_a", "b1975_shop_a"],
	3: ["b1975_office_a", "b2000_shop_a", "b2000_shop_b", "b1950_shop_b", "b2000_hotel_a", "b1975_shop_a", "b1975_parking_a"],
	4: ["b2020_shop_a", "b2020_lab_a", "b2020_shop_b", "b2000_shop_a", "b2000_hotel_a", "b2000_shop_b", "b1950_shop_b"],
	5: ["b2035_shop_a", "b2035_market_a", "b2035_shop_b", "b2020_shop_a", "b2035_farm_a", "b2020_lab_a", "b2035_shop_a", "b2000_hotel_a"]
}
const OFFICES: Dictionary = {
	1: ["b1950_office_a", "b1950_office_b", "b1950_tenement_b", "b1950_hotel_a", "b1950_office_c", "b1950_hotel_b"],
	2: ["b1975_tower_a", "b1975_office_a", "b1950_office_a", "b1975_tower_b", "b1975_office_b", "b1975_office_c", "b1975_tower_c"],
	3: ["b2000_office_a", "b1975_tower_a", "b2000_office_b", "b1975_office_c", "b2000_condo_a", "b2000_office_c", "b2000_condo_c"],
	4: ["b2020_tower_a", "b2000_office_a", "b2020_tower_b", "b2020_tower_c", "b2000_office_b", "b2000_office_c", "b2020_condo_a"],
	5: ["b2035_tower_a", "b2035_office_a", "b2020_tower_a", "b2035_tower_b", "b2020_tower_c", "b2035_tower_c", "b2035_farm_a", "b2035_office_a", "b2035_dronepad_a"]
}
# 그 땅의 집과 가게. 시대가 흐르면 온 세상의 집이 섞이지만 그 땅의 집도 남는다. mix: 시대마다 그 땅의 집이 나오는 몫
const NATIVE: Dictionary = {
	"desert": {"house": ["adobe_house_a", "adobe_house_b"], "shop": ["adobe_shop_a"]},
	"arctic": {"house": ["nordic_house_a", "nordic_house_b", "nordic_shop_a"], "shop": ["nordic_shop_a"]},
	"delta": {"house": ["tile_house_a", "tile_house_b"], "shop": ["tile_shop_a"]},
	"highland": {"house": ["chalet_a"], "shop": []}
}
const NATIVE_MIX: Array = [0, 88, 76, 60, 46, 36]
# 우주 기지. 산업 도시가 아니라 사람이 사는 기지라 돔과 땅집이 가장 많다
const COLONY: Dictionary = {
	"house": ["colony_dome_a", "colony_terrace_a", "colony_dome_b", "colony_tube", "colony_terrace_a", "colony_dome_c"],
	"shop": ["colony_hub", "colony_dome_b", "colony_terrace_a"],
	"office": ["colony_tower", "colony_hub", "antenna_array_a", "colony_tower"],
	"public": ["colony_landing", "reactor_a", "launch_tower_a", "fuel_farm_a", "antenna_array_a", "colony_hub"]
}
const PUBLIC: Array = ["b1950_townhall_a", "b1950_church_a", "b1950_school_a", "plaza_a", "b1950_warehouse_a", "b1950_gas_a"]

# 도시마다 다른 명물. [모형, 나오는 시대]
const LANDMARKS: Array = [["library_a", 1], ["university_a", 1], ["hospital_a", 1], ["market_hall_a", 1], ["fire_station_a", 1], ["cinema_a", 1], ["opera_a", 1], ["department_a", 1], ["b1950_church_a", 1], ["b1950_school_a", 1], ["tv_tower_a", 2], ["ferris_a", 2], ["hospital_b", 3], ["museum_a", 3], ["b2035_station_plaza_a", 5], ["b2035_dronepad_a", 5]]
# 마을 빈터(길 옆 빈 땅)에 놓는 거리 인물 소품
const LOT_PEOPLE: Array = ["person_sit_a", "person_dog_a", "person_kid_a", "person_stroller_a", "busker_a", "worker_a"]

var world: WorldBuilder3D
var _sig: Dictionary = {}
var _nodes: Dictionary = {}
var _prop_sig: Dictionary = {}
var _prop_nodes: Dictionary = {}
var _prop_boxes: Dictionary = {}  # 마을 id → 빈터 대형 소품(광고판·푸드트럭) 터 네모(나무 겹침 방지)
var _active_continents: Dictionary = {}
var _overview_proxy_all: bool = false
var _pending_towns: Array[Dictionary] = []
var _pending_inds: Array[Dictionary] = []
var _pending_props: Array[Dictionary] = []
var _far_dots: Dictionary = {}     # 대륙 id → 먼 모습 도시·공장 점 Node3D
var _far_dot_mesh: CylinderMesh
var _far_town_mat: StandardMaterial3D
var _far_ind_mat: StandardMaterial3D
var _node_tiles: Dictionary = {}   # 도시/공장 id → tops에 등록한 칸 목록(언로드 시 정리)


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
	_prop_sig.clear()
	_prop_nodes.clear()
	_prop_boxes.clear()
	_pending_towns.clear()
	_pending_inds.clear()
	_pending_props.clear()
	_far_dots.clear()
	_node_tiles.clear()
	_plinth_mat = null


func _is_pos_active(gx: int, gy: int) -> bool:
	if world == null or world.engine == null or not Continents.is_expanded(world.engine.state):
		return true
	if _overview_proxy_all:
		return false
	if _active_continents.is_empty():
		return true
	var cid: String = Continents.continent_of(world.engine.state, Vector2i(gx, gy))
	return cid == "" or _active_continents.has(cid)


func _drop_city_node(key: String) -> void:
	if _nodes.has(key):
		if is_instance_valid(_nodes[key]):
			_nodes[key].queue_free()
		_nodes.erase(key)
	_sig.erase(key)
	if _node_tiles.has(key):
		for p: Vector2i in _node_tiles[key]:
			tops.erase(p)
		_node_tiles.erase(key)
	if _prop_nodes.has(key):
		if is_instance_valid(_prop_nodes[key]):
			_prop_nodes[key].queue_free()
		_prop_nodes.erase(key)
	_prop_sig.erase(key)
	_prop_boxes.erase(key)


# 300 대륙 세계: 먼 대륙의 도시와 공장은 가벼운 점(MultiMesh)으로만 보여 주고, 가까운 대륙만 건물을 세운다.
func set_active_continents(active_ids: Dictionary, overview_only: bool = false) -> void:
	_active_continents = active_ids.duplicate()
	_overview_proxy_all = overview_only
	if world == null or world.engine == null or world.engine.state.is_empty():
		return
	_ensure_far_dots()
	_update_far_dots_visibility()
	queue_refresh()


func _ensure_far_dots() -> void:
	if world == null or world.engine == null or not Continents.is_expanded(world.engine.state):
		return
	var continents: Array = world.engine.state.get("continents", [])
	if _far_dots.size() == continents.size() and not _far_dots.is_empty():
		return
	for cid: String in _far_dots:
		if is_instance_valid(_far_dots[cid]):
			(_far_dots[cid] as Node3D).queue_free()
	_far_dots.clear()
	if _far_dot_mesh == null:
		_far_dot_mesh = CylinderMesh.new()
		_far_dot_mesh.top_radius = 1.0
		_far_dot_mesh.bottom_radius = 1.15
		_far_dot_mesh.height = 0.75
		_far_dot_mesh.radial_segments = 10
		_far_dot_mesh.rings = 1
	if _far_town_mat == null:
		_far_town_mat = StandardMaterial3D.new()
		_far_town_mat.albedo_color = Color("#f6e7c8")
		_far_town_mat.roughness = 0.55
		_far_town_mat.emission_enabled = true
		_far_town_mat.emission = Color("#ffd580")
		_far_town_mat.emission_energy_multiplier = 0.55
	if _far_ind_mat == null:
		_far_ind_mat = StandardMaterial3D.new()
		_far_ind_mat.albedo_color = Color("#cbd5e1")
		_far_ind_mat.roughness = 0.65
		_far_ind_mat.emission_enabled = true
		_far_ind_mat.emission = Color("#94a3b8")
		_far_ind_mat.emission_energy_multiplier = 0.25
	var by_cont_towns: Dictionary = {}
	var by_cont_inds: Dictionary = {}
	for town: Dictionary in world.engine.state["towns"]:
		var cid: String = Continents.continent_of(world.engine.state, Vector2i(int(town["x"]), int(town["y"])))
		if cid != "":
			(by_cont_towns.get_or_add(cid, []) as Array).append(town)
	for ind: Dictionary in world.engine.state["industries"]:
		var cid: String = Continents.continent_of(world.engine.state, Vector2i(int(ind["x"]), int(ind["y"])))
		if cid != "":
			(by_cont_inds.get_or_add(cid, []) as Array).append(ind)
	for c: Dictionary in continents:
		var cid: String = String(c["id"])
		var holder := Node3D.new()
		holder.name = "FarDots_%s" % cid
		add_child(holder)
		var towns: Array = by_cont_towns.get(cid, [])
		if not towns.is_empty():
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = _far_dot_mesh
			mm.instance_count = towns.size()
			for i: int in range(towns.size()):
				var tw: Dictionary = towns[i]
				var pos: Vector3 = world.tile_center(float(tw["x"]), float(tw["y"]))
				pos.y = maxf(0.55, world.sample_height(pos.x, pos.z)) + 0.55
				var rad: float = clampf(TownSystem.radius_of(tw) * 2.2, 5.5, 16.0)
				mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3(rad, 2.2, rad)), pos))
			var mmi := MultiMeshInstance3D.new()
			mmi.multimesh = mm
			mmi.material_override = _far_town_mat
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			holder.add_child(mmi)
		var inds: Array = by_cont_inds.get(cid, [])
		if not inds.is_empty():
			var mm2 := MultiMesh.new()
			mm2.transform_format = MultiMesh.TRANSFORM_3D
			mm2.mesh = _far_dot_mesh
			mm2.instance_count = inds.size()
			for i: int in range(inds.size()):
				var ind: Dictionary = inds[i]
				var pos2: Vector3 = world.tile_center(float(ind["x"]), float(ind["y"]))
				pos2.y = maxf(0.55, world.sample_height(pos2.x, pos2.z)) + 0.45
				mm2.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3(4.2, 1.6, 4.2)), pos2))
			var mmi2 := MultiMeshInstance3D.new()
			mmi2.multimesh = mm2
			mmi2.material_override = _far_ind_mat
			mmi2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			holder.add_child(mmi2)
		_far_dots[cid] = holder


func _update_far_dots_visibility() -> void:
	for cid: String in _far_dots:
		if is_instance_valid(_far_dots[cid]):
			(_far_dots[cid] as Node3D).visible = _overview_proxy_all or not _active_continents.has(cid)


func is_far_dots_visible(cid: String) -> bool:
	return _far_dots.has(cid) and is_instance_valid(_far_dots[cid]) and (_far_dots[cid] as Node3D).visible


func loaded_city_count() -> int:
	return _nodes.size()


func pending_count() -> int:
	return _pending_towns.size() + _pending_inds.size() + _pending_props.size()


# 대륙 모드용 분할 갱신: 비활성 대륙의 건물은 즉시 놓아주고, 활성 대륙만 대기열에 올린다.
func queue_refresh() -> void:
	if world == null or world.engine == null or world.engine.state.is_empty():
		return
	var eng: TycoonEngine = world.engine
	var alive: Dictionary = {}
	var future: bool = int(eng.state["era"]) >= 5 or int(eng.state.get("year", 1950)) >= 2035
	var next_towns: Array[Dictionary] = []
	var next_inds: Array[Dictionary] = []
	for town: Dictionary in eng.state["towns"]:
		var key: String = town["id"]
		if not _is_pos_active(int(town["x"]), int(town["y"])):
			continue
		alive[key] = true
		var lots: Array = town.get("lots", [int(town["y"]) * world._grid_w + int(town["x"])])
		var sig: int = hash(["b8", lots, town["era_style"], int(eng.state["era"]), future, town["x"], town["y"], world.shape_version])
		if _sig.get(key, 0) != sig or not _nodes.has(key):
			next_towns.append({"town": town, "lots": lots, "sig": sig})
	for ind: Dictionary in eng.state["industries"]:
		var key: String = ind["id"]
		if not _is_pos_active(int(ind["x"]), int(ind["y"])):
			continue
		alive[key] = true
		var sig: int = hash([ind["kind"], ind["x"], ind["y"], ind["level"], world.shape_version])
		if _sig.get(key, 0) != sig or not _nodes.has(key):
			next_inds.append({"ind": ind, "sig": sig})
	for key: String in _nodes.keys():
		if not alive.has(key):
			_drop_city_node(key)
	for key: String in _prop_nodes.keys():
		if not alive.has(key):
			if is_instance_valid(_prop_nodes[key]):
				_prop_nodes[key].queue_free()
			_prop_nodes.erase(key)
			_prop_sig.erase(key)
			_prop_boxes.erase(key)
	var focus: Vector3 = world.stream_focus_pos()
	next_towns.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ta: Dictionary = a["town"]; var tb: Dictionary = b["town"]
		return world.tile_center(ta["x"], ta["y"]).distance_squared_to(focus) < world.tile_center(tb["x"], tb["y"]).distance_squared_to(focus)
	)
	next_inds.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ia: Dictionary = a["ind"]; var ib: Dictionary = b["ind"]
		return world.tile_center(ia["x"], ia["y"]).distance_squared_to(focus) < world.tile_center(ib["x"], ib["y"]).distance_squared_to(focus)
	)
	_pending_towns = next_towns
	_pending_inds = next_inds
	queue_refresh_props()


func queue_refresh_props() -> void:
	if world == null or world.engine == null or world.engine.state.is_empty():
		return
	var eng: TycoonEngine = world.engine
	var next_props: Array[Dictionary] = []
	for town: Dictionary in eng.state["towns"]:
		if _is_pos_active(int(town["x"]), int(town["y"])):
			next_props.append(town)
	_pending_props = next_props


# 프레임 예산(budget_us) 안에서 대기 중인 도시·산업·빈터 소품을 나누어 만든다.
func step_stream(budget_us: int = 2500) -> bool:
	if world == null or world.engine == null or world.engine.state.is_empty():
		return false
	var t0: int = Time.get_ticks_usec()
	while not _pending_towns.is_empty():
		var item: Dictionary = _pending_towns.pop_front()
		var town: Dictionary = item["town"]
		if not _is_pos_active(int(town["x"]), int(town["y"])):
			continue
		var key: String = town["id"]
		_sig[key] = int(item["sig"])
		_town(_fresh(key), town, item["lots"])
		if Time.get_ticks_usec() - t0 >= budget_us:
			return true
	while not _pending_inds.is_empty():
		var item: Dictionary = _pending_inds.pop_front()
		var ind: Dictionary = item["ind"]
		if not _is_pos_active(int(ind["x"]), int(ind["y"])):
			continue
		var key: String = ind["id"]
		_sig[key] = int(item["sig"])
		_industry(_fresh(key), ind)
		if Time.get_ticks_usec() - t0 >= budget_us:
			return true
	if not _pending_props.is_empty():
		var eng: TycoonEngine = world.engine
		var era: int = clampi(int(eng.state["era"]), 1, 5)
		var space: bool = Lands.world(eng) == "space"
		var yards: Array = world.stations_view.yards() if world.stations_view != null else []
		while not _pending_props.is_empty():
			var town: Dictionary = _pending_props.pop_front()
			if not _is_pos_active(int(town["x"]), int(town["y"])):
				continue
			_refresh_one_prop(town, era, space, yards)
			if Time.get_ticks_usec() - t0 >= budget_us:
				return true
	return false


func _refresh_one_prop(town: Dictionary, era: int, space: bool, yards: Array) -> void:
	var eng: TycoonEngine = world.engine
	var key: String = town["id"]
	var spots: Array = [] if space else _empty_lots(town, yards)
	var sig: int = hash([eng.state["config"]["seed"], spots, era, world._detail, space])
	if _prop_sig.get(key, 0) == sig:
		return
	_prop_sig[key] = sig
	if _prop_nodes.has(key):
		if is_instance_valid(_prop_nodes[key]):
			_prop_nodes[key].queue_free()
		_prop_nodes.erase(key)
	_prop_boxes[key] = []
	if spots.is_empty():
		return
	var root := Node3D.new()
	add_child(root)
	_prop_nodes[key] = root
	_place_lot_props(root, town, spots, era)


func prop_yards() -> Array:
	var out: Array = []
	for list: Array in _prop_boxes.values():
		out.append_array(list)
	return out


func refresh() -> void:
	var eng: TycoonEngine = world.engine
	var alive: Dictionary = {}
	var future: bool = int(eng.state["era"]) >= 5 or int(eng.state.get("year", 1950)) >= 2035
	for town: Dictionary in eng.state["towns"]:
		var key: String = town["id"]
		if not _is_pos_active(int(town["x"]), int(town["y"])):
			continue
		alive[key] = true
		var lots: Array = town.get("lots", [int(town["y"]) * world._grid_w + int(town["x"])])
		if _changed(key, hash(["b8", lots, town["era_style"], int(eng.state["era"]), future, town["x"], town["y"], world.shape_version])):
			_town(_fresh(key), town, lots)
	for ind: Dictionary in eng.state["industries"]:
		var key: String = ind["id"]
		if not _is_pos_active(int(ind["x"]), int(ind["y"])):
			continue
		alive[key] = true
		if _changed(key, hash([ind["kind"], ind["x"], ind["y"], ind["level"], world.shape_version])):
			_industry(_fresh(key), ind)
	for key: String in _nodes.keys():
		if not alive.has(key):
			_drop_city_node(key)
	refresh_props()


# 마을 길 옆 빈터 소품. 선로나 역이 들어서면 비켜나도록 별도 마디로 관리한다
func refresh_props() -> void:
	if world == null or world.engine == null or world.engine.state.is_empty():
		return
	var eng: TycoonEngine = world.engine
	var era: int = clampi(int(eng.state["era"]), 1, 5)
	var space: bool = Lands.world(eng) == "space"
	var yards: Array = world.stations_view.yards() if world.stations_view != null else []
	var alive: Dictionary = {}
	for town: Dictionary in eng.state["towns"]:
		var key: String = town["id"]
		if not _is_pos_active(int(town["x"]), int(town["y"])):
			continue
		alive[key] = true
		_refresh_one_prop(town, era, space, yards)
	for key: String in _prop_nodes.keys():
		if not alive.has(key):
			if is_instance_valid(_prop_nodes[key]):
				_prop_nodes[key].queue_free()
			_prop_nodes.erase(key)
			_prop_sig.erase(key)
			_prop_boxes.erase(key)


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


# 건물 터 (cx, cz) 둘레의 중심·최저·최고 땅 높이를 구한다.
func _foot_heights(cx: float, cz: float, half_x: float, half_z: float) -> Vector3:
	var hc: float = world.sample_height(cx, cz)
	var lo: float = hc
	var hi: float = hc
	for d: Vector2 in [
		Vector2(-half_x, -half_z), Vector2(half_x, -half_z), Vector2(-half_x, half_z), Vector2(half_x, half_z),
		Vector2(-half_x, 0.0), Vector2(half_x, 0.0), Vector2(0.0, -half_z), Vector2(0.0, half_z)
	]:
		var h: float = world.sample_height(cx + d.x, cz + d.y)
		lo = minf(lo, h)
		hi = maxf(hi, h)
	return Vector3(hc, lo, hi)


# 비탈 위 건물 밑을 채우는 석조·콘크리트 축대. 아래로 살짝 넓혀 지면에 단단히 박힌다.
func _add_plinth(st: SurfaceTool, cx: float, cz: float, half_x: float, half_z: float, top_y: float, bot_y: float) -> void:
	var batter: float = 0.08
	var t0 := Vector3(cx - half_x, top_y, cz - half_z)
	var t1 := Vector3(cx + half_x, top_y, cz - half_z)
	var t2 := Vector3(cx + half_x, top_y, cz + half_z)
	var t3 := Vector3(cx - half_x, top_y, cz + half_z)
	var b0 := Vector3(cx - half_x - batter, bot_y, cz - half_z - batter)
	var b1 := Vector3(cx + half_x + batter, bot_y, cz - half_z - batter)
	var b2 := Vector3(cx + half_x + batter, bot_y, cz + half_z + batter)
	var b3 := Vector3(cx - half_x - batter, bot_y, cz + half_z + batter)
	# 윗면 테라스
	var top_pts: Array = [t0, t1, t2, t3]
	for k: int in [0, 1, 2, 0, 2, 3]:
		st.set_normal(Vector3.UP)
		st.set_uv(Vector2(top_pts[k].x, top_pts[k].z))
		st.add_vertex(top_pts[k])
	# 네 방향 축대 벽면
	var walls: Array = [
		[t0, t1, b1, b0, Vector3(0, 0, -1)],
		[t1, t2, b2, b1, Vector3(1, 0, 0)],
		[t2, t3, b3, b2, Vector3(0, 0, 1)],
		[t3, t0, b0, b3, Vector3(-1, 0, 0)]
	]
	for w: Array in walls:
		var n: Vector3 = w[4]
		# 바깥쪽에서 시계 방향(Godot 앞면)이 되도록 꼭짓점 순서를 맞춘다
		for k: int in [0, 2, 1, 0, 3, 2]:
			var p: Vector3 = w[k]
			st.set_normal(n)
			st.set_uv(Vector2(p.x + p.z, p.y))
			st.add_vertex(p)


var _plinth_mat: StandardMaterial3D


func _commit_plinths(root: Node3D, st: SurfaceTool) -> void:
	if _plinth_mat == null:
		_plinth_mat = world.mat_concrete.duplicate()
		_plinth_mat.albedo_color = Color("#7d7870")
	var mi := MeshInstance3D.new()
	mi.name = "RetainingWalls"
	mi.mesh = st.commit()
	mi.material_override = _plinth_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	root.add_child(mi)


func _town(root: Node3D, town: Dictionary, lots: Array) -> void:
	var era: int = clampi(int(world.engine.state["era"]), 1, 5)
	var future: bool = era >= 5 or int(world.engine.state.get("year", 1950)) >= 2035
	var groups: Dictionary = {}
	var w: int = world._grid_w
	var space: bool = Lands.world(world.engine) == "space"
	var marks: Array = _marks(town, era)
	var publics: int = 0
	var arena: Array = [] if space else _arena(town, lots, w)
	var plinth_st := SurfaceTool.new()
	plinth_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var has_plinth: bool = false
	if not arena.is_empty():
		var a: Vector2i = arena[0]
		var mid: Vector3 = (world.tile_center(a.x, a.y) + world.tile_center(a.x + 1, a.y + 1)) * 0.5
		var afh: Vector3 = _foot_heights(mid.x, mid.z, 3.3, 3.3)
		mid.y = maxf(afh.x, afh.z - 0.04) + 0.03
		if mid.y - afh.y > 0.06:
			_add_plinth(plinth_st, mid.x, mid.z, 3.55, 3.55, mid.y - 0.01, afh.y - 0.45)
			has_plinth = true
		groups["stadium_a"] = [Transform3D(Basis().scaled(Vector3.ONE * 0.25), mid)]
	for i: int in range(lots.size()):
		var p := Vector2i(int(lots[i]) % w, int(lots[i]) / w)
		if arena.has(p):
			continue
		var t: Dictionary = world.engine.tile_at(p)
		var kind: String = t.get("lot", "office")
		var roll: int = hash([town["id"], p.x, p.y, 3])
		var pool: Array
		match kind:
			"house": pool = HOUSES[era]
			"shop": pool = SHOPS[era]
			"office": pool = OFFICES[era]
			"public":
				if publics == 0:
					if future and ModelLib.names().has("b2035_townhall_a"):
						pool = ["b2035_townhall_a"]
					else:
						pool = [PUBLIC[0] if hash(town["id"]) % 2 == 0 else "b1950_townhall_b"]
				else:
					pool = [marks[(publics - 1) % marks.size()]]
				publics += 1
			_:
				if future:
					pool = ["b2035_station_plaza_a", "park_a", "playground_a", "park_b", "tennis_a", "plaza_a", "pool_a"]
				else:
					pool = ["park_a", "park_b", "plaza_a"] if era < 2 else ["park_a", "playground_a", "park_b", "tennis_a", "plaza_a", "pool_a"]
		var native: Array = (NATIVE.get(world.engine.state["config"].get("preset", ""), {}) as Dictionary).get(kind, [])
		if not native.is_empty() and absi(hash([town["id"], p.y, p.x, 7])) % 100 < int(NATIVE_MIX[era]):
			pool = native
		if space:
			pool = COLONY.get(kind, ["colony_garden", "colony_plaza_a", "solar_field_a"])
			if _known(pool).is_empty():
				pool = ["b2020_lab_a", "b2020_lab_b"]
		pool = _known(pool)
		if pool.is_empty():
			continue
		var c: Vector3 = world.tile_center(p.x, p.y)
		var fh: Vector3 = _foot_heights(c.x, c.z, 1.80, 1.80)
		c.y = maxf(fh.x, fh.z - 0.03) + 0.03
		if c.y - fh.y > 0.05:
			_add_plinth(plinth_st, c.x, c.z, 1.90, 1.90, c.y - 0.01, fh.y - 0.45)
			has_plinth = true
		# 건물 앞(-Z)이 가장 가까운 길을 보게 돌린다
		var face := Vector3(0, 0, -1)
		for d: Vector2i in SmartPathfinder.DIRS:
			var q: Vector2i = p + d
			if world.on_map(Vector2(q)) and world.engine.tile_at(q)["road_owner"] != "":
				face = Vector3(d.x, 0, d.y)
				break
		var id: String = pool[absi(roll) % pool.size()]
		(groups.get_or_add(id, []) as Array).append(Transform3D(Basis.looking_at(face, Vector3.UP).scaled(Vector3.ONE * (0.11 if id == "ferris_a" else 0.25)), c))
	if has_plinth:
		_commit_plinths(root, plinth_st)
	var placed_tiles: Array[Vector2i] = []
	for id: String in groups:
		ModelPlacer.place(root, id, groups[id])
		var high: float = ModelLib.mesh(id, 1).get_aabb().end.y * 0.25
		for x: Transform3D in groups[id]:
			var gp: Vector2i = world.world_to_grid(x.origin)
			tops[gp] = x.origin.y + high
			placed_tiles.append(gp)
	_node_tiles[town["id"]] = placed_tiles


# 이 도시에 세울 명물의 차례. 도시 이름으로 섞어서 도시마다 다르고, 다시 켜도 같다
func _marks(town: Dictionary, era: int) -> Array:
	var out: Array = LANDMARKS.filter(func(m: Array) -> bool: return int(m[1]) <= era).map(func(m: Array) -> String: return m[0])
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([town["id"], town["x"], town["y"]])
	for i: int in range(out.size() - 1, 0, -1):
		var j: int = rng.randi() % (i + 1)
		var t: String = out[i]
		out[i] = out[j]
		out[j] = t
	return out


# 큰 도시에는 두 칸짜리 경기장. 집이나 공원이 네 칸 모인 첫 자리에 세운다
func _arena(town: Dictionary, lots: Array, w: int) -> Array:
	if lots.size() < 26 or hash([town["id"], 9]) % 3 == 0:
		return []
	var free: Dictionary = {}
	for l: Variant in lots:
		var p := Vector2i(int(l) % w, int(l) / w)
		if String(world.engine.tile_at(p).get("lot", "")) in ["house", "park", "shop"]:
			free[p] = true
	for p: Vector2i in free:
		if free.has(p + Vector2i(1, 0)) and free.has(p + Vector2i(0, 1)) and free.has(p + Vector2i(1, 1)):
			return [p, p + Vector2i(1, 0), p + Vector2i(0, 1), p + Vector2i(1, 1)]
	return []


func _industry(root: Node3D, ind: Dictionary) -> void:
	var c: Vector3 = world.tile_center(ind["x"], ind["y"])
	var big: bool = LinePlanner.is_big(world.engine)
	var half: float = 5.2 if big else 1.6
	var fh: Vector3 = _foot_heights(c.x, c.z, half, half)
	c.y = maxf(fh.x, fh.z - 0.04) + 0.02
	if c.y - fh.y > 0.08:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_add_plinth(st, c.x, c.z, half + 0.25, half + 0.25, c.y - 0.01, fh.y - 0.45)
		_commit_plinths(root, st)
	var turn: float = float(absi(hash(ind["id"])) % 4) * PI * 0.5
	var small: float = 0.25 if big else 0.085
	var id: String = "ind_" + String(ind["kind"])
	# 같은 산업이 여럿이면 둘 중 하나는 다르게 생겼다
	if absi(hash([ind["id"], "look"])) % 2 == 1 and ModelLib.names().has(id + "_b"):
		id += "_b"
	if not ModelLib.names().has(id):
		id = "b1950_warehouse_a"
	var at := Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * small), c)
	ModelPlacer.place(root, id, [at], [GameData.INDUSTRIES[ind["kind"]]["color"]])
	var high: float = c.y + ModelLib.mesh(id, 1).get_aabb().end.y * small
	var ind_tiles: Array[Vector2i] = []
	for p: Vector2i in WorldGen.industry_cells(world.engine, Vector2i(ind["x"], ind["y"])):
		tops[p] = high
		ind_tiles.append(p)
	_node_tiles[ind["id"]] = ind_tiles
	for p: Vector3 in ModelLib.anchors(id).get("smoke", []):
		world.add_smoke(root, at * p, 1.0)


# 마을 길과 맞닿은 비어 있는 평평한 땅(빈터)을 찾는다. 길·철길·역·건물과 겹치지 않는다
func _empty_lots(town: Dictionary, yards: Array) -> Array:
	var eng: TycoonEngine = world.engine
	var w: int = world._grid_w
	var seen: Dictionary = {}
	var out: Array = []
	for r: Variant in town.get("roads", []):
		var rp := Vector2i(int(r) % w, int(r) / w)
		var ry: float = world.road_y(eng.tile_at(rp))
		for d: Vector2i in SmartPathfinder.DIRS:
			var q: Vector2i = rp + d
			if seen.has(q) or not world.on_map(Vector2(q)):
				continue
			seen[q] = true
			if world._occupied(q.x, q.y) or world._under_flight(q.x, q.y):
				continue
			var t: Dictionary = eng.tile_at(q)
			if String(t["terrain"]) != "grass" or String(t.get("lot_town", "")) != "":
				continue
			var c: Vector3 = world.tile_center(q.x, q.y)
			var ground: float = world.sample_height(c.x, c.z)
			if ground < 0.42 or absf(ground - ry) > 0.45:
				continue
			# 땅이 크게 기울지 않고 역 터와도 떨어져 있어야 한다
			var flat: bool = true
			for off: Vector2 in [Vector2(-1.4, -1.4), Vector2(1.4, -1.4), Vector2(-1.4, 1.4), Vector2(1.4, 1.4)]:
				if absf(world.sample_height(c.x + off.x, c.z + off.y) - ground) > 0.35:
					flat = false
					break
			if not flat:
				continue
			var in_yard: bool = false
			for yrect: Rect2 in yards:
				if yrect.grow(1.4).has_point(Vector2(c.x, c.z)):
					in_yard = true
					break
			if in_yard:
				continue
			# [빈터 좌표, 길을 바라보는 방향]
			out.append([q, Vector2i(-d.x, -d.y)])
	return out


# 빈터에 광고판, 푸드트럭, 산책·휴식 인물을 씨앗으로 정해 MultiMesh로 묶어 놓는다
func _place_lot_props(root: Node3D, town: Dictionary, spots: Array, era: int) -> void:
	var eng: TycoonEngine = world.engine
	var map_seed: int = int(eng.state["config"]["seed"])
	var low: bool = world.low_detail()
	var groups: Dictionary = {}
	# 마을마다 거리 인물 두 종류만 골라 그리기 호출 증가를 막는다
	var people_pool: Array = _known(LOT_PEOPLE)
	var town_people: Array = []
	if not people_pool.is_empty():
		var s0: int = absi(hash([map_seed, town["id"], "lot_people"])) % people_pool.size()
		town_people.append(people_pool[s0])
		if people_pool.size() > 1:
			town_people.append(people_pool[(s0 + 1 + (s0 % 2)) % people_pool.size()])
	var has_billboard: bool = era >= 2 and ModelLib.names().has("billboard_a")
	var has_truck: bool = era >= 3 and ModelLib.names().has("food_truck_a")
	var placed_idx: int = 0
	for e: Array in spots:
		var q: Vector2i = e[0]
		var fd: Vector2i = e[1]
		var roll: int = absi(hash([map_seed, town["id"], q.x, q.y, "lot_prop"]))
		# 빈터 전부가 아니라 약 35%에만 놓아 여백을 남긴다
		if roll % 100 >= 35:
			continue
		placed_idx += 1
		# 휴대폰 화질에서는 빈터 소품 수를 4분의 1로 줄인다
		if low and placed_idx % 4 != 1:
			continue
		var c: Vector3 = world.tile_center(q.x, q.y)
		c.y = world.sample_height(c.x, c.z) + 0.02
		var face := Vector3(fd.x, 0, fd.y)
		var pick_n: int = (roll / 100) % 10
		if has_truck and pick_n < 2:
			# 푸드트럭은 길과 나란히 대고 서빙 창이 길 쪽을 향하게 둔다
			var side := Vector3(-face.z, 0, face.x)
			var pos: Vector3 = c - face * 0.25
			pos.y = world.sample_height(pos.x, pos.z) + 0.01
			(groups.get_or_add("food_truck_a", []) as Array).append(Transform3D(Basis.looking_at(side, Vector3.UP).scaled(Vector3.ONE * 0.25), pos))
			(_prop_boxes.get_or_add(town["id"], []) as Array).append(Rect2(Vector2(pos.x - 1.5, pos.z - 1.5), Vector2(3.0, 3.0)))
		elif has_billboard and pick_n < 4:
			var pos: Vector3 = c - face * 0.35
			pos.y = world.sample_height(pos.x, pos.z) + 0.01
			(groups.get_or_add("billboard_a", []) as Array).append(Transform3D(Basis.looking_at(face, Vector3.UP).scaled(Vector3.ONE * 0.25), pos))
			(_prop_boxes.get_or_add(town["id"], []) as Array).append(Rect2(Vector2(pos.x - 1.6, pos.z - 1.6), Vector2(3.2, 3.2)))
		elif not town_people.is_empty():
			var pid: String = town_people[pick_n % town_people.size()]
			var side := Vector3(-face.z, 0, face.x)
			var jitter: float = float((roll / 1000) % 9 - 4) * 0.22
			var look: Vector3 = side if pid in ["person_dog_a", "person_stroller_a"] else face
			var ppos: Vector3 = c + face * 0.65 + side * jitter
			ppos.y = world.sample_height(ppos.x, ppos.z) + 0.01
			(groups.get_or_add(pid, []) as Array).append(Transform3D(Basis.looking_at(look, Vector3.UP).scaled(Vector3.ONE * 0.25), ppos))
	for id: String in groups:
		var big: bool = id in ["billboard_a", "food_truck_a"]
		var far: float = (42.0 if big else 32.0) if low else (78.0 if big else 54.0)
		ModelPlacer.place(root, id, groups[id], [], far, big)
