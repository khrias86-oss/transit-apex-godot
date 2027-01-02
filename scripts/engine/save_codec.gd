class_name SaveCodec
extends RefCounted

# 저장 파일: 4바이트 표식 + 버전 + 압축된 상태. 형식을 바꾸면 VERSION을 올리고 _migrate에 변환을 더한다.
# 쓰는 도중 앱이 꺼져도 이전 저장이 남도록 임시 파일에 쓴 뒤 바꿔 넣고, 직전 저장은 .bak로 둔다.

const MAGIC: String = "TAPX"
const VERSION: int = 4


static func write(eng: TycoonEngine, path: String) -> Dictionary:
	# 300×300 대륙 지도에서도 압축 저장 크기가 3MB를 넘지 않도록 바뀌지 않은 바다 칸을 묶어 적는다.
	# state 사전을 얕게 복사하고 tiles 키를 제자리에 유지해 불러온 뒤 키 순서와 state_hash가 완전히 같게 한다.
	var st_copy: Dictionary = eng.state.duplicate(false)
	st_copy["undo_stack"] = []
	st_copy["driving"] = {}
	st_copy["tiles"] = _pack_tiles(eng.state["tiles"])
	var payload: Dictionary = {
		"state": st_copy,
		"rng_state": eng.rng.state,
		"tiles_packed": true
	}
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
	if not (payload is Dictionary):
		return {}
	var st: Variant = payload.get("state")
	if bool(payload.get("tiles_packed", false)) and st is Dictionary:
		var d: Dictionary = st
		if not (d.get("tiles") is Array):
			return {}
		var unpacked: Array[Dictionary] = _unpack_tiles(d["tiles"], int(d.get("width", 0)), int(d.get("height", 0)))
		if unpacked.is_empty():
			return {}
		d["tiles"] = unpacked
	if not _looks_valid(st):
		return {}
	return _migrate(payload, version)


# 기본 13개 키만 가진 순수 바다 칸인지 판별한다(다리·시설·추가 키가 있으면 원형 그대로 저장).
static func _is_plain_water(t: Dictionary) -> bool:
	return t.size() == 13 and t["terrain"] == "water" and int(t["elevation"]) == 0 \
		and t["rail_owner"] == "" and int(t["rail_level"]) == 0 and t["road_owner"] == "" \
		and t["bridge"] == "" and t["tunnel"] == "" and not bool(t["damaged"]) \
		and t["town_id"] == "" and t["industry_id"] == "" and t["station_id"] == ""


# 연속된 순수 바다 칸을 정수 길이로 묶어 저장 용량과 직렬화 시간을 줄인다.
static func _pack_tiles(tiles: Array) -> Array:
	var out: Array = []
	var run: int = 0
	for t: Dictionary in tiles:
		if _is_plain_water(t):
			run += 1
		else:
			if run > 0:
				out.append(run)
				run = 0
			out.append(t)
	if run > 0:
		out.append(run)
	return out


# 묶인 바다 칸(정수 길이)을 원래 x, y 좌표의 타일 사전으로 무손실 복원한다.
static func _unpack_tiles(rle: Array, w: int, h: int) -> Array[Dictionary]:
	if w <= 0 or h <= 0:
		return []
	var limit: int = w * h
	var tiles: Array[Dictionary] = []
	tiles.resize(limit)
	var idx: int = 0
	for item: Variant in rle:
		if item is int:
			var count: int = int(item)
			if count <= 0 or idx + count > limit:
				return []
			for _k: int in range(count):
				tiles[idx] = {
					"x": idx % w, "y": idx / w,
					"terrain": "water", "elevation": 0,
					"rail_owner": "", "rail_level": 0, "road_owner": "",
					"bridge": "", "tunnel": "", "damaged": false,
					"town_id": "", "industry_id": "", "station_id": ""
				}
				idx += 1
		elif item is Dictionary:
			if idx >= limit:
				return []
			tiles[idx] = item
			idx += 1
		else:
			return []
	return tiles if idx == limit else ([] as Array[Dictionary])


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
