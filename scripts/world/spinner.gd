class_name Spinner
extends Node3D

# 풍차 날개, 풍력 발전기, 대관람차처럼 도는 부분. ModelPlacer가 본체를 놓을 때 함께 붙인다.
# 하나하나를 따로 세우고 마디만 돌린다. 여럿을 묶어 자리표를 매번 다시 보내면 웹에서 메모리가 는다.

const REACH: float = 220.0

var _spin: Dictionary
var _parts: Array = []            # [[마디, 처음 자리], …]
var _a: float = 0.0


static func attach(root: Node3D, id: String, places: Array) -> void:
	# 육지 회전체(MotionModels)와 해상 풍력(HarborProps) 모두 같은 규약으로 붙인다
	var spin_def: Dictionary = MotionModels.SPIN.get(id, HarborProps.SPIN.get(id, {}))
	if spin_def.is_empty() or not ModelLib.names().has(spin_def["part"]):
		return
	var s := Spinner.new()
	s._spin = spin_def
	root.add_child(s)
	for i: int in range(places.size()):
		var node := MeshInstance3D.new()
		node.mesh = ModelLib.mesh(s._spin["part"], 1)
		node.material_override = ModelLib.material()
		node.visibility_range_end = REACH
		var base: Transform3D = (places[i] as Transform3D) * Transform3D(Basis.from_euler(s._spin["tilt"]), s._spin["at"])
		node.transform = base * Transform3D(Basis(Vector3.BACK, float(i) * 1.3), Vector3.ZERO)
		s.add_child(node)
		s._parts.append([node, base, float(i) * 1.3])


func _process(delta: float) -> void:
	var cam: Camera3D = get_viewport().get_camera_3d()
	if cam == null:
		return
	_a = fposmod(_a + float(_spin["rpm"]) / 60.0 * TAU * minf(delta, 0.05), TAU)
	for p: Array in _parts:
		var node: MeshInstance3D = p[0]
		if cam.global_position.distance_squared_to(node.global_position) < REACH * REACH:
			node.transform = (p[1] as Transform3D) * Transform3D(Basis(Vector3.BACK, _a + float(p[2])), Vector3.ZERO)
