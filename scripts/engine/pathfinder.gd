class_name SmartPathfinder
extends RefCounted

const DIRS: Array[Vector2i] = [
	Vector2i(1, 0),
	Vector2i(-1, 0),
	Vector2i(0, 1),
	Vector2i(0, -1)
]
const FLANK: float = 4000.0            # 기차역 옆구리에 붙어 지나는 벌점(칸마다)
const STREET_RUN: float = 45000.0     # 선로와 찻길이 같은 칸을 나란히 쓰는 벌점(칸마다)
const THROAT_TURN: float = 13000.0    # 역 문 앞에서 바로 꺾는 벌점(선로 두 칸 값)

const LONG_SEARCH: int = 1500   # 이만큼 뒤져도 못 찾으면 도착지가 갇혔는지 살핀다
const WALL_LOOK: int = 400
const RELIEF_MAX_STEP: int = 1        # 높낮이 지도 지상 길의 1칸 최대 오르내림
const RELIEF_SLOPE_RAIL: float = 7200.0   # 철도 1단계 비탈 우회 가중치(balanced)
const RELIEF_SLOPE_ROAD: float = 3200.0   # 도로 1단계 비탈 우회 가중치(balanced)
const RELIEF_SLOPE_FLAT: float = 18000.0  # 평탄 전략(flat) 비탈 우회 가중치
const RELIEF_TUNNEL_PEN: float = 14000.0  # balanced 전략 절벽 터널 추가 가중치
const RELIEF_BRIDGE_PEN: float = 12000.0  # balanced 전략 협곡 다리 추가 가중치

# 선박 반폭(칸 단위, 1칸 = 16m = 화면 4.0단위)과 해안 여유(0.5칸)
const SHIP_HALF_BEAM: Dictionary = {
	"sea_ferry_1": 0.30,
	"sea_bulk_1": 0.35,
	"sea_container_2": 0.45,
	"sea_h2_5": 0.42
}
const SHIP_COAST_MARGIN: float = 0.50
# 좁은 해협 통과에 필요한 최소 수로 중심~해안 거리(칸). 큰 배는 3칸 이상 넓은 물길만 통과한다
const SHIP_MIN_CHANNEL: Dictionary = {
	"sea_ferry_1": 0.80,
	"sea_bulk_1": 0.85,
	"sea_container_2": 1.25,
	"sea_h2_5": 1.15
}
const SEA_DEFAULT_CLEAR: float = 0.80


static func ship_half_beam(spec_id: String) -> float:
	return float(SHIP_HALF_BEAM.get(spec_id, 0.30))


# 배 반폭 + 0.5칸 해안 이격 거리(칸)
static func ship_clearance(spec_id: String) -> float:
	return ship_half_beam(spec_id) + SHIP_COAST_MARGIN


static func ship_channel_need(spec_id: String) -> float:
	return maxf(ship_clearance(spec_id), float(SHIP_MIN_CHANNEL.get(spec_id, SEA_DEFAULT_CLEAR)))


# 물 칸마다 가장 가까운 육지(비-물 칸) 테두리까지의 유클리드 거리(칸).
# 칸 (lx, ly)는 [lx-0.5, lx+0.5] × [ly-0.5, ly+0.5]를 덮는다.
static func land_clearance_grid(state: Dictionary) -> PackedFloat32Array:
	var w: int = int(state["width"])
	var h: int = int(state["height"])
	var tiles: Array = state["tiles"]
	var dist := PackedFloat32Array()
	dist.resize(w * h)
	dist.fill(4.0)
	var nearest := PackedInt32Array()
	nearest.resize(w * h)
	nearest.fill(-1)
	var q: Array[int] = []
	for i: int in range(w * h):
		if tiles[i]["terrain"] != "water":
			dist[i] = 0.0
			nearest[i] = i
			q.append(i)
	var head: int = 0
	var nbrs: Array[Vector2i] = [
		Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1),
		Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)
	]
	while head < q.size():
		var ci: int = q[head]
		head += 1
		var src: int = nearest[ci]
		var sx: int = src % w
		var sy: int = src / w
		var cx: int = ci % w
		var cy: int = ci / w
		for d: Vector2i in nbrs:
			var nx: int = cx + d.x
			var ny: int = cy + d.y
			if nx < 0 or ny < 0 or nx >= w or ny >= h:
				continue
			var ni: int = ny * w + nx
			if dist[ni] == 0.0:
				continue
			var dx: float = maxf(0.0, absf(float(nx - sx)) - 0.5)
			var dy: float = maxf(0.0, absf(float(ny - sy)) - 0.5)
			var nd: float = sqrt(dx * dx + dy * dy)
			if nd < dist[ni] - 0.0001 and nd < 3.6:
				dist[ni] = nd
				nearest[ni] = src
				q.append(ni)
	return dist


