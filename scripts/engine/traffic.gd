class_name Traffic
extends RefCounted

# 선로 점유. 열차가 서로 부딪히지 않게 하고, 노선 설계가 수송량을 가르게 한다.
#  - 단선 구간: 한 번에 한 방향만 쓴다. 역이나 교행 구간에서 기다렸다가 구간 전체를 예약하고 들어간다.
#  - 복선 구간: 방향마다 선로가 따로 있다. 연속 3칸 이상이면 교행 구간으로 쓸 수 있다.
#  - 역: 승강장 하나에 열차 하나. 떠나기 전에 다음 역의 승강장까지 잡아야 출발한다.
#    승강장이 꽉 찬 역에서 오래 막힌 열차는 대기선으로 비켜난다. 그래서 역이 서로 꽉 차도 영원히 멈추지 않는다.
# 단선에 들어간 열차는 나갈 자리까지 미리 잡아 두므로 서로 마주 보고 멈추는 일이 생기지 않는다.

const STATION: int = 0
const SINGLE: int = 1
const DOUBLE: int = 2
const TRAIN_TILES: int = 2   # 길이를 모르는 옛 저장의 열차가 차지하는 칸
const GAP_TILES: int = 3     # 앞 열차 꼬리 뒤 최소 1칸 이상 비워 두기 위한 간격(이동 중 1칸 지연 포함)
const LOOP_MIN: int = 3      # 교행 구간으로 인정하는 최소 연속 복선
const PATIENCE: int = 150    # 이만큼(틱) 기다린 열차는 막힌 구간의 다음 차례를 맡아 둔다
const DOUBLE_WISH: int = 1000000000  # 복선 구간의 차례는 칸 번호와 겹치지 않게 이만큼 더해 적는다
const KNOT_AFTER: int = 300  # 이만큼(틱) 막힌 열차는 선로가 엇갈리는 칸을 먼저 지나간다
const YARD_AFTER: int = 40   # 이만큼(틱) 막히면 승강장을 비우고 대기선으로 간다


static func applies_to(route: Dictionary) -> bool:
	return route["mode"] == "rail" or route["mode"] == "hyperloop"


# 칸마다 역·단선·복선을 정하고, 정방향이 쓰는 복선 쪽(0 또는 1)을 정한다.
static func describe_path(eng: TycoonEngine, route: Dictionary) -> void:
	var path: Array = route["path"]
	var n: int = path.size()
	var kinds := PackedByteArray()
	var lanes := PackedByteArray()
	var ids := PackedInt32Array()
	var halts := PackedStringArray()
	var w: int = int(eng.state["width"])
	for i: int in range(n):
		var p := Vector2i(path[i])
		var t: Dictionary = eng.tile_at(p)
		ids.append(p.y * w + p.x)
		halts.append(t["station_id"])
		kinds.append(STATION if t["station_id"] != "" else (DOUBLE if int(t["rail_level"]) >= 2 else SINGLE))
		var before: int = _side(Vector2i(path[maxi(0, i - 1)]) - p)
		var after: int = _side(Vector2i(path[mini(n - 1, i + 1)]) - p)
		lanes.append(0 if before < after else 1)
	# 짧은 복선은 열차가 비켜 설 수 없으므로 단선으로 본다
	var i0: int = 0
	while i0 < n:
		if kinds[i0] != DOUBLE:
			i0 += 1
			continue
		var i1: int = i0
		while i1 < n and kinds[i1] == DOUBLE:
			i1 += 1
		var touches_stations: bool = i0 > 0 and i1 < n and kinds[i0 - 1] == STATION and kinds[i1] == STATION
		if i1 - i0 < LOOP_MIN and not touches_stations:
			for k: int in range(i0, i1):
				kinds[k] = SINGLE
		i0 = i1
	route["kinds"] = kinds
	route["lanes"] = lanes
	route["tile_ids"] = ids
	route["halts"] = halts


# ===== 승강장 =====
static func platform_count(st: Dictionary) -> int:
	return int(st.get("platforms", Balance.PLATFORMS_START))


