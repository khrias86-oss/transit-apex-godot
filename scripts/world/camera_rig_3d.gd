class_name CameraRig3D
extends Node3D

# Unified Mac (Mouse / Trackpad / Keyboard) & iPhone 17 Pro (Multi-Touch) 3D Camera + Atmosphere Controller

signal tile_clicked(tile_pos: Vector2i)
signal drag_moved(tile_pos: Vector2i)
signal drag_ended
signal continent_reveal_finished

@export var camera: Camera3D

var world: WorldBuilder3D
# 끌기를 시작할 때 묻는다. true를 돌려주면 지도 이동 대신 경로 고치기로 쓴다
var drag_claim: Callable
# 화면 요소 위인지 묻는다
var ui_blocks: Callable
var driving_locked: bool = false

# Smooth Orbit Target State
var target_pos := Vector3(0.0, 1.0, 0.0)
var yaw: float = 0.68
var pitch: float = 0.62 # radians down from horizontal
var distance: float = 42.0

var _target_yaw: float = 0.68
var _target_pitch: float = 0.62
var _target_dist: float = 42.0
var _target_goal := Vector3(0.0, 1.0, 0.0)

# Input Tracking (Mouse + Multi-Touch)
var _touches: Dictionary = {}
var _prev_pinch_dist: float = 0.0
var _prev_pinch_angle: float = 0.0
var _mouse_panning: bool = false
var _mouse_orbiting: bool = false
var _drag_origin_screen := Vector2.ZERO

# Atmosphere Lighting Mode ("day" | "sunset" | "night")
var lighting_mode: String = "auto"
var sky: SkyRig

const DIST_MIN: float = 6.0
const DIST_MAX: float = 900.0
const FAR_CONTINENTS: float = 1850.0           # 300×300 네 대륙을 가로 화면에서 한눈에 담는 최대 거리
const FAR_CONTINENTS_PORTRAIT: float = 2850.0  # 세로 화면에서도 네 대륙이 모두 보이는 최대 거리
const OVERVIEW_LABEL_DIST: float = 780.0       # 이 거리 이상 축소하면 대륙 이름 단추를 지도 위에 띄운다
const REVEAL_DURATION: float = 7.2             # 3막 열림 장면 전체 길이(8초 미만)
const REVEAL_STILL_DURATION: float = 3.5       # 움직임 줄이기 켜짐 시 정적 표시 길이(8초 미만)
const REVEAL_STAMPS: Array[float] = [0.55, 1.85, 3.15, 4.45]

# 3막 열림 연출 및 광역 대륙 이름 오버레이 상태
var _reveal_active: bool = false
var _reveal_still: bool = false
var _reveal_t: float = 0.0
var _reveal_continents: Array = []
var _reveal_from_pos := Vector3.ZERO
var _reveal_from_dist: float = 90.0
var _reveal_from_pitch: float = 0.65
var _reveal_from_yaw: float = 0.68
var _reveal_layer: CanvasLayer
var _reveal_root: Control
var _reveal_banner: PanelContainer
var _reveal_title: Label
var _reveal_sub: Label
var _reveal_skip_btn: Button
var _reveal_cards: Dictionary = {}             # 대륙 id → PanelContainer
var _overview_layer: CanvasLayer
var _overview_root: Control
var _overview_btns: Dictionary = {}            # 대륙 id → Button

func _ready() -> void:
	_apply_lighting_preset(lighting_mode)

func set_world(wb: WorldBuilder3D) -> void:
	if world != null and world.continent_reveal_requested.is_connected(play_continent_reveal):
		world.continent_reveal_requested.disconnect(play_continent_reveal)
	world = wb
	if world != null and not world.continent_reveal_requested.is_connected(play_continent_reveal):
		world.continent_reveal_requested.connect(play_continent_reveal)
	_apply_lighting_preset(lighting_mode)
	_sync_camera_far()


func max_distance() -> float:
	if world == null or not world.is_continent_world():
		return FAR
	if is_inside_tree():
		var vp: Vector2 = get_viewport().get_visible_rect().size
		if vp.y > vp.x and vp.x > 1.0:
			return FAR_CONTINENTS_PORTRAIT
	return FAR_CONTINENTS


func _sync_camera_far() -> void:
	if camera != null:
		camera.far = maxf(1500.0, max_distance() * 2.6)

# 하루의 흐름: 해와 달은 화면마다 조금씩 움직이고, 빨라지거나 멈출 때도 서서히 바뀐다. 밤은 짧게, 낮은 길게 지난다.
const DAY_SECONDS: float = 1200.0
const FLOW: Array = [0.0, 0.5, 1.0, 2.5]     # 설정 '하루가 흐르는 빠르기': 멈춤, 느리게, 보통, 빠르게
var hour: float = 9.0
var _sky_wait: float = 0.0
var _flow: float = 0.0
var _gliding: bool = false


