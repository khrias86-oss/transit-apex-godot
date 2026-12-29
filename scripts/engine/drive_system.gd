class_name DriveSystem
extends RefCounted

# 직접 운전. 플레이어가 모는 열차는 시뮬레이션 안의 바로 그 열차다.
# 보상은 따로 만들지 않는다. 실제로 실어 나른 운임에 승차감 할증만 붙으므로, 타고 내리기만 해서는 돈이 생기지 않는다.


static func cmd_start(eng: TycoonEngine, comp: Dictionary, vehicle_id: String) -> Dictionary:
	for v: Dictionary in eng.state["vehicles"]:
		if v["id"] != vehicle_id or v["owner_id"] != comp["id"]:
			continue
		if v["state"] == "stranded":
			return Msg.fail("ERR_VEHICLE_STRANDED")
		eng.state["driving"] = {
			"vehicle_id": vehicle_id, "throttle": 0.0, "brake": 0.0, "limit": float(v["speed"]),
			"ticks": 0, "over": 0, "atp": 0, "dist": 0.0, "bonus": 0, "fares": 0, "stops": 0, "advice": 0.0
		}
		return Msg.ok("MSG_DRIVE_START", ["@" + String(GameData.get_vehicle_spec(v["spec_id"])["name"])])
	return Msg.fail("ERR_VEHICLE_GONE")


static func cmd_control(eng: TycoonEngine, _comp: Dictionary, throttle: float, brake: float) -> Dictionary:
	if (eng.state["driving"] as Dictionary).is_empty():
		return Msg.fail("ERR_NOT_DRIVING")
	eng.state["driving"]["throttle"] = throttle
	eng.state["driving"]["brake"] = brake
	return Msg.ok("MSG_OK")


static func cmd_stop(eng: TycoonEngine, _comp: Dictionary) -> Dictionary:
	var d: Dictionary = eng.state["driving"]
	if d.is_empty():
		return Msg.fail("ERR_NOT_DRIVING")
	eng.state["driving"] = {}
	return Msg.ok("MSG_DRIVE_DONE", [roundi(comfort(d) * 100.0), Msg.money(int(d["bonus"]))], {"bonus": int(d["bonus"]), "fares": int(d["fares"]), "comfort": comfort(d), "dist": float(d["dist"])})


# 몰던 차가 팔리거나 길이 끊기면 운전도 끝난다
static func check(eng: TycoonEngine) -> void:
	var d: Dictionary = eng.state["driving"]
	if d.is_empty():
		return
	for v: Dictionary in eng.state["vehicles"]:
		if v["id"] == d["vehicle_id"] and v["state"] != "stranded" and v["owner_id"] == "player":
			return
	eng.state["driving"] = {}


static func is_driven(eng: TycoonEngine, v: Dictionary) -> bool:
	return (eng.state["driving"] as Dictionary).get("vehicle_id", "") == v["id"]


# 승차감: 과속한 시간과, 정차할 때 비상 제동이 걸린 비율만큼 깎인다.
static func comfort(d: Dictionary) -> float:
	if int(d["ticks"]) == 0:
		return 1.0
	return clampf(1.0 - 1.5 * float(d["over"]) / float(d["ticks"]) - 0.5 * float(d["atp"]) / float(maxi(2, int(d["stops"]) + 1)), 0.0, 1.0)


static func next_speed(eng: TycoonEngine, v: Dictionary, limit: float, braking: float, dt: float) -> float:
	var d: Dictionary = eng.state["driving"]
	var speed: float = float(v["v"])
	var push: float = float(d["throttle"]) * Balance.ACCEL * 1.25
	var pull: float = float(d["brake"]) * Balance.BRAKE * 1.5 + speed * 0.06
	speed = clampf(speed + (push - pull) * dt, 0.0, float(v["speed"]) * Balance.DRIVE_TOP)
	d["ticks"] += 1
	d["limit"] = limit
	d["advice"] = minf(limit, braking)
	if speed > limit * Balance.DRIVE_OVER_MARGIN:
		d["over"] += 1
	if speed > braking * Balance.DRIVE_ATP:
		if not d.get("atp_on", false):
			d["atp"] += 1
		d["atp_on"] = true
		speed = braking
	elif speed < braking:
		d["atp_on"] = false
	# 역 바로 앞에서 멈춰 서면 천천히 밀어 넣어 준다
	if float(d["throttle"]) > 0.0 or braking < Balance.CREEP * 2.2:
		speed = maxf(speed, minf(Balance.CREEP, limit))
	d["dist"] += speed * dt
	return speed


static func arrival_bonus(eng: TycoonEngine, v: Dictionary, earned: int) -> int:
	if not is_driven(eng, v):
		return 0
	var d: Dictionary = eng.state["driving"]
	var bonus: int = int(float(earned) * Balance.DRIVE_BONUS * comfort(d))
	d["stops"] += 1
	d["fares"] += earned
	d["bonus"] += bonus
	return bonus
