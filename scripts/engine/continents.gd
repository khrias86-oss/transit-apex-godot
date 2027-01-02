class_name Continents
extends RefCounted

# 3막 대륙 확장 규칙: 기존 150×150 지도를 왼쪽 위(0,0)에 그대로 두고 300×300 세계로 넓힌다.
# 좌표(x, y)는 하나도 바꾸지 않고, flat 칸 번호(y * width + x)만 새 폭에 맞춰 다시 매긴다.
# 나머지 세 구역에 자원·공업·농업/관광 대륙을 세우고, 대륙 사이는 너비 14칸을 넘는 바다로 나눈다.

const BASE_SIZE: int = 150
const EXPANDED_SIZE: int = 300
const SEA_GAP_MIN: int = 18        # 대륙 사이 최소 바다 너비(요구치 14칸 초과)
const INNER_EDGE_PAD: int = 15     # 동쪽·남쪽 대륙 안쪽 바다 여백(인접 대륙과 합쳐 33칸)
const OUTER_RIM_PAD: int = 8       # 300×300 바깥 가장자리 해로 여백
const PORT_SITES_MIN: int = 2      # 대륙마다 보장할 최소 항구 자리 수
const AIRPORT_SITES_MIN: int = 1   # 대륙마다 보장할 최소 공항 자리 수
const PORT_SITE_GAP: float = 14.0  # 같은 대륙 항구 자리 간 최소 거리
const PRESET_ID: String = "continents"
const ERR_CROSS_CONTINENT: String = "ERR_CROSS_CONTINENT"

const CONTINENT_DEFS: Array[Dictionary] = [
	{"id": "home", "name": "CONT_HOME", "kind": "home", "qx": 0, "qy": 0},
	{"id": "resource", "name": "CONT_RESOURCE", "kind": "resource", "qx": 1, "qy": 0},
	{"id": "industrial", "name": "CONT_INDUSTRIAL", "kind": "industrial", "qx": 0, "qy": 1},
	{"id": "agri", "name": "CONT_AGRI", "kind": "agri", "qx": 1, "qy": 1}
]

const CONTINENT_TOWNS: Dictionary = {
	"resource": ["Bergen", "Aberdeen", "Anchorage", "Kalgoorlie", "Stavanger"],
	"industrial": ["Nagoya", "Bilbao", "Antwerp", "Pittsburgh", "Genoa", "Essen"],
	"agri": ["Valencia", "Bordeaux", "Queenstown", "Palermo", "Fukuoka"]
}

const RAW_KINDS: Array[String] = [
	"coal_mine", "iron_mine", "quarry", "oil_rig", "silicon_quarry", "lithium_mine", "hydrogen_plant"
]
const FACTORY_KINDS: Array[String] = [
	"steel_mill", "goods_factory", "cement_plant", "refinery", "container_hub",
	"machine_works", "glass_works", "semi_fab", "biolab", "fulfillment", "gigafactory", "ev_plant"
]
const AGRI_KINDS: Array[String] = [
	"farm", "livestock", "food_plant", "forest_camp", "paper_mill"
]


# 대륙 성격별 지형 파라미터(물·언덕·산·숲 문턱, 산줄기 절삭·배율)
const TERRAIN_PARAMS: Dictionary = {
	"resource": {"water": -0.18, "hill": 0.14, "mtn": 0.38, "forest": 0.12, "rcut": 0.34, "rgain": 1.75},
	"industrial": {"water": -0.28, "hill": 0.34, "mtn": 0.56, "forest": 0.26, "rcut": 0.52, "rgain": 1.0},
	"agri": {"water": -0.22, "hill": 0.30, "mtn": 0.52, "forest": 0.08, "rcut": 0.48, "rgain": 1.15}
}


# 대륙 확장이 이미 적용된 세계인지 확인한다(옛 저장에도 안전하게 get으로 읽는다).
static func is_expanded(state: Dictionary) -> bool:
	return not (state.get("continents", []) as Array).is_empty()


# 지금 상태에서 300×300 대륙 확장을 할 수 있는가(지구 150×150 지도에서 한 번만).
static func can_expand(eng: TycoonEngine) -> bool:
	if is_expanded(eng.state):
		return false
	if int(eng.state["width"]) != BASE_SIZE or int(eng.state["height"]) != BASE_SIZE:
		return false
	return Lands.world(eng) == "earth"


# 육상 이동 수단(철도·도로·하이퍼루프)인지 판정한다. 배와 비행기는 대륙 사이를 건널 수 있다.
static func is_land_mode(mode: String) -> bool:
	var base: String = mode.trim_suffix("_fast")
	return base == "rail" or base == "road" or base == "hyperloop"


