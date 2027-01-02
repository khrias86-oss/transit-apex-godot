class_name WorldGen
extends RefCounted

# 지형·도시·산업 배치. 상태는 TycoonEngine이 갖고, 여기에는 규칙만 둔다.

const RELIEF_MAX_ELEV: int = 12       # 높낮이 지도 최대 높이 단계(0=물, 1~12=육지)
const RELIEF_HILL_MIN: int = 5        # 언덕 지형 시작 단계
const RELIEF_MTN_MIN: int = 9         # 산 지형 시작 단계
const RELIEF_CLIFF_DROP: int = 4      # 절벽 최소 단차(이웃과 3단계 초과)
const RELIEF_TOWN_MAX_ELEV: int = 6   # 도시 중심 최대 높이
const RELIEF_STATION_LEN: int = 5     # 도시마다 확보할 평지 역 자리 길이(큰 지도)
const RELIEF_STATION_SITES: int = 2   # 도시마다 확보할 평지 역 자리 최소 개수


# 새 지도 config에 "relief": true가 있을 때만 0~12단계 높낮이 규칙을 켠다.
# 옛 저장과 기본 config(단위 시험)는 false로 옛 높이를 그대로 유지한다.
static func is_relief(state: Dictionary) -> bool:
	return bool((state.get("config", {}) as Dictionary).get("relief", false))


static func generate_world(eng: TycoonEngine) -> void:
	var w: int = eng.state["width"]
	var h: int = eng.state["height"]
	var preset: String = eng.state["config"]["preset"]
	var start_era: int = eng.state["era"]
	# 자유 경영 '네 대륙' 지도는 본토 150×150을 먼저 만든 뒤 3막과 같은 함수로 300×300으로 넓힌다
	var want_continents: bool = preset == Continents.PRESET_ID and w >= Continents.BASE_SIZE and h >= Continents.BASE_SIZE
	var gen_preset: String = "balanced" if preset == Continents.PRESET_ID else preset
	if want_continents:
		w = Continents.BASE_SIZE
		h = Continents.BASE_SIZE
		eng.state["width"] = w
		eng.state["height"] = h

	eng.state["towns"] = []
	eng.state["industries"] = []
	eng.water_size = PackedInt32Array()

	var tiles: Array[Dictionary] = _terrain_relief(eng, w, h, gen_preset) if is_relief(eng.state) else _terrain(eng, w, h, gen_preset)
	eng.state["tiles"] = tiles
	_place_towns(eng, start_era)

	# 시작 산업. 지도가 넓을수록 많다
	var kinds: Array[String] = []
	for e: int in range(1, start_era + 1):
		kinds.append_array(GameData.get_new_era_industries(e))
	if Lands.world(eng) == "space":
		kinds = GameData.space_industries()
	var want: int = industry_count(w, h)
	if want <= 8 and Lands.world(eng) == "earth":
		kinds.clear()
		kinds.append_array(["coal_mine", "coal_mine", "iron_mine", "forest_camp", "steel_mill", "goods_factory", "goods_factory"])
		for e: int in range(2, start_era + 1):
			kinds.append_array(GameData.get_new_era_industries(e))
		want = kinds.size()
	elif Lands.world(eng) == "earth":
		# 한 바퀴 놓고 남는 자리는 최신 산업부터 채운다. 하나뿐이라 너무 먼 공장이 없게 한다
		for _k: int in range(2):
			for e: int in range(start_era, 0, -1):
				kinds.append_array(GameData.get_new_era_industries(e))
		want = mini(60, want + (start_era - 1) * 3)
	for i: int in range(want):
		try_place_industry(eng, kinds[i % kinds.size()])
	if want_continents:
		Continents.expand(eng)


static func town_count(w: int, h: int) -> int:
	return clampi(roundi(float(w * h) / 1800.0), 6, GameData.GLOBAL_TOWNS.size())


static func industry_count(w: int, h: int) -> int:
	return clampi(roundi(float(w * h) / 480.0), 7, 60)


