class_name CalendarSystem
extends RefCounted

# 날짜를 넘기고, 날·달·분기·시대가 바뀔 때 할 일을 순서대로 부른다.


static func on_new_day(eng: TycoonEngine) -> void:
	SupplySystem.produce_daily(eng)
	SupplySystem.update_ratings(eng)
	EventSystem.on_day(eng)
	eng.state["day"] = int(eng.state["day"]) + 1
	if int(eng.state["day"]) > TycoonEngine.DAYS_PER_MONTH:
		eng.state["day"] = 1
		eng.state["month"] = int(eng.state["month"]) + 1
		if int(eng.state["month"]) > 12:
			eng.state["month"] = 1
			eng.state["year"] = int(eng.state["year"]) + 1
		_on_new_month(eng)
	GoalSystem.check(eng)


static func _on_new_month(eng: TycoonEngine) -> void:
	FinanceSystem.settle_month(eng)
	PressureSystem.on_month(eng)
	SupplySystem.roll_month(eng)
	SupplySystem.grow_towns(eng)
	PlantTech.month(eng)
	EventSystem.on_month(eng)
	RivalSystem.on_month(eng)
	Ext.month(eng)
	if int(eng.state["month"]) % 3 == 1:
		FinanceSystem.settle_quarter(eng)
		EventSystem.on_quarter(eng)
	var era: int = GameData.get_era_for_year(int(eng.state["year"]))
	if era > int(eng.state["era"]):
		advance_to_era(eng, era)
	eng.month_passed.emit()


static func advance_to_era(eng: TycoonEngine, new_era: int) -> void:
	eng.state["era"] = new_era
	for kind: String in (GameData.get_new_era_industries(new_era) if Lands.world(eng) == "earth" else [] as Array[String]):
		for _i: int in range(3 if int(eng.state["width"]) > 60 else 1):
			WorldGen.try_place_industry(eng, kind)
	for st: Dictionary in eng.state["stations"]:
		BuildSystem.refresh_station_catchment(eng, st)
	eng.structures_changed.emit()
	eng.sfx_requested.emit("fanfare")
	eng._push_news("NEWS_ERA_%d" % new_era, [], "era")


# 개발용: 다음 시대로 건너뛴다. 디버그 빌드에서만 된다.
static func cmd_advance_era(eng: TycoonEngine) -> Dictionary:
	if not OS.is_debug_build():
		return Msg.fail("ERR_UNKNOWN_COMMAND")
	if int(eng.state["era"]) >= 5:
		return Msg.fail("ERR_LAST_ERA")
	var next_era: int = int(eng.state["era"]) + 1
	eng.state["year"] = GameData.ERAS[next_era]["start_year"]
	advance_to_era(eng, next_era)
	return Msg.ok("MSG_ERA", [next_era])
