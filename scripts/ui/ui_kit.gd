class_name UiKit
extends RefCounted

# 화면의 색·글자·간격·모서리·6가지 상태와 공통 부품은 모두 여기 한 곳에서 정한다.
# 1 UI 단위 = 1pt. 규격 기준은 docs/ux/BLUEPRINT.md 4장을 따른다.

# ===== 색상 토큰 (WCAG 2.1 AA/AAA 검증) =====
const INK := Color("#0d1826")
const PANEL := Color(0.055, 0.098, 0.152, 0.95)          # #0e1927 95%
const SURFACE_BG := PANEL
const RAISED := Color("#1b2c42")
const SURFACE_CARD := RAISED
const SURFACE_LOCKED := Color("#142131")                 # 잠금 카드 바탕(modulate.a 대체)
const SURFACE_TRAY := Color(0.02, 0.05, 0.09, 0.55)      # 탭 묶음 오목한 바탕
const SURFACE_SHADE := Color(0.0, 0.0, 0.0, 0.55)        # 모달·신문 가림막
const SURFACE_STORY := Color(0.045, 0.078, 0.122, 0.97)  # 대화창 바탕

const LINE := Color(1.0, 1.0, 1.0, 0.12)                 # 뜻 있는 구획 경계 1pt
const BORDER_SUBTLE := LINE
const BORDER_STRONG := Color(1.0, 1.0, 1.0, 0.24)

const TEXT := Color("#f2f5f9")                           # 기본 본문·제목·수치 (16.3:1)
const DIM := Color("#a9b8ca")                            # 보조 설명·단위·라벨 (8.75:1)
const DIM_LOCKED := Color("#8e9fb4")                     # 비활성·잠금 글자 (5.2:1+)

const GOLD := Color("#ffc53d")                           # 으뜸 단추·핵심 강조·초점 링
const GOLD_HOVER := Color("#ffd161")
const GOLD_PRESSED := Color("#e0a622")
const GOLD_DISABLED_BG := Color("#5c4d26")
const GOLD_DISABLED_FG := Color("#b8c4d4")               # 대비 5.1:1

const BTN := Color("#29425f")                            # 보조 단추 바탕 (9.5:1)
const BTN_HOVER := Color("#345275")
const BTN_PRESSED := Color("#1d3047")
const BTN_DISABLED_BG := Color("#162333")                # DIM_LOCKED와 대비 5.2:1

const ON := Color("#2b6cb0")                             # 선택됨/켜짐 단추 바탕 (5.35:1)
const ON_HOVER := Color("#357bc2")
const ON_PRESSED := Color("#21558c")
const ON_DISABLED_BG := Color("#1c3654")

const DANGER := Color("#9b2c2c")                         # 파괴적 확인 단추 (6.8:1)
const DANGER_HOVER := Color("#b33636")
const DANGER_PRESSED := Color("#7a2020")
const DANGER_DISABLED_BG := Color("#3d1f24")
const DANGER_DISABLED_FG := Color("#c6b3b7")             # 대비 5.3:1

const TAB_ON := Color("#33506f")                         # 고른 탭·레일 바탕 (7.4:1)
const TAB_ON_HOVER := Color("#3d5f84")
const TAB_ON_PRESSED := Color("#28415b")

const TILE_BG := Color("#20344c")                        # 네모 타일 바탕 (11.2:1)
const TILE_HOVER := Color("#2a4361")
const TILE_PRESSED := Color("#172638")

const GHOST_HOVER := Color(1.0, 1.0, 1.0, 0.08)          # 투명 단추 올림 피드백
const GHOST_PRESSED := Color(1.0, 1.0, 1.0, 0.16)        # 투명 단추 누름 피드백

const SKY := Color("#6cc0ff")                            # 정보 강조·진행·대기량
const PAPER_BG := Color("#ece4d0")                       # 지역 신문 바탕
const PAPER_INK := Color("#24201a")                      # 지역 신문 본문 (12.5:1)
const PAPER_FADE := Color("#5c5342")                     # 지역 신문 보조 (6.1:1)

static var GOOD := Color("#4cd7a0")                      # 흑자·정상·달성 (기호 병기 필수)
static var BAD := Color("#ff8076")                       # 적자·경고·끊김 (기호 병기 필수)
static var safe: bool = false

