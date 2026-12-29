extends GutTest

# 연구소와 임원: 차례와 시대를 지키고, 효과가 실제 셈에 들어가고, 저장되고, 씨앗이 같으면 결과도 같다


func _world(cash: int = 50000000) -> TycoonEngine:
	return WorldFixture.flat_world([Vector2i(5, 5), Vector2i(20, 5)], [], 1, 0, cash)


func _months(eng: TycoonEngine, n: int) -> void:
	for _i: int in range(n):
		Ext.month(eng)
		eng.state["tick"] = int(eng.state["tick"]) + 300


func test_technologies_follow_order_and_year() -> void:
	var eng: TycoonEngine = _world()
	assert_false(eng.dispatch({"type": "LAB_START", "tech": "sleeper"})["ok"], "앞 기술을 건너뛰면 안 된다")
	assert_true(eng.dispatch({"type": "LAB_START", "tech": "survey"})["ok"])
	assert_false(eng.dispatch({"type": "LAB_START", "tech": "standard"})["ok"], "한 번에 하나만")
	_months(eng, 6)
	assert_true((Ext.data(eng, "lab")["done"] as Array).has("survey"))
	assert_almost_eq(Perks.mult(eng, "player", "build"), 0.98, 0.0001)
	assert_eq(eng.dispatch({"type": "LAB_START", "tech": "sleeper"})["code"], "ERR_LAB_YEAR")
	eng.state["year"] = 1955
	assert_true(eng.dispatch({"type": "LAB_START", "tech": "sleeper"})["ok"])


func test_waiting_makes_technology_cheaper_but_never_free() -> void:
	var eng: TycoonEngine = _world()
	var lab: GDScript = Ext.MODULES["lab"]
	var first: int = lab.cost_of(eng, "survey")
	eng.state["year"] = 1960
	assert_lt(lab.cost_of(eng, "survey"), first)
	eng.state["year"] = 2050
	assert_gt(lab.cost_of(eng, "survey"), first / 3)


func test_every_technology_can_be_finished_and_all_names_are_translated() -> void:
	var eng: TycoonEngine = _world(2000000000)
	var lab: GDScript = Ext.MODULES["lab"]
	eng.state["year"] = 2040
	assert_true(eng.dispatch({"type": "LAB_AUTO", "on": true})["ok"])
	_months(eng, 32 * 24)
	assert_eq((Ext.data(eng, "lab")["done"] as Array).size(), lab.TECHS.size())
	var old: String = TranslationServer.get_locale()
	TranslationServer.set_locale("ko")
	for t: String in lab.TECHS:
		assert_ne(Names.t(lab.TECHS[t]["name"]), String(lab.TECHS[t]["name"]))
		assert_ne(Names.t(String(lab.TECHS[t]["name"]) + " · about"), String(lab.TECHS[t]["name"]) + " · about")
	for n: String in Ext.MODULES["staff"].PEOPLE:
		assert_ne(Names.t(n), n)
	TranslationServer.set_locale(old)
	for k: String in Ext.data(eng, "lab")["fx"]:
		assert_between(float(Ext.data(eng, "lab")["fx"][k]), 0.5, 2.0, k)


func test_later_starts_already_know_old_technology_without_bonus() -> void:
	var eng := TycoonEngine.new({"seed": 5, "ai_count": 0, "start_era": 4})
	var d: Dictionary = Ext.data(eng, "lab")
	assert_gt((d["common"] as Array).size(), 8)
	assert_eq(Perks.mult(eng, "player", "run"), 1.0)


func test_an_executive_changes_the_books_and_is_paid() -> void:
	var eng: TycoonEngine = _world()
	var d: Dictionary = Ext.data(eng, "staff")
	assert_eq((d["pool"] as Array).size(), 4)
	var p: Dictionary = (d["pool"] as Array).filter(func(x: Dictionary) -> bool: return x["seat"] == "sales")[0]
	p["trait"] = "gentle"
	assert_true(eng.dispatch({"type": "STAFF_HIRE", "person": int(p["id"])})["ok"])
	assert_gt(Perks.mult(eng, "player", "fare_pax"), 1.02)
	assert_eq(Perks.mult(eng, "ai_1", "fare_pax"), 1.0)
	var cash: int = eng.get_player()["cash"]
	_months(eng, 1)
	assert_lt(int(eng.get_player()["cash"]), cash)
	assert_true(eng.dispatch({"type": "STAFF_FIRE", "seat": "sales"})["ok"])
	assert_eq(Perks.mult(eng, "player", "fare_pax"), 1.0)
	assert_false(eng.dispatch({"type": "STAFF_FIRE", "seat": "sales"})["ok"])


func test_contracts_end_unless_renewed_and_skill_grows() -> void:
	var eng: TycoonEngine = _world()
	var d: Dictionary = Ext.data(eng, "staff")
	var p: Dictionary = d["pool"][0]
	var skill: int = p["skill"]
	eng.dispatch({"type": "STAFF_AUTO", "on": false})
	eng.dispatch({"type": "STAFF_HIRE", "person": int(p["id"])})
	_months(eng, 31)
	assert_eq(int(d["seats"]["ops"]["skill"]), skill + 1)
	_months(eng, 6)
	assert_false((d["seats"] as Dictionary).has("ops"))


func test_lab_and_staff_survive_saving_and_are_deterministic() -> void:
	var a: TycoonEngine = _world()
	var b: TycoonEngine = _world()
	for eng: TycoonEngine in [a, b]:
		eng.dispatch({"type": "LAB_START", "tech": "standard"})
		eng.dispatch({"type": "STAFF_HIRE", "person": 2})
		_months(eng, 14)
	assert_eq(a.state_hash(), b.state_hash())
	a.save_to_file("user://t_lab.save")
	var c := TycoonEngine.new({"seed": 1, "ai_count": 0})
	assert_true(c.load_from_file("user://t_lab.save")["ok"])
	assert_eq(var_to_str(c.state["ext"]["lab"]), var_to_str(a.state["ext"]["lab"]))
	assert_eq(var_to_str(c.state["ext"]["staff"]), var_to_str(a.state["ext"]["staff"]))
