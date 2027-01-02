class_name TouchScroll
extends ScrollContainer

# 손가락으로 어디를 잡아끌어도 움직이는 목록. 엔진의 스크롤은 카드나 단추 위에서 시작한 끌기를 받지 못한다.
# 화면 요소보다 먼저 보고, 끌기로 판단되면 눌리던 단추를 놓아 준다. 놓으면 미끄러지다 선다. 마우스로 끌어도 같다.

const SLOP: float = UiKit.DRAG_SLOP

var live: Callable                  # 위에 다른 창이 떠 있으면 false를 돌려준다
var _id: int = -1                   # 잡고 있는 손가락(마우스는 99)
var _from := Vector2.ZERO
var _base: float = 0.0
var _dragging: bool = false
var _cancelled: bool = false        # 8px 넘게 움직여 아래 단추·카드 누름을 취소했다
var _swallow_emul_up: bool = false  # 끌기 끝의 에뮬레이션 마우스 떼기까지 삼킨다
var _speed: float = 0.0
var _at: float = 0.0
var _last_y: float = 0.0
var _last_ms: int = 0


func _init() -> void:
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	get_v_scroll_bar().modulate.a = 0.45


func room() -> float:
	return maxf(0.0, get_v_scroll_bar().max_value - get_v_scroll_bar().page)


# 손가락이 닿아 있거나 미끄러지는 중. 이때 내용을 다시 그리면 누르던 단추가 사라진다
func held() -> bool:
	return _id != -1 or absf(_speed) > 40.0


func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if e.pressed:
			_grab(e.index, e.position)
		else:
			_drop(e.index)
	elif e is InputEventScreenDrag:
		_pull(e.index, e.position)
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.device == InputEvent.DEVICE_ID_EMULATION:
			# let_go()가 보낸 원격(-900) 이벤트는 통과시키고, 실제 손가락 떼기 에뮬레이션만 차단한다
			if not e.pressed and e.position.x > -500.0 and (_dragging or _cancelled or _swallow_emul_up):
				_swallow_emul_up = false
				get_viewport().set_input_as_handled()
		elif e.pressed:
			_grab(99, e.position)
		else:
			_drop(99)
	elif e is InputEventMouseMotion:
		if e.device != InputEvent.DEVICE_ID_EMULATION:
			_pull(99, e.position)
		elif (_dragging or _cancelled) and e.position.x > -500.0:
			get_viewport().set_input_as_handled()


func _grab(id: int, p: Vector2) -> void:
	if _id != -1:
		_id = -1        # 두 번째 손가락이 닿으면 목록은 놓는다
		_dragging = false
		_cancelled = false
		return
	if not is_visible_in_tree() or not get_global_rect().has_point(p) or (live.is_valid() and not live.call()):
		return
	# 스크롤 막대를 잡은 것은 엔진에 맡긴다
	if get_v_scroll_bar().visible and get_v_scroll_bar().get_global_rect().has_point(p) and id == 99:
		return
	_id = id
	_from = p
	_base = float(scroll_vertical)
	_dragging = false
	_cancelled = false
	_swallow_emul_up = false
	_speed = 0.0
	_last_y = p.y
	_last_ms = Time.get_ticks_msec()


func _pull(id: int, p: Vector2) -> void:
	if id != _id or _id == -1:
		return
	var d: Vector2 = p - _from
	if not _cancelled and d.length() > SLOP:
		_cancelled = true
		UiKit.let_go(get_viewport())
	if not _dragging:
		if absf(d.y) <= SLOP or absf(d.y) < absf(d.x) or room() <= 0.0:
			if _cancelled:
				get_viewport().set_input_as_handled()
			return
		_dragging = true
		_base += d.y
	var now: int = Time.get_ticks_msec()
	if now > _last_ms:
		_speed = lerpf(_speed, (_last_y - p.y) / (float(now - _last_ms) * 0.001), 0.45)
		_last_y = p.y
		_last_ms = now
	_at = clampf(_base - d.y, 0.0, room())
	scroll_vertical = roundi(_at)
	get_viewport().set_input_as_handled()


func _drop(id: int) -> void:
	if id != _id:
		return
	_id = -1
	var was_drag: bool = _dragging or _cancelled
	_dragging = false
	_cancelled = false
	if was_drag:
		if id != 99:
			_swallow_emul_up = true
		if Time.get_ticks_msec() - _last_ms > 90:
			_speed = 0.0
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if _dragging or absf(_speed) < 12.0:
		return
	_at = clampf(_at + _speed * delta, 0.0, room())
	scroll_vertical = roundi(_at)
	_speed *= exp(-delta * 3.6)
	if _at <= 0.0 or _at >= room():
		_speed = 0.0
