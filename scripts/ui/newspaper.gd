class_name Newspaper
extends ColorRect

# 석 달마다 나오는 지역 신문 한 장. 기사는 Gazette에, 어떤 기사를 실을지는 확장 press에 있다.
# 모든 글자 14pt 이상(5단계 규격), 고대비(PAPER_INK/PAPER_FADE), 안전 영역 준수(UX-13, UX-19, UX-29).

const INK: Color = UiKit.PAPER_INK
const PAPER: Color = UiKit.PAPER_BG
const FADE: Color = UiKit.PAPER_FADE

var eng: TycoonEngine
var _at: int = 0
var _sheet: PanelContainer
var _scroll: ScrollContainer


func _init() -> void:
	color = UiKit.SURFACE_SHADE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false


# UI 쪽에서만 읽은 호수를 기억한다. 엔진 상태(state_hash)를 직접 고치지 않기 위해서다.
static var _read: Dictionary = {}   # TycoonEngine instance_id -> 읽은 최고 호수


static func _forget_id(id: int) -> void:
	_read.erase(id)


static func _prune_read() -> void:
	for k: int in _read.keys():
		if not is_instance_id_valid(k):
			_read.erase(k)


func open(engine: TycoonEngine, at: int = 0) -> void:
	eng = engine
	var issues: Array = Ext.data(eng, "press")["issues"]
	if issues.is_empty():
		return
	_at = clampi(at, 0, issues.size() - 1)
	_prune_read()
	var id: int = eng.get_instance_id()
	var clear_cb: Callable = Newspaper._forget_id.bind(id)
	if not eng.world_rebuilt.is_connected(clear_cb):
		eng.world_rebuilt.connect(clear_cb, CONNECT_ONE_SHOT)
	_read[id] = maxi(int(_read.get(id, 0)), int(issues[_at]["no"]))
	UiKit.clear(self)
	_draw_page(issues[_at], issues.size())
	visible = true


static func unread(engine: TycoonEngine) -> bool:
	var d: Dictionary = Ext.data(engine, "press")
	var id: int = engine.get_instance_id()
	var seen: int = maxi(int(_read.get(id, 0)), int(d.get("read", 0)))
	return int(d["no"]) > seen


# 기사 한 편의 제목과 본문. 빈칸을 도시, 회사, 연도로 채운다
static func story(engine: TycoonEngine, item: Dictionary) -> Array:
	for s: Dictionary in Gazette.all():
		if s["id"] == item["id"]:
			var words: Array = s["ko" if TranslationServer.get_locale().begins_with("ko") else "en"]
			var town: String = ""
			for t: Dictionary in engine.state["towns"]:
				if t["id"] == item["town"]:
					town = Names.t(t["name"])
			var rival: String = Names.t("UI_RIVAL")
			for c: Dictionary in engine.state["companies"]:
				if c["id"] == item["rival"]:
					rival = Names.company(c)
			var fill: Dictionary = {"company": Names.company(engine.get_player()), "town": town, "rival": rival, "year": str(item["year"])}
			return [String(words[0]).format(fill), String(words[1]).format(fill)]
	return ["", ""]


# 5단계 글자 변형(Display/Title/Subhead/Strong/Body)만 써서 모든 신문 본문을 14pt 이상으로 유지한다
func _text(text: String, variation: String, col: Color = INK, center: bool = false) -> Label:
	var l: Label = UiKit.label(text, variation, true)
	l.add_theme_color_override("font_color", col)
	if center:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


func _rule(thick: float) -> ColorRect:
	var r := ColorRect.new()
	r.color = INK
	r.custom_minimum_size = Vector2(0, thick)
	return r


func _margins() -> Vector4:
	var scale: Vector2 = get_viewport().get_screen_transform().get_scale() if get_viewport() != null else Vector2.ONE
	var m := Vector4(UiKit.SP_3, UiKit.SP_3, UiKit.SP_3, UiKit.SP_3)
	if OS.has_feature("mobile"):
		var safe: Rect2i = DisplayServer.get_display_safe_area()
		var win: Vector2i = DisplayServer.window_get_size()
		m.x = maxf(m.x, float(safe.position.x) / maxf(0.01, scale.x))
		m.y = maxf(m.y, float(safe.position.y) / maxf(0.01, scale.y))
		m.z = maxf(m.z, float(win.x - safe.end.x) / maxf(0.01, scale.x))
		m.w = maxf(m.w, float(win.y - safe.end.y) / maxf(0.01, scale.y))
	return m