# 임의의 실수 칸 좌표 p에서 가장 가까운 육지(비-물 칸) 테두리까지의 거리(칸)
static func point_land_clearance(state: Dictionary, p: Vector2, search_r: int = 3) -> float:
	var w: int = int(state["width"])
	var h: int = int(state["height"])
	var tiles: Array = state["tiles"]
	var gx: int = roundi(p.x)
	var gy: int = roundi(p.y)
	var best: float = float(search_r) + 1.0
	for dy: int in range(-search_r, search_r + 1):
		var ty: int = gy + dy
		if ty < 0 or ty >= h:
			continue
		for dx: int in range(-search_r, search_r + 1):
			var tx: int = gx + dx
			if tx < 0 or tx >= w:
				continue
			if tiles[ty * w + tx]["terrain"] != "water":
				var ex: float = maxf(0.0, absf(p.x - float(tx)) - 0.5)
				var ey: float = maxf(0.0, absf(p.y - float(ty)) - 0.5)
				best = minf(best, sqrt(ex * ex + ey * ey))
	return best


# 바닷길 내부 구간의 최소 해안 이격 거리(항구 앞뒤 끝 칸 제외)
static func sea_path_clearance(state: Dictionary, path: Array, end_skip: int = 2) -> float:
	if path.size() <= end_skip * 2:
		return 0.0
	var worst: float = INF
	for i: int in range(end_skip, path.size() - end_skip):
		var p: Vector2 = path[i]
		worst = minf(worst, point_land_clearance(state, p, 3))
	return 0.0 if worst == INF else worst


# 이 배가 이 바닷길의 가장 좁은 곳을 지나갈 수 있는가("좁은 곳은 작은 배만")
static func ship_fits_sea_path(state: Dictionary, path: Array, spec_id: String) -> bool:
	if path.size() < 2:
		return false
	var need: float = ship_channel_need(spec_id)
	var skip: int = mini(2, maxi(0, (path.size() - 1) / 3))
	return sea_path_clearance(state, path, skip) >= need - 0.02


