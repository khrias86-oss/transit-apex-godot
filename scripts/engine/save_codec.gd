class_name SaveCodec
extends RefCounted

# 저장 파일: 4바이트 표식 + 버전 + 압축된 상태. 형식을 바꾸면 VERSION을 올리고 _migrate에 변환을 더한다.
# 쓰는 도중 앱이 꺼져도 이전 저장이 남도록 임시 파일에 쓴 뒤 바꿔 넣고, 직전 저장은 .bak로 둔다.

const MAGIC: String = "TAPX"
const VERSION: int = 3


static func write(eng: TycoonEngine, path: String) -> Dictionary:
	var payload: Dictionary = {
		"state": eng.state.duplicate(true),
		"rng_state": eng.rng.state
	}
	payload["state"]["undo_stack"] = []
	payload["state"]["driving"] = {}
	var tmp: String = path + ".tmp"
	var f: FileAccess = FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return Msg.fail("ERR_SAVE_WRITE")
	f.store_buffer(MAGIC.to_ascii_buffer())
	f.store_32(VERSION)
	var raw: PackedByteArray = var_to_bytes(payload)
	f.store_32(raw.size())
	f.store_buffer(raw.compress(FileAccess.COMPRESSION_DEFLATE))
	var err: Error = f.get_error()
	f.close()
	if err != OK:
		return Msg.fail("ERR_SAVE_WRITE")
	if FileAccess.file_exists(path):
		DirAccess.rename_absolute(path, path + ".bak")
	if DirAccess.rename_absolute(tmp, path) != OK:
		return Msg.fail("ERR_SAVE_WRITE")
	return Msg.ok("MSG_SAVED")


static func read(eng: TycoonEngine, path: String) -> Dictionary:
	var data: Dictionary = _read_any(path)
	if data.is_empty():
		data = _read_any(path + ".bak")
	if data.is_empty() and path == TycoonEngine.SAVE_PATH:
		data = _read_legacy_json(TycoonEngine.LEGACY_SAVE_PATH)
	if data.is_empty():
		var exists: bool = FileAccess.file_exists(path)
		return Msg.fail("ERR_SAVE_CORRUPT" if exists else "ERR_NO_SAVE")
	eng.state = data["state"]
	if data.has("rng_state"):
		eng.rng.state = int(data["rng_state"])
	eng.mark_index_dirty()
	eng.water_size = PackedInt32Array()
	Traffic.rebuild(eng)
	# 옛 저장에는 역이 품는 도시와 받는 화물이 없으므로 새로 셈한다
	if data.get("old", false):
		for st: Dictionary in eng.state["stations"]:
			BuildSystem.refresh_station_catchment(eng, st)
	if data.get("from_v1", false):
		RouteSystem.refresh(eng)
	eng.infra_version += 1
	eng.world_rebuilt.emit()
	eng.weather_changed.emit(String(eng.state.get("weather", "clear")))
	return Msg.ok("MSG_LOADED")


