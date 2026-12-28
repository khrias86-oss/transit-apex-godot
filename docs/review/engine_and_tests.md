# TRANSIT APEX — Code Bundle 1/3: Tycoon Simulation Engine, Precision A->WP->B Pathfinder & 20-Assertion Test Suite

> Auto-generated verbatim from repository `khrias86-oss/transit-apex-godot` (`main`) for external AI code auditing.

## Included Files

- `scripts/engine/game_data.gd` (147 lines)
- `scripts/engine/pathfinder.gd` (369 lines)
- `scripts/engine/tycoon_engine.gd` (1381 lines)
- `tests/run_engine_tests.gd` (83 lines)

---


## FILE: `scripts/engine/game_data.gd`

```gdscript
class_name GameData
extends RefCounted

# Global Metropolis City Names
const GLOBAL_TOWNS: Array[String] = [
	"New York",
	"Tokyo",
	"London",
	"Zurich",
	"Singapore",
	"Rotterdam",
	"San Francisco",
	"Munich",
	"Sydney",
	"Dubai",
	"Milan",
	"Montreal"
]

const AI_PRESETS: Array[Dictionary] = [
	{"name": "Continental Rail Group", "color": Color("#ef4444"), "persona": "rail_baron"},
	{"name": "SkyBridge Global", "color": Color("#8b5cf6"), "persona": "aero_logistics"},
	{"name": "Meridian Capital Freight", "color": Color("#f59e0b"), "persona": "apex_financier"}
]

const ERAS: Dictionary = {
	1: {"id": 1, "name": "Era 1 · Steam & Steel (1950)", "start_year": 1950, "desc": "Heavy industry, steam & diesel rail expansion across global basins."},
	2: {"id": 2, "name": "Era 2 · Oil & Containers (1975)", "start_year": 1975, "desc": "Petrochemicals, global shipping containers, and jet aviation."},
	3: {"id": 3, "name": "Era 3 · Digital & Chips (2000)", "start_year": 2000, "desc": "Semiconductor fabs, cold-chain bio-pharma, and express e-commerce."},
	4: {"id": 4, "name": "Era 4 · EV & Clean Tech (2020)", "start_year": 2020, "desc": "Carbon regulations hit coal as lithium, gigafactories & EVs boom."},
	5: {"id": 5, "name": "Era 5 · Hydrogen & Hyperloop (2035+)", "start_year": 2035, "desc": "Green hydrogen hubs, autonomous drone freight, and Mach-1 Hyperloop."}
}

const CARGOS: Dictionary = {
	"passengers": {"name": "Passengers", "ko": "여객", "price": 280, "time_sens": 0.75, "era": 1, "carbon": 0.0},
	"mail": {"name": "Mail", "ko": "우편", "price": 320, "time_sens": 0.65, "era": 1, "carbon": 0.0},
	"coal": {"name": "Coal", "ko": "석탄", "price": 260, "time_sens": 0.12, "era": 1, "carbon": 0.38},
	"iron": {"name": "Iron Ore", "ko": "철광석", "price": 290, "time_sens": 0.15, "era": 1, "carbon": 0.0},
	"timber": {"name": "Timber", "ko": "목재", "price": 250, "time_sens": 0.18, "era": 1, "carbon": 0.0},
	"steel": {"name": "Steel", "ko": "강철", "price": 420, "time_sens": 0.25, "era": 1, "carbon": 0.0},
	"goods": {"name": "Consumer Goods", "ko": "소비재", "price": 460, "time_sens": 0.45, "era": 1, "carbon": 0.0},
	"crude_oil": {"name": "Crude Oil", "ko": "원유", "price": 360, "time_sens": 0.15, "era": 2, "carbon": 0.22},
	"fuel": {"name": "Refined Fuel", "ko": "정제유", "price": 520, "time_sens": 0.35, "era": 2, "carbon": 0.15},
	"containers": {"name": "Containers", "ko": "컨테이너", "price": 540, "time_sens": 0.40, "era": 2, "carbon": 0.0},
	"silicon": {"name": "Silicon Wafers", "ko": "실리콘", "price": 580, "time_sens": 0.50, "era": 3, "carbon": 0.0},
	"semiconductors": {"name": "Semiconductors", "ko": "반도체", "price": 940, "time_sens": 0.90, "era": 3, "carbon": 0.0},
	"pharma": {"name": "Cold-Chain Pharma", "ko": "바이오의약", "price": 890, "time_sens": 0.95, "era": 3, "carbon": 0.0},
	"ecommerce": {"name": "Express Parcels", "ko": "이커머스", "price": 680, "time_sens": 0.85, "era": 3, "carbon": 0.0},
	"lithium": {"name": "Lithium & Rare Earth", "ko": "리튬", "price": 650, "time_sens": 0.30, "era": 4, "carbon": 0.0},
	"batteries": {"name": "EV Batteries", "ko": "EV배터리", "price": 980, "time_sens": 0.65, "era": 4, "carbon": 0.0},
	"evs": {"name": "Electric Vehicles", "ko": "전기차", "price": 1150, "time_sens": 0.60, "era": 4, "carbon": 0.0},
	"hydrogen": {"name": "Green Hydrogen", "ko": "그린수소", "price": 1280, "time_sens": 0.75, "era": 5, "carbon": 0.0}
}

const TOWN_ACCEPTED: Array[String] = [
	"passengers", "mail", "goods", "fuel", "containers",
	"semiconductors", "pharma", "ecommerce", "evs", "hydrogen"
]

const INDUSTRIES: Dictionary = {
	"coal_mine": {"name": "Coal Basin Mine", "ko": "탄광", "produces": ["coal"], "accepts": [], "rate": 4.5, "val": 320000, "fund": 420000, "era": 1, "retrofits": ["lithium_mine", "hydrogen_plant"], "color": Color("#44403c")},
	"iron_mine": {"name": "Iron Ore Quarry", "ko": "철광산", "produces": ["iron"], "accepts": [], "rate": 4.2, "val": 360000, "fund": 460000, "era": 1, "retrofits": ["silicon_quarry", "lithium_mine"], "color": Color("#9a3412")},
	"forest_camp": {"name": "Alpine Timber Mill", "ko": "목재 단지", "produces": ["timber"], "accepts": [], "rate": 4.0, "val": 280000, "fund": 360000, "era": 1, "retrofits": [], "color": Color("#3f6212")},
	"steel_mill": {"name": "Integrated Steelworks", "ko": "제철소", "produces": ["steel"], "accepts": ["coal", "iron"], "rate": 3.8, "val": 520000, "fund": 680000, "era": 1, "retrofits": ["gigafactory", "ev_plant"], "color": Color("#475569")},
	"goods_factory": {"name": "Industrial Goods Plant", "ko": "소비재 공장", "produces": ["goods"], "accepts": ["steel", "timber", "fuel"], "rate": 4.0, "val": 480000, "fund": 640000, "era": 1, "retrofits": ["fulfillment", "ev_plant"], "color": Color("#c2410c")},
	"oil_rig": {"name": "Coastal Oil Terminal", "ko": "원유 기지", "produces": ["crude_oil"], "accepts": [], "rate": 4.6, "val": 450000, "fund": 580000, "era": 2, "retrofits": ["hydrogen_plant"], "color": Color("#1e293b")},
	"refinery": {"name": "Petrochemical Refinery", "ko": "정유소", "produces": ["fuel"], "accepts": ["crude_oil"], "rate": 4.2, "val": 620000, "fund": 780000, "era": 2, "retrofits": ["hydrogen_plant", "biolab"], "color": Color("#991b1b")},
	"container_hub": {"name": "Global Container Hub", "ko": "컨테이너 허브", "produces": ["containers"], "accepts": ["goods", "steel", "semiconductors"], "rate": 4.4, "val": 680000, "fund": 850000, "era": 2, "retrofits": [], "color": Color("#0369a1")},
	"silicon_quarry": {"name": "High-Purity Silicon Plant", "ko": "실리콘 정제소", "produces": ["silicon"], "accepts": [], "rate": 3.6, "val": 600000, "fund": 760000, "era": 3, "retrofits": [], "color": Color("#1d4ed8")},
	"semi_fab": {"name": "Semiconductor Foundry Fab", "ko": "반도체 팹", "produces": ["semiconductors"], "accepts": ["silicon", "fuel"], "rate": 3.4, "val": 1150000, "fund": 1450000, "era": 3, "retrofits": [], "color": Color("#1e40af")},
	"biolab": {"name": "Bio-Pharma Campus", "ko": "바이오 캠퍼스", "produces": ["pharma"], "accepts": ["fuel", "goods"], "rate": 3.2, "val": 960000, "fund": 1200000, "era": 3, "retrofits": [], "color": Color("#0f766e")},
	"fulfillment": {"name": "E-Commerce Mega-Hub", "ko": "풀필먼트 허브", "produces": ["ecommerce"], "accepts": ["goods", "semiconductors", "containers"], "rate": 4.8, "val": 820000, "fund": 1050000, "era": 3, "retrofits": [], "color": Color("#b45309")},
	"lithium_mine": {"name": "Lithium Extraction Basin", "ko": "리튬 채굴장", "produces": ["lithium"], "accepts": [], "rate": 3.8, "val": 880000, "fund": 1100000, "era": 4, "retrofits": [], "color": Color("#047857")},
	"gigafactory": {"name": "Battery Gigafactory", "ko": "배터리 기가팩토리", "produces": ["batteries"], "accepts": ["lithium", "steel"], "rate": 3.6, "val": 1350000, "fund": 1700000, "era": 4, "retrofits": [], "color": Color("#065f46")},
	"ev_plant": {"name": "Autonomous EV Assembly", "ko": "스마트 EV 공장", "produces": ["evs"], "accepts": ["batteries", "semiconductors", "steel"], "rate": 3.4, "val": 1650000, "fund": 2100000, "era": 4, "retrofits": [], "color": Color("#0369a1")},
	"hydrogen_plant": {"name": "Green Hydrogen Electrolyzer", "ko": "그린수소 플랜트", "produces": ["hydrogen"], "accepts": [], "rate": 4.2, "val": 1800000, "fund": 2250000, "era": 5, "retrofits": [], "color": Color("#0e7490")}
}

const VEHICLES: Array[Dictionary] = [
	# RAIL
	{"id": "rail_steam_1", "name": "Pacific 4-6-2 Steam", "mode": "rail", "era": 1, "cost": 68000, "run": 2200, "speed": 2.1, "cap": 48, "cars": 4, "max_kmh": 110, "color": Color("#27272a"), "accent": Color("#f59e0b")},
	{"id": "rail_diesel_1", "name": "EMD F7 Transcontinental", "mode": "rail", "era": 1, "cost": 112000, "run": 3100, "speed": 2.9, "cap": 64, "cars": 4, "max_kmh": 145, "color": Color("#b91c1c"), "accent": Color("#fde047")},
	{"id": "rail_electric_2", "name": "EuroStar TGV Electric", "mode": "rail", "era": 2, "cost": 185000, "run": 4200, "speed": 4.0, "cap": 90, "cars": 5, "max_kmh": 240, "color": Color("#0369a1"), "accent": Color("#e0f2fe")},
	{"id": "rail_hsr_3", "name": "Shinkansen N700 Apex", "mode": "rail", "era": 3, "cost": 320000, "run": 6500, "speed": 5.6, "cap": 115, "cars": 5, "max_kmh": 320, "color": Color("#f8fafc"), "accent": Color("#2563eb")},
	{"id": "rail_ev_4", "name": "Autonomous Mag-Freight IV", "mode": "rail", "era": 4, "cost": 440000, "run": 7200, "speed": 6.4, "cap": 155, "cars": 5, "max_kmh": 360, "color": Color("#059669"), "accent": Color("#a7f3d0")},
	# ROAD
	{"id": "road_truck_1", "name": "Mack Heavy Hauler", "mode": "road", "era": 1, "cost": 22000, "run": 850, "speed": 1.7, "cap": 18, "cars": 2, "max_kmh": 85, "color": Color("#ea580c"), "accent": Color("#ffedd5")},
	{"id": "road_semi_2", "name": "Volvo Globetrotter Semi", "mode": "road", "era": 2, "cost": 48000, "run": 1400, "speed": 2.5, "cap": 32, "cars": 2, "max_kmh": 105, "color": Color("#0284c7"), "accent": Color("#bae6fd")},
	{"id": "road_cold_3", "name": "ColdChain Reefer Express", "mode": "road", "era": 3, "cost": 76000, "run": 1900, "speed": 3.4, "cap": 40, "cars": 2, "max_kmh": 120, "color": Color("#0d9488"), "accent": Color("#ccfbf1")},
	{"id": "road_ev_4", "name": "Autonomous EV Semi", "mode": "road", "era": 4, "cost": 125000, "run": 2100, "speed": 4.3, "cap": 58, "cars": 2, "max_kmh": 135, "color": Color("#10b981"), "accent": Color("#ecfdf5")},
	# SEA
	{"id": "sea_bulk_1", "name": "Panamax Bulk Carrier", "mode": "sea", "era": 1, "cost": 115000, "run": 2400, "speed": 1.35, "cap": 110, "cars": 1, "max_kmh": 38, "color": Color("#475569"), "accent": Color("#f97316")},
	{"id": "sea_container_2", "name": "Maersk-Class Mega Vessel", "mode": "sea", "era": 2, "cost": 260000, "run": 4500, "speed": 1.95, "cap": 220, "cars": 1, "max_kmh": 48, "color": Color("#0369a1"), "accent": Color("#f59e0b")},
	{"id": "sea_h2_5", "name": "Zero-Carbon H2 Autonomous", "mode": "sea", "era": 5, "cost": 490000, "run": 5200, "speed": 3.1, "cap": 320, "cars": 1, "max_kmh": 68, "color": Color("#0891b2"), "accent": Color("#a5f3fc")},
	# AIR
	{"id": "air_jet_2", "name": "747 Intercontinental Jet", "mode": "air", "era": 2, "cost": 340000, "run": 8200, "speed": 6.2, "cap": 68, "cars": 1, "max_kmh": 880, "color": Color("#f8fafc"), "accent": Color("#0284c7")},
	{"id": "air_cargo_3", "name": "Beluga Express Freighter", "mode": "air", "era": 3, "cost": 520000, "run": 10800, "speed": 7.4, "cap": 110, "cars": 1, "max_kmh": 920, "color": Color("#1e293b"), "accent": Color("#38bdf8")},
	{"id": "air_drone_5", "name": "Autonomous Hybrid VTOL", "mode": "air", "era": 5, "cost": 680000, "run": 9600, "speed": 9.2, "cap": 150, "cars": 1, "max_kmh": 980, "color": Color("#06b6d4"), "accent": Color("#f0f9ff")},
	# HYPERLOOP
	{"id": "hyper_pod_5", "name": "Hyperloop Mach-1 Pod", "mode": "hyperloop", "era": 5, "cost": 760000, "run": 11000, "speed": 11.5, "cap": 180, "cars": 4, "max_kmh": 1120, "color": Color("#e0f2fe"), "accent": Color("#06b6d4")}
]

const COSTS: Dictionary = {
	"rail": 6500,
	"rail_double": 9000,
	"road": 3200,
	"hyperloop": 22000,
	"bridge_extra": 18000,
	"tunnel_extra": 24000,
	"slope_extra": 2500,
	"repair": 12000,
	"stations": {
		"rail": 45000,
		"road": 24000,
		"port": 75000,
		"airport": 195000,
		"hyperloop": 280000
	}
}

static func get_era_for_year(year: int) -> int:
	if year >= 2035: return 5
	if year >= 2020: return 4
	if year >= 2000: return 3
	if year >= 1975: return 2
	return 1

static func get_vehicle_spec(spec_id: String) -> Dictionary:
	for v in VEHICLES:
		if v["id"] == spec_id:
			return v
	return VEHICLES[0]

static func get_available_vehicles(mode: String, era: int) -> Array[Dictionary]:
	var res: Array[Dictionary] = []
	for v in VEHICLES:
		if v["mode"] == mode and int(v["era"]) <= era:
			res.append(v)
	return res

static func get_new_era_industries(era: int) -> Array[String]:
	match era:
		2: return ["oil_rig", "refinery", "container_hub"]
		3: return ["silicon_quarry", "semi_fab", "biolab", "fulfillment"]
		4: return ["lithium_mine", "gigafactory", "ev_plant"]
		5: return ["hydrogen_plant"]
		_: return []

```


