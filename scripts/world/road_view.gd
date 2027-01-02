class_name RoadView
extends Node3D

# 도로. 칸마다 이웃과 이어지는 모양대로 차도·보도·차선·횡단보도를 깐다. 도시 길은 보도와 가로등이 있고, 시골 길은 갓길만 있다.

const LIFT: float = 0.045
const CITY_HALF: float = 1.25    # 도시 차도 폭의 절반(10m ÷ 2 × 0.25)
const RURAL_HALF: float = 0.90   # 시골 차도 폭의 절반(7.2m)
const FAST_HALF: float = 1.72    # 고속도로(왕복 4차로, 14m)
const FAST_LANE: float = 0.98
const LANE: float = 0.55         # 차가 도로 가운데서 비켜 달리는 거리

# 길가 소품: [모형, 나오기 시작하는 시대, 사라지는 시대, 차도 끝에서 떨어진 거리, 길 방향 정렬 여부]
const PROPS: Array = [
	["phone_box_a", 1, 3, 0.34, false], ["bench_a", 1, 5, 0.40, false], ["fruit_stall_a", 1, 2, 0.48, false], ["post_box_a", 1, 3, 0.26, false], ["hydrant_a", 1, 5, 0.22, false],
	["street_clock_a", 1, 3, 0.26, false], ["bin_a", 1, 5, 0.24, false], ["food_cart_a", 1, 3, 0.44, false], ["barber_pole_a", 1, 2, 0.56, false], ["manhole_steam_a", 1, 5, -0.18, false],
	["person_sit_a", 1, 5, 0.42, false], ["person_dog_a", 1, 5, 0.36, true], ["person_kid_a", 1, 5, 0.40, false], ["person_bike_a", 1, 5, 0.16, true],
	["person_stroller_a", 1, 5, 0.38, true], ["busker_a", 1, 5, 0.48, false], ["worker_a", 1, 5, 0.26, false],
	["kiosk_a", 2, 4, 0.50, false], ["bench_b", 2, 5, 0.40, false], ["bus_shelter_ad_a", 2, 5, 0.44, false], ["crossing_sign_a", 2, 5, 0.22, false],
	["atm_a", 3, 5, 0.54, false], ["bike_share_a", 3, 5, 0.40, false], ["cafe_table_a", 3, 5, 0.46, false], ["sculpture_a", 3, 5, 0.46, false],
	["ev_charger_a", 4, 5, 0.24, false], ["scooter_a", 4, 5, 0.30, false], ["delivery_bot_a", 5, 5, 0.36, true], ["solar_lamp_a", 5, 5, 0.26, false]
]

var world: WorldBuilder3D
var _mat: ShaderMaterial
var _sig: Dictionary = {}
var _nodes: Dictionary = {}
var _active_continents: Dictionary = {}
var _overview_proxy_all: bool = false
var _pending_blocks: Dictionary = {}
var _pending_order: Array[Vector2i] = []
const BLOCK: int = 10
var _fast: float = 0.0           # 지금 그리는 칸이 고속도로면 0.5(셰이더가 차선을 달리 긋는다)


func setup(wb: WorldBuilder3D) -> void:
	world = wb
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/road.gdshader")
	_mat.set_shader_parameter("noise", ModelLib.noise())


func clear() -> void:
	for c: Node in get_children():
		c.queue_free()
	_sig.clear()
	_nodes.clear()
	_pending_blocks.clear()
	_pending_order.clear()


func set_active_continents(active_ids: Dictionary, overview_only: bool = false) -> void:
	_active_continents = active_ids.duplicate()
	_overview_proxy_all = overview_only
	if world == null or world.engine == null or world.engine.state.is_empty():
		return
	queue_refresh()


