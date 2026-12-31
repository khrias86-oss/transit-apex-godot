class_name SettingsView
extends RefCounted

# 설정 목록. 시작 화면과 게임 안 '세계' 창이 같은 것을 쓴다.


static func fill(hud: HudController, out: VBoxContainer) -> void:
	_pick(out, "UI_S_LANG", [["ko", "한국어"], ["en", "English"]], TranslationServer.get_locale().substr(0, 2), func(v: Variant) -> void: hud.set_option("lang", v))
	_pick(out, "UI_S_SIZE", [[0, _tr("UI_S_SIZE_0")], [1, _tr("UI_S_SIZE_1")], [2, _tr("UI_S_SIZE_2")]], int(Options.read("size")), func(v: Variant) -> void: hud.set_option("size", v))
	_pick(out, "UI_S_GFX", [[0, _tr("UI_Q_0")], [1, _tr("UI_Q_1")], [2, _tr("UI_Q_2")]], Options.quality(), func(v: Variant) -> void: hud.set_option("quality", v))
	_pick(out, "UI_S_FLOW", [[0, _tr("UI_FLOW_0")], [1, _tr("UI_FLOW_1")], [2, _tr("UI_FLOW_2")], [3, _tr("UI_FLOW_3")]], int(Options.read("day_flow")), func(v: Variant) -> void: hud.set_option("day_flow", v))
	out.add_child(UiKit.label(_tr("UI_S_TAGS"), "Title"))
	_pick(out, "UI_S_TAG_PLANT", [[0, _tr("UI_TAG_OFF")], [1, _tr("UI_TAG_NAME")], [2, _tr("UI_TAG_MAKES")], [3, _tr("UI_TAG_ALL")]], int(Options.read("tag_plant")), func(v: Variant) -> void: hud.set_option("tag_plant", v))
	_pick(out, "UI_S_TAG_TOWN", [[0, _tr("UI_TAG_OFF")], [1, _tr("UI_TAG_NAME")], [2, _tr("UI_TAG_POP")]], int(Options.read("tag_town")), func(v: Variant) -> void: hud.set_option("tag_town", v))
	_pick(out, "UI_S_TAG_STATION", [[0, _tr("UI_TAG_OFF")], [1, _tr("UI_TAG_NAME")], [2, _tr("UI_TAG_WAIT")]], int(Options.read("tag_station")), func(v: Variant) -> void: hud.set_option("tag_station", v))
	out.add_child(UiKit.rule())
	_flag(hud, out, "saver")
	_flag(hud, out, "safe")
	_flag(hud, out, "still")
	if OS.has_feature("mobile"):
		_flag(hud, out, "buzz")
	out.add_child(UiKit.label(_tr("UI_VOLUME"), "Head"))
	var muted: bool = bool(Options.read("mute"))
	out.add_child(UiKit.button(_tr("UI_SOUND_OFF") if muted else _tr("UI_SOUND_ON"), func() -> void: hud.toggle_mute(), "" if muted else "On", "sound"))
	var lv: Dictionary = Career.d.get("audio", {"music": 0.7, "world": 0.9, "sfx": 0.9})
	for k: String in ["music", "world", "sfx"]:
		var name_l: Label = UiKit.label("%s  %d%%" % [_tr("UI_VOL_" + k.to_upper()), roundi(float(lv.get(k, 0.8)) * 100.0)], "")
		name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		out.add_child(UiKit.row([name_l, UiKit.button("", func() -> void: hud.step_level(k, -0.1), "", "minus"), UiKit.button("", func() -> void: hud.step_level(k, 0.1), "", "plus")]))
	out.add_child(UiKit.rule())
	out.add_child(UiKit.label(_tr("UI_INFO_MUSIC"), "Title"))
	MusicPanel.fill(hud, out)
	out.add_child(UiKit.rule())
	if OS.has_feature("web"):
		out.add_child(UiKit.label(_tr("UI_S_MOVE"), "Head"))
		out.add_child(UiKit.label(_tr("UI_S_MOVE_B"), "Dim", true))
		out.add_child(UiKit.row([UiKit.button(_tr("UI_S_EXPORT"), func() -> void: hud.saves_out.emit(), "", "save", true), UiKit.button(_tr("UI_S_IMPORT"), func() -> void: hud.saves_in.emit(), "", "undo", true)]))
	elif not OS.has_feature("mobile"):
		out.add_child(UiKit.label(_tr("UI_S_MOVE"), "Head"))
		out.add_child(UiKit.button(_tr("UI_S_FOLDER"), func() -> void: OS.shell_open(ProjectSettings.globalize_path("user://")), "", "save"))
	out.add_child(UiKit.label(_tr("UI_S_MORE"), "Head"))
	out.add_child(UiKit.button(_tr("UI_S_TIPS"), func() -> void: hud.tips_again()))
	out.add_child(UiKit.button(_tr("UI_PERF"), func() -> void: hud.toggle_perf(), "On" if hud.perf_on else ""))


# 이름 아래에 고를 것을 나란히 놓는다. 지금 고른 것은 색이 다르다
static func _pick(out: VBoxContainer, title: String, choices: Array, now: Variant, act: Callable) -> void:
	var line: HBoxContainer = UiKit.row([])
	for c: Array in choices:
		line.add_child(UiKit.button(c[1], act.bind(c[0]), "On" if c[0] == now else "", "", true))
	out.add_child(UiKit.col([UiKit.label(_tr(title), "Head"), line], 4))


static func _flag(hud: HudController, out: VBoxContainer, key: String) -> void:
	var on: bool = bool(Options.read(key))
	var words: VBoxContainer = UiKit.col([UiKit.label(_tr("UI_S_" + key.to_upper()), "Strong", true), UiKit.label(_tr("UI_S_%s_B" % key.to_upper()), "Dim", true)], 2)
	var b: Button = UiKit.button(_tr("UI_S_ON") if on else _tr("UI_S_OFF"), func() -> void: hud.set_option(key, not on), "On" if on else "")
	b.custom_minimum_size.x = 64
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	out.add_child(UiKit.row([words, b]))


static func _tr(k: String) -> String:
	return TranslationServer.translate(k)
