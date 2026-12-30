class_name StoryBox
extends Control

# 대화 창. 아래쪽에 초상과 말이 나오고, 누르면 다음 말로 넘어간다. 한 글자씩 나타난다.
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
	_panel.add_theme_stylebox_override("panel", UiKit.box(Color(0.045, 0.078, 0.122, 0.97), 16, 14, Color(String(who["color"]), 0.55)))
	var name_l: Label = UiKit.label(Cast.t(who["name"]), "Title")
	name_l.modulate = Color(String(who["color"]))
	_text = UiKit.label(Cast.t(line[1]), "", true)
	_text.add_theme_font_size_override("font_size", 16)
	_text.custom_minimum_size.y = 66
	_text.visible_ratio = 0.0
	_shown = 0.0
	var foot: HBoxContainer = UiKit.row([UiKit.label("%d / %d" % [_at + 1, _lines.size()], "Dim"), Control.new(), UiKit.label(tr("UI_TAP_NEXT"), "Dim")])
	foot.get_child(1).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var side: float = 118.0 if s.x > 560.0 else 76.0
	_panel.add_child(UiKit.row([Portrait.make(line[0], side), UiKit.col([UiKit.row([name_l, UiKit.label(Cast.t(who["role"]), "Dim")]), _text, foot], 4)], 14))
	add_child(_panel)
	# 창 안 어디를 눌러도 다음 말로 넘어가야 한다(빈칸이 누름을 가로채던 문제)
	for c: Node in _panel.find_children("*", "Control", true, false):
		(c as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	var w: float = minf(720.0, s.x - 24.0)
	_panel.size = Vector2(w, 0)
	_panel.position = Vector2((s.x - w) * 0.5, s.y - 176.0)


func _process(delta: float) -> void:
	if visible and _text != null and _shown < 1.0:
		_shown = minf(1.0, _shown + delta * 34.0 / maxf(8.0, float(_text.text.replace(char(0x2060), "").length())))
		_text.visible_ratio = _shown


# 배치가 끝난 뒤 아래 여백에 맞춘다
func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and visible and not _lines.is_empty():
		_show.call_deferred()
