class_name GameData
extends RefCounted

# Global Metropolis City Names
const GLOBAL_TOWNS: Array[String] = [
	"New York",
	"Tokyo",
	"London",
	"Zurich",
	"Singapore",
	"Rotterdam",
	"San Francisco",
	"Munich",
	"Sydney",
	"Dubai",
	"Milan",
	"Montreal"
]

const COLONIES: Array[String] = ["Tranquility", "Tycho Rim", "Aitken", "Copernicus", "Serenity", "Hadley", "Mare Crisium", "Shackleton", "Clavius", "Kepler Dome", "Plato", "Daedalus"]

const AI_PRESETS: Array[Dictionary] = [
	{"name": "Continental Rail Group", "color": Color("#ef4444"), "persona": "rail_baron"},
	{"name": "SkyBridge Global", "color": Color("#8b5cf6"), "persona": "aero_logistics"},
	{"name": "Meridian Capital Freight", "color": Color("#f59e0b"), "persona": "apex_financier"},
	{"name": "Ironvale Transit Co.", "color": Color("#e11d48"), "persona": "rail_baron"},
	{"name": "Windcrest Air & Sea", "color": Color("#6366f1"), "persona": "aero_logistics"},
	{"name": "Cinderhill Haulage", "color": Color("#d97706"), "persona": "apex_financier"},
	{"name": "Redpine Railworks", "color": Color("#16a34a"), "persona": "rail_baron"},
	{"name": "Saltwind Carriers", "color": Color("#0891b2"), "persona": "aero_logistics"},
	{"name": "Copperline Logistics", "color": Color("#c026d3"), "persona": "apex_financier"}
]

const ERAS: Dictionary = {
	1: {"id": 1, "name": "Era 1 · Steam & Steel (1950)", "start_year": 1950, "desc": "Heavy industry, steam & diesel rail expansion across global basins."},
	2: {"id": 2, "name": "Era 2 · Oil & Containers (1975)", "start_year": 1975, "desc": "Petrochemicals, global shipping containers, and jet aviation."},
	3: {"id": 3, "name": "Era 3 · Digital & Chips (2000)", "start_year": 2000, "desc": "Semiconductor fabs, cold-chain bio-pharma, and express e-commerce."},
	4: {"id": 4, "name": "Era 4 · EV & Clean Tech (2020)", "start_year": 2020, "desc": "Carbon regulations hit coal as lithium, gigafactories & EVs boom."},
	5: {"id": 5, "name": "Era 5 · Hydrogen & Hyperloop (2035+)", "start_year": 2035, "desc": "Green hydrogen hubs, autonomous drone freight, and Mach-1 Hyperloop."}
}

const CARGOS: Dictionary = {
	"passengers": {"name": "Passengers", "ko": "여객", "price": 280, "time_sens": 0.75, "era": 1, "carbon": 0.0},
	"mail": {"name": "Mail", "ko": "우편", "price": 320, "time_sens": 0.65, "era": 1, "carbon": 0.0},
	"coal": {"name": "Coal", "ko": "석탄", "price": 260, "time_sens": 0.12, "era": 1, "carbon": 0.38},
	"iron": {"name": "Iron Ore", "ko": "철광석", "price": 290, "time_sens": 0.15, "era": 1, "carbon": 0.0},
	"timber": {"name": "Timber", "ko": "목재", "price": 250, "time_sens": 0.18, "era": 1, "carbon": 0.0},
	"steel": {"name": "Steel", "ko": "강철", "price": 420, "time_sens": 0.25, "era": 1, "carbon": 0.0},
	"goods": {"name": "Consumer Goods", "ko": "소비재", "price": 460, "time_sens": 0.45, "era": 1, "carbon": 0.0},
	"grain": {"name": "Grain", "ko": "곡물", "price": 210, "time_sens": 0.2, "era": 1, "carbon": 0.0},
	"livestock": {"name": "Livestock", "ko": "가축", "price": 300, "time_sens": 0.7, "era": 1, "carbon": 0.0},
	"food": {"name": "Food", "ko": "식료품", "price": 430, "time_sens": 0.75, "era": 1, "carbon": 0.0},
	"stone": {"name": "Stone & Sand", "ko": "석재·모래", "price": 190, "time_sens": 0.05, "era": 1, "carbon": 0.0},
	"cement": {"name": "Cement", "ko": "시멘트", "price": 300, "time_sens": 0.15, "era": 1, "carbon": 0.1},
	"paper": {"name": "Paper", "ko": "종이", "price": 380, "time_sens": 0.3, "era": 1, "carbon": 0.0},
	"glass": {"name": "Glass", "ko": "유리", "price": 450, "time_sens": 0.25, "era": 2, "carbon": 0.0},
	"machinery": {"name": "Machinery", "ko": "기계", "price": 640, "time_sens": 0.3, "era": 2, "carbon": 0.0},
	"plastics": {"name": "Plastics", "ko": "플라스틱", "price": 470, "time_sens": 0.25, "era": 2, "carbon": 0.08},
	"crude_oil": {"name": "Crude Oil", "ko": "원유", "price": 360, "time_sens": 0.15, "era": 2, "carbon": 0.22},
	"fuel": {"name": "Refined Fuel", "ko": "정제유", "price": 520, "time_sens": 0.35, "era": 2, "carbon": 0.15},
	"containers": {"name": "Containers", "ko": "컨테이너", "price": 540, "time_sens": 0.40, "era": 2, "carbon": 0.0},
	"silicon": {"name": "Silicon Wafers", "ko": "실리콘", "price": 580, "time_sens": 0.50, "era": 3, "carbon": 0.0},
	"semiconductors": {"name": "Semiconductors", "ko": "반도체", "price": 940, "time_sens": 0.90, "era": 3, "carbon": 0.0},
	"pharma": {"name": "Cold-Chain Pharma", "ko": "바이오의약", "price": 890, "time_sens": 0.95, "era": 3, "carbon": 0.0},
	"ecommerce": {"name": "Express Parcels", "ko": "이커머스", "price": 680, "time_sens": 0.85, "era": 3, "carbon": 0.0},
	"lithium": {"name": "Lithium & Rare Earth", "ko": "리튬", "price": 650, "time_sens": 0.30, "era": 4, "carbon": 0.0},
	"batteries": {"name": "EV Batteries", "ko": "EV배터리", "price": 980, "time_sens": 0.65, "era": 4, "carbon": 0.0},
	"evs": {"name": "Electric Vehicles", "ko": "전기차", "price": 1150, "time_sens": 0.60, "era": 4, "carbon": 0.0},
	"ice": {"name": "Water Ice", "ko": "얼음", "price": 240, "time_sens": 0.1, "era": 5, "carbon": 0.0, "world": "space"},
	"regolith": {"name": "Regolith", "ko": "월면토", "price": 180, "time_sens": 0.05, "era": 5, "carbon": 0.0, "world": "space"},
	"oxygen": {"name": "Oxygen", "ko": "산소", "price": 620, "time_sens": 0.7, "era": 5, "carbon": 0.0, "world": "space"},
	"habitat": {"name": "Habitat Modules", "ko": "거주 모듈", "price": 980, "time_sens": 0.3, "era": 5, "carbon": 0.0, "world": "space"},
	"helium3": {"name": "Helium-3", "ko": "헬륨-3", "price": 1450, "time_sens": 0.4, "era": 5, "carbon": 0.0, "world": "space"},
	"hydrogen": {"name": "Green Hydrogen", "ko": "그린수소", "price": 1280, "time_sens": 0.75, "era": 5, "carbon": 0.0}
}

