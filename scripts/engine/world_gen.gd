class_name WorldGen
extends RefCounted

# 지형·도시·산업 배치. 상태는 TycoonEngine이 갖고, 여기에는 규칙만 둔다.


static func generate_world(eng: TycoonEngine) -> void:
	var w: int = eng.state["width"]
	var h: int = eng.state["height"]
	var preset: String = eng.state["config"]["preset"]
	var start_era: int = eng.state["era"]

	var noise := FastNoiseLite.new()
	noise.seed = eng.rng.randi()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.085
	noise.fractal_octaves = 4

	var fnoise := FastNoiseLite.new()
	fnoise.seed = eng.rng.randi()
	fnoise.frequency = 0.14

	var water_thr: float = -0.05 if preset == "archipelago" else (-0.34 if preset == "highland" else -0.22)
	var hill_thr: float = 0.14 if preset == "highland" else 0.28
	var mtn_thr: float = 0.36 if preset == "highland" else 0.50

	var river_horiz: bool = eng.rng.randf() < 0.5
	var river_center: float = eng.rng.randf_range(0.38, 0.62)
	var river_phase: float = eng.rng.randf_range(0.0, TAU)

	var tiles: Array[Dictionary] = []
	for y in range(h):
		for x in range(w):
			var n: float = noise.get_noise_2d(float(x), float(y))
			var nx: float = (float(x) / float(w - 1)) * 2.0 - 1.0
			var ny: float = (float(y) / float(h - 1)) * 2.0 - 1.0
			var edge: float = maxf(absf(nx), absf(ny))
			if preset == "archipelago":
				n -= pow(edge, 2.2) * 0.45
			elif edge > 0.80:
				n -= (edge - 0.80) * 1.9

			var is_river: bool = false
			if preset != "archipelago":
				if river_horiz:
					var ty: float = float(h) * river_center + sin(float(x) * 0.23 + river_phase) * 2.3
					is_river = absf(float(y) - ty) < 0.9
				else:
					var tx: float = float(w) * river_center + sin(float(y) * 0.23 + river_phase) * 2.3
					is_river = absf(float(x) - tx) < 0.9

			var terrain: String = "grass"
			var elev: int = 1
			if is_river or n < water_thr:
				terrain = "water"
				elev = 0
			elif n >= mtn_thr:
				terrain = "mountain"
				elev = 4
			elif n >= hill_thr:
				terrain = "hill"
				elev = 3 if n > (hill_thr + mtn_thr) * 0.5 else 2
			else:
				if fnoise.get_noise_2d(float(x), float(y)) > 0.14:
					terrain = "forest"
				elev = 1

			tiles.append({
				"x": x, "y": y,
				"terrain": terrain, "elevation": elev,
				"rail_owner": "", "rail_level": 0, "road_owner": "",
				"bridge": "", "tunnel": "", "damaged": false,
				"town_id": "", "industry_id": "", "station_id": ""
			})

	# Mark beaches adjacent to water
	for y in range(h):
		for x in range(w):
			var t: Dictionary = tiles[y * w + x]
			if t["terrain"] == "grass":
				for d in SmartPathfinder.DIRS:
					var nx: int = x + d.x
					var ny: int = y + d.y
					if nx >= 0 and ny >= 0 and nx < w and ny < h and tiles[ny * w + nx]["terrain"] == "water":
						t["terrain"] = "coast"
						break
	eng.state["tiles"] = tiles

	# Place 6 Global Cities
	var city_names: Array[String] = GameData.GLOBAL_TOWNS.duplicate()
	for i in range(city_names.size() - 1, 0, -1):
		var j: int = eng.rng.randi_range(0, i)
		var tmp: String = city_names[i]
		city_names[i] = city_names[j]
		city_names[j] = tmp

	var attempts: int = 0
	while eng.state["towns"].size() < 6 and attempts < 450:
		attempts += 1
		var x: int = eng.rng.randi_range(3, w - 4)
		var y: int = eng.rng.randi_range(3, h - 4)
		var t: Dictionary = tiles[y * w + x]
		if t["terrain"] == "water" or t["terrain"] == "mountain" or t["town_id"] != "":
			continue
		var too_close: bool = false
		for existing in eng.state["towns"]:
			if Vector2(existing["x"], existing["y"]).distance_to(Vector2(x, y)) < 6.8:
				too_close = true
				break
		if too_close:
			continue
		var tid: String = "town_%d" % (eng.state["towns"].size() + 1)
		eng.state["towns"].append({
			"id": tid,
			"name": city_names[eng.state["towns"].size()],
			"x": x, "y": y,
			"population": eng.rng.randi_range(1600, 5200) + (start_era - 1) * 2000,
			"service_score": 0, "served": 0,
			"era_style": start_era
		})
		t["town_id"] = tid
		t["terrain"] = "grass"
		t["elevation"] = 1

	# Place balanced starter supply chains
	var kinds: Array[String] = ["coal_mine", "coal_mine", "iron_mine", "forest_camp", "steel_mill", "goods_factory", "goods_factory"]
	for e in range(2, start_era + 1):
		for k in GameData.get_new_era_industries(e):
			kinds.append(k)
	for kind in kinds:
		try_place_industry(eng, kind)


# 무작위로 빈 자리를 찾아 산업을 놓는다. 자리가 없으면 빈 Dictionary.
static func try_place_industry(eng: TycoonEngine, kind: String) -> Dictionary:
	var w: int = eng.state["width"]
	var h: int = eng.state["height"]
	for _a: int in range(220):
		var pos := Vector2i(eng.rng.randi_range(2, w - 3), eng.rng.randi_range(2, h - 3))
		if industry_site_ok(eng, pos):
			return place_industry(eng, kind, pos)
	return {}


static func industry_site_ok(eng: TycoonEngine, pos: Vector2i) -> bool:
	if pos.x < 1 or pos.y < 1 or pos.x >= int(eng.state["width"]) - 1 or pos.y >= int(eng.state["height"]) - 1:
		return false
	var t: Dictionary = eng.tile_at(pos)
	if t["terrain"] == "water" or t["terrain"] == "mountain":
		return false
	if t["town_id"] != "" or t["industry_id"] != "" or t["station_id"] != "" or t["rail_owner"] != "" or t["road_owner"] != "":
		return false
	for town: Dictionary in eng.state["towns"]:
		if Vector2(town["x"], town["y"]).distance_to(Vector2(pos)) < 3.2:
			return false
	for ind: Dictionary in eng.state["industries"]:
		if Vector2(ind["x"], ind["y"]).distance_to(Vector2(pos)) < 3.4:
			return false
	return true


static func place_industry(eng: TycoonEngine, kind: String, pos: Vector2i) -> Dictionary:
	var def: Dictionary = GameData.INDUSTRIES[kind]
	var t: Dictionary = eng.tile_at(pos)
	var ind: Dictionary = {
		"id": "ind_%d" % eng._next_id(), "kind": kind, "name": def["name"],
		"x": pos.x, "y": pos.y, "level": 1,
		"produces": def["produces"].duplicate(), "accepts": def["accepts"].duplicate(),
		"input_buffer": {}, "base_rate": float(def["rate"]), "owner_shares": {},
		"priority_company": "", "valuation": int(def["val"]), "quarterly_profit": 0
	}
	t["industry_id"] = ind["id"]
	if t["terrain"] == "forest" and kind != "forest_camp":
		t["terrain"] = "grass"
	eng.state["industries"].append(ind)
	return ind