# 좌표 pos가 속한 대륙 id를 돌려준다. 확장 전이거나 범위 밖이면 빈 문자열.
static func continent_of(state: Dictionary, pos: Vector2i) -> String:
	var list: Array = state.get("continents", [])
	for c: Dictionary in list:
		if (c["rect"] as Rect2i).has_point(pos):
			return String(c["id"])
	return ""


# 좌표 pos가 속한 대륙의 Rect2i를 돌려준다.
static func rect_of(state: Dictionary, pos: Vector2i) -> Rect2i:
	var list: Array = state.get("continents", [])
	for c: Dictionary in list:
		var r: Rect2i = c["rect"]
		if r.has_point(pos):
			return r
	return Rect2i()


# 두 좌표가 서로 다른 대륙에 속하는지 확인한다.
static func crosses_continents(state: Dictionary, a: Vector2i, b: Vector2i) -> bool:
	if not is_expanded(state):
		return false
	var ca: String = continent_of(state, a)
	var cb: String = continent_of(state, b)
	return ca != "" and cb != "" and ca != cb


# 경로의 점 목록 안에 서로 다른 대륙에 걸친 점이 있는지 확인한다.
static func points_cross_continents(state: Dictionary, points: Array) -> bool:
	if not is_expanded(state) or points.size() < 2:
		return false
	var first: String = ""
	for raw_p: Variant in points:
		var p: Vector2i = Vector2i(raw_p) if raw_p is Vector2 else raw_p
		var cid: String = continent_of(state, p)
		if cid == "":
			continue
		if first == "":
			first = cid
		elif cid != first:
			return true
	return false


# 대륙 사이 깊은 바다 해협 구역인가(새 대륙 쪽 바다 여백). 다리·터널 건설을 막는 데 쓴다.
static func in_deep_strait(state: Dictionary, pos: Vector2i) -> bool:
	if not is_expanded(state):
		return false
	# 기존 본토(0..149, 0..149) 안의 강·호수는 건드리지 않는다
	if pos.x < BASE_SIZE and pos.y < BASE_SIZE:
		return false
	# 본토와 새 대륙 사이의 18칸 해협 + 새 대륙 간 내측 해협
	if pos.x >= BASE_SIZE and pos.x < BASE_SIZE + SEA_GAP_MIN - 2:
		return true
	if pos.y >= BASE_SIZE and pos.y < BASE_SIZE + SEA_GAP_MIN - 2:
		return true
	if pos.x >= BASE_SIZE and pos.y >= BASE_SIZE - INNER_EDGE_PAD + 2 and pos.y < BASE_SIZE:
		return true
	if pos.y >= BASE_SIZE and pos.x >= BASE_SIZE - INNER_EDGE_PAD + 2 and pos.x < BASE_SIZE:
		return true
	return false


# 시대 진행으로 새 산업이 생길 때 성격에 맞는 대륙 구역을 돌려준다.
static func preferred_rect_for_industry(state: Dictionary, kind: String) -> Rect2i:
	if not is_expanded(state):
		return Rect2i()
	var want_kind: String = ""
	if RAW_KINDS.has(kind):
		want_kind = "resource"
	elif FACTORY_KINDS.has(kind):
		want_kind = "industrial"
	elif AGRI_KINDS.has(kind):
		want_kind = "agri"
	if want_kind == "":
		return Rect2i()
	for c: Dictionary in state.get("continents", []):
		if String(c["kind"]) == want_kind:
			return c["rect"]
	return Rect2i()