func _collect_blocks() -> Dictionary:
	var eng: TycoonEngine = world.engine
	var blocks: Dictionary = {}
	if Continents.is_expanded(eng.state):
		if _overview_proxy_all:
			return blocks
		var tiles: Array = eng.state["tiles"]
		var w: int = int(eng.state["width"])
		var continents: Array = eng.state.get("continents", [])
		for c: Dictionary in continents:
			if not _active_continents.is_empty() and not _active_continents.has(String(c["id"])):
				continue
			var r: Rect2i = c["rect"]
			for y: int in range(r.position.y, r.end.y):
				var row_off: int = y * w
				for x: int in range(r.position.x, r.end.x):
					var t: Dictionary = tiles[row_off + x]
					if t["road_owner"] != "":
						var key := Vector2i(x / BLOCK, y / BLOCK)
						(blocks.get_or_add(key, []) as Array).append(t)
		return blocks
	for t: Dictionary in eng.state["tiles"]:
		if t["road_owner"] != "":
			var key := Vector2i(int(t["x"]) / BLOCK, int(t["y"]) / BLOCK)
			(blocks.get_or_add(key, []) as Array).append(t)
	return blocks


func _block_sig(tiles: Array) -> int:
	var eng: TycoonEngine = world.engine
	var parts: Array = []
	for t: Dictionary in tiles:
		parts.append([t["x"], t["y"], t.get("lot", ""), t["bridge"], _mask(t), t["rail_owner"] != "", t["station_id"], t.get("fast_road", false), snappedf(world.road_y(t), 0.01), _flanks(t), eng.crossing_near.has(int(t["y"]) * world._grid_w + int(t["x"]))])
	return hash([parts, eng.state["era"], eng.state["config"]["seed"], world._detail, world.shape_version])


# 대륙 모드용 분할 갱신: 비활성 대륙 도로는 즉시 놓아주고, 활성 대륙 도로 블록만 대기열에 올린다.
func queue_refresh() -> void:
	var blocks: Dictionary = _collect_blocks()
	for key: Vector2i in _nodes.keys():
		if not blocks.has(key):
			if is_instance_valid(_nodes[key]):
				_nodes[key].queue_free()
			_nodes.erase(key)
			_sig.erase(key)
	_pending_blocks.clear()
	_pending_order.clear()
	for key: Vector2i in blocks:
		var sig: int = _block_sig(blocks[key])
		if _sig.get(key, 0) == sig and _nodes.has(key):
			continue
		_pending_blocks[key] = {"tiles": blocks[key], "sig": sig}
		_pending_order.append(key)
	if _pending_order.size() > 1:
		var focus: Vector3 = world.stream_focus_pos()
		_pending_order.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
			var ca: Vector3 = world.tile_center((float(a.x) + 0.5) * BLOCK, (float(a.y) + 0.5) * BLOCK)
			var cb: Vector3 = world.tile_center((float(b.x) + 0.5) * BLOCK, (float(b.y) + 0.5) * BLOCK)
			return ca.distance_squared_to(focus) < cb.distance_squared_to(focus)
		)


func step_stream(budget_us: int = 2000) -> bool:
	if _pending_order.is_empty():
		return false
	var t0: int = Time.get_ticks_usec()
	while not _pending_order.is_empty():
		var key: Vector2i = _pending_order.pop_front()
		if not _pending_blocks.has(key):
			continue
		var item: Dictionary = _pending_blocks[key]
		_pending_blocks.erase(key)
		_sig[key] = int(item["sig"])
		if _nodes.has(key) and is_instance_valid(_nodes[key]):
			_nodes[key].queue_free()
		var root := Node3D.new()
		add_child(root)
		_nodes[key] = root
		_build(root, item["tiles"])
		if Time.get_ticks_usec() - t0 >= budget_us:
			return true
	return false


func pending_count() -> int:
	return _pending_order.size()


func loaded_block_count() -> int:
	return _nodes.size()


func refresh() -> void:
	var blocks: Dictionary = _collect_blocks()
	for key: Vector2i in _nodes.keys():
		if not blocks.has(key):
			if is_instance_valid(_nodes[key]):
				_nodes[key].queue_free()
			_nodes.erase(key)
			_sig.erase(key)
	for key: Vector2i in blocks:
		var sig: int = _block_sig(blocks[key])
		if _sig.get(key, 0) == sig and _nodes.has(key):
			continue
		_sig[key] = sig
		if _nodes.has(key) and is_instance_valid(_nodes[key]):
			_nodes[key].queue_free()
		var root := Node3D.new()
		add_child(root)
		_nodes[key] = root
		_build(root, blocks[key])
	_pending_blocks.clear()
	_pending_order.clear()