# ===== 간격·모서리·터치 토큰 (엄격한 4의 배수) =====
const SP_1: int = 4
const SP_2: int = 8
const SP_3: int = 12
const SP_4: int = 16
const SP_6: int = 24

const RAD_SM: int = 4
const RAD_MD: int = 8
const RAD_LG: int = 12
const RAD_XL: int = 16

const TOUCH: int = 44
const TOUCH_LG: int = 48
const DRAG_SLOP: float = 8.0                             # 이보다 멀리 움직이면 누름이 아니라 끌기로 보고 취소한다

# ===== 글자 크기 토큰 (5단계, 전 항목 14pt 이상) =====
# 1. Display/Number 22B  2. Title 18B  3. Subhead/Head 16B  4. BodyStrong/Strong 14B  5. Body/Dim 14M
const SIZE_DISPLAY: int = 22
const SIZE_NUMBER: int = 22
const SIZE_TITLE: int = 18
const SIZE_SUBHEAD: int = 16
const SIZE_BODY: int = 14
const SIZE_SMALL: int = 14                               # 하위 호환용 상수, 14pt 하한 유지

static var _icons: Dictionary = {}


# 초록과 빨강을 가리기 어려운 사람을 위해 파랑과 주황으로 바꾼다(WCAG AA 이상 유지)
static func set_safe(on: bool) -> void:
	safe = on
	GOOD = Color("#59a9ff") if on else Color("#4cd7a0")
	BAD = Color("#ff9447") if on else Color("#ff8076")


# 숫자 부호에 맞는 색과 기호를 짝지어 색만으로 뜻을 전하지 않게 한다
static func signed_tone(value: float) -> Color:
	if value > 0.0:
		return GOOD
	if value < 0.0:
		return BAD
	return DIM


static func signed_mark(value: float) -> String:
	if value > 0.0:
		return "+"
	if value < 0.0:
		return "-"
	return ""


