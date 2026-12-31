class_name SettingsView
extends RefCounted

# 설정 목록. 시작 화면과 게임 안 설정에서 같은 것을 쓴다.
# 좁은 세로 화면에서 4개 선택지가 잘리지 않도록 2x2 격자로 자동 전환한다(UX-14).


static func fill(hud: HudController, out: VBoxContainer) -> void:
	var narrow: bool = _is_narrow(hud)

	# 1. 화면과 조작
	var display_items: Array = [
		UiKit.section_head(_tr("UI_S_GRP_DISPLAY")),
		_pick("UI_S_LANG", [["ko", "한국어"], ["en", "English"]], TranslationServer.get_locale().substr(0, 2), func(v: Variant) -> void: hud.set_option("lang", v), narrow),
		_pick("UI_S_SIZE", [[0, _tr("UI_S_SIZE_0")], [1, _tr("UI_S_SIZE_1")], [2, _tr("UI_S_SIZE_2")]], int(Options.read("size")), func(v: Variant) -> void: hud.set_option("size", v), narrow),
		_pick("UI_S_GFX", [[0, _tr("UI_Q_0")], [1, _tr("UI_Q_1")], [2, _tr("UI_Q_2")]], Options.quality(), func(v: Variant) -> void: hud.set_option("quality", v), narrow),
		_pick("UI_S_FLOW", [[0, _tr("UI_FLOW_0")], [1, _tr("UI_FLOW_1")], [2, _tr("UI_FLOW_2")], [3, _tr("UI_FLOW_3")]], int(Options.read("day_flow")), func(v: Variant) -> void: hud.set_option("day_flow", v), narrow),
	]
	out.add_child(UiKit.card(display_items))

	# 2. 지도 이름표
	var tag_items: Array = [
		UiKit.section_head(_tr("UI_S_TAGS")),
		_pick("UI_S_TAG_PLANT", [[0, _tr("UI_TAG_OFF")], [1, _tr("UI_TAG_NAME")], [2, _tr("UI_TAG_MAKES")], [3, _tr("UI_TAG_ALL")]], int(Options.read("tag_plant")), func(v: Variant) -> void: hud.set_option("tag_plant", v), narrow),
		_pick("UI_S_TAG_TOWN", [[0, _tr("UI_TAG_OFF")], [1, _tr("UI_TAG_NAME")], [2, _tr("UI_TAG_POP")]], int(Options.read("tag_town")), func(v: Variant) -> void: hud.set_option("tag_town", v), narrow),
		_pick("UI_S_TAG_STATION", [[0, _tr("UI_TAG_OFF")], [1, _tr("UI_TAG_NAME")], [2, _tr("UI_TAG_WAIT")]], int(Options.read("tag_station")), func(v: Variant) -> void: hud.set_option("tag_station", v), narrow),
	]
	out.add_child(UiKit.card(tag_items))

	# 3. 접근성과 절전
	var access_items: Array = [
		UiKit.section_head(_tr("UI_S_GRP_ACCESS")),
		_flag(hud, "saver"),
		UiKit.rule(),
		_flag(hud, "safe"),
		UiKit.rule(),
		_flag(hud, "still"),
	]
	if OS.has_feature("mobile"):
		access_items.append(UiKit.rule())
		access_items.append(_flag(hud, "buzz"))
	out.add_child(UiKit.card(access_items))

	# 4. 소리와 음악
	var muted: bool = bool(Options.read("mute"))
	var audio_items: Array = [
		UiKit.section_head(_tr("UI_S_GRP_AUDIO")),
		UiKit.button(_tr("UI_SOUND_OFF") if muted else _tr("UI_SOUND_ON"), func() -> void: hud.toggle_mute(), "" if muted else "On", "sound"),
	]
	var lv: Dictionary = Career.d.get("audio", {"music": 0.7, "world": 0.9, "sfx": 0.9})
	for k: String in ["music", "world", "sfx"]:
		var name_l: Label = UiKit.label("%s  %d%%" % [_tr("UI_VOL_" + k.to_upper()), roundi(float(lv.get(k, 0.8)) * 100.0)], "Strong")
		name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		audio_items.append(UiKit.row([
			name_l,
			UiKit.button("", func() -> void: hud.step_level(k, -0.1), "", "minus"),
			UiKit.button("", func() -> void: hud.step_level(k, 0.1), "", "plus")
		], UiKit.SP_2))
	audio_items.append(UiKit.rule())
	audio_items.append(UiKit.section_head(_tr("UI_INFO_MUSIC")))
	var music_box: VBoxContainer = UiKit.col([], UiKit.SP_2)
	MusicPanel.fill(hud, music_box, hud.title != null and hud.title.visible)
	audio_items.append(music_box)
	out.add_child(UiKit.card(audio_items))

	# 5. 저장과 기타
	var data_items: Array = [UiKit.section_head(_tr("UI_S_GRP_DATA"))]
	if OS.has_feature("web"):
		data_items.append(UiKit.label(_tr("UI_S_MOVE"), "Strong"))
		data_items.append(UiKit.label(_tr("UI_S_MOVE_B"), "Dim", true))
		data_items.append(UiKit.row([
			UiKit.button(_tr("UI_S_EXPORT"), func() -> void: hud.saves_out.emit(), "", "save", true),
			UiKit.button(_tr("UI_S_IMPORT"), func() -> void: hud.saves_in.emit(), "", "undo", true)
		], UiKit.SP_2))
		data_items.append(UiKit.rule())
	elif not OS.has_feature("mobile"):
		data_items.append(UiKit.button(_tr("UI_S_FOLDER"), func() -> void: OS.shell_open(ProjectSettings.globalize_path("user://")), "", "save"))
	data_items.append(UiKit.button(_tr("UI_S_TIPS"), func() -> void: hud.tips_again()))
	data_items.append(UiKit.button(_tr("UI_PERF"), func() -> void: hud.toggle_perf(), "On" if hud.perf_on else ""))
	out.add_child(UiKit.card(data_items))


