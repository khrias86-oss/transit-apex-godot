class_name DriveOverlay
extends Control

# 운전 화면: 왼손 가속, 오른손 제동. 가운데 위에 속도와 권장 속도를 보여 준다.

signal control_changed(throttle: float, brake: float)
signal horn
signal leave
signal view_changed
signal next_ride

var _speed: Label
var _advice: Label
var _info: Label
var _top: PanelContainer
var _go: Button
var _stop: Button
var _horn: Button
var _exit: Button
var _view: Button
var _next: Button
var riding: bool = false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_speed = UiKit.label("0 km/h", "Number")
	_speed.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_advice = UiKit.label("", "Strong")
	_advice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_info = UiKit.label("", "Dim")
	_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_top = PanelContainer.new()
	_top.add_child(UiKit.col([_speed, _advice, _info], 0))
	add_child(_top)
	_go = _hold(tr("UI_GO"), "Primary")
	_stop = _hold(tr("UI_BRAKE"), "Danger")
	# 스피커 아이콘 단독 오해를 막기 위해 '경적 / Horn' 라벨을 함께 표시한다(UX-24)
	_horn = UiKit.button(tr("UI_HORN"), func() -> void: horn.emit(), "", "horn")
	add_child(_horn)
	_exit = UiKit.button(tr("UI_LEAVE"), func() -> void: leave.emit())
	add_child(_exit)
	_view = UiKit.button(tr("UI_VIEW_CHASE"), func() -> void: view_changed.emit(), "Primary", "map")
	add_child(_view)
	_next = UiKit.button(tr("UI_RIDE_NEXT"), func() -> void: next_ride.emit(), "", "next")
	add_child(_next)
	set_riding(false)


# 함께 타기에서는 몰지 않으므로 가속과 제동을 치우고 화면 바꾸기를 놓는다
func set_riding(on: bool) -> void:
	riding = on
	for b: Button in [_go, _stop, _horn]:
		b.visible = not on
	for b: Button in [_view, _next]:
		b.visible = on


func set_view_name(text: String) -> void:
	_view.text = text


func _hold(text: String, variation: String) -> Button:
	var b: Button = UiKit.button(text, func() -> void: pass, variation)
	b.button_down.connect(_changed)
	b.button_up.connect(_changed)
	add_child(b)
	return b


func _changed() -> void:
	control_changed.emit.call_deferred(1.0 if _go.is_pressed() else 0.0, 1.0 if _stop.is_pressed() else 0.0)


func reset() -> void:
	control_changed.emit(0.0, 0.0)


func restyle() -> void:
	_go.text = tr("UI_GO")
	_stop.text = tr("UI_BRAKE")
	_horn.text = tr("UI_HORN")
	_exit.text = tr("UI_LEAVE")
	_next.text = tr("UI_RIDE_NEXT")


func layout(s: Vector2, m: Vector4) -> void:
	# 좁은 세로 화면에서는 내리기 단추 오른쪽에 둔다(4의 배수 정렬, UX-24, UX-32)
	_top.position = Vector2(maxf(s.x * 0.5 - 132.0, m.x + 92.0), m.y)
	_top.size = Vector2(minf(264.0, s.x - m.z - _top.position.x), 0.0)
	_go.position = Vector2(m.x + 8.0, s.y - m.w - 108.0)
	_go.size = Vector2(112.0, 100.0)
	_stop.position = Vector2(s.x - m.z - 120.0, s.y - m.w - 108.0)
	_stop.size = Vector2(112.0, 100.0)
	var horn_w: float = maxf(112.0, _horn.get_combined_minimum_size().x)
	_horn.size = Vector2(horn_w, float(UiKit.TOUCH_LG))
	_horn.position = Vector2(s.x - m.z - 8.0 - horn_w, s.y - m.w - 164.0)
	_exit.position = Vector2(m.x, m.y)
	_exit.size = Vector2(84.0, float(UiKit.TOUCH))
	_view.position = Vector2(m.x + 8.0, s.y - m.w - 56.0)
	_view.size = Vector2(maxf(152.0, _view.get_combined_minimum_size().x), float(UiKit.TOUCH_LG))
	_next.size = Vector2(maxf(152.0, _next.get_combined_minimum_size().x), float(UiKit.TOUCH_LG))
	_next.position = Vector2(s.x - m.z - 8.0 - _next.size.x, s.y - m.w - 56.0)


func update(i: Dictionary) -> void:
	_speed.text = "%d km/h" % int(i["kmh"])
	_speed.modulate = UiKit.BAD if i["over"] else UiKit.TEXT
	_advice.text = i["advice"]
	_advice.modulate = i["advice_color"]
	_info.text = i["info"]
