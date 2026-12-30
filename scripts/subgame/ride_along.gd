class_name RideAlong
extends Node

# 함께 타기: 기차, 버스, 트럭, 배, 비행기, 우주 차량 어느 것이든 따라가며 본다. 보기만 하고 차는 제 갈 길을 간다.
# 화면은 네 가지: 뒤에서 따라가기, 운전석, 창가, 멀리서 보기

const VIEWS: Array = ["CHASE", "FRONT", "WINDOW", "WIDE"]

var vehicle_id: String = ""
var view: int = 0
var fleet: FleetView
var world: WorldBuilder3D
var camera: Camera3D
var _at := Vector3.ZERO
var _fwd := Vector3.FORWARD
var _up := Vector3.UP
var _fresh: bool = true
var _turn: float = 0.0           # 손가락으로 돌려 본 각도
var _lift: float = 0.0
var _grab: bool = false


func start(id: String) -> void:
	vehicle_id = id
	_fresh = true
	_turn = 0.0
	_lift = 0.0


func stop() -> void:
	vehicle_id = ""
	if camera != null:
		camera.fov = CabDriving3D.VIEW_ANGLE


func active() -> bool:
	return vehicle_id != ""


func next_view() -> void:
	view = (view + 1) % VIEWS.size()
	_turn = 0.0
	_lift = 0.0
	_fresh = true


# 화면을 끌면 둘러본다
func _unhandled_input(e: InputEvent) -> void:
	if not active():
		return
	var by := Vector2.ZERO
	if e is InputEventScreenDrag:
		by = e.relative
	elif e is InputEventMouseMotion and (e.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0 and not DisplayServer.is_touchscreen_available():
		by = e.relative
	else:
		return
	var wide: float = maxf(1.0, get_viewport().get_visible_rect().size.x)
	_turn = wrapf(_turn - by.x / wide * 3.6, -PI, PI)
	_lift = clampf(_lift + by.y / wide * 2.0, -0.35, 0.9)


func _process(delta: float) -> void:
	if not active() or fleet == null or camera == null:
		return
	var pose: Array = fleet.pose_of(vehicle_id)
	if pose.is_empty():
		return
	var at: Vector3 = pose[0]
	var fwd: Vector3 = pose[1]
	var len: float = pose[3]
	var tall: float = pose[4]
	if _fresh or _at.distance_to(at) > 20.0:
		_at = at
		_fwd = fwd
		_up = pose[2]
	# 자리는 그대로 따르고, 바라보는 쪽만 부드럽게 돌린다. 그래야 굽은 길에서 화면이 튀지 않는다
	_at = at
	_fwd = _fwd.slerp(fwd, clampf(delta * (7.0 if view == 1 else 3.2), 0.0, 1.0)).normalized() if _fwd.dot(fwd) > -0.98 else (_fwd + _fwd.cross(Vector3.UP) * 0.06).normalized()
	_up = _up.lerp(pose[2], clampf(delta * 4.0, 0.0, 1.0)).normalized()
	var flat := Vector3(_fwd.x, 0, _fwd.z).normalized()
	var side: Vector3 = flat.cross(Vector3.UP)
	var eye: Vector3
	var look: Vector3
	var up := Vector3.UP
	var room: Vector2 = get_viewport().get_visible_rect().size
	var fov: float = clampf(rad_to_deg(2.0 * atan(tan(deg_to_rad(27.0)) * room.y / maxf(1.0, room.x))), 50.0, 84.0)
	match view:
		0:
			var back: float = 3.2 + len * 1.15
			var dir: Vector3 = (-flat).rotated(Vector3.UP, _turn)
			eye = _at + dir * back + Vector3(0, tall + back * (0.30 + _lift), 0)
			look = _at + flat * len * 0.4 + Vector3(0, tall * 0.7, 0)
		1:
			up = _up
			eye = _at + _fwd * (len * 0.5 + 0.12) + Vector3(0, tall * 0.72, 0)
			look = eye + _fwd.rotated(Vector3.UP, _turn) * 10.0 + Vector3(0, -0.7 - _lift * 6.0, 0)
		2:
			up = _up
			eye = _at + side * (0.34 + len * 0.02) + Vector3(0, tall * 0.8, 0)
			look = eye + (side + flat * 0.55).normalized().rotated(Vector3.UP, _turn) * 10.0 + Vector3(0, -0.9 - _lift * 6.0, 0)
		_:
			var dir: Vector3 = Vector3(0.62, 0, 0.78).rotated(Vector3.UP, _turn)
			eye = _at + dir * (20.0 + len) + Vector3(0, 11.0 + _lift * 24.0, 0)
			look = _at
	# 땅속으로 들어가지 않는다
	if view == 0 or view == 3:
		eye.y = maxf(eye.y, world.sample_height(eye.x, eye.z) + 0.8)
	var want := Transform3D(Basis.IDENTITY, eye).looking_at(look, up)
	if _fresh or camera.global_position.distance_to(eye) > 30.0:
		camera.global_transform = want
	else:
		var k: float = 1.0 if view == 1 or view == 2 else clampf(delta * 9.0, 0.0, 1.0)
		camera.global_transform = Transform3D(camera.global_basis.orthonormalized().slerp(want.basis, k), camera.global_position.lerp(eye, k))
	camera.fov = fov
	_fresh = false
