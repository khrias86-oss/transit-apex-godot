class_name PlantTech
extends RefCounted

# 공장과 산지의 살림. 원료를 얼마나 받는지, 묻힌 양이 얼마나 남았는지, 기술이 얼마나 좋은지에 따라 하루 생산이 달라진다.
#  - 묻힌 자원(MINED)은 총량이 정해져 있다. 실어 나른 만큼 줄고, 다 캐면 닫힌다. 기술이 오르면 캘 수 있는 양이 늘어난다.
#  - 밭과 숲(CROP)은 한 해 거둘 양이 정해져 있고 해마다 다시 자란다.
#  - 판 돈의 일부를 저마다 기술에 쓴다. 그래서 잘 팔리는 곳이 더 빨리 좋아진다.
#  - 같은 종류끼리는 앞선 곳의 기술을 배운다. 한 회사가 절반 넘게 가진 곳끼리는 바로 나눈다.
#  - 지분을 가진 회사는 기술 투자를 보탤 수 있다.

const MINED: Array = ["coal_mine", "iron_mine", "quarry", "oil_rig", "silicon_quarry", "lithium_mine", "ice_mine", "regolith_mine"]
const CROP: Array = ["farm", "forest_camp"]
const YEARS: float = 24.0            # 처음 기술로 쉬지 않고 캤을 때 버티는 해
const CROP_ROOM: float = 1.5         # 한 해 거둘 양은 처음 생산의 몇 배까지인가
const TOP: int = 10
const GAIN: float = 0.07             # 기술 한 단계마다 생산
const FIND: float = 0.08             # 기술 한 단계마다 더 캘 수 있는 양(처음 총량의 몫)
const COST: float = 0.09             # 다음 단계 값 = 공장값 × 이 비율 × 1.32^지금 단계
const SAVE: float = 0.30             # 공장 이익 가운데 기술에 쓰는 몫
const LEARN: float = 0.05            # 뒤처진 곳이 앞선 곳에서 달마다 거저 배우는 몫(다음 단계 값의)
const FULL_DAYS: float = 6.0         # 이만큼의 날을 버틸 원료가 있으면 가득한 것으로 친다


static func prepare(ind: Dictionary) -> Dictionary:
	if not ind.has("tech"):
		ind["tech"] = 0
		ind["pot"] = 0.0
		ind["moved_all"] = 0.0
		ind["moved_month"] = 0.0
	var kind: String = ind["kind"]
	if ind.get("land", "") != kind:
		ind["land"] = kind
		var year: float = float(ind["base_rate"]) * Balance.INDUSTRY_OUTPUT * 360.0
		if MINED.has(kind):
			ind["total"] = roundf(year * YEARS / 100.0) * 100.0
			ind["left"] = ind["total"]
		elif CROP.has(kind):
			ind["total"] = roundf(year * CROP_ROOM / 10.0) * 10.0
			ind["left"] = ind["total"]
		else:
			ind.erase("total")
			ind.erase("left")
	return ind


static func tech(ind: Dictionary) -> int:
	return int(ind.get("tech", 0))


static func tech_mult(ind: Dictionary) -> float:
	return 1.0 + GAIN * float(tech(ind))


# 하루에 쓰는 원료 한 가지의 양. 많이 만들수록 많이 쓴다
static func need(ind: Dictionary) -> float:
	return Balance.INPUT_USE * float(ind["level"]) * (1.0 + 0.5 * GAIN * float(tech(ind)))


static func fed(ind: Dictionary, cargo: String) -> float:
	return clampf(float(ind["input_buffer"].get(cargo, 0.0)) / (need(ind) * FULL_DAYS), 0.0, 1.0)


# 원료가 얼마나 찼나(0~1). 받는 원료가 여러 가지면 두 가지가 가득할 때 1이 된다
static func supply(ind: Dictionary) -> float:
	var kinds: Array = ind["accepts"]
	if kinds.is_empty():
		return 1.0
	var sum: float = 0.0
	for c: String in kinds:
		sum += fed(ind, c)
	return clampf(sum / float(mini(2, kinds.size())), 0.0, 1.0)