static func trains_at(eng: TycoonEngine, sid: String) -> int:
	return (eng.occ_plat.get(sid, {}) as Dictionary).size()


# 역의 빈 승강장 하나를 맡는다. 이미 맡았으면 그대로 둔다.
static func _claim(eng: TycoonEngine, v: Dictionary, sid: String) -> bool:
	var held: Dictionary = eng.occ_plat.get_or_add(sid, {})
	if held.has(v["id"]):
		return true
	var used: Array = held.values()
	for no: int in range(platform_count(eng._find_station(sid))):
		if not used.has(no):
			held[v["id"]] = no
			v["plats"][sid] = no
			return true
	return false


# 복선으로 떠나며 미리 맡은 승강장은, 갈림길에서 앞으로 끼어든 열차가 먼저 닿으면 내준다. 안 그러면 뒤차 몫을 앞차가 막고 선다
static func _take_early(eng: TycoonEngine, v: Dictionary, sid: String) -> bool:
	if (v["body"] as Array).is_empty():
		return false
	for u: Dictionary in eng.state["vehicles"]:
		if u.get("early", "") == sid and u["id"] != v["id"] and (u["plats"] as Dictionary).has(sid):
			u["early"] = ""
			_give_up(eng, u, sid)
			return _claim(eng, v, sid)
	return false


static func _give_up(eng: TycoonEngine, v: Dictionary, sid: String) -> void:
	(v["plats"] as Dictionary).erase(sid)
	if eng.occ_plat.has(sid):
		(eng.occ_plat[sid] as Dictionary).erase(v["id"])


# 서 있는 역에서 짐을 싣고 내릴 승강장이 있는가. 없으면 빈자리를 잡아 본다.
static func at_platform(eng: TycoonEngine, v: Dictionary, route: Dictionary) -> bool:
	return _claim(eng, v, route["halts"][v["path_index"]])


# 떠날 길이 막힌 채 꽉 찬 역의 승강장을 붙들고 있으면 대기선으로 비켜난다.
static func yield_platform(eng: TycoonEngine, v: Dictionary, route: Dictionary) -> void:
	var sid: String = route["halts"][v["path_index"]]
	if sid == "" or int(v["waited"]) < YARD_AFTER or not (v["plats"] as Dictionary).has(sid):
		return
	if trains_at(eng, sid) >= platform_count(eng._find_station(sid)):
		_give_up(eng, v, sid)
	# 지나가는 역에 머리만 넣고 기다리면 꼬리가 외길을 막아 모두 멈춘다. 역 안으로 다 들어온 것으로 보고 길을 내준다
	if not (v["body"] as Array).is_empty():
		release_track(eng, v)


# 열차가 차지하는 칸 수. 기관차와 차량 길이에서 나온다.
static func tiles_of(v: Dictionary) -> int:
	return int(v.get("len", TRAIN_TILES))


static func _side(d: Vector2i) -> int:
	if d.x > 0: return 0
	if d.x < 0: return 1
	if d.y > 0: return 2
	return 3


static func _body_key(route: Dictionary, i: int, dir: int) -> int:
	var lane: int = 2
	if route["kinds"][i] == DOUBLE:
		lane = int(route["lanes"][i]) if dir > 0 else 1 - int(route["lanes"][i])
	return int(route["tile_ids"][i]) * 4 + lane


