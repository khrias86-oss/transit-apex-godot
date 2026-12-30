class_name Balance
extends RefCounted

# 밸런스 숫자는 모두 여기서 고친다. 콘텐츠 목록(화물·차량·산업)은 game_data.gd에 있다.

# ----- 건설 -----
const UNDO_DEPTH: int = 15
const UNDO_GRACE_TICKS: int = 30        # 이 안에 되돌리면 전액 환불(3일)
const UNDO_LATE_REFUND: float = 0.75    # 그 뒤 환불 비율
const MAX_BRIDGE_SPAN: int = 8

# ----- 운임 -----
const FARE_SCALE: float = 0.31          # 화물 단가(거리 10칸 기준)에 곱하는 전체 배율
const FREIGHT_MULT: float = 1.7        # 화물은 돌아올 때 빈 차라서 단가를 더 쳐 준다
const FARE_PAR_SPEED: float = 1.7       # 기준 이동 속도(칸/일). 이보다 빠르면 할증, 느리면 감액
const FARE_PAR_SLACK: float = 1.0       # 기준 시간에 더하는 여유(일)
const FARE_EARLY_BONUS: float = 0.35    # 빨리 도착했을 때 최대 할증(시간 민감도에 비례)
const FARE_LATE_SLOPE: float = 0.55     # 늦을수록 줄어드는 정도(시간 민감도에 비례)
const FARE_SHORT: float = 0.72          # 네 칸 이하 짧은 길의 운임 비율. 시내버스가 철도보다 훨씬 이로워지지 않게 정한 값
const FARE_FLOOR: float = 0.25          # 아무리 늦어도 받는 최저 비율

# ----- 운행 -----
const ACCEL: float = 1.6                # 칸/초²
const BRAKE: float = 2.4
const BEND_MAX: float = 2.6            # 선로가 크게 도는 한계(칸)
const BEND_BASE: float = 0.4           # 굽은 선로 제한 속도 = BASE + SPEED × √반경
const BEND_SPEED: float = 2.6
const CREEP: float = 0.45               # 역 앞에서 유지하는 최저 속도(칸/초)
const LOAD_TICKS: int = 8               # 정차 기본 시간
const LOAD_PER_TICK: int = 12           # 틱당 싣고 내리는 양
const WAIT_FULL_LIMIT: int = 120        # '가득 찰 때까지 대기'의 최대 시간(틱)
const WAIT_FULL_RATIO: float = 0.6
const DAMAGED_SPEED: float = 0.30       # 손상 선로 위 속도 비율
const GRADE_PENALTY: float = 0.35       # 고도차 1단계마다 느려지는 정도
const WEATHER_SPEED: Dictionary = {"clear": 1.0, "rain": 0.92, "snow": 0.85, "storm": 0.72}
const RESALE_RATE: float = 0.65
const VEHICLE_AGING: float = 0.09       # 1년마다 줄어드는 차량 가치
const VEHICLE_MIN_VALUE: float = 0.15

# ----- 역과 수요 -----
const TOWN_PASSENGER_DIV: float = 350.0 # 인구 ÷ 이 값 = 하루 승객
const TOWN_MAIL_RATIO: float = 0.35
const INDUSTRY_OUTPUT: float = 3.2
const WAITING_CAP: float = 320.0
const PLATFORMS_START: int = 2          # 새 역의 승강장 수
const PLATFORMS_MAX: int = 6
const RATING_START: int = 60
const RATING_STEP: int = 2              # 하루에 바뀌는 평점
const OWNER_PRIORITY: float = 1.35      # 공장 지분 50% 이상일 때 화물 배정 가중치
const VERTICAL_BONUS: float = 0.35      # 자기 공장 화물 운임 할증(지분 100% 기준)
const SUBSIDY_MULT: float = 1.6
const TOWN_GROWTH_BASE: float = 0.002   # 한 달 도시 성장률(교통이 없을 때)
const TOWN_GROWTH_SERVED: float = 0.018 # 교통이 충분할 때 더해지는 성장률