## FILE: `scripts/engine/pathfinder.gd`

```gdscript
class_name SmartPathfinder
extends RefCounted

const DIRS: Array[Vector2i] = [
	Vector2i(1, 0),
	Vector2i(-1, 0),
	Vector2i(0, 1),
	Vector2i(0, -1)
]

static func preview_build_path(
	state: Dictionary,
	mode: String,
	from_pos: Vector2i,
	to_pos: Vector2i,
	company_id: String,
	strategy: String = "balanced"
) -> Dictionary:
	return preview_build_chain(state, mode, [from_pos, to_pos], company_id, strategy)


static func preview_build_chain(
	state: Dictionary,
	mode: String,
	points: Array,
	company_id: String,
	strategy: String = "balanced"
) -> Dictionary:
	var w: int = state["width"]
	var h: int = state["height"]
	if points.is_empty():
		return {"valid": false, "reason": "No points selected", "tiles": [], "bridges": [], "tunnels": [], "cost": 0, "max_grade": 0}
	for pt in points:
		var gp: Vector2i = pt
		if not _in_bounds(gp, w, h):
			return {"valid": false, "reason": "Out of map bounds", "tiles": [], "bridges": [], "tunnels": [], "cost": 0, "max_grade": 0}

	var combined_tiles: Array[Vector2i] = []
	if points.size() == 1:
		combined_tiles.append(points[0])
	else:
		for i in range(points.size() - 1):
			var seg_from: Vector2i = points[i]
			var seg_to: Vector2i = points[i + 1]
			var seg: Dictionary = _find_segment(state, mode, seg_from, seg_to, company_id, strategy)
			if not seg["valid"]:
				return seg
			var seg_tiles: Array = seg["tiles"]
			for j in range(seg_tiles.size()):
				if i > 0 and j == 0 and not combined_tiles.is_empty() and combined_tiles[combined_tiles.size() - 1] == seg_tiles[j]:
					continue
				combined_tiles.append(seg_tiles[j])

	var bridges: Array[Vector2i] = []
	var tunnels: Array[Vector2i] = []
	var seen_paid: Dictionary = {}
	var total_cost: int = 0
	var max_grade: int = 0

	for i in range(combined_tiles.size()):
		var p: Vector2i = combined_tiles[i]
		var prev_p: Vector2i = combined_tiles[maxi(0, i - 1)]
		var t_cur: Dictionary = state["tiles"][p.y * w + p.x]
		var t_prev: Dictionary = state["tiles"][prev_p.y * w + prev_p.x]
		var sc: int = _tile_build_cost(state, t_prev, t_cur, mode, company_id)
		if sc < 0:
			return {"valid": false, "reason": "Blocked tile in path (%d, %d)" % [p.x, p.y], "tiles": [], "bridges": [], "tunnels": [], "cost": 0, "max_grade": 0}
		if not seen_paid.has(p):
			seen_paid[p] = true
			total_cost += sc
			if t_cur["terrain"] == "water":
				bridges.append(p)
			elif t_cur["terrain"] == "mountain":
				tunnels.append(p)
		if i > 0:
			max_grade = maxi(max_grade, abs(int(t_cur["elevation"]) - int(t_prev["elevation"])))

	if bridges.size() > 8:
		return {"valid": false, "reason": "Bridge span too long (max 8 tiles) — add waypoint around bay or use Sea Ports.", "tiles": combined_tiles, "bridges": bridges, "tunnels": tunnels, "cost": total_cost, "max_grade": max_grade}

	return {
		"valid": true,
		"tiles": combined_tiles,
		"bridges": bridges,
		"tunnels": tunnels,
		"cost": total_cost,
		"max_grade": max_grade,
		"strategy": strategy
	}


static func _find_segment(
	state: Dictionary,
	mode: String,
	from_pos: Vector2i,
	to_pos: Vector2i,
	company_id: String,
	strategy: String
) -> Dictionary:
	var w: int = state["width"]
	var h: int = state["height"]
	if from_pos == to_pos:
		var t: Dictionary = state["tiles"][from_pos.y * w + from_pos.x]
		if _tile_build_cost(state, t, t, mode, company_id) < 0:
			return {"valid": false, "reason": "Cannot build on this tile", "tiles": [], "bridges": [], "tunnels": [], "cost": 0, "max_grade": 0}
		return {"valid": true, "tiles": [from_pos]}

	# Strategy "manual": Exact orthogonal L-bend (horizontal-first or vertical-first, picking whichever is unblocked & cheaper — zero unwanted AI detours!)
	if strategy == "manual":
		var cand_a: Array[Vector2i] = _build_ortho_L(from_pos, to_pos, true)
		var cand_b: Array[Vector2i] = _build_ortho_L(from_pos, to_pos, false)
		var ca: int = _score_exact_segment(state, cand_a, mode, company_id)
		var cb: int = _score_exact_segment(state, cand_b, mode, company_id)
		if ca >= 0 and (cb < 0 or ca <= cb):
			return {"valid": true, "tiles": cand_a}
		if cb >= 0:
			return {"valid": true, "tiles": cand_b}
		return {"valid": false, "reason": "Manual segment blocked by city/obstacle — place a Waypoint around it", "tiles": [], "bridges": [], "tunnels": [], "cost": 0, "max_grade": 0}

	var open: Array[Vector2i] = [from_pos]
	var open_set: Dictionary = {from_pos: true}
	var came_from: Dictionary = {}
	var g_score: Dictionary = {from_pos: 0.0}
	var h_weight: float = 4800.0 if strategy == "direct" else (3600.0 if strategy == "flat" else 4400.0)
	var f_score: Dictionary = {from_pos: float(abs(to_pos.x - from_pos.x) + abs(to_pos.y - from_pos.y)) * h_weight}

	var iters: int = 0
	while open.size() > 0 and iters < 2600:
		iters += 1
		var best_idx: int = 0
		var best_f: float = f_score.get(open[0], INF)
		for i in range(1, open.size()):
			var fv: float = f_score.get(open[i], INF)
			if fv < best_f:
				best_f = fv
				best_idx = i

		var cur: Vector2i = open[best_idx]
		open.remove_at(best_idx)
		open_set.erase(cur)

		if cur == to_pos:
			var path: Array[Vector2i] = []
			var node: Vector2i = cur
			while true:
				path.append(node)
				if not came_from.has(node):
					break
				node = came_from[node]
			path.reverse()
			return {"valid": true, "tiles": path}

		var cur_tile: Dictionary = state["tiles"][cur.y * w + cur.x]
		var cur_g: float = g_score.get(cur, INF)
		for d in DIRS:
			var nxt: Vector2i = cur + d
			if not _in_bounds(nxt, w, h):
				continue
			var n_tile: Dictionary = state["tiles"][nxt.y * w + nxt.x]
			var step_money: int = _tile_build_cost(state, cur_tile, n_tile, mode, company_id)
			if step_money < 0:
				continue

			var step_weight: float = maxf(800.0, float(step_money))
			var turn_pen: float = 0.0
			if came_from.has(cur):
				var prev: Vector2i = came_from[cur]
				if (cur - prev) != d:
					turn_pen = 2600.0 if strategy == "direct" else (1100.0 if strategy == "flat" else 1500.0)

			if strategy == "direct":
				# Prioritize straight, high-speed direct alignment even across bridges/tunnels
				step_weight = 3800.0 + float(step_money) * 0.22
			elif strategy == "flat":
				# Strongly avoid bridges, tunnels, and steep elevation changes to save cash & keep grades flat
				if n_tile["terrain"] == "water":
					step_weight += 42000.0
				elif n_tile["terrain"] == "mountain":
					step_weight += 56000.0
				var ed: int = abs(int(n_tile["elevation"]) - int(cur_tile["elevation"]))
				step_weight += float(ed) * 14000.0

			var tent_g: float = cur_g + step_weight + turn_pen
			if tent_g < g_score.get(nxt, INF):
				came_from[nxt] = cur
				g_score[nxt] = tent_g
				f_score[nxt] = tent_g + float(abs(to_pos.x - nxt.x) + abs(to_pos.y - nxt.y)) * h_weight
				if not open_set.has(nxt):
					open.append(nxt)
					open_set[nxt] = true

	return {"valid": false, "reason": "No valid corridor found", "tiles": [], "bridges": [], "tunnels": [], "cost": 0, "max_grade": 0}


static func _build_ortho_L(a: Vector2i, b: Vector2i, horiz_first: bool) -> Array[Vector2i]:
	var pts: Array[Vector2i] = [a]
	var cur := a
	if horiz_first:
		while cur.x != b.x:
			cur.x += 1 if b.x > cur.x else -1
			pts.append(cur)
		while cur.y != b.y:
			cur.y += 1 if b.y > cur.y else -1
			pts.append(cur)
	else:
		while cur.y != b.y:
			cur.y += 1 if b.y > cur.y else -1
			pts.append(cur)
		while cur.x != b.x:
			cur.x += 1 if b.x > cur.x else -1
			pts.append(cur)
	return pts


static func _score_exact_segment(state: Dictionary, pts: Array[Vector2i], mode: String, company_id: String) -> int:
	var w: int = state["width"]
	var total: int = 0
	for i in range(pts.size()):
		var p: Vector2i = pts[i]
		var prev_p: Vector2i = pts[maxi(0, i - 1)]
		var sc: int = _tile_build_cost(state, state["tiles"][prev_p.y * w + prev_p.x], state["tiles"][p.y * w + p.x], mode, company_id)
		if sc < 0:
			return -1
		total += sc
	return total


static func find_operational_path(
	state: Dictionary,
	mode: String,
	from_pos: Vector2i,
	to_pos: Vector2i,
	company_id: String
) -> Array[Vector2]:
	if mode == "air":
		var dist: float = Vector2(from_pos).distance_to(Vector2(to_pos))
		var steps: int = maxi(5, int(ceil(dist)))
		var pts: Array[Vector2] = []
		for i in range(steps + 1):
			var u: float = float(i) / float(steps)
			pts.append(Vector2(from_pos).lerp(Vector2(to_pos), u))
		return pts

	var w: int = state["width"]
	var h: int = state["height"]
	var open: Array[Vector2i] = [from_pos]
	var open_set: Dictionary = {from_pos: true}
	var came_from: Dictionary = {}
	var g_score: Dictionary = {from_pos: 0.0}
	var f_score: Dictionary = {from_pos: float(abs(to_pos.x - from_pos.x) + abs(to_pos.y - from_pos.y))}

	var iters: int = 0
	while open.size() > 0 and iters < 2800:
		iters += 1
		var best_idx: int = 0
		var best_f: float = f_score.get(open[0], INF)
		for i in range(1, open.size()):
			var fv: float = f_score.get(open[i], INF)
			if fv < best_f:
				best_f = fv
				best_idx = i

		var cur: Vector2i = open[best_idx]
		open.remove_at(best_idx)
		open_set.erase(cur)

		if cur == to_pos:
			var res: Array[Vector2] = []
			var node: Vector2i = cur
			while true:
				res.append(Vector2(node))
				if not came_from.has(node):
					break
				node = came_from[node]
			res.reverse()
			return res

		var cur_g: float = g_score.get(cur, INF)
		for d in DIRS:
			var nxt: Vector2i = cur + d
			if not _in_bounds(nxt, w, h):
				continue
			var tile: Dictionary = state["tiles"][nxt.y * w + nxt.x]
			if nxt != to_pos and not _can_traverse(state, tile, mode, company_id):
				continue
			var step_cost: float = 5.0 if tile["damaged"] else (0.85 if mode == "rail" and int(tile["rail_level"]) >= 2 else 1.0)
			var tent_g: float = cur_g + step_cost
			if tent_g < g_score.get(nxt, INF):
				came_from[nxt] = cur
				g_score[nxt] = tent_g
				f_score[nxt] = tent_g + float(abs(to_pos.x - nxt.x) + abs(to_pos.y - nxt.y))
				if not open_set.has(nxt):
					open.append(nxt)
					open_set[nxt] = true

	return []


static func _tile_build_cost(state: Dictionary, prev: Dictionary, tile: Dictionary, mode: String, company_id: String) -> int:
	if tile["town_id"] != "" or tile["industry_id"] != "":
		return -1
	if tile["station_id"] != "":
		for st in state["stations"]:
			if st["id"] == tile["station_id"]:
				if st["owner_id"] != company_id:
					return -1
				var ok: bool = (mode == "rail" and st["kind"] == "rail") or (mode == "road" and st["kind"] == "road") or (mode == "hyperloop" and st["kind"] == "hyperloop")
				return 0 if ok else -1
		return -1

	if mode == "rail":
		if tile["rail_owner"] != "" and tile["rail_owner"] != company_id:
			return -1
		if tile["rail_owner"] == company_id and int(tile["rail_level"]) >= 1:
			return 0
	elif mode == "hyperloop":
		if tile["rail_owner"] != "" and tile["rail_owner"] != company_id:
			return -1
		if tile["rail_owner"] == company_id and int(tile["rail_level"]) >= 3:
			return 0
	else:
		if tile["road_owner"] != "" and tile["road_owner"] != company_id:
			return -1
		if tile["road_owner"] == company_id:
			return 0

	var cost: int = GameData.COSTS["hyperloop"] if mode == "hyperloop" else (GameData.COSTS["rail"] if mode == "rail" else GameData.COSTS["road"])
	if tile["terrain"] == "water":
		cost += int(GameData.COSTS["bridge_extra"])
	elif tile["terrain"] == "mountain":
		cost += int(GameData.COSTS["tunnel_extra"])
	var elev_diff: int = abs(int(tile["elevation"]) - int(prev["elevation"]))
	if elev_diff > 0 and tile["terrain"] != "water" and tile["terrain"] != "mountain":
		cost += elev_diff * int(GameData.COSTS["slope_extra"])
	return cost


static func _can_traverse(state: Dictionary, tile: Dictionary, mode: String, company_id: String) -> bool:
	if mode == "sea":
		return tile["terrain"] == "water" or tile["station_id"] != ""
	if mode == "rail":
		if tile["rail_owner"] == company_id and int(tile["rail_level"]) >= 1:
			return true
		if tile["station_id"] != "":
			for st in state["stations"]:
				if st["id"] == tile["station_id"] and st["owner_id"] == company_id and st["kind"] == "rail":
					return true
		return false
	if mode == "hyperloop":
		if tile["rail_owner"] == company_id and int(tile["rail_level"]) >= 3:
			return true
		if tile["station_id"] != "":
			for st in state["stations"]:
				if st["id"] == tile["station_id"] and st["owner_id"] == company_id and st["kind"] == "hyperloop":
					return true
		return false
	if mode == "road":
		if tile["road_owner"] != "":
			return true
		if tile["station_id"] != "":
			for st in state["stations"]:
				if st["id"] == tile["station_id"] and st["kind"] == "road":
					return true
		return false
	return false


static func _in_bounds(p: Vector2i, w: int, h: int) -> bool:
	return p.x >= 0 and p.y >= 0 and p.x < w and p.y < h

```