const SPACE_ACCEPTED: Array[String] = ["passengers", "mail", "oxygen", "food", "habitat", "helium3", "ice", "machinery"]

const TOWN_ACCEPTED: Array[String] = [
	"passengers", "mail", "goods", "fuel", "containers",
	"semiconductors", "pharma", "ecommerce", "evs", "hydrogen",
	"food", "paper", "cement", "machinery"
]

const INDUSTRIES: Dictionary = {
	"coal_mine": {"place": "hill", "name": "Coal Basin Mine", "ko": "탄광", "produces": ["coal"], "accepts": [], "rate": 4.5, "val": 320000, "fund": 420000, "era": 1, "retrofits": ["lithium_mine", "hydrogen_plant"], "color": Color("#44403c")},
	"iron_mine": {"place": "hill", "name": "Iron Ore Quarry", "ko": "철광산", "produces": ["iron"], "accepts": [], "rate": 4.2, "val": 360000, "fund": 460000, "era": 1, "retrofits": ["silicon_quarry", "lithium_mine"], "color": Color("#9a3412")},
	"forest_camp": {"place": "forest", "name": "Alpine Timber Mill", "ko": "목재 단지", "produces": ["timber"], "accepts": [], "rate": 4.0, "val": 280000, "fund": 360000, "era": 1, "retrofits": [], "color": Color("#3f6212")},
	"steel_mill": {"name": "Integrated Steelworks", "ko": "제철소", "produces": ["steel"], "accepts": ["coal", "iron"], "rate": 3.8, "val": 520000, "fund": 680000, "era": 1, "retrofits": ["gigafactory", "ev_plant"], "color": Color("#475569")},
	"goods_factory": {"name": "Industrial Goods Plant", "ko": "소비재 공장", "produces": ["goods"], "accepts": ["steel", "timber", "fuel", "paper", "glass", "plastics"], "rate": 4.0, "val": 480000, "fund": 640000, "era": 1, "retrofits": ["fulfillment", "ev_plant"], "color": Color("#c2410c")},
	"farm": {"place": "farm", "name": "Prairie Farm", "ko": "농장", "produces": ["grain"], "accepts": [], "rate": 4.6, "val": 240000, "fund": 320000, "era": 1, "retrofits": ["livestock"], "color": Color("#a3812f")},
	"livestock": {"place": "farm", "name": "Cattle Ranch", "ko": "목장", "produces": ["livestock"], "accepts": ["grain"], "rate": 3.4, "val": 260000, "fund": 340000, "era": 1, "retrofits": ["farm"], "color": Color("#7c5a34")},
	"food_plant": {"place": "", "name": "Food Works", "ko": "식품 공장", "produces": ["food"], "accepts": ["grain", "livestock"], "rate": 4.0, "val": 420000, "fund": 560000, "era": 1, "retrofits": [], "color": Color("#b45309")},
	"quarry": {"place": "hill", "name": "Stone Quarry", "ko": "채석장", "produces": ["stone"], "accepts": [], "rate": 4.8, "val": 260000, "fund": 340000, "era": 1, "retrofits": [], "color": Color("#78716c")},
	"cement_plant": {"place": "", "name": "Cement Works", "ko": "시멘트 공장", "produces": ["cement"], "accepts": ["stone", "coal"], "rate": 3.8, "val": 440000, "fund": 580000, "era": 1, "retrofits": [], "color": Color("#9ca3af")},
	"paper_mill": {"place": "", "name": "Paper Mill", "ko": "제지 공장", "produces": ["paper"], "accepts": ["timber"], "rate": 3.8, "val": 400000, "fund": 540000, "era": 1, "retrofits": [], "color": Color("#65a30d")},
	"glass_works": {"place": "", "name": "Glass Works", "ko": "유리 공장", "produces": ["glass"], "accepts": ["stone", "fuel"], "rate": 3.4, "val": 520000, "fund": 680000, "era": 2, "retrofits": [], "color": Color("#0ea5e9")},
	"machine_works": {"place": "", "name": "Machine Works", "ko": "기계 공장", "produces": ["machinery"], "accepts": ["steel", "glass"], "rate": 3.2, "val": 720000, "fund": 920000, "era": 2, "retrofits": ["ev_plant"], "color": Color("#475569")},
	"oil_rig": {"place": "coast", "name": "Coastal Oil Terminal", "ko": "원유 기지", "produces": ["crude_oil"], "accepts": [], "rate": 4.6, "val": 450000, "fund": 580000, "era": 2, "retrofits": ["hydrogen_plant"], "color": Color("#1e293b")},
	"refinery": {"name": "Petrochemical Refinery", "ko": "정유소", "produces": ["fuel", "plastics"], "accepts": ["crude_oil"], "rate": 4.2, "val": 620000, "fund": 780000, "era": 2, "retrofits": ["hydrogen_plant", "biolab"], "color": Color("#991b1b")},
	"container_hub": {"place": "coast", "name": "Global Container Hub", "ko": "컨테이너 허브", "produces": ["containers"], "accepts": ["goods", "steel", "semiconductors", "machinery", "paper"], "rate": 4.4, "val": 680000, "fund": 850000, "era": 2, "retrofits": [], "color": Color("#0369a1")},
	"silicon_quarry": {"place": "hill", "name": "High-Purity Silicon Plant", "ko": "실리콘 정제소", "produces": ["silicon"], "accepts": [], "rate": 3.6, "val": 600000, "fund": 760000, "era": 3, "retrofits": [], "color": Color("#1d4ed8")},
	"semi_fab": {"name": "Semiconductor Foundry Fab", "ko": "반도체 팹", "produces": ["semiconductors"], "accepts": ["silicon", "fuel"], "rate": 3.4, "val": 1150000, "fund": 1450000, "era": 3, "retrofits": [], "color": Color("#1e40af")},
	"biolab": {"name": "Bio-Pharma Campus", "ko": "바이오 캠퍼스", "produces": ["pharma"], "accepts": ["fuel", "goods"], "rate": 3.2, "val": 960000, "fund": 1200000, "era": 3, "retrofits": [], "color": Color("#0f766e")},
	"fulfillment": {"name": "E-Commerce Mega-Hub", "ko": "풀필먼트 허브", "produces": ["ecommerce"], "accepts": ["goods", "semiconductors", "containers"], "rate": 4.8, "val": 820000, "fund": 1050000, "era": 3, "retrofits": [], "color": Color("#b45309")},
	"lithium_mine": {"place": "hill", "name": "Lithium Extraction Basin", "ko": "리튬 채굴장", "produces": ["lithium"], "accepts": [], "rate": 3.8, "val": 880000, "fund": 1100000, "era": 4, "retrofits": [], "color": Color("#047857")},
	"gigafactory": {"name": "Battery Gigafactory", "ko": "배터리 기가팩토리", "produces": ["batteries"], "accepts": ["lithium", "steel"], "rate": 3.6, "val": 1350000, "fund": 1700000, "era": 4, "retrofits": [], "color": Color("#065f46")},
	"ev_plant": {"name": "Autonomous EV Assembly", "ko": "스마트 EV 공장", "produces": ["evs"], "accepts": ["batteries", "semiconductors", "steel", "machinery", "glass"], "rate": 3.4, "val": 1650000, "fund": 2100000, "era": 4, "retrofits": [], "color": Color("#0369a1")},
	"ice_mine": {"place": "hill", "name": "Ice Mine", "ko": "얼음 광산", "produces": ["ice"], "accepts": [], "rate": 4.8, "val": 900000, "fund": 1100000, "era": 5, "world": "space", "retrofits": [], "color": Color("#9ccbe0")},
	"regolith_mine": {"place": "", "name": "Regolith Strip Mine", "ko": "월면토 채굴장", "produces": ["regolith"], "accepts": [], "rate": 5.0, "val": 820000, "fund": 1000000, "era": 5, "world": "space", "retrofits": [], "color": Color("#8f8c86")},
	"oxygen_plant": {"place": "", "name": "Oxygen Plant", "ko": "산소 공장", "produces": ["oxygen"], "accepts": ["ice"], "rate": 4.0, "val": 1300000, "fund": 1650000, "era": 5, "world": "space", "retrofits": [], "color": Color("#5fb4d6")},
	"moon_foundry": {"place": "", "name": "Solar Foundry", "ko": "태양로 제련소", "produces": ["steel", "machinery"], "accepts": ["regolith"], "rate": 3.4, "val": 1400000, "fund": 1800000, "era": 5, "world": "space", "retrofits": [], "color": Color("#c98a3a")},
	"habitat_yard": {"place": "", "name": "Habitat Yard", "ko": "거주 모듈 조립장", "produces": ["habitat"], "accepts": ["steel", "regolith", "machinery"], "rate": 3.0, "val": 1700000, "fund": 2200000, "era": 5, "world": "space", "retrofits": [], "color": Color("#d7d3c4")},
	"hydroponics": {"place": "", "name": "Hydroponic Farm", "ko": "수경 농장", "produces": ["food"], "accepts": ["ice"], "rate": 3.8, "val": 1000000, "fund": 1250000, "era": 5, "world": "space", "retrofits": [], "color": Color("#5a9b4c")},
	"helium_works": {"place": "hill", "name": "Helium-3 Extractor", "ko": "헬륨-3 추출기", "produces": ["helium3"], "accepts": ["regolith"], "rate": 2.6, "val": 2100000, "fund": 2700000, "era": 5, "world": "space", "retrofits": [], "color": Color("#8d7bd1")},
	"hydrogen_plant": {"place": "coast", "name": "Green Hydrogen Electrolyzer", "ko": "그린수소 플랜트", "produces": ["hydrogen"], "accepts": [], "rate": 4.2, "val": 1800000, "fund": 2250000, "era": 5, "retrofits": [], "color": Color("#0e7490")}
}