# ===== 모양(Theme) 정의 =====
static func theme() -> Theme:
	var th := Theme.new()
	var medium: Font = load("res://assets/fonts/TransitSans-Medium.otf")
	var bold: Font = load("res://assets/fonts/TransitSans-Bold.otf")
	th.default_font = medium
	th.default_font_size = SIZE_BODY

	# 글자 5단계 변형(모두 14pt 이상)
	th.set_color("font_color", "Label", TEXT)
	for v: Array in [
		["Body", medium, SIZE_BODY, TEXT],
		["Dim", medium, SIZE_BODY, DIM],
		["DimLocked", medium, SIZE_BODY, DIM_LOCKED],
		["Strong", bold, SIZE_BODY, TEXT],
		["BodyStrong", bold, SIZE_BODY, TEXT],
		["Subhead", bold, SIZE_SUBHEAD, TEXT],
		["Head", bold, SIZE_SUBHEAD, GOLD],
		["Title", bold, SIZE_TITLE, TEXT],
		["Number", bold, SIZE_NUMBER, TEXT],
		["Display", bold, SIZE_DISPLAY, TEXT],
	]:
		th.set_type_variation(v[0], "Label")
		th.set_font("font", v[0], v[1])
		th.set_font_size("font_size", v[0], v[2])
		th.set_color("font_color", v[0], v[3])

	# 패널·카드·잠금 카드·트레이 변형
	th.set_stylebox("panel", "PanelContainer", box(PANEL, RAD_XL, SP_3, LINE))
	th.set_type_variation("Card", "PanelContainer")
	th.set_stylebox("panel", "Card", box(RAISED, RAD_LG, SP_3, LINE))
	th.set_type_variation("LockedCard", "PanelContainer")
	th.set_stylebox("panel", "LockedCard", box(SURFACE_LOCKED, RAD_LG, SP_3, LINE))
	th.set_type_variation("Tray", "PanelContainer")
	th.set_stylebox("panel", "Tray", box(SURFACE_TRAY, RAD_LG, SP_1, LINE))

	# 단추 6상태(보통·올림·누름·고름·못 누름·초점)
	# 카드 바탕(RAISED) 위에서도 보조 단추 경계가 읽히도록 대비를 맞춘다
	_apply_button_states(th, "Button", BTN, BTN_HOVER, BTN_PRESSED, BTN_DISABLED_BG, TEXT, DIM_LOCKED, medium, GOLD)
	for v: String in ["Primary", "Danger", "On", "Ghost", "Tab", "TabOn", "Tile", "Row", "Rail", "RailOn"]:
		th.set_type_variation(v, "Button")

	_apply_button_states(th, "Primary", GOLD, GOLD_HOVER, GOLD_PRESSED, GOLD_DISABLED_BG, INK, GOLD_DISABLED_FG, bold, TEXT)
	_apply_button_states(th, "Danger", DANGER, DANGER_HOVER, DANGER_PRESSED, DANGER_DISABLED_BG, TEXT, DANGER_DISABLED_FG, bold, GOLD)
	_apply_button_states(th, "On", ON, ON_HOVER, ON_PRESSED, ON_DISABLED_BG, TEXT, DIM_LOCKED, bold, GOLD, SKY)
	_apply_button_states(th, "Ghost", Color(1.0, 1.0, 1.0, 0.0), GHOST_HOVER, GHOST_PRESSED, Color(1.0, 1.0, 1.0, 0.0), TEXT, DIM_LOCKED, medium, GOLD)
	_apply_button_states(th, "Tab", Color(1.0, 1.0, 1.0, 0.0), GHOST_HOVER, GHOST_PRESSED, Color(1.0, 1.0, 1.0, 0.0), DIM, DIM_LOCKED, medium, GOLD)
	_apply_button_states(th, "TabOn", TAB_ON, TAB_ON_HOVER, TAB_ON_PRESSED, BTN_DISABLED_BG, TEXT, DIM_LOCKED, bold, GOLD)
	_apply_button_states(th, "Tile", TILE_BG, TILE_HOVER, TILE_PRESSED, SURFACE_LOCKED, TEXT, DIM_LOCKED, medium, GOLD, LINE)
	_apply_button_states(th, "Row", Color(1.0, 1.0, 1.0, 0.0), GHOST_HOVER, GHOST_PRESSED, Color(1.0, 1.0, 1.0, 0.0), TEXT, DIM_LOCKED, medium, GOLD)
	_apply_button_states(th, "Rail", Color(1.0, 1.0, 1.0, 0.0), GHOST_HOVER, GHOST_PRESSED, Color(1.0, 1.0, 1.0, 0.0), DIM, DIM_LOCKED, medium, GOLD)
	_apply_button_states(th, "RailOn", TAB_ON, TAB_ON_HOVER, TAB_ON_PRESSED, BTN_DISABLED_BG, TEXT, DIM_LOCKED, bold, GOLD, Color(SKY, 0.72))

	# Tab/TabOn은 좁은 화면에서 4개가 나란히 들어가도록 좌우 여백을 4의 배수(4pt)로 맞춘다
	# TabOn은 아래 2pt 금색 줄로 고른 상태를 색약 환경에서도 바로 알아보게 한다
	for v: String in ["Tab", "TabOn", "Tile", "Row"]:
		th.set_font_size("font_size", v, SIZE_BODY)
		th.set_constant("v_separation", v, SP_1)
		var pad_x: int = SP_1 if v in ["Tab", "TabOn"] else SP_2
		var pad_y: int = SP_1 if v in ["Tab", "TabOn"] else SP_2
		for st: String in ["normal", "hover", "pressed", "disabled"]:
			var sb: StyleBoxFlat = th.get_stylebox(st, v)
			sb.set_corner_radius_all(RAD_MD)
			sb.content_margin_left = pad_x
			sb.content_margin_right = pad_x
			sb.content_margin_top = pad_y
			sb.content_margin_bottom = pad_y
			if v == "TabOn" and st != "disabled":
				sb.border_color = GOLD
				sb.border_width_left = 0
				sb.border_width_top = 0
				sb.border_width_right = 0
				sb.border_width_bottom = 2
			elif v == "Tile" and st == "hover":
				sb.border_color = BORDER_STRONG
	# Tab이 hover/pressed 상태일 때는 글자를 밝은 TEXT로 올려 반응을 또렷하게 한다
	th.set_color("font_hover_color", "Tab", TEXT)
	th.set_color("font_pressed_color", "Tab", TEXT)
	th.set_color("icon_hover_color", "Tab", TEXT)
	th.set_color("icon_pressed_color", "Tab", TEXT)

	# 오른쪽·아래 주 메뉴 레일: 낮은 가로 화면에서도 5개가 들어가게 여백을 4pt로 맞춘다
	for v: String in ["Rail", "RailOn"]:
		for st: String in ["normal", "hover", "pressed", "disabled"]:
			var sb: StyleBoxFlat = th.get_stylebox(st, v)
			sb.set_corner_radius_all(RAD_MD)
			sb.content_margin_left = SP_1
			sb.content_margin_right = SP_1
			sb.content_margin_top = SP_1
			sb.content_margin_bottom = SP_1
		th.set_constant("v_separation", v, 0)
		th.set_constant("h_separation", v, SP_1)
		th.set_constant("icon_max_width", v, 20)
	th.set_color("font_hover_color", "Rail", TEXT)
	th.set_color("font_pressed_color", "Rail", TEXT)
	th.set_color("icon_hover_color", "Rail", TEXT)
	th.set_color("icon_pressed_color", "Rail", TEXT)

	# 컨테이너 기본 간격은 모두 8pt(4의 배수)
	th.set_constant("separation", "HBoxContainer", SP_2)
	th.set_constant("separation", "VBoxContainer", SP_2)
	th.set_constant("h_separation", "GridContainer", SP_2)
	th.set_constant("v_separation", "GridContainer", SP_2)
	th.set_constant("h_separation", "HFlowContainer", SP_2)
	th.set_constant("v_separation", "HFlowContainer", SP_2)

	# 가는 스크롤 막대: 어디를 끌어도 움직이므로 자리만 알려 준다
	var lane: StyleBoxFlat = box(Color(1.0, 1.0, 1.0, 0.0), 0, 0)
	lane.content_margin_left = SP_1
	lane.content_margin_right = SP_1
	th.set_stylebox("scroll", "VScrollBar", lane)
	for pair: Array in [["grabber", 0.36], ["grabber_highlight", 0.56], ["grabber_pressed", 0.72]]:
		var g: StyleBoxFlat = box(Color(1.0, 1.0, 1.0, pair[1]), RAD_SM, 0)
		g.expand_margin_left = -4
		g.expand_margin_right = 0
		th.set_stylebox(pair[0], "VScrollBar", g)

	th.set_stylebox("grabber_area", "HSlider", box(GOLD, RAD_SM, 0))
	th.set_stylebox("slider", "HSlider", box(Color(1.0, 1.0, 1.0, 0.18), RAD_SM, SP_1))
	th.set_stylebox("background", "ProgressBar", box(Color(1.0, 1.0, 1.0, 0.14), RAD_SM, 0))
	th.set_stylebox("fill", "ProgressBar", box(GOLD, RAD_SM, 0))
	return th