# 단선에 들어갈 때 v["ahead"]에는 나갈 교행 구간의 첫 칸을 적어 자리를 맡아 둔다.
# 다음 칸 j로 들어가도 되는지 묻고, 되면 자리를 잡는다.
static func request(eng: TycoonEngine, v: Dictionary, route: Dictionary, j: int, dir: int) -> bool:
	var kinds: PackedByteArray = route["kinds"]
	if kinds[j] == STATION:
		var leaving: bool = (route["stops"] as Array).has(j - dir) and (v["body"] as Array).is_empty()
		# 이미 이 역 정차 칸을 떠나 남은 승강장 칸을 빠져나가는 중이면 승강장을 다시 요구하지 않는다
		var exiting: bool = not leaving and (v["body"] as Array).is_empty() and kinds[j - dir] == STATION and route["halts"][j - dir] == route["halts"][j] and _past_stop(route, j - dir, dir)
		# 짐을 다 싣고 대기선에 비켜 있던 열차는, 들어오는 열차가 승강장을 계속 채우면 영영 못 나간다. 오래 기다렸으면 대기선에서 바로 나간다
		if not exiting and not _claim(eng, v, route["halts"][j]) and not _take_early(eng, v, route["halts"][j]) and not (leaving and int(v["waited"]) > KNOT_AFTER):
			return false
		# 멈춰 있던 열차는 역을 나가는 길까지 비었을 때만 움직인다. 머리만 내밀고 서서 들어오는 열차를 막지 않는다
		if leaving and not _way_out(eng, v, route, j, dir):
			return false
		if v.get("early", "") == route["halts"][j]:
			v["early"] = ""
		if not (v["body"] as Array).is_empty():
			_pull_in(eng, v, route, j, dir)
		# 나가는 열차는 가려는 역의 승강장도 이미 잡아 두었다. 그것까지 놓으면 외길을 쥔 채 멈춘다
		if kinds[j - dir] != STATION:
			_leave_others(eng, v, route["halts"][j])
		return true
	for k: int in range(GAP_TILES):
		var idx: int = j + dir * k
		if idx < 0 or idx >= kinds.size() or kinds[idx] == STATION:
			break
		# 복선 끝에서는 그 너머 단선에 있는 맞은편 열차의 꼬리를 앞차로 보지 않는다
		if kinds[j] == DOUBLE and kinds[idx] == SINGLE:
			break
		var who: String = eng.occ_body.get(_body_key(route, idx, dir), "")
		if who != "" and who != v["id"] and not (int(v["waited"]) > KNOT_AFTER and _crosses(eng, who, route, idx, dir)):
			return false
	if kinds[j] == SINGLE and kinds[j - dir] != SINGLE and not _reserve_run(eng, v, route, j, dir):
		return false
	# 1칸 역(또는 정차하지 않고 지나는 역)에서 바로 복선으로 나갈 때도 짧은 복선 여유를 확인한다
	if kinds[j] == DOUBLE and kinds[j - dir] == STATION and not _past_stop(route, j - dir, dir) and not _room_beyond(eng, v, route, j, dir):
		return false
	_occupy(eng, v, route, j, dir)
	# 꼬리까지 빠져나온 뒤에야 승강장을 비운다
	# (서 있는 열차는 역 가운데에 맞춰 서므로 길이의 절반만큼 더 나가야 비워진다)
	var tail: int = j - dir * (tiles_of(v) + (tiles_of(v) + 1) / 2)
	if tail >= 0 and tail < kinds.size() and kinds[tail] == STATION and kinds[tail + dir] != STATION:
		_give_up(eng, v, route["halts"][tail])
	return true


# 역 칸 at이 같은 역의 정차 칸을 이미 지나 빠져나가는 쪽에 있는가
static func _past_stop(route: Dictionary, at: int, dir: int) -> bool:
	var kinds: PackedByteArray = route["kinds"]
	var halts: PackedStringArray = route["halts"]
	var stops: Array = route["stops"]
	var sid: String = halts[at]
	var k: int = at - dir
	while k >= 0 and k < kinds.size() and kinds[k] == STATION and halts[k] == sid:
		if stops.has(k):
			return true
		k -= dir
	return false


static func _way_out(eng: TycoonEngine, v: Dictionary, route: Dictionary, j: int, dir: int) -> bool:
	var kinds: PackedByteArray = route["kinds"]
	var e: int = j
	while e >= 0 and e < kinds.size() and kinds[e] == STATION:
		e += dir
	if e < 0 or e >= kinds.size():
		return true
	# 같은 역에서 같은 출구 선로로 이미 빠져나가고 있는 열차가 있으면 승강장에서 기다린다(역 앞 겹침 방지)
	if _throat_busy(eng, v, route, e, dir):
		return false
	# 같은 노선·같은 역에서 더 오래 기다리며 출발 자격이 생긴 열차에게 차례를 양보한다(후순위 열차 굶주림 방지)
	if _senior_at_stop(eng, v, route, j - dir, dir):
		return false
	for k: int in range(GAP_TILES):
		var idx: int = e + dir * k
		if idx < 0 or idx >= kinds.size() or kinds[idx] == STATION:
			break
		if kinds[e] == DOUBLE and kinds[idx] == SINGLE:
			break
		var who: String = eng.occ_body.get(_body_key(route, idx, dir), "")
		if who != "" and who != v["id"]:
			return false
	if kinds[e] == SINGLE:
		return _reserve_run(eng, v, route, e, dir)
	return _room_beyond(eng, v, route, e, dir)


