extends GutTest

# 운전 보상은 엔진이 실제 운행으로만 계산한다 (E-01)


func _line() -> TycoonEngine:
	var eng: TycoonEngine = WorldFixture.flat_world([Vector2i(4, 9), Vector2i(16, 9)])
	eng.dispatch({"type": "BUILD_LINE", "mode": "rail", "from": Vector2i(4, 9), "to": Vector2i(16, 9), "count": 1, "spec_id": "rail_steam_1"})
	return eng


func _cash(eng: TycoonEngine) -> int:
	return int(eng.get_player()["cash"])


# 권장 속도에 맞춰 얌전히 모는 운전사(wild면 가속만 한다)
func _drive(eng: TycoonEngine, ticks: int, wild: bool = false) -> void:
	for _i: int in range(ticks):
		var v: Dictionary = eng.state["vehicles"][0]
		var d: Dictionary = eng.state["driving"]
		var gap: float = float(d["advice"]) - float(v["v"])
		eng.dispatch({"type": "DRIVE_CONTROL", "throttle": 1.0 if (gap > 0.05 or wild) else 0.0, "brake": 1.0 if (gap < -0.05 and not wild) else 0.0})
		eng.step_tick()


func test_boarding_and_leaving_100_times_earns_nothing() -> void:
	var eng: TycoonEngine = _line()
	var vid: String = eng.state["vehicles"][0]["id"]
	var before: int = _cash(eng)
	for _i: int in range(100):
		assert_true(eng.dispatch({"type": "START_DRIVING", "vehicle_id": vid})["ok"])
		eng.dispatch({"type": "STOP_DRIVING", "bonus_revenue": 250000, "bonus": 999999})
	assert_eq(_cash(eng), before, "금액 필드를 보내도 무시하고, 달리지 않으면 0원")


func test_old_session_command_is_gone() -> void:
	assert_eq(String(_line().dispatch({"type": "COMPLETE_DRIVING_SESSION", "bonus_revenue": 250000})["code"]), "ERR_UNKNOWN_COMMAND")


func test_manual_driving_pays_more_but_not_over_one_and_a_half_times() -> void:
	var auto: TycoonEngine = _line()
	WorldFixture.run(auto, 3000)
	var by_auto: int = auto.state["routes"][0]["total_profit"]
	var hand: TycoonEngine = _line()
	hand.dispatch({"type": "START_DRIVING", "vehicle_id": hand.state["vehicles"][0]["id"]})
	_drive(hand, 3000)
	var by_hand: int = hand.state["routes"][0]["total_profit"]
	var res: Dictionary = hand.dispatch({"type": "STOP_DRIVING"})
	gut.p("자동 %d · 직접 %d (승차감 %d%%, 할증 %d)" % [by_auto, by_hand, roundi(float(res["comfort"]) * 100.0), res["bonus"]])
	assert_gt(by_hand, by_auto, "잘 몰면 더 번다")
	assert_lte(by_hand, int(by_auto * 1.5), "자동 운행의 1.5배를 넘지 않는다")


func test_reckless_driving_loses_the_comfort_bonus() -> void:
	var calm: TycoonEngine = _line()
	calm.dispatch({"type": "START_DRIVING", "vehicle_id": calm.state["vehicles"][0]["id"]})
	_drive(calm, 1500)
	var wild: TycoonEngine = _line()
	wild.dispatch({"type": "START_DRIVING", "vehicle_id": wild.state["vehicles"][0]["id"]})
	_drive(wild, 1500, true)
	assert_lt(DriveSystem.comfort(wild.state["driving"]), DriveSystem.comfort(calm.state["driving"]) - 0.2)


func test_driven_train_still_obeys_track_occupancy() -> void:
	var eng: TycoonEngine = _line()
	var rid: String = eng.state["routes"][0]["id"]
	eng.dispatch({"type": "BUY_VEHICLE", "route_id": rid, "spec_id": "rail_steam_1"})
	eng.dispatch({"type": "START_DRIVING", "vehicle_id": eng.state["vehicles"][0]["id"]})
	for _i: int in range(2500):
		eng.dispatch({"type": "DRIVE_CONTROL", "throttle": 1.0, "brake": 0.0})
		eng.step_tick()
		var a: Array = eng.state["vehicles"][0]["body"]
		for key: int in eng.state["vehicles"][1]["body"]:
			if a.has(key):
				fail_test("직접 몰아도 다른 열차와 겹치면 안 된다")
				return
	pass_test("충돌 없음")