# ----- 월 유지비(칸당) -----
const UPKEEP_RAIL: int = 60
const UPKEEP_DOUBLE: int = 105
const UPKEEP_HYPERLOOP: int = 320
const UPKEEP_ROAD: int = 55
const UPKEEP_FAST: int = 90              # 고속도로·고속선로에 더 드는 돈
const RAIL_LIMIT: float = 3.48             # 보통 선로의 제한 속도(시속 200km). 고속선로에서는 차의 속도를 다 낸다
const ROAD_BOOST: float = 1.7              # 고속도로에서 빨라지는 배율
const ROAD_FAST_MAX: float = 1.91          # 고속도로 제한 속도(시속 110km)
const UPKEEP_BRIDGE: int = 180
const UPKEEP_TUNNEL: int = 220
const UPKEEP_STATION_RATE: float = 0.015 # 역 건설비의 1.5%
const SUPPLIED_BOOST: float = 2.0       # 원료를 공급받는 공장의 생산 배율
const SUPPLY_FULL: float = 2.6          # 원료 두 가지가 가득한 공장의 생산 배율
const STARVED_OUTPUT: float = 0.3       # 원료가 없는 공장의 생산 배율
const INPUT_USE: float = 4.0            # 공장이 하루에 쓰는 원료(레벨당)
const INDUSTRY_MARGIN: float = 0.16     # 실어 나른 생산액 중 공장 주주 몫
const TOWN_SERVICE_NEED: float = 0.05   # 인구 대비 한 달 수송량이 이 비율이면 교통 만점
const ECONOMY_MULT: Dictionary = {"boom": 1.15, "stable": 1.0, "tightening": 0.94, "recession": 0.86}

# ----- 재무 -----
const STATION_ASSET_RATE: float = 0.60  # 역 건설비 중 자산으로 치는 비율
const TRACK_ASSET_RATE: float = 0.35
const LOAN_BASE: int = 300000           # 자산이 없어도 빌릴 수 있는 돈
const LOAN_ASSET_RATE: float = 0.50     # 고정자산 대비 대출 한도
const LOAN_MAX: int = 8000000
const RATING_APR: Dictionary = {"AAA": 0.040, "AA": 0.048, "A": 0.056, "BBB": 0.072, "B": 0.105}
const BOND_SPREAD: float = 0.004        # 채권은 대출보다 이만큼 비싸다
const BOND_MIN: int = 100000
const BOND_MONTHS: int = 60
const BOND_MAX_COUNT: int = 3
const BOND_ASSET_RATE: Dictionary = {"AAA": 0.60, "AA": 0.50, "A": 0.40, "BBB": 0.20, "B": 0.0}
const IPO_MIN_WORTH: int = 1000000
const IPO_FEE: float = 0.05
const IPO_MOOD: Dictionary = {"boom": 1.20, "stable": 1.05, "tightening": 0.96, "recession": 0.86}
const FOUNDER_MIN_STAKE: int = 35
const SHARE_IMPACT: float = 0.006       # 지분 1%를 사고팔 때 주가가 움직이는 비율
const TRADE_SPREAD: float = 0.03
const TAKEOVER_PREMIUM: float = 1.25
const TAKEOVER_STAKE: int = 50
const VEHICLE_AGE_COST: float = 0.05    # 1년마다 늘어나는 차량 운영비
const BANKRUPT_MONTHS: int = 3          # 현금이 이만큼 연속 마이너스면 파산

# ----- 산업 -----
const UPGRADE_COST_RATE: float = 0.55
const UPGRADE_VALUE_MULT: float = 1.45
const RETROFIT_COST_RATE: float = 0.65

# ----- 직접 운전 -----
const DRIVE_TOP: float = 1.15           # 직접 몰 때 낼 수 있는 최고 속도(자동 운행 대비)
const DRIVE_BONUS: float = 0.25         # 승차감 100%일 때 운임 할증. 자동 운행 수익의 1.5배를 넘지 않게 정한 값
const DRIVE_OVER_MARGIN: float = 1.06   # 제한 속도를 이만큼 넘으면 과속
const DRIVE_ATP: float = 1.30           # 정차 곡선을 이만큼 넘으면 자동 비상 제동
const SINGLE_TRACK_DELAY: float = 0.22  # 견적에서 단선에 열차를 한 대 더할 때마다 늘어나는 소요 시간 비율
