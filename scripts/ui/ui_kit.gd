class_name UiKit
extends RefCounted

# 화면의 색·글꼴·크기는 모두 여기 한 곳에서 정한다. 1 UI 단위 = 1pt.

const INK := Color("#0d1826")
const PANEL := Color(0.055, 0.098, 0.152, 0.95)
const RAISED := Color("#1b2c42")
const LINE := Color(1, 1, 1, 0.10)
const TEXT := Color("#f2f5f9")
const DIM := Color("#a9b8ca")
const GOLD := Color("#ffc53d")
static var GOOD := Color("#4cd7a0")
static var BAD := Color("#ff8076")
static var safe: bool = false
const SKY := Color("#6cc0ff")

const TOUCH: int = 44
const SIZE_BODY: int = 14
const SIZE_SMALL: int = 13
const SIZE_TITLE: int = 17
const SIZE_NUMBER: int = 20

static var _icons: Dictionary = {}


# 초록과 빨강을 가리기 어려운 사람을 위해 파랑과 주황으로 바꾼다
static func set_safe(on: bool) -> void:
	safe = on
	GOOD = Color("#59a9ff") if on else Color("#4cd7a0")
	BAD = Color("#ff8a2b") if on else Color("#ff8076")


static func theme() -> Theme:
	var th := Theme.new()
	var medium: Font = load("res://assets/fonts/TransitSans-Medium.otf")
	var bold: Font = load("res://assets/fonts/TransitSans-Bold.otf")
	th.default_font = medium
	th.default_font_size = SIZE_BODY
	th.set_color("font_color", "Label", TEXT)
	for v: Array in [["Dim", medium, SIZE_SMALL, DIM], ["Title", bold, SIZE_TITLE, TEXT], ["Number", bold, SIZE_NUMBER, TEXT], ["Strong", bold, SIZE_BODY, TEXT], ["Head", bold, SIZE_SMALL, GOLD]]:
		th.set_type_variation(v[0], "Label")
		th.set_font("font", v[0], v[1])
		th.set_font_size("font_size", v[0], v[2])
		th.set_color("font_color", v[0], v[3])
	th.set_stylebox("panel", "PanelContainer", box(PANEL, 14, 12, LINE))
	th.set_type_variation("Card", "PanelContainer")
	th.set_stylebox("panel", "Card", box(RAISED, 10, 10))
	_button(th, "Button", Color("#29425f"), TEXT, medium)   # 카드 바탕(RAISED) 위에서도 누르는 곳이 보이게
	for v: Array in [["Primary", GOLD, INK], ["Danger", Color("#8f2f2b"), TEXT], ["On", Color("#2f6fa8"), TEXT], ["Ghost", Color(1, 1, 1, 0.0), TEXT]]:
		th.set_type_variation(v[0], "Button")
		_button(th, v[0], v[1], v[2], bold if v[0] == "Primary" else medium)
	# 오른쪽 메뉴: 낮은 화면(iPhone 가로)에서도 다섯 개가 들어가게 위아래 여백을 줄인다
	for v: Array in [["Rail", RAISED], ["RailOn", Color("#2f6fa8")]]:
		th.set_type_variation(v[0], "Button")
		_button(th, v[0], v[1], TEXT, medium)
		for st: String in ["normal", "hover", "pressed", "disabled"]:
			var sb: StyleBoxFlat = th.get_stylebox(st, v[0])
			sb.content_margin_top = 5
			sb.content_margin_bottom = 5
			sb.content_margin_left = 4
			sb.content_margin_right = 4
		th.set_constant("v_separation", v[0], 2)
	th.set_constant("separation", "HBoxContainer", 8)
	th.set_constant("separation", "VBoxContainer", 8)
	th.set_constant("h_separation", "GridContainer", 8)
	th.set_constant("v_separation", "GridContainer", 8)
	th.set_stylebox("grabber_area", "HSlider", box(GOLD, 6, 0))
	th.set_stylebox("slider", "HSlider", box(Color(1, 1, 1, 0.18), 6, 6))
	th.set_stylebox("background", "ProgressBar", box(Color(1, 1, 1, 0.14), 4, 0))
	th.set_stylebox("fill", "ProgressBar", box(GOLD, 4, 0))
	return th