static func _apply_button_states(
	th: Theme,
	type: String,
	bg_normal: Color,
	bg_hover: Color,
	bg_pressed: Color,
	bg_disabled: Color,
	fg: Color,
	fg_disabled: Color,
	font: Font,
	focus_color: Color,
	border: Color = Color.TRANSPARENT
) -> void:
	var dis_border: Color = LINE if border.a > 0.0 else Color.TRANSPARENT
	for pair: Array in [
		["normal", bg_normal, border],
		["hover", bg_hover, border],
		["pressed", bg_pressed, border],
		["disabled", bg_disabled, dis_border],
	]:
		var sb: StyleBoxFlat = box(pair[1], RAD_MD, SP_2, pair[2])
		th.set_stylebox(pair[0], type, sb)
	th.set_stylebox("focus", type, _focus_ring(focus_color, RAD_MD))
	for c: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_focus_color"]:
		th.set_color(c, type, fg)
	th.set_color("font_disabled_color", type, fg_disabled)
	th.set_color("icon_disabled_color", type, fg_disabled)
	th.set_font("font", type, font)
	th.set_font_size("font_size", type, SIZE_BODY)
	th.set_constant("icon_max_width", type, 20)
	th.set_constant("h_separation", type, SP_2)


static func _focus_ring(color: Color, radius: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.draw_center = false
	sb.border_color = color
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(radius + 2)
	sb.set_expand_margin_all(2)
	return sb


# ===== 스타일 상자 =====
static func box(bg: Color, radius: int, pad: int, border: Color = Color.TRANSPARENT) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(pad)
	if border.a > 0.0:
		sb.border_color = border
		sb.set_border_width_all(1)
	return sb


# 왼쪽 4pt 강조선이 붙은 카드·알림 상자. 상태 색을 테두리 면적으로도 보여 준다
static func accent_box(bg: Color, accent: Color, radius: int = RAD_LG, pad: int = SP_3) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(pad)
	sb.border_color = Color(accent, 0.72)
	sb.border_width_left = 4
	sb.border_width_top = 1
	sb.border_width_right = 1
	sb.border_width_bottom = 1
	return sb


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


# ===== 기본 부품 (기존 함수 이름과 인자 100% 유지) =====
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
	var min_h: int = TOUCH_LG if variation == "Primary" else TOUCH
	b.custom_minimum_size = Vector2(TOUCH, min_h)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	# 손가락·마우스가 8px 넘게 움직이면 끌기로 보고 누름을 취소한다(모든 창의 단추 공통)
	var drag_state: Dictionary = {"down": false, "from": Vector2.ZERO, "moved": false}
	# PC에서는 키보드 Tab 초점을 지원하되, 마우스·터치 클릭 뒤에는 잔류 초점 테두리를 남기지 않는다
	if OS.has_feature("mobile"):
		b.focus_mode = Control.FOCUS_NONE
	else:
		b.focus_mode = Control.FOCUS_ALL
	b.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed:
				drag_state["down"] = true
				drag_state["from"] = e.global_position
				drag_state["moved"] = false
			else:
				var from_let_go: bool = e.global_position.x < -500.0
				if bool(drag_state["moved"]) and not from_let_go:
					b.accept_event()
				drag_state["down"] = false
				if not from_let_go:
					drag_state["moved"] = false
				if not OS.has_feature("mobile") and b.has_focus():
					_drop_focus.call_deferred(b)
		elif e is InputEventMouseMotion and bool(drag_state["down"]) and not bool(drag_state["moved"]):
			if e.global_position.distance_to(drag_state["from"]) > DRAG_SLOP:
				drag_state["moved"] = true
				drag_state["down"] = false
				if b.is_inside_tree() and b.get_viewport() != null:
					let_go(b.get_viewport()))
	if expand and text != "":
		b.clip_text = true
		b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	if icon_name != "":
		b.icon = icon(icon_name)
		if text == "":
			b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if expand:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.pressed.connect(func() -> void:
		if bool(drag_state["moved"]):
			drag_state["moved"] = false
			return
		on_press.call())
	return b