func advance_day(delta: float, speed: float) -> void:
	if sky == null:
		return
	var step: float = minf(delta, 0.1)
	var want: float = minf(speed, 2.0) * float(FLOW[clampi(int(Options.read("day_flow")), 0, FLOW.size() - 1)]) if lighting_mode == "auto" else 0.0
	_flow = lerpf(_flow, want, clampf(step * 1.2, 0.0, 1.0))
	if want == 0.0 and _flow < 0.002:
		_flow = 0.0
	if _flow <= 0.0 and not _gliding:
		return
	# 밤에는 두 배쯤 빨리 간다. 빠르기도 뚝 바뀌지 않게 이어 준다
	var night: float = 1.0 - smoothstep(4.6, 6.4, hour) + smoothstep(19.4, 21.4, hour)
	hour = fposmod(hour + step * 24.0 / DAY_SECONDS * lerpf(0.85, 1.9, clampf(night, 0.0, 1.0)) * _flow, 24.0)
	var shown: float = hour
	if _gliding:
		# 낮·노을·밤을 골랐을 때: 해가 그 자리까지 미끄러져 간다
		var goal: float = PRESET_HOUR.get(lighting_mode, hour)
		var gap: float = wrapf(goal - sky.current_hour, -12.0, 12.0)
		var by: float = signf(gap) * minf(absf(gap), step * (absf(gap) * 1.9 + 0.5))
		shown = sky.current_hour + by
		if absf(gap - by) < 0.01:
			_gliding = false
	_sky_wait += delta
	if _sky_wait >= 0.12 or _gliding:
		_sky_wait = 0.0
		sky.set_time(shown)
		if world:
			world.set_night_factor(sky.get_night_factor())
	else:
		sky.move_sun(shown)


func cycle_lighting_mode() -> String:
	match lighting_mode:
		"auto": lighting_mode = "day"
		"day": lighting_mode = "sunset"
		"sunset": lighting_mode = "night"
		_: lighting_mode = "auto"
	_gliding = true
	return lighting_mode

const PRESET_HOUR: Dictionary = {"day": 10.5, "sunset": 18.2, "night": 22.5}

func _apply_lighting_preset(mode: String) -> void:
	if sky == null:
		return
	_gliding = false
	sky.set_time(PRESET_HOUR.get(mode, hour))
	if world:
		world.set_night_factor(sky.get_night_factor())


func zoom_step(delta_dist: float) -> void:
	_target_dist = clampf(_target_dist + delta_dist, DIST_MIN, max_distance())

func rotate_step(delta_yaw: float) -> void:
	_target_yaw += delta_yaw

func tilt_step() -> void:
	# Toggle between tactical 3D angle and low cinematic valley overlook!
	_target_pitch = 0.34 if _target_pitch > 0.52 else 0.78

func focus_world_pos(wpos: Vector3, dist: float = 28.0) -> void:
	_target_goal = Vector3(wpos.x, maxf(0.8, wpos.y), wpos.z)
	_target_dist = clampf(dist, DIST_MIN, max_distance())

# 두 지점을 화면 좌우에 나란히 놓는다. 아래쪽은 계획 막대가 차지하므로 조금 위로 올린다.
# floor_y: 아래쪽 창이 시작하는 높이(0~1). 견적이 떠서 창이 커졌을 때 준다
func focus_pair(a: Vector3, b: Vector3, floor_y: float = 1.0) -> void:
	var d: Vector3 = b - a
	var view: Vector2 = get_viewport().get_visible_rect().size
	var tall: bool = view.y > view.x
	# 세로 화면에서는 두 지점을 위아래로 놓는다
	var goal_yaw: float = atan2(-d.z, d.x) + (PI * 0.5 if tall else 0.0)
	_target_yaw += wrapf(goal_yaw - _target_yaw + PI * 0.5, 0.0, PI) - PI * 0.5
	# 위쪽 막대와 아래쪽 계획 창을 뺀 자리에 두 곳이 모두 들어올 때까지 물러나고 옆으로 옮긴다
	var safe := Rect2(0.10, 182.0 / view.y, 0.80, 1.0 - 424.0 / view.y) if tall else (Rect2(0.13, 0.38, 0.68, 0.26) if view.y >= 480.0 else Rect2(0.10, 0.20, 0.72, 0.36))
	safe.size.y = minf(safe.size.y, maxf(0.12, floor_y - 0.03 - safe.position.y))
	if safe.size.y < 0.12:
		safe = Rect2(0.10, 0.2, 0.80, 0.34)
	var goal: Vector3 = (a + b) * 0.5
	var dist: float = maxf(34.0, d.length() * 0.7)
	var side := Vector3(cos(_target_yaw), 0.0, -sin(_target_yaw))
	var back := Vector3(sin(_target_yaw), 0.0, cos(_target_yaw))
	for _i: int in range(80):
		var lean: float = _lean(dist)
		var pa: Vector2 = _shown_at(a, goal, dist, lean, view)
		var pb: Vector2 = _shown_at(b, goal, dist, lean, view)
		var box: Rect2 = Rect2(pa, Vector2.ZERO).expand(pb)
		if box.size.x > safe.size.x or box.size.y > safe.size.y:
			dist = minf(dist * 1.05, 260.0)
		var off: Vector2 = (box.get_center() - safe.get_center()).clampf(-0.2, 0.2)
		if off.length() < 0.01 and box.size.x <= safe.size.x and box.size.y <= safe.size.y:
			break
		var span: float = 2.0 * dist * tan(deg_to_rad(camera.fov) * 0.5)
		goal += (side * off.x * view.x / view.y + back * off.y) * span * 0.6
	focus_world_pos(goal, dist)
	_target_pitch = _lean(_target_dist)


