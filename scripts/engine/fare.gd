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
	var price: float = float(GameData.CARGOS[cargo_id]["price"]) * Balance.FARE_SCALE
	return float(qty) * price * (dist / 10.0) * time_factor(cargo_id, dist, days)
