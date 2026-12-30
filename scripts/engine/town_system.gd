class_name TownSystem
extends RefCounted

# 여러 칸으로 이루어진 도시. 가운데에서 도로가 뻗고 길가에 건물이 들어선다.
# 칸(tile)에 적는 값: lot(road·house·shop·office·public·park), lot_town(도시 id).
# 도시 도로의 주인은 "public"이라서 어느 회사의 버스와 트럭이든 다닐 수 있다.

const PUBLIC: String = "public"
const BLOCK_W: int = 3   # 이 간격마다 남북 도로
const BLOCK_H: int = 4   # 이 간격마다 동서 도로


# 인구에 맞는 건물 칸 수
static func lots_for(population: int) -> int:
	return maxi(6, int(pow(float(population), 0.62) / 10.0))


static func radius_of(town: Dictionary) -> float:
	return float(town.get("radius", 0.0))


# 목표 칸 수까지 길과 건물을 늘린다. 이미 있는 것은 옮기지 않는다. 늘어난 칸이 있으면 true.
static func grow(eng: TycoonEngine, town: Dictionary) -> bool:
	var want: int = lots_for(int(town["population"]))
	var lots: Array = town["lots"]
	var roads: Array = town["roads"]
	if lots.size() >= want:
		return false
	var w: int = eng.state["width"]
	var center := Vector2i(town["x"], town["y"])
	if roads.is_empty():
		if not _lay_road(eng, town, center):
			return false
	var heap := OpenHeap.new()
	var seen: Dictionary = {}
	for r: int in roads:
		_push_around(eng, town, Vector2i(r % w, r / w), heap, seen)
	var before: int = lots.size()
	var guard: int = 0
	while lots.size() < want and not heap.is_empty() and guard < 4000:
		guard += 1
		var id: int = heap.pop()
		var p := Vector2i(id % w, id / w)
		if _on_street(town, p):
			if _lay_road(eng, town, p):
				_push_around(eng, town, p, heap, seen)
		elif _free(eng, p):
			_place_lot(eng, town, p, lots.size(), want)
	var far: float = 0.0
	for l: int in lots:
		far = maxf(far, Vector2(l % w, l / w).distance_to(Vector2(center)))
	town["radius"] = far
	return lots.size() > before


static func _on_street(town: Dictionary, p: Vector2i) -> bool:
	var d := p - Vector2i(town["x"], town["y"])
	return posmod(d.x, BLOCK_W) == 0 or posmod(d.y, BLOCK_H) == 0


static func _push_around(eng: TycoonEngine, town: Dictionary, p: Vector2i, heap: OpenHeap, seen: Dictionary) -> void:
	var w: int = eng.state["width"]
	for d: Vector2i in SmartPathfinder.DIRS:
		var q: Vector2i = p + d
		var id: int = q.y * w + q.x
		if q.x < 2 or q.y < 2 or q.x >= w - 2 or q.y >= int(eng.state["height"]) - 2 or seen.has(id):
			continue
		seen[id] = true
		var off := q - Vector2i(town["x"], town["y"])
		var wobble: float = float(hash([town["id"], q.x, q.y]) % 1000) / 1000.0
		# 길은 건물보다 먼저 난다. 큰길(가운데를 지나는 축)은 더 멀리 뻗는다
		var score: float = Vector2(off).length() * 1.0 + wobble * 2.4
		if _on_street(town, q):
			score -= 2.2 if off.x == 0 or off.y == 0 else 1.0
		heap.push(maxf(0.0, score + 4.0), id)


static func _free(eng: TycoonEngine, p: Vector2i) -> bool:
	var t: Dictionary = eng.tile_at(p)
	return t["terrain"] != "water" and t["terrain"] != "mountain" and int(t["elevation"]) <= 2 and t["town_id"] == "" and t["industry_id"] == "" \
		and t["station_id"] == "" and t["rail_owner"] == "" and t["road_owner"] == "" and not _beside_station(eng, p)


# 기차역의 옆구리에 붙은 칸은 비워 둔다. 승강장을 늘리면 선로와 역 건물이 그 칸까지 나온다
static func _beside_station(eng: TycoonEngine, p: Vector2i) -> bool:
	for d: Vector2i in SmartPathfinder.DIRS:
		var q: Vector2i = p + d
		if BuildSystem._on_map(eng, q) and String(eng.tile_at(q).get("st_axis", "")) == ("v" if d.x != 0 else "h"):
			return true
	return false