func _lean(dist: float) -> float:
	var base_lean: float = clampf(lerpf(0.52, 0.92, (dist - 14.0) / 80.0), 0.42, 0.92) + clampf((dist - 94.0) / 136.0, 0.0, 1.0) * 0.28
	return clampf(base_lean + clampf((dist - 300.0) / 1400.0, 0.0, 1.0) * 0.08, 0.42, 1.28)


# 그 자리에서 보았을 때 점이 화면의 어디에 놓이는지(0~1)
func _shown_at(p: Vector3, goal: Vector3, dist: float, lean: float, view: Vector2) -> Vector2:
	var eye: Vector3 = goal + Vector3(sin(_target_yaw) * cos(lean), sin(lean), cos(_target_yaw) * cos(lean)) * dist
	var q: Vector3 = Transform3D(Basis.IDENTITY, eye).looking_at(goal, Vector3.UP).affine_inverse() * p
	var half: float = tan(deg_to_rad(camera.fov) * 0.5) * maxf(0.1, -q.z)
	return Vector2(0.5 + 0.5 * q.x / (half * view.x / view.y), 0.5 - 0.5 * q.y / half)


func _process(delta: float) -> void:
	if driving_locked or camera == null:
		_hide_overview_labels()
		return
	_sync_camera_far()
	if _reveal_active:
		step_reveal(delta)
		_apply_camera_transform(delta)
		return

	# Mac Keyboard Camera Navigation (WASD / Arrow keys + Q/E rotate)
	var move_dir := Vector2.ZERO
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP): move_dir.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN): move_dir.y += 1.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): move_dir.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): move_dir.x += 1.0
	if Input.is_key_pressed(KEY_Q): _target_yaw -= delta * 1.4
	if Input.is_key_pressed(KEY_E): _target_yaw += delta * 1.4

	if move_dir.length_squared() > 0.01:
		var pan_spd: float = delta * (_target_dist * 0.85)
		var fwd := Vector3(-sin(yaw), 0.0, -cos(yaw))
		var right := Vector3(cos(yaw), 0.0, -sin(yaw))
		_target_goal += (right * move_dir.x - fwd * move_dir.y) * pan_spd
		_clamp_target()

	# Smooth 120Hz exponential damping
	var k: float = clampf(delta * 10.5, 0.0, 1.0)
	if bool(Options.read("still")) and target_pos.distance_to(_target_goal) > 14.0:
		k = 1.0   # 흔들림 줄이기: 먼 곳으로는 미끄러지지 않고 바로 옮긴다
	yaw = lerpf(yaw, _target_yaw, k)
	pitch = lerpf(pitch, _target_pitch, k)
	distance = lerpf(distance, _target_dist, k)
	target_pos = target_pos.lerp(_target_goal, k)
	_apply_camera_transform(delta)
	_update_overview_labels()


func _apply_camera_transform(delta: float) -> void:
	if sky != null:
		sky.set_view_distance(distance)
	var horiz: float = cos(pitch) * distance
	var vert: float = sin(pitch) * distance
	var cam_offset := Vector3(sin(yaw) * horiz, vert, cos(yaw) * horiz)
	var eye: Vector3 = target_pos + cam_offset
	_raise = lerpf(_raise, maxf(0.0, _floor_under(eye) - eye.y), clampf(delta * 6.0, 0.0, 1.0)) if not _reveal_active else 0.0
	eye.y += _raise
	camera.global_position = eye
	camera.look_at(target_pos, Vector3.UP)


var _raise: float = 0.0


# 카메라가 있어도 되는 가장 낮은 높이. 땅과 둘레 건물 지붕보다 조금 위
func _floor_under(eye: Vector3) -> float:
	if world == null or world.cities == null:
		return -100.0
	var low: float = world.sample_height(eye.x, eye.z) + 0.7
	for d: Vector2 in [Vector2.ZERO, Vector2(1.6, 0), Vector2(-1.6, 0), Vector2(0, 1.6), Vector2(0, -1.6)]:
		low = maxf(low, float(world.cities.tops.get(world.world_to_grid(eye + Vector3(d.x, 0, d.y)), -100.0)) + 0.6)
	# 보려는 곳과 카메라 사이를 건물이 막으면 그 지붕 너머로 보이는 높이까지 올라간다(너무 가파르지 않게)
	if distance < 34.0:
		var flat: float = Vector2(eye.x - target_pos.x, eye.z - target_pos.z).length()
		for i: int in range(3, 10):
			var f: float = float(i) / 10.0
			var roof: float = float(world.cities.tops.get(world.world_to_grid(target_pos.lerp(eye, f)), -100.0))
			if roof > target_pos.y + 0.5:
				low = maxf(low, minf(target_pos.y + (roof + 0.3 - target_pos.y) / f, target_pos.y + flat * 2.6))
	return low

