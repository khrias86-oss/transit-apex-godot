extends GutTest

# X3: 화면·설정에 옛 값이 남는 문제 회귀 시험 (#4, #6, #10, #11, #13, #14, #15, #16, #17b)

const TEST_CAREER_PATH: String = "user://x3_ui_career_test.save"
const TEST_DILEMMA_PATH: String = "user://x3_ui_dilemma_test.save"

var _orig_career_path: String = ""
var _orig_career_data: Dictionary = {}
var _orig_locale: String = ""
var _orig_bus_mute: bool = false


func before_each() -> void:
	_orig_career_path = Career.path
	_orig_career_data = Career.d
	_orig_locale = TranslationServer.get_locale()
	_orig_bus_mute = AudioServer.is_bus_mute(0)
	Career.path = TEST_CAREER_PATH
	Career.d = Career.FRESH.duplicate(true)
	Options.apply_global()


func after_each() -> void:
	for p: String in [TEST_CAREER_PATH, TEST_DILEMMA_PATH, TEST_DILEMMA_PATH + ".bak"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)
	Career.path = _orig_career_path
	Career.d = _orig_career_data
	TranslationServer.set_locale(_orig_locale)
	AudioServer.set_bus_mute(0, _orig_bus_mute)
	Options.apply_global()


func _make_hud(eng: TycoonEngine) -> HudController:
	var hud := HudController.new()
	add_child_autofree(hud)
	hud.bind_engine(eng)
	return hud


func _labels_text(root: Node) -> String:
	var parts: Array = []
	for l: Node in root.find_children("*", "Label", true, false):
		if not l.is_queued_for_deletion():
			parts.append((l as Label).text.replace(char(0x2060), ""))
	return "\n".join(parts)


# #4: 설정 redraw() 직후 close()를 부르면 해제된 _scroll에 접근하지 않아야 한다
func test_04_title_close_during_redraw_does_not_touch_freed_scroll() -> void:
	var eng: TycoonEngine = WorldFixture.flat_world([Vector2i(4, 10), Vector2i(20, 10)], [], 1)
	var hud: HudController = _make_hud(eng)
	hud.title.open(true, "settings")
	await wait_process_frames(1)
	assert_true(is_instance_valid(hud.title._scroll))
	hud.title.redraw()
	hud.title.close()
	await wait_process_frames(2)
	assert_false(hud.title.visible)
	assert_null(hud.title._scroll, "close() 뒤 _scroll 참조가 비워져야 한다")


# #6: 시대 2에서 고속도로 fast=true가 남은 채 철도로 바꿔도 ERR_ERA_LOCKED에 막히지 않아야 한다
func test_06_era2_rail_quote_ignores_locked_fast_and_mode_switch_clears_fast() -> void:
	var eng: TycoonEngine = WorldFixture.flat_world([Vector2i(5, 14), Vector2i(23, 14)], [], 2)
	var q: Dictionary = LinePlanner.quote(eng, "player", {
		"mode": "rail",
		"from": Vector2i(5, 14),
		"to": Vector2i(23, 14),
		"fast": true
	})
	assert_true(bool(q["valid"]), "시대 2 철도 견적이 fast=true 때문에 ERR_ERA_LOCKED로 막히면 안 된다")
	assert_false(bool(q.get("fast", true)), "시대 2 철도 견적은 fast=false여야 한다")
	var hud: HudController = _make_hud(eng)
	var audio := AudioManager.new()
	add_child_autofree(audio)
	var mc := MainController.new()
	autofree(mc)
	mc.engine = eng
	mc.hud = hud
	mc.audio_mgr = audio
	mc.tool = "line"
	mc._mode = "road"
	hud.line_mode = "road"
	hud.plan_opts["fast"] = true
	mc._set_line_mode("rail")
	assert_false(bool(hud.plan_opts["fast"]), "노선 수단을 바꿀 때 plan_opts['fast']도 초기화되어야 한다")