static func _read_any(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var f: FileAccess = FileAccess.open(path, FileAccess.READ)
	if f == null or f.get_length() < 12:
		return {}
	if f.get_buffer(4).get_string_from_ascii() != MAGIC:
		f.close()
		return _read_legacy_json(path)
	var version: int = f.get_32()
	var raw_size: int = f.get_32()
	var packed: PackedByteArray = f.get_buffer(f.get_length() - f.get_position())
	f.close()
	if version > VERSION or raw_size <= 0 or raw_size > 64 * 1024 * 1024:
		return {}
	var raw: PackedByteArray = packed.decompress(raw_size, FileAccess.COMPRESSION_DEFLATE)
	if raw.size() != raw_size:
		return {}
	var payload: Variant = bytes_to_var(raw)
	if not (payload is Dictionary) or not _looks_valid(payload.get("state")):
		return {}
	return _migrate(payload, version)


# 버전 1: 형식 표시가 없던 JSON 저장
static func _read_legacy_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parser := JSON.new()
	if parser.parse(FileAccess.get_file_as_string(path)) != OK:
		return {}
	var parsed: Variant = parser.data
	if not _looks_valid(parsed):
		return {}
	var st: Dictionary = _restore_ints(parsed)
	for c: Dictionary in st["companies"]:
		c["color"] = Color(String(c["color"]))
	for r: Dictionary in st["routes"]:
		var pts: Array[Vector2] = []
		for p: Array in r["path"]:
			pts.append(Vector2(float(p[0]), float(p[1])))
		r["path"] = pts
	return _migrate({"state": st}, 1)


static func _looks_valid(st: Variant) -> bool:
	if not (st is Dictionary):
		return false
	for key: String in ["tick", "width", "height", "tiles", "towns", "industries", "stations", "routes", "vehicles", "companies"]:
		if not st.has(key):
			return false
	return (st["tiles"] as Array).size() == int(st["width"]) * int(st["height"]) and not (st["companies"] as Array).is_empty()


# JSON은 정수를 실수로 읽으므로 정수였던 값을 되돌린다.
static func _restore_ints(v: Variant) -> Variant:
	if v is Dictionary:
		for k: Variant in v:
			v[k] = _restore_ints(v[k])
	elif v is Array:
		for i: int in range((v as Array).size()):
			v[i] = _restore_ints(v[i])
	elif v is float and v == floorf(v) and absf(v) < 9.0e15:
		return int(v)
	return v


static func _migrate(payload: Dictionary, version: int) -> Dictionary:
	if version < 2:
		_from_v1(payload["state"])
		payload["from_v1"] = true
	if version < 3:
		_from_v2(payload["state"])
		payload["old"] = true
	return payload


# 버전 2에는 임무, 부속 사업, 새 화물, 편성 길이가 없었다. 있던 것은 그대로 두고 빈 값만 채운다.
static func _from_v2(st: Dictionary) -> void:
	st.merge({"ext": {}, "mission": {}, "modifiers": []})
	(st["config"] as Dictionary).merge({"mission": "", "perks": []})
	for c: String in GameData.CARGOS:
		(st["market_mult"] as Dictionary).get_or_add(c, 1.0)
	for c: Dictionary in st["companies"]:
		c.merge({"by_mode": {}, "by_cargo": {}, "side_income": 0, "freight_delivered": 0})
	for s: Dictionary in st["stations"]:
		s.merge({"cells": [Vector2i(int(s["x"]), int(s["y"]))], "axis": "", "cover": {}, "radius": 4 if s["kind"] in ["airport", "hyperloop"] else 3, "platforms": Balance.PLATFORMS_START})
	for v: Dictionary in st["vehicles"]:
		if not GameData.has_vehicle(v["spec_id"]):
			continue
		var u: Dictionary = GameData.consist(GameData.get_vehicle_spec(v["spec_id"]), 0)
		v.merge({"cars": int(u["cars"]), "len": 1, "price": int(GameData.get_vehicle_spec(v["spec_id"])["cost"]), "accel": 1.0, "plats": {}, "total_profit": 0})


# 버전 1에는 없던 값을 채운다. 돈·시설·노선은 그대로 두고, 차량은 첫 역에서 다시 출발한다.
static func _from_v1(st: Dictionary) -> void:
	st.merge({"undo_stack": [], "modifiers": [], "goal_index": 0, "game_over": {}, "driving": {}, "news": []}, true)
	st["active_dilemma"] = {}
	for c: Dictionary in st["companies"]:
		c.erase("max_loan")
		c.merge({"red_months": 0, "report": {}, "worth_history": [], "vehicles_bought": 0, "freight_delivered": 0})
	for t: Dictionary in st["towns"]:
		t.merge({"served": 0})
	for i: Dictionary in st["industries"]:
		i["name"] = GameData.INDUSTRIES[i["kind"]]["name"]
	var town_names: Array = GameData.GLOBAL_TOWNS
	for s: Dictionary in st["stations"]:
		var base: String = "Central"
		for n: String in town_names:
			if String(s["name"]).begins_with(n):
				base = n
		s.merge({"base": base, "cost": int(GameData.COSTS["stations"][s["kind"]])})
	for r: Dictionary in st["routes"]:
		r.merge({"stops": [0, (r["path"] as Array).size() - 1], "status": "ok", "wait_full": false, "rev": 0, "cost": 0, "waits": 0, "last_rev": 0, "last_cost": 0, "last_waits": 0, "pace": PackedFloat32Array()})
	var num: int = 0
	for v: Dictionary in st["vehicles"]:
		num += 1
		v.merge({"num": num, "next": -1, "v": 0.0, "loads": [], "born": 0, "waited": 0, "body": [], "ahead": [], "run": [], "run_key": ""})
		v["path_index"] = 0
		v["direction"] = 1
		v["state"] = "loading"
		v["timer"] = 10
