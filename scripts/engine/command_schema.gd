class_name CommandSchema
extends RefCounted

# 명령 형식 검사. 여기를 통과한 필드만 각 시스템으로 넘어가고, 모르는 필드는 버린다.
# 규칙: [타입, 필수 여부, 허용 범위]. 범위는 정수·실수면 [최소, 최대], 문자열이면 허용값 목록(빈 목록=제한 없음),
# 타일 목록·ID 목록이면 [최소 개수, 최대 개수].

const RAIL_MODES: Array = ["rail", "road", "hyperloop"]
const ALL_MODES: Array = ["rail", "road", "sea", "air", "hyperloop"]
const STATION_KINDS: Array = ["rail", "road", "port", "airport", "hyperloop"]
const STRATEGIES: Array = ["balanced", "direct", "flat", "manual"]
const MAX_MONEY: int = 1000000000

const RULES: Dictionary = {
	"SET_SPEED": {"speed": ["int", true, [0, 4]]},
	"BUILD_PATH": {
		"mode": ["str", true, RAIL_MODES],
		"from": ["tile", false, []],
		"to": ["tile", false, []],
		"waypoints": ["tiles", false, [2, 24]],
		"double": ["bool", false, []],
		"fast": ["bool", false, []],
		"strategy": ["str", false, STRATEGIES]
	},
	"BUILD_STATION": {"kind": ["str", true, STATION_KINDS], "x": ["coord", true, []], "y": ["coord", true, []], "length": ["int", false, [1, 8]], "axis": ["str", false, ["h", "v"]]},
	"ADD_PLATFORM": {"station_id": ["str", true, []]},
	"BULLDOZE": {"x": ["coord", true, []], "y": ["coord", true, []]},
	"UNDO": {},
	"CREATE_ROUTE": {
		"mode": ["str", true, ALL_MODES],
		"station_ids": ["ids", true, [2, 8]],
		"spec_id": ["str", false, []]
	},
	"BUILD_LINE": {
		"mode": ["str", true, ALL_MODES],
		"from": ["tile", true, []],
		"to": ["tile", true, []],
		"via": ["tiles", false, [0, 12]],
		"double": ["bool", false, []],
		"fast": ["bool", false, []],
		"spec_id": ["str", false, []],
		"count": ["int", false, [0, 8]],
		"cars": ["int", false, [0, 12]],
		"way": ["str", false, ["balanced", "direct"]],
		"platforms": ["int", false, [0, 6]],
		"loops": ["int", false, [-1, 6]]
	},
	"DELETE_ROUTE": {"route_id": ["str", true, []]},
	"NEXT_MISSION": {"mission": ["str", true, []]},
	"ADD_LOOP": {"route_id": ["str", true, []]},
	"DOUBLE_LINE": {"route_id": ["str", true, []]},
	"SET_WAIT_FULL": {"route_id": ["str", true, []], "on": ["bool", true, []]},
	"BUY_VEHICLE": {"route_id": ["str", true, []], "spec_id": ["str", true, []], "cars": ["int", false, [0, 12]]},
	"SELL_VEHICLE": {"vehicle_id": ["str", true, []]},
	"TRAIN_BACK": {"vehicle_id": ["str", true, []]},
	"TRAIN_HOME": {"vehicle_id": ["str", true, []]},
	"LINE_RENEW": {"route_id": ["str", true, []], "spec_id": ["str", true, []], "cars": ["int", false, [0, 12]]},
	"LINE_HOME": {"route_id": ["str", true, []]},
	"TAKE_LOAN": {"amount": ["int", true, [1, MAX_MONEY]]},
	"REPAY_LOAN": {"amount": ["int", true, [1, MAX_MONEY]]},
	"ISSUE_BOND": {"principal": ["int", true, [1, MAX_MONEY]]},
	"SET_DIVIDEND": {"rate": ["float", true, [0.0, 0.35]]},
	"LAUNCH_IPO": {"float_pct": ["int", true, [10, 49]]},
	"SECONDARY_OFFERING": {"percent": ["int", true, [1, 30]]},
	"BUYBACK_SHARES": {"percent": ["int", true, [1, 30]]},
	"TRADE_STOCK": {"target_id": ["str", true, []], "delta_pct": ["int", true, [-100, 100]]},
	"HOSTILE_TAKEOVER": {"target_id": ["str", true, []]},
	"INVEST_TECH": {"industry_id": ["str", true, []]},
	"INVEST_INDUSTRY": {"industry_id": ["str", true, []], "step": ["int", true, [1, 100]]},
	"UPGRADE_INDUSTRY": {"industry_id": ["str", true, []]},
	"RETROFIT_INDUSTRY": {"industry_id": ["str", true, []], "target_kind": ["str", true, []]},
	"FUND_INDUSTRY": {"kind": ["str", true, []], "x": ["coord", false, []], "y": ["coord", false, []]},
	"REPAIR_TRACK": {"x": ["coord", true, []], "y": ["coord", true, []]},
	"START_DRIVING": {"vehicle_id": ["str", true, []]},
	"DRIVE_CONTROL": {"throttle": ["float", true, [0.0, 1.0]], "brake": ["float", true, [0.0, 1.0]]},
	"STOP_DRIVING": {},
	"RESOLVE_DILEMMA": {"choice_id": ["str", true, []]},
	"ADVANCE_ERA": {}
}