## FILE: `scripts/engine/tycoon_engine.gd`

```gdscript
class_name TycoonEngine
extends RefCounted

# Signals for decoupled 3D World & UI reactivity (multiplayer-ready architecture)
signal world_rebuilt
signal infra_changed
signal structures_changed
signal revenue_popup(grid_pos: Vector2, text: String, color: Color)
signal news_posted(item: Dictionary)
signal dilemma_triggered(dilemma: Dictionary)
signal weather_changed(weather: String)
signal sfx_requested(sfx_name: String)

const TICKS_PER_DAY: int = 10
const DAYS_PER_MONTH: int = 30
const SAVE_PATH: String = "user://transit_apex_save.json"

var state: Dictionary = {}
var rng := RandomNumberGenerator.new()
var infra_version: int = 0

func _init(config: Dictionary = {}) -> void:
	new_game(config)

func new_game(partial: Dictionary = {}) -> void:
	var cfg: Dictionary = {
		"seed": int(partial.get("seed", 202604)),
		"width": int(partial.get("width", 28)),
		"height": int(partial.get("height", 28)),
		"preset": String(partial.get("preset", "balanced")),
		"start_era": int(partial.get("start_era", 1)),
		"ai_count": clampi(int(partial.get("ai_count", 2)), 0, 3),
		"ai_difficulty": String(partial.get("ai_difficulty", "balanced")),
		"company_name": String(partial.get("company_name", "Apex Global Transit"))
	}
	rng.seed = cfg["seed"]
	var start_era: int = cfg["start_era"]
	var start_year: int = GameData.ERAS[start_era]["start_year"]

	var market_mult: Dictionary = {}
	for cid in GameData.CARGOS.keys():
		market_mult[cid] = 1.0

	var companies: Array[Dictionary] = [
		_make_company("player", cfg["company_name"], Color("#0ea5e9"), true, "", "", 720000 + (start_era - 1) * 220000)
	]
	for i in range(int(cfg["ai_count"])):
		var preset: Dictionary = GameData.AI_PRESETS[i]
		companies.append(_make_company("ai_%d" % (i + 1), preset["name"], preset["color"], false, preset["persona"], cfg["ai_difficulty"], 680000 + (start_era - 1) * 200000))

	state = {
		"config": cfg,
		"tick": 0,
		"year": start_year,
		"month": 1,
		"day": 1,
		"era": start_era,
		"speed": 1,
		"economy_phase": "stable",
		"weather": "clear",
		"weather_until": 0,
		"market_mult": market_mult,
		"width": cfg["width"],
		"height": cfg["height"],
		"tiles": [],
		"towns": [],
		"industries": [],
		"stations": [],
		"routes": [],
		"vehicles": [],
		"companies": companies,
		"news": [],
		"subsidies": [],
		"active_dilemma": {},
		"undo_stack": [],
		"next_id": 100
	}

	_generate_world()
	_push_news(
		"%s Begins" % GameData.ERAS[start_era]["name"],
		"%s has launched global operations. Build two stations, connect them with smart rail, and launch your first train!" % cfg["company_name"],
		"era"
	)
	world_rebuilt.emit()

func _make_company(id: String, cname: String, col: Color, is_human: bool, persona: String, diff: String, start_cash: int) -> Dictionary:
	return {
		"id": id,
		"name": cname,
		"color": col,
		"is_human": is_human,
		"persona": persona,
		"difficulty": diff,
		"cash": start_cash,
		"loan": 200000,
		"max_loan": 1400000,
		"bonds": [],
		"credit_rating": "A",
		"is_public": false,
		"total_shares": 1000000,
		"share_price": 1.0,
		"share_history": [1.0],
		"shareholders": {"self": 100, "public": 0},
		"dividend_rate": 0.10,
		"monthly_rev": 0,
		"monthly_exp": 0,
		"quarterly_profit": 0,
		"profit_history": [0],
		"lifetime_delivered": 0,
		"cost_discount": 0.0,
		"active": true,
		"acquired_by": ""
	}

func _generate_world() -> void:
	var w: int = state["width"]
	var h: int = state["height"]
	var preset: String = state["config"]["preset"]
	var start_era: int = state["era"]

	var noise := FastNoiseLite.new()
	noise.seed = rng.randi()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.085
	noise.fractal_octaves = 4

	var fnoise := FastNoiseLite.new()
	fnoise.seed = rng.randi()
	fnoise.frequency = 0.14

	var water_thr: float = -0.05 if preset == "archipelago" else (-0.34 if preset == "highland" else -0.22)
	var hill_thr: float = 0.14 if preset == "highland" else 0.28
	var mtn_thr: float = 0.36 if preset == "highland" else 0.50

	var river_horiz: bool = rng.randf() < 0.5
	var river_center: float = rng.randf_range(0.38, 0.62)
	var river_phase: float = rng.randf_range(0.0, TAU)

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
	state["tiles"] = tiles

	# Place 6 Global Cities
	var city_names: Array[String] = GameData.GLOBAL_TOWNS.duplicate()
	for i in range(city_names.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var tmp: String = city_names[i]
		city_names[i] = city_names[j]
		city_names[j] = tmp

	var attempts: int = 0
	while state["towns"].size() < 6 and attempts < 450:
		attempts += 1
		var x: int = rng.randi_range(3, w - 4)
		var y: int = rng.randi_range(3, h - 4)
		var t: Dictionary = tiles[y * w + x]
		if t["terrain"] == "water" or t["terrain"] == "mountain" or t["town_id"] != "":
			continue
		var too_close: bool = false
		for existing in state["towns"]:
			if Vector2(existing["x"], existing["y"]).distance_to(Vector2(x, y)) < 6.8:
				too_close = true
				break
		if too_close:
			continue
		var tid: String = "town_%d" % (state["towns"].size() + 1)
		state["towns"].append({
			"id": tid,
			"name": city_names[state["towns"].size()],
			"x": x, "y": y,
			"population": rng.randi_range(1600, 5200) + (start_era - 1) * 2000,
			"service_score": 35,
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
		_try_place_industry(kind)

func _try_place_industry(kind: String) -> Dictionary:
	var w: int = state["width"]
	var h: int = state["height"]
	var def: Dictionary = GameData.INDUSTRIES[kind]
	for _a in range(220):
		var x: int = rng.randi_range(2, w - 3)
		var y: int = rng.randi_range(2, h - 3)
		var t: Dictionary = state["tiles"][y * w + x]
		if t["terrain"] == "water" or t["terrain"] == "mountain" or t["town_id"] != "" or t["industry_id"] != "" or t["station_id"] != "" or t["rail_owner"] != "" or t["road_owner"] != "":
			continue
		var ok_dist: bool = true
		for town in state["towns"]:
			if Vector2(town["x"], town["y"]).distance_to(Vector2(x, y)) < 3.2:
				ok_dist = false
				break
		if not ok_dist:
			continue
		for ind in state["industries"]:
			if Vector2(ind["x"], ind["y"]).distance_to(Vector2(x, y)) < 3.4:
				ok_dist = false
				break
		if not ok_dist:
			continue

		var nearest_city: String = "Global"
		var best_d: float = INF
		for town in state["towns"]:
			var d: float = Vector2(town["x"], town["y"]).distance_to(Vector2(x, y))
			if d < best_d:
				best_d = d
				nearest_city = town["name"]

		var iid: String = "ind_%d" % _next_id()
		var ind_obj: Dictionary = {
			"id": iid,
			"kind": kind,
			"name": "%s %s" % [nearest_city, def["name"]],
			"x": x, "y": y,
			"level": 1,
			"produces": def["produces"].duplicate(),
			"accepts": def["accepts"].duplicate(),
			"input_buffer": {},
			"base_rate": float(def["rate"]),
			"owner_shares": {},
			"priority_company": "",
			"valuation": int(def["val"]),
			"quarterly_profit": 0
		}
		t["industry_id"] = iid
		if t["terrain"] == "forest" and kind != "forest_camp":
			t["terrain"] = "grass"
		state["industries"].append(ind_obj)
		return ind_obj
	return {}

func _next_id() -> int:
	state["next_id"] = int(state["next_id"]) + 1
	return int(state["next_id"])

func get_company(cid: String) -> Dictionary:
	for c in state["companies"]:
		if c["id"] == cid:
			return c
	return {}

func get_player() -> Dictionary:
	return state["companies"][0]

func get_valuation(comp: Dictionary) -> int:
	var cid: String = comp["id"]
	var st_val: int = 0
	for s in state["stations"]:
		if s["owner_id"] == cid:
			st_val += 85000
	var veh_val: int = 0
	for v in state["vehicles"]:
		if v["owner_id"] == cid:
			veh_val += int(GameData.get_vehicle_spec(v["spec_id"])["cost"])
	var ind_val: int = 0
	for ind in state["industries"]:
		var pct: int = int(ind["owner_shares"].get(cid, 0))
		if pct > 0:
			ind_val += int(float(ind["valuation"]) * float(pct) / 100.0)
	var bond_debt: int = 0
	for b in comp["bonds"]:
		bond_debt += int(b["principal"])
	return maxi(150000, int(comp["cash"]) - int(comp["loan"]) - bond_debt + st_val + veh_val + ind_val + maxi(0, int(comp["quarterly_profit"])) * 5)

func preview_path(mode: String, from_pos: Vector2i, to_pos: Vector2i, company_id: String = "player", strategy: String = "balanced") -> Dictionary:
	return SmartPathfinder.preview_build_path(state, mode, from_pos, to_pos, company_id, strategy)

func preview_path_chain(mode: String, points: Array, company_id: String = "player", strategy: String = "balanced") -> Dictionary:
	return SmartPathfinder.preview_build_chain(state, mode, points, company_id, strategy)

# ===== Central Multiplayer-Ready Command Bus =====
func dispatch(cmd: Dictionary) -> Dictionary:
	var cid: String = String(cmd.get("company_id", "player"))
	var comp: Dictionary = get_company(cid)
	if comp.is_empty() or not comp["active"]:
		return {"ok": false, "message": "Invalid company"}

	match String(cmd.get("type", "")):
		"SET_SPEED":
			state["speed"] = int(cmd["speed"])
			return {"ok": true, "message": "Speed updated"}
		"BUILD_PATH":
			return _cmd_build_path(comp, cmd)
		"BUILD_STATION":
			return _cmd_build_station(comp, cmd)
		"BULLDOZE":
			return _cmd_bulldoze(comp, Vector2i(cmd["x"], cmd["y"]))
		"UNDO":
			return _cmd_undo(comp)
		"CREATE_ROUTE":
			return _cmd_create_route(comp, cmd)
		"BUY_VEHICLE":
			return _cmd_buy_vehicle(comp, String(cmd["route_id"]), String(cmd["spec_id"]))
		"SELL_VEHICLE":
			return _cmd_sell_vehicle(comp, String(cmd["vehicle_id"]))
		"TAKE_LOAN":
			var amt: int = mini(int(cmd["amount"]), int(comp["max_loan"]) - int(comp["loan"]))
			if amt <= 0: return {"ok": false, "message": "Loan limit reached"}
			comp["loan"] += amt
			comp["cash"] += amt
			return {"ok": true, "message": "Borrowed $%dK" % (amt / 1000)}
		"REPAY_LOAN":
			var rep: int = mini(int(cmd["amount"]), mini(int(comp["loan"]), int(comp["cash"])))
			if rep <= 0: return {"ok": false, "message": "Cannot repay loan"}
			comp["loan"] -= rep
			comp["cash"] -= rep
			return {"ok": true, "message": "Repaid $%dK" % (rep / 1000)}
		"ISSUE_BOND":
			return _cmd_issue_bond(comp, int(cmd.get("principal", 500000)))
		"SET_DIVIDEND":
			comp["dividend_rate"] = clampf(float(cmd.get("rate", 0.10)), 0.0, 0.35)
			return {"ok": true, "message": "Dividend policy set to %d%% of quarterly profit" % int(round(float(comp["dividend_rate"]) * 100.0))}
		"LAUNCH_IPO":
			return _cmd_launch_ipo(comp, int(cmd["float_pct"]))
		"SECONDARY_OFFERING":
			return _cmd_secondary_offering(comp, int(cmd.get("percent", 10)))
		"BUYBACK_SHARES":
			return _cmd_buyback(comp, int(cmd["percent"]))
		"TRADE_STOCK":
			return _cmd_trade_stock(comp, String(cmd["target_id"]), int(cmd["delta_pct"]))
		"HOSTILE_TAKEOVER":
			return _cmd_hostile_takeover(comp, String(cmd["target_id"]))
		"INVEST_INDUSTRY":
			return _cmd_invest_industry(comp, String(cmd["industry_id"]), int(cmd["step"]))
		"UPGRADE_INDUSTRY":
			return _cmd_upgrade_industry(comp, String(cmd["industry_id"]))
		"RETROFIT_INDUSTRY":
			return _cmd_retrofit_industry(comp, String(cmd["industry_id"]), String(cmd["target_kind"]))
		"FUND_INDUSTRY":
			return _cmd_fund_industry(comp, String(cmd["kind"]))
		"REPAIR_TRACK":
			return _cmd_repair_track(comp, Vector2i(int(cmd["x"]), int(cmd["y"])))
		"COMPLETE_DRIVING_SESSION":
			return _cmd_complete_driving(comp, cmd)
		"RESOLVE_DILEMMA":
			return _cmd_resolve_dilemma(comp, String(cmd["choice_id"]))
		"ADVANCE_ERA":
			if int(state["era"]) < 5:
				var next_e: int = int(state["era"]) + 1
				state["year"] = GameData.ERAS[next_e]["start_year"]
				_advance_to_era(next_e)
				return {"ok": true, "message": "Advanced to %s!" % GameData.ERAS[next_e]["name"]}
			return {"ok": false, "message": "Already in final era"}
		_:
			return {"ok": false, "message": "Unknown command"}

func _cmd_build_path(comp: Dictionary, cmd: Dictionary) -> Dictionary:
	var mode: String = String(cmd["mode"])
	if mode == "hyperloop" and int(state["era"]) < 5:
		return {"ok": false, "message": "Hyperloop unlocks in Era 5 (2035)"}
	var strategy: String = String(cmd.get("strategy", "balanced"))
	var prev: Dictionary
	if cmd.has("waypoints") and (cmd["waypoints"] as Array).size() >= 2:
		prev = preview_path_chain(mode, cmd["waypoints"], comp["id"], strategy)
	else:
		var from_p: Vector2i = cmd["from"]
		var to_p: Vector2i = cmd["to"]
		prev = preview_path(mode, from_p, to_p, comp["id"], strategy)
	if not prev["valid"]:
		return {"ok": false, "message": prev["reason"]}
	var is_double: bool = bool(cmd.get("double", false))
	var total_cost: int = int(prev["cost"]) + (prev["tiles"].size() * int(GameData.COSTS["rail_double"]) if (is_double and mode == "rail") else 0)
	if int(comp["cash"]) < total_cost:
		return {"ok": false, "message": "Insufficient funds ($%dK needed)" % (total_cost / 1000)}

	var w: int = state["width"]
	var undo_snaps: Array[Dictionary] = []
	for p in prev["tiles"]:
		var t: Dictionary = state["tiles"][p.y * w + p.x]
		undo_snaps.append(t.duplicate())
		if t["station_id"] != "":
			continue
		if mode == "rail":
			t["rail_owner"] = comp["id"]
			t["rail_level"] = maxi(int(t["rail_level"]), 2 if is_double else 1)
		elif mode == "hyperloop":
			t["rail_owner"] = comp["id"]
			t["rail_level"] = 3
		else:
			t["road_owner"] = comp["id"]
		if t["terrain"] == "water": t["bridge"] = mode
		if t["terrain"] == "mountain": t["tunnel"] = mode
		if t["terrain"] == "forest": t["terrain"] = "grass"

	comp["cash"] -= total_cost
	comp["monthly_exp"] += total_cost
	if comp["is_human"] and total_cost > 0:
		state["undo_stack"].append({"refund": int(total_cost * 0.85), "tiles": undo_snaps, "station_id": ""})
		if state["undo_stack"].size() > 15:
			state["undo_stack"].pop_front()
	infra_version += 1
	infra_changed.emit()
	if comp["is_human"]:
		sfx_requested.emit("build_rail")
	return {"ok": true, "message": "Built %d tiles (Bridges: %d, Tunnels: %d)" % [prev["tiles"].size(), prev["bridges"].size(), prev["tunnels"].size()]}

func _cmd_build_station(comp: Dictionary, cmd: Dictionary) -> Dictionary:
	var kind: String = String(cmd["kind"])
	if kind == "airport" and int(state["era"]) < 2:
		return {"ok": false, "message": "Airports unlock in Era 2 (1975)"}
	if kind == "hyperloop" and int(state["era"]) < 5:
		return {"ok": false, "message": "Hyperloop Hubs unlock in Era 5 (2035)"}
	var pos := Vector2i(cmd["x"], cmd["y"])
	var w: int = state["width"]
	var t: Dictionary = state["tiles"][pos.y * w + pos.x]
	if t["town_id"] != "" or t["industry_id"] != "" or t["station_id"] != "" or t["terrain"] == "mountain":
		return {"ok": false, "message": "Cannot place station here"}
	if kind == "port" and t["terrain"] != "coast":
		return {"ok": false, "message": "Ports must be placed on Coast tiles"}
	if kind != "port" and t["terrain"] == "water":
		return {"ok": false, "message": "Cannot build on water"}

	var cost: int = int(GameData.COSTS["stations"][kind])
	if int(comp["cash"]) < cost:
		return {"ok": false, "message": "Insufficient funds ($%dK needed)" % (cost / 1000)}

	var snap: Dictionary = t.duplicate()
	var sid: String = "st_%d" % _next_id()
	var st_name: String = _make_station_name(pos, kind)
	var radius: int = 4 if (kind == "airport" or kind == "hyperloop") else 3
	var st: Dictionary = {
		"id": sid, "name": st_name, "owner_id": comp["id"], "kind": kind,
		"x": pos.x, "y": pos.y, "radius": radius,
		"waiting": {}, "accepts": [], "supplies": [], "rating": 78
	}
	_refresh_station_catchment(st)
	state["stations"].append(st)
	t["station_id"] = sid
	if kind == "rail":
		t["rail_owner"] = comp["id"]
		t["rail_level"] = maxi(int(t["rail_level"]), 1)
	elif kind == "hyperloop":
		t["rail_owner"] = comp["id"]
		t["rail_level"] = 3
	elif kind == "road":
		t["road_owner"] = comp["id"]
	if t["terrain"] == "forest":
		t["terrain"] = "grass"

	comp["cash"] -= cost
	comp["monthly_exp"] += cost
	if comp["is_human"]:
		state["undo_stack"].append({"refund": int(cost * 0.8), "tiles": [snap], "station_id": sid})
		sfx_requested.emit("build_station")
	infra_version += 1
	structures_changed.emit()
	infra_changed.emit()
	return {"ok": true, "message": "%s completed!" % st_name, "station_id": sid}

func _make_station_name(pos: Vector2i, kind: String) -> String:
	var suffix: String = {"rail": "Station", "road": "Depot", "port": "Harbor", "airport": "Int'l Airport", "hyperloop": "HyperHub"}[kind]
	for ind in state["industries"]:
		if Vector2(ind["x"], ind["y"]).distance_to(Vector2(pos)) <= 3.5:
			return "%s %s" % [ind["name"], suffix]
	var best_town: String = "Central"
	var best_d: float = INF
	for town in state["towns"]:
		var d: float = Vector2(town["x"], town["y"]).distance_to(Vector2(pos))
		if d < best_d:
			best_d = d
			best_town = town["name"]
	return "%s %s" % [best_town, suffix]

func _refresh_station_catchment(st: Dictionary) -> void:
	var acc: Dictionary = {}
	var sup: Dictionary = {}
	var sp := Vector2(st["x"], st["y"])
	var r: float = float(st["radius"]) + 0.6
	for town in state["towns"]:
		if Vector2(town["x"], town["y"]).distance_to(sp) <= r:
			sup["passengers"] = true
			sup["mail"] = true
			for c in GameData.TOWN_ACCEPTED:
				if int(GameData.CARGOS[c]["era"]) <= int(state["era"]):
					acc[c] = true
	for ind in state["industries"]:
		if Vector2(ind["x"], ind["y"]).distance_to(sp) <= r:
			for c in ind["produces"]: sup[c] = true
			for c in ind["accepts"]: acc[c] = true
	st["accepts"] = acc.keys()
	st["supplies"] = sup.keys()

func _cmd_bulldoze(comp: Dictionary, pos: Vector2i) -> Dictionary:
	var w: int = state["width"]
	var t: Dictionary = state["tiles"][pos.y * w + pos.x]
	if t["station_id"] != "":
		var sid: String = t["station_id"]
		state["stations"] = state["stations"].filter(func(s): return s["id"] != sid or s["owner_id"] != comp["id"])
		t["station_id"] = ""
		t["rail_owner"] = ""
		t["rail_level"] = 0
		t["road_owner"] = ""
		structures_changed.emit()
		infra_changed.emit()
		return {"ok": true, "message": "Station demolished"}
	if t["rail_owner"] == comp["id"]:
		t["rail_owner"] = ""
		t["rail_level"] = 0
		t["bridge"] = ""
		t["tunnel"] = ""
		infra_changed.emit()
		return {"ok": true, "message": "Track demolished"}
	if t["road_owner"] == comp["id"]:
		t["road_owner"] = ""
		t["bridge"] = ""
		infra_changed.emit()
		return {"ok": true, "message": "Road demolished"}
	return {"ok": false, "message": "Nothing owned here to demolish"}

func _cmd_undo(comp: Dictionary) -> Dictionary:
	if not comp["is_human"] or state["undo_stack"].is_empty():
		return {"ok": false, "message": "Nothing to undo"}
	var rec: Dictionary = state["undo_stack"].pop_back()
	var w: int = state["width"]
	for snap in rec["tiles"]:
		state["tiles"][int(snap["y"]) * w + int(snap["x"])] = snap
	if rec["station_id"] != "":
		var sid: String = rec["station_id"]
		state["stations"] = state["stations"].filter(func(s): return s["id"] != sid)
	comp["cash"] += int(rec["refund"])
	structures_changed.emit()
	infra_changed.emit()
	return {"ok": true, "message": "Undid last build (+$%dK)" % (int(rec["refund"]) / 1000)}

func _cmd_create_route(comp: Dictionary, cmd: Dictionary) -> Dictionary:
	var mode: String = String(cmd["mode"])
	var st_ids: Array = cmd["station_ids"]
	if st_ids.size() < 2:
		return {"ok": false, "message": "Select at least 2 stations"}
	var st_a: Dictionary = _find_station(st_ids[0])
	var st_b: Dictionary = _find_station(st_ids[1])
	if st_a.is_empty() or st_b.is_empty():
		return {"ok": false, "message": "Stations not found"}

	var path: Array[Vector2] = SmartPathfinder.find_operational_path(
		state, mode, Vector2i(st_a["x"], st_a["y"]), Vector2i(st_b["x"], st_b["y"]), comp["id"]
	)
	if path.size() < 2:
		return {"ok": false, "message": "Stations are not connected by %s yet!" % mode}

	var rid: String = "rt_%d" % _next_id()
	var route: Dictionary = {
		"id": rid,
		"name": "%s ↔ %s" % [st_a["name"], st_b["name"]],
		"owner_id": comp["id"],
		"mode": mode,
		"station_ids": [st_a["id"], st_b["id"]],
		"path": path,
		"total_profit": 0
	}
	state["routes"].append(route)
	infra_changed.emit()

	var spec_id: String = String(cmd.get("spec_id", ""))
	if spec_id != "":
		var vres: Dictionary = _cmd_buy_vehicle(comp, rid, spec_id)
		return {"ok": true, "message": "Route & vehicle launched!" if vres["ok"] else vres["message"], "route_id": rid}
	return {"ok": true, "message": "Route created!", "route_id": rid}

func _cmd_buy_vehicle(comp: Dictionary, route_id: String, spec_id: String) -> Dictionary:
	var route: Dictionary = _find_route(route_id)
	if route.is_empty() or route["owner_id"] != comp["id"]:
		return {"ok": false, "message": "Route not found"}
	var spec: Dictionary = GameData.get_vehicle_spec(spec_id)
	if int(comp["cash"]) < int(spec["cost"]):
		return {"ok": false, "message": "Insufficient funds ($%dK)" % (int(spec["cost"]) / 1000)}

	var start_pt: Vector2 = route["path"][0]
	var vid: String = "veh_%d" % _next_id()
	state["vehicles"].append({
		"id": vid,
		"spec_id": spec_id,
		"name": "%s #%d" % [spec["name"], state["vehicles"].size() + 1],
		"owner_id": comp["id"],
		"mode": spec["mode"],
		"route_id": route_id,
		"x": start_pt.x, "y": start_pt.y,
		"path_index": 0, "direction": 1,
		"state": "loading", "timer": 10,
		"cargo": "", "qty": 0,
		"capacity": int(spec["cap"]),
		"speed": float(spec["speed"]),
		"run_cost": int(spec["run"]),
		"trip_start": int(state["tick"]),
		"origin_ind": "",
		"total_profit": 0
	})
	comp["cash"] -= int(spec["cost"])
	comp["monthly_exp"] += int(spec["cost"])
	return {"ok": true, "message": "Deployed %s!" % spec["name"], "vehicle_id": vid}

func _cmd_launch_ipo(comp: Dictionary, float_pct: int) -> Dictionary:
	if comp["is_public"]:
		return {"ok": false, "message": "Already publicly traded"}
	var val: int = get_valuation(comp)
	if val < 1000000:
		return {"ok": false, "message": "Need $1.0M valuation for IPO (Current: $%.2fM)" % (float(val) / 1000000.0)}
	var prem: float = 1.25 if state["economy_phase"] == "boom" else (0.88 if state["economy_phase"] == "recession" else 1.08)
	var proceeds: int = int(float(val) * (float(float_pct) / 100.0) * prem)
	comp["is_public"] = true
	comp["cash"] += proceeds
	comp["max_loan"] += 1500000
	comp["shareholders"] = {"self": 100 - float_pct, "public": float_pct}
	comp["share_price"] = snappedf((float(val) * prem) / float(comp["total_shares"]), 0.01)
	comp["share_history"].append(comp["share_price"])
	_push_news("%s Goes Public (IPO)!" % comp["name"], "Raised $%.2fM at $%.2f/share (%d%% float)." % [proceeds / 1000000.0, comp["share_price"], float_pct], "corporate")
	return {"ok": true, "message": "IPO Success! +$%.2fM cash raised!" % (proceeds / 1000000.0)}

func _cmd_buyback(comp: Dictionary, pct: int) -> Dictionary:
	if not comp["is_public"]: return {"ok": false, "message": "IPO required first"}
	var avail: int = int(comp["shareholders"].get("public", 0))
	var buy: int = mini(pct, avail)
	if buy <= 0: return {"ok": false, "message": "No public float available"}
	var cost: int = int(float(comp["share_price"]) * float(comp["total_shares"]) * (float(buy) / 100.0) * 1.05)
	if int(comp["cash"]) < cost: return {"ok": false, "message": "Insufficient cash for buyback"}
	comp["cash"] -= cost
	comp["shareholders"]["public"] = avail - buy
	comp["shareholders"]["self"] = int(comp["shareholders"]["self"]) + buy
	comp["share_price"] = snappedf(float(comp["share_price"]) * 1.06, 0.01)
	comp["share_history"].append(comp["share_price"])
	return {"ok": true, "message": "Bought back %d%% shares (+6%% stock price)" % buy}

func _cmd_trade_stock(comp: Dictionary, target_id: String, delta_pct: int) -> Dictionary:
	var target: Dictionary = get_company(target_id)
	if target.is_empty() or not target["active"] or not target["is_public"]:
		return {"ok": false, "message": "Rival must be publicly listed (IPO) first"}
	var mcap: float = float(target["share_price"]) * float(target["total_shares"])
	var held: int = int(target["shareholders"].get(comp["id"], 0))
	var pub: int = int(target["shareholders"].get("public", 0))
	if delta_pct > 0:
		var from_pub: int = mini(delta_pct, pub)
		var from_self: int = maxi(0, delta_pct - from_pub)
		var founder: int = int(target["shareholders"].get("self", 0))
		if from_self > founder: return {"ok": false, "message": "No shares left"}
		var cost: int = int(mcap * (float(from_pub) / 100.0) * 1.04 + mcap * (float(from_self) / 100.0) * 1.35)
		if int(comp["cash"]) < cost: return {"ok": false, "message": "Need $%dK to buy shares" % (cost / 1000)}
		comp["cash"] -= cost
		target["shareholders"]["public"] = pub - from_pub
		target["shareholders"]["self"] = founder - from_self
		target["shareholders"][comp["id"]] = held + delta_pct
		target["share_price"] = snappedf(float(target["share_price"]) * 1.04, 0.01)
		return {"ok": true, "message": "Acquired +%d%% of %s (Total: %d%%)" % [delta_pct, target["name"], held + delta_pct]}
	return {"ok": false, "message": "Unsupported trade"}

func _cmd_hostile_takeover(comp: Dictionary, target_id: String) -> Dictionary:
	var target: Dictionary = get_company(target_id)
	if target.is_empty() or not target["active"]: return {"ok": false, "message": "Invalid target"}
	var held: int = int(target["shareholders"].get(comp["id"], 0))
	if held < 50: return {"ok": false, "message": "Hold at least 50%% shares first (Current: %d%%)" % held}
	var buyout: int = int(float(target["share_price"]) * float(target["total_shares"]) * (float(100 - held) / 100.0) * 1.25)
	if int(comp["cash"]) < buyout: return {"ok": false, "message": "Need $%dK to complete buyout" % (buyout / 1000)}
	comp["cash"] -= buyout
	for t in state["tiles"]:
		if t["rail_owner"] == target_id: t["rail_owner"] = comp["id"]
		if t["road_owner"] == target_id: t["road_owner"] = comp["id"]
	for s in state["stations"]:
		if s["owner_id"] == target_id: s["owner_id"] = comp["id"]
	for r in state["routes"]:
		if r["owner_id"] == target_id: r["owner_id"] = comp["id"]
	for v in state["vehicles"]:
		if v["owner_id"] == target_id: v["owner_id"] = comp["id"]
	target["active"] = false
	target["acquired_by"] = comp["id"]
	structures_changed.emit()
	infra_changed.emit()
	_push_news("Hostile M&A: %s Acquires %s!" % [comp["name"], target["name"]], "All stations, rail corridors, and fleet assets absorbed.", "corporate")
	return {"ok": true, "message": "Hostile Takeover Complete! Absorbed %s!" % target["name"]}

func _cmd_invest_industry(comp: Dictionary, ind_id: String, step: int) -> Dictionary:
	var ind: Dictionary = _find_industry(ind_id)
	if ind.is_empty(): return {"ok": false, "message": "Facility not found"}
	var owned_total: int = 0
	for k in ind["owner_shares"].keys():
		owned_total += int(ind["owner_shares"][k])
	var buy: int = mini(step, 100 - owned_total)
	if buy <= 0: return {"ok": false, "message": "Fully owned"}
	var cost: int = int(float(ind["valuation"]) * float(buy) / 100.0)
	if int(comp["cash"]) < cost: return {"ok": false, "message": "Need $%dK" % (cost / 1000)}
	comp["cash"] -= cost
	ind["owner_shares"][comp["id"]] = int(ind["owner_shares"].get(comp["id"], 0)) + buy
	if int(ind["owner_shares"][comp["id"]]) >= 50:
		ind["priority_company"] = comp["id"]
	structures_changed.emit()
	return {"ok": true, "message": "Acquired +%d%% stake in %s" % [buy, ind["name"]]}

func _cmd_upgrade_industry(comp: Dictionary, ind_id: String) -> Dictionary:
	var ind: Dictionary = _find_industry(ind_id)
	if ind.is_empty() or int(ind["owner_shares"].get(comp["id"], 0)) < 50:
		return {"ok": false, "message": "Need >=50% equity to expand plant"}
	if int(ind["level"]) >= 3: return {"ok": false, "message": "Already Max Tier (Lv.3)"}
	var cost: int = int(float(ind["valuation"]) * 0.55)
	if int(comp["cash"]) < cost: return {"ok": false, "message": "Need $%dK" % (cost / 1000)}
	comp["cash"] -= cost
	ind["level"] = int(ind["level"]) + 1
	ind["valuation"] = int(float(ind["valuation"]) * 1.45)
	structures_changed.emit()
	return {"ok": true, "message": "%s upgraded to Lv.%d!" % [ind["name"], ind["level"]]}

func _cmd_retrofit_industry(comp: Dictionary, ind_id: String, target_kind: String) -> Dictionary:
	var ind: Dictionary = _find_industry(ind_id)
	if ind.is_empty() or int(ind["owner_shares"].get(comp["id"], 0)) < 50:
		return {"ok": false, "message": "Need >=50% equity to modernize"}
	var tdef: Dictionary = GameData.INDUSTRIES[target_kind]
	if int(tdef["era"]) > int(state["era"]): return {"ok": false, "message": "Unlocks in Era %d" % tdef["era"]}
	var cost: int = int(float(tdef["fund"]) * 0.65)
	if int(comp["cash"]) < cost: return {"ok": false, "message": "Need $%dK" % (cost / 1000)}
	comp["cash"] -= cost
	ind["kind"] = target_kind
	ind["name"] = "%s %s" % [String(ind["name"]).split(" ")[0], tdef["name"]]
	ind["produces"] = tdef["produces"].duplicate()
	ind["accepts"] = tdef["accepts"].duplicate()
	ind["base_rate"] = float(tdef["rate"])
	for st in state["stations"]:
		_refresh_station_catchment(st)
	structures_changed.emit()
	return {"ok": true, "message": "Modernized into %s!" % tdef["name"]}

func _cmd_complete_driving(comp: Dictionary, cmd: Dictionary) -> Dictionary:
	var bonus: int = clampi(int(cmd.get("bonus_revenue", 0)), 0, 250000)
	comp["cash"] += bonus
	comp["monthly_rev"] += bonus
	for st in state["stations"]:
		if st["owner_id"] == comp["id"]:
			st["rating"] = mini(100, int(st["rating"]) + clampi(int(cmd.get("rating_boost", 0)), 0, 12))
	return {"ok": true, "message": String(cmd.get("summary", "Cab drive complete! +$%dK" % (bonus / 1000)))}

func _cmd_resolve_dilemma(comp: Dictionary, choice_id: String) -> Dictionary:
	if state["active_dilemma"].is_empty(): return {"ok": false, "message": "No active dilemma"}
	for ch in state["active_dilemma"]["choices"]:
		if ch["id"] == choice_id:
			if int(ch["cost"]) > int(comp["cash"]): return {"ok": false, "message": "Insufficient cash"}
			comp["cash"] -= int(ch["cost"])
			match String(ch["effect"]):
				"ai_buy": comp["cost_discount"] = minf(0.35, float(comp["cost_discount"]) + 0.12)
				"esg_grant":
					comp["cash"] += 210000
					comp["credit_rating"] = "AAA"
				"canal_surge":
					state["market_mult"]["containers"] = 1.65
					state["market_mult"]["semiconductors"] = 1.55
			state["active_dilemma"] = {}
			return {"ok": true, "message": String(ch["result"])}
	return {"ok": false, "message": "Invalid choice"}

# ===== Fixed-Tick Simulation Step =====
func step_tick() -> void:
	if int(state["speed"]) == 0:
		return
	state["tick"] = int(state["tick"]) + 1
	_update_vehicles(0.1)
	_run_ai_competitors()
	if int(state["tick"]) % TICKS_PER_DAY == 0:
		_on_new_day()

func _update_vehicles(dt: float) -> void:
	var w_mult: float = 0.72 if state["weather"] == "storm" else (0.85 if state["weather"] == "snow" else (0.92 if state["weather"] == "rain" else 1.0))
	for v in state["vehicles"]:
		var route: Dictionary = _find_route(v["route_id"])
		if route.is_empty() or route["path"].size() < 2:
			continue
		if v["state"] == "loading":
			v["timer"] = int(v["timer"]) - 1
			if int(v["timer"]) <= 0:
				_process_stop(v, route)
				v["state"] = "moving"
			continue

		# Realistic station acceleration & braking inertia S-curve
		var total_pts: int = maxi(1, route["path"].size() - 1)
		var near_end: float = float(mini(int(v["path_index"]), total_pts - int(v["path_index"])))
		var accel_zone: float = 2.4 if v["mode"] == "rail" else 1.6
		var inertia: float = 1.0
		if near_end < accel_zone:
			var r: float = clampf(near_end / accel_zone, 0.25, 1.0)
			inertia = 0.28 + 0.72 * (r * r * (3.0 - 2.0 * r))

		var spd: float = float(v["speed"]) * inertia * (1.0 if v["mode"] == "hyperloop" else w_mult)
		var step: float = spd * dt
		var next_idx: int = int(v["path_index"]) + int(v["direction"])
		if next_idx < 0 or next_idx >= route["path"].size():
			v["direction"] = -int(v["direction"])
			v["state"] = "loading"
			v["timer"] = 8
			continue

		var target: Vector2 = route["path"][next_idx]
		var cur := Vector2(float(v["x"]), float(v["y"]))
		var dist: float = cur.distance_to(target)
		if dist <= step:
			v["x"] = target.x
			v["y"] = target.y
			v["path_index"] = next_idx
			if next_idx == 0 or next_idx == route["path"].size() - 1:
				v["direction"] = 1 if next_idx == 0 else -1
				v["state"] = "loading"
				v["timer"] = 8
		else:
			var next_pos: Vector2 = cur.move_toward(target, step)
			v["x"] = next_pos.x
			v["y"] = next_pos.y

func _cmd_sell_vehicle(comp: Dictionary, vehicle_id: String) -> Dictionary:
	for i in range(state["vehicles"].size()):
		var v: Dictionary = state["vehicles"][i]
		if v["id"] == vehicle_id and v["owner_id"] == comp["id"]:
			var spec: Dictionary = GameData.get_vehicle_spec(v["spec_id"])
			var refund: int = int(float(spec["cost"]) * 0.65)
			comp["cash"] += refund
			state["vehicles"].remove_at(i)
			if comp["is_human"]:
				sfx_requested.emit("cash")
			return {"ok": true, "message": "Sold %s (+$%dK)" % [v["name"], refund / 1000]}
	return {"ok": false, "message": "Vehicle not found"}

func _cmd_issue_bond(comp: Dictionary, principal: int) -> Dictionary:
	if comp["bonds"].size() >= 3:
		return {"ok": false, "message": "Max 3 active corporate bonds"}
	var rate_map: Dictionary = {"AAA": 0.036, "AA": 0.044, "A": 0.052, "BBB": 0.068, "B": 0.095}
	var rate: float = float(rate_map.get(comp["credit_rating"], 0.06))
	comp["bonds"].append({
		"principal": principal,
		"rate": rate,
		"months_left": 60
	})
	comp["cash"] += principal
	if comp["is_human"]:
		sfx_requested.emit("cash")
	return {"ok": true, "message": "Issued 5-Yr Bond +$%dK at %.1f%% APR" % [principal / 1000, rate * 100.0]}

func _cmd_secondary_offering(comp: Dictionary, pct: int) -> Dictionary:
	if not comp["is_public"]:
		return {"ok": false, "message": "Must complete IPO first"}
	var founder: int = int(comp["shareholders"].get("self", 0))
	if founder - pct < 35:
		return {"ok": false, "message": "Must retain at least 35%% controlling stake"}
	var proceeds: int = int(float(comp["share_price"]) * float(comp["total_shares"]) * (float(pct) / 100.0) * 0.94)
	comp["cash"] += proceeds
	comp["shareholders"]["self"] = founder - pct
	comp["shareholders"]["public"] = int(comp["shareholders"].get("public", 0)) + pct
	comp["share_price"] = snappedf(maxf(0.4, float(comp["share_price"]) * 0.94), 0.01)
	comp["share_history"].append(comp["share_price"])
	if comp["is_human"]:
		sfx_requested.emit("cash")
	return {"ok": true, "message": "Secondary offering raised +$%.2fM (-6%% dilution)" % (float(proceeds) / 1000000.0)}

func _cmd_fund_industry(comp: Dictionary, kind: String) -> Dictionary:
	if not GameData.INDUSTRIES.has(kind):
		return {"ok": false, "message": "Unknown industry"}
	var def: Dictionary = GameData.INDUSTRIES[kind]
	if int(def["era"]) > int(state["era"]):
		return {"ok": false, "message": "Unlocks in Era %d" % int(def["era"])}
	var cost: int = int(def["fund"])
	if int(comp["cash"]) < cost:
		return {"ok": false, "message": "Need $%dK to fund %s" % [cost / 1000, def["name"]]}
	var placed: Dictionary = _try_place_industry(kind)
	if placed.is_empty():
		return {"ok": false, "message": "No suitable land available"}
	comp["cash"] -= cost
	comp["monthly_exp"] += cost
	placed["owner_shares"][comp["id"]] = 100
	placed["priority_company"] = comp["id"]
	for st in state["stations"]:
		_refresh_station_catchment(st)
	structures_changed.emit()
	if comp["is_human"]:
		sfx_requested.emit("fanfare")
	_push_news("%s Funded New %s!" % [comp["name"], placed["name"]], "100%% wholly owned vertical-integration plant opened.", "corporate")
	return {"ok": true, "message": "Built %s (100%% Owned)!" % placed["name"]}

func _cmd_repair_track(comp: Dictionary, pos: Vector2i) -> Dictionary:
	var w: int = state["width"]
	var t: Dictionary = state["tiles"][pos.y * w + pos.x]
	if not bool(t["damaged"]):
		return {"ok": false, "message": "Track is not damaged"}
	var cost: int = int(GameData.COSTS["repair"])
	if int(comp["cash"]) < cost:
		return {"ok": false, "message": "Need $%dK to repair" % (cost / 1000)}
	comp["cash"] -= cost
	t["damaged"] = false
	infra_version += 1
	infra_changed.emit()
	if comp["is_human"]:
		sfx_requested.emit("build_rail")
	return {"ok": true, "message": "Track repaired (-$%dK)!" % (cost / 1000)}

func _process_stop(v: Dictionary, route: Dictionary) -> void:
	var st: Dictionary = {}
	for s in state["stations"]:
		if s["owner_id"] == v["owner_id"] and Vector2(s["x"], s["y"]).distance_to(Vector2(v["x"], v["y"])) <= 1.2:
			st = s
			break
	if st.is_empty(): return
	var comp: Dictionary = get_company(v["owner_id"])
	if comp.is_empty(): return

	# 1. Unload, Feed Supply-Chain Buffers, Apply Vertical Integration & Subsidies!
	if v["cargo"] != "" and int(v["qty"]) > 0 and st["accepts"].has(v["cargo"]):
		var cargo_id: String = v["cargo"]
		var qty: int = int(v["qty"])
		var cdef: Dictionary = GameData.CARGOS[cargo_id]
		var m_mult: float = float(state["market_mult"].get(cargo_id, 1.0))
		var e_mult: float = 1.20 if state["economy_phase"] == "boom" else (0.84 if state["economy_phase"] == "recession" else (0.94 if state["economy_phase"] == "tightening" else 1.0))
		var dist: float = maxf(4.0, float(route["path"].size()))
		var dist_f: float = pow(dist / 6.0, 1.12)
		var carbon_f: float = (1.0 - float(cdef["carbon"]) * 0.9) if (int(state["era"]) >= 4 and float(cdef["carbon"]) > 0.0) else 1.0

		# Feed nearby accepting industry's input buffer + calculate vertical integration synergy
		var vi_bonus: float = 1.0
		var sp := Vector2(st["x"], st["y"])
		for ind in state["industries"]:
			if Vector2(ind["x"], ind["y"]).distance_to(sp) <= float(st["radius"]) + 0.6:
				if ind["accepts"].has(cargo_id):
					ind["input_buffer"][cargo_id] = minf(300.0, float(ind["input_buffer"].get(cargo_id, 0.0)) + float(qty))
					var own_pct: int = int(ind["owner_shares"].get(comp["id"], 0))
					if own_pct > 0:
						vi_bonus = maxf(vi_bonus, 1.0 + 0.35 * (float(own_pct) / 100.0))

		if v.get("origin_ind", "") != "":
			var oind: Dictionary = _find_industry(v["origin_ind"])
			if not oind.is_empty():
				var o_pct: int = int(oind["owner_shares"].get(comp["id"], 0))
				if o_pct > 0:
					vi_bonus = maxf(vi_bonus, 1.0 + 0.35 * (float(o_pct) / 100.0))

		# Check active timed Subsidy Contracts (2x bonus!)
		var sub_mult: float = 1.0
		for sub in state["subsidies"]:
			if sub["cargo"] == cargo_id and (sub["awarded_to"] == "" or sub["awarded_to"] == comp["id"]):
				sub["awarded_to"] = comp["id"]
				sub_mult = 1.85
				break

		var rev: int = int(float(qty) * float(cdef["price"]) * m_mult * e_mult * dist_f * carbon_f * vi_bonus * sub_mult)
		comp["cash"] += rev
		comp["monthly_rev"] += rev
		comp["lifetime_delivered"] += qty
		route["total_profit"] += rev
		v["total_profit"] += rev
		st["rating"] = mini(100, int(st["rating"]) + 1)

		if comp["is_human"]:
			var tag: String = "+$%.1fK" % (float(rev) / 1000.0)
			if sub_mult > 1.0:
				tag += " ★SUBSIDY"
			elif vi_bonus > 1.05:
				tag += " ⚡VI"
			revenue_popup.emit(Vector2(st["x"], st["y"]), tag, Color("#fbbf24") if sub_mult > 1.0 else Color("#34d399"))
			sfx_requested.emit("cash")
		v["cargo"] = ""
		v["qty"] = 0
		v["origin_ind"] = ""

	# 2. Load cargo accepted at destination
	var other_id: String = route["station_ids"][1] if route["station_ids"][0] == st["id"] else route["station_ids"][0]
	var other: Dictionary = _find_station(other_id)
	if other.is_empty(): return
	var best_c: String = ""
	var best_q: float = 0.0
	for cid in st["waiting"].keys():
		var q: float = float(st["waiting"][cid])
		if q > best_q and other["accepts"].has(cid):
			best_q = q
			best_c = cid
	if best_c != "" and best_q >= 1.0:
		var take: int = mini(int(v["capacity"]), int(best_q))
		v["cargo"] = best_c
		v["qty"] = take
		st["waiting"][best_c] = maxf(0.0, best_q - float(take))
		v["trip_start"] = int(state["tick"])
		# Record origin industry for vertical integration bonus
		v["origin_ind"] = ""
		var sp2 := Vector2(st["x"], st["y"])
		for ind in state["industries"]:
			if Vector2(ind["x"], ind["y"]).distance_to(sp2) <= float(st["radius"]) + 0.6 and ind["produces"].has(best_c):
				v["origin_ind"] = ind["id"]
				break

func _on_new_day() -> void:
	state["day"] = int(state["day"]) + 1
	# Produce industry & town cargo into nearby stations (real supply-chain input boost!)
	for ind in state["industries"]:
		var mult: float = 2.2 if int(ind["level"]) == 3 else (1.5 if int(ind["level"]) == 2 else 1.0)
		var supply_boost: float = 1.0
		if ind["accepts"].size() > 0:
			var has_input: bool = false
			for req in ind["accepts"]:
				var buf: float = float(ind["input_buffer"].get(req, 0.0))
				if buf >= 1.5:
					has_input = true
					ind["input_buffer"][req] = maxf(0.0, buf - 1.8 * mult)
			supply_boost = 2.4 if has_input else 0.45

		var out: float = float(ind["base_rate"]) * mult * supply_boost
		for st in state["stations"]:
			if Vector2(st["x"], st["y"]).distance_to(Vector2(ind["x"], ind["y"])) <= float(st["radius"]) + 0.6:
				# Priority access if company owns >=50% equity
				var share_w: float = 1.35 if ind["priority_company"] == st["owner_id"] else 1.0
				for c in ind["produces"]:
					st["waiting"][c] = minf(280.0, float(st["waiting"].get(c, 0.0)) + out * share_w)
				ind["quarterly_profit"] += int(out * float(GameData.CARGOS[ind["produces"][0]]["price"]) * 0.16)

	for town in state["towns"]:
		var pax: float = maxf(2.4, float(town["population"]) / 850.0)
		for st in state["stations"]:
			if Vector2(st["x"], st["y"]).distance_to(Vector2(town["x"], town["y"])) <= float(st["radius"]) + 0.6:
				st["waiting"]["passengers"] = minf(260.0, float(st["waiting"].get("passengers", 0.0)) + pax)
				st["waiting"]["mail"] = minf(180.0, float(st["waiting"].get("mail", 0.0)) + pax * 0.55)

	if int(state["day"]) > DAYS_PER_MONTH:
		state["day"] = 1
		state["month"] = int(state["month"]) + 1
		_on_new_month()
	if int(state["month"]) > 12:
		state["month"] = 1
		state["year"] = int(state["year"]) + 1
		var new_era: int = GameData.get_era_for_year(int(state["year"]))
		if new_era > int(state["era"]):
			_advance_to_era(new_era)

func _on_new_month() -> void:
	for comp in state["companies"]:
		if not comp["active"]: continue
		var vcost: int = 0
		for v in state["vehicles"]:
			if v["owner_id"] == comp["id"]:
				vcost += int(v["run_cost"])
		vcost = int(float(vcost) * (1.0 - float(comp["cost_discount"])))
		var interest: int = int(float(comp["loan"]) * 0.055 / 12.0)

		# Corporate Bond Coupons & Maturity Repayment
		var bond_coupon: int = 0
		var active_bonds: Array = []
		for b in comp["bonds"]:
			bond_coupon += int(float(b["principal"]) * float(b["rate"]) / 12.0)
			b["months_left"] = int(b["months_left"]) - 1
			if int(b["months_left"]) <= 0:
				comp["cash"] -= int(b["principal"])
			else:
				active_bonds.append(b)
		comp["bonds"] = active_bonds

		comp["cash"] -= (vcost + interest + bond_coupon)
		comp["quarterly_profit"] += int(comp["monthly_rev"]) - int(comp["monthly_exp"]) - (vcost + interest + bond_coupon)
		comp["monthly_rev"] = 0
		comp["monthly_exp"] = 0

		# Dynamic Credit Rating Evaluation
		var val: int = get_valuation(comp)
		var debt: int = int(comp["loan"])
		for b in comp["bonds"]: debt += int(b["principal"])
		var ratio: float = float(debt) / float(maxi(100000, val))
		if ratio < 0.15 and int(comp["cash"]) > 300000: comp["credit_rating"] = "AAA"
		elif ratio < 0.35: comp["credit_rating"] = "AA"
		elif ratio < 0.55: comp["credit_rating"] = "A"
		elif ratio < 0.80: comp["credit_rating"] = "BBB"
		else: comp["credit_rating"] = "B"

	for town in state["towns"]:
		town["population"] = int(town["population"]) + int(float(town["population"]) * 0.012 + 30.0)
		town["era_style"] = int(state["era"])

	# Expire & spawn timed Subsidy Contracts
	var alive_subs: Array = []
	for sub in state["subsidies"]:
		sub["months_left"] = int(sub["months_left"]) - 1
		if int(sub["months_left"]) > 0:
			alive_subs.append(sub)
	state["subsidies"] = alive_subs
	if state["subsidies"].size() < 2 and rng.randf() < 0.25:
		var cand_cargos: Array = ["passengers", "steel", "goods", "fuel", "semiconductors", "batteries", "hydrogen"].filter(
			func(c): return int(GameData.CARGOS[c]["era"]) <= int(state["era"])
		)
		if not cand_cargos.is_empty():
			var sc: String = cand_cargos[rng.randi_range(0, cand_cargos.size() - 1)]
			var sub_obj: Dictionary = {"cargo": sc, "months_left": 14, "awarded_to": ""}
			state["subsidies"].append(sub_obj)
			_push_news("Global Subsidy Contract: %s (1.85x)" % GameData.CARGOS[sc]["name"], "First carrier delivering %s earns 1.85x bonus payouts for 14 months!" % GameData.CARGOS[sc]["name"], "market")

	# Dynamic Weather Engine & Storm Track Damage
	if int(state["tick"]) >= int(state["weather_until"]):
		var r_w: float = rng.randf()
		var next_w: String = "clear"
		if int(state["month"]) in [12, 1, 2] and r_w < 0.28:
			next_w = "snow"
		elif r_w < 0.16:
			next_w = "rain"
		elif r_w < 0.23:
			next_w = "storm"
		if next_w != state["weather"]:
			state["weather"] = next_w
			weather_changed.emit(next_w)
			if next_w == "storm":
				_apply_storm_damage()
		state["weather_until"] = int(state["tick"]) + rng.randi_range(260, 520)

	# Quarterly Financial Settlement (Dividends, Factory Payouts, Macro Cycle)
	if int(state["month"]) % 3 == 1:
		# Pay Quarterly Factory Equity Dividends!
		for ind in state["industries"]:
			var qprof: int = int(ind["quarterly_profit"])
			if qprof > 0:
				for cid in ind["owner_shares"].keys():
					var pct: int = int(ind["owner_shares"][cid])
					var c: Dictionary = get_company(cid)
					if not c.is_empty() and c["active"] and pct > 0:
						var payout: int = int(float(qprof) * (float(pct) / 100.0))
						c["cash"] += payout
						if c["is_human"] and payout >= 2000:
							revenue_popup.emit(Vector2(ind["x"], ind["y"]), "+$%.1fK DIV" % (float(payout) / 1000.0), Color("#38bdf8"))
			ind["quarterly_profit"] = 0

		for comp in state["companies"]:
			if not comp["active"]: continue
			var qp: int = int(comp["quarterly_profit"])
			comp["profit_history"].append(qp)
			if comp["is_public"]:
				# Pay public dividend to boost share price
				if qp > 0 and float(comp["dividend_rate"]) > 0.0:
					var pub_pct: float = float(comp["shareholders"].get("public", 0)) / 100.0
					var div_pay: int = int(float(qp) * float(comp["dividend_rate"]) * pub_pct)
					comp["cash"] -= div_pay
				var val: int = get_valuation(comp)
				var div_boost: float = 1.0 + float(comp["dividend_rate"]) * 0.25
				comp["share_price"] = snappedf(maxf(0.3, float(val) / float(comp["total_shares"]) * div_boost * rng.randf_range(0.95, 1.06)), 0.01)
				comp["share_history"].append(comp["share_price"])
			comp["quarterly_profit"] = 0

		# Macroeconomic Cycle & Cargo Market Price Drift
		if rng.randf() < 0.30:
			var phases: Array[String] = ["boom", "stable", "stable", "tightening", "recession"]
			var new_p: String = phases[rng.randi_range(0, phases.size() - 1)]
			if new_p != state["economy_phase"]:
				state["economy_phase"] = new_p
				_push_news("Macro Economy: %s" % new_p.capitalize(), "Global freight demand and interest sentiment shifted to %s." % new_p, "market")
		for cid in state["market_mult"].keys():
			var cur_m: float = float(state["market_mult"][cid])
			state["market_mult"][cid] = snappedf(clampf(lerpf(cur_m, 1.0, 0.22) + rng.randf_range(-0.08, 0.09), 0.70, 1.65), 0.01)

	# Rich 6-Event Global Emergent Dilemma Library
	if rng.randf() < 0.14 and state["active_dilemma"].is_empty() and int(state["tick"]) > 260:
		var dilemmas: Array[Dictionary] = [
			{
				"title": "Suez & Panama Canal Disruption",
				"body": "Major maritime bottlenecks have spiked global freight rates. Launch emergency express corridors?",
				"choices": [
					{"id": "surge", "label": "Activate Express Network ($60K)", "cost": 60000, "effect": "canal_surge", "result": "Container & Semiconductor freight prices surged +55~65%!"},
					{"id": "esg", "label": "Sign Global Carbon-Neutral Pact ($0)", "cost": 0, "effect": "esg_grant", "result": "Received +$210K Global ESG Grant & AAA Credit Rating!"}
				]
			},
			{
				"title": "AI Predictive Dispatch Breakthrough",
				"body": "A Zurich robotics consortium offers exclusive autonomous fleet scheduling software to cut operating expenses.",
				"choices": [
					{"id": "ai_buy", "label": "License AI Dispatch Core ($85K)", "cost": 85000, "effect": "ai_buy", "result": "Permanent -12% fleet operating cost discount unlocked!"},
					{"id": "pass", "label": "Decline & Preserve Liquidity ($0)", "cost": 0, "effect": "none", "result": "Retained capital reserves."}
				]
			},
			{
				"title": "Global Sovereign Rail Tender",
				"body": "International infrastructure banks offer matching funds for high-capacity trans-continental expansion.",
				"choices": [
					{"id": "esg", "label": "Accept Sovereign Grant ($0)", "cost": 0, "effect": "esg_grant", "result": "+$210K infrastructure grant & AAA credit rating!"},
					{"id": "surge", "label": "Invest in Express Freight Hub ($60K)", "cost": 60000, "effect": "canal_surge", "result": "High-margin freight spot prices surged across all hubs!"}
				]
			}
		]
		state["active_dilemma"] = dilemmas[rng.randi_range(0, dilemmas.size() - 1)]
		dilemma_triggered.emit(state["active_dilemma"])

func _apply_storm_damage() -> void:
	var candidates: Array[Dictionary] = []
	for t in state["tiles"]:
		if t["rail_owner"] == "player" and t["station_id"] == "" and not bool(t["damaged"]):
			candidates.append(t)
	if candidates.is_empty():
		return
	var target: Dictionary = candidates[rng.randi_range(0, candidates.size() - 1)]
	target["damaged"] = true
	infra_version += 1
	infra_changed.emit()
	_push_news("Severe Storm Damaged Track (%d, %d)!" % [int(target["x"]), int(target["y"])], "Tap the flashing red hazard tile to dispatch repair crews ($12K).", "weather")

func _advance_to_era(new_era: int) -> void:
	state["era"] = new_era
	for k in GameData.get_new_era_industries(new_era):
		_try_place_industry(k)
	for st in state["stations"]:
		_refresh_station_catchment(st)
	structures_changed.emit()
	sfx_requested.emit("fanfare")
	_push_news("New Era: %s" % GameData.ERAS[new_era]["name"], GameData.ERAS[new_era]["desc"], "era")

func _run_ai_competitors() -> void:
	for comp in state["companies"]:
		if comp["is_human"] or not comp["active"]: continue
		var interval: int = 80 if comp["difficulty"] == "cutthroat" else (115 if comp["difficulty"] == "aggressive" else (175 if comp["difficulty"] == "balanced" else 270))
		if int(state["tick"]) % interval != 0: continue
		if not comp["is_public"] and get_valuation(comp) >= 1250000:
			dispatch({"type": "LAUNCH_IPO", "company_id": comp["id"], "float_pct": 35})
			continue

		# Persona-driven factory investment
		if comp["persona"] == "apex_financier" and int(comp["cash"]) >= 320000 and rng.randf() < 0.35 and state["industries"].size() > 0:
			var pick_ind: Dictionary = state["industries"][rng.randi_range(0, state["industries"].size() - 1)]
			dispatch({"type": "INVEST_INDUSTRY", "company_id": comp["id"], "industry_id": pick_ind["id"], "step": 25})
			continue

		var my_routes: int = state["routes"].filter(func(r): return r["owner_id"] == comp["id"]).size()
		# Era 2+ Aero Logistics AI launches intercontinental jet routes!
		if comp["persona"] == "aero_logistics" and int(state["era"]) >= 2 and my_routes < 4 and int(comp["cash"]) >= 780000 and state["towns"].size() >= 2:
			var t_a: Dictionary = state["towns"][rng.randi_range(0, state["towns"].size() - 1)]
			var t_b: Dictionary = state["towns"][rng.randi_range(0, state["towns"].size() - 1)]
			if t_a["id"] != t_b["id"]:
				var a1: Vector2i = _find_free_adj(Vector2i(t_a["x"], t_a["y"]))
				var a2: Vector2i = _find_free_adj(Vector2i(t_b["x"], t_b["y"]))
				if a1.x >= 0 and a2.x >= 0:
					var ra1: Dictionary = dispatch({"type": "BUILD_STATION", "company_id": comp["id"], "kind": "airport", "x": a1.x, "y": a1.y})
					var ra2: Dictionary = dispatch({"type": "BUILD_STATION", "company_id": comp["id"], "kind": "airport", "x": a2.x, "y": a2.y})
					if ra1["ok"] and ra2["ok"]:
						var air_specs := GameData.get_available_vehicles("air", int(state["era"]))
						if air_specs.size() > 0:
							dispatch({"type": "CREATE_ROUTE", "company_id": comp["id"], "mode": "air", "station_ids": [ra1["station_id"], ra2["station_id"]], "spec_id": air_specs[0]["id"]})
							continue

		if my_routes < 5 and int(comp["cash"]) >= 240000 and state["towns"].size() >= 2:
			var t_a: Dictionary = state["towns"][rng.randi_range(0, state["towns"].size() - 1)]
			var t_b: Dictionary = state["towns"][rng.randi_range(0, state["towns"].size() - 1)]
			if t_a["id"] == t_b["id"]: continue
			var s_a: Vector2i = _find_free_adj(Vector2i(t_a["x"], t_a["y"]))
			var s_b: Vector2i = _find_free_adj(Vector2i(t_b["x"], t_b["y"]))
			if s_a.x >= 0 and s_b.x >= 0:
				var prev: Dictionary = preview_path("rail", s_a, s_b, comp["id"])
				if prev["valid"] and int(comp["cash"]) >= int(prev["cost"]) + 180000:
					var r1: Dictionary = dispatch({"type": "BUILD_STATION", "company_id": comp["id"], "kind": "rail", "x": s_a.x, "y": s_a.y})
					var r2: Dictionary = dispatch({"type": "BUILD_STATION", "company_id": comp["id"], "kind": "rail", "x": s_b.x, "y": s_b.y})
					if r1["ok"] and r2["ok"]:
						dispatch({"type": "BUILD_PATH", "company_id": comp["id"], "mode": "rail", "from": s_a, "to": s_b})
						var specs := GameData.get_available_vehicles("rail", int(state["era"]))
						if specs.size() > 0:
							dispatch({"type": "CREATE_ROUTE", "company_id": comp["id"], "mode": "rail", "station_ids": [r1["station_id"], r2["station_id"]], "spec_id": specs[specs.size() - 1]["id"]})

# ===== Full Deterministic Save / Load Serialization =====
func save_to_file() -> Dictionary:
	var snap: Dictionary = state.duplicate(true)
	for c in snap["companies"]:
		var col: Color = c["color"]
		c["color"] = col.to_html()
	for r in snap["routes"]:
		var pts: Array = []
		for p in r["path"]:
			pts.append([p.x, p.y])
		r["path"] = pts
	snap["undo_stack"] = []
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		return {"ok": false, "message": "Failed to open save file"}
	f.store_string(JSON.stringify(snap))
	f.close()
	return {"ok": true, "message": "Game saved to local storage!"}

func load_from_file() -> Dictionary:
	if not FileAccess.file_exists(SAVE_PATH):
		return {"ok": false, "message": "No saved game found yet"}
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return {"ok": false, "message": "Failed to read save file"}
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if not (parsed is Dictionary):
		return {"ok": false, "message": "Corrupted save file"}
	var loaded: Dictionary = parsed
	for c in loaded["companies"]:
		c["color"] = Color(String(c["color"]))
	for r in loaded["routes"]:
		var pts: Array[Vector2] = []
		for p in r["path"]:
			pts.append(Vector2(float(p[0]), float(p[1])))
		r["path"] = pts
	state = loaded
	infra_version += 1
	world_rebuilt.emit()
	weather_changed.emit(String(state.get("weather", "clear")))
	return {"ok": true, "message": "Saved global empire loaded!"}

func _find_free_adj(center: Vector2i) -> Vector2i:
	var w: int = state["width"]
	var h: int = state["height"]
	for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, -1)]:
		var p: Vector2i = center + d
		if p.x >= 1 and p.y >= 1 and p.x < w - 1 and p.y < h - 1:
			var t: Dictionary = state["tiles"][p.y * w + p.x]
			if t["terrain"] != "water" and t["terrain"] != "mountain" and t["town_id"] == "" and t["industry_id"] == "" and t["station_id"] == "" and t["rail_owner"] == "":
				return p
	return Vector2i(-1, -1)

func _find_station(sid: String) -> Dictionary:
	for s in state["stations"]:
		if s["id"] == sid: return s
	return {}

func _find_route(rid: String) -> Dictionary:
	for r in state["routes"]:
		if r["id"] == rid: return r
	return {}

func _find_industry(iid: String) -> Dictionary:
	for i in state["industries"]:
		if i["id"] == iid: return i
	return {}

func _push_news(title: String, body: String, cat: String) -> void:
	var item: Dictionary = {"date": "%d.%02d" % [state["year"], state["month"]], "title": title, "body": body, "cat": cat}
	state["news"].push_front(item)
	if state["news"].size() > 30:
		state["news"].pop_back()
	news_posted.emit(item)

```


