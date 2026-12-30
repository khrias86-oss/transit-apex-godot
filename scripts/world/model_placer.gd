class_name ModelPlacer
extends RefCounted

# 같은 모형 여러 개를 거리별 세 단계로 한꺼번에 놓는다. 모형은 미터라서 자리(Transform)에 0.25배가 이미 들어 있어야 한다.

const NEAR: float = 42.0
const MID: float = 130.0
const SPREAD: float = 110.0       # 이보다 넓게 흩어진 묶음은
const PIECE: float = 64.0         # 이만한 칸으로 나눈다


# at: Transform3D 목록, tints: 개체마다의 회사 색(비우면 난수 회색빛)
static func place(root: Node3D, id: String, at: Array, tints: Array = [], far: float = 0.0, shadow: bool = true) -> void:
	if at.is_empty() or not ModelLib.names().has(id):
		return
	Spinner.attach(root, id, at)
	for lot: Array in split(at, tints):
		_place(root, id, lot[0], lot[1], far, shadow)


# 보이는 거리는 묶음의 한가운데에서 잰다. 넓게 흩어진 것을 한 묶음으로 두면 한가운데 근처에서만 보인다
static func split(at: Array, tints: Array) -> Array:
	var box := AABB((at[0] as Transform3D).origin, Vector3.ZERO)
	for t: Transform3D in at:
		box = box.expand(t.origin)
	if maxf(box.size.x, box.size.z) <= SPREAD:
		return [[at, tints]]
	var lots: Dictionary = {}
	for i: int in range(at.size()):
		var p: Vector3 = (at[i] as Transform3D).origin
		var lot: Array = lots.get_or_add(Vector2i(floori(p.x / PIECE), floori(p.z / PIECE)), [[], []])
		lot[0].append(at[i])
		if i < tints.size():
			lot[1].append(tints[i])
	return lots.values()


static func _place(root: Node3D, id: String, at: Array, tints: Array, far: float, shadow: bool) -> void:
	var center := Vector3.ZERO
	for t: Transform3D in at:
		center += t.origin / float(at.size())
	for lod: int in range(3):
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = ModelLib.mesh(id, lod)
		mm.instance_count = at.size()
		for i: int in range(at.size()):
			var t: Transform3D = at[i]
			t.origin -= center
			mm.set_instance_transform(i, t)
			mm.set_instance_color(i, Color.WHITE)
			var c: Color = tints[i] if i < tints.size() else Color(0.62, 0.60, 0.56)
			c.a = float(hash(at[i].origin.round()) % 100) / 100.0
			mm.set_instance_custom_data(i, c)
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		node.position = center
		node.material_override = ModelLib.instanced_material()
		node.visibility_range_begin = [0.0, NEAR, MID][lod]
		node.visibility_range_end = [NEAR, MID, far][lod]
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow and lod < 2 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(node)
		if far > 0.0 and far <= [NEAR, MID, INF][lod]:
			node.visibility_range_end = far
			return