# 땅 모양. 큰 지도는 대륙·산맥·언덕을 따로 겹치고, 산에서 바다로 강을 흘린다.
static func _terrain(eng: TycoonEngine, w: int, h: int, preset: String) -> Array[Dictionary]:
	var big: bool = w > 60
	var noise := FastNoiseLite.new()
	noise.seed = eng.rng.randi()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.022 if big else 0.085
	noise.fractal_octaves = 5 if big else 4
	var fnoise := FastNoiseLite.new()
	fnoise.seed = eng.rng.randi()
	fnoise.frequency = 0.07 if big else 0.14
	var ridge := FastNoiseLite.new()
	ridge.seed = eng.rng.randi()
	ridge.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	ridge.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	ridge.frequency = 0.013
	ridge.fractal_octaves = 3

	var land_def: Dictionary = Lands.LIST.get(preset, Lands.LIST["balanced"])
	var water_thr: float = land_def["water"]
	var hill_thr: float = land_def["hill"]
	var mtn_thr: float = land_def["mtn"]
	var no_sea: bool = water_thr < -5.0
	var river_horiz: bool = eng.rng.randf() < 0.5
	var river_center: float = eng.rng.randf_range(0.38, 0.62)
	var river_phase: float = eng.rng.randf_range(0.0, TAU)

	var land := PackedFloat32Array()
	land.resize(w * h)
	for y: int in range(h):
		for x: int in range(w):
			var n: float = noise.get_noise_2d(float(x), float(y))
			var nx: float = (float(x) / float(w - 1)) * 2.0 - 1.0
			var ny: float = (float(y) / float(h - 1)) * 2.0 - 1.0
			var edge: float = maxf(absf(nx), absf(ny))
			if preset == "archipelago":
				n -= pow(edge, 2.2) * 0.45
			elif edge > 0.80 and not no_sea:
				n -= (edge - 0.80) * 1.9
			if big:
				# 능선이 이어지는 산맥. 바닷가까지 내려오지 않게 땅 높이로 눌러 준다
				var r: float = maxf(0.0, ridge.get_noise_2d(float(x), float(y)) - (0.34 if preset == "highland" else 0.46))
				n = n * 0.62 + r * 1.9 * (1.0 if no_sea else clampf((n - water_thr) * 3.0, 0.0, 1.0))
			land[y * w + x] = n
	var river := PackedByteArray()
	river.resize(w * h)
	if big:
		for _i: int in range(int(land_def["rivers"])):
			_carve_river(eng, land, river, w, h, water_thr, mtn_thr)
	elif preset != "archipelago" and not no_sea:
		for y: int in range(h):
			for x: int in range(w):
				var along: float = float(x) if river_horiz else float(y)
				var mid: float = float(h if river_horiz else w) * river_center + sin(along * 0.23 + river_phase) * 2.3
				if absf((float(y) if river_horiz else float(x)) - mid) < 0.9:
					river[y * w + x] = 1

	for _i: int in range(int((land_def["rule"] as Dictionary).get("craters", 0)) * w * h / 22500):
		_dig_crater(eng, land, w, h, hill_thr, mtn_thr)

	var tiles: Array[Dictionary] = []
	for y: int in range(h):
		for x: int in range(w):
			var n: float = land[y * w + x]
			var terrain: String = "grass"
			var elev: int = 1
			if river[y * w + x] == 1 or n < water_thr:
				terrain = "water"
				elev = 0
			elif n >= mtn_thr:
				terrain = "mountain"
				elev = 4
			elif n >= hill_thr:
				terrain = "hill"
				elev = 3 if n > (hill_thr + mtn_thr) * 0.5 else 2
			elif fnoise.get_noise_2d(float(x), float(y)) > float(land_def["forest"]):
				terrain = "forest"
			tiles.append({
				"x": x, "y": y,
				"terrain": terrain, "elevation": elev,
				"rail_owner": "", "rail_level": 0, "road_owner": "",
				"bridge": "", "tunnel": "", "damaged": false,
				"town_id": "", "industry_id": "", "station_id": ""
			})
	for y: int in range(h):
		for x: int in range(w):
			var t: Dictionary = tiles[y * w + x]
			if not no_sea and (t["terrain"] == "grass" or (big and t["terrain"] == "forest")):
				for d: Vector2i in SmartPathfinder.DIRS:
					var nx: int = x + d.x
					var ny: int = y + d.y
					if nx >= 0 and ny >= 0 and nx < w and ny < h and tiles[ny * w + nx]["terrain"] == "water":
						t["terrain"] = "coast"
						break
	return tiles


