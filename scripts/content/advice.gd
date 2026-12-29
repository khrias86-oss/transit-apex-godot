class_name Advice
extends RefCounted

# 회사 사람들의 한마디. 배울 때가 된 일을 그때 딱 한 번 알려 준다. 새 조언은 표에 한 줄과 아래 조건 하나를 더하면 된다.
# open: 말이 끝나면 열어 줄 화면(탭/사업 쪽). 개인 기록(career.seen)에 남아서 다음 판에서는 되풀이하지 않는다

const GAP: int = 4       # 조언과 조언 사이의 최소 달수
const LIST: Array = [
	{"id": "single", "who": "yoon", "text": {"ko": "외길에서 열차들이 서로 비키기를 기다립니다. '노선'에서 복선으로 바꾸거나, '건설'에서 교행선을 놓으면 흐름이 풀립니다.", "en": "Trains are waiting for each other on single track. Double the line in Lines, or lay a passing loop in Build."}},
	{"id": "platform", "who": "yoon", "text": {"ko": "승강장이 모자라 열차가 역 밖에 서 있습니다. 역을 눌러 승강장을 늘려 주세요.", "en": "Trains queue outside the station for a platform. Tap the station and add one."}},
	{"id": "lab", "who": "ines", "open": "lab", "text": {"ko": "돈이 좀 모였네요. 연구소를 돌려 볼까요? 새 기술은 비싸고 기다리면 싸져요. 언제 뛰어들지는 사장님이 정하세요.", "en": "We have some savings. Shall we start the lab? New technology is dear and gets cheaper with time. You choose when to jump."}},
	{"id": "staff", "who": "kang", "open": "staff", "text": {"ko": "혼자 다 보시기에는 회사가 커졌습니다. 본부장을 한 사람 들이시죠. 월급보다 더 벌어 올 사람으로요.", "en": "The company has outgrown one desk. Hire a head of something. Someone who earns more than they cost."}},
	{"id": "old", "who": "ines", "text": {"ko": "차고에 나이 든 차량이 늘었어요. 오래될수록 운영비가 올라요. 새 차로 바꾸는 게 싸게 먹힐 때가 옵니다.", "en": "The depot is getting old. Running costs climb with age. At some point a new vehicle is the cheaper one."}},
	{"id": "trade", "who": "maya", "open": "trade", "text": {"ko": "항구가 있으니 바다 건너 도시와도 거래할 수 있어요. 기한 안에 실어 주면 값을 후하게 쳐 줍니다.", "en": "With a harbour we can deal with cities overseas. Deliver on time and they pay well."}},
	{"id": "rich", "who": "kang", "text": {"ko": "금고에 돈이 잠자고 있습니다. 새 노선이든 연구든, 돈은 움직일 때만 자랍니다.", "en": "Money is asleep in the vault. A line, a lab, anything. Money grows only when it moves."}}
]


static func _due(eng: TycoonEngine, id: String) -> bool:
	var me: Dictionary = eng.get_player()
	var months: int = Ext.month_no(eng)
	var mine: Array = (eng.state["routes"] as Array).filter(func(r: Dictionary) -> bool: return r["owner_id"] == "player")
	match id:
		"single": return mine.any(func(r: Dictionary) -> bool: return r["mode"] == "rail" and int(r["last_waits"]) >= 60)
		"platform": return mine.any(func(r: Dictionary) -> bool: return int(r.get("last_plat_waits", 0)) >= 60)
		"lab":
			var d: Dictionary = Ext.data(eng, "lab")
			return months >= 6 and int(me["cash"]) > 400000 and (d["done"] as Array).is_empty() and (d["job"] as Dictionary).is_empty()
		"staff": return months >= 9 and int(me["report"].get("rev", 0)) > 120000 and (Ext.data(eng, "staff")["seats"] as Dictionary).is_empty()
		"old": return (eng.state["vehicles"] as Array).any(func(v: Dictionary) -> bool: return v["owner_id"] == "player" and int(eng.state["tick"]) - int(v["born"]) > 300 * 12 * 12)
		"trade": return months >= 5 and int(Ext.data(eng, "trade")["done"]) == 0 and (eng.state["stations"] as Array).any(func(s: Dictionary) -> bool: return s["owner_id"] == "player" and s["kind"] == "port")
		"rich": return months >= 18 and int(me["cash"]) > 3000000 and int(me["cash"]) > int(me["report"].get("rev", 0)) * 24
	return false


# 지금 할 말이 있으면 하나 고른다
static func pick(eng: TycoonEngine, seen: Dictionary, last_month: int) -> Dictionary:
	if Ext.month_no(eng) - last_month < GAP:
		return {}
	for a: Dictionary in LIST:
		if not seen.has("tip_" + String(a["id"])) and _due(eng, a["id"]):
			return a
	return {}
