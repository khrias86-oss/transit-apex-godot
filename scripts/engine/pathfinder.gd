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
	company_id: String
) -> Dictionary:
	var w: int = state["width"]
	var h: int = state["height"]
	if not _in_bounds(from_pos, w, h) or not _in_bounds(to_pos, w, h):
		return {"valid": false, "reason": "Out of map bounds", "tiles": [], "bridges": [], "tunnels": [], "cost": 0}

	if from_pos == to_pos:
		var t: Dictionary = state["tiles"][from_pos.y * w + from_pos.x]
		var c: int = _tile_build_cost(state, t, t, mode, company_id)
		if c < 0:
			return {"valid": false, "reason": "Cannot build on this tile", "tiles": [], "bridges": [], "tunnels": [], "cost": 0}
		return {
			"valid": true,
			"tiles": [from_pos],
			"bridges": [from_pos] if t["terrain"] == "water" else [],
			"tunnels": [from_pos] if t["terrain"] == "mountain" else [],
			"cost": c
		}

	var open: Array[Vector2i] = [from_pos]
	var open_set: Dictionary = {from_pos: true}
	var came_from: Dictionary = {}
	var g_score: Dictionary = {from_pos: 0.0}
	var f_score: Dictionary = {from_pos: float(abs(to_pos.x - from_pos.x) + abs(to_pos.y - from_pos.y)) * 4000.0}

	var iters: int = 0
	while open.size() > 0 and iters < 2400:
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

			var bridges: Array[Vector2i] = []
			var tunnels: Array[Vector2i] = []
			var total_cost: int = 0
			for i in range(path.size()):
				var p: Vector2i = path[i]
				var prev_p: Vector2i = path[max(0, i - 1)]
				var t_cur: Dictionary = state["tiles"][p.y * w + p.x]
				var t_prev: Dictionary = state["tiles"][prev_p.y * w + prev_p.x]
				var sc: int = _tile_build_cost(state, t_prev, t_cur, mode, company_id)
				if sc < 0:
					return {"valid": false, "reason": "Blocked tile in path", "tiles": [], "bridges": [], "tunnels": [], "cost": 0}
				total_cost += sc
				if t_cur["terrain"] == "water":
					bridges.append(p)
				elif t_cur["terrain"] == "mountain":
					tunnels.append(p)

			if bridges.size() > 6:
				return {"valid": false, "reason": "Bridge span too long (max 6 tiles) — consider Sea Ports.", "tiles": path, "bridges": bridges, "tunnels": tunnels, "cost": total_cost}

			return {"valid": true, "tiles": path, "bridges": bridges, "tunnels": tunnels, "cost": total_cost}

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

			var turn_pen: float = 0.0
			if came_from.has(cur):
				var prev: Vector2i = came_from[cur]
				if (cur - prev) != d:
					turn_pen = 1400.0

			var tent_g: float = cur_g + maxf(800.0, float(step_money)) + turn_pen
			if tent_g < g_score.get(nxt, INF):
				came_from[nxt] = cur
				g_score[nxt] = tent_g
				f_score[nxt] = tent_g + float(abs(to_pos.x - nxt.x) + abs(to_pos.y - nxt.y)) * 4500.0
				if not open_set.has(nxt):
					open.append(nxt)
					open_set[nxt] = true

	return {"valid": false, "reason": "No valid corridor found", "tiles": [], "bridges": [], "tunnels": [], "cost": 0}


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