# 높낮이 지도(relief=true): 0(물)~12단계. 완만한 굴곡 + 산줄기 + 이웃과 3단계 초과 절벽.
static func _terrain_relief(eng: TycoonEngine, w: int, h: int, preset: String) -> Array[Dictionary]:
	var big: bool = w > 60
	var noise := FastNoiseLite.new()
	noise.seed = eng.rng.randi()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.019 if big else 0.075
	noise.fractal_octaves = 5 if big else 4

	var undulate := FastNoiseLite.new()
	undulate.seed = eng.rng.randi()
	undulate.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	undulate.frequency = 0.055 if big else 0.14
	undulate.fractal_octaves = 3

	var ridge := FastNoiseLite.new()
	ridge.seed = eng.rng.randi()
	ridge.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	ridge.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	ridge.frequency = 0.015 if big else 0.05
	ridge.fractal_octaves = 3

	var fault := FastNoiseLite.new()
	fault.seed = eng.rng.randi()
	fault.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	fault.frequency = 0.022 if big else 0.065
	fault.fractal_octaves = 2

	var fnoise := FastNoiseLite.new()
	fnoise.seed = eng.rng.randi()
	fnoise.frequency = 0.07 if big else 0.14

	var land_def: Dictionary = Lands.LIST.get(preset, Lands.LIST["balanced"])
	var water_thr: float = land_def["water"]
	var hill_thr: float = land_def["hill"]
	var mtn_thr: float = land_def["mtn"]
	var no_sea: bool = water_thr < -5.0
	var river_horiz: bool = eng.rng.randf() < 0.5
	var river_center: float = eng.rng.randf_range(0.38, 0.62)
	var river_phase: float = eng.rng.randf_range(0.0, TAU)

	var land := PackedFloat32Array()
	land.resize(w * h)
	for y: int in range(h):
		for x: int in range(w):
			var n: float = noise.get_noise_2d(float(x), float(y))
			var nx: float = (float(x) / float(maxi(1, w - 1))) * 2.0 - 1.0
			var ny: float = (float(y) / float(maxi(1, h - 1))) * 2.0 - 1.0
			var edge: float = maxf(absf(nx), absf(ny))
			if preset == "archipelago":
				n -= pow(edge, 2.2) * 0.45
			elif edge > 0.80 and not no_sea:
				n -= (edge - 0.80) * 1.9
			land[y * w + x] = n

	var river := PackedByteArray()
	river.resize(w * h)
	if big:
		for _i: int in range(int(land_def["rivers"])):
			_carve_river(eng, land, river, w, h, water_thr, mtn_thr)
	elif preset != "archipelago" and not no_sea:
		for y: int in range(h):
			for x: int in range(w):
				var along: float = float(x) if river_horiz else float(y)
				var mid: float = float(h if river_horiz else w) * river_center + sin(along * 0.23 + river_phase) * 2.3
				if absf((float(y) if river_horiz else float(x)) - mid) < 0.9:
					river[y * w + x] = 1

	for _i: int in range(int((land_def["rule"] as Dictionary).get("craters", 0)) * w * h / 22500):
		_dig_crater(eng, land, w, h, hill_thr, mtn_thr)

	# 지형 프리셋별 기복·산줄기·절벽 강도
	var base_gain: float = 9.2 if preset == "highland" else (4.6 if preset == "delta" else 7.0)
	var base_offset: float = 1.4 if preset == "highland" else 1.05
	var roll_amp: float = 1.55 if preset != "delta" else 1.05
	var ridge_thr: float = 0.18 if preset == "highland" else (0.46 if preset == "delta" else 0.30)
	var ridge_gain: float = 10.5 if preset == "highland" else (6.5 if preset == "delta" else 8.8)
	var fault_thr: float = 0.20 if preset == "highland" else (0.34 if preset == "delta" else 0.28)
	var fault_jump: float = 4.6 if preset == "highland" else 4.2

	var tiles: Array[Dictionary] = []
	tiles.resize(w * h)
	for y: int in range(h):
		for x: int in range(w):
			var idx: int = y * w + x
			var n: float = land[idx]
			var terrain: String = "grass"
			var elev: int = 1
			if river[idx] == 1 or n < water_thr:
				terrain = "water"
				elev = 0
			else:
				var above: float = (n + 0.55) if no_sea else (n - water_thr)
				var coast_fade: float = 1.0 if no_sea else clampf(above * 4.5, 0.0, 1.0)
				var hval: float = base_offset + clampf(above * base_gain, 0.0, 8.2)
				# 평지·구릉의 완만한 칸별 굴곡
				hval += undulate.get_noise_2d(float(x), float(y)) * roll_amp * (0.35 + 0.65 * coast_fade)
				# 능선이 이어지는 산줄기
				var r: float = maxf(0.0, ridge.get_noise_2d(float(x), float(y)) - ridge_thr)
				hval += r * ridge_gain * coast_fade
				# 지질 단층선: 경계에서 4단계 이상 솟는 절벽
				var f: float = fault.get_noise_2d(float(x), float(y))
				if f > fault_thr and coast_fade > 0.28:
					hval += fault_jump + clampf((f - fault_thr) * 3.5, 0.0, 1.6)
				elev = clampi(roundi(hval), 1, RELIEF_MAX_ELEV)
				if elev >= RELIEF_MTN_MIN:
					terrain = "mountain"
				elif elev >= RELIEF_HILL_MIN:
					terrain = "hill"
				elif fnoise.get_noise_2d(float(x), float(y)) > float(land_def["forest"]):
					terrain = "forest"
			tiles[idx] = {
				"x": x, "y": y,
				"terrain": terrain, "elevation": elev,
				"rail_owner": "", "rail_level": 0, "road_owner": "",
				"bridge": "", "tunnel": "", "damaged": false,
				"town_id": "", "industry_id": "", "station_id": ""
			}

	# 물과 맞닿은 낮은 땅(1~2단계)만 평탄한 해안(항구 가능)으로 두고, 높은 해안(3단계 이상)은 절벽으로 남긴다
	for y: int in range(h):
		for x: int in range(w):
			var t: Dictionary = tiles[y * w + x]
			if not no_sea and t["terrain"] != "water" and int(t["elevation"]) <= 2:
				for d: Vector2i in SmartPathfinder.DIRS:
					var nx: int = x + d.x
					var ny: int = y + d.y
					if nx >= 0 and ny >= 0 and nx < w and ny < h and tiles[ny * w + nx]["terrain"] == "water":
						t["terrain"] = "coast"
						t["elevation"] = 1
						break
	return tiles