# 같은 출구 선로(e)로 향하며 아직 역 안 출구 칸을 빠져나가는 중인 다른 열차가 있는가
static func _throat_busy(eng: TycoonEngine, v: Dictionary, route: Dictionary, e: int, dir: int) -> bool:
	var exit_bk: int = _body_key(route, e, dir)
	var exit_tid: int = int(route["tile_ids"][e])
	var single_exit: bool = route["kinds"][e] == SINGLE
	for u: Dictionary in eng.state["vehicles"]:
		if u["id"] == v["id"] or u["state"] == "loading" or u["state"] == "stranded" or u["state"] == "backing":
			continue
		if not (u["body"] as Array).is_empty():
			continue
		var ur: Dictionary = eng._find_route(u["route_id"])
		if ur.is_empty() or not applies_to(ur):
			continue
		var uk: PackedByteArray = ur["kinds"]
		var ui: int = int(u["next"]) if int(u["next"]) >= 0 else int(u["path_index"])
		if ui < 0 or ui >= uk.size() or uk[ui] != STATION:
			continue
		var ud: int = int(u["direction"])
		if not _past_stop(ur, ui, ud):
			continue
		var ue: int = ui
		while ue >= 0 and ue < uk.size() and uk[ue] == STATION:
			ue += ud
		if ue < 0 or ue >= uk.size():
			continue
		if (single_exit and int(ur["tile_ids"][ue]) == exit_tid) or _body_key(ur, ue, ud) == exit_bk:
			return true
	return false


# 같은 노선·같은 정차역에서 더 오래 기다린 출발 가능 열차가 있는지 확인한다
static func _senior_at_stop(eng: TycoonEngine, v: Dictionary, route: Dictionary, stop_idx: int, dir: int) -> bool:
	var sid: String = String(route["halts"][stop_idx])
	var my_wait: int = int(v["waited"])
	for u: Dictionary in eng.state["vehicles"]:
		if u["id"] == v["id"] or u["route_id"] != v["route_id"] or u["state"] != "waiting":
			continue
		if int(u["path_index"]) != stop_idx or int(u["direction"]) != dir or not (u["body"] as Array).is_empty():
			continue
		var uw: int = int(u["waited"])
		if uw <= my_wait + 10:
			continue
		if (u["plats"] as Dictionary).has(sid) or uw > KNOT_AFTER:
			return true
	return false


# 앞선 열차나 만석 역 신호까지의 남은 칸 수(부드러운 감속용, 상태는 바꾸지 않는다)
static func signal_room(eng: TycoonEngine, v: Dictionary, route: Dictionary, dir: int) -> float:
	var kinds: PackedByteArray = route["kinds"]
	var at: int = int(v["next"]) if int(v["next"]) >= 0 else int(v["path_index"])
	if at < 0 or at >= kinds.size():
		return INF
	for step: int in range(1, 5):
		var j: int = at + dir * step
		if j < 0 or j >= kinds.size():
			break
		if kinds[j] == STATION:
			if kinds[j - dir] != STATION:
				var sid: String = route["halts"][j]
				if not (v["plats"] as Dictionary).has(sid) and trains_at(eng, sid) >= platform_count(eng._find_station(sid)):
					return float(step - 1)
			break
		for k: int in range(GAP_TILES):
			var idx: int = j + dir * k
			if idx < 0 or idx >= kinds.size() or kinds[idx] == STATION:
				break
			if kinds[j] == DOUBLE and kinds[idx] == SINGLE:
				break
			var who: String = eng.occ_body.get(_body_key(route, idx, dir), "")
			if who != "" and who != v["id"]:
				return float(step - 1)
		if kinds[j] == SINGLE and kinds[j - dir] != SINGLE:
			var tid: int = int(route["tile_ids"][j])
			if eng.occ_run.has(tid) and eng.occ_run[tid]["k"] != _run_key(route, j, dir):
				return float(step - 1)
	return INF