# 150×150 지도를 300×300 네 대륙 세계로 한 번만 넓힌다.
static func expand(eng: TycoonEngine) -> bool:
	if not can_expand(eng):
		return false
	var old_w: int = int(eng.state["width"])
	var old_h: int = int(eng.state["height"])
	var new_w: int = old_w * 2
	var new_h: int = old_h * 2

	# 1) tiles 배열을 300×300으로 확장하고, 기존 150×150 타일은 왼쪽 위에 좌표 그대로 옮긴다.
	var old_tiles: Array = eng.state["tiles"]
	var new_tiles: Array[Dictionary] = []
	new_tiles.resize(new_w * new_h)
	for y: int in range(old_h):
		var old_row: int = y * old_w
		var new_row: int = y * new_w
		for x: int in range(old_w):
			new_tiles[new_row + x] = old_tiles[old_row + x]
		for x: int in range(old_w, new_w):
			new_tiles[new_row + x] = _water_tile(x, y)
	for y: int in range(old_h, new_h):
		var new_row: int = y * new_w
		for x: int in range(new_w):
			new_tiles[new_row + x] = _water_tile(x, y)

	eng.state["width"] = new_w
	eng.state["height"] = new_h
	(eng.state["config"] as Dictionary)["width"] = new_w
	(eng.state["config"] as Dictionary)["height"] = new_h
	eng.state["tiles"] = new_tiles

	# 2) flat 칸 번호(y * width + x)를 저장해 둔 모든 곳을 새 폭(300)으로 다시 매긴다.
	_remap_indices(eng, old_w, new_w)

	# 3) 대륙 메타데이터 등록
	var continents: Array = []
	for def: Dictionary in CONTINENT_DEFS:
		var qx: int = int(def["qx"])
		var qy: int = int(def["qy"])
		continents.append({
			"id": def["id"],
			"name": def["name"],
			"rect": Rect2i(qx * old_w, qy * old_h, old_w, old_h),
			"kind": def["kind"],
			"opened": true,
			"port_sites": [],
			"airport_sites": []
		})
	eng.state["continents"] = continents

	# 4) 본토 동·남쪽 가장자리 빈 육지가 새 바다와 맞닿게 됐으므로 해안으로 갱신한다.
	_refresh_home_outer_coast(eng, old_w, old_h)

	# 5) 새 대륙 3곳의 지형 생성(대륙 간 바다 너비 >= 18칸 보장)
	var relief: bool = WorldGen.is_relief(eng.state)
	for c: Dictionary in continents:
		if String(c["kind"]) == "home":
			continue
		var box: Rect2i = _land_box(c)
		_generate_continent_terrain(eng, c, box, relief)

	# 6) 새 대륙별 성격에 맞는 도시와 산업 배치
	var era: int = int(eng.state["era"])
	for c: Dictionary in continents:
		if String(c["kind"]) == "home":
			continue
		var box: Rect2i = _land_box(c)
		_place_continent_towns(eng, c, box, era, relief)
		_place_continent_industries(eng, c, box, era)

	# 7) 주 대양 물웅덩이 크기를 한 번 계산한 뒤, 대륙마다 항구 2곳·평지 공항 1곳 이상을 보장한다.
	eng.water_size = PackedInt32Array()
	var main_ocean_pos := Vector2i(old_w + 5, old_h + 5)
	var main_ocean_size: int = WorldGen.open_water(eng, main_ocean_pos)
	var coast_changed: bool = false
	for c: Dictionary in continents:
		if _ensure_continent_ports(eng, c, main_ocean_size):
			coast_changed = true
	if coast_changed:
		eng.water_size = PackedInt32Array()
		main_ocean_size = WorldGen.open_water(eng, main_ocean_pos)
		for c: Dictionary in continents:
			c["port_sites"] = _find_valid_ports(eng, c, main_ocean_size)

	for c: Dictionary in continents:
		if String(c["kind"]) == "home":
			continue
		_ensure_continent_airports(eng, c)

	# 8) 색인·선로 점유·건널목·자산 캐시 재구축
	eng.mark_index_dirty()
	eng.crossing_version = -1
	eng.crossings.clear()
	eng.crossing_near.clear()
	eng.shut.clear()
	eng.track_worth = {}
	Traffic.rebuild(eng)
	eng.infra_version += 1
	eng._push_news("NEWS_CONTINENTS_OPENED", [], "era")
	eng.structures_changed.emit()
	eng.world_rebuilt.emit()
	return true


static func _water_tile(x: int, y: int) -> Dictionary:
	return {
		"x": x, "y": y,
		"terrain": "water", "elevation": 0,
		"rail_owner": "", "rail_level": 0, "road_owner": "",
		"bridge": "", "tunnel": "", "damaged": false,
		"town_id": "", "industry_id": "", "station_id": ""
	}


# old_w 기준 flat 인덱스를 new_w 기준으로 변환한다.
static func _remap_tid(tid: int, old_w: int, new_w: int) -> int:
	return (tid / old_w) * new_w + (tid % old_w)


# body/ahead 키(tid * 4 + lane)를 새 폭으로 변환한다.
static func _remap_bk(bk: int, old_w: int, new_w: int) -> int:
	var lane: int = bk % 4
	var tid: int = bk / 4
	return _remap_tid(tid, old_w, new_w) * 4 + lane


static func _remap_indices(eng: TycoonEngine, old_w: int, new_w: int) -> void:
	for town: Dictionary in eng.state["towns"]:
		if town.has("lots"):
			var lots: Array = town["lots"]
			for i: int in range(lots.size()):
				lots[i] = _remap_tid(int(lots[i]), old_w, new_w)
		if town.has("roads"):
			var roads: Array = town["roads"]
			for i: int in range(roads.size()):
				roads[i] = _remap_tid(int(roads[i]), old_w, new_w)

	for route: Dictionary in eng.state["routes"]:
		if route.has("tile_ids"):
			var ids: PackedInt32Array = route["tile_ids"]
			for i: int in range(ids.size()):
				ids[i] = _remap_tid(ids[i], old_w, new_w)
			route["tile_ids"] = ids

	for v: Dictionary in eng.state["vehicles"]:
		var body: Array = v.get("body", [])
		for i: int in range(body.size()):
			body[i] = _remap_bk(int(body[i]), old_w, new_w)
		var ahead: Array = v.get("ahead", [])
		for i: int in range(ahead.size()):
			ahead[i] = _remap_bk(int(ahead[i]), old_w, new_w)
		var run: Array = v.get("run", [])
		for i: int in range(run.size()):
			run[i] = _remap_tid(int(run[i]), old_w, new_w)
		var wish: int = int(v.get("wish", -1))
		if wish >= Traffic.DOUBLE_WISH:
			v["wish"] = Traffic.DOUBLE_WISH + _remap_bk(wish - Traffic.DOUBLE_WISH, old_w, new_w)
		elif wish >= 0:
			v["wish"] = _remap_tid(wish, old_w, new_w)


