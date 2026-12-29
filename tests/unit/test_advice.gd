extends GutTest

# 조언: 때가 되면 한 번만, 너무 자주 말하지 않는다


func test_advice_waits_for_its_moment_and_is_said_once() -> void:
	var eng: TycoonEngine = WorldFixture.flat_world([Vector2i(5, 5), Vector2i(20, 5)], [], 1, 0, 900000)
	assert_true(Advice.pick(eng, {}, 0).is_empty(), "첫 달부터 말을 걸지 않는다")
	eng.state["tick"] = 300 * 8
	var a: Dictionary = Advice.pick(eng, {}, 0)
	assert_eq(a["id"], "lab")
	assert_true(Advice.pick(eng, {"tip_lab": true}, 0).is_empty())
	assert_true(Advice.pick(eng, {}, 6).is_empty(), "방금 말했으면 기다린다")
	for x: Dictionary in Advice.LIST:
		assert_true(Cast.PEOPLE.has(x["who"]))
		assert_typeof(Advice._due(eng, x["id"]), TYPE_BOOL)
