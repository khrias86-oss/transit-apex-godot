class_name Trials
extends RefCounted

# 도전 과제. 번호 하나가 지도, 시대, 목표, 비틀기를 모두 정한다. 같은 번호는 누구에게나 같은 문제라서 친구와 겨룰 수 있고, 번호는 끝이 없다.
# 오늘의 도전은 날짜로 번호를 정한다. 생김새는 캠페인 한 편과 같아서 진행과 메달을 MissionSystem이 그대로 맡는다.

const DAILY_BASE: int = 1000000
const LAND_NAMES: Dictionary = {
	"balanced": {"ko": "들판", "en": "Plains"}, "archipelago": {"ko": "섬", "en": "Islands"}, "highland": {"ko": "고원", "en": "Highlands"}, "desert": {"ko": "사막", "en": "Desert"},
	"arctic": {"ko": "눈밭", "en": "Snowfields"}, "delta": {"ko": "강어귀", "en": "Delta"}, "moon": {"ko": "달", "en": "Moon"}, "mars": {"ko": "화성", "en": "Mars"}
}
# 비틀기: 판마다 다르게 생각하게 만드는 조건. from은 처음 나오는 번호, not은 나오지 않는 땅
const TWISTS: Dictionary = {
	"plain": {"from": 1, "name": {"ko": "새 회사", "en": "New Company"}, "text": {"ko": "아무 조건이 없다. 실력만 본다.", "en": "No conditions. Pure skill."}, "rules": {}},
	"wheels": {"from": 2, "not": ["archipelago"], "era": 4, "name": {"ko": "바퀴의 왕", "en": "King of Wheels"}, "text": {"ko": "철도를 쓸 수 없다. 버스와 트럭이 주인공이다.", "en": "No railways. Buses and trucks lead."}, "rules": {"ban": ["rail"]}},
	"slump": {"from": 3, "name": {"ko": "찬바람", "en": "Cold Wind"}, "text": {"ko": "불황 속에서 시작하고 2년 동안 운영비가 비싸다.", "en": "You start in a slump, with high running costs for two years."}, "rules": {"phase": "recession", "run_mult": 1.2}},
	"cargo": {"from": 4, "name": {"ko": "짐꾼", "en": "Hauler"}, "text": {"ko": "화물 운임이 3할 비싸고 여객 운임은 2할 싸다.", "en": "Freight pays 30% more, passengers 20% less."}, "rules": {"mods": {"fare_freight": 1.3, "fare_pax": 0.8}}},
	"steel": {"from": 5, "not": ["archipelago"], "name": {"ko": "철길만", "en": "Rails Only"}, "text": {"ko": "쓸 수 있는 것은 철도뿐이다.", "en": "Only railways are allowed."}, "rules": {"ban": ["road", "sea", "air", "hyperloop"]}},
	"debt": {"from": 6, "name": {"ko": "빚더미", "en": "Buried in Debt"}, "text": {"ko": "물려받은 빚이 많다. 이자부터 이겨야 한다.", "en": "You inherit heavy debt. Beat the interest first."}, "rules": {"debt": 1.0}},
	"crowd": {"from": 7, "name": {"ko": "사람의 물결", "en": "Tide of People"}, "text": {"ko": "여객 운임이 3할 비싸고 화물 운임은 2할 싸다.", "en": "Passengers pay 30% more, freight 20% less."}, "rules": {"mods": {"fare_pax": 1.3, "fare_freight": 0.8}}},
	"skyward": {"from": 9, "only": ["archipelago"], "name": {"ko": "물과 바람", "en": "Water and Wind"}, "text": {"ko": "철도와 도로 없이 배와 비행기로만 섬을 잇는다.", "en": "No rails, no roads. Ships and planes only."}, "rules": {"ban": ["rail", "road", "hyperloop"]}},
	"tortoise": {"from": 11, "name": {"ko": "느린 세상", "en": "Slow World"}, "text": {"ko": "모든 차량이 1할 5푼 느리다.", "en": "Every vehicle is 15% slower."}, "rules": {"mods": {"speed": 0.85}}},
	"wolves": {"from": 13, "name": {"ko": "늑대들", "en": "Wolves"}, "text": {"ko": "사나운 경쟁사 셋이 같은 땅을 노린다.", "en": "Three fierce rivals want the same land."}, "rules": {}, "rivals": 3}
}
const ERA_CASH: Array = [1200000, 2600000, 5000000, 8000000, 14000000]