# 운석 구덩이: 가장자리는 둥근 언덕, 안쪽은 평평하다. 큰 것은 드물다.
static func _dig_crater(eng: TycoonEngine, land: PackedFloat32Array, w: int, h: int, hill_thr: float, mtn_thr: float) -> void:
	var r: float = 2.0 + pow(eng.rng.randf(), 3.5) * 13.0
	var c := Vector2(eng.rng.randf_range(0.0, float(w)), eng.rng.randf_range(0.0, float(h)))
	for y: int in range(maxi(0, int(c.y - r * 1.4)), mini(h, int(c.y + r * 1.4) + 1)):
		for x: int in range(maxi(0, int(c.x - r * 1.4)), mini(w, int(c.x + r * 1.4) + 1)):
			var d: float = c.distance_to(Vector2(x, y)) / r
			var i: int = y * w + x
			if d < 0.78:
				land[i] = 0.0
			elif d < 1.12:
				land[i] = maxf(land[i], (mtn_thr if r > 9.0 and d > 0.88 and d < 1.0 else hill_thr) + 0.02)


# 높은 곳에서 시작해 낮은 쪽으로 구불구불 흘러 바다나 다른 강에 닿는다. 아래로 갈수록 넓어진다.
static func _carve_river(eng: TycoonEngine, land: PackedFloat32Array, river: PackedByteArray, w: int, h: int, water_thr: float, mtn_thr: float) -> void:
	var at := Vector2.ZERO
	var best: float = -INF
	for _i: int in range(60):
		var p := Vector2(eng.rng.randi_range(w / 8, w * 7 / 8), eng.rng.randi_range(h / 8, h * 7 / 8))
		var n: float = land[int(p.y) * w + int(p.x)]
		if n < mtn_thr and n > best and river[int(p.y) * w + int(p.x)] == 0:
			best = n
			at = p
	var heading: float = eng.rng.randf_range(0.0, TAU)
	var course: Array = []
	for step: int in range(420):
		var pick: float = heading
		var low: float = INF
		for k: int in range(-3, 4):
			var a: float = heading + float(k) * 0.32
			var q: Vector2 = at + Vector2(cos(a), sin(a)) * 3.0
			if q.x < 0.0 or q.y < 0.0 or q.x >= float(w) or q.y >= float(h):
				low = -INF
				pick = a
				break
			var n: float = land[int(q.y) * w + int(q.x)] + absf(float(k)) * 0.012 + eng.rng.randf() * 0.03
			if n < low:
				low = n
				pick = a
		heading = pick
		at += Vector2(cos(heading), sin(heading)) * 0.7
		if at.x < 0.0 or at.y < 0.0 or at.x >= float(w) or at.y >= float(h):
			break
		course.append(at)
		var here: int = int(at.y) * w + int(at.x)
		if land[here] < water_thr or (river[here] == 1 and step > 12):
			break
	for i: int in range(course.size()):
		var wide: float = lerpf(0.55, 1.45, float(i) / float(maxi(1, course.size())))
		var c: Vector2 = course[i]
		for dy: int in range(-2, 3):
			for dx: int in range(-2, 3):
				var q := Vector2(floorf(c.x) + dx, floorf(c.y) + dy)
				if q.x >= 0.0 and q.y >= 0.0 and q.x < float(w) and q.y < float(h) and (q + Vector2(0.5, 0.5)).distance_to(c) <= wide:
					river[int(q.y) * w + int(q.x)] = 1


