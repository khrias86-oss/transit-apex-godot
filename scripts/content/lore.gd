class_name Lore
extends RefCounted

# 수집첩 이야기 글. Album.all()의 모든 id에 한국어(45~90자)와 영어 설명을 담는다.

const TEXT: Dictionary = {
	# ===== 차량 (27) =====
	"vehicle/rail_steam_1": {
		"ko": "겨울이면 보일러 옆자리가 제일 비싸다. 화부 임 씨는 삽으로 달걀을 부쳐 먹었다.",
		"en": "In winter the seat beside the boiler costs the most. Fireman Im used to fry eggs on his shovel."
	},
	"vehicle/rail_diesel_1": {
		"ko": "시동을 걸면 역전 찻집 유리컵이 먼저 떤다. 정비사들은 이 묵직한 진동으로 하루를 연다.",
		"en": "When it starts, the teacups across the square rattle first. Mechanics begin their day by that low rumble."
	},
	"vehicle/rail_electric_2": {
		"ko": "가선에서 파란 불꽃이 튈 때마다 신입 기관사가 움찔한다. 매연이 사라지자 흰 장갑이 오래 버틴다.",
		"en": "New drivers still flinch when blue sparks jump the wire. With the soot gone, white gloves finally last."
	},
	"vehicle/rail_hsr_3": {
		"ko": "창밖 전봇대가 울타리처럼 붙어 지나간다. 승객들은 커피가 식기도 전에 종착역에 내린다.",
		"en": "Trackside poles blur into a solid fence. Passengers step off at the terminus before their coffee cools."
	},
	"vehicle/rail_ev_4": {
		"ko": "무거운 화차를 열 량이나 달고도 고갯길에서 숨을 헐떡이지 않는다. 회생 제동 소리가 제법 고요하다.",
		"en": "Even hauling ten heavy wagons up a grade, it never strains. The regenerative brakes hum almost quietly."
	},
	"vehicle/bus_city_1": {
		"ko": "비 오는 날이면 창문에 김이 서려 정류장 이름을 손으로 닦아 봤다. 벨 소리가 늘 반 박자 늦다.",
		"en": "On rainy days riders wiped mist off the glass to read the stop signs. The bell always rang half a beat late."
	},
	"vehicle/road_truck_1": {
		"ko": "언덕길에선 기어를 두 번씩 내려야 한다. 운전기사 박 씨는 짐칸 덮개 묶는 매듭만 다섯 가지를 안다.",
		"en": "Hills demand two downshifts. Driver Park knows five different knots just for tying down the canvas."
	},
	"vehicle/road_dump_1": {
		"ko": "채석장 먼지를 뒤집어써서 원래 노란색인 걸 아는 사람이 드물다. 적재함을 들어 올릴 때가 제일 통쾌하다.",
		"en": "Under quarry dust few remember it was painted yellow. Tipping the bed at the end of a run is the best part."
	},
	"vehicle/bus_city_2": {
		"ko": "출근 시간엔 문이 닫히기 전에 가방부터 안으로 밀어 넣는다. 뒷문 계단이 낮아져 어르신들이 좋아한다.",
		"en": "At rush hour bags go in before the doors close. Older riders appreciate the lower rear step."
	},
	"vehicle/road_semi_2": {
		"ko": "밤새 고속도로를 달려 새벽 시장에 닿는다. 휴게소 주차장에 나란히 선 모습이 거대한 장벽 같다.",
		"en": "It runs the highway all night to reach dawn markets. Parked in a row at rest stops, they look like a wall."
	},
	"vehicle/road_tank_2": {
		"ko": "반짝이는 둥근 통에 길가 가로수가 길쭉하게 비친다. 커브를 돌 땐 안쪽 액체가 출렁이지 않게 천천히 꺾는다.",
		"en": "Street trees stretch across its polished tank. Drivers take bends slowly so the liquid inside stays calm."
	},
	"vehicle/road_cold_3": {
		"ko": "한여름에도 짐칸 문을 열면 하얀 김이 쏟아진다. 정비사는 냉동기 소리만 듣고도 온도계 눈금을 맞힌다.",
		"en": "White mist pours out when the doors open in July. Mechanics can guess the thermometer just by the chiller hum."
	},
	"vehicle/road_dump_3": {
		"ko": "바퀴 하나가 성인 키를 훌쩍 넘는다. 운전석에 오르려면 사다리를 타야 해서 초보는 내려올 때 더 긴장한다.",
		"en": "A single tyre stands taller than a person. Climbing the ladder is easy; rookies get nervous climbing back down."
	},
	"vehicle/bus_ev_4": {
		"ko": "엔진 소리가 없어 정류장에 들어올 때 종종 손님을 놀라게 한다. 천장 충전기가 내려오는 풍경이 이제 익숙하다.",
		"en": "So quiet it still startles people at the kerb. The roof pantograph lowering to charge is now an ordinary sight."
	},
	"vehicle/road_ev_4": {
		"ko": "운전석에 사람이 없어도 차선 한가운데를 칼같이 지킨다. 정비소에선 기름때 대신 센서 렌즈를 닦는다.",
		"en": "With no driver aboard, it holds the lane to the centimetre. In the depot, crews wipe sensor lenses instead of grease."
	},
	"vehicle/sea_ferry_1": {
		"ko": "갑판 난간에 기대면 갈매기가 과자를 노리고 따라온다. 출항 고동 소리가 울리면 항구 시계보다 정확하다.",
		"en": "Gulls trail the railing hoping for snacks. Its departure horn keeps better time than the harbour clock."
	},
	"vehicle/sea_bulk_1": {
		"ko": "짐을 가득 실으면 흘수선이 물에 바짝 잠긴다. 느긋하게 미끄러지는 뱃머리가 운하의 풍경을 천천히 가른다.",
		"en": "Loaded full, its waterline sinks low. The blunt bow parts the canal water at an unhurried pace."
	},
	"vehicle/sea_container_2": {
		"ko": "알록달록한 철제 상자가 아파트 높이로 쌓인다. 선교에서 내려다보면 갑판 끝이 아득한 골목처럼 보인다.",
		"en": "Bright steel boxes stack as high as apartment blocks. From the bridge, the bow feels like the far end of a street."
	},
	"vehicle/sea_bulk_2": {
		"ko": "갑판 위 일곱 화물창이 열리면 석탄과 철광석이 산처럼 쏟아져 들어간다. 한 번 출항하면 열차 열 대 몫을 묵묵히 나른다.",
		"en": "Seven wide hatches gulp down hills of ore and grain. One slow crossing moves the work of ten freight trains."
	},
	"vehicle/sea_tanker_2": {
		"ko": "선수에서 선미까지 파이프가 끝없이 뻗어 있다. 키를 돌려도 한참 뒤에야 뱃머리가 움직일 만큼 거대한 기름 창고다.",
		"en": "Pipes run end to end across its vast deck. It is so massive the bow answers the helm long after the wheel turns."
	},
	"vehicle/sea_liner_2": {
		"ko": "층층이 불 밝힌 객실 갑판이 밤바다 위 떠다니는 도시 같다. 바다 건너 대륙까지 느긋하게 여행하는 손님으로 붐빈다.",
		"en": "Tiered lit decks glow like a floating town at night. Travelers bound across the ocean fill its promenade."
	},
	"vehicle/sea_box_2": {
		"ko": "심수 항구 크레인이 쉴 새 없이 상자를 얹는다. 대륙 사이 시세 차이를 노리는 해운사의 첫 주력선이다.",
		"en": "Deepwater gantry cranes stack boxes without pause. It is the workhorse of any carrier chasing ocean price gaps."
	},
	"vehicle/sea_car_3": {
		"ko": "거대한 상자 같은 선체 안에 완성차와 기계가 층층이 주차된다. 부두 램프가 내려오면 수백 대가 줄지어 빠져나온다.",
		"en": "Inside its tall box hull, finished vehicles park deck upon deck. When the stern ramp drops, hundreds roll ashore."
	},
	"vehicle/sea_box_3": {
		"ko": "3단계 항구의 대형 크레인이 양쪽에서 매달려야 하루 안에 짐을 다 부린다. 대양 항로의 판도를 바꾸는 덩치다.",
		"en": "Only a Level 3 port's twin cranes can turn it around quickly. Its sheer capacity reshapes intercontinental trade."
	},
	"vehicle/sea_box_4": {
		"ko": "배 한 척 값이 철도 노선 다섯 개와 맞먹는다. 선주도 계약서에 도장을 찍기 전 한참을 망설이지만, 만선으로 돌아오면 모든 고민이 사라진다.",
		"en": "One hull costs as much as five rail lines. Owners hesitate before signing, yet a single full voyage silences every doubt."
	},
	"vehicle/sea_h2_5": {
		"ko": "굴뚝에서 검은 연기 대신 맑은 수증기만 피어오른다. 갑판원들이 빨래를 널어도 그을음이 묻지 않는다며 웃는다.",
		"en": "Only clean steam rises from its funnel. Deckhands joke that laundry hung outside finally stays white."
	},
	"vehicle/air_prop_1": {
		"ko": "프로펠러가 돌기 시작하면 객실 안 대화가 자연스레 큰 소리가 된다. 구름 아래 논밭이 손에 잡힐 듯 가깝다.",
		"en": "Once the props spin up, cabin talk turns into shouting. Fields below look close enough to touch."
	},
	"vehicle/air_jet_2": {
		"ko": "구름 위로 솟아오르면 햇빛이 눈부시다. 예전엔 배로 열흘 걸리던 바다를 점심 한 끼 먹는 사이에 건넌다.",
		"en": "Sunlight blinds above the clouds. An ocean that once took ten days by ship now passes between lunch and coffee."
	},
	"vehicle/air_wide_3": {
		"ko": "이층 객실 창문 너머로 대륙의 해안선이 한눈에 펼쳐진다. 허브 공항마다 갈아타는 장거리 여객으로 좌석이 꽉 찬다.",
		"en": "Coastlines sweep beneath its upper deck windows. Hub airports feed long-haul travelers into every seat."
	},
	"vehicle/air_cargo_3": {
		"ko": "기수 문이 위로 크게 열리면 거대한 고래가 입을 벌린 듯하다. 대형 기계도 통째로 삼키고 밤하늘로 뜬다.",
		"en": "With its nose door raised, it looks like a yawning whale. It swallows whole machines and lifts into the night."
	},
	"vehicle/air_express_4": {
		"ko": "반도체와 바이오의약품을 영하의 특수 용기에 담아 밤사이 대륙을 건넌다. 무게보다 시간이 돈인 화물의 전용기다.",
		"en": "It flies chips and cold-chain pharma overnight across oceans. Built for cargo where every hour counts more than weight."
	},
	"vehicle/air_drone_5": {
		"ko": "활주로 없이 제자리에서 떠올라 도심 옥상에 사뿐히 내려앉는다. 관제사들은 잠자리 떼 같다고 부른다.",
		"en": "It lifts straight up without a runway and settles softly on rooftops. Controllers call them dragonflies."
	},
	"vehicle/space_tram_5": {
		"ko": "먼지가 틈새로 들어오지 않게 문마다 이중 밀폐 장치를 달았다. 창밖 까만 하늘 아래 지구가 동그랗게 뜬다.",
		"en": "Double seals guard every door against fine dust. Outside the glass, Earth hangs round against a black sky."
	},
	"vehicle/space_rover_5": {
		"ko": "바퀴 여섯 개가 울퉁불퉁한 크레이터 비탈을 묵묵히 기어오른다. 모래 폭풍이 불면 차 안에서 카드놀이를 한다.",
		"en": "Six wheels grind steadily up crater rims. When dust storms roll in, the crew deals cards inside the cab."
	},
	"vehicle/space_hopper_5": {
		"ko": "짧게 불꽃을 뿜고 포물선을 그리며 다음 기지로 건너뛴다. 착륙 다리가 닿을 때 먼지 기둥이 한참 떠다닌다.",
		"en": "A brief burn arcs it over to the next base. When the legs touch down, the dust hangs in slow motion."
	},
	"vehicle/hyper_pod_5": {
		"ko": "공기를 뺀 관 속을 달려 소음도 흔들림도 없다. 승객들이 창문 없는 벽에 기대어 어느새 잠이 든다.",
		"en": "Inside the airless tube there is neither noise nor sway. Leaning against windowless walls, riders soon fall asleep."
	},

	# ===== 화물 (32) =====
	"cargo/passengers": {
		"ko": "출근하는 직장인부터 첫 여행을 떠나는 아이까지 표정이 제각각이다. 제시간에 도착하면 다음에도 또 탄다.",
		"en": "Commuters and first-time travellers share the same platform. Arrive on time and they will ride again."
	},
	"cargo/mail": {
		"ko": "소포와 편지 자루에는 기다리는 사람의 마음이 담겼다. 날씨가 궂어도 우편차만은 정시에 역을 떠난다.",
		"en": "Mailbags carry news someone is waiting for. Whatever the weather, the post van leaves on schedule."
	},
	"cargo/coal": {
		"ko": "제철소 용광로와 발전소 보일러가 하루도 쉬지 않고 삼키는 검은 연료다. 호퍼차에 수북이 쌓아 나른다.",
		"en": "Black fuel fed non-stop into blast furnaces and boilers. It travels heaped high in open hopper wagons."
	},
	"cargo/iron": {
		"ko": "산에서 캐낸 붉은 돌덩이가 제철소를 거쳐 선로와 다리가 된다. 보기보다 훨씬 무거워 기관차가 힘을 쓴다.",
		"en": "Red rock dug from the hills becomes rails and bridges at the mill. Far heavier than it looks, it tests every engine."
	},
	"cargo/timber": {
		"ko": "갓 베어낸 통나무에서 송진 냄새가 진하게 풍긴다. 제지 공장과 가구 작업장이 늘 목재 열차를 기다린다.",
		"en": "Freshly felled logs smell sharply of resin. Paper mills and furniture shops are always waiting on the next load."
	},
	"cargo/steel": {
		"ko": "길고 무거운 철판과 빔이 도시의 뼈대와 새 기계를 만든다. 평판차에 단단히 묶지 않으면 커브가 아찔하다.",
		"en": "Heavy beams and plates form the bones of cities and machines. Lash them poorly and every curve turns tense."
	},
	"cargo/goods": {
		"ko": "신발, 냄비, 라디오처럼 상점 진열대를 채우는 온갖 생활용품이다. 도시에 풀리면 거리 활기가 금세 살아난다.",
		"en": "Shoes, pots, radios—everything that fills shop shelves. When crates arrive, high streets come alive."
	},
	"cargo/grain": {
		"ko": "황금빛 들판에서 거둔 곡식이 빵집과 목장으로 흩어진다. 비에 젖지 않게 덮개 달린 화차로 정성껏 실어 나른다.",
		"en": "Harvested from golden fields, grain heads to bakeries and ranches. Covered wagons keep the rain away."
	},
	"cargo/livestock": {
		"ko": "목장에서 자란 가축을 식품 공장으로 옮긴다. 오래 기다리면 지치기 쉬워 다른 화물보다 먼저 길을 터 준다.",
		"en": "Cattle travel from ranches to food plants. Delays wear them out, so dispatchers clear the line ahead."
	},
	"cargo/food": {
		"ko": "갓 구운 빵과 신선한 식재료가 아침 식탁을 향해 달린다. 조금만 늦어도 값이 떨어져 시간표가 생명이다.",
		"en": "Fresh bread and produce race toward morning tables. Even a small delay ruins value, so the timetable rules."
	},
	"cargo/stone": {
		"ko": "채석장에서 부순 돌과 모래가 도로 바닥과 시멘트 원료로 쓰인다. 값싸고 흔하지만 없으면 공사가 멈춘다.",
		"en": "Crushed rock and sand build roadbeds and feed cement kilns. Cheap and plain, yet every site stalls without them."
	},
	"cargo/cement": {
		"ko": "물과 섞으면 단단한 바위가 되는 회색 가루다. 도시가 위로 뻗어 나갈수록 시멘트 포대 주문이 끝없이 늘어난다.",
		"en": "Grey powder that turns to rock with water. The taller a city climbs, the faster cement orders pile up."
	},
	"cargo/paper": {
		"ko": "조간신문부터 포장 상자까지 도시 곳곳이 종이를 찾는다. 커다란 두루마리 하나가 소형차만큼 묵직하다.",
		"en": "From morning newspapers to shipping cartons, cities devour paper. A single jumbo roll weighs as much as a car."
	},
	"cargo/glass": {
		"ko": "고층 건물 창문과 자동차 앞유리가 되는 투명한 판이다. 급정거 한 번이면 화물칸이 반짝이는 모래밭이 된다.",
		"en": "Clear sheets destined for towers and windscreens. One hard brake turns the whole load into glittering sand."
	},
	"cargo/machinery": {
		"ko": "공장 설비와 건설 중장비에 들어가는 정밀한 쇠붙이 덩어리다. 한 번 옮길 때마다 크레인 기사가 진땀을 뺀다.",
		"en": "Precision steel assemblies for factories and sites. Every lift leaves the crane operator wiping their brow."
	},
	"cargo/plastics": {
		"ko": "정유소에서 뽑아낸 가벼운 알갱이가 온갖 생활용품과 부품으로 변신한다. 무게에 비해 부피가 커서 차가 금방 찬다.",
		"en": "Light pellets from the refinery become everyday parts. Bulky for their weight, they fill a trailer fast."
	},
	"cargo/crude_oil": {
		"ko": "바다와 땅 밑에서 퍼 올린 검고 끈적한 원액이다. 정유소를 거치기 전까지는 그저 묵직한 탱크 속 짐일 뿐이다.",
		"en": "Thick black crude pumped from beneath land and sea. Until it reaches a refinery, it is just heavy tank cargo."
	},
	"cargo/fuel": {
		"ko": "트럭과 비행기, 발전소를 움직이는 맑은 기름이다. 주유소 탱크가 바닥나기 전에 탱크로리가 부지런히 채워 넣는다.",
		"en": "Refined fuel keeps trucks, jets and generators running. Tankers hurry to top up depots before pumps run dry."
	},
	"cargo/containers": {
		"ko": "규격이 똑같은 철제 상자 안에 무엇이 들었는지는 송장만 안다. 배에서 기차로, 기차에서 트럭으로 삼 분이면 옮겨 탄다.",
		"en": "Only the manifest knows what sits inside each standard steel box. Ship to train to truck takes three minutes."
	},
	"cargo/silicon": {
		"ko": "거울처럼 매끈하게 깎은 원판에 먼지 한 톨도 허락되지 않는다. 반도체 팹으로 가는 길은 진동부터 신경 쓴다.",
		"en": "Mirror-smooth wafers cannot tolerate a speck of dust. Drivers watch every bump on the road to the fab."
	},
	"cargo/semiconductors": {
		"ko": "손톱만 한 조각이 석탄 한 량보다 비싸다. 조립 공장이 멈추지 않게 비행기와 급행열차가 바쁘게 실어 나른다.",
		"en": "A fingernail-sized chip worth more than a wagon of coal. Jets and express trains rush them to assembly lines."
	},
	"cargo/pharma": {
		"ko": "병원과 약국으로 가는 냉장 의약품이다. 온도가 조금만 올라가도 쓸 수 없어 냉동차 기사들이 눈을 떼지 못한다.",
		"en": "Chilled medicine bound for clinics and hospitals. A slight rise in temperature spoils it, so drivers watch the gauge."
	},
	"cargo/ecommerce": {
		"ko": "어젯밤 주문한 물건이 오늘 현관 앞에 놓여야 한다. 크기도 모양도 제각각인 상자들이 밤새 분류장을 달린다.",
		"en": "Orders placed last night must reach doorsteps today. Boxes of every shape race through sorting hubs all night."
	},
	"cargo/lithium": {
		"ko": "소금밭과 바위에서 얻은 하얀 광물이 배터리 공장으로 향한다. 전기로 달리는 시대가 열리며 몸값이 훌쩍 뛰었다.",
		"en": "White mineral from salt flats and rock heads to battery plants. The electric shift sent its value soaring."
	},
	"cargo/batteries": {
		"ko": "전기차 바닥을 채우는 묵직한 에너지 덩어리다. 충격을 받으면 위험해서 포장 상자마다 경고 표지가 빼곡하다.",
		"en": "Dense power packs built for electric cars. Sensitive to shock, every crate is plastered with warning labels."
	},
	"cargo/evs": {
		"ko": "배기관이 사라진 매끈한 새 차들이 전시장으로 향한다. 탁송차에 나란히 실린 모습이 미래의 도로를 닮았다.",
		"en": "Sleek new cars without tailpipes roll toward showrooms. Stacked on carriers, they look like tomorrow's traffic."
	},
	"cargo/ice": {
		"ko": "달과 화성의 그늘진 구덩이에서 캐낸 귀한 얼음 덩어리다. 녹이면 식수가 되고 분해하면 숨 쉴 산소가 된다.",
		"en": "Precious ice mined from shadowed craters. Melted it becomes drinking water; split, it becomes breathable air."
	},
	"cargo/regolith": {
		"ko": "달과 화성 땅을 덮은 곱고 거친 먼지 흙이다. 구워서 벽돌을 찍어 내면 기지 벽과 방사선 차폐막이 된다.",
		"en": "Fine, gritty dust covering lunar and Martian ground. Baked into bricks, it shields bases from radiation."
	},
	"cargo/oxygen": {
		"ko": "우주 기지 사람들이 매 순간 들이마시는 생명줄이다. 산소 탱크가 들어오는 날이면 기지 안 공기가 유난히 상쾌하다.",
		"en": "The lifeline every off-world colony breathes. When oxygen tanks arrive, the whole habitat feels lighter."
	},
	"cargo/habitat": {
		"ko": "조립장에서 갓 나온 둥근 거주 동이다. 기지에 내려놓고 통로만 이으면 그날 밤부터 새 주민이 발을 뻗고 잔다.",
		"en": "Fresh cylindrical quarters straight from the yard. Bolt one to the airlock and new settlers sleep there that night."
	},
	"cargo/helium3": {
		"ko": "월면토에서 겨우 한 줌씩 걸러내는 귀한 에너지원이다. 작은 용기 하나가 지구 발전소 한 달치를 감당한다.",
		"en": "Sifted by the handful from lunar dust. One small canister can keep an Earth power station humming for a month."
	},
	"cargo/hydrogen": {
		"ko": "태우면 물만 남는 깨끗한 기체 연료다. 배와 발전소가 굴뚝을 없애려고 그린수소 탱크를 애타게 기다린다.",
		"en": "Clean gas fuel that leaves only water behind. Ships and power plants queue for it to retire their chimneys."
	},

	# ===== 도시 (24) =====
	"town/New York": {
		"ko": "밤에도 불이 꺼지지 않는 마천루 사이로 지하철 진동이 발바닥에 전해진다. 누구나 걸음이 반 박자 빠르다.",
		"en": "Subways rumble beneath towers that never switch off. Everyone on the pavement walks half a beat faster."
	},
	"town/Tokyo": {
		"ko": "초 단위로 맞춰진 열차 시간표가 도시의 심장처럼 뛴다. 골목 안 작은 식당에서 국물 냄새가 밤늦도록 흐른다.",
		"en": "Trains keep time to the second like the city's pulse. Down narrow alleys, broth simmers late into the night."
	},
	"town/London": {
		"ko": "비 온 뒤 젖은 벽돌 위로 붉은 이층 버스가 미끄러진다. 우산을 접고 역으로 뛰어드는 풍경이 사계절 같다.",
		"en": "Red double-deckers glide past rain-darkened brick. Folding umbrellas at the station door is a year-round habit."
	},
	"town/Zurich": {
		"ko": "호숫가 시계탑 종소리에 맞춰 전차가 조용히 멈춰 선다. 창밖으로 보이는 눈 덮인 산봉우리가 엽서 같다.",
		"en": "Trams glide to a halt with the lakeside clock tower. Snow-dusted peaks frame the streets like a postcard."
	},
	"town/Singapore": {
		"ko": "유리 빌딩 틈마다 짙은 초록 나무가 우거져 있다. 항구 너머로 밤새 불을 밝힌 컨테이너선들이 수평선을 채운다.",
		"en": "Lush greenery weaves between glass towers. Out in the strait, lit container ships line the horizon all night."
	},
	"town/Rotterdam": {
		"ko": "거대한 항만 크레인이 강물 위로 길게 그림자를 드리운다. 바다에서 들어온 화물이 쉴 새 없이 대륙으로 퍼진다.",
		"en": "Giant cranes cast long shadows over the river. Cargo off the sea fans out across the continent without pause."
	},
	"town/San Francisco": {
		"ko": "바다 안개가 언덕을 넘어오면 종을 울리는 전차가 천천히 오른다. 만 건너 붉은 다리가 구름 사이로 얼굴을 내민다.",
		"en": "Sea fog spills over steep hills while clanging trams climb. Across the bay, a red bridge peeks through the cloud."
	},
	"town/Munich": {
		"ko": "광장 시계 인형이 춤을 추면 사람들이 잠시 걸음을 멈춘다. 정갈한 철길 너머로 알프스 바람이 불어온다.",
		"en": "Crowds pause when the square's clock figures dance. Crisp Alpine air drifts down past tidy rail yards."
	},
	"town/Sydney": {
		"ko": "항구를 가로지르는 페리 뒤로 하얀 물보라가 부서진다. 햇살이 따가운 오후엔 부두 계단에 앉아 바다를 본다.",
		"en": "White spray trails ferries crossing the bright harbour. On warm afternoons locals sit on wharf steps watching sails."
	},
	"town/Dubai": {
		"ko": "사막 모래 위에 솟은 유리 첨탑이 석양을 받아 황금빛으로 빛난다. 한낮의 열기를 피해 실내 통로가 끝없이 이어진다.",
		"en": "Glass spires rise from desert sand and glow gold at dusk. Cooled walkways stretch on to escape the midday heat."
	},
	"town/Milan": {
		"ko": "오래된 돌바닥 위로 노란 노면 전차가 딸랑거리며 지난다. 쇼윈도마다 새 계절 옷감이 가장 먼저 걸린다.",
		"en": "Yellow trams rattle over worn cobblestones. Shop windows hang the next season's fabrics before anyone else."
	},
	"town/Montreal": {
		"ko": "눈이 허리까지 쌓이는 겨울에도 지하 상가 거리는 봄날처럼 붐빈다. 강바람에 실려 오는 갓 구운 베이글 냄새가 일품이다.",
		"en": "Even when snow piles waist-high, underground malls buzz like spring. River breezes carry the scent of fresh bagels."
	},
	"town/Tranquility": {
		"ko": "인류가 달에 처음 남긴 발자국 옆으로 아담한 돔이 들어섰다. 관광객들이 일부러 느릿하게 걸어 보곤 한다.",
		"en": "A modest dome stands beside humanity's first lunar footprints. Visitors still like to bounce along in slow steps."
	},
	"town/Tycho Rim": {
		"ko": "거대한 분화구 가장자리에 매달린 전망 기지다. 해가 낮게 깔리면 긴 그림자가 계곡 바닥까지 칼처럼 뻗는다.",
		"en": "An outlook perched on a vast crater rim. At low sun, razor-sharp shadows stretch clear across the floor below."
	},
	"town/Aitken": {
		"ko": "달 남쪽 깊은 분지에 자리 잡은 광산 마을이다. 햇빛이 귀해 작업등 불빛이 밤낮없이 분화구 벽을 비춘다.",
		"en": "A mining town tucked inside a deep southern basin. Sunlight is rare, so floodlights paint the walls round the clock."
	},
	"town/Copernicus": {
		"ko": "사방으로 뻗은 밝은 먼지 줄무늬가 하늘에서도 눈에 띈다. 달의 중앙역 역할을 맡아 늘 화물차가 붐빈다.",
		"en": "Bright dust rays fan out across the plains. Acting as the Moon's central junction, its yards never sit empty."
	},
	"town/Serenity": {
		"ko": "이름처럼 평온한 평원 한가운데 유리 온실이 늘어서 있다. 주민들은 저녁마다 돔 천장으로 지구를 올려다본다.",
		"en": "Glass greenhouses line a quiet plain worthy of its name. Each evening residents look up through the dome at Earth."
	},
	"town/Hadley": {
		"ko": "구불구불한 협곡 옆에 세운 탐사 거점이다. 로버 기사들은 이곳 좁은 절벽 길을 통과해야 진짜 베테랑이라 부른다.",
		"en": "An outpost beside a winding canyon. Rover drivers say you are not a veteran until you have run its cliff road."
	},
	"town/Mare Crisium": {
		"ko": "산맥으로 둘러싸인 둥근 분지 안의 고요한 정착지다. 바깥과 통하는 고갯길에 화물 열차가 오르내린다.",
		"en": "A quiet settlement ringed by mountains inside a round basin. Freight trains climb the pass linking it to the outside."
	},
	"town/Shackleton": {
		"ko": "영원히 해가 들지 않는 구덩이에서 얼음을 캐고, 능선 위에선 쉴 새 없이 태양광을 모은다. 극과 극이 맞닿은 곳이다.",
		"en": "Ice is mined from eternal shadow while ridges above drink constant sun. Extremes sit just a short walk apart."
	},
	"town/Clavius": {
		"ko": "거대한 분화구 바닥에 여러 돔을 통로로 이은 대도시다. 아이들이 낮은 중력을 이용해 복도에서 높이뛰기를 한다.",
		"en": "Tunnels link a cluster of domes across a huge crater floor. Kids use the low gravity for long-jump contests."
	},
	"town/Kepler Dome": {
		"ko": "별을 관측하기 좋아 천문학자들이 먼저 자리를 잡았다. 이제는 우주선 환승객들이 커피를 마시며 쉬어 가는 쉼터다.",
		"en": "Astronomers settled here first for the clear views. Now transit passengers stop by for coffee between hops."
	},
	"town/Plato": {
		"ko": "매끈하고 어두운 현무암 평원 위에 궤도가 곧게 뻗어 있다. 달에서 가장 빠른 열차 시험 주행이 여기서 열린다.",
		"en": "Tracks run dead straight across smooth dark basalt. The Moon's fastest train trials are held on this flat floor."
	},
	"town/Daedalus": {
		"ko": "지구의 전파가 닿지 않는 달 뒷면의 고요한 기지다. 잡음이 전혀 없어 전파 망원경이 하늘 끝을 엿듣는다.",
		"en": "A hushed base on the far side, shielded from Earth's radio chatter. Huge dishes listen to the edge of the sky."
	},

	# ===== 공장 (31) =====
	"plant/coal_mine": {
		"ko": "갱도 입구에서 찬 바람과 함께 눅눅한 탄내와 쇠 냄새가 밀려 나온다. 광차 바퀴 구르는 소리가 산울림처럼 퍼진다.",
		"en": "Cool air carries damp coal dust and iron out of the shaft. Ore carts clatter with an echo that fills the valley."
	},
	"plant/iron_mine": {
		"ko": "붉은 돌가루가 신발 밑창에 달라붙고 발파 소리가 이따금 산을 울린다. 거대한 파쇄기가 바위를 씹어 삼킨다.",
		"en": "Red grit clings to boot soles and blasts rattle the ridge. Giant crushers chew rock into ore all day."
	},
	"plant/forest_camp": {
		"ko": "전기톱 소리가 멎으면 상쾌한 나무 향기와 새소리가 돌아온다. 톱밥이 눈처럼 쌓인 마당에 통나무가 가지런하다.",
		"en": "When the saws pause, pine scent and birdsong return. Logs lie stacked in yards ankle-deep in sawdust."
	},
	"plant/steel_mill": {
		"ko": "용광로 열기가 백 미터 밖에서도 얼굴을 데운다. 쇳물이 쏟아질 때마다 웅웅거리는 소리가 땅속까지 울린다.",
		"en": "Furnace heat warms your face from a hundred metres away. Whenever molten iron pours, the ground hums."
	},
	"plant/goods_factory": {
		"ko": "컨베이어 벨트가 일정한 박자로 돌아가고 포장 테이프 뜯는 소리가 끊이지 않는다. 갓 칠한 페인트 냄새가 살짝 돈다.",
		"en": "Conveyors tick in steady rhythm while packing tape rips non-stop. A faint tang of fresh paint hangs in the air."
	},
	"plant/farm": {
		"ko": "트랙터 엔진 소리가 들판을 천천히 가로지른다. 수확 철이면 구수한 짚 냄새가 마을 어귀까지 퍼진다.",
		"en": "Tractors drone slowly across wide fields. At harvest, the warm smell of dry straw drifts all the way to town."
	},
	"plant/livestock": {
		"ko": "이른 아침 여물 주는 시간에 맞춰 울음소리가 합창처럼 울린다. 건초 냄새와 흙냄새가 섞인 바람이 울타리를 넘는다.",
		"en": "Morning feeding brings a chorus from the pens. Wind carries the mix of dry hay and warm earth past the fence."
	},
	"plant/food_plant": {
		"ko": "담장 너머로 고소한 빵 굽는 냄새가 흘러나와 지나가는 기관사 배를 울린다. 증기솥에서 하얀 김이 쉼 없이 솟는다.",
		"en": "Fresh-baked aromas drift over the wall and make passing drivers hungry. White steam rises steadily from the kettles."
	},
	"plant/quarry": {
		"ko": "돌 깨는 기계 소리가 계곡을 가득 채우고 하얀 석분이 바람에 날린다. 계단처럼 깎인 절벽이 거대한 극장 같다.",
		"en": "Stone breakers fill the gorge with noise and chalky dust. Stepped cliff faces look like an amphitheatre."
	},
	"plant/cement_plant": {
		"ko": "거대한 회전 가마가 천천히 돌며 묵직한 쇠 소리를 낸다. 마당의 풀잎마다 얇은 회색 가루가 내려앉아 있다.",
		"en": "A massive rotary kiln turns with a deep metallic groan. Every blade of grass in the yard wears a grey coat."
	},
	"plant/paper_mill": {
		"ko": "젖은 나무 펄프 특유의 쌉싸름한 냄새가 공장 둘레를 감싼다. 거대한 롤러가 젖은 종이를 순식간에 말려 뽑아낸다.",
		"en": "A sharp tang of wet wood pulp surrounds the mill. Huge rollers press and dry miles of paper in a blur."
	},
	"plant/glass_works": {
		"ko": "가마 안에서 주황빛 액체가 조용히 일렁인다. 완성된 유리판이 식어 갈 때 이따금 맑고 가는 쇳소리가 난다.",
		"en": "Orange liquid glows quietly inside the furnace. As sheets cool, a thin, clear chime rings out now and then."
	},
	"plant/machine_works": {
		"ko": "절삭유 냄새와 쇠 깎는 날카로운 소리가 작업장을 채운다. 바닥에 떨어진 쇠부스러기가 은빛 곱슬머리 같다.",
		"en": "Cutting oil and the shriek of lathes fill the hall. Metal shavings curl across the floor like silver ribbons."
	},
	"plant/oil_rig": {
		"ko": "파도가 철제 다리를 때릴 때마다 짠 물보라와 기름 냄새가 섞인다. 밤이면 굴뚝 끝 불꽃이 바다를 붉게 비춘다.",
		"en": "Waves slap steel legs, mixing salt spray with crude. At night the flare stack paints the dark water orange."
	},
	"plant/refinery": {
		"ko": "수많은 파이프가 얽힌 탑에서 낮은 쉬익 소리가 밤낮없이 새어 나온다. 밤하늘 아래 켜진 수천 개 전구가 우주선 같다.",
		"en": "Tangled pipe towers hiss softly day and night. Lit by thousands of bulbs after dark, it looks like a starship."
	},
	"plant/container_hub": {
		"ko": "크레인이 상자를 내려놓을 때마다 둔탁한 쇳소리가 부두를 울린다. 바닷바람에 디젤 냄새와 짠내가 함께 실려 온다.",
		"en": "Each container lands with a heavy metallic thud. Sea wind carries diesel fumes and salt across the stacked lanes."
	},
	"plant/silicon_quarry": {
		"ko": "하얀 석영 모래를 녹이는 전기로가 낮은 웅웅거림을 낸다. 겉은 평범한 산골 공장인데 안은 실험실처럼 깔끔하다.",
		"en": "Arc furnaces hum softly as they melt white quartz sand. Plain on the outside, the interior looks like a lab."
	},
	"plant/semi_fab": {
		"ko": "바깥은 조용하지만 안에서는 공기 청정기가 쉴 새 없이 돌아간다. 작업복을 입은 기술자들이 우주인처럼 걸어 다닌다.",
		"en": "Quiet outside, while air scrubbers run non-stop within. Suited technicians walk the cleanroom like astronauts."
	},
	"plant/biolab": {
		"ko": "은은한 소독약 냄새와 냉장 설비의 고른 소음이 복도를 채운다. 유리창 너머로 하얀 가운들이 바쁘게 오간다.",
		"en": "A faint antiseptic scent and steady chillers fill the halls. Behind glass walls, white coats move briskly."
	},
	"plant/fulfillment": {
		"ko": "바코드 찍는 삐빅 소리와 분류 로봇 바퀴 소리가 빗소리처럼 쏟아진다. 트럭 수십 대가 꼬리를 물고 드나든다.",
		"en": "Barcode beeps and sorting bots pour like steady rain. Dozens of trucks nose into the bays one after another."
	},
	"plant/lithium_mine": {
		"ko": "넓은 증발 연못이 햇빛에 따라 옥빛과 하늘빛으로 변한다. 바람이 불면 소금기 머금은 마른 냄새가 코끝을 스친다.",
		"en": "Wide evaporation ponds shift from jade to sky blue. Dry, salty air brushes your face whenever the wind rises."
	},
	"plant/gigafactory": {
		"ko": "거대한 건물 안에서 로봇 팔들이 소리 없이 춤을 춘다. 먼지와 습기를 잡으려 공기가 늘 바싹 말라 있다.",
		"en": "Inside the vast hall, robot arms dance in near silence. The air is kept bone-dry to guard every cell."
	},
	"plant/ev_plant": {
		"ko": "용접 불꽃이 잠깐씩 번쩍일 뿐 옛날 자동차 공장보다 훨씬 조용하다. 새 타이어 고무 냄새가 출고장을 채운다.",
		"en": "Welding sparks flash briefly, yet it is far quieter than old plants. Fresh rubber scent fills the shipping bay."
	},
	"plant/ice_mine": {
		"ko": "드릴이 얼어붙은 땅을 파고드는 진동이 우주복 장화를 타고 올라온다. 진공이라 소리 대신 손끝 떨림으로 일을 안다.",
		"en": "Drills biting frozen ground send tremors up through space boots. In vacuum, you feel the work instead of hearing it."
	},
	"plant/regolith_mine": {
		"ko": "굴착기가 흙을 퍼 올리면 먼지가 깃털처럼 천천히 떨어져 내린다. 에어록에 들어설 때마다 화약 비슷한 냄새가 난다.",
		"en": "Excavated dust drifts down slowly like feathers. Stepping back into the airlock always brings a faint gunpowder smell."
	},
	"plant/oxygen_plant": {
		"ko": "전해조가 돌아가는 낮은 진동과 냉각 파이프의 딸깍거림이 들린다. 창고에 들어오면 유난히 맑고 찬 공기가 반긴다.",
		"en": "Electrolyzers hum low while cooling pipes tick. Inside the depot, the air feels crisp and unusually clean."
	},
	"plant/moon_foundry": {
		"ko": "거대한 거울이 햇빛을 한 점에 모아 흙에서 쇠를 녹여 낸다. 불꽃도 연기도 없이 조용히 쇳물이 차오른다.",
		"en": "Giant mirrors focus sunlight to smelt iron from dust. With neither flame nor smoke, molten metal quietly pools."
	},
	"plant/habitat_yard": {
		"ko": "원통형 벽체를 맞추는 볼트 조임 소리가 작업 돔 안에 울린다. 밀폐 검사 때 뿜는 공기가 휘파람처럼 새어 나온다.",
		"en": "Wrenches echo inside the dome as hull rings bolt together. Pressure checks whistle softly through the test valves."
	},
	"plant/hydroponics": {
		"ko": "분홍빛 조명 아래 물 흐르는 소리와 싱그러운 풀 냄새가 가득하다. 우주 기지에서 가장 인기 있는 산책 코스다.",
		"en": "Under pink grow-lights, water trickles through fresh greenery. It is everyone's favourite walk on the base."
	},
	"plant/helium_works": {
		"ko": "수천 톤의 흙을 데워 기체를 모으는 거대한 체 같다. 밤낮없이 돌아가는 압축기 소리가 기지 바닥을 미세하게 울린다.",
		"en": "A giant sieve heating tonnes of dust for a trace of gas. Compressors thrum faintly through the station floor."
	},
	"plant/hydrogen_plant": {
		"ko": "바닷물을 끌어 올려 전기로 쪼개는 맑은 기계음이 들린다. 굴뚝이 없어 처음 온 사람은 정수장인 줄 착각한다.",
		"en": "Clean pumps hum as electricity splits seawater. With no smokestacks, first-time visitors mistake it for a waterworks."
	},

	# ===== 땅 (8) =====
	"land/balanced": {
		"ko": "들판 흙이 발밑에서 적당히 쿠션처럼 받아 준다. 완만한 언덕을 넘으면 강물 소리와 기적 소리가 함께 들린다.",
		"en": "Soft meadow earth gives gently underfoot. Crest a mild hill and you hear river water alongside train whistles."
	},
	"land/archipelago": {
		"ko": "몇 걸음만 걸어도 젖은 모래와 짠 바닷바람이 발목을 감싼다. 섬 끝자락에 서면 건너편 섬 등대가 손을 흔든다.",
		"en": "A few steps bring wet sand and salty breeze around your ankles. At the shore, the next island's lighthouse winks."
	},
	"land/highland": {
		"ko": "자갈 밟히는 소리가 맑고 공기가 차서 숨이 금방 턱까지 찬다. 고개 마루에 오르면 구름이 발 아래 걸린다.",
		"en": "Gravel crunches in thin, cold air that soon leaves you breathless. At the pass, clouds drift beneath your boots."
	},
	"land/desert": {
		"ko": "발을 디딜 때마다 뜨거운 모래가 신발 속으로 스며든다. 지평선이 아지랑이처럼 흔들려 먼 역이 물 위에 뜬 듯하다.",
		"en": "Warm sand slips into your shoes with every step. Heat haze makes distant stations float like mirages."
	},
	"land/arctic": {
		"ko": "단단히 얼어붙은 눈이 뽀드득 소리를 내며 발밑을 받친다. 숨을 내쉴 때마다 하얀 입김이 목도리에 서리로 맺힌다.",
		"en": "Packed snow squeaks crisp beneath your boots. Every breath turns to frost along the edge of your scarf."
	},
	"land/delta": {
		"ko": "촉촉하고 기름진 흙길이 물길을 따라 끝없이 이어진다. 조금만 걸어도 다리가 나와 발밑으로 배가 지나간다.",
		"en": "Damp, rich soil paths wind beside endless channels. Every few minutes a bridge carries you over passing boats."
	},
	"land/moon": {
		"ko": "한 걸음만 내디뎌도 몸이 붕 떠올라 성큼성큼 날아간다. 소리가 전혀 들리지 않아 발자국만 조용히 회색 흙에 찍힌다.",
		"en": "One step lifts you into a long, floating stride. In total silence, your prints press neatly into grey dust."
	},
	"land/mars": {
		"ko": "붉은 모래가 바람에 날려 장화 코를 금세 물들인다. 지구보다 가벼운 발걸음 위로 분홍빛 하늘이 낮게 깔린다.",
		"en": "Red dust blows across and soon tints your boot toes. Lighter steps carry you beneath a low, salmon-pink sky."
	}
}