static var _made: Dictionary = {}


static func id_of(n: int) -> String:
	return "c%d" % n


static func number(id: String) -> int:
	return int(id.substr(1)) if id.begins_with("c") and id.substr(1).is_valid_int() else 0


static func is_daily(n: int) -> bool:
	return n >= DAILY_BASE


# 오늘의 번호: 2026년 1월 1일부터 센 날수
static func today(unix: int = -1) -> int:
	var now: int = unix if unix >= 0 else int(Time.get_unix_time_from_datetime_dict(Time.get_datetime_dict_from_system()))
	return DAILY_BASE + maxi(0, (now - 1767225600) / 86400)


static func make(n: int) -> Dictionary:
	if n <= 0:
		return {}
	if not _made.has(n):
		if _made.size() > 40:
			_made.clear()
		_made[n] = _build(n)
	return _made[n]


# 시대마다 다른 목표치 [1950, 1975, 2000, 2020, 2035]
const GOALS: Dictionary = {
	"net_month": [80000, 220000, 600000, 950000, 1400000],
	"worth": [2400000, 7000000, 18000000, 30000000, 50000000],
	"towns": [4, 5, 6, 7, 6],
	"fleet": [20, 28, 40, 50, 50],
	"trains": [8, 11, 15, 18, 18],
	"freight": [3500, 7000, 12000, 16000, 14000],
	"delivered": [16000, 26000, 45000, 60000, 45000],
	"rail": [7000, 12000, 26000, 30000, 24000],
	"road": [8000, 13000, 22000, 28000, 22000],
	"sea": [2200, 3500, 5000, 6000, 6000],
	"air": [900, 3500, 7000, 9000, 9000],
	"double": [30, 40, 50, 60, 60],
	"tunnels": [6, 8, 10, 12, 12],
	"trade_done": [2, 3, 3, 4, 4]
}