# 특정 선박 크기를 반영한 바닷길 찾기(큰 배는 좁은 해협을 피하거나 거부한다)
static func find_sea_path_for_ship(
	state: Dictionary,
	from_pos: Vector2i,
	to_pos: Vector2i,
	company_id: String,
	spec_id: String
) -> Array[Vector2]:
	return find_operational_path(state, "sea", from_pos, to_pos, company_id, ship_channel_need(spec_id))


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
		return {"valid": false, "code": "ERR_NO_POINTS", "args": [], "tiles": [], "bridges": [], "tunnels": [], "cost": 0, "max_grade": 0}
	for pt in points:
		var gp: Vector2i = pt
		if not _in_bounds(gp, w, h):
			return {"valid": false, "code": "ERR_OFF_MAP", "args": [], "tiles": [], "bridges": [], "tunnels": [], "cost": 0, "max_grade": 0}
	if Continents.is_land_mode(mode) and Continents.points_cross_continents(state, points):
		return {"valid": false, "code": Continents.ERR_CROSS_CONTINENT, "args": [], "tiles": [], "bridges": [], "tunnels": [], "cost": 0, "max_grade": 0}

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
	var bore: bool = strategy == "direct"
	var relief: bool = WorldGen.is_relief(state)
	var rel_bridges: Dictionary = {}
	var rel_tunnels: Dictionary = {}
	var rel_prof := PackedInt32Array()
	if relief:
		var rel: Dictionary = relief_structures(state, combined_tiles, bore)
		if not bool(rel["valid"]):
			return {"valid": false, "code": "ERR_PATH_BLOCKED", "args": [], "tiles": [], "bridges": [], "tunnels": [], "cost": 0, "max_grade": 0}
		rel_prof = rel["prof"]
		for bp: Vector2i in rel["bridges"]:
			rel_bridges[bp] = true
		for tp: Vector2i in rel["tunnels"]:
			rel_tunnels[tp] = true

	for i in range(combined_tiles.size()):
		var p: Vector2i = combined_tiles[i]
		var prev_p: Vector2i = combined_tiles[maxi(0, i - 1)]
		var t_cur: Dictionary = state["tiles"][p.y * w + p.x]
		var t_prev: Dictionary = state["tiles"][prev_p.y * w + prev_p.x]
		var sc: int = _tile_build_cost(state, t_prev, t_cur, mode, company_id, bore)
		if sc < 0:
			return {"valid": false, "code": "ERR_PATH_BLOCKED", "args": [], "tiles": [], "bridges": [], "tunnels": [], "cost": 0, "max_grade": 0}
		if not seen_paid.has(p):
			seen_paid[p] = true
			if relief and sc > 0:
				# 높낮이 지도: 1단계 초과 절벽·협곡 구간은 터널/다리 요금을 정확히 반영한다
				var base_sc: int = _tile_build_cost(state, t_cur, t_cur, mode, company_id, false)
				if rel_bridges.has(p):
					sc = base_sc + (0 if t_cur["terrain"] == "water" else int(GameData.COSTS["bridge_extra"]))
				elif rel_tunnels.has(p):
					var is_mtn: bool = t_cur["terrain"] == "mountain"
					var is_cliff_tun: bool = int(t_cur["elevation"]) >= rel_prof[i] + 2
					sc = base_sc + (0 if is_mtn else (int(GameData.COSTS["tunnel_extra"]) if is_cliff_tun else int(GameData.COSTS["tunnel_hill"])))
				elif i > 0:
					var g_step: int = absi(rel_prof[i] - rel_prof[i - 1])
					sc = base_sc + g_step * int(GameData.COSTS["slope_extra"])
			total_cost += sc
			if relief:
				if t_cur["terrain"] == "water" or rel_bridges.has(p):
					bridges.append(p)
				elif t_cur["terrain"] == "mountain" or (sc > 0 and rel_tunnels.has(p)):
					tunnels.append(p)
			else:
				if t_cur["terrain"] == "water":
					bridges.append(p)
				elif t_cur["terrain"] == "mountain" or (sc > 0 and bore and bored(t_cur)):
					tunnels.append(p)
		if i > 0:
			if relief:
				max_grade = maxi(max_grade, absi(rel_prof[i] - rel_prof[i - 1]))
			else:
				max_grade = maxi(max_grade, abs(int(t_cur["elevation"]) - int(t_prev["elevation"])))

	if bridges.size() > Balance.MAX_BRIDGE_SPAN:
		return {"valid": false, "code": "ERR_BRIDGE_LONG", "args": [Balance.MAX_BRIDGE_SPAN], "tiles": combined_tiles, "bridges": bridges, "tunnels": tunnels, "cost": total_cost, "max_grade": max_grade}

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
	var land_mode: bool = Continents.is_land_mode(mode)
	if land_mode and Continents.crosses_continents(state, from_pos, to_pos):
		return {"valid": false, "code": Continents.ERR_CROSS_CONTINENT, "args": [], "tiles": [], "bridges": [], "tunnels": [], "cost": 0, "max_grade": 0}
	var use_cont_rect: bool = land_mode and Continents.is_expanded(state)
	var cont_rect: Rect2i = Continents.rect_of(state, from_pos) if use_cont_rect else Rect2i()
	if use_cont_rect and cont_rect.size.x <= 0:
		use_cont_rect = false
	if from_pos == to_pos:
		var t: Dictionary = state["tiles"][from_pos.y * w + from_pos.x]
		if _tile_build_cost(state, t, t, mode, company_id) < 0:
			return {"valid": false, "code": "ERR_SITE_BLOCKED", "args": [], "tiles": [], "bridges": [], "tunnels": [], "cost": 0, "max_grade": 0}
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
		return {"valid": false, "code": "ERR_MANUAL_BLOCKED", "args": [], "tiles": [], "bridges": [], "tunnels": [], "cost": 0, "max_grade": 0}

	# 목적지에서 멀수록 넓게 뒤지지 않도록 남은 거리에 무게를 둔다. 150칸 지도에서도 한 번에 수 밀리초로 끝난다
	var h_weight: float = 5200.0 if strategy == "direct" else float(GameData.COSTS[mode])
	var came := PackedInt32Array()
	came.resize(w * h)
	came.fill(-1)
	var g := PackedFloat64Array()
	g.resize(w * h)
	g.fill(INF)
	var done := PackedByteArray()
	done.resize(w * h)
	var heap := OpenHeap.new()
	var start: int = from_pos.y * w + from_pos.x
	var goal: int = to_pos.y * w + to_pos.x
	g[start] = 0.0
	heap.push(0.0, start)
	var mouth: Dictionary = {}
	var by_rail: bool = mode.begins_with("rail") or mode == "hyperloop"
	var across: String = "road_owner" if by_rail else "rail_owner"
	if by_rail:
		_mark_mouths(state["tiles"], from_pos, w, h, mouth)
		_mark_mouths(state["tiles"], to_pos, w, h, mouth)
	var flank: Dictionary = _flanks(state, w, h)
	var tiles: Array = state["tiles"]
	var relief: bool = WorldGen.is_relief(state)
	var looked: int = 0
	while not heap.is_empty():
		var ci: int = heap.pop()
		if done[ci] == 1:
			continue
		done[ci] = 1
		looked += 1
		if looked == LONG_SEARCH and _walled(state, mode, to_pos, start, company_id, strategy == "direct"):
			break
		if ci == goal:
			return {"valid": true, "tiles": _unwind(came, ci, w)}
		var cur := Vector2i(ci % w, ci / w)
		var cur_tile: Dictionary = tiles[ci]
		for d: Vector2i in DIRS:
			var nxt: Vector2i = cur + d
			if not _in_bounds(nxt, w, h) or (use_cont_rect and not cont_rect.has_point(nxt)):
				continue
			var ni: int = nxt.y * w + nxt.x
			if done[ni] == 1:
				continue
			var n_tile: Dictionary = tiles[ni]
			if not step_ok(cur_tile, n_tile, d):
				continue
			var step_money: int = _tile_build_cost(state, cur_tile, n_tile, mode, company_id, strategy == "direct")
			if step_money < 0:
				continue
			var step_weight: float = maxf(800.0, float(step_money))
			var turn_pen: float = 0.0
			if came[ci] >= 0 and ci - came[ci] != d.y * w + d.x:
				turn_pen = 2600.0 if strategy == "direct" else (1100.0 if strategy == "flat" else 1500.0)
				if mode.ends_with("_fast"):
					turn_pen *= 3.5 # 빠른 길은 굽이를 싫어한다
			var e_diff: int = int(n_tile["elevation"]) - int(cur_tile["elevation"])
			var abs_diff: int = absi(e_diff)
			if strategy == "direct":
				# 다리와 터널을 써서라도 곧게
				step_weight = 3800.0 + float(step_money) * 0.22
			elif strategy == "flat":
				# 다리, 터널, 가파른 곳을 피해 싸고 평평하게
				if n_tile["terrain"] == "water" or (relief and e_diff < -RELIEF_MAX_STEP):
					step_weight += 42000.0
				elif n_tile["terrain"] == "mountain" or (relief and e_diff > RELIEF_MAX_STEP):
					step_weight += 56000.0
				var flat_slope_w: float = (RELIEF_SLOPE_FLAT if by_rail else RELIEF_SLOPE_FLAT * 0.5) if relief else 14000.0
				step_weight += float(abs_diff) * flat_slope_w
			elif relief:
				# 높낮이 지도 balanced: 1단계 비탈은 완만히 피하고, 2단계 이상 절벽/협곡은 터널·다리 비용과 우회를 저울질한다
				if abs_diff == 1 and n_tile["terrain"] != "water" and n_tile["terrain"] != "mountain":
					step_weight += RELIEF_SLOPE_RAIL if by_rail else RELIEF_SLOPE_ROAD
				elif e_diff > RELIEF_MAX_STEP and n_tile["terrain"] != "mountain":
					step_weight += RELIEF_TUNNEL_PEN
				elif e_diff < -RELIEF_MAX_STEP and n_tile["terrain"] != "water":
					step_weight += RELIEF_BRIDGE_PEN
			if not mouth.is_empty():
				# 승강장을 나서자마자 꺾으면 긴 열차가 억지로 휘어 보인다. 웬만하면 한두 칸은 곧게 나간다
				for at: int in [ci, ni]:
					if mouth.has(at) and (mouth[at][0] == "h") != (d.y == 0):
						turn_pen += float(mouth[at][1])
			if step_money > 0 and flank.has(ni) and ni != goal:
				turn_pen += FLANK
			if step_money > 0 and cur_tile[across] != "" and cur_tile["station_id"] == "":
				# 철길과 찻길은 가로질러 건널 수만 있다. 같은 칸을 나란히 달리거나 건널목에서 꺾지 않게 한다
				if n_tile[across] != "":
					turn_pen += STREET_RUN
				if came[ci] >= 0 and ci - came[ci] != d.y * w + d.x:
					turn_pen += STREET_RUN
			var tent: float = g[ci] + step_weight + turn_pen
			if tent < g[ni]:
				came[ni] = ci
				g[ni] = tent
				heap.push(tent + float(absi(to_pos.x - nxt.x) + absi(to_pos.y - nxt.y)) * h_weight, ni)

	return {"valid": false, "code": "ERR_NO_CORRIDOR", "args": [], "tiles": [], "bridges": [], "tunnels": [], "cost": 0, "max_grade": 0}