# 본토의 새 바다 접경(x=149, y=149)의 빈 평지·숲만 coast로 표시한다. 시설·좌표는 건드리지 않는다.
static func _refresh_home_outer_coast(eng: TycoonEngine, old_w: int, old_h: int) -> void:
	var new_w: int = int(eng.state["width"])
	var tiles: Array = eng.state["tiles"]
	var relief: bool = WorldGen.is_relief(eng.state)
	for y: int in range(old_h):
		var t: Dictionary = tiles[y * new_w + (old_w - 1)]
		_mark_rim_coast(t, relief)
	for x: int in range(old_w):
		var t: Dictionary = tiles[(old_h - 1) * new_w + x]
		_mark_rim_coast(t, relief)


static func _mark_rim_coast(t: Dictionary, relief: bool) -> void:
	if t["terrain"] in ["grass", "forest"] and t["town_id"] == "" and t["industry_id"] == "" \
			and t["station_id"] == "" and t["rail_owner"] == "" and t["road_owner"] == "":
		if not relief or int(t["elevation"]) <= 2:
			t["terrain"] = "coast"
			if relief:
				t["elevation"] = 1


# 각 새 대륙의 육지가 들어갈 안전 사각형(대륙 간 바다 너비 >= 18칸 보장).
static func _land_box(cont: Dictionary) -> Rect2i:
	var r: Rect2i = cont["rect"]
	var kind: String = String(cont["kind"])
	match kind:
		"resource":   # 북동(150..299, 0..149): 왼쪽 18칸, 아래 15칸, 위·오른쪽 8칸 바다
			return Rect2i(r.position.x + SEA_GAP_MIN, r.position.y + OUTER_RIM_PAD,
				r.size.x - SEA_GAP_MIN - OUTER_RIM_PAD, r.size.y - OUTER_RIM_PAD - INNER_EDGE_PAD)
		"industrial": # 남서(0..149, 150..299): 위 18칸, 오른쪽 15칸, 왼쪽·아래 8칸 바다
			return Rect2i(r.position.x + OUTER_RIM_PAD, r.position.y + SEA_GAP_MIN,
				r.size.x - OUTER_RIM_PAD - INNER_EDGE_PAD, r.size.y - SEA_GAP_MIN - OUTER_RIM_PAD)
		"agri":       # 남동(150..299, 150..299): 왼쪽 18칸, 위 18칸, 오른쪽·아래 8칸 바다
			return Rect2i(r.position.x + SEA_GAP_MIN, r.position.y + SEA_GAP_MIN,
				r.size.x - SEA_GAP_MIN - OUTER_RIM_PAD, r.size.y - SEA_GAP_MIN - OUTER_RIM_PAD)
		_:
			return r