# 눌리던 단추를 누르지 않은 것으로 되돌린다. 먼저 화면 밖으로 옮겨 hover를 푼 뒤 뗀 것으로 친다
static func _drop_focus(c: Control) -> void:
	if is_instance_valid(c) and c.is_inside_tree() and c.has_focus():
		c.release_focus()


static func let_go(view: Viewport) -> void:
	var far := Vector2(-900, -900)
	var mv := InputEventMouseMotion.new()
	mv.device = InputEvent.DEVICE_ID_EMULATION
	mv.position = far
	mv.global_position = far
	view.push_input(mv, true)
	var up := InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT
	up.device = InputEvent.DEVICE_ID_EMULATION
	up.position = far
	up.global_position = far
	view.push_input(up, true)


# 단추가 아닌 상자를 눌렀을 때. 누른 자리에서 8px 이내로 떼야 누른 것으로 친다(끌다가 뗀 것은 취소).
# 1프레임 안에 올림·누름 시각 반응을 주어 투명 상자도 눌렸는지 바로 알게 한다.
static func on_tap(c: Control, act: Callable) -> void:
	c.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var state: Dictionary = {"down": false, "hover": false, "moved": false, "from": Vector2.ZERO, "base_sb": null, "had_override": false}
	var paint: Callable = func() -> void:
		if not is_instance_valid(c):
			return
		var tint: Color = GHOST_PRESSED if state["down"] else (GHOST_HOVER if state["hover"] else Color(0, 0, 0, 0))
		if c is PanelContainer:
			if state["base_sb"] == null:
				state["had_override"] = c.has_theme_stylebox_override("panel")
				var cur: StyleBox = c.get_theme_stylebox("panel")
				if cur != null:
					state["base_sb"] = cur.duplicate()
			if tint.a <= 0.0:
				if state["had_override"] and state["base_sb"] != null:
					c.add_theme_stylebox_override("panel", state["base_sb"])
				else:
					c.remove_theme_stylebox_override("panel")
			elif state["base_sb"] is StyleBoxFlat:
				var sb: StyleBoxFlat = (state["base_sb"] as StyleBoxFlat).duplicate()
				sb.bg_color = _blend_overlay(sb.bg_color, tint)
				c.add_theme_stylebox_override("panel", sb)
		else:
			c.modulate = Color(0.84, 0.88, 0.94, 1.0) if state["down"] else (Color(1.08, 1.08, 1.08, 1.0) if state["hover"] else Color.WHITE)

	c.mouse_entered.connect(func() -> void:
		state["hover"] = true
		paint.call())
	c.mouse_exited.connect(func() -> void:
		state["hover"] = false
		state["down"] = false
		paint.call())
	c.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseMotion:
			if bool(state["down"]) and e.global_position.distance_to(state["from"]) > DRAG_SLOP:
				state["down"] = false
				state["moved"] = true
				paint.call()
			return
		if not (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT):
			return
		var inside: bool = Rect2(Vector2.ZERO, c.size).has_point(e.position)
		if e.pressed and inside:
			state["down"] = true
			state["moved"] = false
			state["from"] = e.global_position
			paint.call()
		elif not e.pressed:
			var within: bool = e.global_position.distance_to(state["from"]) <= DRAG_SLOP
			var fire: bool = bool(state["down"]) and not bool(state["moved"]) and inside and within
			state["down"] = false
			state["moved"] = false
			paint.call()
			if fire:
				act.call())