# speed는 한 칸 16m 기준 초당 칸 수(시속 ÷ 57.6). 비행기와 진공관은 지도에서 눈으로 좇을 수 있게 줄였다.
# 길이(미터): loco_m 앞차, car_m 달린 차 한 량. carries: 여객(pax)·화물(freight)·모두(all). look: 어떤 모형 묶음을 쓰는지.
const TILE_METERS: float = 16.0

# 덤프트럭과 탱크로리가 나르는 짐
const BULK: Array[String] = ["coal", "iron", "stone", "silicon", "lithium", "grain", "cement", "regolith", "ice"]
const LIQUID: Array[String] = ["crude_oil", "fuel", "hydrogen", "oxygen"]
# 자동차 운반선과 항공 특송이 나르는 짐(B5)
const AUTO_CARGO: Array[String] = ["evs", "machinery", "goods", "containers"]
const AIR_HIGH_CARGO: Array[String] = ["passengers", "mail", "semiconductors", "pharma", "ecommerce"]

const VEHICLES: Array[Dictionary] = [
	# RAIL
	{"id": "rail_steam_1", "name": "Highland Steamer", "mode": "rail", "era": 1, "cost": 57800, "run": 1900, "speed": 1.39, "cap": 76, "cars": 4, "cars_min": 1, "cars_max": 6, "car_m": 13.5, "loco_m": 20.5, "kw": 850, "carries": "all", "look": "steam", "max_kmh": 80, "color": Color("#23402f"), "accent": Color("#d6a94a")},
	{"id": "rail_diesel_1", "name": "Meridian Diesel", "mode": "rail", "era": 1, "cost": 94100, "run": 2600, "speed": 1.91, "cap": 100, "cars": 4, "cars_min": 1, "cars_max": 8, "car_m": 14.5, "loco_m": 17.5, "kw": 1500, "carries": "all", "look": "diesel", "max_kmh": 110, "color": Color("#8f1d1d"), "accent": Color("#e9d9a6")},
	{"id": "rail_electric_2", "name": "Voltline Electric", "mode": "rail", "era": 2, "cost": 185000, "run": 4200, "speed": 2.78, "cap": 140, "cars": 5, "cars_min": 1, "cars_max": 9, "car_m": 15.0, "loco_m": 18.0, "kw": 3600, "carries": "all", "look": "electric", "max_kmh": 160, "color": Color("#0f4c75"), "accent": Color("#dfe9ef")},
	{"id": "rail_hsr_3", "name": "Aerostream HS-3", "mode": "rail", "era": 3, "cost": 320000, "run": 6500, "speed": 5.21, "cap": 180, "cars": 5, "cars_min": 2, "cars_max": 8, "car_m": 24.5, "loco_m": 25.0, "kw": 8800, "carries": "pax", "look": "hsr", "max_kmh": 300, "color": Color("#e8ecef"), "accent": Color("#1f4fa3")},
	{"id": "rail_ev_4", "name": "Gridline Heavy Electric", "mode": "rail", "era": 4, "cost": 440000, "run": 7200, "speed": 3.47, "cap": 230, "cars": 6, "cars_min": 1, "cars_max": 10, "car_m": 15.5, "loco_m": 18.5, "kw": 6400, "carries": "all", "look": "electric", "max_kmh": 200, "color": Color("#1b6e58"), "accent": Color("#cfe8dc")},
	# ROAD
	{"id": "bus_city_1", "name": "Avenue Coach 32", "mode": "road", "era": 1, "cost": 16000, "run": 900, "speed": 0.87, "cap": 32, "cars": 1, "cars_min": 1, "cars_max": 1, "car_m": 0.0, "loco_m": 9.5, "kw": 90, "carries": "pax", "look": "bus", "max_kmh": 50, "color": Color("#b23a2e"), "accent": Color("#efe6cf")},
	{"id": "road_truck_1", "name": "Ironside Hauler", "mode": "road", "era": 1, "cost": 26000, "run": 1150, "speed": 0.95, "cap": 30, "cars": 2, "cars_min": 1, "cars_max": 1, "car_m": 0.0, "loco_m": 8.0, "kw": 110, "carries": "freight", "look": "truck", "max_kmh": 55, "color": Color("#b4551f"), "accent": Color("#f2dfc4")},
	{"id": "road_dump_1", "name": "Quarryman Dump Truck", "mode": "road", "era": 1, "cost": 30000, "run": 1250, "speed": 0.80, "cap": 44, "cars": 1, "cars_min": 1, "cars_max": 1, "car_m": 0.0, "loco_m": 8.0, "kw": 130, "carries": "bulk", "look": "truck", "max_kmh": 46, "color": Color("#c08a1e"), "accent": Color("#2b2b2b")},
	{"id": "bus_city_2", "name": "Metroline 70", "mode": "road", "era": 2, "cost": 34000, "run": 1700, "speed": 1.13, "cap": 70, "cars": 1, "cars_min": 1, "cars_max": 1, "car_m": 0.0, "loco_m": 12.0, "kw": 170, "carries": "pax", "look": "bus", "max_kmh": 65, "color": Color("#1f6f9f"), "accent": Color("#e6edf0")},
	{"id": "road_semi_2", "name": "Longhaul Semi", "mode": "road", "era": 2, "cost": 52000, "run": 2100, "speed": 1.56, "cap": 52, "cars": 2, "cars_min": 1, "cars_max": 1, "car_m": 0.0, "loco_m": 15.5, "kw": 260, "carries": "freight", "look": "truck", "max_kmh": 90, "color": Color("#1b5c86"), "accent": Color("#d7e6ee")},
	{"id": "road_tank_2", "name": "Silverline Tanker", "mode": "road", "era": 2, "cost": 58000, "run": 2200, "speed": 1.40, "cap": 62, "cars": 1, "cars_min": 1, "cars_max": 1, "car_m": 0.0, "loco_m": 10.4, "kw": 240, "carries": "liquid", "look": "truck", "max_kmh": 80, "color": Color("#a33327"), "accent": Color("#e9ecee")},
	{"id": "road_cold_3", "name": "Frostline Reefer", "mode": "road", "era": 3, "cost": 88000, "run": 2900, "speed": 1.74, "cap": 64, "cars": 2, "cars_min": 1, "cars_max": 1, "car_m": 0.0, "loco_m": 16.0, "kw": 330, "carries": "freight", "look": "truck", "max_kmh": 100, "color": Color("#1b7f78"), "accent": Color("#e2efec")},
	{"id": "road_dump_3", "name": "Titan Dump Truck", "mode": "road", "era": 3, "cost": 98000, "run": 3100, "speed": 1.30, "cap": 104, "cars": 1, "cars_min": 1, "cars_max": 1, "car_m": 0.0, "loco_m": 10.5, "kw": 420, "carries": "bulk", "look": "truck", "max_kmh": 75, "color": Color("#d08a1c"), "accent": Color("#22262a")},
	{"id": "bus_ev_4", "name": "Volt City Bus", "mode": "road", "era": 4, "cost": 72000, "run": 2100, "speed": 1.3, "cap": 96, "cars": 1, "cars_min": 1, "cars_max": 1, "car_m": 0.0, "loco_m": 18.0, "kw": 300, "carries": "pax", "look": "bus", "max_kmh": 75, "color": Color("#2a8f6d"), "accent": Color("#eef6f1")},
	{"id": "road_ev_4", "name": "Autonomous EV Semi", "mode": "road", "era": 4, "cost": 130000, "run": 2600, "speed": 1.91, "cap": 84, "cars": 2, "cars_min": 1, "cars_max": 1, "car_m": 0.0, "loco_m": 16.5, "kw": 500, "carries": "freight", "look": "truck", "max_kmh": 110, "color": Color("#2c8f70"), "accent": Color("#edf5f0")},
	# SEA (port_level: 1 연안 부두, 2 심수·크레인 항구, 3 메가 컨테이너 항구)
	{"id": "sea_ferry_1", "name": "Harbor Ferry", "mode": "sea", "era": 1, "port_level": 1, "cost": 78400, "run": 1600, "speed": 1.47, "cap": 100, "cars": 1, "cars_min": 1, "cars_max": 1, "car_m": 0.0, "loco_m": 46.0, "kw": 1200, "carries": "pax", "look": "ferry", "max_kmh": 34, "color": Color("#f1efe8"), "accent": Color("#1d4e79")},
	{"id": "sea_bulk_1", "name": "Canal Bulk Carrier", "mode": "sea", "era": 1, "port_level": 1, "cost": 106000, "run": 2100, "speed": 1.22, "cap": 150, "cars": 1, "cars_min": 1, "cars_max": 1, "car_m": 0.0, "loco_m": 78.0, "kw": 1800, "carries": "freight", "look": "ship", "max_kmh": 28, "color": Color("#3c4a57"), "accent": Color("#b5522b")},
	{"id": "sea_container_2", "name": "Titan Container Ship", "mode": "sea", "era": 2, "port_level": 1, "cost": 236000, "run": 4000, "speed": 1.81, "cap": 280, "cars": 1, "cars_min": 1, "cars_max": 1, "car_m": 0.0, "loco_m": 120.0, "kw": 9000, "carries": "freight", "look": "ship", "max_kmh": 42, "color": Color("#164a6e"), "accent": Color("#c58a2c")},
	{"id": "sea_bulk_2", "name": "Ocean Bulk 600", "mode": "sea", "era": 2, "port_level": 2, "cost": 2200000, "run": 22000, "speed": 0.96, "cap": 600, "cars": 1, "cars_min": 1, "cars_max": 1, "car_m": 0.0, "loco_m": 180.0, "kw": 12500, "carries": "bulk", "look": "ship", "max_kmh": 25, "color": Color("#4a3728"), "accent": Color("#c77b30")},
	{"id": "sea_tanker_2", "name": "Meridian Supertanker", "mode": "sea", "era": 2, "port_level": 2, "cost": 2900000, "run": 28000, "speed": 0.90, "cap": 900, "cars": 1, "cars_min": 1, "cars_max": 1, "car_m": 0.0, "loco_m": 210.0, "kw": 18000, "carries": "liquid", "look": "ship", "max_kmh": 23, "color": Color("#5c1f1a"), "accent": Color("#e0a63b")},
	{"id": "sea_liner_2", "name": "Ocean Crown Liner", "mode": "sea", "era": 2, "port_level": 2, "cost": 2600000, "run": 30000, "speed": 1.32, "cap": 800, "cars": 1, "cars_min": 1, "cars_max": 1, "car_m": 0.0, "loco_m": 190.0, "kw": 22000, "carries": "pax", "look": "ferry", "max_kmh": 38, "color": Color("#f3f1ea"), "accent": Color("#1d4e79")},
	{"id": "sea_box_2", "name": "Horizon Box 1200", "mode": "sea", "era": 2, "port_level": 2, "cost": 3600000, "run": 34000, "speed": 1.16, "cap": 1200, "cars": 1, "cars_min": 1, "cars_max": 1, "car_m": 0.0, "loco_m": 200.0, "kw": 26000, "carries": "freight", "look": "ship", "max_kmh": 32, "color": Color("#164a6e"), "accent": Color("#d98b2b")},
	{"id": "sea_car_3", "name": "Pacific Auto Carrier", "mode": "sea", "era": 3, "port_level": 2, "cost": 3900000, "run": 36000, "speed": 1.24, "cap": 1000, "cars": 1, "cars_min": 1, "cars_max": 1, "car_m": 0.0, "loco_m": 195.0, "kw": 24000, "carries": "auto", "look": "ship", "max_kmh": 34, "color": Color("#e6edf2"), "accent": Color("#1e5b88")},
	{"id": "sea_box_3", "name": "Megabox Carrier 2400", "mode": "sea", "era": 3, "port_level": 3, "cost": 5600000, "run": 52000, "speed": 1.10, "cap": 2400, "cars": 1, "cars_min": 1, "cars_max": 1, "car_m": 0.0, "loco_m": 260.0, "kw": 48000, "carries": "freight", "look": "ship", "max_kmh": 30, "color": Color("#123c5c"), "accent": Color("#e09f2d")},
	{"id": "sea_box_4", "name": "Sovereign Ultra 4800", "mode": "sea", "era": 4, "port_level": 3, "cost": 7400000, "run": 74000, "speed": 1.04, "cap": 4800, "cars": 1, "cars_min": 1, "cars_max": 1, "car_m": 0.0, "loco_m": 310.0, "kw": 68000, "carries": "freight", "look": "ship", "max_kmh": 28, "color": Color("#0e5464"), "accent": Color("#e8b848")},
	{"id": "sea_h2_5", "name": "Zero-Carbon H2 Carrier", "mode": "sea", "era": 5, "port_level": 1, "clean_fuel": true, "cost": 392000, "run": 3900, "speed": 2.42, "cap": 390, "cars": 1, "cars_min": 1, "cars_max": 1, "car_m": 0.0, "loco_m": 120.0, "kw": 12000, "carries": "freight", "look": "ship", "max_kmh": 56, "color": Color("#1c7382"), "accent": Color("#cfe9ea")},
	# AIR
	{"id": "air_prop_1", "name": "Pioneer Twin Prop", "mode": "air", "era": 1, "cost": 160000, "run": 14000, "speed": 4.6, "cap": 28, "cars": 1, "cars_min": 1, "cars_max": 1, "car_m": 0.0, "loco_m": 20.0, "kw": 1800, "carries": "pax", "look": "plane", "max_kmh": 310, "color": Color("#dfe3e6"), "accent": Color("#9b2c2c")},
	{"id": "air_jet_2", "name": "Skylark Jetliner", "mode": "air", "era": 2, "cost": 340000, "run": 30000, "speed": 6.4, "cap": 68, "cars": 1, "cars_min": 1, "cars_max": 1, "car_m": 0.0, "loco_m": 38.0, "kw": 0, "carries": "pax", "look": "plane", "max_kmh": 820, "color": Color("#f3f5f7"), "accent": Color("#1d6ea5")},
	{"id": "air_wide_3", "name": "Stratojet Widebody", "mode": "air", "era": 3, "cost": 680000, "run": 46000, "speed": 6.9, "cap": 140, "cars": 1, "cars_min": 1, "cars_max": 1, "car_m": 0.0, "loco_m": 68.0, "kw": 0, "carries": "pax", "look": "plane", "max_kmh": 910, "color": Color("#f6f8fa"), "accent": Color("#134b8a")},
	{"id": "air_cargo_3", "name": "Whaleback Freighter", "mode": "air", "era": 3, "cost": 520000, "run": 36000, "speed": 6.6, "cap": 110, "cars": 1, "cars_min": 1, "cars_max": 1, "car_m": 0.0, "loco_m": 56.0, "kw": 0, "carries": "freight", "look": "plane", "max_kmh": 860, "color": Color("#33404d"), "accent": Color("#5fa8c9")},
	{"id": "air_express_4", "name": "AeroExpress Jet", "mode": "air", "era": 4, "cost": 740000, "run": 48000, "speed": 7.4, "cap": 95, "cars": 1, "cars_min": 1, "cars_max": 1, "car_m": 0.0, "loco_m": 54.0, "kw": 0, "carries": "air_high", "look": "plane", "max_kmh": 940, "color": Color("#1e3a5f"), "accent": Color("#f0b429")},
	{"id": "air_drone_5", "name": "Hybrid VTOL Airliner", "mode": "air", "era": 5, "clean_fuel": true, "cost": 680000, "run": 44000, "speed": 7.2, "cap": 150, "cars": 1, "cars_min": 1, "cars_max": 1, "car_m": 0.0, "loco_m": 40.0, "kw": 0, "carries": "all", "look": "plane", "max_kmh": 900, "color": Color("#2b8c9e"), "accent": Color("#eef4f6")},
	# 달과 화성
	{"id": "space_tram_5", "name": "Dustline Pressure Train", "mode": "rail", "era": 5, "cost": 360000, "run": 7000, "speed": 3.6, "cap": 110, "cars": 4, "cars_min": 1, "cars_max": 8, "car_m": 16.0, "loco_m": 18.0, "kw": 4200, "carries": "all", "look": "space", "max_kmh": 210, "color": Color("#d9dde0"), "accent": Color("#e08a2c"), "world": "space"},
	{"id": "space_rover_5", "name": "Six-Wheel Hauler", "mode": "road", "era": 5, "cost": 150000, "run": 5200, "speed": 1.1, "cap": 36, "cars": 1, "cars_min": 1, "cars_max": 1, "car_m": 0.0, "loco_m": 11.0, "kw": 300, "carries": "all", "look": "rover", "max_kmh": 64, "color": Color("#e4e2da"), "accent": Color("#d2632b"), "world": "space"},
	{"id": "space_hopper_5", "name": "Suborbital Hopper", "mode": "air", "era": 5, "cost": 820000, "run": 13000, "speed": 6.0, "cap": 70, "cars": 1, "cars_min": 1, "cars_max": 1, "car_m": 0.0, "loco_m": 16.0, "kw": 0, "carries": "all", "look": "hopper", "max_kmh": 1900, "color": Color("#eceff1"), "accent": Color("#3f7fbf"), "world": "space"},
	# HYPERLOOP
	{"id": "hyper_pod_5", "name": "Vacuum Tube Mach-1 Pod", "mode": "hyperloop", "era": 5, "cost": 760000, "run": 11000, "speed": 11.5, "cap": 180, "cars": 4, "cars_min": 1, "cars_max": 4, "car_m": 12.0, "loco_m": 14.0, "kw": 0, "carries": "all", "look": "pod", "max_kmh": 1100, "color": Color("#dce9ef"), "accent": Color("#2391a8")}
]

