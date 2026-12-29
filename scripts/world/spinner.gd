class_name Spinner
extends Node3D

# 풍차 날개, 풍력 발전기, 대관람차처럼 도는 부분. ModelPlacer가 본체를 놓을 때 함께 붙인다.

const REACH: float = 260.0

var spin: Dictionary
var at: Array = []
var _mm: MultiMesh
var _a: float = 0.0
var _center := Vector3.ZERO


static func attach(root: Node3D, id: String, places: Array) -> void:
	if not MotionModels.SPIN.has(id) or not ModelLib.names().has(MotionModels.SPIN[id]["part"]):
		return
	var s := Spinner.new()
	s.spin = MotionModels.SPIN[id]
	s.at = places.duplicate()
	root.add_child(s)


func _ready() -> void:
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_colors = true
	_mm.use_custom_data = true
	_mm.mesh = ModelLib.mesh(spin["part"], 1)
	_mm.instance_count = at.size()
	for i: int in range(at.size()):
		_mm.set_instance_color(i, Color.WHITE)
		_mm.set_instance_custom_data(i, Color(0.62, 0.60, 0.56, 0.4))
		_center += (at[i] as Transform3D).origin / float(at.size())
	var node := MultiMeshInstance3D.new()
	node.multimesh = _mm
	node.material_override = ModelLib.instanced_material()
	add_child(node)
	_turn()


func _turn() -> void:
	for i: int in range(at.size()):
		var t: Transform3D = at[i]
		var local := Transform3D(Basis.from_euler(spin["tilt"]) * Basis(Vector3.BACK, _a + float(i) * 1.3), spin["at"])
		_mm.set_instance_transform(i, t * local)


func _process(delta: float) -> void:
	var cam: Camera3D = get_viewport().get_camera_3d()
	if cam == null or cam.global_position.distance_to(global_transform * _center) > REACH:
		return
	_a = fposmod(_a + float(spin["rpm"]) / 60.0 * TAU * minf(delta, 0.05), TAU)
	_turn()
