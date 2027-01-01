class_name StoryBox
extends Control

# 대화 창. 아래쪽에 초상과 말이 나오고, 누르면 다음 말로 넘어간다.
# 안전 영역(노치·홈 인디케이터)과 흔들림 줄이기(still) 설정을 따른다(UX-13, UX-15, UX-20).
signal finished

var _lines: Array = []
var _at: int = 0
var _panel: PanelContainer
var _text: Label
var _shown: float = 0.0
var _held: bool = false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	gui_input.connect(func(e: InputEvent) -> void:
		if not (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT):
			return
		# 닿을 때 닫으면 같은 손가락이 이어서 뒤의 지도를 누른다. 떼면 넘어간다
		var ours: bool = _held
		_held = e.pressed
		if ours and not e.pressed:
			advance())


func play(lines: Array) -> void:
	if lines.is_empty():
		finished.emit()
		return
	_lines = lines
	_at = 0
	visible = true
	_show()


func advance() -> void:
	if not visible:
		return
	if _text != null and _shown < 1.0:
		_shown = 1.0
		_text.visible_ratio = 1.0
		return
	_at += 1
	if _at >= _lines.size():
		visible = false
		finished.emit()
		return
	_show()


# 여러 줄 대화를 한 번에 건너뛴다
func _skip_all() -> void:
	if not visible:
		return
	_held = false
	_at = _lines.size()
	visible = false
	finished.emit()


# 안전 영역 여백(왼쪽, 위, 오른쪽, 아래). 4의 배수 최소 여백을 보장한다(UX-13)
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


func _show() -> void:
	UiKit.clear(self)
	var line: Array = _lines[_at]
	var who: Dictionary = Cast.PEOPLE[line[0]]
	var s: Vector2 = get_viewport_rect().size
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.34)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	_panel = PanelContainer.new()
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_theme_stylebox_override("panel", UiKit.box(UiKit.SURFACE_STORY, UiKit.RAD_XL, UiKit.SP_3, Color(String(who["color"]), 0.55)))
	var name_l: Label = UiKit.label(Cast.t(who["name"]), "Title")
	name_l.add_theme_color_override("font_color", Color(String(who["color"])))
	var role_l: Label = UiKit.label(Cast.t(who["role"]), "Dim")
	role_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	role_l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var head_items: Array = [name_l, role_l]
	var skip_btn: Button = null
	if _lines.size() > 1:
		skip_btn = UiKit.button(tr("UI_STORY_SKIP"), _skip_all, "Ghost")
		head_items.append(skip_btn)
	_text = UiKit.label(Cast.t(line[1]), "", true)
	_text.custom_minimum_size.y = 56
	var still: bool = bool(Options.read("still"))
	_shown = 1.0 if still else 0.0
	_text.visible_ratio = _shown
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var foot: HBoxContainer = UiKit.row([UiKit.label("%d / %d" % [_at + 1, _lines.size()], "Dim"), spacer, UiKit.label(tr("UI_TAP_NEXT"), "Dim")], UiKit.SP_2)
	var side: float = 104.0 if s.x > 560.0 else 72.0
	var face: Portrait = Portrait.make(line[0], side)
	face.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	face.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_panel.add_child(UiKit.row([face, UiKit.col([UiKit.row(head_items, UiKit.SP_2), _text, foot], UiKit.SP_1)], UiKit.SP_3))
	add_child(_panel)
	# 창 안 어디를 눌러도 다음 말로 넘어가야 한다(건너뛰기 단추만 예외)
	for c: Node in _panel.find_children("*", "Control", true, false):
		if c != skip_btn:
			(c as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	_seat_panel()
	_seat_panel.call_deferred()


func _seat_panel() -> void:
	if not is_instance_valid(_panel):
		return
	var s: Vector2 = get_viewport_rect().size
	var m: Vector4 = _margins()
	var w: float = minf(720.0, maxf(240.0, s.x - m.x - m.z))
	_panel.size = Vector2(w, 0.0)
	var h: float = maxf(_panel.size.y, _panel.get_combined_minimum_size().y)
	var y: float = maxf(m.y, s.y - m.w - h)
	_panel.position = Vector2(m.x + (s.x - m.x - m.z - w) * 0.5, y)


func _process(delta: float) -> void:
	if not visible or _text == null or _shown >= 1.0:
		return
	if bool(Options.read("still")):
		_shown = 1.0
		_text.visible_ratio = 1.0
		return
	_shown = minf(1.0, _shown + delta * 34.0 / maxf(8.0, float(_text.text.replace(char(0x2060), "").length())))
	_text.visible_ratio = _shown


# 배치가 끝난 뒤 아래 여백에 맞춘다
func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and visible and not _lines.is_empty():
		_show.call_deferred()
