class_name Campaign
extends RefCounted

# 캠페인 "세기의 노선". 다섯 막, 스무 편. 새 편은 여기에 자료만 더하면 된다.
# era 시작 시대, map 지도 성격, seed 지도 씨앗, cash 시작 자금, rivals 경쟁사 수, gold/silver 메달 기한(개월)
# goals: [종류, 목표치, (선택) 세부]. 종류는 GoalSystem.measure 참고. talk: 시작 대화, done: 끝난 뒤 대화, mid: 목표를 하나 이룰 때마다

const CHAPTERS: Array = [
	{"id": 1, "title": {"ko": "1막 · 물려받은 철길", "en": "Act I · The Inherited Line"}, "years": "1950–1958"},
	{"id": 2, "title": {"ko": "2막 · 대륙의 주인", "en": "Act II · Masters of the Continent"}, "years": "1960–1974"},
	{"id": 3, "title": {"ko": "3막 · 상자와 날개", "en": "Act III · Boxes and Wings"}, "years": "1975–1999"},
	{"id": 4, "title": {"ko": "4막 · 빛의 속도", "en": "Act IV · At the Speed of Light"}, "years": "2000–2034"},
	{"id": 5, "title": {"ko": "5막 · 하늘 너머", "en": "Act V · Beyond the Sky"}, "years": "2035–2060"}
]