# 성공하면 {"ok": true, "clean": 정리된 명령}, 실패하면 Msg.fail 형식을 돌려준다.
static func check(cmd: Dictionary, width: int, height: int) -> Dictionary:
	var type: Variant = cmd.get("type")
	if not (type is String):
		return Msg.fail("ERR_UNKNOWN_COMMAND")
	var found: Variant = RULES.get(type, Ext.rule_for(type))
	if found == null:
		return Msg.fail("ERR_UNKNOWN_COMMAND")
	var rules: Dictionary = found
	var clean: Dictionary = {"type": type}
	for field: String in rules:
		var rule: Array = rules[field]
		if not cmd.has(field):
			if rule[1]:
				return Msg.fail("ERR_MISSING_FIELD", [field])
			continue
		var res: Dictionary = _check_value(field, cmd[field], rule, width, height)
		if not res["ok"]:
			return res
		clean[field] = res["value"]
	return {"ok": true, "clean": clean}


static func _check_value(field: String, raw: Variant, rule: Array, width: int, height: int) -> Dictionary:
	var lim: Array = rule[2]
	match String(rule[0]):
		"int", "float":
			if not (raw is int or raw is float) or (raw is float and not is_finite(raw)):
				return Msg.fail("ERR_BAD_TYPE", [field])
			if rule[0] == "int" and raw is float and raw != floorf(raw):
				return Msg.fail("ERR_BAD_TYPE", [field])
			if raw < lim[0] or raw > lim[1]:
				return Msg.fail("ERR_OUT_OF_RANGE", [field])
			return {"ok": true, "value": int(raw) if rule[0] == "int" else float(raw)}
		"coord":
			if not (raw is int or raw is float):
				return Msg.fail("ERR_BAD_TYPE", [field])
			var size: int = width if field == "x" else height
			if int(raw) < 0 or int(raw) >= size:
				return Msg.fail("ERR_OFF_MAP")
			return {"ok": true, "value": int(raw)}
		"bool":
			if not (raw is bool):
				return Msg.fail("ERR_BAD_TYPE", [field])
			return {"ok": true, "value": raw}
		"str":
			if not (raw is String or raw is StringName):
				return Msg.fail("ERR_BAD_TYPE", [field])
			if not lim.is_empty() and not lim.has(String(raw)):
				return Msg.fail("ERR_OUT_OF_RANGE", [field])
			return {"ok": true, "value": String(raw)}
		"tile":
			return _check_tile(field, raw, width, height)
		"tiles":
			if not (raw is Array) or (raw as Array).size() < lim[0] or (raw as Array).size() > lim[1]:
				return Msg.fail("ERR_OUT_OF_RANGE", [field])
			var tiles: Array = []
			for p: Variant in raw:
				var one: Dictionary = _check_tile(field, p, width, height)
				if not one["ok"]:
					return one
				tiles.append(one["value"])
			return {"ok": true, "value": tiles}
		"ids":
			if not (raw is Array) or (raw as Array).size() < lim[0] or (raw as Array).size() > lim[1]:
				return Msg.fail("ERR_OUT_OF_RANGE", [field])
			var ids: Array = []
			for id: Variant in raw:
				if not (id is String) or (id as String).is_empty():
					return Msg.fail("ERR_BAD_TYPE", [field])
				ids.append(id)
			return {"ok": true, "value": ids}
	return Msg.fail("ERR_BAD_TYPE", [field])


static func _check_tile(field: String, raw: Variant, width: int, height: int) -> Dictionary:
	if not (raw is Vector2i):
		return Msg.fail("ERR_BAD_TYPE", [field])
	var p: Vector2i = raw
	if p.x < 0 or p.y < 0 or p.x >= width or p.y >= height:
		return Msg.fail("ERR_OFF_MAP")
	return {"ok": true, "value": p}