# #10: 불러오기/새 판 시 길잡이가 꺼지고, 닫기·완료 시 탭 강조 색과 세로 지도 단추가 원복되어야 한다
func test_10_guide_clears_on_rebuild_and_restores_rail_tint_and_map_btn() -> void:
	var eng: TycoonEngine = WorldFixture.flat_world([Vector2i(5, 14), Vector2i(23, 14)], [], 1)
	var hud: HudController = _make_hud(eng)
	# (b-1) 말풍선 닫기(start_guide(false)) 시 탭 강조 색과 세로 지도 단추 복구
	hud.start_guide(true)
	hud._portrait = true
	hud.guide_seen["camera"] = true
	hud._guide_step(0.25)
	assert_eq(hud.guide_at, 1)
	assert_ne(hud._rail_btns["lines"].modulate, Color.WHITE, "길잡이 진행 중 lines 단추가 강조되어야 한다")
	assert_false(hud._map_btn.visible, "세로 길잡이 표시 중에는 지도 단추가 숨겨져야 한다")
	hud.start_guide(false)
	assert_eq(hud._rail_btns["lines"].modulate, Color.WHITE, "길잡이를 닫으면 탭 강조 색이 원복되어야 한다")
	assert_true(hud._map_btn.visible, "길잡이를 닫으면 세로 지도 단추가 복구되어야 한다")
	# (b-2) 마지막 단계 완료 시 탭 강조 색 복구
	hud.start_guide(true)
	hud.guide_at = Guide.STEPS.size() - 1
	hud._guide_step(0.25)
	assert_ne(hud._rail_btns["company"].modulate, Color.WHITE)
	hud.guide_seen["company"] = true
	hud._guide_step(0.25)
	assert_eq(hud.guide_at, -1)
	assert_eq(hud._rail_btns["company"].modulate, Color.WHITE, "길잡이가 끝나면 탭 강조 색이 원복되어야 한다")
	# (a) world_rebuilt(새 판·불러오기) 시 옛 길잡이 종료
	hud.start_guide(true)
	hud._guide_step(0.1)
	assert_eq(hud.guide_at, 0)
	assert_true(hud._coach.visible)
	eng.new_game({"seed": 77, "width": 28, "height": 28, "ai_count": 0})
	assert_eq(hud.guide_at, -1, "다른 판을 불러오거나 새로 시작하면 길잡이가 꺼져야 한다")
	assert_false(hud._coach.visible, "길잡이 말풍선도 함께 닫혀야 한다")


# #11: 선택 사건 창이 열린 채 다른 선택 사건이 있는 저장을 불러오면 새 선택 사건으로 바뀌어야 한다
func test_11_dilemma_modal_updates_on_load_with_different_dilemma() -> void:
	var eng_b: TycoonEngine = WorldFixture.flat_world([Vector2i(5, 14), Vector2i(23, 14)], [], 1)
	EventSystem.offer_dilemma(eng_b, "STRIKE")
	assert_true(bool(eng_b.save_to_file(TEST_DILEMMA_PATH)["ok"]))

	var eng_a: TycoonEngine = WorldFixture.flat_world([Vector2i(5, 14), Vector2i(23, 14)], [], 1)
	EventSystem.offer_dilemma(eng_a, "GRANT")
	var hud: HudController = _make_hud(eng_a)
	hud.refresh()
	assert_true(hud._modal.visible)
	assert_true(hud._modal_is_dilemma)
	assert_true(_labels_text(hud._modal_box).contains(TranslationServer.translate("DIL_GRANT_T")))

	assert_true(bool(eng_a.load_from_file(TEST_DILEMMA_PATH)["ok"]))
	hud.refresh()
	assert_true(hud._modal.visible)
	assert_true(_labels_text(hud._modal_box).contains(TranslationServer.translate("DIL_STRIKE_T")), "불러온 저장의 새 선택 사건(STRIKE)이 떠야 한다")
	assert_false(_labels_text(hud._modal_box).contains(TranslationServer.translate("DIL_GRANT_T")), "옛 판의 선택 사건(GRANT)이 남으면 안 된다")
	var btns: Array = hud._modal_box.find_children("*", "Button", true, false).filter(func(b: Node) -> bool: return not b.is_queued_for_deletion())
	assert_gt(btns.size(), 0)
	(btns[0] as Button).pressed.emit()
	assert_true((eng_a.state["active_dilemma"] as Dictionary).is_empty(), "새 선택 사건의 선택지가 정상 처리되어야 한다")


