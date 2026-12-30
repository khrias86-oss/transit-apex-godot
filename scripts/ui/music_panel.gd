class_name MusicPanel
extends RefCounted

# 음악 고르기: 지금 나오는 곡, 넘기기, 틀어 둘 방식, 곡 목록


static func _t(k: String) -> String:
	return String(TranslationServer.translate(k))


static func fill(hud: HudController, out: VBoxContainer) -> void:
	var mode: String = String(Options.read("music_mode"))
	var one: String = String(Options.read("music_song"))
	var off: bool = hud.is_muted or float(Career.d.get("audio", {}).get("music", 0.7)) <= 0.001
	var now: String = Songs.title(hud.song_now)
	var name_l: Label = UiKit.label(_t("UI_MUSIC_MUTED") if off else (now if now != "" else _t("UI_MUSIC_REST")), "Strong", true)
	out.add_child(UiKit.card([UiKit.label(_t("UI_MUSIC_NOW"), "Dim"), UiKit.row([name_l, UiKit.button("", func() -> void: hud.song_asked.emit("prev"), "", "back"), UiKit.button("", func() -> void: hud.song_asked.emit("next"), "", "next")])]))
	if off:
		out.add_child(UiKit.button(_t("UI_MUSIC_UNMUTE"), func() -> void:
			if hud.is_muted:
				hud.toggle_mute()
			if float(Career.d.get("audio", {}).get("music", 0.7)) <= 0.001:
				hud.step_level("music", 0.7), "Primary", "sound"))
	var line: HBoxContainer = UiKit.row([])
	for m: Array in [["jazz", "UI_MUSIC_JAZZ"], ["era", "UI_MUSIC_ERA"], ["one", "UI_MUSIC_ONE"]]:
		line.add_child(UiKit.button(_t(m[1]), func() -> void:
			hud.set_option("music_mode", m[0])
			hud.song_asked.emit("mode"), "On" if mode == m[0] else "", "", true))
	out.add_child(UiKit.col([UiKit.label(_t("UI_MUSIC_MODE"), "Head"), line], 4))
	out.add_child(UiKit.label(_t("UI_MUSIC_MODE_" + mode.to_upper()), "Dim", true))
	for g: Array in [["jazz", "UI_MUSIC_G_JAZZ"], ["era", "UI_MUSIC_G_ERA"]]:
		out.add_child(UiKit.label(_t(g[1]), "Head"))
		for s: Array in Songs.LIST:
			if s[3] != g[0]:
				continue
			var playing: bool = hud.song_now == s[0]
			var b: Button = UiKit.button(Songs.title(s[0]), func() -> void: hud.song_asked.emit(s[0]), "On" if playing else "", "sound" if playing else "play", true)
			b.name = "Song_" + String(s[0])
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			var kind: Label = UiKit.label(_t("UI_SONG_" + String(s[4])), "Dim")
			kind.size_flags_horizontal = Control.SIZE_SHRINK_END
			out.add_child(UiKit.row([b] + ([kind] if g[0] == "jazz" else [])))
	if one != "" and mode == "one":
		out.add_child(UiKit.label(_t("UI_MUSIC_ONE_NOW") % Songs.title(one), "Dim", true))