static func _is_narrow(hud: HudController) -> bool:
	if hud == null or not hud.is_inside_tree() or hud.get_viewport() == null:
		return false
	var s: Vector2 = hud.get_viewport().get_visible_rect().size
	return s.x < 540.0


# 이름 아래에 고를 것을 놓는다. 좁은 화면에서 4개 이상이면 2열 격자로 배치해 영어 잘림을 막는다(UX-14)
static func _pick(title: String, choices: Array, now: Variant, act: Callable, narrow: bool) -> VBoxContainer:
	var btns: Array = []
	for c: Array in choices:
		btns.append(UiKit.button(c[1], act.bind(c[0]), "On" if c[0] == now else "", "", true))
	var strip: Control = UiKit.grid(2, btns, UiKit.SP_2) if (narrow and choices.size() >= 4) else UiKit.row(btns, UiKit.SP_2)
	return UiKit.col([UiKit.label(_tr(title), "Strong"), strip], UiKit.SP_1)


static func _flag(hud: HudController, key: String) -> HBoxContainer:
	var on: bool = bool(Options.read(key))
	var words: VBoxContainer = UiKit.col([
		UiKit.label(_tr("UI_S_" + key.to_upper()), "Strong", true),
		UiKit.label(_tr("UI_S_%s_B" % key.to_upper()), "Dim", true)
	], UiKit.SP_1)
	var b: Button = UiKit.button(_tr("UI_S_ON") if on else _tr("UI_S_OFF"), func() -> void: hud.set_option(key, not on), "On" if on else "")
	b.custom_minimum_size = Vector2(68, UiKit.TOUCH)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return UiKit.row([words, b], UiKit.SP_2)


static func _tr(k: String) -> String:
	return TranslationServer.translate(k)