func _clamp_target() -> void:
	var lim := Vector2(56.0, 56.0) if world == null else Vector2(world._grid_w, world._grid_h) * 2.0
	_target_goal.x = clampf(_target_goal.x, -lim.x, lim.x)
	_target_goal.z = clampf(_target_goal.z, -lim.y, lim.y)

const TAP_SLOP: float = 10.0
const TWIST_DEAD_ZONE: float = 0.175  # 약 10도. 확대만 하려는 손가락에 화면이 돌지 않게 한다

var _twist: float = 0.0
var _twisting: bool = false
var _moved: bool = false
var _claimed: bool = false
var _pinch_mid := Vector2.ZERO


# 화면에 닿은 모든 손가락(단추 위에 닿은 것까지). 축소하려고 벌린 손가락은 화면 끝의 단추 위에 놓이기 쉽다.
# 그 손가락을 단추에 빼앗기면 확대만 되고 축소는 안 된다. 그래서 화면 요소보다 먼저 본다
var fingers: Dictionary = {}
var pinching: bool = false
var pinch_ok: Callable   # 두 손가락 자리를 주면 지도가 받아도 되는지 답한다


func _input(event: InputEvent) -> void:
	if _reveal_active:
		if event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo:
			var kc: int = (event as InputEventKey).keycode
			if kc in [KEY_ESCAPE, KEY_SPACE, KEY_ENTER]:
				skip_continent_reveal()
				get_viewport().set_input_as_handled()
				return
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			_forget_lost(event.index)
			fingers.erase(event.index)
			fingers[event.index] = event.position
			if not pinching and fingers.size() >= 2 and not driving_locked and camera != null:
				var p: Array = fingers.values().slice(-2)
				if not pinch_ok.is_valid() or pinch_ok.call(p[0], p[1]):
					_begin_pinch()
		else:
			fingers.erase(event.index)
		if pinching:
			get_viewport().set_input_as_handled()
			if event.pressed:
				_touches[event.index] = event.position
			else:
				_touches.erase(event.index)
			if _touches.size() == 2:
				_read_pinch()
			if fingers.is_empty():
				pinching = false
				_touches.clear()
	elif event is InputEventScreenDrag:
		if fingers.has(event.index):
			fingers[event.index] = event.position
		if pinching:
			get_viewport().set_input_as_handled()
			_on_touch_drag(event)


# 떼어진 소식이 오지 않은 손가락이 남으면 다음부터 두 손가락을 셋으로 세어 축소가 영영 안 된다.
# 웹에서는 지금 화면에 실제로 닿은 손가락 수를 물어 오래된 것부터 지운다
func _forget_lost(fresh: int) -> void:
	if not OS.has_feature("web"):
		return
	var real: int = int(JavaScriptBridge.eval("window.touchesNow|0", true))
	while real > 0 and fingers.size() > maxi(0, real - 1):
		var old: int = fingers.keys()[0]
		if old == fresh and fingers.size() == 1:
			break
		fingers.erase(old)
		_touches.erase(old)
	if real == 1:
		pinching = false
		_touches.clear()


func _begin_pinch() -> void:
	pinching = true
	if _claimed:
		drag_ended.emit()
	_claimed = false
	_moved = true
	_twist = 0.0
	_twisting = false
	_touches = {}
	for k: int in fingers.keys().slice(-2):
		_touches[k] = fingers[k]
	_read_pinch()
	# 먼저 닿은 손가락이 단추를 누르고 있었다면 화면 밖에서 뗀 것으로 쳐서 눌리지 않게 한다
	UiKit.let_go(get_viewport())


# 손가락이나 마우스로 지도를 움직이는 중인지. 그동안 화면 요소를 흐리게 한다
func moving() -> bool:
	return pinching or (_moved and not _claimed and (_touches.size() > 0 or _mouse_panning)) or _mouse_orbiting


func _unhandled_input(event: InputEvent) -> void:
	if driving_locked or camera == null or _reveal_active:
		return
	if event is InputEventScreenTouch:
		_on_touch(event)
	elif event is InputEventScreenDrag:
		_on_touch_drag(event)
	elif event is InputEventMagnifyGesture:
		_zoom_by(1.0 / maxf(0.5, (event as InputEventMagnifyGesture).factor), (event as InputEventMagnifyGesture).position)
	elif event is InputEventPanGesture:
		_pan_by_screen_delta(-(event as InputEventPanGesture).delta * 14.0)
	elif event.device != InputEvent.DEVICE_ID_EMULATION:  # 터치가 흉내 낸 마우스까지 받으면 한 번 누른 것이 두 번이 된다
		_on_mouse(event)


# 다른 앱으로 넘어가면 손가락과 단추를 뗀 소식이 오지 않는다
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_touches.clear()
		fingers.clear()
		pinching = false
		_mouse_panning = false
		_mouse_orbiting = false