# 도착지가 막힌 곳에 갇혀 있나. 찾는 데 오래 걸릴 때 도착지 쪽에서 조금만 넓혀 본다. 갇혀 있으면 온 지도를 뒤지지 않고 그만둔다
static func _walled(state: Dictionary, mode: String, at: Vector2i, start: int, company_id: String, bore: bool) -> bool:
	var w: int = state["width"]
	var h: int = state["height"]
	var tiles: Array = state["tiles"]
	var seen: Dictionary = {at.y * w + at.x: true}
	var queue: Array[Vector2i] = [at]
	var k: int = 0
	while k < queue.size():
		var cur: Vector2i = queue[k]
		k += 1
		var here: Dictionary = tiles[cur.y * w + cur.x]
		for d: Vector2i in DIRS:
			var p: Vector2i = cur - d
			if not _in_bounds(p, w, h) or seen.has(p.y * w + p.x):
				continue
			var there: Dictionary = tiles[p.y * w + p.x]
			if not step_ok(there, here, d) or _tile_build_cost(state, there, here, mode, company_id, bore) < 0:
				continue
			if p.y * w + p.x == start or queue.size() > WALL_LOOK:
				return false
			seen[p.y * w + p.x] = true
			queue.append(p)
	return true


# 기차역의 옆구리에 붙은 칸. 승강장을 늘리면 선로와 역 건물이 나오는 자리라 새 길은 웬만하면 비켜 간다
static func _flanks(state: Dictionary, w: int, h: int) -> Dictionary:
	var out: Dictionary = {}
	for st: Dictionary in state["stations"]:
		if st["kind"] != "rail" or String(st.get("axis", "")) == "":
			continue
		var side: Vector2i = Vector2i(0, 1) if st["axis"] == "h" else Vector2i(1, 0)
		for c: Vector2i in st["cells"]:
			for s: int in [-1, 1]:
				var p: Vector2i = c + side * s
				if _in_bounds(p, w, h):
					out[p.y * w + p.x] = true
	return out


