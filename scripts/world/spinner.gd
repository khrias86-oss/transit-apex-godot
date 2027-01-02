class_name Spinner
extends Node3D

# 풍차 날개, 풍력 발전기, 대관람차처럼 도는 부분. ModelPlacer가 본체를 놓을 때 함께 붙인다.
# 하나하나를 따로 세우고 마디만 돌린다. 여럿을 묶어 자리표를 매번 다시 보내면 웹에서 메모리가 는다.
# 카메라에서 먼 묶음은 구 경계(center + radius)로 한 번에 걸러 휴면 상태로 두고, 움직임 줄이기 설정을 따른다.

const REACH: float = 220.0
const SLEEP_CHECK_INTERVAL: float = 0.25   # 휴면 중에는 0.25초마다 한 번만 거리를 다시 본다

var _spin: Dictionary
var _parts: Array = []            # [[마디, 처음 자리, 위상], …]
var _a: float = 0.0
var _center: Vector3 = Vector3.ZERO
var _radius: float = 0.0
var _sleeping: bool = false
var _sleep_t: float = 0.0
var debug_eye: Vector3 = Vector3.INF       # 헤드리스 시험용 카메라 위치 덮어쓰기
var last_rotated_count: int = 0            # 직전 갱신에서 실제로 돌린 부품 수


static func attach(root: Node3D, id: String, places: Array) -> void:
	# 육지 회전체(MotionModels)와 해상 풍력(HarborProps) 모두 같은 규약으로 붙인다
	var spin_def: Dictionary = MotionModels.SPIN.get(id, HarborProps.SPIN.get(id, {}))
	if spin_def.is_empty() or not ModelLib.names().has(spin_def["part"]):
		return
	var s := Spinner.new()
	s._spin = spin_def
	root.add_child(s)
	var sum := Vector3.ZERO
	for i: int in range(places.size()):
		var node := MeshInstance3D.new()
		node.mesh = ModelLib.mesh(s._spin["part"], 1)
		node.material_override = ModelLib.material()
		node.visibility_range_end = REACH
		var base: Transform3D = (places[i] as Transform3D) * Transform3D(Basis.from_euler(s._spin["tilt"]), s._spin["at"])
		node.transform = base * Transform3D(Basis(Vector3.BACK, float(i) * 1.3), Vector3.ZERO)
		s.add_child(node)
		s._parts.append([node, base, float(i) * 1.3])
		sum += base.origin
	if not s._parts.is_empty():
		s._center = sum / float(s._parts.size())
		var max_r2: float = 0.0
		for p: Array in s._parts:
			max_r2 = maxf(max_r2, ((p[1] as Transform3D).origin - s._center).length_squared())
		s._radius = sqrt(max_r2)


func is_sleeping() -> bool:
	return _sleeping


func _process(delta: float) -> void:
	step_spin(delta)


# 현재 카메라(또는 debug_eye) 거리와 움직임 줄이기 설정을 보고 가까운 부품만 돌린다.
func step_spin(delta: float) -> int:
	last_rotated_count = 0
	if _parts.is_empty() or _spin.is_empty() or not is_visible_in_tree():
		_sleeping = true
		return 0
	if bool(Options.read("still")):
		_sleeping = true
		return 0
	if _sleeping:
		_sleep_t -= delta
		if _sleep_t > 0.0:
			return 0
		_sleep_t = SLEEP_CHECK_INTERVAL
	var eye: Vector3 = debug_eye
	if not eye.is_finite():
		var vp: Viewport = get_viewport()
		var cam: Camera3D = vp.get_camera_3d() if vp != null else null
		if cam == null:
			return 0
		eye = cam.global_position
	# 묶음 전체가 가시 반경 밖이면 개별 부품을 훑지 않고 바로 휴면한다
	var world_center: Vector3 = to_global(_center)
	var group_reach: float = REACH + _radius
	if eye.distance_squared_to(world_center) > group_reach * group_reach:
		_sleeping = true
		_sleep_t = SLEEP_CHECK_INTERVAL
		return 0
	_sleeping = false
	_a = fposmod(_a + float(_spin["rpm"]) / 60.0 * TAU * minf(delta, 0.05), TAU)
	var reach_sq: float = REACH * REACH
	var rotated: int = 0
	for p: Array in _parts:
		var node: MeshInstance3D = p[0]
		if not is_instance_valid(node) or not node.visible:
			continue
		var base: Transform3D = p[1]
		if eye.distance_squared_to(to_global(base.origin)) < reach_sq:
			node.transform = base * Transform3D(Basis(Vector3.BACK, _a + float(p[2])), Vector3.ZERO)
			rotated += 1
	last_rotated_count = rotated
	return rotated