func _press(at: Vector2) -> void:
	_drag_origin_screen = at
	_moved = false
	var tile: Vector2i = _raycast_tile(at)
	_claimed = drag_claim.is_valid() and tile.x >= 0 and drag_claim.call(tile)


func _drag(at: Vector2, rel: Vector2) -> void:
	if not _moved and at.distance_to(_drag_origin_screen) < TAP_SLOP:
		return
	_moved = true
	if _claimed:
		var tile: Vector2i = _raycast_tile(at)
		if tile.x >= 0:
			drag_moved.emit(tile)
	else:
		_pan_by_screen_delta(rel)


func _lift(at: Vector2) -> void:
	if _claimed:
		drag_ended.emit()
	if not _moved:
		var tile: Vector2i = _raycast_tile(at)
		if tile.x >= 0:
			tile_clicked.emit(tile)
	_claimed = false


func _on_touch(t: InputEventScreenTouch) -> void:
	if t.pressed:
		# 0번 손가락이 닿았다면 앞선 손가락은 모두 떨어진 것이다. 단추 위에서 떼어 소식을 못 받은 손가락을 지운다
		if t.index == 0:
			_touches.clear()
		_touches[t.index] = t.position
		if _touches.size() == 1:
			_press(t.position)
		elif _touches.size() == 2:
			if _claimed:
				drag_ended.emit()
			_claimed = false
			_moved = true
			_twist = 0.0
			_twisting = false
			_read_pinch()
		return
	if _touches.size() == 1 and _touches.has(t.index) and not t.canceled:
		_lift(t.position)
	_touches.erase(t.index)


func _read_pinch() -> void:
	var p: Array = _touches.values()
	_prev_pinch_dist = p[0].distance_to(p[1])
	_prev_pinch_angle = (p[1] - p[0]).angle()
	_pinch_mid = (p[0] + p[1]) * 0.5


func _on_touch_drag(d: InputEventScreenDrag) -> void:
	var fresh: bool = not _touches.has(d.index)
	_touches[d.index] = d.position
	if fresh and _touches.size() == 2:
		_moved = true
		_read_pinch()
		return
	if _touches.size() == 1:
		_drag(d.position, d.relative)
		return
	var old_dist: float = _prev_pinch_dist
	var old_ang: float = _prev_pinch_angle
	var old_mid: Vector2 = _pinch_mid
	_read_pinch()
	if old_dist > 1.0:
		# 오므리는 손짓은 벌리는 손짓보다 짧다. 두 번이면 지도 전체가 보이도록 조금 더 크게 받는다
		var k: float = old_dist / maxf(1.0, _prev_pinch_dist)
		_zoom_by(pow(k, 1.5) if k > 1.0 else k, _pinch_mid)
	var turn: float = wrapf(_prev_pinch_angle - old_ang, -PI, PI)
	_twist += turn
	if not _twisting and absf(_twist) > TWIST_DEAD_ZONE:
		_twisting = true
	elif _twisting:
		_target_yaw += turn
	_pan_by_screen_delta(_pinch_mid - old_mid)


const NEAR: float = 9.0
const FAR: float = 900.0           # 세로로 든 휴대폰에서도 지도 끝에서 끝까지 보이는 거리


# at: 손가락 사이나 마우스가 있는 자리. 그 아래 땅이 제자리에 머문 채 커지고 작아진다
func _zoom_by(k: float, at: Vector2 = Vector2.INF) -> void:
	var next: float = clampf(_target_dist * k, NEAR, max_distance())
	if at.is_finite() and is_inside_tree():
		_pan_by_screen_delta((at - get_viewport().get_visible_rect().size * 0.5) * (next / _target_dist - 1.0))
	_target_dist = next
	_target_pitch = _lean(_target_dist)