# 역의 양쪽 문 앞 두 칸: 칸 번호 → [역의 방향, 옆으로 꺾는 벌점]
static func _mark_mouths(tiles: Array, at: Vector2i, w: int, h: int, out: Dictionary) -> void:
	var axis: String = (tiles[at.y * w + at.x] as Dictionary).get("st_axis", "")
	if axis == "":
		return
	for way: int in [-1, 1]:
		var step: Vector2i = Vector2i(way, 0) if axis == "h" else Vector2i(0, way)
		var p: Vector2i = at
		while _in_bounds(p, w, h) and (tiles[p.y * w + p.x] as Dictionary).get("st_axis", "") == axis:
			p += step
		for k: int in range(2):
			if _in_bounds(p, w, h):
				out[p.y * w + p.x] = [axis, THROAT_TURN if k == 0 else THROAT_TURN * 0.45]
			p += step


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
	if Continents.is_land_mode(mode) and Continents.points_cross_continents(state, pts):
		return -1
	if WorldGen.is_relief(state) and not bool(relief_structures(state, pts, false)["valid"]):
		return -1
	var total: int = 0
	for i in range(pts.size()):
		var p: Vector2i = pts[i]
		var prev_p: Vector2i = pts[maxi(0, i - 1)]
		var sc: int = _tile_build_cost(state, state["tiles"][prev_p.y * w + prev_p.x], state["tiles"][p.y * w + p.x], mode, company_id)
		if sc < 0 or (i > 0 and not step_ok(state["tiles"][prev_p.y * w + prev_p.x], state["tiles"][p.y * w + p.x], p - prev_p)):
			return -1
		total += sc
	return total


static func find_operational_path(
	state: Dictionary,
	mode: String,
	from_pos: Vector2i,
	to_pos: Vector2i,
	company_id: String,
	min_clearance: float = 0.0
) -> Array[Vector2]:
	if mode == "air":
		var dist: float = Vector2(from_pos).distance_to(Vector2(to_pos))
		var steps: int = maxi(5, int(ceil(dist)))
		var pts: Array[Vector2] = []
		for i in range(steps + 1):
			var u: float = float(i) / float(steps)
			pts.append(Vector2(from_pos).lerp(Vector2(to_pos), u))
		return pts

	if mode == "sea" and (min_clearance > 0.0 or int(state["width"]) > 30):
		var clear_grid: PackedFloat32Array = land_clearance_grid(state)
		var strict: bool = min_clearance > 0.0
		var req: float = min_clearance if strict else SEA_DEFAULT_CLEAR
		# 2칸 폭 해협에서는 인접 물 칸과 합쳐 중심 이격이 1.0칸까지 나오므로, 격자 탐색은 (req - 0.5)로 거르고
		# 경로 보정(_refine_sea_path)에서 수로 한가운데로 밀어 실제 이격 >= req를 맞춘다.
		var grid_min: float = maxf(0.49, req - 0.50) if req <= 1.0 else (req - 0.10)
		var found: Array[Vector2] = _find_sea_astar(state, from_pos, to_pos, company_id, clear_grid, grid_min, req, strict)
		if found.is_empty() and not strict:
			# 일반 노선 생성 시 넓은 수로가 전혀 없으면 소형 선박용 좁은 수로로 폴백
			found = _find_sea_astar(state, from_pos, to_pos, company_id, clear_grid, 0.45, SEA_DEFAULT_CLEAR, false)
		if not found.is_empty():
			return _refine_sea_path(state, found, req)
		return []

	var w: int = state["width"]
	var h: int = state["height"]
	var land_mode: bool = Continents.is_land_mode(mode)
	if land_mode and Continents.crosses_continents(state, from_pos, to_pos):
		return []
	var use_cont_rect: bool = land_mode and Continents.is_expanded(state)
	var cont_rect: Rect2i = Continents.rect_of(state, from_pos) if use_cont_rect else Rect2i()
	if use_cont_rect and cont_rect.size.x <= 0:
		use_cont_rect = false
	var came := PackedInt32Array()
	came.resize(w * h)
	came.fill(-1)
	var g := PackedFloat64Array()
	g.resize(w * h)
	g.fill(INF)
	var done := PackedByteArray()
	done.resize(w * h)
	var heap := OpenHeap.new()
	var start: int = from_pos.y * w + from_pos.x
	var goal: int = to_pos.y * w + to_pos.x
	g[start] = 0.0
	heap.push(0.0, start)
	var tiles: Array = state["tiles"]
	while not heap.is_empty():
		var ci: int = heap.pop()
		if done[ci] == 1:
			continue
		done[ci] = 1
		if ci == goal:
			var res: Array[Vector2] = []
			for p: Vector2i in _unwind(came, ci, w):
				res.append(Vector2(p))
			return res
		var cur := Vector2i(ci % w, ci / w)
		for d: Vector2i in DIRS:
			var nxt: Vector2i = cur + d
			if not _in_bounds(nxt, w, h) or (use_cont_rect and not cont_rect.has_point(nxt)):
				continue
			var ni: int = nxt.y * w + nxt.x
			var tile: Dictionary = tiles[ni]
			if done[ni] == 1 or not step_ok(tiles[ci], tile, d) or (ni != goal and not _can_traverse(state, tile, mode, company_id)):
				continue
			var step_cost: float = 5.0 if tile["damaged"] else (0.85 if mode == "rail" and int(tile["rail_level"]) >= 2 else 1.0)
			if (mode == "rail" and tile.get("fast_rail", false)) or (mode == "road" and tile.get("fast_road", false)):
				step_cost *= 0.62
			var tent: float = g[ci] + step_cost
			if tent < g[ni]:
				came[ni] = ci
				g[ni] = tent
				heap.push(tent + (0.62 if mode in ["rail", "road"] else 0.85) * float(absi(to_pos.x - nxt.x) + absi(to_pos.y - nxt.y)), ni)
	return []


