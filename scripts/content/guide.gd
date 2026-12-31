class_name Guide
extends RefCounted

# 첫 임무의 길잡이. 첫 노선이 돈을 벌기까지 한 번에 한 가지만 시키고, 언제든 건너뛸 수 있다.
# done: 상태를 보고 해냈는지 판단하는 이름(아래 met), point: 반짝일 단추, who: 말하는 사람

static var STEPS: Array = _build_steps()


static func _build_steps() -> Array:
	# 한 번에 하나의 행동만 짧게 알려 주며, 기기에 맞지 않는 조작 문구(휴대폰의 마우스 휠 등)를 쓰지 않는다(UX-15)
	return [
		{"id": "look", "who": "yoon", "done": "camera", "text": {"ko": "먼저 지도를 끌어 둘러보세요.", "en": "Drag the map to look around."}},
		{"id": "open", "who": "yoon", "done": "tool", "point": "lines", "text": {"ko": "'노선'을 열고 '새 노선'을 누르세요.", "en": "Open Lines and tap New line."}},
		{"id": "build", "who": "ines", "done": "line", "text": {"ko": "금색 핀 1과 2를 차례로 누른 뒤 '건설'을 누르세요.", "en": "Tap gold pins 1 and 2 in order, then tap Build."}},
		{"id": "watch", "who": "yoon", "done": "income", "text": {"ko": "첫 손님이 내릴 때까지 기다려 보세요. 위에서 배속을 올릴 수 있습니다.", "en": "Wait for the first passengers to arrive. Speed up time at the top."}},
		{"id": "tap", "who": "ines", "done": "card", "text": {"ko": "달리는 차량을 눌러 번 돈과 제원을 확인해 보세요.", "en": "Tap a moving vehicle to see its specs and earnings."}},
		{"id": "truck", "who": "ines", "done": "freight", "text": {"ko": "새 노선에서 '트럭'을 골라 광산이나 농장을 공장에 이어 보세요.", "en": "Start a Truck line from a mine or farm to a plant that uses it."}},
		{"id": "grow", "who": "kang", "done": "fleet", "point": "lines", "text": {"ko": "'노선'에서 차량을 더해 모두 3대로 늘려 보세요.", "en": "Add vehicles in Lines until you run 3."}},
		{"id": "money", "who": "kang", "done": "company", "point": "company", "text": {"ko": "'회사'에서 이번 달 실적을 확인해 보세요.", "en": "Open Company to check this month's results."}}
	]


static func met(what: String, eng: TycoonEngine, seen: Dictionary) -> bool:
	match what:
		"camera", "card", "company", "tool": return seen.get(what, false)
		"line": return GoalSystem.measure(eng, "lines") >= 1
		"income": return int(eng.get_player()["lifetime_delivered"]) > 0
		"freight": return int(eng.get_player()["freight_delivered"]) > 0
		"fleet": return GoalSystem.measure(eng, "fleet") >= 3
	return true