func _on_mouse(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			_zoom_by(0.9, mb.position)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			_zoom_by(1.1, mb.position)
		elif mb.button_index == MOUSE_BUTTON_RIGHT or mb.button_index == MOUSE_BUTTON_MIDDLE:
			_mouse_orbiting = mb.pressed
		elif mb.button_index == MOUSE_BUTTON_LEFT:
			# 대화나 단추를 눌러 닫은 손이 떼어질 때, 뒤에 있던 지도를 누른 것으로 치지 않는다
			var ours: bool = _mouse_panning
			_mouse_panning = mb.pressed
			if mb.pressed:
				_press(mb.position)
			elif ours:
				_lift(mb.position)
	elif event is InputEventMouseMotion:
		var mm: InputEventMouseMotion = event
		if _mouse_orbiting:
			_target_yaw -= mm.relative.x * 0.0075
			_target_pitch = clampf(_target_pitch + mm.relative.y * 0.0065, 0.28, 1.32)
		elif _mouse_panning:
			_drag(mm.position, mm.relative)


# 손가락 아래 땅이 손가락을 따라오게 옮긴다
func _pan_by_screen_delta(rel: Vector2) -> void:
	var scale: float = 2.0 * _target_dist * tan(deg_to_rad(camera.fov) * 0.5) / maxf(1.0, get_viewport().get_visible_rect().size.y)
	rel.y /= maxf(0.45, sin(pitch))
	var fwd := Vector3(-sin(yaw), 0.0, -cos(yaw))
	var right := Vector3(cos(yaw), 0.0, -sin(yaw))
	_target_goal -= (right * rel.x - fwd * rel.y) * scale
	_clamp_target()

func _raycast_tile(screen_pos: Vector2) -> Vector2i:
	if camera == null or world == null:
		return Vector2i(-1, -1)
	var from_p: Vector3 = camera.project_ray_origin(screen_pos)
	var dir: Vector3 = camera.project_ray_normal(screen_pos)
	# 물리 충돌체 없이 땅 높이를 따라 광선을 좁혀 간다
	var t: float = 0.0
	var step: float = maxf(0.5, from_p.y * 0.02)
	var before: float = 0.0
	var max_ray: float = maxf(1200.0, max_distance() * 2.4)
	while t < max_ray:
		var p: Vector3 = from_p + dir * t
		var ground: float = maxf(0.05, world.sample_height(p.x, p.z))
		if p.y <= ground:
			for _k: int in range(8):
				var mid: float = (before + t) * 0.5
				var q: Vector3 = from_p + dir * mid
				if q.y <= maxf(0.05, world.sample_height(q.x, q.z)):
					t = mid
				else:
					before = mid
			return world.world_to_grid(from_p + dir * t)
		before = t
		t += maxf(step, (p.y - 9.0) * 0.6)
	return Vector2i(-1, -1)


# ===== 3막 대륙 열림 장면 (8초 미만, 건너뛰기 있음, 움직임 줄이기 준수) =====
func is_reveal_active() -> bool:
	return _reveal_active


func reveal_elapsed() -> float:
	return _reveal_t


func revealed_continent_ids() -> Array[String]:
	var out: Array[String] = []
	for i: int in range(_reveal_continents.size()):
		var cid: String = String(_reveal_continents[i]["id"])
		var stamp: float = REVEAL_STAMPS[mini(i, REVEAL_STAMPS.size() - 1)]
		if _reveal_still or _reveal_t >= stamp:
			out.append(cid)
	return out


func _continent_world_center(c: Dictionary) -> Vector3:
	if world == null:
		return Vector3.ZERO
	var cg: Vector2 = world.continent_center_grid(c)
	return world.grid_to_world(cg.x, cg.y)


func play_continent_reveal(continents: Array = []) -> void:
	if world == null or world.engine == null:
		return
	var list: Array = continents if not continents.is_empty() else world.engine.state.get("continents", [])
	if list.is_empty():
		return
	_reveal_continents = list.duplicate(true)
	_reveal_active = true
	_reveal_t = 0.0
	_reveal_still = bool(Options.read("still"))
	_hide_overview_labels()
	_sync_camera_far()
	var home_pos: Vector3 = _continent_world_center(_reveal_continents[0])
	_reveal_from_pos = Vector3(home_pos.x, 1.0, home_pos.z)
	_reveal_from_dist = clampf(distance, 70.0, 180.0)
	_reveal_from_pitch = clampf(pitch, 0.55, 0.85)
	_reveal_from_yaw = yaw
	var end_dist: float = max_distance() * 0.94
	if _reveal_still:
		# 움직임 줄이기: 카메라를 흔들거나 쓸어내리지 않고 네 대륙 전체 시점으로 바로 맞춘다
		target_pos = Vector3(0.0, 1.0, 0.0)
		_target_goal = target_pos
		distance = end_dist
		_target_dist = end_dist
		pitch = 1.24
		_target_pitch = 1.24
		yaw = 0.0
		_target_yaw = 0.0
	else:
		target_pos = _reveal_from_pos
		_target_goal = _reveal_from_pos
		distance = _reveal_from_dist
		_target_dist = _reveal_from_dist
		pitch = _reveal_from_pitch
		_target_pitch = _reveal_from_pitch
	_build_reveal_ui()
	_update_reveal_ui()


func skip_continent_reveal() -> void:
	if not _reveal_active:
		return
	var end_dist: float = max_distance() * 0.94
	target_pos = Vector3(0.0, 1.0, 0.0)
	_target_goal = target_pos
	distance = end_dist
	_target_dist = end_dist
	pitch = 1.24
	_target_pitch = 1.24
	yaw = 0.0
	_target_yaw = 0.0
	_finish_reveal()


func _finish_reveal() -> void:
	_reveal_active = false
	if _reveal_layer != null and is_instance_valid(_reveal_layer):
		_reveal_layer.visible = false
	continent_reveal_finished.emit()


func step_reveal(delta: float) -> void:
	if not _reveal_active:
		return
	_reveal_t += maxf(0.0, minf(delta, 0.25))
	var total_dur: float = REVEAL_STILL_DURATION if _reveal_still else REVEAL_DURATION
	if _reveal_t >= total_dur:
		skip_continent_reveal()
		return
	if not _reveal_still:
		var end_dist: float = max_distance() * 0.94
		# 0~1.85초: 본토에서 바다 너머 네 대륙이 모두 보이는 높이로 부드럽게 물러난다
		var pull_u: float = clampf(_reveal_t / 1.85, 0.0, 1.0)
		var ease_u: float = 1.0 - pow(1.0 - pull_u, 3.0)
		distance = lerpf(_reveal_from_dist, end_dist, ease_u)
		_target_dist = distance
		pitch = lerpf(_reveal_from_pitch, 1.24, ease_u)
		_target_pitch = pitch
		yaw = lerpf(_reveal_from_yaw, 0.0, ease_u)
		_target_yaw = yaw
		# 대륙이 차례로 드러날 때 시선을 아주 부드럽게 해당 대륙 쪽으로 살짝 기울였다가 중앙으로 모은다
		var look_goal := Vector3(0.0, 1.0, 0.0)
		if _reveal_t < 1.85:
			look_goal = _reveal_from_pos.lerp(Vector3(0.0, 1.0, 0.0), ease_u)
		elif _reveal_t < 5.4 and _reveal_continents.size() >= 4:
			var idx: int = 1 if _reveal_t < 3.15 else (2 if _reveal_t < 4.45 else 3)
			var cpos: Vector3 = _continent_world_center(_reveal_continents[idx])
			look_goal = Vector3(cpos.x * 0.22, 1.0, cpos.z * 0.22)
		target_pos = target_pos.lerp(look_goal, clampf(delta * 2.8, 0.0, 1.0))
		_target_goal = target_pos
	_update_reveal_ui()


func _build_reveal_ui() -> void:
	if _reveal_layer == null or not is_instance_valid(_reveal_layer):
		_reveal_layer = CanvasLayer.new()
		_reveal_layer.name = "ContinentRevealLayer"
		_reveal_layer.layer = 30
		add_child(_reveal_layer)
		_reveal_root = Control.new()
		_reveal_root.set_anchors_preset(Control.PRESET_FULL_RECT)
		_reveal_root.mouse_filter = Control.MOUSE_FILTER_PASS
		_reveal_root.theme = UiKit.theme()
		_reveal_layer.add_child(_reveal_root)

		_reveal_banner = PanelContainer.new()
		_reveal_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_reveal_banner.add_theme_stylebox_override("panel", UiKit.box(UiKit.PANEL, UiKit.RAD_LG, UiKit.SP_3, UiKit.BORDER_STRONG))
		var bcol := VBoxContainer.new()
		bcol.add_theme_constant_override("separation", UiKit.SP_1)
		_reveal_title = Label.new()
		_reveal_title.name = "Title"
		_reveal_title.theme_type_variation = "Title"
		_reveal_title.add_theme_color_override("font_color", UiKit.GOLD)
		_reveal_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_reveal_sub = Label.new()
		_reveal_sub.name = "Sub"
		_reveal_sub.theme_type_variation = "Body"
		_reveal_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		bcol.add_child(_reveal_title)
		bcol.add_child(_reveal_sub)
		_reveal_banner.add_child(bcol)
		_reveal_root.add_child(_reveal_banner)

		_reveal_skip_btn = Button.new()
		_reveal_skip_btn.name = "SkipRevealButton"
		_reveal_skip_btn.theme_type_variation = "Primary"
		_reveal_skip_btn.custom_minimum_size = Vector2(128.0, 48.0)
		_reveal_skip_btn.pressed.connect(skip_continent_reveal)
		_reveal_root.add_child(_reveal_skip_btn)
	_reveal_layer.visible = true
	_reveal_title.text = tr("UI_ACT3_REVEAL_TITLE")
	_reveal_sub.text = tr("UI_ACT3_REVEAL_SUB")
	_reveal_skip_btn.text = tr("UI_STORY_SKIP")
	for cid: String in _reveal_cards:
		if is_instance_valid(_reveal_cards[cid]):
			(_reveal_cards[cid] as Control).queue_free()
	_reveal_cards.clear()
	for i: int in range(_reveal_continents.size()):
		var c: Dictionary = _reveal_continents[i]
		var cid: String = String(c["id"])
		var card := PanelContainer.new()
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_theme_stylebox_override("panel", UiKit.box(UiKit.PANEL, UiKit.RAD_MD, UiKit.SP_2, UiKit.GOLD if i > 0 else UiKit.SKY))
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 2)
		var name_l := Label.new()
		name_l.theme_type_variation = "Subhead"
		name_l.text = tr(String(c["name"]))
		name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var hint_l := Label.new()
		hint_l.theme_type_variation = "Body"
		hint_l.add_theme_color_override("font_color", UiKit.GOLD if i > 0 else UiKit.SKY)
		hint_l.text = tr("UI_CONT_HINT_" + cid.to_upper())
		hint_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(name_l)
		col.add_child(hint_l)
		card.add_child(col)
		card.modulate.a = 1.0 if _reveal_still else 0.0
		_reveal_root.add_child(card)
		_reveal_cards[cid] = card