# 원료 없이 0.3, 한 가지만 넉넉하면 1.9, 두 가지가 넉넉하면 2.6
static func supply_mult(ind: Dictionary) -> float:
	if (ind["accepts"] as Array).is_empty():
		return 1.0
	var s: float = supply(ind)
	var top: float = Balance.SUPPLY_FULL if (ind["accepts"] as Array).size() > 1 else Balance.SUPPLIED_BOOST
	return lerpf(Balance.STARVED_OUTPUT, top, pow(s, 0.52))


# 얼마 남지 않으면 캐기 어려워진다
static func land_mult(ind: Dictionary) -> float:
	if not ind.has("left"):
		return 1.0
	if float(ind["left"]) <= 0.0:
		return 0.0
	return clampf(0.35 + float(ind["left"]) / maxf(1.0, float(ind["total"])) / 0.12 * 0.65, 0.35, 1.0) if MINED.has(ind["kind"]) else 1.0


static func eat(ind: Dictionary) -> void:
	for c: String in ind["accepts"]:
		var have: float = float(ind["input_buffer"].get(c, 0.0))
		if have > 0.0:
			# 조금 남으면 아껴 쓴다. 그래서 공급이 줄면 생산도 서서히 준다
			ind["input_buffer"][c] = maxf(0.0, have - need(ind) * clampf(have / (need(ind) * 2.0), 0.15, 1.0))


# 실어 나간 양을 적는다
static func moved(eng: TycoonEngine, ind: Dictionary, n: float) -> void:
	if n <= 0.0:
		return
	prepare(ind)
	ind["moved_all"] = float(ind["moved_all"]) + n
	ind["moved_month"] = float(ind["moved_month"]) + n
	if not ind.has("left"):
		return
	var was: float = float(ind["left"]) / float(ind["total"])
	ind["left"] = maxf(0.0, float(ind["left"]) - n)
	if MINED.has(ind["kind"]):
		var now: float = float(ind["left"]) / float(ind["total"])
		for mark: float in [0.25, 0.10]:
			if was > mark and now <= mark and _touches(eng, ind):
				eng._push_news("NEWS_MINE_LOW", ["@" + String(ind["name"]), roundi(mark * 100.0)], "alert")


static func _touches(eng: TycoonEngine, ind: Dictionary) -> bool:
	return int(ind["owner_shares"].get("player", 0)) > 0 or (eng.state["stations"] as Array).any(func(s: Dictionary) -> bool: return s["owner_id"] == "player" and BuildSystem.reaches(s, Vector2(ind["x"], ind["y"])))


static func next_cost(ind: Dictionary) -> int:
	return int(float(GameData.INDUSTRIES[ind["kind"]]["val"]) * COST * pow(1.32, float(tech(ind)))) / 100 * 100


static func _raise(eng: TycoonEngine, ind: Dictionary, by: int = 1) -> void:
	ind["tech"] = mini(TOP, tech(ind) + by)
	ind["valuation"] = int(float(ind["valuation"]) * pow(1.04, float(by)))
	if ind.has("total"):
		var more: float = float(ind["total"]) / (1.0 + FIND * float(tech(ind) - by)) * FIND * float(by)
		ind["total"] = float(ind["total"]) + more
		ind["left"] = float(ind["left"]) + more
	if by == 1 and tech(ind) % 2 == 0 and _touches(eng, ind):
		eng._push_news("NEWS_PLANT_TECH", ["@" + String(ind["name"]), tech(ind)], "corporate")


static func _spend(eng: TycoonEngine, ind: Dictionary) -> void:
	while tech(ind) < TOP and float(ind["pot"]) >= float(next_cost(ind)):
		ind["pot"] = float(ind["pot"]) - float(next_cost(ind))
		_raise(eng, ind)


