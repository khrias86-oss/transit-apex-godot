extends RefCounted

# 외부 무역. 지도 밖 여덟 도시가 화물을 주문한다. 계약을 맺고 우리 항구나 공항까지 실어 나르면 배와 비행기가 가져간다.
# 약속한 날까지 채우면 보상과 신용을 얻고, 신용이 쌓이면 더 크고 좋은 주문이 온다.

const ID: String = "trade"
# 항구·공항에서 이만큼(칸) 안에 있는 역은 부두로 옮겨 싣는다
const WHARF: float = 6.0
# 시대가 흐르면 배와 열차가 커지니 주문도 커진다
const BULK: Array = [1.0, 1.0, 1.5, 2.2, 3.0, 4.0]
# 약속을 지켰을 때의 사례. 화물값의 몇 배인지
const THANKS: float = 2.0
const RULES: Dictionary = {"TRADE_SIGN": {"offer": ["int", true, [0, 99999999]]}, "TRADE_DROP": {"offer": ["int", true, [0, 99999999]]}}
# want: 즐겨 찾는 화물. tone: 값 배율. era: 이 시대부터 거래
const PARTNERS: Dictionary = {
	"busan": {"name": "Busan", "want": ["steel", "machinery", "goods", "containers", "evs"], "tone": 1.05, "era": 1},
	"hamburg": {"name": "Hamburg", "want": ["goods", "steel", "grain", "pharma", "batteries"], "tone": 1.10, "era": 1},
	"mumbai": {"name": "Mumbai", "want": ["coal", "cement", "steel", "fuel", "semiconductors"], "tone": 0.98, "era": 1},
	"santos": {"name": "Santos", "want": ["machinery", "fuel", "goods", "iron"], "tone": 1.0, "era": 1},
	"lagos": {"name": "Lagos", "want": ["cement", "food", "fuel", "goods"], "tone": 1.06, "era": 2},
	"osaka": {"name": "Osaka", "want": ["coal", "timber", "food", "silicon", "lithium"], "tone": 1.12, "era": 1},
	"seattle": {"name": "Seattle", "want": ["paper", "semiconductors", "goods", "batteries"], "tone": 1.08, "era": 2},
	"reykjavik": {"name": "Reykjavik", "want": ["timber", "food", "hydrogen", "evs"], "tone": 1.20, "era": 2}
}


static func fresh(_eng: TycoonEngine) -> Dictionary:
	return {"offers": [], "active": [], "trust": {}, "done": 0, "failed": 0, "earned": 0, "seq": 0}


static func worth(_eng: TycoonEngine) -> int:
	return 0


static func gates(eng: TycoonEngine) -> Array:
	return (eng.state["stations"] as Array).filter(func(s: Dictionary) -> bool: return s["owner_id"] == "player" and s["kind"] in ["port", "airport"])


static func _find(list: Array, id: int) -> Dictionary:
	for o: Dictionary in list:
		if int(o["id"]) == id:
			return o
	return {}


static func handle(eng: TycoonEngine, comp: Dictionary, cmd: Dictionary) -> Dictionary:
	var d: Dictionary = Ext.data(eng, ID)
	if not comp["is_human"]:
		return Msg.fail("ERR_INVALID_COMPANY")
	if cmd["type"] == "TRADE_DROP":
		var gone: Dictionary = _find(d["active"], cmd["offer"])
		if gone.is_empty():
			return Msg.fail("ERR_TRADE_GONE")
		_close(eng, d, gone, false)
		return Msg.ok("MSG_TRADE_DROPPED")
	var o: Dictionary = _find(d["offers"], cmd["offer"])
	if o.is_empty():
		return Msg.fail("ERR_TRADE_GONE")
	if gates(eng).is_empty():
		return Msg.fail("ERR_TRADE_GATE")
	if (d["active"] as Array).size() >= 4:
		return Msg.fail("ERR_TRADE_MANY", [4])
	d["offers"].erase(o)
	o["until"] = Ext.month_no(eng) + int(o["months"])
	o["got"] = 0
	d["active"].append(o)
	refresh_gates(eng)
	return Msg.ok("MSG_TRADE_SIGNED", ["@" + String(PARTNERS[o["who"]]["name"]), "@" + String(GameData.CARGOS[o["cargo"]]["name"]), int(o["qty"])])


# 계약한 화물을 항구와 공항이 받게 한다
static func refresh_gates(eng: TycoonEngine) -> void:
	for st: Dictionary in eng.state["stations"]:
		if st["owner_id"] == "player":
			BuildSystem.refresh_station_catchment(eng, st)


static func extra_accepts(eng: TycoonEngine, st: Dictionary) -> Array:
	if st["owner_id"] != "player" or not st["kind"] in ["port", "airport", "rail", "road"]:
		return []
	return wanted_at(eng, BuildSystem.cells_of(st))