func _update_reveal_ui() -> void:
	if _reveal_layer == null or not is_instance_valid(_reveal_layer) or not is_inside_tree():
		return
	var vp: Vector2 = get_viewport().get_visible_rect().size
	if vp.x < 10.0 or vp.y < 10.0:
		return
	var bsize: Vector2 = _reveal_banner.get_combined_minimum_size()
	_reveal_banner.size = Vector2(minf(vp.x - 32.0, maxf(320.0, bsize.x + 24.0)), bsize.y)
	_reveal_banner.position = Vector2((vp.x - _reveal_banner.size.x) * 0.5, 20.0)
	_reveal_skip_btn.size = _reveal_skip_btn.get_combined_minimum_size()
	_reveal_skip_btn.position = Vector2(vp.x - _reveal_skip_btn.size.x - 24.0, vp.y - _reveal_skip_btn.size.y - 24.0)
	for i: int in range(_reveal_continents.size()):
		var c: Dictionary = _reveal_continents[i]
		var cid: String = String(c["id"])
		if not _reveal_cards.has(cid):
			continue
		var card: PanelContainer = _reveal_cards[cid]
		var stamp: float = REVEAL_STAMPS[mini(i, REVEAL_STAMPS.size() - 1)]
		var alpha: float = 1.0 if _reveal_still else clampf((_reveal_t - stamp) / 0.45, 0.0, 1.0)
		card.visible = alpha > 0.01
		card.modulate.a = alpha
		if not card.visible:
			continue
		var crect: Rect2i = c["rect"]
		var wpos: Vector3 = _continent_world_center(c) + Vector3(0.0, 6.0, 0.0)
		var spos: Vector2 = camera.unproject_position(wpos) if camera != null and not camera.is_position_behind(wpos) else Vector2(vp.x * (0.28 if crect.position.x == 0 else 0.72), vp.y * (0.36 if crect.position.y == 0 else 0.68))
		var cs: Vector2 = card.get_combined_minimum_size()
		card.size = cs
		card.position = Vector2(clampf(spos.x - cs.x * 0.5, 16.0, vp.x - cs.x - 16.0), clampf(spos.y - cs.y * 0.5, 112.0, vp.y - cs.y - 84.0))