# 대륙 성격에 맞춘 지형 생성(자원=산지·만, 공업=넓은 평원, 농업·관광=완만한 구릉과 숲).
static func _generate_continent_terrain(eng: TycoonEngine, cont: Dictionary, box: Rect2i, relief: bool) -> void:
	var kind: String = String(cont["kind"])
	var w: int = int(eng.state["width"])
	var tiles: Array = eng.state["tiles"]

	var noise := FastNoiseLite.new()
	noise.seed = eng.rng.randi()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.022
	noise.fractal_octaves = 4

	var fnoise := FastNoiseLite.new()
	fnoise.seed = eng.rng.randi()
	fnoise.frequency = 0.065

	var ridge := FastNoiseLite.new()
	ridge.seed = eng.rng.randi()
	ridge.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	ridge.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	ridge.frequency = 0.017
	ridge.fractal_octaves = 3

	var tp: Dictionary = TERRAIN_PARAMS.get(kind, TERRAIN_PARAMS["agri"])
	var water_thr: float = float(tp["water"])
	var hill_thr: float = float(tp["hill"])
	var mtn_thr: float = float(tp["mtn"])
	var forest_thr: float = float(tp["forest"])
	var ridge_cut: float = float(tp["rcut"])
	var ridge_gain: float = float(tp["rgain"])

	var bx0: int = box.position.x
	var by0: int = box.position.y
	var bw: int = box.size.x
	var bh: int = box.size.y
	var cx: float = float(bx0) + float(bw) * 0.5
	var cy: float = float(by0) + float(bh) * 0.5
	var rx: float = float(bw) * 0.5
	var ry: float = float(bh) * 0.5

	for y: int in range(by0, by0 + bh):
		var dy: float = (float(y) - cy) / ry
		var row: int = y * w
		for x: int in range(bx0, bx0 + bw):
			var dx: float = (float(x) - cx) / rx
			var edge: float = maxf(absf(dx), absf(dy))
			var radial: float = sqrt(dx * dx + dy * dy)
			var n: float = noise.get_noise_2d(float(x), float(y)) + 0.16
			# 섬 윤곽을 자연스럽게 바다로 떨어뜨려 사각형 절단면을 없앤다
			if radial > 0.72:
				n -= (radial - 0.72) * 1.65
			if edge > 0.84:
				n -= (edge - 0.84) * 3.2
			if n < water_thr:
				continue
			var r: float = maxf(0.0, ridge.get_noise_2d(float(x), float(y)) - ridge_cut)
			var land_n: float = n * 0.68 + r * ridge_gain * clampf((n - water_thr) * 3.0, 0.0, 1.0)
			var t: Dictionary = tiles[row + x]
			var terrain: String = "grass"
			var elev: int = 1
			if relief:
				var hval: float = 1.1 + clampf((land_n - water_thr) * (8.5 if kind == "resource" else 5.8), 0.0, 10.5)
				elev = clampi(roundi(hval), 1, WorldGen.RELIEF_MAX_ELEV)
				if elev >= WorldGen.RELIEF_MTN_MIN:
					terrain = "mountain"
				elif elev >= WorldGen.RELIEF_HILL_MIN:
					terrain = "hill"
				elif fnoise.get_noise_2d(float(x), float(y)) > forest_thr:
					terrain = "forest"
			else:
				if land_n >= mtn_thr:
					terrain = "mountain"
					elev = 4
				elif land_n >= hill_thr:
					terrain = "hill"
					elev = 3 if land_n > (hill_thr + mtn_thr) * 0.5 else 2
				elif fnoise.get_noise_2d(float(x), float(y)) > forest_thr:
					terrain = "forest"
			t["terrain"] = terrain
			t["elevation"] = elev

	# 해안 표시: 물과 맞닿은 낮은 육지를 coast로 지정한다
	for y: int in range(by0, by0 + bh):
		var row: int = y * w
		for x: int in range(bx0, bx0 + bw):
			var t: Dictionary = tiles[row + x]
			if t["terrain"] == "water":
				continue
			var low_ok: bool = (int(t["elevation"]) <= 2) if relief else (t["terrain"] in ["grass", "forest"])
			if not low_ok:
				continue
			if tiles[row + x - 1]["terrain"] == "water" or tiles[row + x + 1]["terrain"] == "water" \
					or tiles[(y - 1) * w + x]["terrain"] == "water" or tiles[(y + 1) * w + x]["terrain"] == "water":
				t["terrain"] = "coast"
				if relief:
					t["elevation"] = 1


# 대륙 성격에 맞는 도시를 놓는다(자원=소도시 2, 공업=대도시 4, 농업·관광=중소 관광도시 3).
static func _place_continent_towns(eng: TycoonEngine, cont: Dictionary, box: Rect2i, era: int, relief: bool) -> void:
	var kind: String = String(cont["kind"])
	var want: int = 2 if kind == "resource" else (4 if kind == "industrial" else 3)
	var pool: Array = (CONTINENT_TOWNS.get(kind, []) as Array).duplicate()
	for i: int in range(pool.size() - 1, 0, -1):
		var j: int = eng.rng.randi_range(0, i)
		var tmp: Variant = pool[i]
		pool[i] = pool[j]
		pool[j] = tmp

	var placed: int = 0
	var gap: float = 24.0 if kind == "resource" else 20.0
	var attempts: int = 0
	var max_e: int = WorldGen.RELIEF_TOWN_MAX_ELEV if relief else 1
	while placed < want and attempts < 900:
		attempts += 1
		if attempts % 250 == 0:
			gap *= 0.85
		var x: int = eng.rng.randi_range(box.position.x + 8, box.end.x - 9)
		var y: int = eng.rng.randi_range(box.position.y + 8, box.end.y - 9)
		var t: Dictionary = eng.tile_at(Vector2i(x, y))
		if t["terrain"] == "water" or t["terrain"] == "mountain" or t["town_id"] != "" or int(t["elevation"]) > max_e:
			continue
		var far_ok: bool = true
		for other: Dictionary in eng.state["towns"]:
			if Vector2(other["x"], other["y"]).distance_to(Vector2(x, y)) < gap:
				far_ok = false
				break
		if not far_ok:
			continue
		var share: float = WorldGen._relief_town_share(eng, Vector2i(x, y), 6) if relief else WorldGen._flat_share(eng, Vector2i(x, y), 6)
		if share < (0.48 if attempts < 500 else 0.30):
			continue
		var n: int = (eng.state["towns"] as Array).size()
		var tid: String = "town_%d" % (n + 1)
		var pop: int = _town_pop_for(eng, kind, placed, era)
		var tname: String = String(pool[placed % pool.size()])
		var town: Dictionary = {
			"id": tid, "name": tname, "x": x, "y": y, "population": pop,
			"service_score": 0, "served": 0, "era_style": era,
			"continent": String(cont["id"]),
			"lots": [], "roads": [], "radius": 0.0
		}
		eng.state["towns"].append(town)
		t["terrain"] = "grass"
		if relief:
			WorldGen._grow_relief_town(eng, town)
			WorldGen._ensure_town_station_sites(eng, town)
		else:
			TownSystem.grow(eng, town)
		placed += 1


