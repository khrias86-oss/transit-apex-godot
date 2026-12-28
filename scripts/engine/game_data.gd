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

const AI_PRESETS: Array[Dictionary] = [
	{"name": "Continental Rail Group", "color": Color("#ef4444"), "persona": "rail_baron"},
	{"name": "SkyBridge Global", "color": Color("#8b5cf6"), "persona": "aero_logistics"},
	{"name": "Meridian Capital Freight", "color": Color("#f59e0b"), "persona": "apex_financier"}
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
	"hydrogen": {"name": "Green Hydrogen", "ko": "그린수소", "price": 1280, "time_sens": 0.75, "era": 5, "carbon": 0.0}
}

const TOWN_ACCEPTED: Array[String] = [
	"passengers", "mail", "goods", "fuel", "containers",
	"semiconductors", "pharma", "ecommerce", "evs", "hydrogen"
]

const INDUSTRIES: Dictionary = {
	"coal_mine": {"name": "Coal Basin Mine", "ko": "탄광", "produces": ["coal"], "accepts": [], "rate": 4.5, "val": 320000, "fund": 420000, "era": 1, "retrofits": ["lithium_mine", "hydrogen_plant"], "color": Color("#44403c")},
	"iron_mine": {"name": "Iron Ore Quarry", "ko": "철광산", "produces": ["iron"], "accepts": [], "rate": 4.2, "val": 360000, "fund": 460000, "era": 1, "retrofits": ["silicon_quarry", "lithium_mine"], "color": Color("#9a3412")},
	"forest_camp": {"name": "Alpine Timber Mill", "ko": "목재 단지", "produces": ["timber"], "accepts": [], "rate": 4.0, "val": 280000, "fund": 360000, "era": 1, "retrofits": [], "color": Color("#3f6212")},
	"steel_mill": {"name": "Integrated Steelworks", "ko": "제철소", "produces": ["steel"], "accepts": ["coal", "iron"], "rate": 3.8, "val": 520000, "fund": 680000, "era": 1, "retrofits": ["gigafactory", "ev_plant"], "color": Color("#475569")},
	"goods_factory": {"name": "Industrial Goods Plant", "ko": "소비재 공장", "produces": ["goods"], "accepts": ["steel", "timber", "fuel"], "rate": 4.0, "val": 480000, "fund": 640000, "era": 1, "retrofits": ["fulfillment", "ev_plant"], "color": Color("#c2410c")},
	"oil_rig": {"name": "Coastal Oil Terminal", "ko": "원유 기지", "produces": ["crude_oil"], "accepts": [], "rate": 4.6, "val": 450000, "fund": 580000, "era": 2, "retrofits": ["hydrogen_plant"], "color": Color("#1e293b")},
	"refinery": {"name": "Petrochemical Refinery", "ko": "정유소", "produces": ["fuel"], "accepts": ["crude_oil"], "rate": 4.2, "val": 620000, "fund": 780000, "era": 2, "retrofits": ["hydrogen_plant", "biolab"], "color": Color("#991b1b")},
	"container_hub": {"name": "Global Container Hub", "ko": "컨테이너 허브", "produces": ["containers"], "accepts": ["goods", "steel", "semiconductors"], "rate": 4.4, "val": 680000, "fund": 850000, "era": 2, "retrofits": [], "color": Color("#0369a1")},
	"silicon_quarry": {"name": "High-Purity Silicon Plant", "ko": "실리콘 정제소", "produces": ["silicon"], "accepts": [], "rate": 3.6, "val": 600000, "fund": 760000, "era": 3, "retrofits": [], "color": Color("#1d4ed8")},
	"semi_fab": {"name": "Semiconductor Foundry Fab", "ko": "반도체 팹", "produces": ["semiconductors"], "accepts": ["silicon", "fuel"], "rate": 3.4, "val": 1150000, "fund": 1450000, "era": 3, "retrofits": [], "color": Color("#1e40af")},
	"biolab": {"name": "Bio-Pharma Campus", "ko": "바이오 캠퍼스", "produces": ["pharma"], "accepts": ["fuel", "goods"], "rate": 3.2, "val": 960000, "fund": 1200000, "era": 3, "retrofits": [], "color": Color("#0f766e")},
	"fulfillment": {"name": "E-Commerce Mega-Hub", "ko": "풀필먼트 허브", "produces": ["ecommerce"], "accepts": ["goods", "semiconductors", "containers"], "rate": 4.8, "val": 820000, "fund": 1050000, "era": 3, "retrofits": [], "color": Color("#b45309")},
	"lithium_mine": {"name": "Lithium Extraction Basin", "ko": "리튬 채굴장", "produces": ["lithium"], "accepts": [], "rate": 3.8, "val": 880000, "fund": 1100000, "era": 4, "retrofits": [], "color": Color("#047857")},
	"gigafactory": {"name": "Battery Gigafactory", "ko": "배터리 기가팩토리", "produces": ["batteries"], "accepts": ["lithium", "steel"], "rate": 3.6, "val": 1350000, "fund": 1700000, "era": 4, "retrofits": [], "color": Color("#065f46")},
	"ev_plant": {"name": "Autonomous EV Assembly", "ko": "스마트 EV 공장", "produces": ["evs"], "accepts": ["batteries", "semiconductors", "steel"], "rate": 3.4, "val": 1650000, "fund": 2100000, "era": 4, "retrofits": [], "color": Color("#0369a1")},
	"hydrogen_plant": {"name": "Green Hydrogen Electrolyzer", "ko": "그린수소 플랜트", "produces": ["hydrogen"], "accepts": [], "rate": 4.2, "val": 1800000, "fund": 2250000, "era": 5, "retrofits": [], "color": Color("#0e7490")}
}

