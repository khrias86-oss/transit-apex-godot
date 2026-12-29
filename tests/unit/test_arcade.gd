extends GutTest

# 미니게임: 풀 수 있는 판이 나오고, 경험은 새 단계에서만 준다


func before_each() -> void:
	Career.path = "user://career_gut.save"
	Career.d = Career.FRESH.duplicate(true)


func _game(id: String) -> ArcadeGame:
	var g: ArcadeGame = ArcadeGame.make(id)
	add_child_autofree(g)
	g.set_anchors_preset(Control.PRESET_TOP_LEFT)
	g.size = Vector2(1000, 700)
	return g


func test_switch_puzzle_always_has_a_solution() -> void:
	var g: ArcadeSwitch = _game("switch")
	for _k: int in range(25):
		# 시작 칸부터 깊이 우선으로 모든 돌림을 시험해 길이 있는지 본다
		var open: Array = [[Vector2i(0, g.row_a), 2, []]]
		var ok: bool = false
		var tries: int = 0
		while not open.is_empty() and tries < 200000:
			tries += 1
			var n: Array = open.pop_back()
			var at: Vector2i = n[0]
			if at.x == g.w and at.y == g.row_b:
				ok = true
				break
			if at.x < 0 or at.y < 0 or at.x >= g.w or at.y >= g.h or (n[2] as Array).has(at):
				continue
			var bits: int = g.cells[at.y * g.w + at.x]
			var straight: bool = bits in [5, 10, 15]
			for go: int in ([(int(n[1]) + 2) % 4] if straight else [(int(n[1]) + 1) % 4, (int(n[1]) + 3) % 4]):
				open.append([at + g.DIRS[go], (go + 2) % 4, (n[2] as Array) + [at]])
		assert_true(ok, "판 %d" % g.level)
		g._deal()


func test_loading_counts_cells_and_refuses_overlap() -> void:
	var g: ArcadeLoad = _game("load")
	g.piece = [[0, 0], [1, 0]]
	g.at = Vector2i(0, 0)
	var spot: Vector2 = g._origin() + Vector2(1.0, 0.5) * g._cell()
	g.tap(spot)
	assert_eq(g.score, 2)
	g.piece = [[0, 0], [1, 0]]
	g.tap(spot)
	assert_eq(g.score, 2, "겹쳐 놓을 수 없다")


func test_crossing_trains_crash_and_held_trains_wait() -> void:
	var g: ArcadeCross = _game("cross")
	g.wait = 999.0
	g.trains = [{"lane": 0, "s": 300.0, "v": 0.0, "stop": true, "cars": 2, "col": "#ffffff", "top": 100.0}]
	for _i: int in range(60):
		g._process(0.05)
	assert_almost_eq(float(g.trains[0]["s"]), 300.0, 0.5, "세운 열차는 그대로 있다")
	var cross: float = g._lane(2)[0].x + 60.0
	g.trains[0]["s"] = cross + 10.0
	g.trains.append({"lane": 2, "s": g._lane(2)[0].y - g._lane(0)[0].y + 5.0, "v": 0.0, "stop": true, "cars": 2, "col": "#ffffff", "top": 100.0})
	g._process(0.05)
	assert_ne(g.boom, Vector2.INF, "엇갈린 선로에서 겹치면 충돌이다")


func test_experience_only_for_new_tiers() -> void:
	var a: Dictionary = Career.finish_arcade("switch", 8, [3, 7, 12])
	assert_eq(int(a["xp"]), 60)
	assert_eq(int(Career.finish_arcade("switch", 8, [3, 7, 12])["xp"]), 0)
	assert_eq(int(Career.finish_arcade("switch", 13, [3, 7, 12])["xp"]), 60)
