class_name Newspaper
extends ColorRect

# 석 달마다 나오는 지역 신문 한 장. 기사는 Gazette에, 어떤 기사를 실을지는 확장 press에 있다.

const INK: Color = Color("#2a2620")
const PAPER: Color = Color("#ece4d0")
const FADE: Color = Color("#6f6552")

var eng: TycoonEngine
var _at: int = 0
var _sheet: PanelContainer
var _scroll: ScrollContainer


func _init() -> void:
	color = Color(0, 0, 0, 0.55)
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


func _text(text: String, size_px: int, bold: bool, col: Color = INK, center: bool = false) -> Label:
	var l: Label = UiKit.label(text, "Strong" if bold else "", true)
	l.add_theme_font_size_override("font_size", size_px)
	l.add_theme_color_override("font_color", col)
	if center:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


func _rule(thick: float) -> ColorRect:
	var r := ColorRect.new()
	r.color = INK
	r.custom_minimum_size = Vector2(0, thick)
	return r


func _draw_page(issue: Dictionary, count: int) -> void:
	var view: Vector2 = get_viewport().get_visible_rect().size
	var wide: bool = view.x > view.y
	var w: float = minf(560.0 if wide else 440.0, view.x - 24.0)
	_sheet = PanelContainer.new()
	var skin: StyleBoxFlat = UiKit.box(PAPER, 3, 16)
	skin.shadow_color = Color(0, 0, 0, 0.45)
	skin.shadow_size = 14
	_sheet.add_theme_stylebox_override("panel", skin)
	_sheet.custom_minimum_size = Vector2(w, 0)
	var items: Array = issue["items"]
	var big: Dictionary = (eng.state["towns"] as Array)[0]
	for t: Dictionary in eng.state["towns"]:
		if int(t["population"]) > int(big["population"]):
			big = t
	var page: VBoxContainer = UiKit.col([], 7)
	page.add_child(_text(Names.t("UI_PRESS_NAME") % Names.t(big["name"]), 25, true, INK, true))
	page.add_child(_rule(3))
	page.add_child(_text(Names.t("UI_PRESS_DATE") % [int(issue["year"]), int(issue["month"]), int(issue["no"])], 11, false, FADE, true))
	page.add_child(_rule(1))
	var lead: Array = story(eng, items[0])
	page.add_child(_text(lead[0], 21, true))
	page.add_child(_text(lead[1], 14, false))
	page.add_child(_rule(1))
	var rest: Array = []
	var ads: Array = []
	for it: Dictionary in items.slice(1):
		var s: Array = story(eng, it)
		if String(it["when"]).begins_with("ad_"):
			var frame := PanelContainer.new()
			frame.add_theme_stylebox_override("panel", UiKit.box(Color(0, 0, 0, 0.04), 0, 9, INK))
			frame.add_child(UiKit.col([_text(Names.t("UI_PRESS_AD"), 10, false, FADE), _text(s[0], 14, true, INK, true), _text(s[1], 12, false, INK, true)], 3))
			ads.append(frame)
		else:
			rest.append(UiKit.col([_text(s[0], 15, true), _text(s[1], 13, false)], 3))
	var columns: BoxContainer = UiKit.row([], 14) if wide else UiKit.col([], 10)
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
	var foot: HBoxContainer = UiKit.row([older, newer, UiKit.button(Names.t("UI_CLOSE"), func() -> void: visible = false, "Primary", "", true)])
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.add_child(UiKit.col([_sheet, foot], 10))
	add_child(center)
	# 글이 화면보다 길면 신문 안에서 넘겨 본다
	await get_tree().process_frame
	await get_tree().process_frame
	if is_instance_valid(page) and is_instance_valid(_scroll):
		_scroll.custom_minimum_size = Vector2(w - 32.0, minf(page.get_combined_minimum_size().y, view.y - 120.0))