static func _town_pop_for(eng: TycoonEngine, kind: String, idx: int, era: int) -> int:
	var scale: float = 1.0 + 0.40 * float(maxi(0, era - 1))
	match kind:
		"resource":
			return int(float(eng.rng.randi_range(1800, 4200)) * (1.0 + 0.25 * float(maxi(0, era - 1))))
		"industrial":
			var base: int = eng.rng.randi_range(18000, 28000) if idx < 2 else eng.rng.randi_range(8000, 15000)
			return int(float(base) * scale)
		_: # agri
			return int(float(eng.rng.randi_range(5500, 11500)) * scale)


# 대륙 성격별 산업 목록: 원료는 자원 대륙, 가공 공장은 공업 대륙, 농축산·식품은 농업 대륙에 나눠 대륙 간 무역을 만든다.
static func _industries_for_kind(kind: String, era: int) -> Array[String]:
	var out: Array[String] = []
	match kind:
		"resource":
			if era >= 2:
				out.append_array(["oil_rig", "oil_rig", "oil_rig", "coal_mine", "coal_mine", "iron_mine", "iron_mine", "quarry"])
			else:
				out.append_array(["coal_mine", "coal_mine", "iron_mine", "iron_mine", "quarry", "forest_camp"])
			if era >= 3:
				out.append_array(["silicon_quarry", "silicon_quarry"])
			if era >= 4:
				out.append_array(["lithium_mine", "lithium_mine"])
			if era >= 5:
				out.append("hydrogen_plant")
		"industrial":
			if era >= 2:
				out.append_array(["refinery", "refinery", "steel_mill", "steel_mill", "goods_factory", "goods_factory", "container_hub", "machine_works"])
			else:
				out.append_array(["steel_mill", "steel_mill", "goods_factory", "goods_factory", "cement_plant", "goods_factory"])
			if era >= 3:
				out.append_array(["semi_fab", "biolab", "fulfillment"])
			if era >= 4:
				out.append_array(["gigafactory", "ev_plant"])
		"agri":
			out.append_array(["farm", "farm", "livestock", "livestock", "food_plant", "food_plant", "forest_camp", "paper_mill"])
	return out


static func _place_continent_industries(eng: TycoonEngine, cont: Dictionary, box: Rect2i, era: int) -> void:
	var kinds: Array[String] = _industries_for_kind(String(cont["kind"]), era)
	for kind: String in kinds:
		try_place_industry_in_rect(eng, kind, box)


# 지정한 구역(대륙) 안에 산업을 놓는다. WorldGen.try_place_industry에서도 공용으로 쓴다.
static func try_place_industry_in_rect(eng: TycoonEngine, kind: String, rect: Rect2i) -> Dictionary:
	var w: int = int(eng.state["width"])
	var h: int = int(eng.state["height"])
	var x0: int = maxi(2, rect.position.x + 2)
	var y0: int = maxi(2, rect.position.y + 2)
	var x1: int = mini(w - 3, rect.end.x - 3)
	var y1: int = mini(h - 3, rect.end.y - 3)
	if x0 >= x1 or y0 >= y1:
		return {}
	for a: int in range(360):
		var pos := Vector2i(eng.rng.randi_range(x0, x1), eng.rng.randi_range(y0, y1))
		if WorldGen.industry_site_ok(eng, pos) and (a > 220 or WorldGen._suits(eng, kind, pos)):
			return WorldGen.place_industry(eng, kind, pos)
	return {}