const MISSIONS: Array = [
	# ===== 1막 =====
	{"id": "m01", "chapter": 1, "era": 1, "map": "balanced", "seed": 202604, "cash": 900000, "rivals": 0, "gold": 10, "silver": 20, "xp": 100,
		"title": {"ko": "첫 기적 소리", "en": "First Whistle"},
		"brief": {"ko": "문 닫기 직전인 지방 철도 회사를 물려받았다. 두 도시를 잇고 첫 손님을 태운다.", "en": "You inherit a failing local railway. Link two cities and carry the first passengers."},
		"goals": [["lines", 1], ["delivered", 300], ["net_month", 12000]],
		"talk": [["letter", {"ko": "이 편지를 읽을 때쯤 나는 없겠지. 책상 서랍에 지도가 한 장 있다. 내가 평생 그린 선이다.", "en": "By the time you read this I will be gone. There is a map in the drawer. It is the line I spent my life drawing."}],
			["yoon", {"ko": "바다 끝에서 시작해 산맥을 넘고… 이상하네요. 선이 지도 밖으로 나가 하늘로 이어집니다.", "en": "It starts at the sea, crosses the mountains... strange. The line leaves the map and climbs into the sky."}],
			["kang", {"ko": "꿈은 나중에요. 이번 달 월급부터 벌어야 합니다. 가까운 두 도시를 고르시죠.", "en": "Dreams later. We need this month's payroll. Pick two nearby cities."}]],
		"mid": [["yoon", {"ko": "선로가 이어졌습니다. 기관사들이 벌써 모자를 고쳐 쓰네요.", "en": "The rails are joined. The drivers are already straightening their caps."}], ["kang", {"ko": "손님이 줄을 섰습니다. 승강장이 모자라기 전에 다음을 생각해야 합니다.", "en": "There is a queue. Think ahead before the platforms run out."}]],
		"done": [["yoon", {"ko": "아버님이 이 소리를 들으셨다면 좋았을 텐데요.", "en": "I wish your father could have heard that whistle."}], ["crane", {"ko": "작은 회사치고는 제법이군. 콘티넨털이 자네를 지켜보겠네.", "en": "Not bad for a small outfit. Continental will be watching you."}]]},
	{"id": "m02", "chapter": 1, "era": 1, "map": "balanced", "seed": 72, "cash": 850000, "rivals": 0, "gold": 14, "silver": 26, "xp": 120,
		"title": {"ko": "검은 다이아몬드", "en": "Black Diamonds"},
		"brief": {"ko": "탄광과 철광산, 제철소가 따로 논다. 원료를 이어 강철을 뽑아낸다.", "en": "Coal, iron and the steelworks stand apart. Join them and make steel."},
		"goals": [["cargo", 1200, "coal"], ["cargo", 900, "iron"], ["cargo", 800, "steel"]],
		"talk": [["ines", {"ko": "이네스 모로, 오늘부터 수석 기술자예요. 화차를 보여 주세요. 석탄은 호퍼차, 강철은 평판차. 아무거나 실으면 안 됩니다.", "en": "Ines Moreau, your new chief engineer. Show me the wagons. Hoppers for coal, flats for steel. Never mix them up."}], ["kang", {"ko": "원료가 끊기지 않으면 제철소 생산이 두 배가 됩니다. 돈은 거기서 나옵니다.", "en": "Feed the mill without a gap and output doubles. That is where the money is."}]],
		"mid": [["ines", {"ko": "용광로가 숨을 쉬기 시작했어요.", "en": "The furnace is breathing."}]],
		"done": [["ines", {"ko": "첫 강철이에요. 다음 선로는 우리 강철로 깔죠.", "en": "First steel. Our next rails will be our own."}]]},
	{"id": "m03", "chapter": 1, "era": 1, "map": "balanced", "seed": 118, "cash": 700000, "rivals": 1, "gold": 12, "silver": 24, "xp": 130,
		"title": {"ko": "비 오는 날의 정류장", "en": "A Stop in the Rain"},
		"brief": {"ko": "도시 안을 걷는 사람들에게 버스를 놓는다. 시장은 도시가 자라면 보답하겠다고 했다.", "en": "Give the walking city its buses. The mayor will repay you if the town grows."},
		"goals": [["mode", 7000, "road"], ["towns", 3], ["fleet", 18]],
		"talk": [["maya", {"ko": "마야 오코예입니다. 비 오는 날 정류장에 서 본 적 있나요? 도시는 거기서 자랍니다.", "en": "Maya Okoye. Ever stood at a stop in the rain? That is where a city grows."}], ["yoon", {"ko": "기차역까지 버스를 이으면 손님이 저절로 모입니다.", "en": "Run buses to the station and the passengers will come by themselves."}]],
		"mid": [["maya", {"ko": "아이들이 버스 번호를 외우기 시작했어요. 좋은 징조입니다.", "en": "Children are memorising the bus numbers. A good sign."}]],
		"done": [["maya", {"ko": "약속대로 도시가 자랐어요. 다음에는 더 큰 그림을 그려요.", "en": "The city grew, as promised. Next time, a bigger drawing."}]]},
	{"id": "m04", "chapter": 1, "era": 1, "map": "archipelago", "seed": 23, "cash": 1300000, "rivals": 1, "gold": 32, "silver": 46, "xp": 150,
		"title": {"ko": "안개 낀 항구", "en": "Harbour in the Fog"},
		"brief": {"ko": "섬과 섬 사이에는 다리를 놓을 수 없다. 배와 첫 프로펠러기로 바다를 건넌다.", "en": "No bridge can span these straits. Cross the sea by ship and by the first propliner."},
		"goals": [["mode", 3000, "sea"], ["mode", 900, "air"], ["net_month", 45000]],
		"talk": [["letter", {"ko": "선은 땅에서 끝나지 않는다. 물을 만나면 물 위로, 바람을 만나면 바람 위로 그려라.", "en": "A line does not end with the land. When it meets water, draw it on water. When it meets wind, draw it on wind."}], ["kang", {"ko": "비행기 한 대가 기차 두 대 값입니다. 손님이 찰 곳에만 띄우시죠.", "en": "One aircraft costs two trains. Only fly where the seats will fill."}]],
		"mid": [["yoon", {"ko": "등대지기가 우리 배에 손을 흔듭니다.", "en": "The lighthouse keeper waves at our ship."}]],
		"done": [["crane", {"ko": "바다까지 나왔군. 이제 자네 이름을 외워야겠어.", "en": "So you have reached the sea. I suppose I should learn your name."}]]},
	# ===== 2막 =====
	{"id": "m05", "chapter": 2, "era": 1, "map": "highland", "seed": 47, "cash": 1500000, "rivals": 1, "gold": 40, "silver": 64, "xp": 170,
		"title": {"ko": "산을 넘는 법", "en": "How to Cross a Mountain"},
		"brief": {"ko": "가파른 비탈은 무거운 열차를 세운다. 터널과 완만한 길로 산맥을 넘는다.", "en": "Steep grades stop heavy trains. Cross the range with tunnels and gentle lines."},
		"goals": [["tunnels", 3], ["freight", 1500], ["net_month", 60000]],
		"talk": [["ines", {"ko": "백 톤을 끌고 비탈을 오르면 기관차가 울어요. 돌아가는 길이 더 빠를 때도 있죠.", "en": "Drag a hundred tons up a grade and the engine weeps. Sometimes the long way is faster."}]],
		"mid": [["yoon", {"ko": "터널이 뚫렸습니다. 반대쪽에서 바람이 불어옵니다.", "en": "We are through. I can feel wind from the other side."}]],
		"done": [["ines", {"ko": "산이 우리에게 자리를 내줬어요. 이긴 게 아니라 허락받은 거예요.", "en": "The mountain made room for us. We did not win. We were allowed."}]]},
	{"id": "m06", "chapter": 2, "era": 1, "map": "balanced", "seed": 305, "cash": 1400000, "rivals": 2, "gold": 36, "silver": 52, "xp": 180,
		"title": {"ko": "단선의 시간표", "en": "Single-Track Timetable"},
		"brief": {"ko": "열차가 늘자 외길에서 서로 기다린다. 교행선과 승강장으로 흐름을 연다.", "en": "More trains, one track, and everyone waits. Open the flow with passing loops and platforms."},
		"goals": [["trains", 14], ["double", 42], ["delivered", 9000]],
		"talk": [["yoon", {"ko": "외길에서 마주친 두 열차는 어느 쪽도 물러서지 않습니다. 만날 곳을 미리 정해 주는 게 우리 일이죠.", "en": "Two trains that meet on a single track will not back down. Our work is to choose where they meet."}]],
		"mid": [["yoon", {"ko": "3번 교행선에서 두 열차가 스쳤습니다. 기관사끼리 인사를 했답니다.", "en": "Two trains passed at loop three. The drivers saluted."}]],
		"done": [["kang", {"ko": "기다리는 시간이 줄자 이익이 늘었습니다. 선로가 곧 장부군요.", "en": "Less waiting, more profit. The track is the ledger."}]]},
	{"id": "m07", "chapter": 2, "era": 1, "map": "balanced", "seed": 512, "cash": 2400000, "rivals": 2, "gold": 42, "silver": 60, "xp": 200,
		"title": {"ko": "종이 위의 전쟁", "en": "War on Paper"},
		"brief": {"ko": "크레인이 우리 주식을 사들인다. 회사를 상장하고 경영권을 지킨다.", "en": "Crane is buying our shares. Go public and keep control."},
		"goals": [["public", 1], ["worth", 4000000], ["side", 1]],
		"talk": [["crane", {"ko": "선로는 땅에 있지만 회사는 종이 위에 있지. 종이는 살 수 있다네.", "en": "Rails lie on the ground. Companies live on paper. And paper can be bought."}], ["kang", {"ko": "상장하면 돈이 들어오지만 문도 열립니다. 지분을 얼마나 남길지가 전부입니다.", "en": "Going public brings money and opens the door. How much you keep is everything."}]],
		"mid": [["kang", {"ko": "첫 거래가 끝났습니다. 심장이 두 번 멈췄습니다.", "en": "The first trading day is over. My heart stopped twice."}]],
		"done": [["crane", {"ko": "종이도 읽을 줄 아는군. 좋아, 다음은 진짜 땅에서 보지.", "en": "So you can read paper too. Very well. Next time, on real ground."}]]},
	{"id": "m08", "chapter": 2, "era": 1, "map": "archipelago", "seed": 640, "cash": 1800000, "rivals": 2, "gold": 34, "silver": 50, "xp": 210,
		"title": {"ko": "바다 건너 온 주문서", "en": "An Order from Overseas"},
		"brief": {"ko": "먼 도시들이 우리 화물을 부른다. 약속한 날까지 항구로 실어 나른다.", "en": "Distant cities want our goods. Bring them to the harbour on time."},
		"goals": [["trade_done", 4], ["mode", 2500, "sea"], ["net_month", 90000]],
		"talk": [["kang", {"ko": "함부르크에서 온 전보입니다. 물량은 많고 기한은 짧습니다. 신용은 한 번 잃으면 두 배로 비쌉니다.", "en": "A telegram from Hamburg. Large order, short deadline. Trust costs double once it is lost."}]],
		"mid": [["maya", {"ko": "항구 거리에 새 가게가 열렸어요. 외국 말이 들립니다.", "en": "New shops on the harbour street. I can hear foreign languages."}]],
		"done": [["letter", {"ko": "내 지도의 선은 바다에서 끊겨 있었다. 네가 이었구나.", "en": "On my map the line broke off at the sea. You have joined it."}]]},
	# ===== 3막 =====
	{"id": "m09", "chapter": 3, "era": 2, "map": "balanced", "seed": 790, "cash": 2600000, "rivals": 2, "gold": 22, "silver": 38, "xp": 230,
		"title": {"ko": "똑같은 상자", "en": "The Identical Box"},
		"brief": {"ko": "크기가 같은 철제 상자가 세상을 바꾼다. 컨테이너 흐름을 가장 먼저 잡는다.", "en": "A steel box of one size changes the world. Be first to move it."},
		"goals": [["cargo", 1200, "containers"], ["trains", 12], ["share", 55]],
		"talk": [["ines", {"ko": "상자는 못생겼지만 배에서 기차로, 기차에서 트럭으로 삼 분이면 옮겨 타요. 못생긴 게 이깁니다.", "en": "Ugly box. But it hops from ship to train to truck in three minutes. Ugly wins."}]],
		"mid": [["kang", {"ko": "부두 하역비가 사라졌습니다. 정말로 사라졌어요.", "en": "Dock handling costs vanished. Truly vanished."}]],
		"done": [["ines", {"ko": "앞으로 오십 년은 이 상자가 세계를 나를 거예요.", "en": "This box will carry the world for the next fifty years."}]]},
	{"id": "m10", "chapter": 3, "era": 2, "map": "archipelago", "seed": 808, "cash": 3000000, "rivals": 2, "gold": 22, "silver": 38, "xp": 240,
		"title": {"ko": "제트기의 시대", "en": "The Jet Age"},
		"brief": {"ko": "하늘이 붐빈다. 다섯 도시를 하늘길로 묶는다.", "en": "The sky is filling up. Tie five cities together by air."},
		"goals": [["airports", 5], ["mode", 8000, "air"], ["net_month", 500000]],
		"talk": [["maya", {"ko": "할머니가 배로 열흘 걸린 길을 저는 세 시간에 왔어요. 커피가 식지도 않았죠.", "en": "My grandmother sailed ten days for what took me three hours. My coffee was still warm."}]],
		"mid": [["yoon", {"ko": "기차 감독인 제가 비행기를 보고 있네요. 인정합니다. 아름답습니다.", "en": "A railwayman staring at aeroplanes. I admit it. They are beautiful."}]],
		"done": [["crane", {"ko": "하늘은 내 것이라 생각했는데.", "en": "I had thought the sky was mine."}]]},
	{"id": "m11", "chapter": 3, "era": 2, "map": "highland", "seed": 919, "cash": 2400000, "rivals": 3, "gold": 34, "silver": 50, "xp": 250,
		"title": {"ko": "기름값이 네 배", "en": "Oil at Four Times the Price"},
		"brief": {"ko": "석유 파동이 덮쳤다. 불황 속에서 적자 없이 살아남는다.", "en": "The oil shock hits. Survive the slump without bleeding."},
		"rules": {"phase": "recession", "run_mult": 1.35},
		"goals": [["survive", 24], ["electric", 6], ["net_month", 700000]],
		"talk": [["kang", {"ko": "운영비가 하룻밤에 삼분의 일 올랐습니다. 지금은 넓히는 사람이 아니라 버티는 사람이 이깁니다.", "en": "Costs rose by a third overnight. Now the survivors win, not the builders."}], ["ines", {"ko": "전기 기관차는 기름을 마시지 않아요. 그냥 말해 두는 거예요.", "en": "Electric engines do not drink oil. Just mentioning it."}]],
		"mid": [["kang", {"ko": "콘티넨털이 노선 셋을 닫았답니다. 우리는 하나도 닫지 않았습니다.", "en": "Continental closed three lines. We closed none."}]],
		"done": [["crane", {"ko": "…우리 회사 사정을 들었겠지. 이야기를 좀 나누세.", "en": "...You will have heard about our situation. Let us talk."}]]},
	{"id": "m12", "chapter": 3, "era": 2, "map": "balanced", "seed": 1010, "cash": 4200000, "rivals": 3, "gold": 32, "silver": 50, "xp": 280,
		"title": {"ko": "크레인의 제안", "en": "Crane's Offer"},
		"brief": {"ko": "무너지는 콘티넨털을 인수하면 대륙이 하나가 된다. 가치사슬까지 완성한다.", "en": "Take over the collapsing Continental and the continent becomes one. Complete the value chain."},
		"goals": [["takeover", 1], ["chain", 2], ["worth", 40000000]],
		"talk": [["crane", {"ko": "사십 년을 키운 회사일세. 팔아넘기느니 자네가 이어 주게.", "en": "Forty years I built this. I would rather you carried it on than see it sold for scrap."}], ["kang", {"ko": "감상은 빼고 계산하면… 비쌉니다. 하지만 지금이 가장 쌉니다.", "en": "Without sentiment: expensive. But it will never be cheaper."}]],
		"mid": [["ines", {"ko": "광산에서 공장까지 전부 우리 화차로 이어졌어요.", "en": "Mine to factory, all in our own wagons."}]],
		"done": [["crane", {"ko": "창밖으로 열차가 지나가면 누구 것인지 묻지 않기로 했네. 그냥 듣기로 했어.", "en": "When a train passes my window I no longer ask whose it is. I simply listen."}]]},
	# ===== 4막 =====
	{"id": "m13", "chapter": 4, "era": 3, "map": "balanced", "seed": 1111, "cash": 5200000, "rivals": 2, "gold": 28, "silver": 44, "xp": 300,
		"title": {"ko": "시속 삼백", "en": "Three Hundred"},
		"brief": {"ko": "고속열차로 하늘길에 도전한다. 빠른 길에는 곧은 선로가 필요하다.", "en": "Challenge the airlines with high-speed rail. Fast needs straight."},
		"goals": [["hsr", 10], ["mode", 40000, "rail"], ["share", 60]],
		"talk": [["ines", {"ko": "삼백에서는 곡선 하나가 일 분이에요. 곧게, 더 곧게.", "en": "At three hundred, one curve costs a minute. Straight. Straighter."}]],
		"mid": [["yoon", {"ko": "창밖 전봇대가 울타리처럼 보입니다.", "en": "The poles outside look like a fence."}]],
		"done": [["maya", {"ko": "두 도시 사람들이 이제 점심 약속을 합니다.", "en": "People in the two cities now make lunch plans."}]]},
	{"id": "m14", "chapter": 4, "era": 3, "map": "archipelago", "seed": 1257, "cash": 5200000, "rivals": 3, "gold": 32, "silver": 48, "xp": 310,
		"title": {"ko": "손톱만 한 공장", "en": "A Factory the Size of a Nail"},
		"brief": {"ko": "반도체와 신약은 늦으면 값을 잃는다. 시간을 파는 회사가 된다.", "en": "Chips and medicine lose value by the hour. Become a company that sells time."},
		"goals": [["cargo", 2400, "semiconductors"], ["cargo", 1800, "pharma"], ["trade_done", 5]],
		"talk": [["kang", {"ko": "석탄 한 량보다 이 가방 하나가 비쌉니다. 떨어뜨리지 마세요.", "en": "This briefcase is worth more than a wagon of coal. Please do not drop it."}]],
		"mid": [["ines", {"ko": "냉동차 온도가 0.3도 올랐다고 연락이 왔어요. 세상이 예민해졌네요.", "en": "They called because the reefer warmed by 0.3 degrees. The world has become delicate."}]],
		"done": [["maya", {"ko": "병원에서 편지가 왔어요. 약이 제시간에 왔대요. 그거면 됐죠.", "en": "A letter from the hospital. The medicine came on time. That is enough."}]]},
	{"id": "m15", "chapter": 4, "era": 4, "map": "highland", "seed": 1367, "cash": 7000000, "rivals": 2, "gold": 50, "silver": 66, "xp": 330,
		"title": {"ko": "굴뚝 없는 도시", "en": "City Without Chimneys"},
		"brief": {"ko": "탄소 규제가 시작됐다. 전기로 달리는 회사로 바꾼다.", "en": "Carbon rules arrive. Turn the company electric."},
		"goals": [["cargo", 700, "batteries"], ["electric", 14], ["rnd", 4]],
		"talk": [["maya", {"ko": "아이들이 그린 도시에는 굴뚝이 없어요. 우리가 늦은 거죠.", "en": "In the children's drawings the city has no chimneys. We are the ones who are late."}], ["ora", {"ko": "관제 보조 오라입니다. 지금부터 기다리는 열차의 마음을 계산하겠습니다.", "en": "I am ORA, dispatch assistant. I will now compute the feelings of waiting trains."}]],
		"mid": [["ora", {"ko": "대기 시간이 11퍼센트 줄었습니다. 열차들이 기뻐합니다. 비유입니다.", "en": "Waiting is down 11 percent. The trains are pleased. That was a metaphor."}]],
		"done": [["yoon", {"ko": "은퇴하는 날입니다. 마지막 순찰은 걸어서 하고 싶네요.", "en": "My last day. I would like to walk the line once more."}]]},
	{"id": "m16", "chapter": 4, "era": 4, "map": "balanced", "seed": 1414, "cash": 8000000, "rivals": 3, "gold": 56, "silver": 80, "xp": 360,
		"title": {"ko": "십만의 도시", "en": "City of a Hundred Thousand"},
		"brief": {"ko": "한 도시를 10만 명으로 키운다. 철도, 버스, 비행기, 은행까지 모두 쓴다.", "en": "Grow one city to a hundred thousand with rail, buses, aircraft and even a bank."},
		"goals": [["city", 100000], ["towns", 9], ["share", 60]],
		"talk": [["maya", {"ko": "제가 처음 그린 도시 계획도예요. 비 오는 정류장에서 시작했죠. 기억하세요?", "en": "My first city plan. It began at a stop in the rain. Do you remember?"}]],
		"mid": [["maya", {"ko": "새 동네 이름을 정해야 해요. '첫 기적 소리'는 어때요?", "en": "The new district needs a name. How about 'First Whistle'?"}]],
		"done": [["letter", {"ko": "지도의 마지막 선은 위로 향한다. 미친 소리로 들리겠지. 그래도 그려라.", "en": "The last line on the map points up. It will sound mad. Draw it anyway."}]]},
	# ===== 5막 =====
	{"id": "m17", "chapter": 5, "era": 5, "map": "balanced", "seed": 1544, "cash": 12000000, "rivals": 2, "gold": 34, "silver": 50, "xp": 400,
		"title": {"ko": "진공 속으로", "en": "Into the Vacuum"},
		"brief": {"ko": "공기를 뺀 관 속을 달린다. 우주로 가는 기술을 땅에서 먼저 익힌다.", "en": "Run inside an airless tube. Learn on the ground what space will ask of us."},
		"goals": [["mode", 9000, "hyperloop"], ["cargo", 800, "hydrogen"], ["lead", 12]],
		"talk": [["ines", {"ko": "공기가 없으면 소리도 없어요. 우리가 만든 가장 빠른 것이 가장 조용하네요.", "en": "No air, no sound. The fastest thing we ever built is the quietest."}]],
		"mid": [["ora", {"ko": "현재 속도는 비행기보다 빠릅니다. 승객 412명이 자고 있습니다.", "en": "We are faster than an aircraft. 412 passengers are asleep."}]],
		"done": [["ines", {"ko": "진공, 전자기 추진, 완전 자동. 이제 남은 건 중력뿐이에요.", "en": "Vacuum, electromagnetic drive, full autonomy. Only gravity is left."}]]},
	{"id": "m18", "chapter": 5, "era": 5, "map": "moon", "seed": 1616, "cash": 14000000, "rivals": 0, "gold": 18, "silver": 30, "xp": 450,
		"title": {"ko": "고요의 바다", "en": "Sea of Tranquility"},
		"brief": {"ko": "달에 첫 선로를 놓는다. 얼음을 물로, 흙을 산소로 바꿔 기지를 살린다.", "en": "Lay the first rails on the Moon. Turn ice to water and dust to oxygen, and keep the bases alive."},
		"goals": [["cargo", 4000, "ice"], ["cargo", 3000, "oxygen"], ["towns", 6]],
		"talk": [["ora", {"ko": "중력은 지구의 6분의 1입니다. 화물은 가볍지만 멈추기는 똑같이 어렵습니다.", "en": "Gravity is one sixth of Earth's. Loads are light. Stopping is just as hard."}], ["ines", {"ko": "하늘이 까맣죠? 선로 끝에 지구가 떠 있어요.", "en": "Black sky, isn't it? And the Earth hangs at the end of the line."}]],
		"mid": [["maya", {"ko": "달에서 첫 정류장 표지판을 세웠어요. 비는 안 오지만요.", "en": "We put up the first bus-stop sign on the Moon. It does not rain here, though."}]],
		"done": [["letter", {"ko": "하늘 너머에도 역이 있다면, 첫 역 이름은 네가 정해라.", "en": "If there is a station beyond the sky, you name the first one."}]]},
	{"id": "m19", "chapter": 5, "era": 5, "map": "mars", "seed": 1760, "cash": 16000000, "rivals": 0, "gold": 52, "silver": 72, "xp": 500,
		"title": {"ko": "붉은 지평선", "en": "The Red Horizon"},
		"brief": {"ko": "모래 폭풍이 부는 화성에서 도시를 먹여 살린다.", "en": "Feed the cities of Mars through the dust storms."},
		"goals": [["cargo", 700, "oxygen"], ["cargo", 500, "habitat"], ["city", 20000]],
		"talk": [["ora", {"ko": "폭풍이 오면 태양이 사라집니다. 저장해 둔 것만이 우리를 살립니다.", "en": "When the storm comes the sun disappears. Only what we stored will save us."}]],
		"mid": [["ines", {"ko": "바퀴 자국이 백 년은 남을 거예요. 바람만 아니라면.", "en": "These wheel tracks would last a century, if not for the wind."}]],
		"done": [["maya", {"ko": "화성에서 태어난 아이가 기차를 그렸어요. 굴뚝이 달려 있네요. 어디서 봤을까요?", "en": "A child born on Mars drew a train. It has a chimney. Where did she see one?"}]]},
	{"id": "m20", "chapter": 5, "era": 5, "map": "balanced", "seed": 202604, "cash": 20000000, "rivals": 3, "gold": 48, "silver": 70, "xp": 800,
		"title": {"ko": "세기의 노선", "en": "The Line of the Century"},
		"brief": {"ko": "처음 물려받은 그 땅으로 돌아왔다. 아버지의 지도를 끝까지 완성한다.", "en": "Back to the land you first inherited. Finish your father's map."},
		"goals": [["towns", 12], ["all_modes", 5], ["trade_done", 8], ["worth", 200000000]],
		"talk": [["yoon", {"ko": "편지를 받고 왔습니다. 은퇴한 감독도 마지막 노선에는 자리가 있겠지요?", "en": "I got your letter. Surely there is a seat for an old superintendent on the last line?"}], ["kang", {"ko": "장부는 제가 끝까지 봅니다. 처음 월급날이 생각나네요.", "en": "I will keep the books to the end. I still remember that first payday."}]],
		"mid": [["crane", {"ko": "내 창밖에도 역이 생겼더군. 표를 한 장 샀네.", "en": "There is a station outside my window now. I bought a ticket."}]],
		"done": [["letter", {"ko": "다 그렸구나. 이제 네 지도를 그려라. 빈 종이는 서랍 맨 아래에 있다.", "en": "You have finished it. Now draw your own. The blank paper is at the bottom of the drawer."}]]}
]