# ===== 끝까지 축소했을 때 3D 지도 위의 클릭 가능한 대륙 이름 배지 =====
func jump_to_continent(continent_id: String) -> bool:
	if world == null or world.engine == null or not world.is_continent_world():
		return false
	for c: Dictionary in world.engine.state.get("continents", []):
		if String(c["id"]) == continent_id:
			var wpos: Vector3 = _continent_world_center(c)
			focus_world_pos(wpos, 240.0)
			return true
	return false


func _hide_overview_labels() -> void:
	if _overview_layer != null and is_instance_valid(_overview_layer):
		_overview_layer.visible = false


func _update_overview_labels() -> void:
	if world == null or not world.is_continent_world() or camera == null or distance < OVERVIEW_LABEL_DIST or not is_inside_tree():
		_hide_overview_labels()
		return
	var vp: Vector2 = get_viewport().get_visible_rect().size
	if vp.x < 10.0 or vp.y < 10.0:
		_hide_overview_labels()
		return
	if ui_blocks.is_valid() and bool(ui_blocks.call(vp * 0.5)):
		_hide_overview_labels()
		return
	var continents: Array = world.engine.state.get("continents", [])
	if continents.is_empty():
		_hide_overview_labels()
		return
	if _overview_layer == null or not is_instance_valid(_overview_layer):
		_overview_layer = CanvasLayer.new()
		_overview_layer.name = "ContinentOverviewLabels"
		_overview_layer.layer = 15
		add_child(_overview_layer)
		_overview_root = Control.new()
		_overview_root.set_anchors_preset(Control.PRESET_FULL_RECT)
		_overview_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_overview_root.theme = UiKit.theme()
		_overview_layer.add_child(_overview_root)
	_overview_layer.visible = true
	for c: Dictionary in continents:
		var cid: String = String(c["id"])
		if not _overview_btns.has(cid) or not is_instance_valid(_overview_btns[cid]):
			var b := Button.new()
			b.theme_type_variation = "Tile"
			b.custom_minimum_size = Vector2(110.0, 44.0)
			b.pressed.connect(jump_to_continent.bind(cid))
			_overview_root.add_child(b)
			_overview_btns[cid] = b
		var btn: Button = _overview_btns[cid]
		btn.text = tr(String(c["name"]))
		var wpos: Vector3 = _continent_world_center(c) + Vector3(0.0, 6.0, 0.0)
		if camera.is_position_behind(wpos):
			btn.visible = false
			continue
		btn.visible = true
		var spos: Vector2 = camera.unproject_position(wpos)
		var bs: Vector2 = btn.get_combined_minimum_size()
		btn.size = bs
		btn.position = Vector2(clampf(spos.x - bs.x * 0.5, 16.0, vp.x - bs.x - 16.0), clampf(spos.y - bs.y * 0.5, 84.0, vp.y - bs.y - 96.0))
