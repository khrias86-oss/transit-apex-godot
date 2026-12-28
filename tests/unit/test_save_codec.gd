extends GutTest

# 저장 형식: 버전, 이전 저장 변환, 손상 복구, 불러온 뒤의 결정성

const PATH: String = "user://gut_test_slot.save"


func after_each() -> void:
	for suffix: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(PATH + suffix):
			DirAccess.remove_absolute(PATH + suffix)


func _run(eng: TycoonEngine, ticks: int) -> void:
	for _i: int in range(ticks):
		eng.step_tick()


func test_loaded_game_continues_exactly_like_the_original() -> void:
	var a: TycoonEngine = WorldFixture.create_connected_rail_world()["engine"]
	_run(a, 700)
	assert_true(a.save_to_file(PATH)["ok"])
	var b := TycoonEngine.new({"seed": 1})
	assert_true(b.load_from_file(PATH)["ok"])
	assert_eq(b.state_hash(), a.state_hash(), "불러온 직후 상태가 같다")
	_run(a, 3000)
	_run(b, 3000)
	assert_eq(b.state_hash(), a.state_hash(), "이어서 3,000틱을 돌려도 같다(난수 상태 포함)")


func test_legacy_json_save_is_migrated() -> void:
	var a: TycoonEngine = WorldFixture.create_connected_rail_world()["engine"]
	_run(a, 300)
	var legacy: Dictionary = a.state.duplicate(true)
	for c: Dictionary in legacy["companies"]:
		c["color"] = (c["color"] as Color).to_html()
	for r: Dictionary in legacy["routes"]:
		var pts: Array = []
		for p: Vector2 in r["path"]:
			pts.append([p.x, p.y])
		r["path"] = pts
	var f: FileAccess = FileAccess.open(PATH, FileAccess.WRITE)
	f.store_string(JSON.stringify(legacy))
	f.close()
	var b := TycoonEngine.new({"seed": 1})
	assert_true(b.load_from_file(PATH)["ok"], "버전 표시가 없던 JSON 저장을 읽는다")
	assert_eq(int(b.get_player()["cash"]), int(a.get_player()["cash"]))
	assert_eq(b.state["vehicles"].size(), a.state["vehicles"].size())
	_run(b, 500)
	assert_gt(int(b.get_player()["lifetime_delivered"]), int(a.get_player()["lifetime_delivered"]), "불러온 뒤 운행이 이어진다")


func test_corrupted_save_falls_back_to_previous_one() -> void:
	var eng: TycoonEngine = WorldFixture.create_era3_world()
	eng.save_to_file(PATH)
	var first_cash: int = int(eng.get_player()["cash"])
	eng.dispatch({"type": "TAKE_LOAN", "amount": 100000})
	eng.save_to_file(PATH)
	var f: FileAccess = FileAccess.open(PATH, FileAccess.WRITE)
	f.store_string("TAPXgarbage-garbage")
	f.close()
	var b := TycoonEngine.new({"seed": 1})
	assert_true(b.load_from_file(PATH)["ok"], "손상되면 직전 저장으로 복구")
	assert_eq(int(b.get_player()["cash"]), first_cash)


func test_newer_or_missing_save_is_refused_without_touching_state() -> void:
	var eng: TycoonEngine = WorldFixture.create_era3_world()
	var before: String = eng.state_hash()
	assert_eq(String(eng.load_from_file("user://no_such_file.save")["code"]), "ERR_NO_SAVE")
	var f: FileAccess = FileAccess.open(PATH, FileAccess.WRITE)
	f.store_buffer("TAPX".to_ascii_buffer())
	f.store_32(SaveCodec.VERSION + 1)
	f.store_32(10)
	f.store_string("0123456789")
	f.close()
	assert_eq(String(eng.load_from_file(PATH)["code"]), "ERR_SAVE_CORRUPT")
	assert_eq(eng.state_hash(), before)
