extends GutTest

# 설정: 저장되고, 깨진 값에도 버티고, 새 경력에도 기본값이 있다

var _path: String
var _was: Dictionary


func before_each() -> void:
	_path = Career.path
	_was = Career.d
	Career.path = "user://options_test.save"
	Career.d = Career.FRESH.duplicate(true)


func after_each() -> void:
	DirAccess.remove_absolute(Career.path)
	Career.path = _path
	Career.d = _was
	Options.apply_global()


func test_choices_survive_a_restart() -> void:
	Options.write("size", 2)
	Options.write("safe", true)
	Career.d = {}
	Career.load_file()
	assert_eq(int(Options.read("size")), 2)
	assert_true(bool(Options.read("safe")))
	assert_eq(Options.read("buzz"), true, "고르지 않은 것은 기본값")


func test_bad_values_fall_back() -> void:
	Options.write("quality", 9)
	Options.write("size", 77)
	Options.write("lang", "xx")
	assert_eq(Options.quality(), Quality.default_level())
	assert_eq(Options.size(), 1.3)
	var lang: String = TranslationServer.get_locale()
	Options.apply_global()
	assert_eq(TranslationServer.get_locale(), lang)


func test_colour_safe_signals_differ_from_red_and_green() -> void:
	Options.write("safe", true)
	Options.apply_global()
	assert_gt(UiKit.GOOD.b, UiKit.GOOD.g, "좋음은 파랑 쪽")
	assert_gt(absf(UiKit.GOOD.get_luminance() - UiKit.BAD.get_luminance()) + absf(UiKit.GOOD.b - UiKit.BAD.b), 0.5)
	Options.write("safe", false)
	Options.apply_global()
	assert_gt(UiKit.GOOD.g, UiKit.GOOD.b)


func test_every_setting_has_words_in_both_languages() -> void:
	var was: String = TranslationServer.get_locale()
	for lang: String in ["ko", "en"]:
		TranslationServer.set_locale(lang)
		for k: String in ["SAVER", "SAFE", "BUZZ"]:
			for tail: String in ["", "_B"]:
				var key: String = "UI_S_%s%s" % [k, tail]
				assert_ne(TranslationServer.translate(key), StringName(key))
	TranslationServer.set_locale(was)


# 흔들림 줄이기를 켜면 먼 곳으로 한 번에 옮겨 간다. 끄면 미끄러지듯 간다
func test_still_jumps_to_far_places() -> void:
	var keep: Variant = Options.read("still")
	for still: bool in [false, true]:
		(Career.d.get_or_add("options", {}) as Dictionary)["still"] = still
		var rig: CameraRig3D = load("res://scripts/world/camera_rig_3d.gd").new()
		add_child_autofree(rig)
		rig.set_process(false)
		rig.camera = Camera3D.new()
		rig.add_child(rig.camera)
		rig._target_goal = rig.target_pos + Vector3(60, 0, 0)
		rig._process(0.016)
		assert_eq(rig.target_pos.distance_to(rig._target_goal) < 0.01, still)
	(Career.d["options"] as Dictionary)["still"] = keep


# 웹에는 대신 쓸 글꼴이 없다. 게임 글에 우리 글꼴이 모르는 글자가 있으면 화면에 네모로 나온다
func test_every_letter_is_in_our_fonts() -> void:
	var quoted := RegEx.create_from_string("\"(?:[^\"\\\\\\n]|\\\\.)*\"")
	var fonts: Array = [load("res://assets/fonts/TransitSans-Medium.otf"), load("res://assets/fonts/TransitSans-Bold.otf")]
	var seen: Dictionary = {}
	for dir: String in ["res://scripts/ui", "res://scripts/engine", "res://scripts/content", "res://scripts/ext", "res://assets/i18n"]:
		for f: String in DirAccess.get_files_at(dir):
			if not f.get_extension() in ["gd", "csv"]:
				continue
			var text: String = FileAccess.get_file_as_string(dir.path_join(f))
			if f.ends_with("gd"):
				text = "".join(quoted.search_all(text).map(func(m: RegExMatch) -> String: return m.get_string()))
			for i: int in range(text.length()):
				var c: int = text.unicode_at(i)
				if c > 126 and not seen.has(c):
					seen[c] = f
	assert_gt(seen.size(), 500)
	var gone: Array = seen.keys().filter(func(c: int) -> bool: return fonts.any(func(x: Font) -> bool: return not x.has_char(c)))
	assert_eq(gone.map(func(c: int) -> String: return "%s(%s)" % [char(c), seen[c]]), [], "글꼴에 없는 글자")
