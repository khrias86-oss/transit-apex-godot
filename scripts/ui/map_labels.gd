class_name MapLabels
extends Control

# 도시·공장·역 이름표와 수입 표시를 화면 좌표에 그린다. 겹치면 덜 중요한 것을 숨긴다.

var engine: TycoonEngine
var world: WorldBuilder3D
var camera: Camera3D
var covered: Callable
var picks: Array[Vector2] = []     # 길잡이가 누르라고 가리키는 곳. 첫 번째부터 차례로
var _popups: Array = []
var _font: Font
var _bold: Font


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = load("res://assets/fonts/TransitSans-Medium.otf")
	_bold = load("res://assets/fonts/TransitSans-Bold.otf")


func add_popup(grid: Vector2, text: String, color: Color) -> void:
	if _popups.size() > 14:
		_popups.pop_front()
	_popups.append({"grid": grid, "text": text, "color": color, "age": 0.0})


func _process(delta: float) -> void:
	for p: Dictionary in _popups:
		p["age"] += delta
	_popups = _popups.filter(func(p: Dictionary) -> bool: return p["age"] < 1.8)
	queue_redraw()


func _screen(grid: Vector2, lift: float) -> Vector2:
	var w: Vector3 = world.grid_to_world(grid.x, grid.y) + Vector3(0, lift, 0)
	if camera.is_position_behind(w):
		return Vector2(-9999, -9999)
	return camera.unproject_position(w)