static func _build(n: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([n, "transport"])
	for _i: int in range(3):
		rng.randi()
	var deep: int = 12 + (n - DAILY_BASE) % 20 if is_daily(n) else n     # 어느 만큼 어려운 문제까지 나오나
	var twists: Array = TWISTS.keys().filter(func(t: String) -> bool: return int(TWISTS[t]["from"]) <= deep)
	var twist: String = twists[rng.randi() % twists.size()] if n > 1 else "plain"
	var tw: Dictionary = TWISTS[twist]
	var era: int = 1 + rng.randi() % clampi(1 + deep / 3, 1, 5)
	era = mini(era, int(tw.get("era", 5)))
	var lands: Array = ["balanced", "delta", "highland", "archipelago", "desert", "arctic"].slice(0, clampi(2 + deep / 2, 2, 6))
	if era == 5 and deep > 14 and twist in ["plain", "slump", "steel", "tortoise"]:
		lands = ["moon", "mars", "balanced"]
	lands = lands.filter(func(l: String) -> bool: return not (tw.get("not", []) as Array).has(l) and (not tw.has("only") or (tw["only"] as Array).has(l)))
	if lands.is_empty():
		lands = tw.get("only", ["balanced"])
	var land: String = lands[rng.randi() % lands.size()]
	var ban: Array = (tw["rules"] as Dictionary).get("ban", [])
	var hard: float = 1.0 + minf(0.5, float(deep) * 0.02)
	var goals: Array = _goals(rng, era, land, ban, hard, twist)
	var size: float = float(ERA_CASH[era - 1])
	var rules: Dictionary = (tw["rules"] as Dictionary).duplicate(true)
	if rules.has("debt"):
		rules["debt"] = int(size * 0.8)
	var gold: int = 20 + era * 2 + (4 if rules.has("ban") else 0) + (6 if twist in ["slump", "debt", "tortoise"] else 0) + (4 if land in ["archipelago", "desert", "mars"] else 0)
	for g: Array in goals:
		gold += 10 if g[0] in ["trade_done", "worth"] else (5 if g[0] == "tunnels" or g[0] == "double" else 0)
	return {
		"id": id_of(n), "chapter": clampi(1 + deep / 6, 1, 5), "era": era, "map": land, "seed": 5000 + rng.randi() % 90000, "cash": int(size * rng.randf_range(0.9, 1.25)) / 10000 * 10000,
		"rivals": int(tw.get("rivals", rng.randi() % 3)), "gold": gold, "silver": roundi(float(gold) * 1.6), "xp": 90 if is_daily(n) else 60 + mini(60, n * 2),
		"title": {"ko": "%s · %s" % [LAND_NAMES[land]["ko"], tw["name"]["ko"]], "en": "%s · %s" % [LAND_NAMES[land]["en"], tw["name"]["en"]]},
		"brief": tw["text"], "goals": goals, "rules": rules, "twist": twist, "talk": [], "mid": [], "done": []
	}


# 겹치지 않는 목표 셋: 돈 하나, 운송 하나, 그 땅다운 것 하나
static func _goals(rng: RandomNumberGenerator, era: int, land: String, ban: Array, hard: float, twist: String) -> Array:
	var out: Array = []
	var space: bool = Lands.LIST[land]["world"] == "space"
	var money: String = "worth" if rng.randf() < 0.4 else "net_month"
	# 철도만 쓰는 판은 돈이 천천히 모인다
	out.append([money, _round(float(GOALS[money][era - 1]) * hard * (0.55 if twist == "steel" else 1.0))])
	var haul: Array = []
	for m: String in ["rail", "road", "sea", "air"]:
		if ban.has(m) or (space and m != "rail") or (m == "sea" and not land in ["archipelago", "delta"]) or (m == "rail" and land == "archipelago"):
			continue
		haul.append(m)
	if twist == "cargo":
		out.append(["freight", _round(float(GOALS["freight"][era - 1]) * hard)])
	elif not haul.is_empty():
		var m: String = haul[rng.randi() % haul.size()]
		out.append(["mode", _round(float(GOALS[m][era - 1]) * hard), m])
	var extra: Array = ["towns", "fleet"]
	if not ban.has("rail") and land != "archipelago":
		extra.append_array(["trains", "double"])
		if land == "highland":
			extra.append_array(["tunnels", "tunnels"])
	if not space and ban.is_empty() and land in ["archipelago", "delta", "balanced"]:
		extra.append("trade_done")
	var e: String = extra[rng.randi() % extra.size()]
	if twist == "skyward":
		e = "towns"
	var amount: float = float(GOALS[e][era - 1])
	if e == "fleet" and (twist == "skyward" or space or twist == "steel"):
		amount *= 0.5
	elif not e in ["towns", "trade_done"]:
		amount *= hard
	out.append([e, int(amount)])
	return out


static func _round(v: float) -> int:
	var step: int = 100
	while v / float(step) > 100.0:
		step *= 10
	return roundi(v / float(step) * 2.0) * step / 2


# 금지된 이동 수단인가(플레이어에게만 걸린다)
static func banned(eng: TycoonEngine, cid: String, mode: String) -> bool:
	if cid != "player":
		return false
	var n: int = number(String((eng.state["config"] as Dictionary).get("mission", "")))
	return n > 0 and ((make(n)["rules"] as Dictionary).get("ban", []) as Array).has(mode)
