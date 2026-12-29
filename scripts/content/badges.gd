class_name Badges
extends RefCounted

# 업적. 묶음마다 단계가 있고, 이름은 단계마다 다르다. kind는 GoalSystem.measure와 같다. 아래쪽 몇 가지는 개인 기록(career)을 본다.

const FAMILIES: Array = [
	{"key": "delivered", "kind": "delivered", "icon": "goal", "text": {"ko": "승객과 화물 %s 수송", "en": "Deliver %s units"}, "steps": [1000, 10000, 50000, 200000, 1000000],
		"names": [["첫 천 명", "First Thousand"], ["만의 발걸음", "Ten Thousand Steps"], ["흐르는 도시", "City in Motion"], ["대륙의 맥박", "Pulse of the Continent"], ["백만의 신뢰", "A Million Trusts"]]},
	{"key": "rail", "kind": "mode", "arg": "rail", "icon": "train", "text": {"ko": "철도로 %s 수송", "en": "Carry %s by rail"}, "steps": [2000, 30000, 200000], "names": [["기적 소리", "The Whistle"], ["강철의 강", "River of Steel"], ["철의 제왕", "Iron Sovereign"]]},
	{"key": "road", "kind": "mode", "arg": "road", "icon": "truck", "text": {"ko": "버스와 트럭으로 %s 수송", "en": "Carry %s by road"}, "steps": [1000, 15000, 100000], "names": [["첫 정류장", "First Stop"], ["골목의 친구", "Friend of the Streets"], ["도시의 혈관", "Arteries of the City"]]},
	{"key": "sea", "kind": "mode", "arg": "sea", "icon": "ship", "text": {"ko": "배로 %s 수송", "en": "Carry %s by sea"}, "steps": [1000, 15000, 100000], "names": [["닻을 올려라", "Weigh Anchor"], ["먼 바다", "Blue Water"], ["일곱 바다", "Seven Seas"]]},
	{"key": "air", "kind": "mode", "arg": "air", "icon": "plane", "text": {"ko": "비행기로 %s 수송", "en": "Carry %s by air"}, "steps": [500, 8000, 60000], "names": [["첫 비행", "Maiden Flight"], ["구름 위의 길", "Road above Clouds"], ["하늘의 주인", "Lord of the Sky"]]},
	{"key": "tube", "kind": "mode", "arg": "hyperloop", "icon": "tube", "text": {"ko": "진공관으로 %s 수송", "en": "Carry %s by vacuum tube"}, "steps": [1000, 30000], "names": [["공기 없는 길", "Airless Road"], ["소리보다 먼저", "Ahead of Sound"]]},
	{"key": "net", "kind": "net_month", "icon": "company", "text": {"ko": "한 달 순이익 $%s", "en": "Earn $%s net in a month"}, "steps": [20000, 100000, 500000, 2000000], "names": [["흑자의 맛", "Taste of Black Ink"], ["든든한 장부", "Solid Books"], ["현금의 강", "Cash River"], ["금빛 분기", "Golden Quarter"]]},
	{"key": "worth", "kind": "worth", "icon": "company", "text": {"ko": "순자산 $%s", "en": "Reach $%s net worth"}, "steps": [2000000, 10000000, 50000000, 250000000, 1000000000], "names": [["작은 회사", "Small Company"], ["상장 후보", "Going Places"], ["대기업", "Big Business"], ["재벌", "Conglomerate"], ["십억의 사람", "Billionaire"]]},
	{"key": "towns", "kind": "towns", "icon": "map", "text": {"ko": "도시 %s곳 연결", "en": "Link %s cities"}, "steps": [2, 6, 12], "names": [["이웃 사이", "Neighbours"], ["여섯 도시 이야기", "Tale of Six Cities"], ["모두 이어진 땅", "All Connected"]]},
	{"key": "city", "kind": "city", "icon": "map", "text": {"ko": "연결된 도시를 %s명으로 키우기", "en": "Grow a linked city to %s"}, "steps": [30000, 60000, 100000, 200000], "names": [["마을에서 도시로", "Town to City"], ["붐비는 거리", "Busy Streets"], ["대도시", "Metropolis"], ["잠들지 않는 도시", "City That Never Sleeps"]]},
	{"key": "trains", "kind": "trains", "icon": "train", "text": {"ko": "열차 %s편성 보유", "en": "Own %s trains"}, "steps": [5, 20, 60], "names": [["기관고", "Engine Shed"], ["조차장", "Marshalling Yard"], ["철도 왕국", "Rail Kingdom"]]},
	{"key": "fleet", "kind": "fleet", "icon": "line", "text": {"ko": "차량 %s대 보유", "en": "Own %s vehicles"}, "steps": [10, 50, 150], "names": [["출발 준비", "Ready to Roll"], ["쉴 틈 없는 시간표", "Busy Timetable"], ["끝없는 행렬", "Endless Procession"]]},
	{"key": "lines", "kind": "lines", "icon": "line", "text": {"ko": "노선 %s개 운행", "en": "Run %s lines"}, "steps": [3, 10, 25], "names": [["삼거리", "Junction"], ["그물", "The Web"], ["지도를 채우다", "Filling the Map"]]},
	{"key": "track", "kind": "track", "icon": "track", "text": {"ko": "철길 %s칸", "en": "Lay %s tiles of track"}, "steps": [100, 500, 1500], "names": [["첫 못", "First Spike"], ["지평선까지", "To the Horizon"], ["땅을 묶다", "Binding the Land"]]},
	{"key": "tunnel", "kind": "tunnels", "icon": "build", "text": {"ko": "터널 %s칸", "en": "Dig %s tiles of tunnel"}, "steps": [5, 30], "names": [["산을 뚫다", "Through the Mountain"], ["땅속의 별", "Stars Underground"]]},
	{"key": "motorway", "kind": "highway", "icon": "build", "text": {"ko": "고속도로 %s칸", "en": "Build %s tiles of motorway"}, "steps": [20, 120], "names": [["막히지 않는 길", "No Red Lights"], ["아우토반의 꿈", "Autobahn Dreams"]]},
	{"key": "bullet", "kind": "fastrail", "icon": "build", "text": {"ko": "고속선로 %s칸", "en": "Lay %s tiles of high-speed track"}, "steps": [20, 120], "names": [["총알의 길", "Bullet Line"], ["나라를 반으로 접다", "Folding the Map"]]},
	{"key": "bridge", "kind": "bridges", "icon": "build", "text": {"ko": "다리 %s칸", "en": "Build %s tiles of bridge"}, "steps": [5, 30], "names": [["물 위를 걷다", "Walking on Water"], ["다리 장인", "Bridge Master"]]},
	{"key": "double", "kind": "double", "icon": "track", "text": {"ko": "복선 %s칸", "en": "Lay %s tiles of double track"}, "steps": [40, 300], "names": [["나란히", "Side by Side"], ["기다림 없는 길", "No Waiting"]]},
	{"key": "electric", "kind": "electric", "icon": "train", "text": {"ko": "전기 차량 %s대", "en": "Run %s electric vehicles"}, "steps": [5, 40], "names": [["전기가 흐른다", "Current On"], ["조용한 거리", "Quiet Streets"]]},
	{"key": "plants", "kind": "plants", "icon": "plant", "text": {"ko": "공장 %s곳 경영", "en": "Control %s plants"}, "steps": [1, 5, 12], "names": [["공장장", "Factory Owner"], ["산업 단지", "Industrial Park"], ["제조 제국", "Manufacturing Empire"]]},
	{"key": "chain", "kind": "chain", "icon": "plant", "text": {"ko": "가치사슬 %s단계 연결", "en": "Link %s stages of a value chain"}, "steps": [1, 3], "names": [["이어진 두 공장", "Two in a Row"], ["광산에서 진열대까지", "Mine to Shelf"]]},
	{"key": "rnd", "kind": "rnd", "icon": "wrench", "text": {"ko": "기술 %s단계 개발", "en": "Research %s levels"}, "steps": [1, 6, 15], "names": [["작은 발명", "Small Invention"], ["연구소의 불빛", "Lights in the Lab"], ["기술의 정점", "Peak of Technology"]]},
	{"key": "tech", "kind": "techs", "icon": "wrench", "text": {"ko": "연구소에서 기술 %s가지 개발", "en": "Finish %s technologies"}, "steps": [1, 8, 18, 32], "names": [["첫 특허", "First Patent"], ["실험실의 밤", "Nights in the Lab"], ["앞서가는 회사", "Ahead of Its Time"], ["미래를 다 써 버린 사람", "Out of Future"]]},
	{"key": "staff", "kind": "staff", "icon": "company", "text": {"ko": "임원 %s명과 함께 경영", "en": "Run the company with %s executives"}, "steps": [1, 4], "names": [["첫 동료", "First Colleague"], ["꽉 찬 회의실", "Full Boardroom"]]},
	{"key": "trade", "kind": "trade_done", "icon": "ship", "text": {"ko": "수출 계약 %s건", "en": "Complete %s export contracts"}, "steps": [1, 8, 25], "names": [["첫 수출", "First Export"], ["단골손님", "Regular Customers"], ["세계의 창고", "Warehouse of the World"]]},
	{"key": "stock", "kind": "stock_profit", "icon": "company", "text": {"ko": "주식으로 $%s 벌기", "en": "Make $%s in stocks"}, "steps": [10000, 200000, 2000000], "names": [["첫 매매", "First Trade"], ["시장을 읽다", "Reading the Market"], ["큰손", "Big Hand"]]},
	{"key": "goods", "kind": "goods_profit", "icon": "company", "text": {"ko": "상품 거래로 $%s 벌기", "en": "Make $%s trading goods"}, "steps": [10000, 200000, 1000000], "names": [["싸게 사서", "Buy Low"], ["비싸게 판다", "Sell High"], ["상인의 피", "Merchant's Blood"]]},
	{"key": "bank", "kind": "bank_deposits", "icon": "company", "text": {"ko": "은행 예금 $%s", "en": "Hold $%s in deposits"}, "steps": [500000, 3000000, 10000000], "names": [["금고를 열다", "Open Vault"], ["믿음의 무게", "Weight of Trust"], ["은행가", "The Banker"]]},
	{"key": "years", "kind": "survive", "icon": "sun", "text": {"ko": "%s개월 경영", "en": "Run the company for %s months"}, "steps": [24, 120, 360, 900], "names": [["두 번째 겨울", "Second Winter"], ["열 해", "Ten Years"], ["한 세대", "One Generation"], ["백 년을 향해", "Toward a Century"]]},
	{"key": "modes", "kind": "all_modes", "icon": "map", "text": {"ko": "운송 수단 %s가지 함께 운행", "en": "Run %s modes at once"}, "steps": [3, 5], "names": [["땅과 물", "Land and Water"], ["모든 길", "Every Way"]]},
	{"key": "takeover", "kind": "takeover", "icon": "company", "text": {"ko": "경쟁사 %s곳 인수", "en": "Acquire %s rivals"}, "steps": [1, 3], "names": [["악수", "Handshake"], ["마지막 경쟁자", "The Last Rival"]]}
]
# 개인 기록을 보는 업적: medals 메달 수, gold 금메달 수, cards 수집 카드 수, hours 놀이 시간
const PERSONAL: Array = [
	{"key": "medals", "icon": "goal", "text": {"ko": "캠페인 %s편 완료", "en": "Finish %s missions"}, "steps": [1, 4, 8, 12, 16, 20], "names": [["서랍 속 지도", "Map in the Drawer"], ["1막의 끝", "End of Act I"], ["2막의 끝", "End of Act II"], ["3막의 끝", "End of Act III"], ["4막의 끝", "End of Act IV"], ["빈 종이", "The Blank Paper"]]},
	{"key": "gold", "icon": "goal", "text": {"ko": "금메달 %s개", "en": "Win %s gold medals"}, "steps": [1, 5, 12, 20], "names": [["제시간에", "On Time"], ["정시 운행", "Punctual"], ["시계보다 정확한", "Better than a Clock"], ["완벽한 세기", "A Perfect Century"]]},
	{"key": "trials", "icon": "goal", "text": {"ko": "도전 과제 %s개 해결", "en": "Solve %s trials"}, "steps": [1, 10, 30, 100], "names": [["도전장", "The Gauntlet"], ["몸풀기 끝", "Warmed Up"], ["해결사", "The Fixer"], ["끝없는 번호", "Numbers Without End"]]},
	{"key": "cards", "icon": "save", "text": {"ko": "수집 카드 %s장", "en": "Collect %s cards"}, "steps": [10, 40, 80, 110], "names": [["수집가", "Collector"], ["두꺼워진 앨범", "Thicker Album"], ["박물관", "The Museum"], ["빠짐없이", "Nothing Missing"]]},
	{"key": "hours", "icon": "sun", "text": {"ko": "%s시간 경영", "en": "Play for %s hours"}, "steps": [5, 25, 60, 100], "names": [["하룻저녁", "One Evening"], ["버릇", "A Habit"], ["생활", "A Way of Life"], ["백 시간의 노선", "The Hundred-Hour Line"]]}
]