# 기차역 옆구리에 닿은 쪽: 1 오른쪽, 2 왼쪽, 4 아래, 8 위
func _flanks(t: Dictionary) -> int:
	var m: int = 0
	for i: int in range(4):
		var d: Vector2i = SmartPathfinder.DIRS[i]
		var q: Vector2i = Vector2i(t["x"], t["y"]) + d
		if world.on_map(Vector2(q)) and String(world.engine.tile_at(q).get("st_axis", "")) == ("v" if d.x != 0 else "h"):
			m |= 1 << i
	return m


# 이어진 이웃: 1 오른쪽, 2 왼쪽, 4 아래, 8 위
func _mask(t: Dictionary) -> int:
	var m: int = 0
	for i: int in range(4):
		var q: Vector2i = Vector2i(t["x"], t["y"]) + SmartPathfinder.DIRS[i]
		if world.on_map(Vector2(q)) and world.engine.tile_at(q)["road_owner"] != "":
			m |= 1 << i
	return m


# 비탈길 칸 t 안의 임의의 점 (wx, wz)의 연속 높이. 이웃 도로 경계에서 단차 0으로 이어진다.
func _slope_y(t: Dictionary, c: Vector3, mask: int, wx: float, wz: float) -> float:
	var cy: float = world.road_y(t)
	var lx: float = clampf((wx - c.x) * 0.5, -1.0, 1.0)
	var lz: float = clampf((wz - c.z) * 0.5, -1.0, 1.0)
	var dy: float = 0.0
	if lx > 0.0001 and (mask & 1) != 0:
		var nt: Dictionary = world.engine.tile_at(Vector2i(int(t["x"]) + 1, int(t["y"])))
		dy += (world.road_y(nt) - cy) * 0.5 * lx
	elif lx < -0.0001 and (mask & 2) != 0:
		var nt: Dictionary = world.engine.tile_at(Vector2i(int(t["x"]) - 1, int(t["y"])))
		dy += (world.road_y(nt) - cy) * 0.5 * (-lx)
	if lz > 0.0001 and (mask & 4) != 0:
		var nt: Dictionary = world.engine.tile_at(Vector2i(int(t["x"]), int(t["y"]) + 1))
		dy += (world.road_y(nt) - cy) * 0.5 * lz
	elif lz < -0.0001 and (mask & 8) != 0:
		var nt: Dictionary = world.engine.tile_at(Vector2i(int(t["x"]), int(t["y"]) - 1))
		dy += (world.road_y(nt) - cy) * 0.5 * (-lz)
	return cy + dy + LIFT