# 해안 이격 거리와 수로 폭을 지키는 바닷길 A* 탐색
static func _find_sea_astar(
	state: Dictionary,
	from_pos: Vector2i,
	to_pos: Vector2i,
	company_id: String,
	clear_grid: PackedFloat32Array,
	grid_min: float,
	req_clear: float,
	strict: bool
) -> Array[Vector2]:
	var w: int = int(state["width"])
	var h: int = int(state["height"])
	var tiles: Array = state["tiles"]
	var came := PackedInt32Array()
	came.resize(w * h)
	came.fill(-1)
	var g := PackedFloat64Array()
	g.resize(w * h)
	g.fill(INF)
	var done := PackedByteArray()
	done.resize(w * h)
	var heap := OpenHeap.new()
	var start: int = from_pos.y * w + from_pos.x
	var goal: int = to_pos.y * w + to_pos.x
	g[start] = 0.0
	heap.push(0.0, start)
	while not heap.is_empty():
		var ci: int = heap.pop()
		if done[ci] == 1:
			continue
		done[ci] = 1
		if ci == goal:
			var res: Array[Vector2] = []
			for p: Vector2i in _unwind(came, ci, w):
				res.append(Vector2(p))
			return res
		var cur := Vector2i(ci % w, ci / w)
		for d: Vector2i in DIRS:
			var nxt: Vector2i = cur + d
			if not _in_bounds(nxt, w, h):
				continue
			var ni: int = nxt.y * w + nxt.x
			if done[ni] == 1:
				continue
			var tile: Dictionary = tiles[ni]
			if ni != goal and not _can_traverse(state, tile, "sea", company_id):
				continue
			var near_end: bool = absi(nxt.x - from_pos.x) + absi(nxt.y - from_pos.y) <= 2 or absi(nxt.x - to_pos.x) + absi(nxt.y - to_pos.y) <= 2
			var c_dist: float = clear_grid[ni]
			if ni != goal and not near_end:
				# 1칸 폭 수로(양옆이 모두 육지)인지 확인: 배 반폭 + 0.5칸을 확보할 수 없다
				var blocked_x: bool = (nxt.x - 1 < 0 or tiles[nxt.y * w + (nxt.x - 1)]["terrain"] != "water") and (nxt.x + 1 >= w or tiles[nxt.y * w + (nxt.x + 1)]["terrain"] != "water")
				var blocked_y: bool = (nxt.y - 1 < 0 or tiles[(nxt.y - 1) * w + nxt.x]["terrain"] != "water") and (nxt.y + 1 >= h or tiles[(nxt.y + 1) * w + nxt.x]["terrain"] != "water")
				if blocked_x or blocked_y:
					continue
				if c_dist < grid_min:
					continue
				if strict and req_clear > 1.0:
					# 큰 배는 3칸 이상 넓은 수로만: 8이웃 중 하나라도 육지이면 통과 불가
					if c_dist < req_clear - 0.05:
						continue
			var step_cost: float = 1.0
			if ni != goal and not near_end:
				if c_dist < req_clear + 0.8:
					step_cost += (req_clear + 0.8 - c_dist) * 4.5
				if came[ci] >= 0 and ci - came[ci] != d.y * w + d.x:
					step_cost += 0.35   # 불필요한 지그재그 억제 -> 큰 반경으로 매끄럽게 항해
			var tent: float = g[ci] + step_cost
			if tent < g[ni]:
				came[ni] = ci
				g[ni] = tent
				heap.push(tent + 0.95 * float(absi(to_pos.x - nxt.x) + absi(to_pos.y - nxt.y)), ni)
	return []


