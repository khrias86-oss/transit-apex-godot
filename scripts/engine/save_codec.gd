class_name SaveCodec
extends RefCounted

# 저장 파일: 4바이트 표식 + 버전 + 압축된 상태. 형식을 바꾸면 VERSION을 올리고 _migrate에 변환을 더한다.
# 쓰는 도중 앱이 꺼져도 이전 저장이 남도록 임시 파일에 쓴 뒤 바꿔 넣고, 직전 저장은 .bak로 둔다.

const MAGIC: String = "TAPX"
const VERSION: int = 2


static func write(eng: TycoonEngine, path: String) -> Dictionary:
	var payload: Dictionary = {
		"state": eng.state.duplicate(true),
		"rng_state": eng.rng.state
	}
	payload["state"]["undo_stack"] = []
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
		var st: Dictionary = payload["state"]
		if not st.has("undo_stack"):
			st["undo_stack"] = []
		for s: Dictionary in st["stations"]:
			s["base"] = s.get("base", s["name"])
			s["cost"] = s.get("cost", int(GameData.COSTS["stations"][s["kind"]]))
	return payload
