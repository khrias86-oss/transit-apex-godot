extends GutTest

# 넓게 흩어진 것을 한 묶음으로 두면, 보이는 거리를 한가운데에서 재어 나머지가 사라진다

func test_scattered_models_are_split_by_place() -> void:
	var at: Array = []
	var tints: Array = []
	for i: int in range(60):
		at.append(Transform3D(Basis.IDENTITY, Vector3(float(i) * 10.0 - 300.0, 0, float(i % 7) * 30.0)))
		tints.append(Color(float(i) / 60.0, 0, 0))
	var n: int = 0
	for lot: Array in ModelPlacer.split(at, tints):
		var box := AABB((lot[0][0] as Transform3D).origin, Vector3.ZERO)
		for i: int in range((lot[0] as Array).size()):
			box = box.expand((lot[0][i] as Transform3D).origin)
			assert_eq(lot[1][i], tints[at.find(lot[0][i])], "색이 제 물건을 따라간다")
			n += 1
		assert_lt(maxf(box.size.x, box.size.z), ModelPlacer.PIECE + 0.1)
	assert_eq(n, 60, "빠지는 것이 없다")


func test_a_small_group_stays_whole() -> void:
	var at: Array = [Transform3D.IDENTITY, Transform3D(Basis.IDENTITY, Vector3(40, 0, 0))]
	assert_eq(ModelPlacer.split(at, []).size(), 1)
