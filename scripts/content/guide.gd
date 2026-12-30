class_name Guide
extends RefCounted

# 첫 임무의 길잡이. 한 번에 한 가지만 시키고, 해내면 다음으로 넘어간다. 언제든 끌 수 있다.
# done: 상태를 보고 해냈는지 판단하는 이름(아래 met), point: 반짝일 단추, who: 말하는 사람

const STEPS: Array = [
	{"id": "look", "who": "yoon", "done": "camera", "text": {"ko": "먼저 지도를 둘러보세요. 끌면 움직이고, 두 손가락을 벌리면 커지고 모으면 작아집니다. 마우스는 휠을 씁니다.", "en": "Look around first. Drag to move, pinch or scroll to zoom."}},
	{"id": "open", "who": "yoon", "done": "tool", "point": "lines", "text": {"ko": "'노선'을 열고 '새 노선'을 누르세요.", "en": "Open Lines and tap New line."}},
	{"id": "build", "who": "ines", "done": "line", "text": {"ko": "금색으로 표시한 두 도시를 차례로 누르세요. 비용과 예상 이익이 나오면 '건설'을 누릅니다.", "en": "Tap the two cities marked in gold. When cost and profit appear, tap Build."}},
	{"id": "watch", "who": "yoon", "done": "income", "text": {"ko": "첫 손님이 내릴 때까지 지켜보죠. 2배, 4배로 시간을 빨리 보낼 수 있습니다.", "en": "Let us watch the first passengers arrive. Speed up time with 2x or 4x."}},
	{"id": "tap", "who": "ines", "done": "card", "text": {"ko": "달리는 차량을 눌러 보세요. 사진과 제원, 번 돈이 나옵니다.", "en": "Tap a moving vehicle to see its photo, specs and earnings."}},
	{"id": "truck", "who": "ines", "done": "freight", "text": {"ko": "이제 짐입니다. 새 노선에서 '트럭'을 고르고 광산이나 농장에서 그 짐을 쓰는 공장까지 이으세요.", "en": "Now freight. Start a new line, choose Truck, and link a mine or farm to a plant that uses it."}},
	{"id": "grow", "who": "kang", "done": "fleet", "point": "lines", "text": {"ko": "손님이 밀리면 '노선'에서 차량을 더하세요. 차량이 셋이 되면 회사다워집니다.", "en": "When people queue, add vehicles in Lines. Three vehicles make a company."}},
	{"id": "money", "who": "kang", "done": "company", "point": "company", "text": {"ko": "'회사'에서 이번 달 장부를 확인하세요. 이자보다 많이 벌면 빌려도 됩니다.", "en": "Check this month's books in Company. Borrow only if you earn more than the interest."}}
]


static func met(what: String, eng: TycoonEngine, seen: Dictionary) -> bool:
	match what:
		"camera", "card", "company", "tool": return seen.get(what, false)
		"line": return GoalSystem.measure(eng, "lines") >= 1
		"income": return int(eng.get_player()["lifetime_delivered"]) > 0
		"freight": return int(eng.get_player()["freight_delivered"]) > 0
		"fleet": return GoalSystem.measure(eng, "fleet") >= 3
	return true