static func find(id: String) -> Dictionary:
	for m: Dictionary in MISSIONS:
		if m["id"] == id:
			return m
	var side: Dictionary = SideStories.find(id)
	return side if not side.is_empty() else Trials.make(Trials.number(id))


const CHAPTER_DIFFICULTIES: Array[String] = ["passive", "balanced", "aggressive", "aggressive", "cutthroat"]
const DIFFICULTY_ORDER: Array[String] = ["passive", "balanced", "aggressive", "cutthroat"]


# 장별 기본 경쟁사 난이도(1장 passive, 2장 balanced, 3~4장 aggressive, 5장 cutthroat)
static func difficulty_of(chapter: int) -> String:
	return CHAPTER_DIFFICULTIES[clampi(chapter - 1, 0, CHAPTER_DIFFICULTIES.size() - 1)]


# 두 난이도 중 더 높은 쪽을 돌려준다. 이어 가기에서 난이도가 낮아지지 않게 보장한다.
static func max_difficulty(current: String, target: String) -> String:
	var a: int = DIFFICULTY_ORDER.find(current)
	var b: int = DIFFICULTY_ORDER.find(target)
	if a < 0:
		return target
	if b < 0:
		return current
	return DIFFICULTY_ORDER[maxi(a, b)]


# 본편 3막 이후의 지구 임무인지 판정한다(달·화성, 1~2막, 외전, 도전은 150×150 유지).
static func uses_continents(m: Dictionary) -> bool:
	if m.is_empty():
		return false
	var id: String = String(m.get("id", ""))
	if not id.begins_with("m"):
		return false
	if int(m.get("chapter", 1)) < 3:
		return false
	var land: Dictionary = Lands.LIST.get(String(m.get("map", "balanced")), Lands.LIST["balanced"])
	return String(land.get("world", "earth")) == "earth"


static func config_of(m: Dictionary) -> Dictionary:
	return {
		"seed": int(m["seed"]), "preset": m["map"], "start_era": int(m["era"]), "ai_count": int(m["rivals"]),
		"ai_difficulty": difficulty_of(int(m["chapter"])), "mission": m["id"], "continents": uses_continents(m)
	}