static func owner_of(ind: Dictionary) -> String:
	for id: String in ind["owner_shares"]:
		if int(ind["owner_shares"][id]) >= 50:
			return id
	return ""


static func month(eng: TycoonEngine) -> void:
	var best: Dictionary = {}
	var mine: Dictionary = {}
	for ind: Dictionary in eng.state["industries"]:
		prepare(ind)
		# 판 만큼 번 돈에서 떼어 기술에 쓴다
		ind["pot"] = float(ind["pot"]) + float(ind["moved_month"]) * Fare.unit_price(ind["produces"][0]) * Balance.INDUSTRY_MARGIN * SAVE
		ind["last_moved"] = ind["moved_month"]
		ind["moved_month"] = 0.0
		_spend(eng, ind)
		if CROP.has(ind["kind"]) and int(eng.state["month"]) == 1:
			ind["left"] = ind["total"]
		best[ind["kind"]] = maxi(int(best.get(ind["kind"], 0)), tech(ind))
		var who: String = owner_of(ind)
		if who != "":
			var k: String = who + "/" + String(ind["kind"])
			mine[k] = maxi(int(mine.get(k, 0)), tech(ind))
	var shut: Array = []
	for ind: Dictionary in eng.state["industries"]:
		var who: String = owner_of(ind)
		var top: int = int(mine.get(who + "/" + String(ind["kind"]), 0)) if who != "" else 0
		if tech(ind) < top:
			_raise(eng, ind, top - tech(ind))
		elif tech(ind) < int(best[ind["kind"]]):
			ind["pot"] = float(ind["pot"]) + float(next_cost(ind)) * LEARN * float(int(best[ind["kind"]]) - tech(ind))
			_spend(eng, ind)
		if MINED.has(ind["kind"]) and float(ind["left"]) <= 0.0 and not ind.get("spent", false):
			shut.append(ind)
	for ind: Dictionary in shut:
		ind["spent"] = true
		if _touches(eng, ind):
			eng._push_news("NEWS_MINE_EMPTY", ["@" + String(ind["name"])], "alert")
		# 땅속을 뒤지던 사람들이 다른 곳에서 새 줄기를 찾아낸다. 세상의 원료가 끊기지 않는다
		var fresh: Dictionary = WorldGen.try_place_industry(eng, ind["kind"])
		if not fresh.is_empty():
			prepare(fresh)
			fresh["tech"] = maxi(0, tech(ind) - 1)
			for st: Dictionary in eng.state["stations"]:
				BuildSystem.refresh_station_catchment(eng, st)
			eng._push_news("NEWS_MINE_FOUND", ["@" + String(ind["name"])], "market")
			eng.structures_changed.emit()


# 지분을 가진 회사가 다음 단계까지 모자란 돈을 낸다
static func cmd_invest(eng: TycoonEngine, comp: Dictionary, id: String) -> Dictionary:
	var ind: Dictionary = eng._find_industry(id)
	if ind.is_empty():
		return Msg.fail("ERR_PLANT_GONE")
	prepare(ind)
	if int(ind["owner_shares"].get(comp["id"], 0)) <= 0:
		return Msg.fail("ERR_TECH_STAKE")
	if tech(ind) >= TOP:
		return Msg.fail("ERR_TECH_TOP")
	var cost: int = short_of(ind)
	if int(comp["cash"]) < cost:
		return Msg.fail("ERR_NEED_CASH", [Msg.money(cost)])
	comp["cash"] -= cost
	comp["monthly_exp"] += cost
	ind["pot"] = float(ind["pot"]) + float(cost) + 1.0
	_spend(eng, ind)
	if comp["is_human"]:
		eng.sfx_requested.emit("fanfare")
	return Msg.ok("MSG_TECH_UP", ["@" + String(ind["name"]), tech(ind)], {"cost": cost})


static func short_of(ind: Dictionary) -> int:
	return maxi(100, next_cost(ind) - int(ind.get("pot", 0.0)))
