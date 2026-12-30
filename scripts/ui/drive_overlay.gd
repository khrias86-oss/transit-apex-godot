class_name DriveOverlay
extends Control

# 운전 화면: 왼손 가속, 오른손 제동. 가운데 위에 속도와 권장 속도를 보여 준다.

signal control_changed(throttle: float, brake: float)
signal horn
signal leave

var _speed: Label
var _advice: Label
var _info: Label
var _top: PanelContainer
var _go: Button
var _stop: Button
var _horn: Button
var _exit: Button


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
	_horn = UiKit.button("", func() -> void: horn.emit(), "", "horn")
	add_child(_horn)
	_exit = UiKit.button(tr("UI_LEAVE"), func() -> void: leave.emit())
	add_child(_exit)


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


func layout(s: Vector2, m: Vector4) -> void:
	# 좁은 세로 화면에서는 내리기 단추 오른쪽에 둔다
	_top.position = Vector2(maxf(s.x * 0.5 - 130, m.x + 92), m.y)
	_top.size = Vector2(minf(260, s.x - m.z - _top.position.x), 0)
	_go.position = Vector2(m.x + 8, s.y - m.w - 108)
	_go.size = Vector2(112, 100)
	_stop.position = Vector2(s.x - m.z - 120, s.y - m.w - 108)
	_stop.size = Vector2(112, 100)
	_horn.position = Vector2(s.x - m.z - 60, s.y - m.w - 166)
	_horn.size = Vector2(52, 50)
	_exit.position = Vector2(m.x, m.y)
	_exit.size = Vector2(84, 44)


func update(i: Dictionary) -> void:
	_speed.text = "%d km/h" % int(i["kmh"])
	_speed.modulate = UiKit.BAD if i["over"] else UiKit.TEXT
	_advice.text = i["advice"]
	_advice.modulate = i["advice_color"]
	_info.text = i["info"]