# 역과 역 사이 복선이 짧으면, 저쪽 역이 꽉 찼을 때 꼬리가 이 역에 걸린 채 선다. 양쪽이 그러면 서로 승강장을 쥐고 영영 멈춘다.
# 열차가 통째로 들어설 자리가 없으면 저쪽 승강장부터 잡고 나간다.
static func _room_beyond(eng: TycoonEngine, v: Dictionary, route: Dictionary, e: int, dir: int) -> bool:
	var kinds: PackedByteArray = route["kinds"]
	var keys: Dictionary = {}
	var m: int = e
	while m >= 0 and m < kinds.size() and kinds[m] == DOUBLE:
		keys[_body_key(route, m, dir)] = true
		m += dir
	if m < 0 or m >= kinds.size() or kinds[m] != STATION:
		return true
	var need: int = tiles_of(v) + (tiles_of(v) + 1) / 2 + GAP_TILES
	var used: int = _tiles_in(eng, keys, v["id"])
	if used + need <= keys.size():
		_drop_wish(eng, v)
		return true
	# 더 오래 기다린 열차가 이 구간을 바라면 먼저 보낸다
	var turn: int = DOUBLE_WISH + _body_key(route, e, dir)
	if eng.wishes.has(turn) and _senior(eng.wishes[turn], v):
		return false
	# 앞에 이미 다른 열차가 있으면 그 열차 몫의 승강장을 가로채게 되므로 기다린다
	if used == 0 and _claim(eng, v, route["halts"][m]):
		v["early"] = route["halts"][m]
		_drop_wish(eng, v)
		return true
	_wish(eng, v, turn)
	return false


# 그 칸에 있는 열차가 이 열차와 다른 데서 와서 다른 데로 가는가(선로가 엇갈리는 자리).
# 엇갈림에서 서로 꼬리를 물고 멈추면 아무도 못 움직인다. 오래 막힌 열차만 엇갈리는 칸을 먼저 지나간다.
static func _crosses(eng: TycoonEngine, who: String, route: Dictionary, idx: int, dir: int) -> bool:
	var u: Dictionary = {}
	for x: Dictionary in eng.state["vehicles"]:
		if x["id"] == who:
			u = x
			break
	if u.is_empty():
		return false
	var other: Dictionary = eng._find_route(u["route_id"])
	var ids: PackedInt32Array = other["tile_ids"]
	var d: int = int(u["direction"])
	var at: int = int(u["next"]) if int(u["next"]) >= 0 else int(u["path_index"])
	for _k: int in range(tiles_of(u) + 2):
		if at < 0 or at >= ids.size():
			return false
		if ids[at] == int(route["tile_ids"][idx]):
			return _id_at(ids, at + d) != _id_at(route["tile_ids"], idx + dir) and _id_at(ids, at - d) != _id_at(route["tile_ids"], idx - dir)
		at -= d
	return false


static func _id_at(ids: PackedInt32Array, i: int) -> int:
	return ids[i] if i >= 0 and i < ids.size() else -1


static func _leave_others(eng: TycoonEngine, v: Dictionary, keep: String) -> void:
	for sid: String in (v["plats"] as Dictionary).keys():
		if sid != keep:
			_give_up(eng, v, sid)


static func _run_key(route: Dictionary, j: int, dir: int) -> String:
	var leg: int = 0
	for s: int in route["stops"]:
		if (dir > 0 and s < j) or (dir < 0 and s <= j):
			leg += 1
	return "%s:%d:%d" % [route["id"], dir, leg]


