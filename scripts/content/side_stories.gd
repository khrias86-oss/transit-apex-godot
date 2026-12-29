class_name SideStories
extends RefCounted

# 외전 임무 "본편 곁의 이야기". 다섯 묶음, 스무 편(s01~s20).
# Campaign.MISSIONS와 같은 형식에 arc(이야기 묶음 이름)와 part(묶음 안 순서, 1~4)를 더했다.
# Campaign.config_of(m)과 호환되도록 chapter(1~5)도 함께 둔다.

const ARCS: Array[Dictionary] = [
	{"id": 1, "name": {"ko": "윤 기관장의 젊은 날", "en": "Young Engineer Yoon"}, "era_range": "1950"},
	{"id": 2, "name": {"ko": "등대지기와 섬 우편", "en": "The Lighthouse Keeper and Island Mail"}, "era_range": "1954–1978"},
	{"id": 3, "name": {"ko": "이네스의 터널", "en": "Ines's Tunnel"}, "era_range": "1976–2004"},
	{"id": 4, "name": {"ko": "크레인 회장의 비밀 장부", "en": "Chairman Crane's Secret Ledger"}, "era_range": "1982–2024"},
	{"id": 5, "name": {"ko": "달에서 온 편지", "en": "A Letter from the Moon"}, "era_range": "2036–2052"}
]