static func _place_towns(eng: TycoonEngine, start_era: int) -> void:
	var w: int = eng.state["width"]
	var h: int = eng.state["height"]
	var city_names: Array[String] = (GameData.COLONIES if Lands.world(eng) == "space" else GameData.GLOBAL_TOWNS).duplicate()
	for i: int in range(city_names.size() - 1, 0, -1):
		var j: int = eng.rng.randi_range(0, i)
		var tmp: String = city_names[i]
		city_names[i] = city_names[j]
		city_names[j] = tmp
	var want: int = town_count(w, h)
	var big: bool = w > 60
	var relief: bool = is_relief(eng.state)
	var gap: float = 19.0 if big else 6.8
	var attempts: int = 0
	while eng.state["towns"].size() < want and attempts < 2400:
		attempts += 1
		if attempts % 400 == 0:
			gap *= 0.9
		var rim: int = 9 if big else 3
		var x: int = eng.rng.randi_range(rim, w - rim - 1)
		var y: int = eng.rng.randi_range(rim, h - rim - 1)
		var t: Dictionary = eng.tile_at(Vector2i(x, y))
		var max_center_e: int = RELIEF_TOWN_MAX_ELEV if relief else 1
		if t["terrain"] == "water" or t["terrain"] == "mountain" or t["town_id"] != "" or (big and int(t["elevation"]) > max_center_e):
			continue
		var ok: bool = true
		for other: Dictionary in eng.state["towns"]:
			ok = ok and Vector2(other["x"], other["y"]).distance_to(Vector2(x, y)) >= gap
		if not ok:
			continue
		if big:
			var share: float = _relief_town_share(eng, Vector2i(x, y), 7) if relief else _flat_share(eng, Vector2i(x, y), 7)
			if share < (0.56 if relief else 0.62):
				continue
		var n: int = (eng.state["towns"] as Array).size()
		var tid: String = "town_%d" % (n + 1)
		# 큰 지도에는 대도시 둘, 중소 도시, 작은 마을이 섞인다
		var pop: int = eng.rng.randi_range(1600, 5200) + (start_era - 1) * 2000
		if big:
			pop = eng.rng.randi_range(14000, 24000) if n < 2 else (eng.rng.randi_range(5000, 10000) if n < 6 else eng.rng.randi_range(1500, 3800))
			pop = int(float(pop) * (1.0 + 0.55 * float(start_era - 1))) if Lands.world(eng) == "earth" else pop / 2
		var town: Dictionary = {
			"id": tid, "name": city_names[n], "x": x, "y": y, "population": pop,
			"service_score": 0, "served": 0, "era_style": start_era
		}
		eng.state["towns"].append(town)
		if big:
			town.merge({"lots": [], "roads": [], "radius": 0.0})
			t["terrain"] = "grass"
			if relief:
				_grow_relief_town(eng, town)
				_ensure_town_station_sites(eng, town)
			else:
				TownSystem.grow(eng, town)
		else:
			if relief:
				t.merge({"town_id": tid, "terrain": "grass"}, true)
				_ensure_town_station_sites(eng, town)
			else:
				t.merge({"town_id": tid, "terrain": "grass", "elevation": 1}, true)


# 둘레가 평평한 땅인 비율
static func _flat_share(eng: TycoonEngine, c: Vector2i, r: int) -> float:
	var ok: int = 0
	for dy: int in range(-r, r + 1):
		for dx: int in range(-r, r + 1):
			var t: Dictionary = eng.tile_at(c + Vector2i(dx, dy))
			ok += 1 if t["terrain"] != "water" and int(t["elevation"]) <= 1 else 0
	return float(ok) / float((2 * r + 1) * (2 * r + 1))


# 높낮이 지도에서 언덕 도시가 들어설 만한 둘레 비율(물·산·급절벽이 아닌 완만한 구릉)
static func _relief_town_share(eng: TycoonEngine, c: Vector2i, r: int) -> float:
	var ce: int = int(eng.tile_at(c)["elevation"])
	var ok: int = 0
	for dy: int in range(-r, r + 1):
		for dx: int in range(-r, r + 1):
			var t: Dictionary = eng.tile_at(c + Vector2i(dx, dy))
			if t["terrain"] != "water" and t["terrain"] != "mountain" and absi(int(t["elevation"]) - ce) <= 4:
				ok += 1
	return float(ok) / float((2 * r + 1) * (2 * r + 1))