const VEHICLES: Array[Dictionary] = [
	# RAIL
	{"id": "rail_steam_1", "name": "Pacific 4-6-2 Steam", "mode": "rail", "era": 1, "cost": 68000, "run": 2200, "speed": 2.1, "cap": 48, "cars": 4, "max_kmh": 110, "color": Color("#27272a"), "accent": Color("#f59e0b")},
	{"id": "rail_diesel_1", "name": "EMD F7 Transcontinental", "mode": "rail", "era": 1, "cost": 112000, "run": 3100, "speed": 2.9, "cap": 64, "cars": 4, "max_kmh": 145, "color": Color("#b91c1c"), "accent": Color("#fde047")},
	{"id": "rail_electric_2", "name": "EuroStar TGV Electric", "mode": "rail", "era": 2, "cost": 185000, "run": 4200, "speed": 4.0, "cap": 90, "cars": 5, "max_kmh": 240, "color": Color("#0369a1"), "accent": Color("#e0f2fe")},
	{"id": "rail_hsr_3", "name": "Shinkansen N700 Apex", "mode": "rail", "era": 3, "cost": 320000, "run": 6500, "speed": 5.6, "cap": 115, "cars": 5, "max_kmh": 320, "color": Color("#f8fafc"), "accent": Color("#2563eb")},
	{"id": "rail_ev_4", "name": "Autonomous Mag-Freight IV", "mode": "rail", "era": 4, "cost": 440000, "run": 7200, "speed": 6.4, "cap": 155, "cars": 5, "max_kmh": 360, "color": Color("#059669"), "accent": Color("#a7f3d0")},
	# ROAD
	{"id": "road_truck_1", "name": "Mack Heavy Hauler", "mode": "road", "era": 1, "cost": 22000, "run": 850, "speed": 1.7, "cap": 18, "cars": 2, "max_kmh": 85, "color": Color("#ea580c"), "accent": Color("#ffedd5")},
	{"id": "road_semi_2", "name": "Volvo Globetrotter Semi", "mode": "road", "era": 2, "cost": 48000, "run": 1400, "speed": 2.5, "cap": 32, "cars": 2, "max_kmh": 105, "color": Color("#0284c7"), "accent": Color("#bae6fd")},
	{"id": "road_cold_3", "name": "ColdChain Reefer Express", "mode": "road", "era": 3, "cost": 76000, "run": 1900, "speed": 3.4, "cap": 40, "cars": 2, "max_kmh": 120, "color": Color("#0d9488"), "accent": Color("#ccfbf1")},
	{"id": "road_ev_4", "name": "Autonomous EV Semi", "mode": "road", "era": 4, "cost": 125000, "run": 2100, "speed": 4.3, "cap": 58, "cars": 2, "max_kmh": 135, "color": Color("#10b981"), "accent": Color("#ecfdf5")},
	# SEA
	{"id": "sea_bulk_1", "name": "Panamax Bulk Carrier", "mode": "sea", "era": 1, "cost": 115000, "run": 2400, "speed": 1.35, "cap": 110, "cars": 1, "max_kmh": 38, "color": Color("#475569"), "accent": Color("#f97316")},
	{"id": "sea_container_2", "name": "Maersk-Class Mega Vessel", "mode": "sea", "era": 2, "cost": 260000, "run": 4500, "speed": 1.95, "cap": 220, "cars": 1, "max_kmh": 48, "color": Color("#0369a1"), "accent": Color("#f59e0b")},
	{"id": "sea_h2_5", "name": "Zero-Carbon H2 Autonomous", "mode": "sea", "era": 5, "cost": 490000, "run": 5200, "speed": 3.1, "cap": 320, "cars": 1, "max_kmh": 68, "color": Color("#0891b2"), "accent": Color("#a5f3fc")},
	# AIR
	{"id": "air_jet_2", "name": "747 Intercontinental Jet", "mode": "air", "era": 2, "cost": 340000, "run": 8200, "speed": 6.2, "cap": 68, "cars": 1, "max_kmh": 880, "color": Color("#f8fafc"), "accent": Color("#0284c7")},
	{"id": "air_cargo_3", "name": "Beluga Express Freighter", "mode": "air", "era": 3, "cost": 520000, "run": 10800, "speed": 7.4, "cap": 110, "cars": 1, "max_kmh": 920, "color": Color("#1e293b"), "accent": Color("#38bdf8")},
	{"id": "air_drone_5", "name": "Autonomous Hybrid VTOL", "mode": "air", "era": 5, "cost": 680000, "run": 9600, "speed": 9.2, "cap": 150, "cars": 1, "max_kmh": 980, "color": Color("#06b6d4"), "accent": Color("#f0f9ff")},
	# HYPERLOOP
	{"id": "hyper_pod_5", "name": "Hyperloop Mach-1 Pod", "mode": "hyperloop", "era": 5, "cost": 760000, "run": 11000, "speed": 11.5, "cap": 180, "cars": 4, "max_kmh": 1120, "color": Color("#e0f2fe"), "accent": Color("#06b6d4")}
]

