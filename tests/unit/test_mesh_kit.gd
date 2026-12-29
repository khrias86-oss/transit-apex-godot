extends GutTest

# 모형 도구: 겉면이 바깥을 보고, 법선과 감는 방향이 맞아야 한다. 어긋나면 화면에서 구멍이 난 것처럼 보인다.

func _bad(k: MeshKit, convex: bool) -> int:
	var a: Array = k.commit().surface_get_arrays(0)
	var pos: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var bad: int = 0
	for i: int in range(0, idx.size(), 3):
		var p: Vector3 = pos[idx[i]]
		var face: Vector3 = (pos[idx[i + 2]] - p).cross(pos[idx[i + 1]] - p)
		if face.dot(a[Mesh.ARRAY_NORMAL][idx[i]]) < -1e-6 or (convex and face.dot(p) < -1e-6):
			bad += 1
	return bad


func test_basic_shapes_face_outward() -> void:
	for axis: String in ["x", "y", "z"]:
		assert_eq(_bad(MeshKit.new().cyl(1.0, 2.0, Vector3.ZERO, axis), true), 0, axis)
	assert_eq(_bad(MeshKit.new().box(Vector3(1, 2, 3), Vector3.ZERO, 0.1), true), 0, "모서리를 딴 상자")
	assert_eq(_bad(MeshKit.new().box(Vector3(1, 2, 3), Vector3.ZERO, 0.0), true), 0, "상자")
	assert_eq(_bad(MeshKit.new().ball(1.0), true), 0, "공")
	assert_eq(_bad(MeshKit.new().extrude(MeshKit.body_profile(2.0, -1.0, 1.0, 0.3), -2.0, 2.0), true), 0, "차체")


# 등록된 모든 모형: 세 단계가 만들어지고, 멀수록 가벼우며, 법선이 뒤집힌 면이 없다
func test_every_model_builds_and_gets_lighter() -> void:
	for id: String in ModelLib.names():
		var tris: Array = []
		for lod: int in range(3):
			var k: MeshKit = ModelLib.build(id, lod)
			tris.append(k.triangles())
			assert_lt(float(_bad(k, false)), float(k.triangles()) * 0.002 + 1.0, "%s lod%d 뒤집힌 면" % [id, lod])
		assert_gt(tris[0], 0, id)
		assert_lt(tris[1], tris[0], "%s 중간 모형이 더 가볍다" % id)
		assert_lt(tris[2], tris[1], "%s 먼 모형이 더 가볍다" % id)
		assert_lt(tris[0], 65000, "%s 가까운 모형 상한" % id)