# 높낮이 지도 도시 성장: 칸마다 이웃 도시 칸과 1단계 이내 언덕만 따라가며 길과 건물을 짓는다.
static func _grow_relief_town(eng: TycoonEngine, town: Dictionary) -> void:
	var want: int = TownSystem.lots_for(int(town["population"]))
	var lots: Array = town["lots"]
	var roads: Array = town["roads"]
	var w: int = int(eng.state["width"])
	var h: int = int(eng.state["height"])
	var tid: String = town["id"]
	var center := Vector2i(town["x"], town["y"])
	var ct: Dictionary = eng.tile_at(center)
	ct.merge({"road_owner": TownSystem.PUBLIC, "lot": "road", "lot_town": tid, "terrain": "grass"}, true)
	roads.append(center.y * w + center.x)

	var heap := OpenHeap.new()
	var seen: Dictionary = {center.y * w + center.x: true}
	_push_relief_around(town, center, w, h, heap, seen)
	var guard: int = 0
	while lots.size() < want and not heap.is_empty() and guard < 4500:
		guard += 1
		var id: int = heap.pop()
		var p := Vector2i(id % w, id / w)
		var t: Dictionary = eng.tile_at(p)
		if t["terrain"] == "water" or t["terrain"] == "mountain" or t["town_id"] != "" or t["industry_id"] != "" or t["station_id"] != "":
			continue
		if not _relief_town_step_ok(eng, tid, p):
			continue
		var off := p - center
		var on_street: bool = posmod(off.x, TownSystem.BLOCK_W) == 0 or posmod(off.y, TownSystem.BLOCK_H) == 0
		if on_street:
			if t["road_owner"] == TownSystem.PUBLIC:
				continue
			t.merge({"road_owner": TownSystem.PUBLIC, "lot": "road", "lot_town": tid, "terrain": "grass"}, true)
			roads.append(id)
			_push_relief_around(town, p, w, h, heap, seen)
		else:
			if t["rail_owner"] != "" or t["road_owner"] != "":
				continue
			var order: int = lots.size()
			var near: float = float(order) / float(maxi(want, 24))
			var roll: float = float(absi(hash([tid, p.y, p.x])) % 997) / 997.0
			var kind: String = "house"
			if order == 1:
				kind = "public"
			elif roll < 0.07 and order > 5:
				kind = "park"
			elif roll < 0.12 and order > 8:
				kind = "public"
			elif near < 0.22 and want >= 24:
				kind = "office" if roll < 0.65 else "shop"
			elif near < 0.55 and roll < 0.5:
				kind = "shop"
			t.merge({"town_id": tid, "lot": kind, "lot_town": tid, "terrain": "grass"}, true)
			lots.append(id)
	var far: float = 0.0
	for l: int in lots:
		far = maxf(far, Vector2(l % w, l / w).distance_to(Vector2(center)))
	town["radius"] = far


static func _push_relief_around(town: Dictionary, p: Vector2i, w: int, h: int, heap: OpenHeap, seen: Dictionary) -> void:
	for d: Vector2i in SmartPathfinder.DIRS:
		var q: Vector2i = p + d
		if q.x < 2 or q.y < 2 or q.x >= w - 2 or q.y >= h - 2:
			continue
		var id: int = q.y * w + q.x
		if seen.has(id):
			continue
		seen[id] = true
		var off := q - Vector2i(town["x"], town["y"])
		var wobble: float = float(absi(hash([town["id"], q.x, q.y])) % 1000) / 1000.0
		var score: float = Vector2(off).length() + wobble * 2.4
		if posmod(off.x, TownSystem.BLOCK_W) == 0 or posmod(off.y, TownSystem.BLOCK_H) == 0:
			score -= 2.2 if off.x == 0 or off.y == 0 else 1.0
		heap.push(maxf(0.0, score + 4.0), id)


# 새로 편입할 도시 칸 p는 맞닿은 모든 기존 도시 칸과 고도 차가 1단계 이하여야 한다.
static func _relief_town_step_ok(eng: TycoonEngine, tid: String, p: Vector2i) -> bool:
	var w: int = int(eng.state["width"])
	var h: int = int(eng.state["height"])
	var ep: int = int(eng.tile_at(p)["elevation"])
	var has_neighbor: bool = false
	for d: Vector2i in SmartPathfinder.DIRS:
		var q: Vector2i = p + d
		if q.x < 0 or q.y < 0 or q.x >= w or q.y >= h:
			continue
		var nt: Dictionary = eng.tile_at(q)
		if String(nt.get("lot_town", "")) == tid or String(nt["town_id"]) == tid:
			has_neighbor = true
			if absi(ep - int(nt["elevation"])) > 1:
				return false
	return has_neighbor