# #13: 신문을 열어도 엔진 state_hash()가 바뀌지 않고, 읽음·새 호·새 판 판별이 정확해야 한다
func test_13_newspaper_open_keeps_state_hash_and_tracks_unread() -> void:
	var eng_a := TycoonEngine.new({"seed": 19, "width": 40, "height": 40, "ai_count": 1})
	var eng_b := TycoonEngine.new({"seed": 19, "width": 40, "height": 40, "ai_count": 1})
	for _i: int in range(920):
		eng_a.step_tick()
		eng_b.step_tick()
	assert_eq(eng_a.state_hash(), eng_b.state_hash())
	assert_true(Newspaper.unread(eng_a))
	assert_true(Newspaper.unread(eng_b))

	var paper := Newspaper.new()
	add_child_autofree(paper)
	paper.open(eng_a)
	assert_eq(eng_a.state_hash(), eng_b.state_hash(), "신문을 열어도 엔진 state_hash()가 달라지면 안 된다")
	assert_false(Newspaper.unread(eng_a), "열어 본 판의 신문은 읽음 처리되어야 한다")
	assert_true(Newspaper.unread(eng_b), "열지 않은 판의 신문은 여전히 안 읽음이어야 한다")

	for _i: int in range(920):
		eng_a.step_tick()
	assert_true(Newspaper.unread(eng_a), "다음 호가 나오면 다시 안 읽음이 되어야 한다")

	eng_a.new_game({"seed": 19, "width": 40, "height": 40, "ai_count": 1})
	for _i: int in range(920):
		eng_a.step_tick()
	assert_true(Newspaper.unread(eng_a), "새 판의 첫 신문은 옛 판의 읽음 기록에 가려지면 안 된다")


# #14: 저장 묶음 불러오기 후 바뀐 화질·음소거·글자 크기가 즉시 반영되고 설정 화면에도 표시되어야 한다
func test_14_imported_options_sync_hud_audio_and_settings_view() -> void:
	var eng: TycoonEngine = WorldFixture.flat_world([Vector2i(5, 14), Vector2i(23, 14)], [], 1)
	var hud: HudController = _make_hud(eng)
	Options.write("quality", 0)
	Options.write("mute", false)
	Options.write("size", 0)
	hud.quality = 0
	hud.is_muted = false
	Options.apply_global()

	# 다른 기기에서 내보낸 설정(화질 높음, 음소거 켜짐, 글자 크게)을 불러온 상황
	Career.d["options"] = {"quality": 2, "mute": true, "size": 2, "lang": "ko", "safe": false, "saver": false}
	Career.save_file()
	Career.d = {}
	Career.load_file()
	Options.apply_global()
	hud.restyle()

	assert_true(AudioServer.is_bus_mute(0), "불러온 음소거 설정이 오디오 버스에 반영되어야 한다")
	assert_eq(hud.quality, 2, "불러온 화질 설정이 hud.quality에 반영되어야 한다")
	assert_true(hud.is_muted, "불러온 음소거 설정이 hud.is_muted에 반영되어야 한다")

	var box := VBoxContainer.new()
	add_child_autofree(box)
	SettingsView.fill(hud, box)
	var btns: Array = box.find_children("*", "Button", true, false)
	var q2_on: bool = false
	var sound_off: bool = false
	for b: Node in btns:
		var btn: Button = b as Button
		if btn.text == TranslationServer.translate("UI_Q_2") and String(btn.theme_type_variation) == "On":
			q2_on = true
		if btn.text == TranslationServer.translate("UI_SOUND_OFF"):
			sound_off = true
	assert_true(q2_on, "설정 화면이 불러온 화질(높음)을 표시해야 한다")
	assert_true(sound_off, "설정 화면이 불러온 음소거 상태를 표시해야 한다")