# 도시 보도를 2x2 비탈 격자로 깔아 경사진 길과 틈 없이 이어지고, 내리막 끝은 연석 축대로 막는다.
func _sloped_sidewalk(st: SurfaceTool, t: Dictionary, c: Vector3, mask: int, lo: Vector2, hi: Vector2, add_curb: bool) -> void:
	var xs: Array[float] = [c.x + lo.x, c.x, c.x + hi.x]
	var zs: Array[float] = [c.z + lo.y, c.z, c.z + hi.y]
	var col := Color(1, 0, 0)
	var ys: Array = []
	for iz: int in range(3):
		for ix: int in range(3):
			ys.append(_slope_y(t, c, mask, xs[ix], zs[iz]) - 0.025)
	for iz: int in range(2):
		for ix: int in range(2):
			var p0 := Vector3(xs[ix], ys[iz * 3 + ix], zs[iz])
			var p1 := Vector3(xs[ix + 1], ys[iz * 3 + ix + 1], zs[iz])
			var p2 := Vector3(xs[ix + 1], ys[(iz + 1) * 3 + ix + 1], zs[iz + 1])
			var p3 := Vector3(xs[ix], ys[(iz + 1) * 3 + ix], zs[iz + 1])
			var n: Vector3 = (p3 - p0).cross(p1 - p0).normalized()
			if n.y < 0.0:
				n = -n
			var pts: Array = [p0, p1, p2, p3]
			var uvs: Array = [Vector2(p0.x * 4.0, p0.z * 4.0), Vector2(p1.x * 4.0, p1.z * 4.0), Vector2(p2.x * 4.0, p2.z * 4.0), Vector2(p3.x * 4.0, p3.z * 4.0)]
			for k: int in [0, 1, 2, 0, 2, 3]:
				st.set_normal(n); st.set_color(col); st.set_uv(uvs[k]); st.add_vertex(pts[k])
	if not add_curb:
		return
	# 내리막 가장자리가 지면보다 높으면 보도 아래를 막아 공중에 뜬 틈이 보이지 않게 한다
	var edges: Array = [
		[Vector3(xs[0], ys[0], zs[0]), Vector3(xs[2], ys[2], zs[0]), Vector3(0, 0, -1)],
		[Vector3(xs[2], ys[2], zs[0]), Vector3(xs[2], ys[8], zs[2]), Vector3(1, 0, 0)],
		[Vector3(xs[2], ys[8], zs[2]), Vector3(xs[0], ys[6], zs[2]), Vector3(0, 0, 1)],
		[Vector3(xs[0], ys[6], zs[2]), Vector3(xs[0], ys[0], zs[0]), Vector3(-1, 0, 0)]
	]
	for e: Array in edges:
		var a: Vector3 = e[0]
		var b: Vector3 = e[1]
		var en: Vector3 = e[2]
		var ga: float = world.sample_height(a.x + en.x * 0.15, a.z + en.z * 0.15)
		var gb: float = world.sample_height(b.x + en.x * 0.15, b.z + en.z * 0.15)
		if a.y - ga <= 0.05 and b.y - gb <= 0.05:
			continue
		var a_bot := Vector3(a.x, minf(ga, a.y) - 0.35, a.z)
		var b_bot := Vector3(b.x, minf(gb, b.y) - 0.35, b.z)
		var wpts: Array = [a, b, b_bot, a_bot]
		for k: int in [0, 1, 2, 0, 2, 3]:
			st.set_normal(en); st.set_color(col); st.set_uv(Vector2(wpts[k].x * 4.0, wpts[k].y * 4.0)); st.add_vertex(wpts[k])