# 빠른 길이 열리는 시대
const FAST_ERA: Dictionary = {"road": 2, "rail": 3}

const COSTS: Dictionary = {
	"rail": 6500,
	"rail_double": 9000,
	"road": 3200,
	"road_fast": 9800,          # 고속도로(왕복 4차로)
	"rail_fast": 19000,         # 고속선로(복선 포함)
	"hyperloop": 22000,
	"bridge_extra": 18000,
	"tunnel_extra": 24000,
	"tunnel_hill": 15000,
	"slope_extra": 2500,
	"repair": 12000,
	"platform": 22000,
	"station_tile": 9000,
	"car_share": 0.55,
	"stations": {
		"rail": 45000,
		"road": 24000,
		"port": 75000,
		"airport": 195000,
		"hyperloop": 280000
	}
}

# 첫 게임부터 순서대로 열리는 목표. kind는 GoalSystem.progress에서 계산한다.
const GOALS: Array[Dictionary] = [
	{"id": "first_line", "kind": "lines", "target": 1, "reward": 30000},
	{"id": "deliver_150", "kind": "delivered", "target": 150, "reward": 30000},
	{"id": "net_15k", "kind": "net_month", "target": 15000, "reward": 40000},
	{"id": "fleet_4", "kind": "fleet", "target": 4, "reward": 40000},
	{"id": "freight_100", "kind": "freight", "target": 100, "reward": 60000},
	{"id": "towns_4", "kind": "towns", "target": 4, "reward": 80000},
	{"id": "supply_plant", "kind": "supplied", "target": 1, "reward": 80000},
	{"id": "net_60k", "kind": "net_month", "target": 60000, "reward": 120000},
	{"id": "worth_2m", "kind": "worth", "target": 2500000, "reward": 150000},
	{"id": "net_200k", "kind": "net_month", "target": 200000, "reward": 250000},
	{"id": "worth_10m", "kind": "worth", "target": 10000000, "reward": 500000}
]