# 해안 가까이 붙은 중간 바닷길 점을 육지 반대쪽 열린 물로 살짝 밀어, 배 반폭 + 0.5칸 여유를 보장한다
static func _refine_sea_path(state: Dictionary, pts: Array[Vector2], req_clear: float) -> Array[Vector2]:
	var n: int = pts.size()
	if n < 5:
		return pts
	var w: int = int(state["width"])
	var h: int = int(state["height"])
	var tiles: Array = state["tiles"]
	var out: Array[Vector2] = pts.duplicate()
	var margin: float = req_clear + 0.06
	for _pass: int in range(3):
		for i: int in range(2, n - 2):
			var p: Vector2 = out[i]
			var push := Vector2.ZERO
			var gx: int = roundi(p.x)
			var gy: int = roundi(p.y)
			for dy: int in range(-2, 3):
				var ty: int = gy + dy
				if ty < 0 or ty >= h:
					continue
				for dx: int in range(-2, 3):
					var tx: int = gx + dx
					if tx < 0 or tx >= w:
						continue
					if tiles[ty * w + tx]["terrain"] != "water":
						var clamped := Vector2(clampf(p.x, float(tx) - 0.5, float(tx) + 0.5), clampf(p.y, float(ty) - 0.5, float(ty) + 0.5))
						var diff: Vector2 = p - clamped
						var d: float = diff.length()
						if d < margin:
							var dir: Vector2 = diff / d if d > 0.001 else (p - Vector2(tx, ty)).normalized()
							if dir == Vector2.ZERO:
								dir = Vector2.RIGHT
							push += dir * (margin - d)
			if push.length_squared() > 0.0001:
				var cand: Vector2 = p + push.limit_length(0.45)
				cand.x = clampf(cand.x, 1.0, float(w - 2))
				cand.y = clampf(cand.y, 1.0, float(h - 2))
				if tiles[roundi(cand.y) * w + roundi(cand.x)]["terrain"] == "water":
					out[i] = cand
	return out