static func _blend_overlay(base: Color, over: Color) -> Color:
	if base.a <= 0.001:
		return over
	var a: float = clampf(base.a + over.a * (1.0 - base.a), 0.0, 1.0)
	var rgb: Color = base.lerp(Color(over.r, over.g, over.b, 1.0), over.a)
	return Color(rgb.r, rgb.g, rgb.b, a)


# 나란히 놓은 갈래 단추. picks = [[열쇠, 이름, (그림)]…]
# 모든 탭은 44pt 이상, 간격 8pt(4의 배수)를 지킨다.
static func tabs(picks: Array, now: String, on_pick: Callable) -> PanelContainer:
	var line: HBoxContainer = row([], SP_2)
	for p: Array in picks:
		var icon_name: String = String(p[2]) if p.size() > 2 else ""
		var b: Button = button(p[1], on_pick.bind(p[0]), "TabOn" if p[0] == now else "Tab", icon_name, true)
		b.custom_minimum_size.y = TOUCH
		b.name = "Tab_" + String(p[0])
		line.add_child(b)
	var wrap := PanelContainer.new()
	wrap.theme_type_variation = "Tray"
	wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wrap.add_child(line)
	return wrap


# 그림이 위, 이름과 덧붙이는 말이 아래에 놓인 네모 단추
static func tile(text: String, note: String, icon_name: String, on_press: Callable, look: String = "Tile") -> Button:
	var b: Button = button(text if note == "" else "%s\n%s" % [text, note], on_press, look, icon_name, true)
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	b.clip_text = true
	b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	b.custom_minimum_size = Vector2(0, 64.0 if note == "" else 80.0)
	return b


static func grid(columns: int, items: Array, gap: int = SP_2) -> GridContainer:
	var g := GridContainer.new()
	g.columns = columns
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.add_theme_constant_override("h_separation", gap)
	g.add_theme_constant_override("v_separation", gap)
	for c: Control in items:
		g.add_child(c)
	return g


static func pic(name: String, side: float, tone: Color = TEXT) -> TextureRect:
	var p := TextureRect.new()
	p.texture = icon(name)
	p.custom_minimum_size = Vector2(side, side)
	p.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	p.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	p.modulate = tone
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


# 이름과 켬·끔
static func switch(name: String, on: bool, act: Callable) -> HBoxContainer:
	var l: Label = label(name, "", true)
	var b: Button = button(TranslationServer.translate("UI_S_ON" if on else "UI_S_OFF"), act, "On" if on else "")
	b.custom_minimum_size = Vector2(64, TOUCH)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return row([l, b])