static func box(bg: Color, radius: int, pad: int, border: Color = Color.TRANSPARENT) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(pad)
	if border.a > 0.0:
		sb.border_color = border
		sb.set_border_width_all(1)
	return sb


static func _button(th: Theme, type: String, bg: Color, fg: Color, font: Font) -> void:
	for state: Array in [["normal", 0.0], ["hover", 0.06], ["pressed", -0.18]]:
		var c: Color = bg.lightened(state[1]) if state[1] >= 0.0 else bg.darkened(-state[1])
		th.set_stylebox(state[0], type, box(c, 10, 10))
	th.set_stylebox("disabled", type, box(Color(bg.r, bg.g, bg.b, bg.a * 0.35), 10, 10))
	th.set_stylebox("focus", type, StyleBoxEmpty.new())
	th.set_color("font_disabled_color", type, Color(TEXT, 0.45))
	for c: String in ["font_color", "font_hover_color", "font_pressed_color", "icon_normal_color", "icon_hover_color", "icon_pressed_color"]:
		th.set_color(c, type, fg)
	th.set_color("icon_disabled_color", type, Color(fg, 0.4))
	th.set_font("font", type, font)
	th.set_font_size("font_size", type, SIZE_BODY)
	th.set_constant("icon_max_width", type, 22)
	th.set_constant("h_separation", type, 6)


static func icon(name: String) -> Texture2D:
	if not _icons.has(name):
		_icons[name] = load("res://assets/icons/%s.svg" % name)
	return _icons[name]


# 한국어 줄바꿈은 글자마다 끊긴다("줍니/다"). 한글 사이에 보이지 않는 이음표를 넣어 띄어쓴 자리에서만 넘어가게 한다
static func keep(text: String) -> String:
	var out := PackedStringArray()
	for i: int in range(text.length()):
		out.append(text[i])
		var c: int = text.unicode_at(i)
		if c >= 0xAC00 and c <= 0xD7A3 and i + 1 < text.length() and not text[i + 1] in [" ", "\n"]:
			out.append(char(0x2060))
	return "".join(out)


static func label(text: String, variation: String = "", wrap: bool = false) -> Label:
	var l := Label.new()
	l.text = keep(text) if wrap else text
	l.theme_type_variation = variation
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


static func button(text: String, on_press: Callable, variation: String = "", icon_name: String = "", expand: bool = false) -> Button:
	var b := Button.new()
	b.text = text
	b.theme_type_variation = variation
	b.custom_minimum_size = Vector2(TOUCH, TOUCH)
	b.focus_mode = Control.FOCUS_NONE
	b.clip_text = expand and text != ""
	if icon_name != "":
		b.icon = icon(icon_name)
		if text == "":
			b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if expand:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.pressed.connect(on_press)
	return b


static func row(items: Array, gap: int = 8) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", gap)
	for c: Control in items:
		h.add_child(c)
	return h


static func col(items: Array, gap: int = 6) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", gap)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for c: Control in items:
		v.add_child(c)
	return v


static func card(items: Array) -> PanelContainer:
	var p := PanelContainer.new()
	p.theme_type_variation = "Card"
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.add_child(col(items))
	return p


# 이름은 왼쪽, 값은 오른쪽
static func stat(name: String, value: String, color: Color = TEXT) -> HBoxContainer:
	var a: Label = label(name, "Dim")
	a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var b: Label = label(value, "Strong")
	b.modulate = color
	return row([a, b])


static func clear(node: Node) -> void:
	for c: Node in node.get_children():
		node.remove_child(c)
		c.queue_free()
