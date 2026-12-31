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
