class_name WorldGen
extends RefCounted

# 지형·도시·산업 배치. 상태는 TycoonEngine이 갖고, 여기에는 규칙만 둔다.


static func generate_world(eng: TycoonEngine) -> void:
	var w: int = eng.state["width"]
	var h: int = eng.state["height"]
	var preset: String = eng.state["config"]["preset"]
	var start_era: int = eng.state["era"]

	var tiles: Array[Dictionary] = _terrain(eng, w, h, preset)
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
		if t["terrain"] == "water" or t["terrain"] == "mountain" or t["town_id"] != "" or (big and int(t["elevation"]) > 1):
			continue
		var ok: bool = true
		for other: Dictionary in eng.state["towns"]:
			ok = ok and Vector2(other["x"], other["y"]).distance_to(Vector2(x, y)) >= gap
		if not ok or (big and _flat_share(eng, Vector2i(x, y), 7) < 0.62):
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
			TownSystem.grow(eng, town)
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


# 무작위로 빈 자리를 찾아 산업을 놓는다. 자리가 없으면 빈 Dictionary.
static func try_place_industry(eng: TycoonEngine, kind: String) -> Dictionary:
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
		return int(eng.tile_at(pos)["elevation"]) <= 1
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
	for p: Vector2i in industry_cells(eng, pos):
		var c: Dictionary = eng.tile_at(p)
		c["industry_id"] = ind["id"]
		if c["terrain"] == "forest" and kind != "forest_camp":
			c["terrain"] = "grass"
	eng.state["industries"].append(ind)
	return ind
