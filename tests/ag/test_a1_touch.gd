extends GutTest

# A1: 세로 화면 목록 끌기 취소, 안내 말풍선 중 메뉴 열기, 402x700·760x360 화면 안 배치, 달리는 차량 44pt 터치 회귀 시험

const TEST_CAREER_PATH: String = "user://a1_touch_career_test.save"

var _orig_career_path: String = ""
var _orig_career_data: Dictionary = {}
var _orig_locale: String = ""
var _orig_win_size: Vector2i = Vector2i(1280, 720)
var _orig_scale_size: Vector2i = Vector2i(1280, 720)
var _orig_scale_mode: Window.ContentScaleMode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
var _orig_scale_aspect: Window.ContentScaleAspect = Window.CONTENT_SCALE_ASPECT_EXPAND


func before_each() -> void:
	_orig_career_path = Career.path
	_orig_career_data = Career.d
	_orig_locale = TranslationServer.get_locale()
	var win: Window = get_tree().root
	_orig_win_size = win.size
	_orig_scale_size = win.content_scale_size
	_orig_scale_mode = win.content_scale_mode
	_orig_scale_aspect = win.content_scale_aspect
	Career.path = TEST_CAREER_PATH
	Career.d = Career.FRESH.duplicate(true)
	TranslationServer.set_locale("ko")
	Options.apply_global()


func after_each() -> void:
	if FileAccess.file_exists(TEST_CAREER_PATH):
		DirAccess.remove_absolute(TEST_CAREER_PATH)
	Career.path = _orig_career_path
	Career.d = _orig_career_data
	TranslationServer.set_locale(_orig_locale)
	Options.apply_global()
	var win: Window = get_tree().root
	win.content_scale_mode = _orig_scale_mode
	win.content_scale_aspect = _orig_scale_aspect
	win.size = _orig_win_size
	win.content_scale_size = _orig_scale_size


func _set_screen(w: int, h: int) -> void:
	var win: Window = get_tree().root
	win.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	win.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	win.size = Vector2i(w, h)
	win.content_scale_size = Vector2i(w, h)
	await wait_process_frames(3)