# 결정 이벤트. 금액과 효과는 회사 규모(최근 월 매출 = 1단위)에 비례한다.
#  cash: 받는(+)·내는(-) 단위, mods: [종류, 배율, 개월], towns: 연결된 도시 인구 증가율
const DILEMMAS: Array[Dictionary] = [
	{"id": "GRANT", "choices": [
		{"id": "lump", "cash": 1.2, "mods": []},
		{"id": "opex", "cash": 0.0, "mods": [["run", 0.72, 12]]}]},
	{"id": "STRIKE", "choices": [
		{"id": "raise", "cash": -0.8, "mods": []},
		{"id": "hold", "cash": 0.0, "mods": [["speed", 0.45, 2]]}]},
	{"id": "FUEL", "choices": [
		{"id": "contract", "cash": -0.7, "mods": []},
		{"id": "spot", "cash": 0.0, "mods": [["run", 1.35, 6]]}]},
	{"id": "EXPO", "earth": true, "choices": [
		{"id": "sponsor", "cash": -0.5, "mods": [["fare_pax", 1.4, 4]]},
		{"id": "charter", "cash": 0.45, "mods": []}]},
	{"id": "CANAL", "earth": true, "choices": [
		{"id": "express", "cash": -0.3, "mods": [["fare_freight", 1.45, 5]]},
		{"id": "storage", "cash": 0.6, "mods": []}]},
	{"id": "DISPATCH", "choices": [
		{"id": "adopt", "cash": -1.0, "mods": [["run", 0.8, 24]]},
		{"id": "pilot", "cash": 0.6, "mods": []}]},
	{"id": "HERITAGE", "choices": [
		{"id": "restore", "cash": -0.6, "mods": [], "towns": 0.05},
		{"id": "sell", "cash": 0.1, "mods": []}]},
	# 아래는 나중에 더한 일. earth: 지구에서만, persona: 그 경쟁사가 거는 일, mood: 고르면 그 회사의 마음이 바뀐다
	{"id": "SNOW", "earth": true, "choices": [
		{"id": "plough", "cash": -0.6, "mods": []},
		{"id": "wait", "cash": 0.0, "mods": [["speed", 0.6, 2]]}]},
	{"id": "FILM", "earth": true, "choices": [
		{"id": "rent", "cash": 0.5, "mods": []},
		{"id": "poster", "cash": -0.3, "mods": [["fare_pax", 1.35, 4]]}]},
	{"id": "SAFETY", "choices": [
		{"id": "install", "cash": -0.9, "mods": [["run", 0.85, 18]]},
		{"id": "later", "cash": 0.0, "mods": []}]},
	{"id": "HARVEST", "earth": true, "choices": [
		{"id": "extra", "cash": -0.2, "mods": [["fare_freight", 1.4, 4]]},
		{"id": "lease", "cash": 0.4, "mods": []}]},
	{"id": "SCHOOL", "choices": [
		{"id": "open", "cash": -0.7, "mods": [["speed", 1.1, 12]]},
		{"id": "skip", "cash": 0.0, "mods": []}]},
	{"id": "NIGHT", "choices": [
		{"id": "run", "cash": 0.0, "mods": [["fare_pax", 1.2, 6], ["run", 1.15, 6]]},
		{"id": "rest", "cash": 0.4, "mods": []}]},
	{"id": "RELIEF", "choices": [
		{"id": "give", "cash": -0.5, "mods": [], "towns": 0.03},
		{"id": "normal", "cash": 0.0, "mods": []}]},
	{"id": "ANNIV", "choices": [
		{"id": "free", "cash": -0.4, "mods": [], "towns": 0.04},
		{"id": "ticket", "cash": 0.2, "mods": []}]},
	{"id": "PRICEWAR", "persona": "rail_baron", "choices": [
		{"id": "match", "cash": 0.0, "mods": [["fare_pax", 0.8, 5]], "mood": -1},
		{"id": "service", "cash": -0.6, "mods": []}]},
	{"id": "YARD", "persona": "rail_baron", "choices": [
		{"id": "share", "cash": 0.6, "mods": [], "mood": 1},
		{"id": "refuse", "cash": 0.0, "mods": [["speed", 1.15, 6]], "mood": -1}]},
	{"id": "CREW", "persona": "rail_baron", "choices": [
		{"id": "bonus", "cash": -0.5, "mods": [], "mood": -1},
		{"id": "let", "cash": 0.0, "mods": [["speed", 0.75, 3]], "mood": 1}]},
	{"id": "AIRMAIL", "persona": "aero_logistics", "choices": [
		{"id": "join", "cash": -0.3, "mods": [["fare_freight", 1.3, 6]], "mood": 1},
		{"id": "sell", "cash": 0.4, "mods": []}]},
	{"id": "CHEAPFLY", "persona": "aero_logistics", "choices": [
		{"id": "cut", "cash": 0.0, "mods": [["fare_pax", 0.85, 6]], "mood": -1},
		{"id": "card", "cash": -0.5, "mods": []}]},
	{"id": "AIRSHOW", "persona": "aero_logistics", "choices": [
		{"id": "together", "cash": -0.4, "mods": [["fare_pax", 1.3, 5]], "mood": 1},
		{"id": "seats", "cash": 0.45, "mods": []}]},
	{"id": "ADVANCE", "persona": "apex_financier", "choices": [
		{"id": "take", "cash": 1.5, "mods": [["run", 1.2, 20]], "mood": 1},
		{"id": "decline", "cash": 0.1, "mods": []}]},
	{"id": "RUMOR", "persona": "apex_financier", "choices": [
		{"id": "audit", "cash": -0.5, "mods": [], "mood": -1},
		{"id": "ignore", "cash": 0.0, "mods": [["fare_freight", 0.8, 6]]}]},
	{"id": "FUTURES", "persona": "apex_financier", "choices": [
		{"id": "sign", "cash": -0.6, "mods": [["run", 0.75, 14]], "mood": 1},
		{"id": "sell", "cash": 0.6, "mods": [], "mood": -1}]},
	# E1 추가 사건: 시대 1~5 지구 30개 + 시대 5 우주 6개
	{"id": "LASTTRAIN", "era": 1, "earth": true, "choices": [
		{"id": "extra", "cash": -0.5, "mods": [], "towns": 0.03},
		{"id": "shelter", "cash": -0.2, "mods": [["run", 1.05, 4]]},
		{"id": "leave", "cash": 0.0, "mods": [["fare_pax", 0.90, 4]]}]},
	{"id": "STALLS", "era": 1, "earth": true, "choices": [
		{"id": "clear", "cash": -0.1, "mods": [["speed", 1.10, 4]]},
		{"id": "arcade", "cash": -0.5, "mods": [], "towns": 0.04},
		{"id": "rent", "cash": 0.35, "mods": [["speed", 0.92, 4]]}]},
	{"id": "RETIRE", "era": 1, "earth": true, "choices": [
		{"id": "parade", "cash": -0.35, "mods": [["fare_pax", 1.25, 4]]},
		{"id": "mentor", "cash": -0.25, "mods": [["run", 0.85, 8]]}]},
	{"id": "STEAMKEEP", "era": 1, "earth": true, "choices": [
		{"id": "keep", "cash": -0.45, "mods": [["fare_pax", 1.25, 6]]},
		{"id": "scrap", "cash": 0.35, "mods": []}]},
	{"id": "ONSEN", "era": 1, "earth": true, "choices": [
		{"id": "direct", "cash": -0.3, "mods": [["fare_pax", 1.30, 5]]},
		{"id": "coupon", "cash": 0.5, "mods": []}]},
	{"id": "HOLIDAY", "era": 1, "earth": true, "choices": [
		{"id": "extra", "cash": -0.2, "mods": [["fare_pax", 1.35, 3], ["run", 1.15, 3]]},
		{"id": "surge", "cash": 0.45, "mods": [["fare_pax", 0.90, 4]]},
		{"id": "stand", "cash": 0.25, "mods": []}]},
	{"id": "BIRDS", "era": 2, "earth": true, "choices": [
		{"id": "slow", "cash": 0.0, "mods": [["speed", 0.85, 4]], "towns": 0.03},
		{"id": "barrier", "cash": -0.5, "mods": [], "towns": 0.03}]},
	{"id": "NOISE", "era": 2, "earth": true, "choices": [
		{"id": "wall", "cash": -0.55, "mods": [], "towns": 0.03},
		{"id": "curfew", "cash": 0.0, "mods": [["fare_freight", 0.85, 5]]},
		{"id": "grind", "cash": -0.35, "mods": [["run", 0.92, 6]]}]},
	{"id": "PORTQUEUE", "era": 2, "earth": true, "choices": [
		{"id": "nightshift", "cash": -0.3, "mods": [["fare_freight", 1.35, 5]]},
		{"id": "demurrage", "cash": 0.4, "mods": []}]},
	{"id": "DINING", "era": 2, "earth": true, "choices": [
		{"id": "kitchen", "cash": -0.35, "mods": [["fare_pax", 1.25, 6], ["run", 1.08, 6]]},
		{"id": "bento", "cash": 0.35, "mods": []}]},
	{"id": "BRIDGEPAINT", "era": 2, "earth": true, "choices": [
		{"id": "overhaul", "cash": -0.7, "mods": [["run", 0.85, 10]]},
		{"id": "patch", "cash": -0.25, "mods": []}]},
	{"id": "BICYCLE", "era": 2, "earth": true, "choices": [
		{"id": "rack", "cash": -0.3, "mods": [["fare_pax", 1.15, 6]]},
		{"id": "rental", "cash": 0.25, "mods": []}]},
	{"id": "SUBCABLE", "era": 3, "earth": true, "choices": [
		{"id": "lease", "cash": 0.55, "mods": []},
		{"id": "fiber", "cash": -0.2, "mods": [["run", 0.82, 12]]}]},
	{"id": "CLEANROOM", "era": 3, "earth": true, "choices": [
		{"id": "damp", "cash": -0.5, "mods": [["fare_freight", 1.35, 8]]},
		{"id": "escort", "cash": 0.6, "mods": [["speed", 0.95, 4]]}]},
	{"id": "COLDCHAIN", "era": 3, "earth": true, "choices": [
		{"id": "express", "cash": -0.3, "mods": [["fare_freight", 1.30, 5]], "towns": 0.02},
		{"id": "grant", "cash": 0.25, "mods": [], "towns": 0.02},
		{"id": "priority", "cash": 0.0, "mods": [["fare_freight", 1.25, 6]]}]},
	{"id": "LOSTFOUND", "era": 3, "earth": true, "choices": [
		{"id": "concert", "cash": -0.25, "mods": [["fare_pax", 1.20, 5]]},
		{"id": "reward", "cash": -0.2, "mods": [["speed", 1.08, 10]]}]},
	{"id": "MOBILEAPP", "era": 3, "earth": true, "choices": [
		{"id": "open", "cash": -0.3, "mods": [], "towns": 0.02},
		{"id": "backup", "cash": -0.45, "mods": [["run", 0.92, 10]]}]},
	{"id": "NIGHTPOST", "era": 3, "earth": true, "choices": [
		{"id": "hub", "cash": -0.4, "mods": [["fare_freight", 1.35, 7]]},
		{"id": "space", "cash": 0.5, "mods": []}]},
	{"id": "SOLARROOF", "era": 4, "earth": true, "choices": [
		{"id": "install", "cash": -0.65, "mods": [["run", 0.78, 12]]},
		{"id": "rentroof", "cash": 0.3, "mods": []}]},
	{"id": "CARBONTAG", "era": 4, "earth": true, "choices": [
		{"id": "cert", "cash": -0.35, "mods": [["fare_pax", 1.22, 6]]},
		{"id": "offset", "cash": -0.25, "mods": [], "towns": 0.05},
		{"id": "audit", "cash": -0.2, "mods": [["run", 0.85, 12]]}]},
	{"id": "BATTERYREC", "era": 4, "earth": true, "choices": [
		{"id": "storage", "cash": -0.4, "mods": [["run", 0.82, 12]]},
		{"id": "sellpack", "cash": 0.35, "mods": []}]},
	{"id": "SILENTCAR", "era": 4, "earth": true, "choices": [
		{"id": "quiet", "cash": -0.15, "mods": [["fare_pax", 1.15, 5]]},
		{"id": "work", "cash": -0.4, "mods": [["fare_pax", 1.20, 6]]}]},
	{"id": "HEATWAVE", "era": 4, "earth": true, "choices": [
		{"id": "paint", "cash": -0.45, "mods": [["run", 0.90, 6]]},
		{"id": "slow", "cash": 0.0, "mods": [["speed", 0.88, 3]]},
		{"id": "spray", "cash": -0.25, "mods": [], "towns": 0.03}]},
	{"id": "REMOTEWORK", "era": 4, "earth": true, "choices": [
		{"id": "weekend", "cash": -0.2, "mods": [["fare_pax", 1.22, 5]]},
		{"id": "trim", "cash": 0.0, "mods": [["run", 0.85, 8]]}]},
	{"id": "H2SAFETY", "era": 5, "earth": true, "choices": [
		{"id": "tour", "cash": -0.3, "mods": [], "towns": 0.04},
		{"id": "sensor", "cash": -0.4, "mods": [["run", 0.85, 12]]}]},
	{"id": "TUBEVIEW", "era": 5, "earth": true, "choices": [
		{"id": "oled", "cash": -0.45, "mods": [["fare_pax", 1.25, 6]]},
		{"id": "lounge", "cash": -0.2, "mods": [["fare_pax", 1.18, 6]]}]},
	{"id": "AUTODRIVER", "era": 5, "earth": true, "choices": [
		{"id": "retrain", "cash": -0.45, "mods": [["speed", 1.12, 8]]},
		{"id": "copilots", "cash": 0.0, "mods": [["fare_pax", 1.12, 6], ["run", 1.12, 6]]},
		{"id": "fund", "cash": -0.5, "mods": [["run", 0.80, 10]]}]},
	{"id": "DRONEROOF", "era": 5, "earth": true, "choices": [
		{"id": "pads", "cash": -0.4, "mods": [["fare_freight", 1.35, 7]]},
		{"id": "license", "cash": 0.55, "mods": []}]},
	{"id": "OLDTRACK", "era": 5, "earth": true, "choices": [
		{"id": "park", "cash": -0.25, "mods": [], "towns": 0.05},
		{"id": "railbike", "cash": 0.45, "mods": []}]},
	{"id": "TIMEZONE", "era": 5, "earth": true, "choices": [
		{"id": "sleeper", "cash": -0.4, "mods": [["fare_pax", 1.25, 6]]},
		{"id": "early", "cash": -0.1, "mods": [["fare_pax", 1.18, 6]]}]},
	{"id": "LUNARWED", "era": 5, "space": true, "choices": [
		{"id": "charter", "cash": -0.3, "mods": [], "towns": 0.05},
		{"id": "vip", "cash": 0.45, "mods": []}]},
	{"id": "DUSTSEAL", "era": 5, "space": true, "choices": [
		{"id": "coat", "cash": -0.55, "mods": [["run", 0.85, 8]]},
		{"id": "wash", "cash": -0.35, "mods": [["speed", 1.05, 6]]},
		{"id": "clean", "cash": 0.0, "mods": [["run", 1.08, 6]]}]},
	{"id": "EARTHVIEW", "era": 5, "space": true, "choices": [
		{"id": "domecar", "cash": -0.45, "mods": [["fare_pax", 1.25, 6]]},
		{"id": "photo", "cash": 0.45, "mods": []}]},
	{"id": "SOLARFLARE", "era": 5, "space": true, "choices": [
		{"id": "shield", "cash": -0.45, "mods": [["run", 0.92, 6]]},
		{"id": "pause", "cash": 0.0, "mods": [["speed", 0.80, 2]]}]},
	{"id": "GREENHOUSE", "era": 5, "space": true, "choices": [
		{"id": "fresh", "cash": -0.2, "mods": [["fare_freight", 1.25, 5]], "towns": 0.02},
		{"id": "feast", "cash": -0.1, "mods": [], "towns": 0.05}]},
	{"id": "LOWGRAV", "era": 5, "space": true, "choices": [
		{"id": "maglock", "cash": -0.45, "mods": [["speed", 1.12, 10]]},
		{"id": "straps", "cash": 0.0, "mods": [["fare_freight", 1.15, 6]]}]}
]