const COSTS: Dictionary = {
	"rail": 6500,
	"rail_double": 9000,
	"road": 3200,
	"hyperloop": 22000,
	"bridge_extra": 18000,
	"tunnel_extra": 24000,
	"slope_extra": 2500,
	"repair": 12000,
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
	{"id": "EXPO", "choices": [
		{"id": "sponsor", "cash": -0.5, "mods": [["fare_pax", 1.4, 4]]},
		{"id": "charter", "cash": 0.45, "mods": []}]},
	{"id": "CANAL", "choices": [
		{"id": "express", "cash": -0.3, "mods": [["fare_freight", 1.45, 5]]},
		{"id": "storage", "cash": 0.6, "mods": []}]},
	{"id": "DISPATCH", "choices": [
		{"id": "adopt", "cash": -1.0, "mods": [["run", 0.8, 24]]},
		{"id": "pilot", "cash": 0.6, "mods": []}]},
	{"id": "HERITAGE", "choices": [
		{"id": "restore", "cash": -0.6, "mods": [], "towns": 0.05},
		{"id": "sell", "cash": 0.1, "mods": []}]}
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


static func get_vehicle_spec(spec_id: String) -> Dictionary:
	for v in VEHICLES:
		if v["id"] == spec_id:
			return v
	return VEHICLES[0]

static func get_available_vehicles(mode: String, era: int) -> Array[Dictionary]:
	var res: Array[Dictionary] = []
	for v in VEHICLES:
		if v["mode"] == mode and int(v["era"]) <= era:
			res.append(v)
	return res

static func get_new_era_industries(era: int) -> Array[String]:
	match era:
		2: return ["oil_rig", "refinery", "container_hub"]
		3: return ["silicon_quarry", "semi_fab", "biolab", "fulfillment"]
		4: return ["lithium_mine", "gigafactory", "ev_plant"]
		5: return ["hydrogen_plant"]
		_: return []