func _draw() -> void:
	if engine == null or camera == null or world == null:
		return
	var taken: Array[Rect2] = covered.call() if covered.is_valid() else [] as Array[Rect2]
	var still: bool = bool(Options.read("still"))
	# 핀 영역을 먼저 확보해 도시·공장 이름표가 핀과 겹치지 않게 비켜 앉힌다(UX-15)
	var pin_items: Array[Dictionary] = _compute_picks(still)
	var pin_rects: Array[Rect2] = []
	for item: Dictionary in pin_items:
		var pr: Rect2 = item["rect"]
		taken.append(pr)
		pin_rects.append(pr)
	var dist: float = camera.global_position.y
	var town_tag: int = int(Options.read("tag_town"))
	var stop_tag: int = int(Options.read("tag_station"))
	for t: Dictionary in engine.state["towns"] if town_tag > 0 else []:
		var sub: String = "%s%d" % [tr("UI_POP"), int(t["population"])] if town_tag > 1 else ""
		if dist < 9.0:
			continue  # 거리 높이에서는 이름표가 건물을 가린다
		_tag(taken, pin_rects, _screen(Vector2(t["x"], t["y"]), 8.5), Names.t(t["name"]), [[sub, UiKit.DIM]], UiKit.TEXT, true)
	for s: Dictionary in engine.state["stations"] if stop_tag > 0 else []:
		if s["owner_id"] != "player":
			continue
		var n: int = 0
		for c: String in s["waiting"]:
			n += int(s["waiting"][c])
		_tag(taken, pin_rects, _screen(Vector2(s["x"], s["y"]), 3.2), Names.station(s), [["%s %d" % [tr("UI_WAITING"), n] if stop_tag > 1 else "", UiKit.DIM]], UiKit.SKY, false)
	# 멀어지면 이름만 남기고, 지도 전체를 볼 때는 도시만 남긴다
	var plant_tag: int = int(Options.read("tag_plant"))
	if plant_tag > 0 and dist < 420.0:
		for i: Dictionary in engine.state["industries"]:
			_tag(taken, pin_rects, _screen(Vector2(i["x"], i["y"]), 7.0), Names.industry(i), _plant_lines(i, plant_tag) if dist < 170.0 else [], UiKit.GOLD if int(i["owner_shares"].get("player", 0)) > 0 else UiKit.TEXT, true)
	_draw_picks(pin_items, still)
	for p: Dictionary in _popups:
		var a: float = float(p["age"])
		var lift_px: float = 28.0 if still else (26.0 + a * 26.0)
		var at: Vector2 = _screen(p["grid"], 4.0) - Vector2(0, lift_px)
		var fs: int = UiKit.SIZE_SUBHEAD
		var w: float = _bold.get_string_size(p["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		if at.x - w * 0.5 < 4.0 or at.x + w * 0.5 > size.x - 4.0 or at.y - fs < 4.0 or at.y > size.y - 4.0:
			continue
		var c := Color(p["color"], clampf(2.4 - a * 1.4, 0.0, 1.0))
		draw_string_outline(_bold, at - Vector2(w * 0.5, 0), p["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 5, Color(UiKit.INK, c.a))
		draw_string(_bold, at - Vector2(w * 0.5, 0), p["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, c)


func _compute_picks(still: bool) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var beat: float = Time.get_ticks_msec() * 0.001
	for i: int in range(picks.size()):
		var hot: bool = i == 0
		var foot: Vector2 = _screen(picks[i], 0.5)
		if foot.x < -100.0 or foot.y < -100.0:
			continue
		var r: float = 16.0 if hot else 14.0
		var bounce: float = 0.0 if still else (absf(sin(beat * 3.4)) * 8.0 if hot else 0.0)
		var head: Vector2 = foot - Vector2(0, 40.0 + bounce)
		var pad: float = float(UiKit.SP_1)
		var rect := Rect2(head.x - r - pad, head.y - r - pad, (r + pad) * 2.0, (foot.y + pad) - (head.y - r - pad))
		out.append({"index": i, "hot": hot, "foot": foot, "head": head, "r": r, "rect": rect, "beat": beat})
	return out


# 길잡이 금색 핀. 흔들림 줄이기(still) 설정이면 튀지 않고 정적 고리로 표시한다(UX-20)
func _draw_picks(items: Array[Dictionary], still: bool) -> void:
	for item: Dictionary in items:
		var i: int = int(item["index"])
		var hot: bool = bool(item["hot"])
		var foot: Vector2 = item["foot"]
		var head: Vector2 = item["head"]
		var r: float = float(item["r"])
		var beat: float = float(item["beat"])
		var c := Color(UiKit.GOLD, 1.0 if hot else 0.72)
		if hot:
			if still:
				draw_arc(foot, 16.0, 0.0, TAU, 36, Color(c, 0.55), 2.5, true)
			else:
				var ring: float = fposmod(beat * 0.9, 1.0)
				draw_arc(foot, 10.0 + ring * 26.0, 0.0, TAU, 40, Color(c, 1.0 - ring), 3.0, true)
		draw_colored_polygon([foot - Vector2(0, 4), head + Vector2(-r * 0.8, r * 0.55), head + Vector2(r * 0.8, r * 0.55)], c)
		draw_circle(head, r, c)
		draw_circle(head, r - 3.5, Color(UiKit.INK, c.a))
		var n: String = str(i + 1 + (2 - picks.size()))
		var fs: int = UiKit.SIZE_SUBHEAD
		var w: float = _bold.get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(_bold, head + Vector2(-w * 0.5, 6), n, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, c)


# 공장 이름 아래에 붙는 줄: 필요한 것은 경고/주황, 만드는 것은 좋음/초록(색약 설정 반영)
func _plant_lines(ind: Dictionary, mode: int) -> Array:
	var out: Array = []
	var in_col: Color = UiKit.BAD if UiKit.safe else Color("#ffb87a")
	var out_col: Color = UiKit.GOOD if UiKit.safe else Color("#8fe3b8")
	if mode >= 3 and not (ind["accepts"] as Array).is_empty():
		out.append(["%s %s" % [tr("UI_TAG_IN"), _cargo_list(ind["accepts"])], in_col])
	if mode >= 2 and not (ind["produces"] as Array).is_empty():
		out.append(["%s %s" % [tr("UI_TAG_OUT"), _cargo_list(ind["produces"])], out_col])
	return out


# 지금 시대에 나오는 것만, 셋까지 적고 나머지는 개수로
func _cargo_list(ids: Array) -> String:
	var now: Array = ids.filter(func(c: String) -> bool: return int(GameData.CARGOS[c].get("era", 1)) <= int(engine.state["era"]))
	if now.is_empty():
		now = ids
	var text: String = ", ".join(now.slice(0, 3).map(func(c: String) -> String: return Names.cargo(c)))
	return text if now.size() <= 3 else text + " +%d" % (now.size() - 3)


func _tag(taken: Array[Rect2], pin_rects: Array[Rect2], at: Vector2, title: String, lines: Array, color: Color, allow_shift: bool) -> void:
	if at.x < -100.0 or at.y < -100.0 or at.x > size.x + 100.0 or at.y > size.y + 100.0:
		return
	var fs: int = UiKit.SIZE_BODY
	var sub_fs: int = UiKit.SIZE_BODY
	var w1: float = _bold.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var subs: Array = lines.filter(func(l: Array) -> bool: return l[0] != "")
	var w2: float = 0.0
	for l: Array in subs:
		w2 = maxf(w2, _font.get_string_size(l[0], HORIZONTAL_ALIGNMENT_LEFT, -1, sub_fs).x)
	var pad_x: float = float(UiKit.SP_2)
	var pad_y: float = float(UiKit.SP_1)
	var line_h: float = 18.0
	var w: float = maxf(w1, w2) + pad_x * 2.0
	var h: float = float(fs) + pad_y * 2.0 + 2.0 + line_h * float(subs.size())
	var safe_rect := Rect2(Vector2(4.0, 4.0), Vector2(maxf(0.0, size.x - 8.0), maxf(0.0, size.y - 8.0)))
	var candidates: Array[Rect2] = [Rect2(at.x - w * 0.5, at.y - h, w, h)]
	# 길잡이 핀과 겹치는 주요 도시·공장은 핀 위/아래/옆으로 비켜 이름표를 살린다(UX-15)
	if allow_shift and not pin_rects.is_empty():
		var base: Rect2 = candidates[0]
		for pr: Rect2 in pin_rects:
			if pr.intersects(base):
				var gap: float = float(UiKit.SP_2)
				candidates.append(Rect2(at.x - w * 0.5, pr.position.y - gap - h, w, h))
				candidates.append(Rect2(at.x - w * 0.5, pr.end.y + gap, w, h))
				candidates.append(Rect2(pr.end.x + gap, pr.position.y, w, h))
				candidates.append(Rect2(pr.position.x - gap - w, pr.position.y, w, h))
				break
	var chosen := Rect2()
	var found: bool = false
	for cand: Rect2 in candidates:
		# 화면 가장자리에 반쯤 잘려 남는 이름표는 그리지 않는다(UX-26)
		if not safe_rect.encloses(cand):
			continue
		var hit: bool = false
		for o: Rect2 in taken:
			if o.intersects(cand):
				hit = true
				break
		if not hit:
			chosen = cand
			found = true
			break
	if not found:
		return
	taken.append(chosen)
	draw_style_box(UiKit.box(Color(UiKit.INK, 0.78), UiKit.RAD_MD, 0, Color(UiKit.LINE, 0.16)), chosen)
	var cx: float = chosen.position.x + chosen.size.x * 0.5
	draw_string(_bold, Vector2(cx - w1 * 0.5, chosen.position.y + float(fs) + pad_y - 1.0), title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, color)
	for k: int in range(subs.size()):
		var wide: float = _font.get_string_size(subs[k][0], HORIZONTAL_ALIGNMENT_LEFT, -1, sub_fs).x
		draw_string(_font, Vector2(cx - wide * 0.5, chosen.position.y + float(fs) + pad_y - 1.0 + line_h * float(k + 1)), subs[k][0], HORIZONTAL_ALIGNMENT_LEFT, -1, sub_fs, subs[k][1])
