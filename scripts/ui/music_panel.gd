class_name MusicPanel
extends RefCounted

# 음악 고르기: [1단 현재 상태 → 2단 재생·방식 조작 → 3단 곡 목록] 차례를 따른다(UX-22, UX-34).


static func _t(k: String) -> String:
	return String(TranslationServer.translate(k))


static func fill(hud: HudController, out: VBoxContainer, in_title: bool = false) -> void:
	var mode: String = String(Options.read("music_mode"))
	var one: String = String(Options.read("music_song"))
	var off: bool = hud.is_muted or float(Career.d.get("audio", {}).get("music", 0.7)) <= 0.001
	var now: String = Songs.title(hud.song_now)
	var is_title: bool = in_title or (hud.title != null and hud.title.visible)

	# 1단: 한 줄 답 — 지금 나오는 곡과 재생 방식
	var verdict: String = _t("UI_MUSIC_MUTED") if off else (now if now != "" else _t("UI_MUSIC_REST"))
	var detail: String = _t("UI_MUSIC_ONE_NOW") % Songs.title(one) if (one != "" and mode == "one") else _t("UI_MUSIC_MODE_" + mode.to_upper())
	out.add_child(UiKit.summary_card(verdict, detail, UiKit.GOLD if off else UiKit.SKY, "sound"))

	# 2단: 조작(넘기기·소리 켜기·재생 방식) — 시작 화면 설정에서는 '이어서 하기'가 Primary이므로 'On'으로 낮춘다(UX-34)
	var ctrl_items: Array = [
		UiKit.row([
			UiKit.label(_t("UI_MUSIC_NOW"), "Strong", true),
			UiKit.button("", func() -> void: hud.song_asked.emit("prev"), "", "back"),
			UiKit.button("", func() -> void: hud.song_asked.emit("next"), "", "next")
		], UiKit.SP_2)
	]
	if off:
		ctrl_items.append(UiKit.button(_t("UI_MUSIC_UNMUTE"), func() -> void:
			if hud.is_muted:
				hud.toggle_mute()
			if float(Career.d.get("audio", {}).get("music", 0.7)) <= 0.001:
				hud.step_level("music", 0.7), "On" if is_title else "Primary", "sound", true))
	var line: HBoxContainer = UiKit.row([], UiKit.SP_2)
	for m: Array in [["jazz", "UI_MUSIC_JAZZ"], ["era", "UI_MUSIC_ERA"], ["one", "UI_MUSIC_ONE"]]:
		line.add_child(UiKit.button(_t(m[1]), func() -> void:
			hud.set_option("music_mode", m[0])
			hud.song_asked.emit("mode"), "On" if mode == m[0] else "", "", true))
	ctrl_items.append(UiKit.col([UiKit.label(_t("UI_MUSIC_MODE"), "Dim"), line], UiKit.SP_1))
	out.add_child(UiKit.card(ctrl_items))

	# 3단: 곡 목록 — 재즈 장르 라벨 폭을 고정(112pt, 우측 정렬)해 곡 버튼 우측 끝선을 1px까지 맞춘다(UX-22)
	for g: Array in [["jazz", "UI_MUSIC_G_JAZZ"], ["era", "UI_MUSIC_G_ERA"]]:
		out.add_child(UiKit.section_head(_t(g[1])))
		var rows: Array = []
		for s: Array in Songs.LIST:
			if s[3] != g[0]:
				continue
			var playing: bool = hud.song_now == s[0]
			var b: Button = UiKit.button(Songs.title(s[0]), func() -> void: hud.song_asked.emit(s[0]), "On" if playing else "", "sound" if playing else "play", true)
			b.name = "Song_" + String(s[0])
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			if g[0] == "jazz":
				var kind: Label = UiKit.label(_t("UI_SONG_" + String(s[4])), "Dim")
				kind.custom_minimum_size.x = 112.0
				kind.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
				kind.size_flags_horizontal = Control.SIZE_SHRINK_END
				kind.size_flags_vertical = Control.SIZE_SHRINK_CENTER
				kind.clip_text = true
				kind.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
				rows.append(UiKit.row([b, kind], UiKit.SP_2))
			else:
				rows.append(b)
		out.add_child(UiKit.card(rows))