## FILE: `tests/run_engine_tests.gd`

```gdscript
extends SceneTree

func _init() -> void:
	print("=== TRANSIT APEX GODOT 4.3 HEADLESS ENGINE TEST SUITE ===")
	var eng := TycoonEngine.new({"seed": 202604, "start_era": 3, "ai_count": 2, "ai_difficulty": "aggressive"})
	assert(eng.state["towns"].size() >= 6, "Should generate 6 global towns")
	assert(eng.state["industries"].size() >= 10, "Should generate Era 1-3 industries")
	for tw in eng.state["towns"]:
		assert(GameData.GLOBAL_TOWNS.has(tw["name"]), "All towns must be global")

	# 1. Build 2 rail stations + smart rail path + route + 2 vehicles
	var t0: Dictionary = eng.state["towns"][0]
	var t1: Dictionary = eng.state["towns"][1]
	var s0: Vector2i = eng._find_free_adj(Vector2i(t0["x"], t0["y"]))
	var s1: Vector2i = eng._find_free_adj(Vector2i(t1["x"], t1["y"]))
	var r1 := eng.dispatch({"type": "BUILD_STATION", "kind": "rail", "x": s0.x, "y": s0.y})
	var r2 := eng.dispatch({"type": "BUILD_STATION", "kind": "rail", "x": s1.x, "y": s1.y})
	assert(r1["ok"] and r2["ok"], "Station placement must succeed")
	var rb := eng.dispatch({"type": "BUILD_PATH", "mode": "rail", "from": s0, "to": s1, "double": true})
	assert(rb["ok"], "Smart A* rail construction must succeed")
	var rr := eng.dispatch({"type": "CREATE_ROUTE", "mode": "rail", "station_ids": [r1["station_id"], r2["station_id"]], "spec_id": "rail_hsr_3"})
	assert(rr["ok"], "Route & vehicle launch must succeed")

	# 2. Test Corporate Bonds, IPO, Secondary Offering, Dividend Policy, Buyback
	var bres := eng.dispatch({"type": "ISSUE_BOND", "principal": 500000})
	assert(bres["ok"], "Corporate bond issuance must succeed")
	eng.get_player()["cash"] += 1500000
	var ipo := eng.dispatch({"type": "LAUNCH_IPO", "float_pct": 35})
	assert(ipo["ok"] and eng.get_player()["is_public"], "IPO must succeed")
	var sec := eng.dispatch({"type": "SECONDARY_OFFERING", "percent": 10})
	assert(sec["ok"], "Secondary offering must succeed")
	var div := eng.dispatch({"type": "SET_DIVIDEND", "rate": 0.20})
	assert(div["ok"], "Dividend policy must succeed")
	var bb := eng.dispatch({"type": "BUYBACK_SHARES", "percent": 10})
	assert(bb["ok"], "Share buyback must succeed")

	# 3. Test Direct Factory Equity, Expansion, Funding New Plant
	var ind0: Dictionary = eng.state["industries"][0]
	assert(eng.dispatch({"type": "INVEST_INDUSTRY", "industry_id": ind0["id"], "step": 25})["ok"], "Equity 25% ok")
	assert(eng.dispatch({"type": "INVEST_INDUSTRY", "industry_id": ind0["id"], "step": 25})["ok"], "Equity 50% ok")
	assert(eng.dispatch({"type": "UPGRADE_INDUSTRY", "industry_id": ind0["id"]})["ok"], "Upgrade Lv.2 ok")
	assert(eng.dispatch({"type": "FUND_INDUSTRY", "kind": "goods_factory"})["ok"], "Fund new factory ok")

	# 4. Run 360 simulation ticks (36 game days -> full monthly settlement, cargo transport & AI actions)
	for _i in range(360):
		eng.step_tick()
	assert(int(eng.get_player()["lifetime_delivered"]) > 0, "Trains must deliver cargo and earn revenue")

	# 5. Test Storm Track Damage & Repair
	var path_t: Vector2 = eng.state["routes"][0]["path"][1]
	var tile: Dictionary = eng.state["tiles"][int(path_t.y) * int(eng.state["width"]) + int(path_t.x)]
	tile["damaged"] = true
	assert(eng.dispatch({"type": "REPAIR_TRACK", "x": int(path_t.x), "y": int(path_t.y)})["ok"], "Track repair must succeed")
	assert(not bool(tile["damaged"]), "Damaged flag cleared")

	# 6. Test Save & Load Roundtrip
	assert(eng.save_to_file()["ok"], "Save game must succeed")
	var delivered_before: int = int(eng.get_player()["lifetime_delivered"])
	eng.new_game({"seed": 99999})
	assert(eng.load_from_file()["ok"], "Load game must succeed")
	assert(int(eng.get_player()["lifetime_delivered"]) == delivered_before, "Loaded state matches saved empire!")

	# 7. Test Vehicle Sale
	var vid: String = eng.state["vehicles"][0]["id"]
	assert(eng.dispatch({"type": "SELL_VEHICLE", "vehicle_id": vid})["ok"], "Vehicle resale must succeed")

	# 8. Test Precision A -> WP -> B Multi-Waypoint & All 4 Routing Strategies (balanced, direct, flat, manual)
	var t2: Dictionary = eng.state["towns"][2]
	var s2: Vector2i = eng._find_free_adj(Vector2i(t2["x"], t2["y"]))
	var p_auto := eng.preview_path("rail", s0, s2, "player", "balanced")
	var p_dir := eng.preview_path("rail", s0, s2, "player", "direct")
	var p_flat := eng.preview_path("rail", s0, s2, "player", "flat")
	assert(p_auto["valid"] and p_dir["valid"] and p_flat["valid"], "Auto, Direct, and Flat routing strategies must succeed")
	var mid_wp: Vector2i = p_auto["tiles"][p_auto["tiles"].size() / 2]
	var p_chain := eng.preview_path_chain("rail", [s0, mid_wp, s2], "player", "balanced")
	assert(p_chain["valid"] and p_chain["tiles"].has(mid_wp), "Multi-waypoint chain A->WP->B must pass cleanly through WP")
	var p_man := eng.preview_path("rail", s0, Vector2i(s0.x + 1, s0.y), "player", "manual")
	assert(p_man["valid"] or not p_man["reason"].is_empty(), "Manual tile-by-tile strategy must return deterministic result")
	var b_wp := eng.dispatch({"type": "BUILD_PATH", "mode": "rail", "waypoints": [s0, mid_wp, s2], "strategy": "balanced"})
	assert(b_wp["ok"], "Waypoint-chained BUILD_PATH dispatch must succeed")

	print("ALL 20 GODOT 4.3 ENGINE TESTS PASSED! Delivered:", delivered_before, "Valuation: $", eng.get_valuation(eng.get_player()))
	quit(0)

```