# ===== 항구 자리 보장 (대륙마다 주 대양에 맞닿은 항구 자리 2곳 이상) =====
static func _find_valid_ports(eng: TycoonEngine, cont: Dictionary, main_ocean_size: int) -> Array:
	var r: Rect2i = cont["rect"]
	var w: int = int(eng.state["width"])
	var h: int = int(eng.state["height"])
	var tiles: Array = eng.state["tiles"]
	var cands: Array = []
	for y: int in range(maxi(1, r.position.y), mini(h - 1, r.end.y)):
		var row: int = y * w
		for x: int in range(maxi(1, r.position.x), mini(w - 1, r.end.x)):
			var t: Dictionary = tiles[row + x]
			if t["terrain"] != "coast":
				continue
			var p := Vector2i(x, y)
			if not _touches_open_ocean(eng, p, main_ocean_size):
				continue
			if BuildSystem.station_error(eng, "player", "port", p) != "":
				continue
			cands.append(p)
	var picked: Array = []
	for p: Vector2i in cands:
		var ok: bool = true
		for q: Vector2i in picked:
			if Vector2(p).distance_to(Vector2(q)) < PORT_SITE_GAP:
				ok = false
				break
		if ok:
			picked.append(p)
			if picked.size() >= PORT_SITES_MIN:
				break
	return picked


# p가 주 대양(main_ocean_size)에 직접 닿고, 바깥쪽으로 2칸 이상 트인 수로가 있는지 확인한다.
static func _touches_open_ocean(eng: TycoonEngine, p: Vector2i, main_ocean_size: int) -> bool:
	var w: int = int(eng.state["width"])
	var h: int = int(eng.state["height"])
	var tiles: Array = eng.state["tiles"]
	for d: Vector2i in SmartPathfinder.DIRS:
		var q1: Vector2i = p + d
		if q1.x < 0 or q1.y < 0 or q1.x >= w or q1.y >= h:
			continue
		var i1: int = q1.y * w + q1.x
		if tiles[i1]["terrain"] != "water" or eng.water_size[i1] != main_ocean_size:
			continue
		var q2: Vector2i = q1 + d
		if q2.x >= 0 and q2.y >= 0 and q2.x < w and q2.y < h:
			var i2: int = q2.y * w + q2.x
			if tiles[i2]["terrain"] == "water" and eng.water_size[i2] == main_ocean_size:
				return true
	return false


# 대륙에 주 대양 항구 자리가 2곳 미만이면, 해협 쪽 빈 해안을 다듬어 항구 자리를 확보한다.
# 지형을 바꿨으면 true를 돌려준다.
static func _ensure_continent_ports(eng: TycoonEngine, cont: Dictionary, main_ocean_size: int) -> bool:
	var found: Array = _find_valid_ports(eng, cont, main_ocean_size)
	cont["port_sites"] = found
	if found.size() >= PORT_SITES_MIN:
		return false

	var r: Rect2i = cont["rect"]
	var kind: String = String(cont["kind"])
	var w: int = int(eng.state["width"])
	var tiles: Array = eng.state["tiles"]
	var changed: bool = false

	# 대륙마다 주 대양 해협을 마주보는 방향(안쪽 스캔 방향)을 정한다
	var scans: Array = []
	match kind:
		"home":
			# 본토는 x=149(동쪽)와 y=149(남쪽)의 빈 가장자리만 살짝 낮춘다
			scans = [
				[Vector2i(r.end.x - 1, 45), Vector2i(-1, 0), Vector2i(0, 1)],
				[Vector2i(45, r.end.y - 1), Vector2i(0, -1), Vector2i(1, 0)]
			]
		"resource":
			scans = [
				[Vector2i(r.position.x + SEA_GAP_MIN, 45), Vector2i(1, 0), Vector2i(0, 1)],
				[Vector2i(r.position.x + SEA_GAP_MIN, 95), Vector2i(1, 0), Vector2i(0, 1)]
			]
		"industrial":
			scans = [
				[Vector2i(45, r.position.y + SEA_GAP_MIN), Vector2i(0, 1), Vector2i(1, 0)],
				[Vector2i(95, r.position.y + SEA_GAP_MIN), Vector2i(0, 1), Vector2i(1, 0)]
			]
		_: # agri
			scans = [
				[Vector2i(r.position.x + SEA_GAP_MIN, r.position.y + 45), Vector2i(1, 0), Vector2i(0, 1)],
				[Vector2i(r.position.x + 55, r.position.y + SEA_GAP_MIN), Vector2i(0, 1), Vector2i(1, 0)]
			]

	for sc: Array in scans:
		if found.size() >= PORT_SITES_MIN:
			break
		var start: Vector2i = sc[0]
		var inward: Vector2i = sc[1]
		var along: Vector2i = sc[2]
		var site: Vector2i = _carve_port_landing(eng, start, inward, along, kind == "home", found, tiles, w)
		if site.x >= 0:
			changed = true
			found.append(site)
	cont["port_sites"] = found
	return changed


