class_name Career
extends RefCounted

# 판을 새로 시작해도 남는 개인 기록: 경력 단계, 메달, 업적, 수집첩, 놀이 시간.
# 엔진은 이 파일을 모른다. 화면 쪽이 엔진의 결과를 보고 여기에 적는다(온라인에서도 규칙이 섞이지 않게).

static var path: String = "user://career.save"
static var d: Dictionary = {}

const FRESH: Dictionary = {"xp": 0, "medals": {}, "badges": {}, "cards": {}, "seconds": 0.0, "games": 0, "best_worth": 0, "perks": [], "trials": {}, "sides": {}, "seen": {}, "arcade": {}}
const MEDAL_XP: Dictionary = {"bronze": 1.0, "silver": 1.3, "gold": 1.7}
const RANKS: Array = [
	{"ko": "견습 역무원", "en": "Trainee"}, {"ko": "역무원", "en": "Station Hand"}, {"ko": "차장", "en": "Conductor"}, {"ko": "기관사", "en": "Driver"},
	{"ko": "역장", "en": "Stationmaster"}, {"ko": "관제사", "en": "Dispatcher"}, {"ko": "선로 감독", "en": "Track Superintendent"}, {"ko": "운송 과장", "en": "Traffic Manager"},
	{"ko": "지역 본부장", "en": "Regional Director"}, {"ko": "부사장", "en": "Vice President"}, {"ko": "사장", "en": "President"}, {"ko": "회장", "en": "Chairman"},
	{"ko": "운송왕", "en": "Transport King"}, {"ko": "세기의 경영자", "en": "Magnate of the Century"}, {"ko": "하늘 너머의 개척자", "en": "Pioneer Beyond the Sky"}
]


static func load_file() -> void:
	d = FRESH.duplicate(true)
	if FileAccess.file_exists(path):
		var f: FileAccess = FileAccess.open(path, FileAccess.READ)
		var v: Variant = f.get_var() if f != null else null
		if v is Dictionary:
			d.merge(v, true)


static func save_file() -> void:
	var f: FileAccess = FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if f == null:
		return
	f.store_var(d)
	f.close()
	DirAccess.rename_absolute(path + ".tmp", path)


# 단계 n에 필요한 누적 경험: 뒤로 갈수록 천천히 오른다
static func xp_for(level: int) -> int:
	return int(90.0 * pow(float(level - 1), 1.55))


static func level() -> int:
	var n: int = 1
	while n < 60 and int(d.get("xp", 0)) >= xp_for(n + 1):
		n += 1
	return n


static func rank() -> String:
	return Cast.t(RANKS[mini((level() - 1) / 3, RANKS.size() - 1)])


static func add_xp(n: int) -> int:
	var before: int = level()
	d["xp"] = int(d["xp"]) + n
	return level() - before


# 메달을 적어 두는 곳: 본편, 외전, 도전 과제가 따로다
static func book_of(id: String) -> String:
	if Trials.number(id) > 0:
		return "trials"
	return "medals" if SideStories.find(id).is_empty() else "sides"


static func medal_of(id: String) -> String:
	return (d.get_or_add(book_of(id), {}) as Dictionary).get(id, "")


static func finish_mission(id: String, medal: String) -> Dictionary:
	var m: Dictionary = Campaign.find(id)
	var order: Array = ["", "bronze", "silver", "gold"]
	var book: String = book_of(id)
	var old: String = d[book].get(id, "")
	var gain: int = int(float(m["xp"]) * (float(MEDAL_XP[medal]) - (float(MEDAL_XP[old]) if old != "" else 0.0)))
	if order.find(medal) > order.find(old):
		d[book][id] = medal
	var up: int = add_xp(maxi(0, gain))
	save_file()
	return {"xp": maxi(0, gain), "level_up": up}


# 미니게임 기록. 새 단계(tiers)를 넘을 때만 경험을 준다. 같은 점수를 되풀이해도 더 주지 않는다.
static func finish_arcade(id: String, score: int, tiers: Array) -> Dictionary:
	var best: int = int((d["arcade"] as Dictionary).get(id, 0))
	var gain: int = 0
	for i: int in range(tiers.size()):
		if score >= int(tiers[i]) and best < int(tiers[i]):
			gain += 20 + i * 20
	d["arcade"][id] = maxi(best, score)
	var up: int = add_xp(gain)
	save_file()
	return {"best": maxi(best, score), "new": score > best, "xp": gain, "level_up": up}


# 앞 편을 끝내면 다음 편이 열린다. 막마다 한 편은 건너뛸 수 있어 막히지 않는다
static func unlocked(id: String) -> bool:
	var side: Dictionary = SideStories.find(id)
	if not side.is_empty():
		# 외전 묶음은 같은 막의 본편 두 편을 마치면 열리고, 그 안에서는 차례로 이어진다
		if int(side["part"]) > 1:
			return medal_of(SideStories.MISSIONS[SideStories.MISSIONS.find(side) - 1]["id"]) != ""
		return Campaign.MISSIONS.filter(func(m: Dictionary) -> bool: return m["chapter"] == side["chapter"] and medal_of(m["id"]) != "").size() >= 2
	var missing: int = 0
	for m: Dictionary in Campaign.MISSIONS:
		if m["id"] == id:
			return missing <= 1
		missing += 0 if (d["medals"] as Dictionary).has(m["id"]) else 1
	return false


# 달마다, 그리고 큰일이 있을 때 부른다. 새로 얻은 업적과 카드를 돌려준다.
static func observe(eng: TycoonEngine) -> Dictionary:
	var fresh: Array = []
	for b: Dictionary in Badges.all():
		if not (d["badges"] as Dictionary).has(b["id"]) and Badges.met(eng, b, d):
			d["badges"][b["id"]] = {"year": int(eng.state["year"])}
			add_xp(int(b["xp"]))
			fresh.append(b)
	var cards: Array = []
	for c: Dictionary in Album.found_in(eng):
		if not (d["cards"] as Dictionary).has(c["id"]):
			d["cards"][c["id"]] = {"year": int(eng.state["year"])}
			add_xp(8)
			cards.append(c)
	d["best_worth"] = maxi(int(d["best_worth"]), eng.get_valuation(eng.get_player()))
	if not fresh.is_empty() or not cards.is_empty():
		save_file()
	return {"badges": fresh, "cards": cards}