static func _reserve_run(eng: TycoonEngine, v: Dictionary, route: Dictionary, j: int, dir: int) -> bool:
	var kinds: PackedByteArray = route["kinds"]
	var key: String = _run_key(route, j, dir)
	var tiles: Array = []
	var entry: int = -1
	var from_station: bool = kinds[j - dir] == STATION
	var idx: int = j
	while true:
		while idx >= 0 and idx < kinds.size() and kinds[idx] == SINGLE:
			var tid: int = route["tile_ids"][idx]
			if eng.occ_run.has(tid) and eng.occ_run[tid]["k"] != key:
				_wish(eng, v, tid)
				return false
			# 역에서 막 나서는 열차는 더 오래 기다린 열차에게 양보한다. 이미 선로 위에 있는 열차는 양보하지 않는다(멈춤 방지)
			if from_station and not (v["run"] as Array).has(tid) and eng.wishes.has(tid) and _senior(eng.wishes[tid], v):
				return false
			if not (v["run"] as Array).has(tid):
				tiles.append(tid)
			idx += dir
		if idx < 0 or idx >= kinds.size():
			break
		# 단선 끝이 역이면 거기 승강장을 먼저 잡는다
		if kinds[idx] == STATION:
			if not _claim(eng, v, route["halts"][idx]):
				_drop_wish(eng, v)
				return false
			break
		# 나갈 곳이 교행 구간이면, 거기에 이 열차까지 들어갈 자리가 있어야 한다
		var lane_keys: Dictionary = {}
		var m: int = idx
		while m >= 0 and m < kinds.size() and kinds[m] == DOUBLE:
			lane_keys[_body_key(route, m, dir)] = true
			m += dir
		var ends_at_station: bool = m >= 0 and m < kinds.size() and kinds[m] == STATION
		if lane_keys.size() >= tiles_of(v):
			# 자리가 모자라도 바로 이어진 역의 승강장을 잡을 수 있으면 지나갈 수 있다
			if _tiles_in(eng, lane_keys, v["id"]) + tiles_of(v) > lane_keys.size() \
					and not (ends_at_station and _claim(eng, v, route["halts"][m])):
				if ends_at_station:
					_drop_wish(eng, v)
				else:
					_wish(eng, v, int(route["tile_ids"][idx - dir]))
				return false
			if ends_at_station and (v["plats"] as Dictionary).has(route["halts"][m]):
				v["early"] = route["halts"][m]
			entry = _body_key(route, idx, dir)
			break
		# 교행 구간이 열차보다 짧으면 비켜 설 수 없다. 그 너머 대피할 곳까지 이어서 예약한다
		idx = m
	_drop_wish(eng, v)
	v["run_key"] = key
	for tid: int in tiles:
		_add_run(eng, tid, key)
		v["run"].append(tid)
	if entry >= 0 and not (v["ahead"] as Array).has(entry):
		v["ahead"].append(entry)
	return true


# 이 복선 쪽에 이미 있거나 들어오기로 한 다른 열차들이 쓰는 칸(앞뒤 간격 한 칸 포함)
static func _tiles_in(eng: TycoonEngine, keys: Dictionary, except: String) -> int:
	var n: int = 0
	for u: Dictionary in eng.state["vehicles"]:
		if u["id"] == except:
			continue
		for k: int in (u["body"] as Array) + (u["ahead"] as Array):
			if keys.has(k):
				n += tiles_of(u) + 1
				break
	return n


# 막힌 칸의 다음 차례를 맡는다. 가장 오래 기다린 열차가 맡으므로 서로 양보하다 멈추는 일이 없다.
static func _wish(eng: TycoonEngine, v: Dictionary, tid: int) -> void:
	if int(v["waited"]) < PATIENCE:
		return
	if int(v.get("wish", -1)) != tid:
		_drop_wish(eng, v)
	if not eng.wishes.has(tid) or _senior(v, eng.wishes[tid]):
		if eng.wishes.has(tid):
			eng.wishes[tid]["wish"] = -1
		eng.wishes[tid] = v
		v["wish"] = tid


# a가 b보다 오래 기다렸나. 같으면 번호가 빠른 쪽
static func _senior(a: Dictionary, b: Dictionary) -> bool:
	if a["id"] == b["id"]:
		return false
	return int(a["waited"]) > int(b["waited"]) if int(a["waited"]) != int(b["waited"]) else int(a["num"]) < int(b["num"])