# 가는 가로줄
static func rule() -> ColorRect:
	var r := ColorRect.new()
	r.color = LINE
	r.custom_minimum_size.y = 1
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


# 견주어 보는 막대 한 줄: 이름, 길이, 값
static func meter(name: String, value: float, top: float, text: String, color: Color) -> VBoxContainer:
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size.y = SP_1
	bar.max_value = maxf(1.0, top)
	bar.value = absf(value)
	bar.add_theme_stylebox_override("fill", box(color, RAD_SM, 0))
	return col([stat(name, text, color), bar], SP_1)


static func row(items: Array, gap: int = SP_2) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", gap)
	for c: Control in items:
		h.add_child(c)
	return h


static func col(items: Array, gap: int = SP_2) -> VBoxContainer:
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
	p.add_child(col(items, SP_2))
	return p


# 잠금·비활성 카드: modulate.a로 흐리지 않고 전용 바탕·글자색으로 AA 대비를 지킨다
static func locked_card(items: Array) -> PanelContainer:
	var p := PanelContainer.new()
	p.theme_type_variation = "LockedCard"
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.add_child(col(items, SP_2))
	return p


# 이름은 왼쪽, 값은 오른쪽 자리 맞춤. font_color로 지정해 원색 대비를 잃지 않는다
static func stat(name: String, value: String, color: Color = TEXT) -> HBoxContainer:
	var a: Label = label(name, "Dim", true)
	a.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var b: Label = label(value, "Strong")
	b.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.add_theme_color_override("font_color", color)
	return row([a, b], SP_2)


# ===== 확장 공통 부품 (BLUEPRINT 4.5 — U3~U5 공용) =====
# 구획 제목. 밑줄·번호 장식 없이 굵은 제목과 선택적 우측 보조 요소만 둔다
static func section_head(text: String, trailing: Control = null) -> HBoxContainer:
	var head: Label = label(text, "Head")
	head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var items: Array = [head]
	if trailing != null:
		trailing.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		items.append(trailing)
	return row(items, SP_2)


# 색만으로 뜻을 전하지 않는 상태 배지(아이콘/기호 + 굵은 글자)
static func badge(text: String, tone: Color = SKY, icon_name: String = "") -> PanelContainer:
	var items: Array = []
	if icon_name != "":
		items.append(pic(icon_name, 16.0, tone))
	var lbl: Label = label(text, "Strong")
	lbl.add_theme_color_override("font_color", tone)
	items.append(lbl)
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb: StyleBoxFlat = box(PANEL.lerp(tone, 0.20), RAD_SM, SP_1, Color(tone, 0.45))
	sb.content_margin_left = SP_2
	sb.content_margin_right = SP_2
	p.add_theme_stylebox_override("panel", sb)
	p.add_child(row(items, SP_1))
	return p


# 정보 창·장소 카드 1단 "한 줄 답" 카드: 지금 상태와 까닭을 맨 위에서 한눈에 보여 준다
static func summary_card(verdict: String, detail: String = "", tone: Color = SKY, icon_name: String = "") -> PanelContainer:
	var head_lbl: Label = label(verdict, "Subhead", true)
	head_lbl.add_theme_color_override("font_color", tone if tone in [GOOD, BAD, GOLD] else TEXT)
	var title_row: Array = []
	if icon_name != "":
		var ic: TextureRect = pic(icon_name, 20.0, tone)
		ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		title_row.append(ic)
	title_row.append(head_lbl)
	var rows: Array = [row(title_row, SP_2)]
	if detail != "":
		rows.append(label(detail, "Dim", true))
	var p := PanelContainer.new()
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.add_theme_stylebox_override("panel", accent_box(RAISED, tone, RAD_LG, SP_3))
	p.add_child(col(rows, SP_1))
	return p