static func _carve_port_landing(eng: TycoonEngine, start: Vector2i, inward: Vector2i, along: Vector2i, is_home: bool, existing: Array, tiles: Array, w: int) -> Vector2i:
	for shift: int in range(-20, 21, 3):
		var base: Vector2i = start + along * shift
		var p: Vector2i = base
		if not is_home:
			# 해협 쪽 물에서 안쪽 육지를 처음 만날 때까지 걸어 들어간다
			var hit: bool = false
			for step: int in range(36):
				var cur: Vector2i = base + inward * step
				if tiles[cur.y * w + cur.x]["terrain"] != "water":
					p = cur
					hit = true
					break
			if not hit:
				continue
		var too_close: bool = false
		for q: Vector2i in existing:
			if Vector2(p).distance_to(Vector2(q)) < PORT_SITE_GAP:
				too_close = true
				break
		if too_close:
			continue
		var back: Vector2i = p + inward
		if not BuildSystem._on_map(eng, p) or not BuildSystem._on_map(eng, back):
			continue
		var tp: Dictionary = tiles[p.y * w + p.x]
		var tb: Dictionary = tiles[back.y * w + back.x]
		if not _tile_free_for_grade(tp) or not _tile_free_for_grade(tb):
			continue
		if is_home and tp["terrain"] == "water":
			continue
		# 해안 칸(p)과 배후 평지(back)를 높이 1로 다듬는다
		tp["terrain"] = "coast"
		tp["elevation"] = 1
		if tb["terrain"] == "water" or tb["terrain"] == "mountain" or tb["terrain"] == "hill":
			tb["terrain"] = "grass"
		tb["elevation"] = 1
		return p
	return Vector2i(-1, -1)


# ===== 공항 평지 보장 (새 대륙마다 5×4 평지 공항 자리 1곳 이상) =====
static func _ensure_continent_airports(eng: TycoonEngine, cont: Dictionary) -> void:
	var box: Rect2i = _land_box(cont)
	var found: Array = []
	# 1) 대륙 안 도시 주변에서 이미 평평한 5×4 공항 자리를 먼저 찾는다
	var towns: Array = (eng.state["towns"] as Array).filter(func(t: Dictionary) -> bool:
		return String(t.get("continent", "")) == String(cont["id"]))
	for town: Dictionary in towns:
		var center := Vector2i(int(town["x"]), int(town["y"]))
		var spot: Vector2i = _find_flat_airport_near(eng, center, box, 18)
		if spot.x >= 0:
			found.append(spot)
			if found.size() >= AIRPORT_SITES_MIN:
				cont["airport_sites"] = found
				return

	# 2) 없으면 대륙 안 가장 큰 도시 근처(또는 대륙 중앙)에 5×4 평지를 다듬는다
	var anchor: Vector2i = Vector2i(int(towns[0]["x"]), int(towns[0]["y"])) if not towns.is_empty() else (box.position + box.size / 2)
	var pad: Vector2i = _grade_airport_pad(eng, anchor, box)
	if pad.x >= 0:
		found.append(pad)
	cont["airport_sites"] = found


static func _find_flat_airport_near(eng: TycoonEngine, center: Vector2i, box: Rect2i, span: int) -> Vector2i:
	for r: int in range(4, span + 1, 2):
		for dy: int in range(-r, r + 1, 2):
			for dx: int in range(-r, r + 1, 2):
				var p := center + Vector2i(dx, dy)
				if p.x < box.position.x + 4 or p.y < box.position.y + 4 or p.x >= box.end.x - 4 or p.y >= box.end.y - 4:
					continue
				var cells: Array = BuildSystem.footprint(eng, "airport", p, 1, "h")
				if BuildSystem.strip_error(eng, "player", "airport", cells) == "":
					return p
	return Vector2i(-1, -1)


static func _grade_airport_pad(eng: TycoonEngine, anchor: Vector2i, box: Rect2i) -> Vector2i:
	var best := Vector2i(-1, -1)
	var best_d: float = INF
	for y: int in range(box.position.y + 6, box.end.y - 6, 3):
		for x: int in range(box.position.x + 6, box.end.x - 6, 3):
			var p := Vector2i(x, y)
			var cells: Array = BuildSystem.footprint(eng, "airport", p, 1, "h")
			var ok: bool = true
			for c: Vector2i in cells:
				var ct: Dictionary = eng.tile_at(c)
				if ct["terrain"] == "water" or not _tile_free_for_grade(ct):
					ok = false
					break
			if not ok:
				continue
			var d: float = Vector2(p).distance_to(Vector2(anchor))
			if d < best_d:
				best_d = d
				best = p
	if best.x < 0:
		return Vector2i(-1, -1)
	var cells: Array = BuildSystem.footprint(eng, "airport", best, 1, "h")
	var target_e: int = clampi(int(eng.tile_at(best)["elevation"]), 1, 2)
	for c: Vector2i in cells:
		var ct: Dictionary = eng.tile_at(c)
		ct["terrain"] = "grass"
		ct["elevation"] = target_e
	return best


static func _tile_free_for_grade(t: Dictionary) -> bool:
	return t["town_id"] == "" and t["industry_id"] == "" and t["station_id"] == "" \
		and t["rail_owner"] == "" and t["road_owner"] == "" and String(t.get("lot_town", "")) == ""
