extends GutTest

# 손가락 셈: 단추 위에서 뗀 손가락 때문에 지도가 안 끌리는 일이 없어야 한다

func _touch(rig: CameraRig3D, index: int, at: Vector2, down: bool) -> void:
	var t := InputEventScreenTouch.new()
	t.index = index
	t.position = at
	t.pressed = down
	rig._on_touch(t)


func _swipe(rig: CameraRig3D, index: int, at: Vector2, by: Vector2) -> void:
	var d := InputEventScreenDrag.new()
	d.index = index
	d.position = at + by
	d.relative = by
	rig._on_touch_drag(d)


func _rig() -> CameraRig3D:
	var rig := CameraRig3D.new()
	add_child_autofree(rig)
	rig.set_process(false)
	rig.camera = Camera3D.new()
	rig.add_child(rig.camera)
	return rig


func test_a_lost_second_finger_does_not_freeze_the_map() -> void:
	var rig: CameraRig3D = _rig()
	_touch(rig, 0, Vector2(200, 200), true)
	_touch(rig, 1, Vector2(400, 200), true)
	_touch(rig, 0, Vector2(200, 200), false)
	# 1번 손가락은 단추 위에서 떼어 소식이 없다. 다시 한 손가락으로 끈다
	_touch(rig, 0, Vector2(300, 300), true)
	assert_eq(rig._touches.size(), 1)
	var before: Vector3 = rig._target_goal
	_swipe(rig, 0, Vector2(300, 300), Vector2(120, 0))
	assert_ne(rig._target_goal, before, "한 손가락 끌기로 지도가 움직인다")


func test_leaving_the_app_forgets_fingers() -> void:
	var rig: CameraRig3D = _rig()
	_touch(rig, 0, Vector2(200, 200), true)
	rig.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	assert_eq(rig._touches.size(), 0)


func test_letting_go_after_closing_a_box_does_not_click_the_map() -> void:
	var rig: CameraRig3D = _rig()
	watch_signals(rig)
	rig.drag_claim = func(_t: Vector2i) -> bool: return false
	rig._claimed = true
	var up := InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT
	up.pressed = false
	rig._on_mouse(up)
	assert_signal_not_emitted(rig, "drag_ended")
	assert_true(rig._claimed, "누른 적이 없으니 뗀 것도 없다")


func test_two_fingers_still_zoom() -> void:
	var rig: CameraRig3D = _rig()
	_touch(rig, 0, Vector2(300, 300), true)
	_touch(rig, 1, Vector2(400, 300), true)
	var before: float = rig._target_dist
	_swipe(rig, 1, Vector2(400, 300), Vector2(100, 0))
	assert_lt(rig._target_dist, before)


# 대화를 닫은 손가락이 뒤의 지도까지 누르던 문제: 손을 뗄 때 닫혀야 한다
func test_a_talk_closes_when_the_finger_lifts() -> void:
	var box := StoryBox.new()
	add_child_autofree(box)
	box.play([[Cast.PEOPLE.keys()[0], {"ko": "가", "en": "a"}]])
	box._shown = 1.0
	var m := InputEventMouseButton.new()
	m.button_index = MOUSE_BUTTON_LEFT
	m.pressed = true
	box.gui_input.emit(m)
	assert_true(box.visible, "닿기만 해서는 닫히지 않는다")
	m.pressed = false
	box.gui_input.emit(m)
	assert_false(box.visible, "떼면 닫힌다")