static var _list: Array = []


static func all() -> Array:
	if _list.is_empty():
		for pair: Array in [[FAMILIES, false], [PERSONAL, true]]:
			for f: Dictionary in pair[0]:
				for i: int in range((f["steps"] as Array).size()):
					_list.append({"id": "%s_%d" % [f["key"], i + 1], "family": f["key"], "kind": f.get("kind", f["key"]), "arg": f.get("arg", ""), "target": int(f["steps"][i]),
						"icon": f["icon"], "name": {"ko": f["names"][i][0], "en": f["names"][i][1]}, "text": f["text"], "personal": pair[1], "xp": 12 + i * 14})
	return _list


static func describe(b: Dictionary) -> String:
	var n: int = b["target"]
	var shown: String = String.num_int64(n)
	var out: String = ""
	while shown.length() > 3:
		out = "," + shown.right(3) + out
		shown = shown.left(shown.length() - 3)
	return Cast.t(b["text"]) % (shown + out)


static func value(eng: TycoonEngine, b: Dictionary, career: Dictionary) -> int:
	if not b["personal"]:
		return GoalSystem.measure(eng, b["kind"], b["arg"]) if eng != null else 0
	match String(b["kind"]):
		"medals": return (career["medals"] as Dictionary).size()
		"gold": return (career["medals"] as Dictionary).values().filter(func(m: String) -> bool: return m == "gold").size()
		"trials": return (career.get("trials", {}) as Dictionary).size()
		"cards": return (career["cards"] as Dictionary).size()
		"hours": return int(float(career["seconds"]) / 3600.0)
	return 0


static func met(eng: TycoonEngine, b: Dictionary, career: Dictionary) -> bool:
	return value(eng, b, career) >= int(b["target"])
