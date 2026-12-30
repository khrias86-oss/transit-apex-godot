extends GutTest

# 크게 도는 선로가 건물 터를 밟으면 안 된다. 이름만 있고 모형이 없는 것도 잡아낸다

func _path() -> Array:
	var out: Array = []
	for x: int in range(9):
		out.append(Vector2(x, 0))
	for y: int in range(1, 9):
		out.append(Vector2(8, y))
	return out


func _touches(lp: LanePath, solid: Callable) -> int:
	var n: int = 0
	for p: Vector3 in lp.pos:
		if LanePath._on_solid(Vector2(p.x, p.z), solid):
			n += 1
	return n


func test_track_bends_around_buildings() -> void:
	var flat := func(x: float, y: float) -> Vector3: return Vector3(x, 0, y)
	var h := PackedFloat32Array()
	h.resize(17)
	var solid := func(c: Vector2i) -> bool: return c == Vector2i(7, 1) or c == Vector2i(6, 1)
	var free: LanePath = LanePath.build(_path(), h, flat, 2.6)
	assert_gt(_touches(free, solid), 0, "막지 않으면 터를 밟는 모양이어야 시험이 뜻이 있다")
	var safe: LanePath = LanePath.build(_path(), h, flat, 2.6, PackedByteArray(), 0, solid)
	assert_eq(_touches(safe, solid), 0)
	assert_almost_eq(safe.length, free.length, 2.0)


func test_every_named_model_exists() -> void:
	var known: Array = ModelLib.names()
	var ids: Array = RoadView.PROPS.map(func(p: Array) -> String: return p[0]) + ["catenary_mast", "catenary_portal", "platform_seg", "palm_a"]
	for id: String in ids:
		assert_true(known.has(id), "%s 모형이 없다" % id)