# 이미 건널목인 칸 바로 옆에 또 건널목을 내면 길이 선로를 따라 달리게 된다
static func _along_rail(eng: TycoonEngine, p: Vector2i) -> bool:
	if eng.tile_at(p)["rail_owner"] == "":
		return false
	for d: Vector2i in SmartPathfinder.DIRS:
		var q: Vector2i = p + d
		if BuildSystem._on_map(eng, q) and eng.tile_at(q)["rail_owner"] != "" and eng.tile_at(q)["road_owner"] != "":
			return true
	return false


static func _lay_road(eng: TycoonEngine, town: Dictionary, p: Vector2i) -> bool:
	var t: Dictionary = eng.tile_at(p)
	if t["terrain"] == "water" or t["terrain"] == "mountain" or int(t["elevation"]) > 2 or t["town_id"] != "" or t["industry_id"] != "" or t["station_id"] != "" or t["road_owner"] == PUBLIC or _beside_station(eng, p) or _along_rail(eng, p):
		return false
	# 회사가 놓은 도로가 도시에 닿으면 도시 도로가 된다. 선로는 건널목으로 지난다
	t.merge({"road_owner": PUBLIC, "lot": "road", "lot_town": town["id"], "terrain": "grass"}, true)
	town["roads"].append(p.y * int(eng.state["width"]) + p.x)
	return true


static func _place_lot(eng: TycoonEngine, town: Dictionary, p: Vector2i, order: int, want: int) -> void:
	var t: Dictionary = eng.tile_at(p)
	var near: float = float(order) / float(maxi(want, 24))
	var roll: float = float(hash([town["id"], p.y, p.x]) % 997) / 997.0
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
	t.merge({"town_id": town["id"], "lot": kind, "lot_town": town["id"], "terrain": "grass"}, true)
	town["lots"].append(p.y * int(eng.state["width"]) + p.x)


# 이 칸 건물이 도시 인구에서 차지하는 몫. 가운데일수록 붐빈다.
static func _weight(town: Dictionary, order: int) -> float:
	var n: float = float(maxi(1, (town["lots"] as Array).size()))
	return 1.0 + 2.2 * (1.0 - float(order) / n)


# 역(여러 칸일 수 있다)의 반경 안에 도시가 얼마나 들어오는지 0~1
static func cover(town: Dictionary, cells: Array, radius: float, w: int) -> float:
	var lots: Array = town.get("lots", [])
	var reach: float = radius + 0.6
	var at := Vector2(town["x"], town["y"])
	if lots.is_empty():
		for c: Vector2i in cells:
			if Vector2(c).distance_to(at) <= reach:
				return 1.0
		return 0.0
	var near_enough: bool = false
	for c: Vector2i in cells:
		near_enough = near_enough or Vector2(c).distance_to(at) <= reach + radius_of(town)
	if not near_enough:
		return 0.0
	var got: float = 0.0
	var all: float = 0.0
	for i: int in range(lots.size()):
		var k: float = _weight(town, i)
		all += k
		var p := Vector2(lots[i] % w, lots[i] / w)
		for c: Vector2i in cells:
			if p.distance_squared_to(Vector2(c)) <= reach * reach:
				got += k
				break
	return got / all


# 타일이 속한 도시. 없으면 빈 Dictionary.
static func at_tile(eng: TycoonEngine, p: Vector2i) -> Dictionary:
	var t: Dictionary = eng.tile_at(p)
	var tid: String = t["town_id"] if t["town_id"] != "" else String(t.get("lot_town", ""))
	if tid != "":
		for town: Dictionary in eng.state["towns"]:
			if town["id"] == tid:
				return town
	return {}


# 가까운 도시 도로 칸. 없으면 (-1, -1).
static func nearest_street(eng: TycoonEngine, p: Vector2i, within: int = 2) -> Vector2i:
	var best := Vector2i(-1, -1)
	var best_d: float = INF
	for dy: int in range(-within, within + 1):
		for dx: int in range(-within, within + 1):
			var q := p + Vector2i(dx, dy)
			if q.x < 0 or q.y < 0 or q.x >= int(eng.state["width"]) or q.y >= int(eng.state["height"]):
				continue
			var d: float = Vector2(dx, dy).length()
			if d < best_d and eng.tile_at(q)["road_owner"] == PUBLIC:
				best_d = d
				best = q
	return best