func _draw_page(issue: Dictionary, count: int) -> void:
	var view: Vector2 = get_viewport().get_visible_rect().size
	var m: Vector4 = _margins()
	var avail_w: float = maxf(260.0, view.x - m.x - m.z)
	var avail_h: float = maxf(240.0, view.y - m.y - m.w)
	var wide: bool = view.x > view.y
	var w: float = minf(600.0 if wide else 440.0, avail_w)
	_sheet = PanelContainer.new()
	var skin: StyleBoxFlat = UiKit.box(PAPER, UiKit.RAD_SM, UiKit.SP_4)
	skin.shadow_color = Color(0, 0, 0, 0.45)
	skin.shadow_size = 16
	_sheet.add_theme_stylebox_override("panel", skin)
	_sheet.custom_minimum_size = Vector2(w, 0)
	var items: Array = issue["items"]
	var big: Dictionary = (eng.state["towns"] as Array)[0]
	for t: Dictionary in eng.state["towns"]:
		if int(t["population"]) > int(big["population"]):
			big = t
	var page: VBoxContainer = UiKit.col([], UiKit.SP_2)
	page.add_child(_text(Names.t("UI_PRESS_NAME") % Names.t(big["name"]), "Display", INK, true))
	page.add_child(_rule(3))
	page.add_child(_text(Names.t("UI_PRESS_DATE") % [int(issue["year"]), int(issue["month"]), int(issue["no"])], "Body", FADE, true))
	page.add_child(_rule(1))
	var lead: Array = story(eng, items[0])
	page.add_child(_text(lead[0], "Title", INK))
	page.add_child(_text(lead[1], "Body", INK))
	page.add_child(_rule(1))
	var rest: Array = []
	var ads: Array = []
	for it: Dictionary in items.slice(1):
		var s: Array = story(eng, it)
		if String(it["when"]).begins_with("ad_"):
			var frame := PanelContainer.new()
			frame.add_theme_stylebox_override("panel", UiKit.box(Color(0, 0, 0, 0.05), UiKit.RAD_SM, UiKit.SP_3, INK))
			frame.add_child(UiKit.col([
				_text(Names.t("UI_PRESS_AD"), "Strong", FADE),
				_text(s[0], "Subhead", INK, true),
				_text(s[1], "Body", INK, true)
			], UiKit.SP_1))
			ads.append(frame)
		else:
			rest.append(UiKit.col([_text(s[0], "Subhead", INK), _text(s[1], "Body", INK)], UiKit.SP_1))
	var columns: BoxContainer = UiKit.row([], UiKit.SP_4) if wide else UiKit.col([], UiKit.SP_3)
	for c: Control in rest:
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		columns.add_child(c)
	page.add_child(columns)
	for a: Control in ads:
		page.add_child(a)
	page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll = TouchScroll.new()
	_scroll.add_child(page)
	_sheet.add_child(_scroll)
	var older: Button = UiKit.button(Names.t("UI_PRESS_OLD"), func() -> void: open(eng, _at + 1), "", "", true)
	older.disabled = _at >= count - 1
	var newer: Button = UiKit.button(Names.t("UI_PRESS_NEW"), func() -> void: open(eng, _at - 1), "", "", true)
	newer.disabled = _at == 0
	var foot: HBoxContainer = UiKit.row([older, newer, UiKit.button(Names.t("UI_CLOSE"), func() -> void: visible = false, "Primary", "", true)], UiKit.SP_2)
	var wrap := MarginContainer.new()
	wrap.set_anchors_preset(Control.PRESET_FULL_RECT)
	wrap.add_theme_constant_override("margin_left", int(m.x))
	wrap.add_theme_constant_override("margin_top", int(m.y))
	wrap.add_theme_constant_override("margin_right", int(m.z))
	wrap.add_theme_constant_override("margin_bottom", int(m.w))
	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	center.add_child(UiKit.col([_sheet, foot], UiKit.SP_3))
	wrap.add_child(center)
	add_child(wrap)
	# 글이 화면보다 길면 신문 안에서 넘겨 본다(안전 영역과 하단 단추 높이를 뺀 공간에 맞춤)
	await get_tree().process_frame
	await get_tree().process_frame
	if is_instance_valid(page) and is_instance_valid(_scroll):
		var max_scroll_h: float = maxf(120.0, avail_h - float(UiKit.TOUCH_LG + UiKit.SP_3 + UiKit.SP_4 * 2))
		_scroll.custom_minimum_size = Vector2(w - float(UiKit.SP_4 * 2), minf(page.get_combined_minimum_size().y, max_scroll_h))


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and visible and eng != null:
		open.call_deferred(eng, _at)