func _touch(index: int, at: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = index
	e.position = get_tree().root.get_screen_transform() * at
	e.pressed = down
	Input.parse_input_event(e)
	Input.flush_buffered_events()


func _slide(index: int, from: Vector2, to: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	var x: Transform2D = get_tree().root.get_screen_transform()
	e.index = index
	e.position = x * to
	e.relative = x.basis_xform(to - from)
	Input.parse_input_event(e)
	Input.flush_buffered_events()


func _tap(at: Vector2) -> void:
	_touch(0, at, true)
	await wait_process_frames(2)
	_touch(0, at, false)
	await wait_process_frames(4)


func _drag(from: Vector2, to: Vector2, steps: int = 8) -> void:
	_touch(0, from, true)
	await wait_process_frames(1)
	var last: Vector2 = from
	for i: int in range(1, steps + 1):
		var p: Vector2 = from.lerp(to, float(i) / float(steps))
		_slide(0, last, p)
		last = p
		await wait_process_frames(1)
	_touch(0, to, false)
	await wait_process_frames(6)


func _make_hud(eng: TycoonEngine) -> HudController:
	var hud := HudController.new()
	add_child_autofree(hud)
	hud.bind_engine(eng)
	hud.layout()
	return hud


# 1. 402x700 세로 화면에서 노선 목록의 단추·카드·접는 줄 위를 8px 넘게 끌면 누름이 취소되고 창과 도구가 유지된다
func test_01_portrait_list_drag_cancels_button_card_and_fold_row() -> void:
	await _set_screen(402, 700)
	var eng := TycoonEngine.new({"seed": 202604, "start_era": 1, "ai_count": 1, "width": 40, "height": 40})
	var hud: HudController = _make_hud(eng)
	var started_tools: Array = []
	var picked_ideas: Array = []
	hud.tool_started.connect(func(id: String) -> void: started_tools.append(id))
	hud.idea_picked.connect(func(m: String, a: Vector2i, b: Vector2i) -> void: picked_ideas.append([m, a, b]))

	hud.toggle_panel("lines")
	await wait_process_frames(4)
	assert_eq(hud.open_tab, "lines")

	# (a) 빈 노선 창의 '새 노선' Primary 단추 위에서 8px 넘게 끌기 -> 눌리지 않고 창 유지, 도구 비어 있음
	var new_line_btn: Button = null
	for b: Node in hud._panel_body.find_children("*", "Button", true, false):
		if (b as Button).is_visible_in_tree() and (b as Button).text.contains(TranslationServer.translate("UI_NEW_LINE")):
			new_line_btn = b as Button
			break
	assert_not_null(new_line_btn, "새 노선 단추가 있어야 한다")
	var btn_c: Vector2 = new_line_btn.get_global_rect().get_center()
	await _drag(btn_c, btn_c - Vector2(0, 60), 6)
	assert_eq(hud.open_tab, "lines", "새 노선 단추 위를 끈 뒤 노선 창이 그대로여야 한다")
	assert_true(started_tools.is_empty(), "새 노선 단추 위를 끈 뒤 도구가 비어 있어야 한다: %s" % str(started_tools))
	assert_true(picked_ideas.is_empty(), "끌기 뒤 추천 노선이 눌리면 안 된다")

	# (b) first_play와 동일한 하단 0.8 지점(카드/추천 노선 위) 끌기
	hud.to_top()
	await wait_process_frames(2)
	var box: Rect2 = hud._panel_scroll.get_global_rect()
	var start_at: Vector2 = box.position + box.size * Vector2(0.5, 0.8)
	await _drag(start_at, start_at - Vector2(0, 112), 8)
	assert_eq(hud.open_tab, "lines", "목록 0.8 지점을 끈 뒤 노선 창이 그대로여야 한다")
	assert_true(started_tools.is_empty(), "목록 끌기 뒤 도구가 켜지면 안 된다")
	assert_true(picked_ideas.is_empty(), "목록 끌기 뒤 추천 노선 카드가 눌리면 안 된다")
	if hud._panel_scroll.room() > 30.0:
		assert_gt(hud._panel_scroll.scroll_vertical, 10, "목록이 실제로 스크롤되어야 한다")

	# (c) 노선이 하나 있는 상태에서 접는 줄 위를 10px(8px 초과) 끌면 펼쳐지지 않고, 짧은 탭이면 펼쳐진다
	var pairs: Array = AiSystem.rank_pairs(eng, "player", "rail")
	if not pairs.is_empty():
		var q: Dictionary = LinePlanner.quote(eng, "player", {"mode": "rail", "from": pairs[0]["a"], "to": pairs[0]["b"]})
		if q.get("valid", false):
			eng.dispatch({"type": "BUILD_LINE", "mode": "rail", "from": pairs[0]["a"], "to": pairs[0]["b"], "spec_id": q["spec_id"], "count": 1, "cars": q["cars"], "double": false, "fast": false})
	hud.to_top()
	hud.refresh_panel()
	await wait_process_frames(4)
	if not (eng.state["routes"] as Array).is_empty():
		var row_card: Control = null
		for c: Node in hud._panel_body.get_children():
			if c is VBoxContainer and c.get_child_count() > 0 and c.get_child(0) is PanelContainer:
				row_card = c.get_child(0) as Control
				break
		if row_card != null:
			var rc: Vector2 = row_card.get_global_rect().get_center()
			await _drag(rc, rc + Vector2(14, 0), 4)
			assert_eq(hud.open_line, "", "접는 줄 위를 8px 넘게 끌면 펼쳐지면 안 된다")
			await _tap(rc)
			await wait_process_frames(3)
			assert_ne(hud.open_line, "", "접는 줄을 제자리에서 탭하면 펼쳐져야 한다")


# 2. 402x700 세로 화면에서 안내 말풍선이 떠 있을 때도 메뉴 다섯 창이 차례로 열리고 갈래(Tab_*)가 동작한다
func test_02_five_menus_and_tabs_open_with_guide_coach() -> void:
	await _set_screen(402, 700)
	var eng := TycoonEngine.new({"seed": 202604, "start_era": 1, "ai_count": 1, "width": 40, "height": 40})
	var hud: HudController = _make_hud(eng)
	hud.start_guide(true)
	hud.guide_seen["camera"] = true
	hud._guide_step(0.1)
	await wait_process_frames(3)
	assert_true(hud._coach.visible, "안내 말풍선이 떠 있어야 한다")
	assert_false(hud._coach.get_global_rect().intersects(hud._rail_box.get_global_rect()), "세로 화면에서 안내 말풍선이 아래 메뉴 막대를 덮으면 안 된다")

	# 메뉴 다섯 창 차례로 열기 (말풍선이 뜬 상태에서 close -> 다음 메뉴 탭 반복)
	for tab_id: String in ["lines", "build", "company", "biz", "world"]:
		if hud.open_tab != "":
			hud.close_panel()
			await wait_process_frames(3)
			hud._guide_step(0.1)
			await wait_process_frames(2)
		var btn: Button = hud._rail_btns[tab_id]
		await _tap(btn.get_global_rect().get_center())
		assert_eq(hud.open_tab, tab_id, "안내 말풍선이 떠 있을 때도 '%s' 창이 열려야 한다" % tab_id)

	# first_play가 찾는 갈래 이름(Tab_*) 유지 및 전환 확인
	for spec: Array in [
		["company", "co_page", ["money", "rivals", "report"]],
		["build", "build_page", ["stop", "plant", "fix", "way"]],
		["world", "world_page", ["info", "news"]],
	]:
		hud.close_panel()
		await wait_process_frames(3)
		await _tap((hud._rail_btns[spec[0]] as Button).get_global_rect().get_center())
		assert_eq(hud.open_tab, spec[0])
		for id: String in spec[2]:
			var tab_btn: Button = hud._panel_body.find_child("Tab_" + id, true, false) as Button
			assert_not_null(tab_btn, "Tab_%s 단추가 있어야 한다" % id)
			await _tap(tab_btn.get_global_rect().get_center())
			var now_btn: Button = hud._panel_body.find_child("Tab_" + id, true, false) as Button
			assert_eq(String(hud.get(spec[1])), id, "갈래 '%s'로 전환되어야 한다" % id)
			assert_not_null(now_btn)
			assert_eq(String(now_btn.theme_type_variation), "TabOn", "고른 갈래 '%s'가 TabOn이어야 한다" % id)


# 3. 402x700과 760x360에서 모든 메뉴·상단·보조 단추가 화면과 안전 영역 안에 든다
func test_03_all_buttons_inside_screen_402x700_and_760x360() -> void:
	var eng := TycoonEngine.new({"seed": 202604, "start_era": 1, "ai_count": 1, "width": 40, "height": 40})
	var hud: HudController = _make_hud(eng)

	for loc: String in ["ko", "en"]:
		TranslationServer.set_locale(loc)
		hud.restyle()
		for sz: Vector2i in [Vector2i(402, 700), Vector2i(760, 360)]:
			await _set_screen(sz.x, sz.y)
			hud.close_panel()
			hud.layout()
			await wait_process_frames(3)
			var scr := Rect2(Vector2.ZERO, Vector2(sz.x, sz.y))
			var m: Vector4 = hud._margins()
			var safe := Rect2(Vector2(m.x, m.y), Vector2(sz.x - m.x - m.z, sz.y - m.y - m.w))

			# 메뉴 다섯 단추는 반드시 안전 영역 안 + 화면 안
			for k: String in hud._rail_btns:
				var b: Button = hud._rail_btns[k]
				var r: Rect2 = b.get_global_rect()
				assert_true(scr.encloses(r), "%s %dx%d 메뉴 '%s' 단추가 화면 밖: %s" % [loc, sz.x, sz.y, k, str(r)])
				assert_true(safe.grow(1.0).encloses(r), "%s %dx%d 메뉴 '%s' 단추가 안전 영역 밖: %s (safe=%s)" % [loc, sz.x, sz.y, k, str(r), str(safe)])
				assert_gte(r.size.x, 44.0, "%s %dx%d 메뉴 '%s' 가로 터치 크기 부족: %.1f" % [loc, sz.x, sz.y, k, r.size.x])
				assert_gte(r.size.y, 44.0, "%s %dx%d 메뉴 '%s' 세로 터치 크기 부족: %.1f" % [loc, sz.x, sz.y, k, r.size.y])

			# 화면에 보이는 HUD 기본 단추 전부 화면 안
			for n: Node in hud._root.find_children("*", "Button", true, false):
				var b: Button = n as Button
				if b.is_visible_in_tree():
					var r: Rect2 = b.get_global_rect()
					assert_true(scr.encloses(r), "%s %dx%d 단추 '%s'(%s)가 화면 밖: %s" % [loc, sz.x, sz.y, b.text, b.name, str(r)])
	TranslationServer.set_locale("ko")


# 4. 스크롤 밖 일반 단추에서도 8px 넘게 끌면 누름이 취소된다
func test_04_drag_over_8px_cancels_plain_button_outside_scroll() -> void:
	await _set_screen(402, 700)
	var eng := TycoonEngine.new({"seed": 202604, "start_era": 1, "ai_count": 1, "width": 40, "height": 40})
	var hud: HudController = _make_hud(eng)
	await wait_process_frames(3)
	var btn: Button = hud._rail_btns["company"]
	var c: Vector2 = btn.get_global_rect().get_center()
	# 버튼 영역 내부에서 12px(8px 초과) 끌고 떼도 눌리면 안 된다
	await _drag(c - Vector2(6, 0), c + Vector2(6, 0), 4)
	assert_eq(hud.open_tab, "", "단추 안에서 8px 넘게 끌었으면 누름이 취소되어야 한다")
	# 제자리 탭(이동 0px)은 정상 동작
	await _tap(c)
	assert_eq(hud.open_tab, "company", "제자리 탭은 정상 동작해야 한다")


# 5. 달리는 차량 누르기 반지름이 손가락 크기(44pt)로 동작한다
func test_05_vehicle_tap_radius_44pt() -> void:
	await _set_screen(760, 360)
	var eng: TycoonEngine = WorldFixture.flat_world([Vector2i(5, 14), Vector2i(23, 14)], [], 1)
	var q: Dictionary = LinePlanner.quote(eng, "player", {"mode": "rail", "from": Vector2i(5, 14), "to": Vector2i(23, 14)})
	assert_true(bool(q["valid"]))
	var res: Dictionary = eng.dispatch({"type": "BUILD_LINE", "mode": "rail", "from": Vector2i(5, 14), "to": Vector2i(23, 14), "spec_id": q["spec_id"], "count": 1, "cars": q["cars"], "double": false, "fast": false})
	assert_true(bool(res["ok"]))
	# 차량이 역을 떠나 달리는 상태가 될 때까지 틱 진행
	for _i: int in range(60):
		eng.step_tick()
	var v: Dictionary = eng.state["vehicles"][0]
	v["state"] = "moving"
	v["x"] = 14.0
	v["y"] = 14.0

	var mc := MainController.new()
	autofree(mc)
	mc.engine = eng
	var cam := Camera3D.new()
	cam.fov = 50.0
	add_child_autofree(cam)
	cam.position = Vector3(0, 60, 60)
	cam.look_at(Vector3.ZERO, Vector3.UP)
	var rig := CameraRig3D.new()
	rig.camera = cam
	add_child_autofree(rig)
	var wb := WorldBuilder3D.new()
	wb._grid_w = 40
	wb._grid_h = 40
	add_child_autofree(wb)
	mc.camera_rig = rig
	mc.world_builder = wb
	await wait_process_frames(2)

	var wpos: Vector3 = wb.grid_to_world(float(v["x"]), float(v["y"]))
	var sp: Vector2 = cam.unproject_position(wpos)
	# 차량 위치에서 멀리 떨어진 타일이라도 화면상 38pt(44pt 이내)면 차량을 찾아야 한다
	var ev_near := InputEventScreenTouch.new()
	ev_near.index = 0
	ev_near.position = sp + Vector2(38.0, 0.0)
	ev_near.pressed = false
	mc._input(ev_near)
	var hit_near: Dictionary = mc._vehicle_at(Vector2i(20, 20))
	assert_false(hit_near.is_empty(), "화면 38pt(44pt 이내) 탭으로 달리는 차량을 찾을 수 있어야 한다")
	assert_eq(String(hit_near.get("id", "")), String(v["id"]))

	# 화면상 52pt(44pt 밖)이고 타일도 멀면 차량을 찾지 않아야 한다
	var ev_far := InputEventScreenTouch.new()
	ev_far.index = 0
	ev_far.position = sp + Vector2(52.0, 0.0)
	ev_far.pressed = false
	mc._input(ev_far)
	var hit_far: Dictionary = mc._vehicle_at(Vector2i(20, 20))
	assert_true(hit_far.is_empty(), "화면 52pt(44pt 밖) 탭은 차량이 잡히면 안 된다")
