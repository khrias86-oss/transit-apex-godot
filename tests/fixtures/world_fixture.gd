class_name WorldFixture
extends RefCounted

# Deterministic fixed-seed test fixtures for TRANSIT APEX headless GUT suites.
# Never mutates company cash directly; uses legitimate engine configuration and commands.

const DEFAULT_SEED: int = 202604


static func create_era3_world(seed_val: int = DEFAULT_SEED) -> TycoonEngine:
	return TycoonEngine.new({
		"seed": seed_val,
		"start_era": 3,
		"ai_count": 2,
		"ai_difficulty": "aggressive"
	})


static func create_ipo_ready_world(seed_val: int = DEFAULT_SEED) -> TycoonEngine:
	# Era 4 starts with legitimate $1.38M cash and $200K initial loan ($1.18M net valuation >= $1.0M IPO threshold)
	return TycoonEngine.new({
		"seed": seed_val,
		"start_era": 4,
		"ai_count": 2,
		"ai_difficulty": "balanced"
	})


static func create_connected_rail_world(seed_val: int = DEFAULT_SEED) -> Dictionary:
	var eng: TycoonEngine = create_era3_world(seed_val)
	var t0: Dictionary = eng.state["towns"][0]
	var t1: Dictionary = eng.state["towns"][1]
	var s0: Vector2i = eng._find_free_adj(Vector2i(int(t0["x"]), int(t0["y"])))
	var s1: Vector2i = eng._find_free_adj(Vector2i(int(t1["x"]), int(t1["y"])))
	var r1: Dictionary = eng.dispatch({"type": "BUILD_STATION", "kind": "rail", "x": s0.x, "y": s0.y})
	var r2: Dictionary = eng.dispatch({"type": "BUILD_STATION", "kind": "rail", "x": s1.x, "y": s1.y})
	var rb: Dictionary = eng.dispatch({"type": "BUILD_PATH", "mode": "rail", "from": s0, "to": s1, "double": true})
	var rr: Dictionary = eng.dispatch({
		"type": "CREATE_ROUTE",
		"mode": "rail",
		"station_ids": [String(r1.get("station_id", "")), String(r2.get("station_id", ""))],
		"spec_id": "rail_hsr_3"
	})
	return {
		"engine": eng,
		"s0": s0,
		"s1": s1,
		"station_a": r1,
		"station_b": r2,
		"build_path": rb,
		"route": rr
	}


static func find_clear_buildable_neighbor(eng: TycoonEngine, origin: Vector2i, mode: String = "rail") -> Vector2i:
	var w: int = int(eng.state["width"])
	var h: int = int(eng.state["height"])
	for d: Vector2i in SmartPathfinder.DIRS:
		var cand: Vector2i = origin + d
		if cand.x < 0 or cand.y < 0 or cand.x >= w or cand.y >= h:
			continue
		var t: Dictionary = eng.state["tiles"][cand.y * w + cand.x]
		if t["town_id"] != "" or t["industry_id"] != "" or t["station_id"] != "":
			continue
		if t["terrain"] == "water" or t["terrain"] == "mountain":
			continue
		if mode == "rail" and t["rail_owner"] != "" and t["rail_owner"] != "player":
			continue
		return cand
	return Vector2i(-1, -1)


# 평평한 초원 지도. 도시와 산업을 원하는 자리에 놓아 규칙 하나만 떼어 검사할 때 쓴다.
# towns: 좌표 목록, industries: [[종류, 좌표], ...], cash: 시작 자금(-1이면 기본값)
static func flat_world(towns: Array, industries: Array = [], era: int = 1, ai_count: int = 0, cash: int = -1) -> TycoonEngine:
	var eng := TycoonEngine.new({"seed": 11, "start_era": era, "ai_count": ai_count})
	if cash >= 0:
		eng.get_player()["cash"] = cash
	for t: Dictionary in eng.state["tiles"]:
		t.merge({"terrain": "grass", "elevation": 1, "town_id": "", "industry_id": "", "station_id": ""}, true)
	eng.state["industries"] = []
	eng.state["towns"] = []
	for i: int in range(towns.size()):
		var p: Vector2i = towns[i]
		eng.state["towns"].append({
			"id": "town_%d" % (i + 1), "name": GameData.GLOBAL_TOWNS[i], "x": p.x, "y": p.y,
			"population": 5000, "service_score": 0, "served": 0, "era_style": era
		})
		eng.tile_at(p)["town_id"] = "town_%d" % (i + 1)
	for pair: Array in industries:
		WorldGen.place_industry(eng, pair[0], pair[1])
	# 규칙 검사에 우연이 끼지 않게 날씨를 고정한다
	eng.state["weather_until"] = 1 << 40
	return eng


static func build_station(eng: TycoonEngine, p: Vector2i, kind: String = "rail", actor: String = "player") -> String:
	return String(eng.dispatch({"type": "BUILD_STATION", "kind": kind, "x": p.x, "y": p.y}, actor).get("station_id", ""))


static func run(eng: TycoonEngine, ticks: int) -> void:
	for _i: int in range(ticks):
		eng.step_tick()