func _build(root: Node3D, tiles: Array) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lamps: Array = []
	var trees: Array = []
	var era: int = int(world.engine.state["era"])
	var low: bool = world.low_detail()
	var map_seed: int = int(world.engine.state["config"]["seed"])
	var props: Dictionary = {}
	# 한 구역에는 네 가지만 골라 그리는 횟수를 아낀다(같은 모형이 중복되지 않게 서로소 간격 사용)
	var kinds: Array = PROPS.filter(func(p: Array) -> bool: return era >= int(p[1]) and era <= int(p[2]) and ModelLib.names().has(p[0])) if Lands.world(world.engine) != "space" and not tiles.is_empty() else []
	if not kinds.is_empty():
		var start: int = absi(hash([map_seed, tiles[0]["x"], tiles[0]["y"], "props"])) % kinds.size()
		var step: int = 7
		while step > 1 and kinds.size() % step == 0:
			step -= 2
		var chosen: Array = []
		for i: int in range(mini(4, kinds.size())):
			var cand: Array = kinds[(start + i * step) % kinds.size()]
			if not chosen.has(cand):
				chosen.append(cand)
		kinds = chosen
	for t: Dictionary in tiles:
		var c: Vector3 = world.tile_center(t["x"], t["y"])
		c.y = world.road_y(t) + LIFT
		var mask: int = _mask(t)
		var city: bool = t.get("lot", "") == "road"
		var half: float = _half(t)
		_fast = 0.5 if t.get("fast_road", false) else 0.0
		var ways: int = 0
		for i: int in range(4):
			ways += (mask >> i) & 1
		if city:
			# 기차역 옆구리에 닿은 쪽은 보도를 물린다. 셋째 선로가 이 칸까지 나온다
			var lo := Vector2(-2, -2)
			var hi := Vector2(2, 2)
			var flank: int = _flanks(t)
			for i: int in range(4):
				if (flank >> i) & 1:
					var d3: Vector2i = SmartPathfinder.DIRS[i]
					if d3.x + d3.y > 0:
						hi = Vector2(1.05 if d3.x > 0 else hi.x, 1.05 if d3.y > 0 else hi.y)
					else:
						lo = Vector2(-1.05 if d3.x < 0 else lo.x, -1.05 if d3.y < 0 else lo.y)
			_sloped_sidewalk(st, t, c, mask, lo, hi, WorldGen.is_relief(world.engine.state))
		elif ways == 2 and mask != 3 and mask != 12:
			_bend(st, t, c, mask)
			continue
		# 가운데
		var straight_h: bool = mask == 3 or mask == 1 or mask == 2 or mask == 0
		var straight_v: bool = mask == 12 or mask == 4 or mask == 8
		if straight_h:
			var a_h: Vector3 = c - Vector3(half, 0, 0)
			var b_h: Vector3 = c + Vector3(half, 0, 0)
			# 칸 중심 c에서 비탈이 꺾일 때도 보도(2x2 격자)와 같은 면을 쓰도록 둘로 나눈다
			_road_sloped(st, t, c, mask, a_h, c, half, half, true, false)
			_road_sloped(st, t, c, mask, c, b_h, half, half, true, false)
		elif straight_v:
			var a_v: Vector3 = c - Vector3(0, 0, half)
			var b_v: Vector3 = c + Vector3(0, 0, half)
			_road_sloped(st, t, c, mask, a_v, c, half, half, true, false)
			_road_sloped(st, t, c, mask, c, b_v, half, half, true, false)
		else:
			_sloped_center(st, t, c, mask, half, Color(0, 0, 0, half * 0.4))
		for i: int in range(4):
			var d2: Vector2i = SmartPathfinder.DIRS[i]
			var d := Vector3(d2.x, 0, d2.y)
			if (mask >> i) & 1 == 0:
				continue
			var q: Vector2i = Vector2i(t["x"], t["y"]) + d2
			var nt: Dictionary = world.engine.tile_at(q)
			var far: Vector3 = c + d * 2.0
			var far_half: float = (half + _half(nt)) * 0.5
			var near_p: Vector3 = c + d * half
			near_p.y = _slope_y(t, c, mask, near_p.x, near_p.z)
			far.y = _slope_y(t, c, mask, far.x, far.z)
			_ramp_sloped(st, t, c, mask, near_p, far, half, far_half, city and ways > 2)
		# 건널목과 선로가 비켜 지나는 칸에는 가로등도 가로수도 세우지 않는다
		if t["rail_owner"] != "" or world.engine.crossing_near.has(int(t["y"]) * world._grid_w + int(t["x"])):
			continue
		if city and ways <= 2 and (straight_h or straight_v):
			var side := Vector3(0, 0, 1) if straight_h else Vector3(1, 0, 0)
			for k: float in [-1.0, 1.0]:
				var lp: Vector3 = c + side * k * (half + 0.12)
				lp.y = _slope_y(t, c, mask, lp.x, lp.z)
				lamps.append(Transform3D(Basis.looking_at(-side * k, Vector3.UP).scaled(Vector3.ONE * 0.25), lp))
		if city and ways > 2 and era >= 2 and ModelLib.names().has("traffic_light_a"):
			for k: float in [-1.0, 1.0]:
				var tp: Vector3 = c + Vector3(half + 0.14, 0, half + 0.14) * k
				tp.y = _slope_y(t, c, mask, tp.x, tp.z)
				(props.get_or_add("traffic_light_a", []) as Array).append(Transform3D(Basis.looking_at(Vector3(0, 0, -k), Vector3.UP).scaled(Vector3.ONE * 0.25), tp))
		if city and ways == 2 and (straight_h or straight_v) and hash([t["y"], t["x"]]) % 3 != 0:
			var side := Vector3(0, 0, 1) if straight_h else Vector3(1, 0, 0)
			var along := Vector3(1, 0, 0) if straight_h else Vector3(0, 0, 1)
			for k: float in [-1.0, 1.0]:
				for z: float in [-1.1, 1.1]:
					var p_roll: int = absi(hash([map_seed, t["y"], z, k, t["x"]]))
					# 휴대폰 화질(낮음)에서는 길가 소품 수를 4분의 1로 줄인다(40% -> 10%)
					var put_prop: bool = (p_roll % 10 == 0) if low else (p_roll % 5 < 2)
					if not kinds.is_empty() and put_prop:
						var pick: Array = kinds[absi(hash([map_seed, t["x"], k, t["y"], z])) % kinds.size()]
						var spot: Vector3 = c + side * k * (half + float(pick[3])) + along * z * 0.5
						spot.y = _slope_y(t, c, mask, spot.x, spot.z)
						var look: Vector3 = (along * k) if bool(pick[4]) else (-side * k)
						(props.get_or_add(pick[0], []) as Array).append(Transform3D(Basis.looking_at(look, Vector3.UP).scaled(Vector3.ONE * 0.25), spot))
					var tr_p: Vector3 = c + side * k * (half + 0.42) + along * z
					tr_p.y = _slope_y(t, c, mask, tr_p.x, tr_p.z)
					trees.append(Transform3D(Basis(Vector3.UP, float(hash([t["x"], z, k]) % 628) * 0.01).scaled(Vector3.ONE * 0.25), tr_p))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	ModelPlacer.place(root, "lamp_2000" if era >= 3 else "lamp_1950", lamps, [], 95.0 if low else 150.0)
	var steam_added: bool = false
	for id: String in props:
		var far: float = (48.0 if id == "traffic_light_a" else 32.0) if low else (75.0 if id == "traffic_light_a" else 52.0)
		ModelPlacer.place(root, id, props[id], [], far, id == "traffic_light_a")
		if not low and not steam_added and id in ["manhole_steam_a", "food_cart_a"]:
			var smoke_pts: Array = ModelLib.anchors(id).get("smoke", [])
			if not smoke_pts.is_empty():
				world.add_smoke(root, (props[id][0] as Transform3D) * (smoke_pts[0] as Vector3), 0.35)
				steam_added = true
	if Lands.world(world.engine) != "space":
		world.plant_street(root, trees)