# 빈 화면 부품: 무엇이 비었는지와 다음에 할 일을 말하고, 바로 실행할 단추를 함께 둔다
static func empty(title: String, hint: String = "", cta_text: String = "", on_cta: Callable = Callable(), cta_variation: String = "Primary") -> PanelContainer:
	var rows: Array = []
	var t: Label = label(title, "Subhead", true)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rows.append(t)
	if hint != "":
		var h: Label = label(hint, "Dim", true)
		h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		rows.append(h)
	if cta_text != "" and on_cta.is_valid():
		var act: Button = button(cta_text, on_cta, cta_variation)
		act.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		rows.append(act)
	var p := PanelContainer.new()
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sb: StyleBoxFlat = box(SURFACE_LOCKED, RAD_LG, SP_4, LINE)
	sb.content_margin_top = SP_6
	sb.content_margin_bottom = SP_6
	p.add_theme_stylebox_override("panel", sb)
	p.add_child(col(rows, SP_3))
	return p


# 오류·경고·부족 알림 띠: 까닭과 그 자리에서 고치는 단추를 한 줄에 묶는다
static func alert_strip(text: String, tone: Color = BAD, action_text: String = "", on_action: Callable = Callable(), action_variation: String = "") -> PanelContainer:
	var ic_name: String = "check" if tone == GOOD else ("alert" if tone in [BAD, GOLD] else "goal")
	var ic: TextureRect = pic(ic_name, 20.0, tone)
	ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var body: Label = label(text, "Strong", true)
	body.add_theme_color_override("font_color", TEXT)
	body.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var items: Array = [ic, body]
	if action_text != "" and on_action.is_valid():
		var fix: Button = button(action_text, on_action, action_variation)
		fix.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		items.append(fix)
	var p := PanelContainer.new()
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sb: StyleBoxFlat = accent_box(PANEL.lerp(tone, 0.14), tone, RAD_MD, SP_2)
	sb.content_margin_left = SP_3
	sb.content_margin_right = SP_3
	p.add_theme_stylebox_override("panel", sb)
	p.add_child(row(items, SP_2))
	return p


# on_tap() 대체용 목록 줄 단추: 내부 Row/TabOn 단추로 6상태·터치·키보드 초점을 그대로 받는다
static func row_button(
	title: String,
	subtitle: String = "",
	on_press: Callable = Callable(),
	leading: Control = null,
	trailing: Control = null,
	selected: bool = false
) -> PanelContainer:
	var hit: Button = button("", on_press if on_press.is_valid() else func() -> void: pass, "TabOn" if selected else "Row", "", true)
	hit.name = "Hit"
	hit.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var words_arr: Array = [label(title, "Strong", true)]
	if subtitle != "":
		words_arr.append(label(subtitle, "Dim", true))
	var words: VBoxContainer = col(words_arr, SP_1)
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var parts: Array = []
	if leading != null:
		leading.mouse_filter = Control.MOUSE_FILTER_IGNORE
		leading.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		parts.append(leading)
	parts.append(words)
	if trailing != null:
		trailing.mouse_filter = Control.MOUSE_FILTER_IGNORE
		trailing.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		parts.append(trailing)
	var content: HBoxContainer = row(parts, SP_2)
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pad := MarginContainer.new()
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.add_theme_constant_override("margin_left", SP_3)
	pad.add_theme_constant_override("margin_right", SP_3)
	pad.add_theme_constant_override("margin_top", SP_2)
	pad.add_theme_constant_override("margin_bottom", SP_2)
	pad.add_child(content)
	var wrap := PanelContainer.new()
	wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wrap.custom_minimum_size.y = TOUCH
	wrap.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	wrap.add_child(hit)
	wrap.add_child(pad)
	return wrap


# 표 열 제목 줄: columns = [[제목, (정렬: HORIZONTAL_ALIGNMENT_*), (최소폭)], ...]
static func table_header(columns: Array) -> HBoxContainer:
	var cells: Array = []
	for col_def: Variant in columns:
		var text: String = String(col_def[0]) if col_def is Array else String(col_def)
		var align: HorizontalAlignment = col_def[1] if col_def is Array and col_def.size() > 1 else HORIZONTAL_ALIGNMENT_LEFT
		var min_w: float = float(col_def[2]) if col_def is Array and col_def.size() > 2 else 0.0
		var lbl: Label = label(text, "Dim")
		lbl.horizontal_alignment = align
		if min_w > 0.0:
			lbl.custom_minimum_size.x = min_w
		else:
			lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cells.append(lbl)
	return row(cells, SP_2)


static func clear(node: Node) -> void:
	for c: Node in node.get_children():
		node.remove_child(c)
		c.queue_free()
