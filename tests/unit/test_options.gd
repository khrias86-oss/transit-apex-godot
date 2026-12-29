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