static func get_era_for_year(year: int) -> int:
	if year >= 2035: return 5
	if year >= 2020: return 4
	if year >= 2000: return 3
	if year >= 1975: return 2
	return 1

static func has_vehicle(spec_id: String) -> bool:
	for v: Dictionary in VEHICLES:
		if v["id"] == spec_id:
			return true
	return false


# 차량이 이 화물을 실을 수 있는가
static func can_carry(spec: Dictionary, cargo_id: String) -> bool:
	var kind: String = spec.get("carries", "all")
	if kind == "bulk":
		return BULK.has(cargo_id)
	if kind == "liquid":
		return LIQUID.has(cargo_id)
	if kind == "auto":
		return AUTO_CARGO.has(cargo_id)
	if kind == "air_high":
		return AIR_HIGH_CARGO.has(cargo_id)
	var pax: bool = cargo_id == "passengers" or cargo_id == "mail"
	return kind == "all" or (kind == "pax") == pax


# 달린 차 수를 정했을 때의 길이(칸), 값, 싣는 양, 운영비, 속도
static func consist(spec: Dictionary, cars: int) -> Dictionary:
	var n: int = clampi(cars if cars > 0 else int(spec["cars"]), int(spec.get("cars_min", 1)), int(spec.get("cars_max", int(spec["cars"]))))
	var base: int = int(spec["cars"])
	var k: float = float(n) / float(base) if spec["mode"] in ["rail", "hyperloop"] else 1.0
	var meters: float = float(spec.get("loco_m", 20.0)) + float(spec.get("car_m", 0.0)) * float(n)
	# 견인력에 견줘 무거우면 느려지고 가벼우면 조금 빨라진다
	var pace: float = clampf(1.0 + 0.10 * (1.0 - k), 0.82, 1.08)
	return {
		"cars": n, "meters": meters, "tiles": clampi(ceili(meters / TILE_METERS - 0.15), 1, 8),
		# 선로 위에서 실제로 차지하는 칸. 화면의 객차도 이 길이에 맞춰 그린다(FleetView._fit)
		"room": maxi(1, ceili(meters / TILE_METERS)),
		"cost": int(float(spec["cost"]) * (1.0 - float(COSTS["car_share"]) + float(COSTS["car_share"]) * k)),
		"cap": maxi(1, roundi(float(spec["cap"]) * k)),
		"run": int(float(spec["run"]) * (0.6 + 0.4 * k)),
		"speed": float(spec["speed"]) * pace, "accel": clampf(1.0 / sqrt(maxf(k, 0.2)), 0.7, 1.4)
	}


