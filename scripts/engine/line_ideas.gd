class_name LineIdeas
extends RefCounted

# 처음 몇 노선을 고르도록 돕는다: 지금 가진 돈으로 지을 수 있고, 본전을 빨리 뽑는 곳 세 군데.
# 어디까지나 귀띔이다. 노선이 세 개가 되면 더 권하지 않는다.

const UNTIL: int = 3
const SHOW: int = 3

static var _key: int = 0
static var _last: Array = []


# [{mode(화면의 탈것 이름), from, to, a, b, net, cost, payback}, …]
static func top(eng: TycoonEngine) -> Array:
	var mine: int = eng.state["routes"].filter(func(r: Dictionary) -> bool: return r["owner_id"] == "player").size()
	if mine >= UNTIL:
		return []
	var cash: int = int(eng.get_player()["cash"])
	var key: int = hash([eng.get_instance_id(), eng.state["config"]["seed"], eng.infra_version, int(eng.state["month"]) / 4, eng.state["year"]])
	if key != _key:
		_key = key
		_last = _find(eng)
	# 같은 곳만 권하지 않게, 한 곳은 한 번씩만
	var out: Array = []
	var seen: Dictionary = {}
	for f: Dictionary in _last:
		if out.size() < SHOW and int(f["cost"]) <= cash and not seen.has(f["from"]) and not seen.has(f["to"]):
			seen[f["from"]] = true
			seen[f["to"]] = true
			out.append(f)
	return out


static func _find(eng: TycoonEngine) -> Array:
	var found: Array = []
	for mode: String in ["rail", "road"]:
		if Trials.banned(eng, "player", mode):
			continue
		for p: Dictionary in AiSystem.rank_pairs(eng, "player", mode).slice(0, 4):
			var q: Dictionary = LinePlanner.quote(eng, "player", {"mode": mode, "from": p["a"], "to": p["b"]})
			if not q["valid"] or int(q["net"]) <= 0 or q["target_a"]["name"] == "" or q["target_b"]["name"] == "":
				continue
			var freight: bool = GameData.get_vehicle_spec(q["spec_id"])["carries"] != "pax"
			var back: bool = _feeds(eng, p["b"], p["a"]) and not _feeds(eng, p["a"], p["b"])
			found.append({"mode": "truck" if mode == "road" and freight else mode, "from": p["b"] if back else p["a"], "to": p["a"] if back else p["b"], "a": q["target_b" if back else "target_a"]["name"], "b": q["target_a" if back else "target_b"]["name"], "net": q["net"], "cost": q["total_cost"], "payback": q["payback"]})
	found.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return float(x["payback"]) < float(y["payback"]))
	return found


# from의 공장이 내는 것을 to의 공장이 받는가. 산지에서 공장 쪽으로 읽히게 하는 데 쓴다
static func _feeds(eng: TycoonEngine, from: Vector2i, to: Vector2i) -> bool:
	var a: Dictionary = eng.state["industries"].reduce(func(o: Dictionary, i: Dictionary) -> Dictionary: return i if Vector2i(i["x"], i["y"]) == from else o, {})
	var b: Dictionary = eng.state["industries"].reduce(func(o: Dictionary, i: Dictionary) -> Dictionary: return i if Vector2i(i["x"], i["y"]) == to else o, {})
	if a.is_empty():
		return false
	return b.is_empty() or (a["produces"] as Array).any(func(c: String) -> bool: return (b["accepts"] as Array).has(c))