static func _drop_wish(eng: TycoonEngine, v: Dictionary) -> void:
	var tid: int = int(v.get("wish", -1))
	if tid >= 0:
		if eng.wishes.has(tid) and eng.wishes[tid]["id"] == v["id"]:
			eng.wishes.erase(tid)
		v["wish"] = -1


static func _add_run(eng: TycoonEngine, tid: int, key: String) -> void:
	if eng.occ_run.has(tid):
		eng.occ_run[tid]["n"] += 1
	else:
		eng.occ_run[tid] = {"k": key, "n": 1}


static func _drop_run(eng: TycoonEngine, tid: int) -> void:
	if eng.occ_run.has(tid):
		eng.occ_run[tid]["n"] -= 1
		if int(eng.occ_run[tid]["n"]) <= 0:
			eng.occ_run.erase(tid)


# 머리가 역에 들어서도 꼬리는 아직 역 밖 선로에 있다. 다 들어올 때까지 그 칸을 놓지 않아야 뒤차가 꼬리를 뚫고 들어오지 않는다
static func _pull_in(eng: TycoonEngine, v: Dictionary, route: Dictionary, j: int, dir: int) -> void:
	var kinds: PackedByteArray = route["kinds"]
	var keep_body: Array = []
	var keep_run: Array = []
	for k: int in range(1, tiles_of(v)):
		var idx: int = j - dir * k
		if idx < 0 or idx >= kinds.size():
			break
		if kinds[idx] == STATION:
			if keep_body.is_empty():
				continue
			break
		keep_body.append(_body_key(route, idx, dir))
		keep_run.append(int(route["tile_ids"][idx]))
	for bk: int in v["body"]:
		if not keep_body.has(bk) and eng.occ_body.get(bk, "") == v["id"]:
			eng.occ_body.erase(bk)
	v["body"] = (v["body"] as Array).filter(func(bk: int) -> bool: return keep_body.has(bk))
	for tid: int in v["run"]:
		if not keep_run.has(tid):
			_drop_run(eng, tid)
	v["run"] = (v["run"] as Array).filter(func(tid: int) -> bool: return keep_run.has(tid))
	v["ahead"] = []


static func _occupy(eng: TycoonEngine, v: Dictionary, route: Dictionary, j: int, dir: int) -> void:
	var kinds: PackedByteArray = route["kinds"]
	var keys: Array = []
	for k: int in range(tiles_of(v)):
		var idx: int = j - dir * k
		if idx < 0 or idx >= kinds.size() or kinds[idx] == STATION:
			break
		keys.append(_body_key(route, idx, dir))
	for old: int in v["body"]:
		if not keys.has(old) and eng.occ_body.get(old, "") == v["id"]:
			eng.occ_body.erase(old)
	for bk: int in keys:
		eng.occ_body[bk] = v["id"]
		(v["ahead"] as Array).erase(bk)
	v["body"] = keys
	var tail: int = j - dir * tiles_of(v)
	if tail >= 0 and tail < kinds.size():
		var tid: int = route["tile_ids"][tail]
		if (v["run"] as Array).has(tid):
			(v["run"] as Array).erase(tid)
			_drop_run(eng, tid)


# 선로와 승강장을 모두 놓는다(매각, 노선 변경).
static func release(eng: TycoonEngine, v: Dictionary) -> void:
	release_track(eng, v)
	_drop_wish(eng, v)
	_leave_others(eng, v, "")


# 선로만 놓는다(역 도착).
static func release_track(eng: TycoonEngine, v: Dictionary) -> void:
	for bk: int in v["body"]:
		if eng.occ_body.get(bk, "") == v["id"]:
			eng.occ_body.erase(bk)
	for tid: int in v["run"]:
		_drop_run(eng, tid)
	v["body"] = []
	v["ahead"] = []
	v["run"] = []