static func get_vehicle_spec(spec_id: String) -> Dictionary:
	for v in VEHICLES:
		if v["id"] == spec_id:
			return v
	return VEHICLES[0]

static func get_available_vehicles(mode: String, era: int, world: String = "earth") -> Array[Dictionary]:
	var res: Array[Dictionary] = []
	for v: Dictionary in VEHICLES:
		if v["mode"] == mode and int(v["era"]) <= era and at_home(v, world):
			res.append(v)
	return res


# 이 땅에서 달릴 수 있는 탈것인가. 진공관은 어디서나 달린다
static func at_home(spec: Dictionary, world: String) -> bool:
	return spec["mode"] == "hyperloop" or String(spec.get("world", "earth")) == world


static func accepted_by_towns(world: String) -> Array[String]:
	return SPACE_ACCEPTED if world == "space" else TOWN_ACCEPTED


static func space_industries() -> Array[String]:
	return ["ice_mine", "oxygen_plant", "regolith_mine", "moon_foundry", "hydroponics", "habitat_yard", "helium_works", "ice_mine", "regolith_mine"]


static func get_new_era_industries(era: int) -> Array[String]:
	match era:
		1: return ["coal_mine", "iron_mine", "steel_mill", "farm", "livestock", "food_plant", "forest_camp", "paper_mill", "goods_factory", "quarry", "cement_plant", "coal_mine", "farm", "forest_camp"]
		2: return ["oil_rig", "refinery", "container_hub", "glass_works", "machine_works"]
		3: return ["silicon_quarry", "semi_fab", "biolab", "fulfillment"]
		4: return ["lithium_mine", "gigafactory", "ev_plant"]
		5: return ["hydrogen_plant"]
		_: return []
