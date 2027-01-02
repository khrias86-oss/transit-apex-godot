class_name Fare
extends RefCounted

# 운임 = 수량 × 단가 × 두 역 사이 직선거리 × 도착 시간 보정.
# 선로를 돌려 깔아도 거리는 늘지 않고 시간만 늘어나므로, 곧고 빠른 노선이 더 번다.

static func time_factor(cargo_id: String, dist: float, days: float) -> float:
	var sens: float = float(GameData.CARGOS[cargo_id]["time_sens"])
	var ratio: float = days / par_days(dist)
	if ratio <= 1.0:
		return 1.0 + Balance.FARE_EARLY_BONUS * sens * (1.0 - ratio)
	return maxf(Balance.FARE_FLOOR, 1.0 - Balance.FARE_LATE_SLOPE * sens * (ratio - 1.0))


# 제값을 받는 기준 시간(일)
static func par_days(dist: float) -> float:
	return dist / Balance.FARE_PAR_SPEED + Balance.FARE_PAR_SLACK


static func quote(cargo_id: String, qty: int, dist: float, days: float) -> float:
	return float(qty) * unit_price(cargo_id) * (dist / 10.0) * time_factor(cargo_id, dist, days) * short_factor(dist)


# 걸어갈 만한 거리는 표를 비싸게 팔 수 없다. 8칸 아래로 갈수록 싸진다
static func short_factor(dist: float) -> float:
	return lerpf(Balance.FARE_SHORT, 1.0, clampf((dist - 4.0) / 4.0, 0.0, 1.0))


# 10칸을 제시간에 옮겼을 때 한 단위의 운임
static func unit_price(cargo_id: String) -> float:
	var price: float = float(GameData.CARGOS[cargo_id]["price"]) * Balance.FARE_SCALE
	return price if cargo_id == "passengers" or cargo_id == "mail" else price * Balance.FREIGHT_MULT


# 대륙 사이 해운·항공 운임 보정 배율.
# - 해운: 대량 수송에 맞춰 톤당 단가를 낮추되(규모의 경제), 대륙 시세 격차가 클수록 크게 번다.
# - 항공: 여객·우편·고가 경량 화물(반도체·의약·특송)은 빠르고 비싸게 받고, 무거운 벌크 화물은 비효율적이다.
# - 같은 대륙 안에서는 1.0을 돌려주어 기존 철도·도로·연안 운임 규칙을 그대로 유지한다.
static func mode_trade_mult(mode: String, cargo_id: String, intercontinental: bool, spread_m: float = 1.0, ship_cap: int = 0) -> float:
	if not intercontinental:
		return 1.0
	if mode == "sea":
		# 대형 선박(600~4800)일수록 톤당 운임은 완만히 낮아지고, 한 번에 나르는 물량으로 큰 이익을 낸다
		var bulk_rate: float = Trade.SEA_BASE_RATE
		if ship_cap >= 4000:
			bulk_rate = Trade.SEA_ULTRA_RATE
		elif ship_cap >= 2000:
			bulk_rate = Trade.SEA_MEGA_RATE
		elif ship_cap >= 500:
			bulk_rate = Trade.SEA_OCEAN_RATE
		return bulk_rate * maxf(0.45, spread_m)
	if mode == "air":
		if cargo_id == "passengers" or cargo_id == "mail":
			return Trade.AIR_PAX_RATE * maxf(0.85, spread_m)
		if GameData.AIR_HIGH_CARGO.has(cargo_id):
			return Trade.AIR_HIGH_RATE * maxf(0.75, spread_m)
		if GameData.BULK.has(cargo_id) or GameData.LIQUID.has(cargo_id):
			return Trade.AIR_BULK_PENALTY * maxf(0.50, spread_m)
		return Trade.AIR_FREIGHT_RATE * maxf(0.60, spread_m)
	return 1.0


# 대륙 무역 보정까지 반영한 통합 운임 계산(OpsSystem과 LinePlanner가 같은 공식을 쓴다).
static func trade_quote(cargo_id: String, qty: int, dist: float, days: float, mode: String = "", intercontinental: bool = false, spread_m: float = 1.0, ship_cap: int = 0) -> float:
	return quote(cargo_id, qty, dist, days) * mode_trade_mult(mode, cargo_id, intercontinental, spread_m, ship_cap)