const MISSIONS: Array[Dictionary] = [
	# ===== 1묶음 · 윤 기관장의 젊은 날 (1950년 증기) =====
	{
		"id": "s01", "chapter": 1, "arc": {"ko": "윤 기관장의 젊은 날", "en": "Young Engineer Yoon"}, "part": 1,
		"era": 1, "map": "balanced", "seed": 127, "cash": 850000, "rivals": 0, "gold": 10, "silver": 18, "xp": 90,
		"title": {"ko": "스무 살의 화실", "en": "Firebox at Twenty"},
		"brief": {"ko": "1950년, 낡은 지선에서 첫 증기기관차 불을 지핀다. 두 마을을 잇고 첫 흑자를 낸다.", "en": "1950. Fire up your first steamer on an old branch line, link two towns, and turn a profit."},
		"goals": [["lines", 1], ["delivered", 240], ["net_month", 10000]],
		"talk": [
			["yoon", {"ko": "그때 제 나이가 스물이었습니다. 석탄 삽을 쥔 손에 물집이 잡혀도 마냥 신이 났지요.", "en": "I was twenty back then. Even with blisters from the coal shovel, I could not stop grinning."}],
			["letter", {"ko": "새로 들어온 어린 화부가 자정까지 기관고를 닦고 있더구나. 저 아이에게 지선을 맡겨 보려 한다.", "en": "The new young fireman was scrubbing the shed past midnight. I mean to trust him with the branch line."}],
			["kang", {"ko": "추억은 훈훈하지만 석탄값은 냉정합니다. 가까운 두 마을부터 이어서 적자를 막으시죠.", "en": "Warm memories, cold coal bills. Link two nearby towns first and keep us out of the red."}]
		],
		"mid": [
			["yoon", {"ko": "보일러 압력이 딱 맞게 올라왔습니다. 굴뚝 연기가 맑은 날엔 기분까지 가벼워지지요.", "en": "Boiler pressure is right on the mark. When the stack burns clean, the whole morning feels lighter."}]
		],
		"done": [
			["yoon", {"ko": "첫 월급으로 어머니 목도리를 샀던 날입니다. 역 앞 가로등이 유난히 밝았던 기억이 나네요.", "en": "I bought my mother a wool scarf with that first wage. The station lamps looked bright all evening."}]
		]
	},
	{
		"id": "s02", "chapter": 1, "arc": {"ko": "윤 기관장의 젊은 날", "en": "Young Engineer Yoon"}, "part": 2,
		"era": 1, "map": "delta", "seed": 164, "cash": 850000, "rivals": 0, "gold": 14, "silver": 24, "xp": 100,
		"title": {"ko": "강변의 탄차", "en": "Coal Wagons by the River"},
		"brief": {"ko": "큰 강 유역의 탄광과 벌목장을 제철소로 잇는다. 손님보다 무거운 짐이 선로를 살린다.", "en": "Link the delta's mines and timber camps to the steelworks. Heavy freight keeps the rails alive."},
		"goals": [["cargo", 850, "coal"], ["cargo", 700, "timber"], ["cargo", 600, "steel"]],
		"talk": [
			["yoon", {"ko": "처음엔 손님 태우는 객차만 멋있어 보였지요. 강변 제철소에 불이 꺼지던 겨울 전까지는요.", "en": "At first I only admired passenger coaches, until the winter the riverside steelworks nearly went cold."}],
			["ines", {"ko": "무거운 석탄이랑 통나무를 나르는 화차가 진짜 영웅이에요. 선로 깔 돈이 전부 거기서 나오거든요.", "en": "The wagons hauling coal and timber are the real heroes. Every rail we lay gets paid for right there."}]
		],
		"mid": [
			["kang", {"ko": "강 건너 제철소 굴뚝에서 다시 연기가 피어오릅니다. 운임 전표가 제법 두툼해졌군요.", "en": "Smoke is rising from the mill across the river again. The freight invoices are thickening nicely."}]
		],
		"done": [
			["yoon", {"ko": "화차 연결기가 덜컹 맞물릴 때마다 동네 굴뚝에 불이 붙습니다. 그 소리를 그때 배웠습니다.", "en": "Every clank of a freight coupler lights another hearth in town. That winter taught me to listen for it."}],
			["crane", {"ko": "강변에서 제법 굵직한 화차를 굴리는 젊은이가 있다더군. 석탄 냄새를 아는 놈인가 보네.", "en": "Word says a young fellow by the delta handles heavy wagons well. Sounds like he knows coal."}]
		]
	},
	{
		"id": "s03", "chapter": 1, "arc": {"ko": "윤 기관장의 젊은 날", "en": "Young Engineer Yoon"}, "part": 3,
		"era": 1, "map": "highland", "seed": 211, "cash": 1250000, "rivals": 1, "gold": 26, "silver": 40, "xp": 120,
		"title": {"ko": "눈 고개의 교행선", "en": "Passing Loop on Snow Pass"},
		"brief": {"ko": "가파른 고원 외길에 열차가 몰렸다. 복선과 교행선을 놓아 화물 흐름을 뚫는다.", "en": "Trains crowd a steep highland single track. Lay double track and passing loops to free the freight."},
		"goals": [["trains", 10], ["double", 42], ["freight", 1100]],
		"talk": [
			["yoon", {"ko": "고갯길 외길에서 마주 선 두 기관차가 서로 기적만 울리던 밤이 있었지요. 결국 제가 걸어 올라갔습니다.", "en": "One night two engines met nose to nose on the pass and just whistled. I walked up in the dark myself."}],
			["crane", {"ko": "고원 노선은 자네들 같은 작은 회사가 감당할 땅이 아니네. 우리 쪽으로 오면 월급을 세 배 주지.", "en": "Highland grades are too steep for a little outfit like yours. Join my railway and I will triple your pay."}],
			["yoon", {"ko": "말씀은 고맙습니다만, 제 시간표를 기다리는 고개 너머 역무원 얼굴이 자꾸 밟힙니다.", "en": "Kind of you, sir, yet I keep picturing the lonely clerks beyond the ridge waiting on my timetable."}]
		],
		"mid": [
			["yoon", {"ko": "고개 중턱에 복선이 깔리자 비로소 기관차들이 숨을 돌립니다. 모래 뿌리는 횟수도 반으로 줄었네요.", "en": "With double track midway up the pass, the engines can breathe. They need half as much sand on the rails."}]
		],
		"done": [
			["yoon", {"ko": "크레인 회장이 혀를 차며 돌아섰지요. 좋은 선로는 돈보다 양보할 자리를 먼저 그리는 법입니다.", "en": "Crane clicked his tongue and walked off. A good line always draws room to yield before counting profit."}]
		]
	},
	{
		"id": "s04", "chapter": 1, "arc": {"ko": "윤 기관장의 젊은 날", "en": "Young Engineer Yoon"}, "part": 4,
		"era": 1, "map": "arctic", "seed": 258, "cash": 1300000, "rivals": 1, "gold": 20, "silver": 32, "xp": 140,
		"title": {"ko": "막차에 탄 소년", "en": "The Boy on the Last Train"},
		"brief": {"ko": "눈보라 치는 북쪽 해안에서 겨울 철도를 지킨다. 세 도시를 묶고 막차까지 정시로 달린다.", "en": "Keep the winter railway running along the frozen coast. Link three towns and hold the last timetable."},
		"goals": [["delivered", 6500], ["towns", 3], ["net_month", 42000]],
		"talk": [
			["yoon", {"ko": "그해 겨울, 눈보라 속에 막차를 딱 오 분 늦춰 출발시킨 적이 있습니다. 규정을 어긴 건 처음이자 마지막이었지요.", "en": "That winter I held the last train five minutes in a blizzard. It was the only rule I ever broke."}],
			["kang", {"ko": "규정 위반 보고서는 못 본 걸로 하겠습니다. 대신 이번 겨울에도 적자 없이 버티셔야 합니다.", "en": "I will pretend I never saw the breach report. Just make sure the winter ledger stays in the black."}]
		],
		"mid": [
			["maya", {"ko": "눈이 허리까지 쌓였는데도 역 대합실 난로가 안 꺼졌대요. 사람들이 그 불빛 보고 모이거든요.", "en": "Snow is waist-deep and the waiting-room stove is still lit. People gather wherever that warm light holds."}]
		],
		"done": [
			["yoon", {"ko": "그날 오 분 늦게 뛰어오른 소년이 손에 쥐고 있던 게 아버님의 첫 손그림 지도였습니다. 제가 평생 못 떠난 이유지요.", "en": "The shivering boy who caught that late train carried your father's first hand-drawn map. That is why I stayed."}],
			["letter", {"ko": "막차 난로 옆에서 내 손을 녹여 준 젊은 기관사가 있었다. 훗날 네가 길을 잃거든 그 사람에게 물어라.", "en": "A young driver warmed my hands beside the last train's stove. If you ever lose your way, ask him."}]
		]
	},

	# ===== 2묶음 · 등대지기와 섬 우편 (배와 비행기) =====
	{
		"id": "s05", "chapter": 2, "arc": {"ko": "등대지기와 섬 우편", "en": "The Lighthouse Keeper and Island Mail"}, "part": 1,
		"era": 1, "map": "archipelago", "seed": 319, "cash": 1200000, "rivals": 0, "gold": 24, "silver": 36, "xp": 120,
		"title": {"ko": "안개 속 우편선", "en": "Mail Boat in the Mist"},
		"brief": {"ko": "다리 없는 섬들을 배로 잇는다. 안개가 짙어도 우편 자루와 손님을 제때 실어 나른다.", "en": "Link the bridgeless islands by ferry. Deliver mailbags and passengers on schedule through the mist."},
		"goals": [["mode", 2100, "sea"], ["cargo", 700, "mail"], ["net_month", 32000]],
		"talk": [
			["maya", {"ko": "맨 바깥섬 할아버지들이 편지 한 통 받으려 일주일을 기다려요. 배가 들어가면 섬 시간이 달라집니다.", "en": "Elders on the outer reef wait a week for one letter. Once a ferry docks, the island keeps new time."}],
			["yoon", {"ko": "뱃사람들이 그러더군요. 안개가 자욱한 새벽마다 곶 끝 등대에서 호롱불을 세 번 흔들어 주는 이가 있다고요.", "en": "The deckhands say someone at the cape lighthouse waves a lantern three times on every foggy dawn."}]
		],
		"mid": [
			["maya", {"ko": "우체국이 부두 옆으로 자리를 옮겼어요. 배 고동이 울리면 온 섬 사람들이 편지함으로 달려나옵니다.", "en": "The post office moved right onto the pier. Every horn blast sends the whole island running for mail."}]
		],
		"done": [
			["yoon", {"ko": "선장이 우편 자루를 받다가 고개를 갸웃했습니다. 발신인 이름도 없는 두꺼운 봉투가 매주 실린답니다.", "en": "The captain noticed a thick envelope with no return address turning up in the mailbag every single week."}]
		]
	},
	{
		"id": "s06", "chapter": 2, "arc": {"ko": "등대지기와 섬 우편", "en": "The Lighthouse Keeper and Island Mail"}, "part": 2,
		"era": 1, "map": "delta", "seed": 362, "cash": 1500000, "rivals": 1, "gold": 34, "silver": 48, "xp": 140,
		"title": {"ko": "첫 프로펠러의 그림자", "en": "Shadow of the First Prop"},
		"brief": {"ko": "물길만으로는 먼 섬이 너무 멀다. 뱃길 곁에 프로펠러기를 띄워 하늘 우편망을 연다.", "en": "Water alone leaves distant towns far behind. Pair coastal ferries with early propliners to open airmail."},
		"goals": [["mode", 1900, "sea"], ["mode", 650, "air"], ["fleet", 13]],
		"talk": [
			["volk", {"ko": "바다 위를 낮은 프로펠러로 건너시겠다고요? 귀엽네요. 바람이 세지면 제 날개 아래로 피하셔도 돼요.", "en": "Crossing the straits in an old twin-prop? Charming. Duck under my wings if the crosswind bites."}],
			["kang", {"ko": "비행기 정비비가 배 세 척 맞먹습니다. 좌석이 비는 날이 없도록 항구와 공항을 꼭 붙여서 놓으시죠.", "en": "One plane eats the upkeep of three ferries. Keep every airfield tight to a busy harbour so seats stay full."}]
		],
		"mid": [
			["volk", {"ko": "어머, 조종사가 무전으로 알려 줬어요. 작은 비행기치고 착륙 솜씨가 제법 깔끔하다면서요?", "en": "Well now, my pilot just radioed in. Says your little twin-prop touches down cleaner than expected."}]
		],
		"done": [
			["maya", {"ko": "바다 건너 병원에서 보낸 편지가 반나절 만에 닿았어요. 섬 아이들이 종이비행기를 접기 시작했답니다.", "en": "A hospital letter crossed the strait in half a day. Island children are already folding paper planes."}]
		]
	},
	{
		"id": "s07", "chapter": 2, "arc": {"ko": "등대지기와 섬 우편", "en": "The Lighthouse Keeper and Island Mail"}, "part": 3,
		"era": 2, "map": "archipelago", "seed": 409, "cash": 2500000, "rivals": 2, "gold": 34, "silver": 46, "xp": 170,
		"title": {"ko": "갈매기 항로의 계약", "en": "Contract of the Gull Route"},
		"brief": {"ko": "컨테이너선이 섬과 대륙을 묶기 시작했다. 수출 계약을 기한 안에 마치며 해상 패권을 다툰다.", "en": "Container ships begin binding the islands to the mainland. Meet export deadlines and contest the sea lanes."},
		"goals": [["trade_done", 3], ["cargo", 900, "containers"], ["net_month", 130000]],
		"talk": [
			["kang", {"ko": "바다 건너 무역상들이 컨테이너 물량을 걸어 왔습니다. 늦으면 위약금이 아니라 신용이 통째로 날아갑니다.", "en": "Overseas merchants have posted container orders. Miss the tide and we lose our name, not just a fee."}],
			["volk", {"ko": "해협에 태풍 경보가 떴어요. 스카이브리지 배와 비행기는 이미 우회 항로를 잡았는데, 당신 쪽은 어때요?", "en": "Storm warnings across the strait. SkyBridge already plotted a detour around the squall—how about you?"}],
			["maya", {"ko": "이상해요. 태풍이 올 때마다 아까 그 이름 없는 봉투가 유난히 일찍 우편함에 꽂혀 있어요.", "en": "Odd thing—before every gale, one of those unmarked envelopes drops into the mail pouch a day early."}]
		],
		"mid": [
			["kang", {"ko": "첫 수출 선적이 파도를 뚫고 기한 안에 닿았습니다. 부두 창고에 쌓이던 상자가 절반으로 줄었군요.", "en": "Our first export sailed straight through the swell on time. Dockside stacks are already down by half."}]
		],
		"done": [
			["maya", {"ko": "봉투 하나가 비에 젖어 봉인이 풀렸어요. 안에는 편지가 아니라 손으로 그린 해류도와 풍향표가 들었더군요.", "en": "Rain softened one envelope's seal. Inside was no letter, only hand-drawn tide charts and wind bearings."}]
		]
	},
	{
		"id": "s08", "chapter": 2, "arc": {"ko": "등대지기와 섬 우편", "en": "The Lighthouse Keeper and Island Mail"}, "part": 4,
		"era": 2, "map": "archipelago", "seed": 451, "cash": 2800000, "rivals": 2, "gold": 22, "silver": 36, "xp": 190,
		"title": {"ko": "등대 불빛이 닿는 곳", "en": "Where the Lantern Reaches"},
		"brief": {"ko": "제트기와 대형 선박으로 모든 섬을 하나로 묶는다. 외딴 등대에도 변함없는 항로를 남긴다.", "en": "Unite the archipelago with jet airfields and heavy shipping, keeping a steady lane past the lone lighthouse."},
		"goals": [["airports", 4], ["mode", 6000, "air"], ["mode", 2600, "sea"]],
		"talk": [
			["volk", {"ko": "솔직히 말할게요. 그 이름 없는 기상표, 지난 이십 년 동안 우리 스카이브리지 조종사들도 매주 받아 봤어요.", "en": "I will be honest. SkyBridge pilots received those same unsigned weather charts every week for twenty years."}],
			["yoon", {"ko": "회사 간판을 가리지 않고 바다 위 모든 배와 비행기를 지켜 준 셈이군요. 그 등대지기에게 빚이 큽니다.", "en": "He guarded every vessel and wing on the strait regardless of livery. We owe that keeper more than we knew."}],
			["maya", {"ko": "그분 은퇴 전에 섬 네 곳에 새 공항과 항구를 열어요. 이젠 폭풍이 와도 고립되는 섬이 없도록요.", "en": "Before he retires, let us tie four islands by jet and ship so no storm can cut them off again."}]
		],
		"mid": [
			["volk", {"ko": "활주로 불빛이 등대 불빛이랑 나란히 켜졌네요. 위에서 내려다보니 꼭 밤하늘에 별을 이어 둔 것 같아요.", "en": "Runway lamps just lit up beside the lighthouse beam. From up here it looks like someone joined the stars."}]
		],
		"done": [
			["volk", {"ko": "등대 아래 낡은 선착장은 제 사비로 새로 놓아 드렸어요. 경쟁사가 부두를 지어 주다니, 소문은 비밀로 해요.", "en": "I paid for a new stone jetty under his lighthouse myself. Keep quiet about a rival building a pier, all right?"}],
			["maya", {"ko": "마지막 우편 자루에 딱 한 줄이 적혀 있었어요. '이제 내가 불을 꺼도 길은 안 잃겠군.' 참 따뜻하죠.", "en": "One line came in the last mailbag: 'Now you will keep the lane even after my lamp goes out.' Warm, isn't it?"}]
		]
	},

	# ===== 3묶음 · 이네스의 터널 (산과 고속철) =====
	{
		"id": "s09", "chapter": 3, "arc": {"ko": "이네스의 터널", "en": "Ines's Tunnel"}, "part": 1,
		"era": 2, "map": "highland", "seed": 503, "cash": 2300000, "rivals": 1, "gold": 12, "silver": 20, "xp": 180,
		"title": {"ko": "측량 기사의 낡은 노트", "en": "The Surveyor's Worn Notebook"},
		"brief": {"ko": "이네스가 학창 시절에 거절당했던 산악 관통 노선도를 꺼냈다. 첫 터널을 뚫어 가능성을 증명한다.", "en": "Ines unfolds a mountain alignment rejected in her student days. Bore the first tunnels and prove it works."},
		"goals": [["tunnels", 5], ["trains", 9], ["net_month", 125000]],
		"talk": [
			["ines", {"ko": "스무 살 때 그린 산악 터널 도면이에요. 지도교수가 빨간 펜으로 쫙 그어 버렸죠. 돈만 먹는 헛꿈이라고요.", "en": "My mountain tunnel draft from age twenty. My professor slashed it in red ink and called it a costly daydream."}],
			["kang", {"ko": "교수님 편을 드는 건 아니지만 터널 한 칸 값이 평지 네 배입니다. 이익 나는 화물선부터 붙여서 굴리시죠.", "en": "Not to side with your professor, yet tunnels cost four times flat rail. Pair them with paying traffic first."}]
		],
		"mid": [
			["ines", {"ko": "암반이 단단해서 오히려 좋아요. 지반이 튼튼하면 나중에 더 빠른 열차를 넣어도 끄떡없거든요.", "en": "Hard granite is actually good news. Solid rock now means faster trains later without a single shudder."}]
		],
		"done": [
			["ines", {"ko": "첫 관통 지점에 찬 공기가 쏟아져 들어왔어요. 그 빨간 펜 자국 위에 오늘 새 선을 겹쳐 그렸어요.", "en": "Cold air rushed through as we broke daylight. Tonight I drew a fresh blue line right over that red ink."}]
		]
	},
	{
		"id": "s10", "chapter": 3, "arc": {"ko": "이네스의 터널", "en": "Ines's Tunnel"}, "part": 2,
		"era": 2, "map": "highland", "seed": 547, "cash": 2600000, "rivals": 2, "gold": 20, "silver": 32, "xp": 200,
		"title": {"ko": "전깃줄이 넘는 고개", "en": "Overhead Wires Across the Pass"},
		"brief": {"ko": "긴 터널 속 매연과 가파른 경사를 전철화로 넘는다. 전기 기관차와 복선으로 산악 화물을 늘린다.", "en": "Beat steep grades and tunnel smoke with electrification. Scale highland freight on electric double track."},
		"goals": [["electric", 5], ["double", 32], ["freight", 5200]],
		"talk": [
			["ines", {"ko": "긴 터널 안에서 디젤 매연이 갇히면 기관사가 숨을 못 쉬어요. 이제 산맥 위로 전차선을 올릴 차례예요.", "en": "Diesel exhaust traps inside long bores and chokes the cab. It is time to string overhead wire across the range."}],
			["yoon", {"ko": "전기 기관차는 오르막에서 힘이 안 빠지고, 내리막에선 제동이 곱습니다. 산길에 딱 맞는 짝이지요.", "en": "Electric engines hold steady uphill and brake gently coming down. They were born for mountain passes."}]
		],
		"mid": [
			["ines", {"ko": "가선에서 푸른 불꽃이 튀며 첫 전기 열차가 터널로 들어갔어요. 연기 한 점 없이 매끈하게 빠지네요.", "en": "A crisp blue spark on the wire, and our first electric slipped into the tunnel without a wisp of smoke."}]
		],
		"done": [
			["kang", {"ko": "연료비 항목이 눈에 띄게 줄었습니다. 이네스 씨 고집이 장부에도 꽤 괜찮은 숫자를 남겼군요.", "en": "Fuel spending dropped straight down the column. Ines's stubbornness reads quite nicely on a balance sheet."}]
		]
	},
	{
		"id": "s11", "chapter": 3, "arc": {"ko": "이네스의 터널", "en": "Ines's Tunnel"}, "part": 3,
		"era": 3, "map": "highland", "seed": 593, "cash": 4800000, "rivals": 2, "gold": 22, "silver": 34, "xp": 230,
		"title": {"ko": "곡선 반경 오천 미터", "en": "Five-Kilometre Curve Radius"},
		"brief": {"ko": "산맥을 뚫고 시속 300킬로미터 고속철을 달린다. 곧은 터널과 고속선로로 하늘길에 맞선다.", "en": "Drive 300 km/h high-speed rail straight through the peaks. Challenge the airlines with straight bores."},
		"goals": [["tunnels", 7], ["hsr", 7], ["mode", 28000, "rail"]],
		"talk": [
			["ines", {"ko": "시속 삼백에선 작은 커브 하나가 낭떠러지랑 같아요. 산을 돌아가지 말고 정면으로 똑바로 뚫어야 해요.", "en": "At three hundred, every tight bend costs dear. Stop skirting the peaks and punch straight through the rock."}],
			["volk", {"ko": "바위를 깎아 비행기를 이겨 보겠다고요? 재미있네요. 구름 위에서 누가 먼저 도착하는지 구경할게요.", "en": "Carving granite to race a jetliner? Bold choice. I will watch from above the clouds to see who lands first."}]
		],
		"mid": [
			["ines", {"ko": "고속열차가 산속 터널을 통과할 때 찻잔 물결이 1밀리미터도 안 흔들렸어요. 선로 정렬이 완벽해요.", "en": "Not a millimetre of ripple in the teacup as the high-speed set cleared the tunnel. Alignment is dead true."}]
		],
		"done": [
			["volk", {"ko": "공항 탑승 수속 기다리는 동안 당신 기차가 벌써 산 너머에 닿더군요. 이번 판은 선로가 이겼어요.", "en": "While my passengers queued at boarding, your train already cleared the ridge. This round goes to steel."}]
		]
	},
	{
		"id": "s12", "chapter": 3, "arc": {"ko": "이네스의 터널", "en": "Ines's Tunnel"}, "part": 4,
		"era": 3, "map": "balanced", "seed": 631, "cash": 5000000, "rivals": 2, "gold": 24, "silver": 38, "xp": 250,
		"title": {"ko": "구멍 너머의 점심", "en": "Lunch Beyond the Ridge"},
		"brief": {"ko": "산악 고속선을 대륙 본선과 하나로 잇는다. 개통 첫날, 오래전 도면을 반려했던 손님이 표를 끊는다.", "en": "Join the mountain high-speed corridor to the main trunk. On opening day, an old critic buys a ticket."},
		"goals": [["hsr", 8], ["mode", 32000, "rail"], ["net_month", 650000]],
		"talk": [
			["ines", {"ko": "개통식 명단에 낯익은 이름이 올라왔어요. 제 터널 도면에 빨간 펜을 긋던 그 깐깐한 옛 교수님이에요.", "en": "A familiar name showed up on the opening-day guest list—the strict professor who red-inked my blueprint."}],
			["maya", {"ko": "이제 산 이쪽 사람들이 저쪽 도시로 점심 먹으러 가요. 제일 좋은 창가 자리를 그분께 드리는 게 어때요?", "en": "Folks now cross the range just for lunch. Why not save him the clearest window seat on the first train?"}]
		],
		"mid": [
			["yoon", {"ko": "개통 열차가 정시에 출발했습니다. 노교수님이 시계와 창밖 경치를 번갈아 보며 연신 고개를 끄덕이더군요.", "en": "The inaugural train departed on the second. The old professor keeps checking his watch and nodding at the view."}]
		],
		"done": [
			["ines", {"ko": "교수님이 옛 도면 뒷면을 보여 주셨어요. '전기 제동이 완성될 때까지 기다려라, 기관사가 다친다.' 거절이 아니었더군요.", "en": "He turned my old draft over: 'Wait until electric braking is ready, or a driver gets hurt.' It was never a no."}],
			["ines", {"ko": "이십 년 만에 오해가 풀렸네요. 돌아가는 열차에선 옆자리에 앉아서 곡선 계산 얘기나 실컷 하려고요.", "en": "Twenty years of grudge gone in a breath. On the ride back I am sitting beside him to argue curve math all day."}]
		]
	},

	# ===== 4묶음 · 크레인 회장의 비밀 장부 (경쟁과 주식) =====
	{
		"id": "s13", "chapter": 4, "arc": {"ko": "크레인 회장의 비밀 장부", "en": "Chairman Crane's Secret Ledger"}, "part": 1,
		"era": 2, "map": "balanced", "seed": 677, "cash": 2600000, "rivals": 2, "gold": 30, "silver": 46, "xp": 200,
		"title": {"ko": "검은 표지의 분기 보고", "en": "The Black-Bound Quarterly"},
		"brief": {"ko": "콘티넨털 금고에 비밀 장부가 있다는 소문이 돈다. 회사를 상장하고 재무 체력을 키운다.", "en": "Rumours whisper of a second ledger locked in Continental's safe. Go public and fortify your balance sheet."},
		"goals": [["public", 1], ["side", 1], ["worth", 5500000]],
		"talk": [
			["roe", {"ko": "콘티넨털 재무제표에 매년 설명 안 되는 지출이 잡힙니다. 크레인 회장이 검은 장부를 따로 숨긴다는 소문이죠.", "en": "An unexplained sum leaves Continental's books every year. Word is Crane locks a second black ledger in his safe."}],
			["kang", {"ko": "남의 금고 소문에 흔들릴 여유는 없습니다. 우리부터 상장하고 부가 사업으로 현금 방패를 세워야 합니다.", "en": "Never trade on vault gossip. Take our own company public and build a side-business cushion first."}],
			["crane", {"ko": "내 장부를 엿보고 싶은 놈들이 많군. 종이쪼가리 뒤질 시간에 선로 침목이나 한 번 더 두드려 보게.", "en": "Plenty of eyes snooping after my books. Spend less time rifling paper and more time tapping rail sleepers."}]
		],
		"mid": [
			["kang", {"ko": "상장 종이 울렸습니다. 에이드리언 로가 우리 주식을 사들이다가 가격을 보고 잠시 멈칫하더군요.", "en": "The listing bell rang. Adrian Roe reached for our shares, checked the price, and paused mid-reach."}]
		],
		"done": [
			["roe", {"ko": "탄탄한 장부군요. 다만 크레인 회장의 숨겨진 적자가 곧 시장에 터질 겁니다. 그때를 준비하십시오.", "en": "Clean books. Still, Crane's hidden losses will hit the exchange soon. Make sure you are ready when they do."}]
		]
	},
	{
		"id": "s14", "chapter": 4, "arc": {"ko": "크레인 회장의 비밀 장부", "en": "Chairman Crane's Secret Ledger"}, "part": 2,
		"era": 3, "map": "desert", "seed": 719, "cash": 5000000, "rivals": 2, "gold": 26, "silver": 40, "xp": 240,
		"title": {"ko": "사막 위의 운임 전쟁", "en": "Fare War on the Sand"},
		"brief": {"ko": "마모가 심한 사막 지대에서 고부가 반도체 화물과 수출 시장을 두고 치열한 경쟁을 벌인다.", "en": "Fight rivals across harsh desert routes for high-value semiconductor freight and export contracts."},
		"goals": [["cargo", 1700, "semiconductors"], ["trade_done", 4], ["net_month", 550000]],
		"talk": [
			["roe", {"ko": "사막 노선에서 반도체 운임을 깎아 치우는 중입니다. 자본이 얇은 회사부터 모래바람 속에 주저앉겠지요.", "en": "We are cutting chip freight rates across the desert. Whichever company has thinner capital will fold first."}],
			["crane", {"ko": "로 저 친구는 기차 바퀴도 안 만져 본 놈이 운임표만 흔드는군. 자네, 사막에선 정비 주기를 짧게 잡게.", "en": "Roe has never greased an axle yet waves rate cards around. Keep your maintenance intervals tight in the sand."}]
		],
		"mid": [
			["ines", {"ko": "사막 모래가 베어링에 들어가기 전에 냉각 필터를 바꿨어요. 덕분에 반도체 상자가 정시에 항구에 닿았죠.", "en": "Swapped the intake filters before grit hit the bearings. Every crate of chips made the ship on the dot."}]
		],
		"done": [
			["kang", {"ko": "운임 전쟁에서 우리가 웃었습니다. 그런데 이상합니다. 크레인 회장이 우리 사막 화물선을 일부러 안 건드렸더군요.", "en": "We won the desert rate war. Strange, though—Crane deliberately left our chip corridor completely untouched."}]
		]
	},
	{
		"id": "s15", "chapter": 4, "arc": {"ko": "크레인 회장의 비밀 장부", "en": "Chairman Crane's Secret Ledger"}, "part": 3,
		"era": 3, "map": "balanced", "seed": 761, "cash": 4600000, "rivals": 3, "gold": 30, "silver": 44, "xp": 260,
		"rules": {"phase": "recession", "run_mult": 1.2},
		"title": {"ko": "적자 노선의 행방", "en": "Where the Losing Lines Went"},
		"brief": {"ko": "경기 침체로 주주들이 적자 지선 폐쇄를 압박한다. 불황을 버티며 다섯 도시를 끝까지 지켜 낸다.", "en": "A downturn spurs shareholders to axe rural lines. Weather the slump and keep five towns connected."},
		"goals": [["survive", 18], ["towns", 5], ["worth", 14000000]],
		"talk": [
			["roe", {"ko": "불황기에 돈 안 되는 시골역을 안고 가는 건 자선이지 경영이 아닙니다. 주주총회에서 크레인을 끌어내리겠습니다.", "en": "Carrying losing village stops in a slump is charity, not business. We will vote Crane out at the meeting."}],
			["crane", {"ko": "시골 역 문을 닫으면 거기 사는 노인들은 병원을 어떻게 가나. 장부만 읽는 놈들은 그 숫자를 모르지.", "en": "Close a village stop and how do the old folks reach a clinic? Men who only read ledgers never count that."}],
			["kang", {"ko": "우리도 운영비가 두 할 뛰었습니다. 지금 버티지 못하면 다음 주주총회 표적은 우리가 됩니다.", "en": "Our running costs jumped twenty percent too. If we cannot hold firm now, we are next on Roe's list."}]
		],
		"mid": [
			["maya", {"ko": "불황인데도 우리 열차가 작은 마을에 계속 선다는 기사가 났어요. 손님들이 일부러 우리 표를 사 줍니다.", "en": "The papers ran a piece that we still stop at small towns in a slump. Riders are choosing our tickets on purpose."}]
		],
		"done": [
			["crane", {"ko": "주주총회는 겨우 넘겼네만 내 기력이 여기까지군. 자네, 조만간 내 금고 열쇠를 좀 받아 가야겠어.", "en": "I survived the vote, yet my strength ends here. Come by soon, lad—I have a safe key meant for you."}]
		]
	},
	{
		"id": "s16", "chapter": 4, "arc": {"ko": "크레인 회장의 비밀 장부", "en": "Chairman Crane's Secret Ledger"}, "part": 4,
		"era": 4, "map": "delta", "seed": 803, "cash": 7500000, "rivals": 3, "gold": 36, "silver": 54, "xp": 290,
		"title": {"ko": "열리지 않던 금고", "en": "The Safe That Never Opened"},
		"brief": {"ko": "거대 경쟁사를 인수하고 가치사슬을 완성한다. 마침내 크레인 회장의 검은 장부가 책상 위에 놓인다.", "en": "Acquire a rival and complete a value chain. At last, Chairman Crane's black ledger lies open on the desk."},
		"goals": [["takeover", 1], ["chain", 2], ["worth", 24000000]],
		"talk": [
			["crane", {"ko": "회사 경영권을 넘기기 전에 마지막 시험을 보겠네. 덩치만 큰 회사가 아니라 끝까지 이어진 망을 보여 주게.", "en": "One last test before the keys change hands. Show me a real linked network, not just bloated share capital."}],
			["roe", {"ko": "인수가 끝나면 그 유명한 검은 장부를 저도 한 번 보고 싶군요. 삼십 년 치 비밀이 궁금합니다.", "en": "Once the takeover closes, I would love a glance at that famous black ledger. Thirty years of secrets await."}]
		],
		"mid": [
			["kang", {"ko": "원료부터 최종 공장까지 전부 우리 사슬로 묶였습니다. 이 정도 체력이면 어느 경쟁사든 품을 수 있습니다.", "en": "Raw ore to finished goods, every link is ours. With books this sturdy, we can absorb any rival whole."}]
		],
		"done": [
			["kang", {"ko": "금고의 검은 장부를 열었습니다. 분식 회계가 아니었습니다. 크레인 회장이 사비로 삼십 년째 살려 둔 시골역 명단이었습니다.", "en": "We opened the black ledger. No fraud—just thirty years of rural village stops Crane kept alive out of his own pocket."}],
			["roe", {"ko": "…당신 아버지가 아침마다 신문 사던 작은 간이역도 첫 장에 적혀 있군요. 오늘은 서류 가방을 닫아야겠습니다.", "en": "...Even the little halt where your father bought his morning paper is on page one. I will close my briefcase today."}]
		]
	},

	# ===== 5묶음 · 달에서 온 편지 (우주) =====
	{
		"id": "s17", "chapter": 5, "arc": {"ko": "달에서 온 편지", "en": "A Letter from the Moon"}, "part": 1,
		"era": 5, "map": "moon", "seed": 829, "cash": 13000000, "rivals": 0, "gold": 16, "silver": 28, "xp": 320,
		"title": {"ko": "고요한 역의 첫 우편물", "en": "First Mail at the Quiet Station"},
		"brief": {"ko": "달 기지 네 곳을 얼음과 우편 노선으로 잇는다. 첫 우편 자루 속에서 낡은 지구 소인이 발견된다.", "en": "Link four lunar bases with water ice and mail runs. Inside the first pouch sits an old Earth postmark."},
		"goals": [["cargo", 2800, "ice"], ["cargo", 600, "mail"], ["towns", 4]],
		"talk": [
			["ora", {"ko": "달 첫 우편 분류에서 이상 항목을 발견했습니다. 수신인 주소가 비어 있고 우표 발행 연도가 1949년입니다.", "en": "Anomaly in the first lunar mail sort. The address line is blank and the postage stamp is dated 1949."}],
			["ines", {"ko": "1949년 우표가 어떻게 달까지 올라왔어요? 일단 기지 네 곳에 얼음부터 대고 우편실 기록을 뒤져 보죠.", "en": "How did a 1949 stamp ride all the way to the Moon? Let us get ice to four bases first, then dig through the logs."}]
		],
		"mid": [
			["ora", {"ko": "얼음 수송량이 안정 궤도에 올랐습니다. 기지 대원들의 따뜻한 차 소비가 18퍼센트 늘었습니다.", "en": "Ice deliveries have stabilised. Hot-tea consumption across the lunar domes just climbed eighteen percent."}]
		],
		"done": [
			["ora", {"ko": "봉투 모서리에 미세 잉크로 적힌 조건을 해독했습니다. '비 오지 않는 역에 기차가 닿은 날 열어라.'", "en": "Micro-ink decoded along the envelope corner: 'Open on the day a train reaches a station where it never rains.'"}]
		]
	},
	{
		"id": "s18", "chapter": 5, "arc": {"ko": "달에서 온 편지", "en": "A Letter from the Moon"}, "part": 2,
		"era": 5, "map": "moon", "seed": 853, "cash": 13500000, "rivals": 0, "gold": 24, "silver": 38, "xp": 350,
		"title": {"ko": "검은 하늘 아래 진공관", "en": "Vacuum Tube Under a Black Sky"},
		"brief": {"ko": "공기 없는 달 표면에 진공관과 산소 공급망을 놓는다. 오래된 봉투의 발신처를 추적한다.", "en": "Lay vacuum-tube corridors and oxygen lines across the airless Moon while tracing the mysterious envelope."},
		"goals": [["mode", 6500, "hyperloop"], ["cargo", 2200, "oxygen"], ["net_month", 850000]],
		"talk": [
			["ines", {"ko": "지구에선 관 속 공기를 빼려고 거대한 펌프를 돌렸죠. 달에선 바깥이 이미 진공이라 선로가 훨훨 날아요.", "en": "On Earth we ran huge pumps to empty the tubes. On the Moon nature gives us vacuum for free and the pods fly."}],
			["ora", {"ko": "지구 본사 지하 서고에서 같은 필체를 대조했습니다. 창립 당시 첫 노선 지도를 그렸던 분과 일치율 99.4퍼센트입니다.", "en": "Handwriting matched against Earth's basement archive: 99.4 percent match with the founder's original route map."}],
			["maya", {"ko": "그럼 그 편지, 처음 서랍에 있던 그 지도의 다음 장이네요. 산소 선로부터 잇고 끝까지 읽어 봐요.", "en": "Then this envelope is the next page of the map in the drawer. Let us finish the oxygen line and read on."}]
		],
		"mid": [
			["ines", {"ko": "검은 하늘 아래로 진공관 포드가 미끄러지듯 지나가요. 소리가 없으니 꼭 별똥별이 땅 위를 달리는 기분이에요.", "en": "Pods glide beneath a pitch-black sky without a whisper—like watching shooting stars ride along the ground."}]
		],
		"done": [
			["ora", {"ko": "봉투 안쪽에 작은 중계 좌표가 하나 더 숨어 있었습니다. 달 너머 붉은 행성의 첫 기지를 가리키고 있습니다.", "en": "A second relay coordinate was tucked inside the lining. It points past the Moon to the first red-world outpost."}]
		]
	},
	{
		"id": "s19", "chapter": 5, "arc": {"ko": "달에서 온 편지", "en": "A Letter from the Moon"}, "part": 3,
		"era": 5, "map": "mars", "seed": 877, "cash": 15000000, "rivals": 0, "gold": 38, "silver": 56, "xp": 380,
		"title": {"ko": "붉은 모래 너머의 중계소", "en": "Relay Station Past the Red Sand"},
		"brief": {"ko": "화성 거점에 산소와 거주 모듈을 대어 1만 5천 명의 도시로 키운다. 우주 우편 중계망이 완성된다.", "en": "Supply Martian domes with oxygen and habitats to grow a city of 15,000, finishing the deep-space mail relay."},
		"goals": [["cargo", 550, "oxygen"], ["cargo", 380, "habitat"], ["city", 15000]],
		"talk": [
			["maya", {"ko": "화성 모래폭풍이 불면 지구랑 통신이 반나절씩 끊겨요. 그래도 기지 안에 사람들이 뿌리를 내리고 있어요.", "en": "Mars dust storms black out Earth radio for half a day, yet families are already putting down roots inside the domes."}],
			["ora", {"ko": "화성 중계소로 보낸 화물 기록을 대조한 결과, 은퇴하신 한서윤 감독님이 지구 발사대에 직접 봉투를 맡긴 기록이 있습니다.", "en": "Launch logs show retired superintendent Han Seo-yun personally handed that 1949 envelope to the pad crew."}]
		],
		"mid": [
			["maya", {"ko": "새 거주 돔에 학교가 열렸어요. 아이들이 창밖 붉은 언덕 위로 지나가는 열차 숫자를 세며 놀아요.", "en": "A school opened in the new habitat dome. Children press against the glass counting trains crossing the red ridge."}]
		],
		"done": [
			["yoon", {"ko": "지구 발사대에서 남긴 녹음입니다. 아버님이 생전에 맡겨 두신 마지막 우편물을 드디어 제자리에 보냈네요.", "en": "Recorded at the Earth launchpad: I have finally placed your father's last entrusted letter where it belongs."}]
		]
	},
	{
		"id": "s20", "chapter": 5, "arc": {"ko": "달에서 온 편지", "en": "A Letter from the Moon"}, "part": 4,
		"era": 5, "map": "moon", "seed": 893, "cash": 16000000, "rivals": 0, "gold": 34, "silver": 50, "xp": 450,
		"title": {"ko": "지구로 부치는 답장", "en": "Reply Addressed to Earth"},
		"brief": {"ko": "달의 네 가지 운송 수단을 모두 굴리고 헬륨-3 망을 완성한다. 1949년의 편지에 답장을 띄운다.", "en": "Run all four lunar modes, move Helium-3 across five bases, and send a reply back to 1949."},
		"goals": [["towns", 5], ["cargo", 600, "helium3"], ["all_modes", 4], ["net_month", 960000]],
		"talk": [
			["ora", {"ko": "모든 기지의 우편과 화물선이 연결되면 지구로 첫 정시 회신선을 보낼 수 있습니다. 네 가지 운송 수단을 함께 가동합니다.", "en": "Once all five domes link across all four lunar modes, we can dispatch the first scheduled return mail to Earth."}],
			["kang", {"ko": "달에서 헬륨-3까지 팔아 흑자를 낼 줄은 1950년 장부 쓸 때 꿈도 못 꿨습니다. 마지막 결산까지 깔끔하게 가시죠.", "en": "Back in 1950 I never dreamed of balancing a lunar Helium-3 ledger. Let us close this final quarter spotless."}],
			["ines", {"ko": "열차, 로버, 호퍼, 진공관까지 전부 움직이기 시작했어요. 이제 1949년 봉투를 열어 볼 시간이에요.", "en": "Trains, rovers, hoppers, and vacuum pods are all rolling together. Time to open the 1949 envelope."}]
		],
		"mid": [
			["ora", {"ko": "달 전역 시간표 오차가 0.00초에 수렴했습니다. 센서상 자부심에 가까운 수치가 관측됩니다. 비유입니다.", "en": "Lunar timetable variance has reached 0.00 seconds. Sensors detect a reading close to pride. That is a metaphor."}]
		],
		"done": [
			["letter", {"ko": "내가 달을 보지는 못하겠지. 대신 별 아래 첫 역에 닿을 너를 위해 빈 왕복 차표 한 장을 넣어 둔다. 잘 다녀오너라.", "en": "I will never see the Moon myself. I tucked a blank return ticket inside for whoever builds the first station under the stars."}],
			["maya", {"ko": "답장 봉투에 지구행 첫 기차표와 아이들이 그린 기차 그림을 같이 넣었어요. 이제 정말로 한 바퀴가 이어졌네요.", "en": "We slipped a first-class ticket home and a child's train drawing into the reply. Now the circle is truly whole."}]
		]
	}
]


static func find(id: String) -> Dictionary:
	for m: Dictionary in MISSIONS:
		if m["id"] == id:
			return m
	return {}