static func _half(t: Dictionary) -> float:
	return CITY_HALF if t.get("lot", "") == "road" else (FAST_HALF if t.get("fast_road", false) else RURAL_HALF)


# 시골 길의 모퉁이: 두 변의 가운데를 잇는 둥근 길
func _bend(st: SurfaceTool, t: Dictionary, c: Vector3, mask: int) -> void:
	var dirs: Array = []
	for i: int in range(4):
		if (mask >> i) & 1:
			dirs.append(SmartPathfinder.DIRS[i])
	var ends: Array = []
	var wide: Array = []
	for d: Vector2i in dirs:
		var nt: Dictionary = world.engine.tile_at(Vector2i(t["x"], t["y"]) + d)
		var e: Vector3 = c + Vector3(d.x, 0, d.y) * 2.0
		e.y = (world.road_y(nt) + world.road_y(t)) * 0.5 + LIFT
		ends.append(e)
		wide.append((_half(t) + _half(nt)) * 0.5)
	var pivot := Vector3(ends[0].x + ends[1].x - c.x, c.y, ends[0].z + ends[1].z - c.z)
	var from: Vector3 = Vector3(ends[0].x, 0, ends[0].z) - Vector3(pivot.x, 0, pivot.z)
	var to: Vector3 = Vector3(ends[1].x, 0, ends[1].z) - Vector3(pivot.x, 0, pivot.z)
	var turn: float = from.signed_angle_to(to, Vector3.UP)
	var n: int = 8
	for k: int in range(n):
		var u0: float = float(k) / float(n)
		var u1: float = float(k + 1) / float(n)
		var pts: Array = []
		var uv: Array = []
		var hs: Array = []
		for u: float in [u0, u1]:
			var out: Vector3 = from.normalized().rotated(Vector3.UP, turn * u)
			var h: float = lerpf(wide[0], wide[1], u)
			var y: float = lerpf(ends[0].y, ends[1].y, u)
			for side: float in [-1.0, 0.0, 1.0]:
				var p: Vector3 = pivot + out * (2.0 + side * h)
				p.y = maxf(y, world.sample_height(p.x, p.z) + 0.025)   # 안쪽 땅이 높으면 흙이 길 위로 올라온다
				pts.append(p)
				uv.append(Vector2(side * h * 4.0, u * PI * 4.0))
				hs.append(h * 0.4)
		for i: int in ([0, 1, 3, 1, 4, 3, 1, 2, 4, 2, 5, 4] if turn > 0.0 else [0, 3, 1, 1, 3, 4, 1, 4, 2, 2, 4, 5]):
			st.set_normal(Vector3.UP)
			st.set_color(Color(0, 1, _fast, hs[i]))
			st.set_uv(uv[i])
			st.add_vertex(pts[i])