# 이 자리에 역을 두면 받아 주는 계약 화물. 우리 항구·공항과 그 가까이(6칸 이내)의 역은 부두로 옮겨 싣는다.
# 노선을 놓기 전 견적도 이것으로 셈한다
static func wanted_at(eng: TycoonEngine, cells: Array) -> Array:
	var active: Array = (eng.state.get("ext", {}).get(ID, {}) as Dictionary).get("active", [])
	if active.is_empty():
		return []
	for g: Dictionary in gates(eng):
		for c: Vector2i in cells:
			if Vector2(g["x"], g["y"]).distance_to(Vector2(c)) <= WHARF:
				return active.map(func(o: Dictionary) -> String: return o["cargo"])
	return []


# 계약 화물을 내는 공장과 우리 항구·공항 가운데 가장 가까운 짝. 원료가 들어와 지금 돌아가는 공장을 먼저 고른다
static func nearest_source(eng: TycoonEngine, cargo: String) -> Array:
	var best: Array = []
	var near: float = INF
	for ind: Dictionary in eng.state["industries"]:
		if not (ind["produces"] as Array).has(cargo):
			continue
		for g: Dictionary in gates(eng):
			var d: float = Vector2(ind["x"], ind["y"]).distance_to(Vector2(g["x"], g["y"])) + (0.0 if SupplySystem.is_supplied(ind) else 60.0)
			if d < near:
				near = d
				best = [ind, g]
	return best


# 화물이 내려졌을 때 부른다. 계약 물량이면 채우고 추가로 받는 돈을 돌려준다.
static func on_delivery(eng: TycoonEngine, st: Dictionary, cargo: String, qty: int) -> int:
	var d: Dictionary = (eng.state.get("ext", {}) as Dictionary).get(ID, {})
	if d.is_empty() or (d["active"] as Array).is_empty() or not extra_accepts(eng, st).has(cargo):
		return 0
	var bonus: int = 0
	for o: Dictionary in (d["active"] as Array).duplicate():
		if o["cargo"] != cargo or qty <= 0:
			continue
		var take: int = mini(qty, int(o["qty"]) - int(o["got"]))
		o["got"] += take
		qty -= take
		bonus += int(float(take) * float(o["unit"]))
		if int(o["got"]) >= int(o["qty"]):
			_close(eng, d, o, true)
	d["earned"] += bonus
	return bonus


static func _close(eng: TycoonEngine, d: Dictionary, o: Dictionary, good: bool) -> void:
	d["active"].erase(o)
	var trust: int = int(d["trust"].get(o["who"], 0))
	if good:
		d["done"] += 1
		d["trust"][o["who"]] = mini(10, trust + 1)
		eng.get_player()["cash"] += int(o["reward"])
		eng.get_player()["side_income"] = int(eng.get_player().get("side_income", 0)) + int(o["reward"])
		d["earned"] += int(o["reward"])
		eng._push_news("NEWS_TRADE_DONE", ["@" + String(PARTNERS[o["who"]]["name"]), Msg.money(int(o["reward"]))], "market")
		eng.sfx_requested.emit("fanfare")
	else:
		d["failed"] += 1
		d["trust"][o["who"]] = maxi(0, trust - 2)
		eng._push_news("NEWS_TRADE_FAILED", ["@" + String(PARTNERS[o["who"]]["name"])], "alert")
	refresh_gates(eng)


static func month(eng: TycoonEngine) -> void:
	if Lands.world(eng) == "space":
		return
	var d: Dictionary = Ext.data(eng, ID)
	var now: int = Ext.month_no(eng)
	for o: Dictionary in (d["active"] as Array).duplicate():
		if now >= int(o["until"]):
			_close(eng, d, o, false)
	d["offers"] = (d["offers"] as Array).filter(func(o: Dictionary) -> bool: return now < int(o["gone"]))
	if (d["offers"] as Array).size() >= 4 or now % 2 == 1:
		return
	# 이 지도에서 실제로 만들 수 있는 화물만 주문한다
	var made: Dictionary = {}
	for ind: Dictionary in eng.state["industries"]:
		for c: String in ind["produces"]:
			made[c] = true
	var options: Array = []
	for who: String in PARTNERS:
		if int(PARTNERS[who]["era"]) > int(eng.state["era"]):
			continue
		for c: String in PARTNERS[who]["want"]:
			if made.has(c):
				options.append([who, c])
	if options.is_empty():
		return
	var pick: Array = options[absi(hash([eng.state["config"]["seed"], now, "offer"])) % options.size()]
	var trust: int = int(d["trust"].get(pick[0], 0))
	var size: float = 1.0 + float(trust) * 0.45 + 0.4 * Ext.noise(eng, "size")
	var qty: int = maxi(40, roundi(160.0 * size * float(BULK[clampi(int(eng.state["era"]), 1, 5)]) / 20.0) * 20)
	var unit: float = Fare.unit_price(pick[1]) * 0.45 * float(PARTNERS[pick[0]]["tone"]) * (1.0 + 0.03 * float(trust))
	d["seq"] += 1
	d["offers"].append({
		"id": int(d["seq"]), "who": pick[0], "cargo": pick[1], "qty": qty, "months": 14 + trust / 2,
		"unit": snappedf(unit, 0.1), "reward": roundi(float(qty) * unit * THANKS / 1000.0) * 1000, "gone": now + 6
	})