# 선로 종류만 바뀌었을 때(예: 단선을 복선으로) 달리던 열차의 자리를 새 기준으로 다시 잡는다.
static func reseat(eng: TycoonEngine, v: Dictionary, route: Dictionary) -> void:
	release_track(eng, v)
	var i: int = int(v["path_index"])
	var dir: int = int(v["direction"])
	if route["kinds"][i] == STATION and int(v["next"]) < 0:
		return
	var at: int = int(v["next"]) if int(v["next"]) >= 0 else i
	if route["kinds"][at] == STATION or v["state"] == "backing":
		return
	var key: String = _run_key(route, at, dir)
	if _clash(eng, v, route, at, dir, key):
		Unstick.send_back(eng, v, route)
		return
	_occupy(eng, v, route, at, dir)
	v["run_key"] = key
	# 아직 외길에 걸쳐 있는 꼬리도 자리를 지킨다. 그러지 않으면 맞은편 열차가 들어와 마주 선다
	for k: int in range(1, tiles_of(v)):
		var back: int = at - dir * k
		if back < 0 or back >= route["kinds"].size() or route["kinds"][back] == STATION:
			break
		if route["kinds"][back] == SINGLE:
			_add_run(eng, route["tile_ids"][back], key)
			v["run"].append(route["tile_ids"][back])
	var idx: int = at
	while idx >= 0 and idx < route["kinds"].size() and route["kinds"][idx] == SINGLE:
		_add_run(eng, route["tile_ids"][idx], key)
		v["run"].append(route["tile_ids"][idx])
		idx += dir


# 새로 잡을 자리에 이미 다른 열차가 있거나, 맞은편 열차가 맡은 외길인가
static func _clash(eng: TycoonEngine, v: Dictionary, route: Dictionary, at: int, dir: int, key: String) -> bool:
	var kinds: PackedByteArray = route["kinds"]
	for k: int in range(tiles_of(v)):
		var i: int = at - dir * k
		if i < 0 or i >= kinds.size() or kinds[i] == STATION:
			break
		var who: String = eng.occ_body.get(_body_key(route, i, dir), "")
		if who != "" and who != v["id"]:
			return true
		if kinds[i] == SINGLE and eng.occ_run.has(route["tile_ids"][i]) and eng.occ_run[route["tile_ids"][i]]["k"] != key:
			return true
	var idx: int = at
	while idx >= 0 and idx < kinds.size() and kinds[idx] == SINGLE:
		if eng.occ_run.has(route["tile_ids"][idx]) and eng.occ_run[route["tile_ids"][idx]]["k"] != key:
			return true
		idx += dir
	return false


# 저장을 불러온 뒤 차량 기록에서 점유 상태를 다시 만든다.
static func rebuild(eng: TycoonEngine) -> void:
	eng.occ_body.clear()
	eng.occ_run.clear()
	eng.occ_plat.clear()
	eng.wishes.clear()
	for v: Dictionary in eng.state["vehicles"]:
		for bk: int in v["body"]:
			eng.occ_body[bk] = v["id"]
		if int(v.get("wish", -1)) >= 0:
			eng.wishes[int(v["wish"])] = v
		for tid: int in v["run"]:
			_add_run(eng, tid, v["run_key"])
		for sid: String in v.get_or_add("plats", {}):
			eng.occ_plat.get_or_add(sid, {})[v["id"]] = int(v["plats"][sid])
	for route: Dictionary in eng.state["routes"]:
		if route["status"] != "ok":
			continue
		if applies_to(route):
			if not route.has("halts"):
				describe_path(eng, route)
			# 옛 저장(v2 및 bend 도입 이전 v3)에는 굽이 속도 제한이 비어 있으므로 경로에서 다시 셈한다
			if not route.has("bend"):
				route["bend"] = RouteSystem.bend_caps(route["path"], func(p: Vector2i) -> bool: return eng.tile_at(p)["station_id"] != "")
		if not route.has("fast"):
			var path: Array = route["path"]
			var fast := PackedByteArray()
			var key: String = "fast_" + String(route["mode"])
			for i: int in range(path.size() - 1):
				fast.append(1 if eng.tile_at(Vector2i(Vector2(path[i]).round())).get(key, false) and eng.tile_at(Vector2i(Vector2(path[i + 1]).round())).get(key, false) else 0)
			route["fast"] = fast