static func _unwind(came: PackedInt32Array, at: int, w: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	while at >= 0:
		out.append(Vector2i(at % w, at / w))
		at = came[at]
	out.reverse()
	return out


# 길게 놓인 역(축이 정해진 역)에는 양 끝으로만 드나든다. 옆구리로는 들어가지 못한다.
static func step_ok(from: Dictionary, to: Dictionary, d: Vector2i) -> bool:
	var axis: String = "h" if d.x != 0 else "v"
	var a: String = from.get("st_axis", "")
	var b: String = to.get("st_axis", "")
	return (a == "" or a == axis) and (b == "" or b == axis)


# 곧게 뚫을 때는 산만이 아니라 언덕도 터널로 지난다
static func bored(tile: Dictionary) -> bool:
	return tile["terrain"] != "water" and int(tile["elevation"]) >= 2


# 높낮이 지도(relief)에서는 진짜 언덕(RELIEF_HILL_MIN 이상)만 관통 대상으로 본다
static func bored_in(state: Dictionary, tile: Dictionary) -> bool:
	if WorldGen.is_relief(state):
		return tile["terrain"] != "water" and int(tile["elevation"]) >= WorldGen.RELIEF_HILL_MIN
	return bored(tile)


# 높낮이 지도(relief) 경로의 1단계/칸 한계 높이 곡선(prof)과 터널·다리 칸 목록을 계산한다.
# 양 끝점과 역 칸을 고정점으로 삼아 1단계씩만 오르내리도록 투영하고, 지면보다 2단계 이상 낮으면 터널, 높으면 다리로 잡는다.
static func relief_structures(state: Dictionary, pts: Array, bore: bool = false) -> Dictionary:
	var n: int = pts.size()
	var w: int = int(state["width"])
	var tiles: Array = state["tiles"]
	var prof := PackedInt32Array()
	var bridges: Array[Vector2i] = []
	var tunnels: Array[Vector2i] = []
	if n == 0:
		return {"valid": true, "prof": prof, "bridges": bridges, "tunnels": tunnels}
	prof.resize(n)
	var elev := PackedInt32Array()
	elev.resize(n)
	var anchors: Array[int] = []
	for i: int in range(n):
		var p: Vector2i = pts[i]
		var t: Dictionary = tiles[p.y * w + p.x]
		var e: int = int(t["elevation"])
		elev[i] = e
		if i == 0 or i == n - 1 or String(t["station_id"]) != "":
			anchors.append(i)
	# 고정점(양 끝·역) 사이 거리가 고도차보다 작으면 1단계/칸 규칙으로 연결 불가
	for k: int in range(anchors.size() - 1):
		var a: int = anchors[k]
		var b: int = anchors[k + 1]
		var ea: int = maxi(1, elev[a])
		var eb: int = maxi(1, elev[b])
		if absi(eb - ea) > (b - a) * RELIEF_MAX_STEP:
			return {"valid": false, "prof": prof, "bridges": bridges, "tunnels": tunnels}

	var lo := PackedInt32Array()
	var hi := PackedInt32Array()
	lo.resize(n)
	hi.resize(n)
	lo.fill(1)
	hi.fill(WorldGen.RELIEF_MAX_ELEV)
	for a: int in anchors:
		var ea: int = maxi(1, elev[a])
		lo[a] = ea
		hi[a] = ea
	for i: int in range(1, n):
		hi[i] = mini(hi[i], hi[i - 1] + RELIEF_MAX_STEP)
		lo[i] = maxi(lo[i], lo[i - 1] - RELIEF_MAX_STEP)
	for i: int in range(n - 2, -1, -1):
		hi[i] = mini(hi[i], hi[i + 1] + RELIEF_MAX_STEP)
		lo[i] = maxi(lo[i], lo[i + 1] - RELIEF_MAX_STEP)

	var cur: int = clampi(maxi(1, elev[0]), lo[0], hi[0])
	prof[0] = cur
	for i: int in range(1, n):
		var p: Vector2i = pts[i]
		var t: Dictionary = tiles[p.y * w + p.x]
		var e: int = elev[i]
		var natural_ok: bool = t["terrain"] != "water" and t["terrain"] != "mountain" and not (bore and bored_in(state, t) and String(t["station_id"]) == "")
		if natural_ok and absi(e - cur) <= RELIEF_MAX_STEP and e >= lo[i] and e <= hi[i]:
			cur = e
		else:
			# 절벽·협곡·물·산 구간에서는 현재 고도를 유지하되 다음 고정점 범위(lo..hi)로 1단계씩 맞춘다
			cur = clampi(cur, lo[i], hi[i])
		prof[i] = cur
		if String(t["station_id"]) != "":
			continue
		if t["terrain"] == "water" or e <= cur - 2:
			bridges.append(p)
		elif t["terrain"] == "mountain" or e >= cur + 2 or (bore and bored_in(state, t)):
			tunnels.append(p)
	return {"valid": true, "prof": prof, "bridges": bridges, "tunnels": tunnels}


# mode에 _fast가 붙으면 고속도로·고속선로 값으로 센다
static func _tile_build_cost(state: Dictionary, prev: Dictionary, tile: Dictionary, kind: String, company_id: String, bore: bool = false) -> int:
	var fast: bool = kind.ends_with("_fast")
	var mode: String = kind.trim_suffix("_fast")
	if tile["town_id"] != "" or tile["industry_id"] != "":
		return -1
	if Continents.is_land_mode(mode) and Continents.in_deep_strait(state, Vector2i(int(tile["x"]), int(tile["y"]))):
		return -1
	if tile.has("plan"):
		return 0
	var relief: bool = WorldGen.is_relief(state)
	var raw_diff: int = int(tile["elevation"]) - int(prev["elevation"])
	var elev_diff: int = absi(raw_diff)
	if tile["station_id"] != "":
		if relief and prev != tile and elev_diff > RELIEF_MAX_STEP:
			return -1
		for st in state["stations"]:
			if st["id"] == tile["station_id"]:
				if st["owner_id"] != company_id:
					return -1
				var ok: bool = (mode == "rail" and st["kind"] == "rail") or (mode == "road" and st["kind"] == "road") or (mode == "hyperloop" and st["kind"] == "hyperloop")
				return 0 if ok else -1
		return -1
	if relief and prev != tile and String(prev["station_id"]) != "" and elev_diff > RELIEF_MAX_STEP:
		return -1

	if mode == "rail":
		if tile["rail_owner"] != "" and tile["rail_owner"] != company_id:
			return -1
		if tile["rail_owner"] == company_id and int(tile["rail_level"]) >= 1:
			return int(GameData.COSTS["rail_fast"]) - int(GameData.COSTS["rail"]) if fast and not tile.get("fast_rail", false) else 0
	elif mode == "hyperloop":
		if tile["rail_owner"] != "" and tile["rail_owner"] != company_id:
			return -1
		if tile["rail_owner"] == company_id and int(tile["rail_level"]) >= 3:
			return 0
	else:
		if tile["road_owner"] == TownSystem.PUBLIC:
			return 0
		if tile["road_owner"] == company_id:
			return int(GameData.COSTS["road_fast"]) - int(GameData.COSTS["road"]) if fast and not tile.get("fast_road", false) else 0
		if tile["road_owner"] != "":
			return -1

	var cost: int = GameData.COSTS[kind]
	if tile["terrain"] == "water":
		cost += int(GameData.COSTS["bridge_extra"])
	elif tile["terrain"] == "mountain":
		cost += int(GameData.COSTS["tunnel_extra"])
	elif bore and bored_in(state, tile):
		return cost + int(GameData.COSTS["tunnel_hill"])
	elif relief and elev_diff > RELIEF_MAX_STEP:
		# 높낮이 지도에서 1단계 초과 급경사는 터널(오르막 절벽) 또는 다리(내리막 협곡) 비용을 매긴다
		cost += int(GameData.COSTS["tunnel_extra"]) if raw_diff > 0 else int(GameData.COSTS["bridge_extra"])
	elif elev_diff > 0:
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
