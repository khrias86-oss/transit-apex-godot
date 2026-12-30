class_name FirstPlay
extends Node

# 처음 하는 사람처럼 손가락만으로 첫 임무를 해 본다. 안내대로 했는데 안 되는 곳, 누르기 어려운 단추를 적는다.
# 명령을 직접 부르지 않고 화면을 누르고 끌기만 한다. snap은 단계마다 화면을 찍고 싶을 때 준다.

const MIN_TOUCH: float = 40.0

var main: Node
var fails: Array = []
var log: Array = []
var snap: Callable
var _t0: int = 0


func _frames(n: int) -> void:
	for _i: int in range(n):
		await get_tree().process_frame


func _touch(index: int, at: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = index
	e.position = get_tree().root.get_screen_transform() * at
	e.pressed = down
	Input.parse_input_event(e)


func _slide(index: int, from: Vector2, to: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	var x: Transform2D = get_tree().root.get_screen_transform()
	e.index = index
	e.position = x * to
	e.relative = x.basis_xform(to - from)
	Input.parse_input_event(e)


func tap(at: Vector2) -> void:
	_touch(0, at, true)
	await _frames(3)
	_touch(0, at, false)
	await _frames(6)


func drag(a: Vector2, b: Vector2, steps: int = 14) -> void:
	_touch(0, a, true)
	await _frames(1)
	var last: Vector2 = a
	for i: int in range(1, steps + 1):
		var p: Vector2 = a.lerp(b, float(i) / float(steps))
		_slide(0, last, p)
		last = p
		await _frames(1)
	_touch(0, b, false)
	await _frames(10)


func pinch(mid: Vector2, from: float, to: float) -> void:
	_touch(0, mid - Vector2(from, 0), true)
	_touch(1, mid + Vector2(from, 0), true)
	await _frames(1)
	var last: float = from
	for i: int in range(1, 15):
		var r: float = lerpf(from, to, float(i) / 14.0)
		_slide(0, mid - Vector2(last, 0), mid - Vector2(r, 0))
		_slide(1, mid + Vector2(last, 0), mid + Vector2(r, 0))
		last = r
		await _frames(1)
	_touch(0, mid - Vector2(to, 0), false)
	_touch(1, mid + Vector2(to, 0), false)
	await _frames(20)


func _pinch_from_edges(scr: Vector2) -> void:
	var a := Vector2(scr.x * 0.3, 26.0)
	var b := Vector2(scr.x * 0.6, scr.y - 36.0) if scr.y > scr.x else Vector2(scr.x - 36.0, scr.y * 0.5)
	_touch(0, a, true)
	await _frames(1)
	_touch(1, b, true)
	await _frames(1)
	for _i: int in range(8):
		var na: Vector2 = a.lerp(scr * 0.5, 0.05)
		var nb: Vector2 = b.lerp(scr * 0.5, 0.05)
		_slide(0, a, na)
		_slide(1, b, nb)
		a = na
		b = nb
		await _frames(1)
	_touch(0, a, false)
	_touch(1, b, false)
	await _frames(20)


func _drag_list(at: Vector2) -> void:
	_touch(0, at, true)
	await _frames(1)
	for _i: int in range(8):
		_slide(0, at, at - Vector2(0, 14))
		at.y -= 14
		await _frames(1)
	_touch(0, at, false)
	await _frames(20)


# 글자가 들어 있는, 눈에 보이는 단추
func find(text: String, icon_only: Button = null) -> Button:
	if icon_only != null:
		return icon_only
	for b: Node in main.find_children("*", "Button", true, false):
		if (b as Button).is_visible_in_tree() and (b as Button).text.contains(text):
			return b
	return null


# 좁은 화면에는 지금 빠르기 하나만 보인다. 누를 때마다 다음 빠르기로 넘어간다
func _speed(want: String) -> void:
	var hud: HudController = main.hud
	for _i: int in range(9):
		if hud.story.visible:   # 인물이 말을 걸면 먼저 듣고 넘긴다
			await tap(get_viewport().get_visible_rect().size * Vector2(0.5, 0.86))
			await _frames(4)
			continue
		if hud._narrow() and not hud._speed_btns[int(want.left(1))].visible:
			for k: int in [1, 2, 4]:
				if hud._speed_btns[k].visible:
					await press("%d×" % k)
					break
			await _frames(4)
		else:
			if int(main.engine.state["speed"]) != int(want.left(1)):
				await press(want)
			return
	fails.append("'%s' 빠르기로 못 바꿈" % want)


func press(text: String, b: Button = null) -> bool:
	if b == null and text != "건설":
		b = find(text)
	if b == null:
		fails.append("'%s' 단추가 없음" % text)
		return false
	var scr: Rect2 = get_viewport().get_visible_rect()
	var r: Rect2 = b.get_global_rect()
	if not scr.encloses(r.grow(-1.0)):
		# 목록 안이면 손가락으로 밀어 올려 본다
		var c := Vector2(r.get_center().x, scr.size.y * 0.62)
		await drag(c, c - Vector2(0, clampf(r.end.y - scr.size.y * 0.75, -260.0, 420.0)))
		if is_equal_approx(b.get_global_rect().position.y, r.position.y):
			# 손가락 화면이 아닌 기계의 목록은 밀리지 않으므로 휠로 내린다
			for _i: int in range(30):
				if b.get_global_rect().end.y <= scr.size.y * 0.9:
					break
				for down: bool in [true, false]:
					var w := InputEventMouseButton.new()
					w.button_index = MOUSE_BUTTON_WHEEL_DOWN
					w.position = get_tree().root.get_screen_transform() * c
					w.global_position = w.position
					w.pressed = down
					Input.parse_input_event(w)
				await _frames(2)
		await _frames(30)
		r = b.get_global_rect()
		if not scr.encloses(r.grow(-1.0)):
			fails.append("'%s' 단추가 화면 밖 %s" % [text, str(r)])
			return false
	if r.size.y < MIN_TOUCH or r.size.x < MIN_TOUCH:
		fails.append("'%s' 단추가 작음 %.0fx%.0f" % [text, r.size.x, r.size.y])
	if b.disabled:
		fails.append("'%s' 단추가 꺼져 있음" % text)
		return false
	await tap(r.get_center())
	return true


func _step(id: String, ok: bool, why: String = "") -> void:
	log.append("%s %.0f초 %s" % ["됨" if ok else "막힘", (Time.get_ticks_msec() - _t0) / 1000.0, id])
	print("FIRST ", log[-1], " ", why if not ok else "")
	if not ok:
		fails.append(id + (": " + why if why != "" else ""))
		_who_blocks()
	if snap.is_valid():
		await snap.call(id)


# 막혔을 때 화면 가운데를 덮고 있는 것을 적어 둔다
func _who_blocks() -> void:
	var at: Vector2 = get_viewport().get_visible_rect().size * Vector2(0.45, 0.55)
	var over: Array = []
	for c: Node in get_tree().root.find_children("*", "Control", true, false):
		var k: Control = c
		if k.is_visible_in_tree() and k.mouse_filter != Control.MOUSE_FILTER_IGNORE and k.get_global_rect().has_point(at):
			over.append("%s(%d)" % [k.get_path(), k.mouse_filter])
	var rig: CameraRig3D = main.camera_rig
	print("FIRST 가린 것 ", over, " 손가락 ", rig._touches, " 잠김 ", rig.driving_locked, " 초점 ", get_window().has_focus(), " 카메라 처리 ", rig.can_process(), " ", rig.is_processing_unhandled_input())


func _on_screen(p: Vector2i) -> Vector2:
	return main.camera_rig.camera.unproject_position(main.world_builder.grid_to_world(p.x, p.y))


# 지도 위 한 곳을 누른다. 단추나 안내에 가려 있으면 지도를 끌어 옮긴다
func tap_map(p: Vector2i) -> bool:
	var scr: Rect2 = get_viewport().get_visible_rect()
	for _try: int in range(18):
		var at: Vector2 = _on_screen(p)
		if scr.grow(-24.0).has_point(at) and not main.hud.blocks(at):
			await tap(at)
			return true
		var want: Vector2 = scr.get_center() + Vector2(0, -20)
		var move: Vector2 = (want - at).limit_length(minf(scr.size.x, scr.size.y) * 0.32)
		var from: Vector2 = want - move * 0.5
		# 사람은 창 위에서 끌기를 시작하지 않는다. 빈 땅을 찾아 잡는다
		for lift: float in [0.0, 0.12, 0.24, -0.12, -0.24]:
			var q: Vector2 = from + Vector2(0, -scr.size.y * lift)
			if scr.grow(-16.0).has_point(q) and not main.hud.blocks(q):
				from = q
				break
		await drag(from, from + move)
		await _frames(25)
	return false


func _is_town(eng: TycoonEngine, p: Vector2i) -> bool:
	return (eng.state["towns"] as Array).any(func(t: Dictionary) -> bool: return int(t["x"]) == p.x and int(t["y"]) == p.y)


func run(m: Node) -> Array:
	main = m
	_t0 = Time.get_ticks_msec()
	var hud: HudController = main.hud
	var eng: TycoonEngine = main.engine
	var rig: CameraRig3D = main.camera_rig
	var scr: Vector2 = get_viewport().get_visible_rect().size
	await _frames(20)
	await _step("첫 화면", hud.title.visible)
	await press(tr("UI_BEGIN"))
	await _frames(40)
	await _step("임무 시작", not hud.title.visible and hud.story.visible)
	# 도시가 없는 땅을 눌렀어도 잡아낸다
	var leaks: Array = []
	var spy: Callable = func(p: Vector2i) -> void: leaks.append(p)
	rig.tile_clicked.connect(spy)
	for _i: int in range(30):
		if not hud.story.visible:
			break
		await tap(scr * Vector2(0.5, 0.86))
		await _frames(4)
	rig.tile_clicked.disconnect(spy)
	await _step("대화 넘기기", not hud.story.visible and leaks.is_empty() and not hud._plan.visible, "지도까지 눌림")
	hud.hide_plan()
	await _frames(4)

	var before: Vector3 = rig.target_pos
	await drag(scr * Vector2(0.45, 0.55), scr * Vector2(0.65, 0.65))
	await _frames(30)
	await _step("한 손가락으로 끌기", rig.target_pos.distance_to(before) > 1.0)
	var dist: float = rig.distance
	await pinch(scr * Vector2(0.45, 0.55), 40.0, 90.0)
	await _frames(40)
	await _step("두 손가락으로 확대", rig.distance < dist * 0.85, "%.0f→%.0f" % [dist, rig.distance])
	dist = rig.distance
	await pinch(scr * Vector2(0.45, 0.55), 110.0, 40.0)
	await _frames(40)
	await _step("두 손가락으로 축소", rig.distance > dist * 1.15, "%.0f→%.0f" % [dist, rig.distance])
	# 사람은 손가락을 넓게 벌리고 시작한다. 그 자리에 단추가 있어도 지도가 받아야 한다
	# 이미 가장 멀리 물러나 있으면 더 물러날 수 없다. 먼저 당겨 놓는다
	rig._zoom_by(80.0 / rig._target_dist)
	await _frames(20)
	dist = rig._target_dist
	await _pinch_from_edges(scr)
	await _step("단추 위에서 시작한 축소", rig._target_dist > dist * 1.1 and hud.open_tab == "", "%.0f→%.0f, 열린 창 '%s'" % [dist, rig._target_dist, hud.open_tab])
	# 두세 번 오므리면 가장 먼 거리까지 물러나야 한다
	for _i: int in range(4):
		await pinch(scr * Vector2(0.5, 0.5), minf(scr.x, scr.y) * 0.42, 40.0)
	await _step("끝까지 축소", rig._target_dist >= CameraRig3D.FAR * 0.98, "%.0f까지" % rig._target_dist)
	await _frames(60)
	rig._zoom_by(dist / rig._target_dist)
	await _frames(20)
	await _step("안내 1 지도 둘러보기", hud.guide_at >= 1, "안내가 %d에 머묾" % hud.guide_at)

	await press("노선", hud._rail_btns["lines"])
	await _step("노선 창", hud.open_tab == "lines")
	# 목록은 단추나 카드 위에서 잡아끌어도 움직여야 한다
	if hud._panel_scroll.room() > 30.0:
		var box: Rect2 = hud._panel_scroll.get_global_rect()
		await _drag_list(box.position + box.size * Vector2(0.5, 0.8))
		await _step("목록 끌기", hud._panel_scroll.scroll_vertical > 10 and hud.open_tab == "lines" and main.tool == "", str(hud._panel_scroll.scroll_vertical))
		hud.to_top()
		await _frames(4)
	# 갈래 단추를 손가락으로 하나씩 눌러 정말 바뀌는지 본다
	for t: Array in [["company", "co_page", ["money", "rivals", "report"]], ["build", "build_page", ["stop", "plant", "fix", "way"]], ["world", "world_page", ["info", "news"]]]:
		if hud.open_tab != "":
			hud.close_panel()
			await _frames(4)
		await press("메뉴", hud._rail_btns[t[0]])
		for id: String in t[2]:
			var tab: Button = hud._panel_body.find_child("Tab_" + id, true, false)
			await press("갈래 " + id, tab)
			await _frames(4)
			var now: Button = hud._panel_body.find_child("Tab_" + id, true, false)
			await _step("갈래 %s" % id, hud.get(t[1]) == id and now != null and now.theme_type_variation == "TabOn")
	hud.close_panel()
	await _frames(4)
	await press("노선", hud._rail_btns["lines"])
	await press(tr("UI_NEW_LINE"))
	await _step("안내 2 새 노선", hud.guide_at >= 2 and main.tool == "line", main.tool)
	# 카메라가 다 움직일 때까지 기다린다. 화면이 빠른 기기에서는 쉰 장이 0.4초밖에 안 된다
	await get_tree().create_timer(1.6).timeout
	await _step("핀이 가리키는 두 도시", hud.labels.picks.size() == 2)
	for q: Vector2 in hud.labels.picks:
		var at: Vector2 = _on_screen(Vector2i(q))
		if not Rect2(Vector2.ZERO, scr).has_point(at) or hud.blocks(at):
			fails.append("가리키는 도시가 단추에 가리거나 화면 밖 %s" % str(at))
	var pairs: Array = AiSystem.rank_pairs(eng, "player", "rail").filter(func(p: Dictionary) -> bool: return _is_town(eng, p["a"]) and _is_town(eng, p["b"]))
	var a: Vector2i = Vector2i(hud.labels.picks[0]) if hud.labels.picks.size() == 2 else pairs[0]["a"]
	var b: Vector2i = Vector2i(hud.labels.picks[1]) if hud.labels.picks.size() == 2 else pairs[0]["b"]
	var ok_a: bool = await tap_map(a)
	await _frames(10)
	await _step("첫 도시 누르기", ok_a and main._from.x >= 0)
	var ok_b: bool = await tap_map(b)
	await _frames(30)
	await _step("둘째 도시 누르기", ok_b and main._to.x >= 0 and hud._plan.visible)
	if not main._quote.get("valid", false):
		await _step("견적", false, str(main._quote.get("code", "")))
	var go: Button = null
	for x: Node in hud._plan.find_children("*", "Button", true, false):
		if (x as Button).theme_type_variation == "Primary":
			go = x
	await press("건설", go)
	await _frames(20)
	await _step("안내 3 노선 짓기", (eng.state["routes"] as Array).any(func(r: Dictionary) -> bool: return r["owner_id"] == "player"))
	for _i: int in range(12):
		if hud.story.visible:
			await tap(scr * Vector2(0.5, 0.86))
			await _frames(4)
	await _speed("4×")
	var left: int = 90 * 60
	while int(eng.get_player()["lifetime_delivered"]) == 0 and left > 0:
		await _frames(10)
		left -= 10
		# 목표를 이루면 인물이 말을 건다. 사람처럼 눌러 넘긴다
		if hud.story.visible:
			await tap(scr * Vector2(0.5, 0.86))
			left -= 9
	await _step("안내 4 첫 손님", int(eng.get_player()["lifetime_delivered"]) > 0, "90초 안에 손님이 안 내림")
	await _speed("1×")
	var shown: bool = false
	for _try: int in range(8):
		for v: Dictionary in eng.state["vehicles"]:
			if v["owner_id"] == "player":
				var at: Vector3 = main.vehicle_manager.position_of(v["id"])
				if at != Vector3.INF:
					var p: Vector2 = rig.camera.unproject_position(at)
					if not Rect2(Vector2.ZERO, scr).grow(-20.0).has_point(p) or hud.blocks(p):
						await tap_map(main.world_builder.world_to_grid(at))
						await _frames(10)
						p = rig.camera.unproject_position(main.vehicle_manager.position_of(v["id"]))
					await tap(p)
					await _frames(12)
					shown = hud.guide_seen.get("card", false)
					break
		if shown:
			break
	await _step("안내 5 달리는 차량 누르기", shown)
	print("FIRST 끝: 막힌 곳 ", fails.size(), " ", fails)
	return fails