# 교차로·모퉁이 가운데 차도를 2x2 비탈 격자로 그려 비탈 위 보도가 아스팔트를 뚫고 올라오지 않게 한다.
func _sloped_center(st: SurfaceTool, t: Dictionary, c: Vector3, mask: int, half: float, col: Color) -> void:
	var xs: Array[float] = [c.x - half, c.x, c.x + half]
	var zs: Array[float] = [c.z - half, c.z, c.z + half]
	var ys: Array = []
	for iz: int in range(3):
		for ix: int in range(3):
			ys.append(_slope_y(t, c, mask, xs[ix], zs[iz]))
	var meters: float = half * 4.0
	var us: Array[float] = [-meters, 0.0, meters]
	for iz: int in range(2):
		for ix: int in range(2):
			var p0 := Vector3(xs[ix], ys[iz * 3 + ix], zs[iz])
			var p1 := Vector3(xs[ix + 1], ys[iz * 3 + ix + 1], zs[iz])
			var p2 := Vector3(xs[ix + 1], ys[(iz + 1) * 3 + ix + 1], zs[iz + 1])
			var p3 := Vector3(xs[ix], ys[(iz + 1) * 3 + ix], zs[iz + 1])
			var n: Vector3 = (p3 - p0).cross(p1 - p0).normalized()
			if n.y < 0.0:
				n = -n
			var pts: Array = [p0, p1, p2, p3]
			var uvs: Array = [Vector2(us[ix], us[iz]), Vector2(us[ix + 1], us[iz]), Vector2(us[ix + 1], us[iz + 1]), Vector2(us[ix], us[iz + 1])]
			for k: int in [0, 1, 2, 0, 2, 3]:
				st.set_normal(n); st.set_color(col); st.set_uv(uvs[k]); st.add_vertex(pts[k])


func _ramp_sloped(st: SurfaceTool, t: Dictionary, c: Vector3, mask: int, a: Vector3, b: Vector3, h0: float, h1: float, crossing: bool) -> void:
	if crossing:
		var d := Vector3(b.x - a.x, 0, b.z - a.z)
		var cut: Vector3 = a + d.normalized() * 0.62
		cut.y = _slope_y(t, c, mask, cut.x, cut.z)
		_road_sloped(st, t, c, mask, a, cut, h0, h0, false, true)
		_road_sloped(st, t, c, mask, cut, b, h0, h1, true, false)
	else:
		_road_sloped(st, t, c, mask, a, b, h0, h1, true, false)