# 도시마다 겹치지 않는 평지 기차역 자리가 최소 RELIEF_STATION_SITES(2)곳 있게 보장한다.
static func _ensure_town_station_sites(eng: TycoonEngine, town: Dictionary) -> void:
	var w: int = int(eng.state["width"])
	var h: int = int(eng.state["height"])
	var length: int = RELIEF_STATION_LEN if w > 60 else 1
	var center := Vector2i(town["x"], town["y"])
	var span: int = ceili(TownSystem.radius_of(town)) + (3 if w > 60 else 2)
	var used: Dictionary = {}
	var found: int = 0

	# 1) 이미 자연스럽게 평평한 역 자리가 2곳 이상 있는지 먼저 찾는다
	for dy: int in range(-span, span + 1):
		for dx: int in range(-span, span + 1):
			var p: Vector2i = center + Vector2i(dx, dy)
			for axis: String in (["h", "v"] if length > 1 else [""]):
				var cells: Array = BuildSystem.footprint(eng, "rail", p, length, axis)
				if _cells_overlap(cells, used):
					continue
				if BuildSystem.strip_error(eng, "player", "rail", cells) == "":
					found += 1
					for c: Vector2i in cells:
						used[c] = true
					if found >= RELIEF_STATION_SITES:
						return

	# 2) 부족하면 도시 외곽의 빈 땅을 골라 평지 역 터로 다듬는다
	var candidates: Array = []
	for dy: int in range(-span, span + 1):
		for dx: int in range(-span, span + 1):
			var p: Vector2i = center + Vector2i(dx, dy)
			for axis: String in (["h", "v"] if length > 1 else [""]):
				var cells: Array = BuildSystem.footprint(eng, "rail", p, length, axis)
				var valid_pad: bool = true
				var e_sum: int = 0
				for c: Vector2i in cells:
					if c.x < 2 or c.y < 2 or c.x >= w - 2 or c.y >= h - 2 or used.has(c):
						valid_pad = false
						break
					var ct: Dictionary = eng.tile_at(c)
					if ct["terrain"] == "water" or ct["town_id"] != "" or ct["industry_id"] != "" or ct["station_id"] != "" or ct["rail_owner"] != "" or ct["road_owner"] != "":
						valid_pad = false
						break
					e_sum += int(ct["elevation"])
				if not valid_pad:
					continue
				var target_e: int = clampi(roundi(float(e_sum) / float(cells.size())), 1, RELIEF_TOWN_MAX_ELEV)
				var cut_work: int = 0
				for c: Vector2i in cells:
					cut_work += absi(int(eng.tile_at(c)["elevation"]) - target_e)
				var score: float = Vector2(p).distance_to(Vector2(center)) * 1.4 + float(cut_work) * 2.2
				candidates.append([score, cells, target_e, axis])
	candidates.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	for cand: Array in candidates:
		var cells: Array = cand[1]
		if _cells_overlap(cells, used):
			continue
		var target_e: int = int(cand[2])
		var axis: String = String(cand[3])
		for c: Vector2i in cells:
			var ct: Dictionary = eng.tile_at(c)
			ct["elevation"] = target_e
			if ct["terrain"] in ["mountain", "hill", "forest"]:
				ct["terrain"] = "grass"
			used[c] = true
		# 역 양끝 진입 칸이 급절벽으로 막히지 않게 1단계 이내로 이어 준다
		if length > 1:
			var d := Vector2i(1, 0) if axis == "h" else Vector2i(0, 1)
			for end_p: Vector2i in [cells[0] - d, cells[cells.size() - 1] + d]:
				if end_p.x >= 1 and end_p.y >= 1 and end_p.x < w - 1 and end_p.y < h - 1:
					var et: Dictionary = eng.tile_at(end_p)
					if et["terrain"] != "water" and et["town_id"] == "" and et["industry_id"] == "" and et["station_id"] == "" and String(et.get("lot_town", "")) == "":
						var clamped: int = clampi(int(et["elevation"]), maxi(1, target_e - 1), mini(RELIEF_MAX_ELEV - 1, target_e + 1))
						if clamped != int(et["elevation"]):
							et["elevation"] = clamped
							if et["terrain"] == "mountain" and clamped < RELIEF_MTN_MIN:
								et["terrain"] = "hill" if clamped >= RELIEF_HILL_MIN else "grass"
		found += 1
		if found >= RELIEF_STATION_SITES:
			return


static func _cells_overlap(cells: Array, used: Dictionary) -> bool:
	for c: Vector2i in cells:
		if used.has(c):
			return true
	return false


# 무작위로 빈 자리를 찾아 산업을 놓는다. 자리가 없으면 빈 Dictionary.
static func try_place_industry(eng: TycoonEngine, kind: String) -> Dictionary:
	if Continents.is_expanded(eng.state):
		var pref: Rect2i = Continents.preferred_rect_for_industry(eng.state, kind)
		if pref.size.x > 0:
			var placed: Dictionary = Continents.try_place_industry_in_rect(eng, kind, pref)
			if not placed.is_empty():
				return placed
	var w: int = eng.state["width"]
	var h: int = eng.state["height"]
	for a: int in range(400):
		var pos := Vector2i(eng.rng.randi_range(2, w - 3), eng.rng.randi_range(2, h - 3))
		if industry_site_ok(eng, pos) and (a > 260 or _suits(eng, kind, pos)):
			return place_industry(eng, kind, pos)
	return {}


# 큰 배가 다닐 만한 물인가. 칸에 맞닿은 물웅덩이의 넓이(칸)를 돌려준다. 땅 모양은 바뀌지 않으므로 한 번만 센다.
const PORT_WATER: int = 220


