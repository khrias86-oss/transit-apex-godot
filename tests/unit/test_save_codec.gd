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


# 원본 엔진(커밋 12c5d38)이 실제로 저장한 파일을 읽는다.
func test_legacy_json_save_is_migrated() -> void:
	DirAccess.copy_absolute("res://tests/fixtures/save_v1.json", PATH)
	var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	var eng := TycoonEngine.new({"seed": 1})
	assert_true(eng.load_from_file(PATH)["ok"], "버전 표시가 없던 JSON 저장을 읽는다")
	assert_eq(int(eng.get_player()["cash"]), int(raw["companies"][0]["cash"]), "현금 유지")
	assert_eq(eng.state["vehicles"].size(), raw["vehicles"].size(), "차량 유지")
	assert_eq(eng.state["stations"].size(), raw["stations"].size(), "역 유지")
	assert_eq(int(eng.state["year"]), int(raw["year"]), "날짜 유지")
	var delivered: int = eng.get_player()["lifetime_delivered"]
	_run(eng, 1500)
	assert_gt(int(eng.get_player()["lifetime_delivered"]), delivered, "불러온 뒤 운행이 이어진다")
	assert_true(eng.save_to_file(PATH)["ok"], "새 형식으로 다시 저장된다")
	assert_true(TycoonEngine.new({"seed": 1}).load_from_file(PATH)["ok"])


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


func test_version_2_save_gains_new_fields_and_keeps_running() -> void:
	var a: TycoonEngine = WorldFixture.create_connected_rail_world()["engine"]
	_run(a, 700)
	# 버전 2 때의 모습으로 되돌린 저장을 만든다
	var st: Dictionary = a.state.duplicate(true)
	for k: String in ["ext", "mission"]:
		st.erase(k)
	for k: String in ["mission", "perks"]:
		st["config"].erase(k)
	for c: String in ["grain", "cement", "ice"]:
		st["market_mult"].erase(c)
	for c: Dictionary in st["companies"]:
		for k: String in ["by_mode", "by_cargo", "side_income"]:
			c.erase(k)
	for s: Dictionary in st["stations"]:
		for k: String in ["cells", "axis", "cover"]:
			s.erase(k)
	for v: Dictionary in st["vehicles"]:
		for k: String in ["cars", "len", "price", "accel"]:
			v.erase(k)
	var f: FileAccess = FileAccess.open(PATH, FileAccess.WRITE)
	f.store_buffer("TAPX".to_ascii_buffer())
	f.store_32(2)
	var raw: PackedByteArray = var_to_bytes({"state": st, "rng_state": 5})
	f.store_32(raw.size())
	f.store_buffer(raw.compress(FileAccess.COMPRESSION_DEFLATE))
	f.close()
	var cash: int = int(a.get_player()["cash"])
	var b := TycoonEngine.new({"seed": 1})
	assert_true(b.load_from_file(PATH)["ok"])
	assert_eq(int(b.get_player()["cash"]), cash, "돈은 그대로다")
	_run(b, 1500)
	assert_gt(int(b.get_player()["lifetime_delivered"]), 0)
	assert_true(b.state.has("ext"))