# #15: 길잡이 도중 언어를 바꾸면 말풍선 글도 새 언어로 다시 그려져야 한다
func test_15_guide_bubble_updates_language_on_restyle() -> void:
	TranslationServer.set_locale("ko")
	var eng: TycoonEngine = WorldFixture.flat_world([Vector2i(5, 14), Vector2i(23, 14)], [], 1)
	var hud: HudController = _make_hud(eng)
	hud.start_guide(true)
	hud._guide_step(0.1)
	assert_true(_labels_text(hud._coach).contains(String(Guide.STEPS[0]["text"]["ko"])))

	hud.set_option("lang", "en")
	Options.apply_global()
	hud.restyle()
	hud._guide_step(0.1)
	assert_true(_labels_text(hud._coach).contains(String(Guide.STEPS[0]["text"]["en"])), "언어를 바꾼 뒤 길잡이 말풍선이 영어로 바뀌어야 한다")


# #16: 달/화성 노선 만들기에서는 중복되는 트럭 단추가 뜨지 않아야 한다(지구에서는 유지)
func test_16_space_mode_row_hides_duplicate_truck_button() -> void:
	var space_eng := TycoonEngine.new({"seed": 7, "width": 40, "height": 40, "preset": "moon", "start_era": 5, "ai_count": 0})
	var space_hud: HudController = _make_hud(space_eng)
	space_hud.line_mode = "rail"
	space_hud.show_hint("pick")
	var road_btns: Array = space_hud._plan_body.find_children("Mode_road", "Button", true, false)
	var truck_btns: Array = space_hud._plan_body.find_children("Mode_truck", "Button", true, false)
	assert_eq(road_btns.size(), 1, "달 지도에서는 로버(road) 단추가 하나 있어야 한다")
	assert_eq(truck_btns.size(), 0, "달 지도에서는 중복되는 truck 단추가 뜨면 안 된다")

	var earth_eng: TycoonEngine = WorldFixture.flat_world([Vector2i(5, 14), Vector2i(23, 14)], [], 1)
	var earth_hud: HudController = _make_hud(earth_eng)
	earth_hud.line_mode = "rail"
	earth_hud.show_hint("pick")
	assert_eq(earth_hud._plan_body.find_children("Mode_road", "Button", true, false).size(), 1)
	assert_eq(earth_hud._plan_body.find_children("Mode_truck", "Button", true, false).size(), 1)


# #17b: 우주 해금 경력에서 달을 고른 뒤 초보 경력으로 바뀌면 자유 경영 지도가 balanced로 되돌아가야 한다
func test_17b_free_play_resets_locked_space_preset_after_career_downgrade() -> void:
	var eng: TycoonEngine = WorldFixture.flat_world([Vector2i(5, 14), Vector2i(23, 14)], [], 1)
	var hud: HudController = _make_hud(eng)
	Career.d["xp"] = Career.xp_for(12)
	hud.title.open(false, "free")
	hud.title.cfg["preset"] = "moon"
	hud.title.cfg["start_era"] = 5
	hud.title.show_page()
	assert_eq(String(hud.title.cfg["preset"]), "moon")

	Career.d = Career.FRESH.duplicate(true)
	hud.title.show_page()
	assert_eq(String(hud.title.cfg["preset"]), "balanced", "우주 잠긴 경력에서는 달 지도가 balanced로 초기화되어야 한다")

	var started: Array = []
	hud.title.play_requested.connect(func(c: Dictionary) -> void: started.append(c))
	for b: Node in hud.title.find_children("*", "Button", true, false):
		var btn: Button = b as Button
		if not btn.is_queued_for_deletion() and btn.text == TranslationServer.translate("UI_BEGIN"):
			btn.pressed.emit()
			break
	assert_eq(started.size(), 1)
	assert_eq(String(started[0]["preset"]), "balanced", "시작 단추로 잠긴 달 지도가 실행되면 안 된다")