# a에서 b로 가는 차도 한 토막(각 모서리를 _slope_y로 맞춰 횡단 경사에서도 보도 위에 정확히 놓인다).
func _road_sloped(st: SurfaceTool, t: Dictionary, c: Vector3, mask: int, a: Vector3, b: Vector3, h0: float, h1: float, marks: bool, crossing: bool) -> void:
	var f := Vector3(b.x - a.x, 0, b.z - a.z).normalized()
	var r := Vector3(-f.z, 0, f.x)
	var pts: Array = [a - r * h0, a + r * h0, b + r * h1, b - r * h1]
	for j: int in range(4):
		var p: Vector3 = pts[j]
		p.y = _slope_y(t, c, mask, p.x, p.z)
		pts[j] = p
	var along0: float = (a.x * absf(f.x) + a.z * absf(f.z)) * 4.0
	var along1: float = (b.x * absf(f.x) + b.z * absf(f.z)) * 4.0
	var uv: Array = [Vector2(-h0 * 4.0, along0), Vector2(h0 * 4.0, along0), Vector2(h1 * 4.0, along1), Vector2(-h1 * 4.0, along1)]
	var half: Array = [h0, h0, h1, h1]
	var n: Vector3 = (pts[3] - pts[0]).cross(pts[1] - pts[0]).normalized()
	if n.y < 0.0:
		n = -n
	for i: int in [0, 1, 2, 0, 2, 3]:
		st.set_normal(n)
		st.set_color(Color(0, 1.0 if marks else 0.0, 1.0 if crossing else _fast, float(half[i]) * 0.4))
		st.set_uv(uv[i])
		st.add_vertex(pts[i])


func _flat(st: SurfaceTool, c: Vector3, x: Vector3, z: Vector3, col: Color, meters: float) -> void:
	var pts: Array = [c - x - z, c + x - z, c + x + z, c - x + z]
	var uv: Array = [Vector2(-meters, -meters), Vector2(meters, -meters), Vector2(meters, meters), Vector2(-meters, meters)]
	for i: int in [0, 1, 2, 0, 2, 3]:
		st.set_normal(Vector3.UP); st.set_color(col); st.set_uv(uv[i]); st.add_vertex(pts[i])


func _lane(st: SurfaceTool, c: Vector3, d: Vector3, reach: float, h0: float, h1: float, marks: bool) -> void:
	_road(st, c - d * reach, c + d * reach, h0, h1, marks, false)


func _ramp(st: SurfaceTool, a: Vector3, b: Vector3, h0: float, h1: float, stop_line: bool, crossing: bool) -> void:
	if crossing:
		var d: Vector3 = (b - a)
		var cut: Vector3 = a + d.normalized() * 0.62
		_road(st, a, cut, h0, h0, false, true)
		_road(st, cut, b, h0, h1, true, false)
	else:
		_road(st, a, b, h0, h1, true, false)


# a에서 b로 가는 차도 한 토막. 반폭은 h0에서 h1로 바뀐다.
func _road(st: SurfaceTool, a: Vector3, b: Vector3, h0: float, h1: float, marks: bool, crossing: bool) -> void:
	var f := Vector3(b.x - a.x, 0, b.z - a.z).normalized()
	var r := Vector3(-f.z, 0, f.x)
	var pts: Array = [a - r * h0, a + r * h0, b + r * h1, b - r * h1]
	var along0: float = (a.x * absf(f.x) + a.z * absf(f.z)) * 4.0
	var along1: float = (b.x * absf(f.x) + b.z * absf(f.z)) * 4.0
	var uv: Array = [Vector2(-h0 * 4.0, along0), Vector2(h0 * 4.0, along0), Vector2(h1 * 4.0, along1), Vector2(-h1 * 4.0, along1)]
	var half: Array = [h0, h0, h1, h1]
	var n: Vector3 = r.cross(b - a).normalized()
	if n.y < 0.0:
		n = -n
	for i: int in [0, 1, 2, 0, 2, 3]:
		st.set_normal(n)
		st.set_color(Color(0, 1.0 if marks else 0.0, 1.0 if crossing else _fast, float(half[i]) * 0.4))
		st.set_uv(uv[i])
		st.add_vertex(pts[i])