static func open_water(eng: TycoonEngine, pos: Vector2i) -> int:
	var w: int = eng.state["width"]
	var h: int = eng.state["height"]
	if eng.water_size.size() != w * h:
		var size := PackedInt32Array()
		size.resize(w * h)
		for i: int in range(w * h):
			if size[i] != 0 or eng.state["tiles"][i]["terrain"] != "water":
				continue
			var pool: Array[int] = [i]
			size[i] = -1
			var k: int = 0
			while k < pool.size():
				var c := Vector2i(pool[k] % w, pool[k] / w)
				k += 1
				for d: Vector2i in SmartPathfinder.DIRS:
					var q: Vector2i = c + d
					if q.x < 0 or q.y < 0 or q.x >= w or q.y >= h:
						continue
					var j: int = q.y * w + q.x
					if size[j] == 0 and eng.state["tiles"][j]["terrain"] == "water":
						size[j] = -1
						pool.append(j)
			for j: int in pool:
				size[j] = pool.size()
		eng.water_size = size
	var best: int = 0
	for d: Vector2i in SmartPathfinder.DIRS:
		var q: Vector2i = pos + d
		if q.x >= 0 and q.y >= 0 and q.x < w and q.y < h:
			best = maxi(best, eng.water_size[q.y * w + q.x])
	return best


# 산업마다 어울리는 땅. 광산은 산기슭, 벌목장은 숲, 항만 시설은 바닷가.
static func _suits(eng: TycoonEngine, kind: String, pos: Vector2i) -> bool:
	if int(eng.state["width"]) <= 60:
		return true
	var place: String = GameData.INDUSTRIES[kind].get("place", "")
	if place == "":
		var max_flat: int = 4 if is_relief(eng.state) else 1
		return int(eng.tile_at(pos)["elevation"]) <= max_flat
	for dy: int in range(-2, 3):
		for dx: int in range(-2, 3):
			var q := pos + Vector2i(dx, dy)
			if q.x < 0 or q.y < 0 or q.x >= int(eng.state["width"]) or q.y >= int(eng.state["height"]):
				continue
			var t: Dictionary = eng.tile_at(q)
			match place:
				"hill":
					if t["terrain"] in ["hill", "mountain"]:
						return true
				"forest":
					if t["terrain"] == "forest" and absi(dx) + absi(dy) <= 1:
						return true
				"coast":
					if t["terrain"] == "water":
						return true
				"farm":
					if t["terrain"] != "grass" and absi(dx) + absi(dy) <= 1:
						return false
	return place == "farm"


# 산업이 차지하는 땅. 큰 지도에서는 3×3칸(48m×48m).
static func industry_cells(eng: TycoonEngine, pos: Vector2i) -> Array:
	if int(eng.state["width"]) <= 60:
		return [pos]
	var out: Array = []
	for dy: int in range(-1, 2):
		for dx: int in range(-1, 2):
			out.append(pos + Vector2i(dx, dy))
	return out


static func industry_site_ok(eng: TycoonEngine, pos: Vector2i) -> bool:
	if pos.x < 1 or pos.y < 1 or pos.x >= int(eng.state["width"]) - 1 or pos.y >= int(eng.state["height"]) - 1:
		return false
	var level: int = int(eng.tile_at(pos)["elevation"])
	for p: Vector2i in industry_cells(eng, pos):
		if p.x < 1 or p.y < 1 or p.x >= int(eng.state["width"]) - 1 or p.y >= int(eng.state["height"]) - 1:
			return false
		var t: Dictionary = eng.tile_at(p)
		if t["terrain"] == "water" or t["terrain"] == "mountain" or absi(int(t["elevation"]) - level) > 1:
			return false
		if t["town_id"] != "" or t["industry_id"] != "" or t["station_id"] != "" or t["rail_owner"] != "" or t["road_owner"] != "":
			return false
	for town: Dictionary in eng.state["towns"]:
		if Vector2(town["x"], town["y"]).distance_to(Vector2(pos)) < 3.2 + TownSystem.radius_of(town):
			return false
	for ind: Dictionary in eng.state["industries"]:
		if Vector2(ind["x"], ind["y"]).distance_to(Vector2(pos)) < (6.0 if int(eng.state["width"]) > 60 else 3.4):
			return false
	return true


static func place_industry(eng: TycoonEngine, kind: String, pos: Vector2i) -> Dictionary:
	var def: Dictionary = GameData.INDUSTRIES[kind]
	var ind: Dictionary = {
		"id": "ind_%d" % eng._next_id(), "kind": kind, "name": def["name"],
		"x": pos.x, "y": pos.y, "level": 1,
		"produces": def["produces"].duplicate(), "accepts": def["accepts"].duplicate(),
		"input_buffer": {}, "base_rate": float(def["rate"]), "owner_shares": {},
		"priority_company": "", "valuation": int(def["val"]), "quarterly_profit": 0
	}
	var relief: bool = is_relief(eng.state)
	var pad_elev: int = int(eng.tile_at(pos)["elevation"])
	for p: Vector2i in industry_cells(eng, pos):
		var c: Dictionary = eng.tile_at(p)
		c["industry_id"] = ind["id"]
		if relief:
			c["elevation"] = pad_elev
		if c["terrain"] == "forest" and kind != "forest_camp":
			c["terrain"] = "grass"
	eng.state["industries"].append(ind)
	return ind
