extends GutTest

# Independent GUT tests for Save/Load persistence (preserving any pre-existing user save)
# and precision A -> WP -> B routing strategies (balanced, direct, flat, manual).

var _had_existing_save: bool = false
var _backup_save_text: String = ""


func before_each() -> void:
	_had_existing_save = FileAccess.file_exists(TycoonEngine.SAVE_PATH)
	_backup_save_text = ""
	if _had_existing_save:
		var rf: FileAccess = FileAccess.open(TycoonEngine.SAVE_PATH, FileAccess.READ)
		if rf:
			_backup_save_text = rf.get_as_text()
			rf.close()


func after_each() -> void:
	if _had_existing_save:
		var wf: FileAccess = FileAccess.open(TycoonEngine.SAVE_PATH, FileAccess.WRITE)
		if wf:
			wf.store_string(_backup_save_text)
			wf.close()
	elif FileAccess.file_exists(TycoonEngine.SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TycoonEngine.SAVE_PATH))


func test_save_and_load_roundtrip_restores_delivered_cargo() -> void:
	var fx: Dictionary = WorldFixture.create_connected_rail_world()
	var eng: TycoonEngine = fx["engine"]
	for _i: int in range(240):
		eng.step_tick()
	var delivered_before: int = int(eng.get_player()["lifetime_delivered"])
	assert_gt(delivered_before, 0, "Should have delivered cargo before saving")

	var sv: Dictionary = eng.save_to_file()
	assert_true(bool(sv["ok"]), "Saving game should succeed")

	eng.new_game({"seed": 99999})
	assert_eq(int(eng.get_player()["lifetime_delivered"]), 0, "Fresh game should reset delivered count")

	var ld: Dictionary = eng.load_from_file()
	assert_true(bool(ld["ok"]), "Loading saved game should succeed")
	assert_eq(int(eng.get_player()["lifetime_delivered"]), delivered_before, "Loaded state must match saved delivered count")


func test_auto_direct_and_flat_routing_strategies_find_valid_paths() -> void:
	var fx: Dictionary = WorldFixture.create_connected_rail_world()
	var eng: TycoonEngine = fx["engine"]
	var s0: Vector2i = fx["s0"]
	var t2: Dictionary = eng.state["towns"][2]
	var s2: Vector2i = eng._find_free_adj(Vector2i(int(t2["x"]), int(t2["y"])))

	var p_auto: Dictionary = eng.preview_path("rail", s0, s2, "player", "balanced")
	var p_dir: Dictionary = eng.preview_path("rail", s0, s2, "player", "direct")
	var p_flat: Dictionary = eng.preview_path("rail", s0, s2, "player", "flat")
	assert_true(bool(p_auto["valid"]), "Balanced (auto) routing strategy must succeed")
	assert_true(bool(p_dir["valid"]), "Direct routing strategy must succeed")
	assert_true(bool(p_flat["valid"]), "Flat routing strategy must succeed")


func test_multi_waypoint_chain_passes_through_selected_waypoint_and_builds() -> void:
	var eng: TycoonEngine = WorldFixture.create_ipo_ready_world()
	var t0: Dictionary = eng.state["towns"][0]
	var t2: Dictionary = eng.state["towns"][2]
	var s0: Vector2i = eng._find_free_adj(Vector2i(int(t0["x"]), int(t0["y"])))
	var s2: Vector2i = eng._find_free_adj(Vector2i(int(t2["x"]), int(t2["y"])))
	var p_auto: Dictionary = eng.preview_path("rail", s0, s2, "player", "balanced")
	assert_true(bool(p_auto["valid"]), "Base auto path should be valid")

	var tiles: Array = p_auto["tiles"]
	var mid_wp: Vector2i = tiles[tiles.size() / 2]
	var p_chain: Dictionary = eng.preview_path_chain("rail", [s0, mid_wp, s2], "player", "balanced")
	assert_true(bool(p_chain["valid"]), "Multi-waypoint chain A->WP->B must be valid")
	assert_has(p_chain["tiles"], mid_wp, "Multi-waypoint path must pass through the requested waypoint")

	var build_res: Dictionary = eng.dispatch({"type": "BUILD_PATH", "mode": "rail", "waypoints": [s0, mid_wp, s2], "strategy": "balanced"})
	assert_true(bool(build_res["ok"]), "Waypoint-chained BUILD_PATH dispatch should succeed: %s" % String(build_res["message"]))


func test_manual_strategy_succeeds_on_clear_adjacent_tiles() -> void:
	var eng: TycoonEngine = WorldFixture.create_era3_world()
	var t0: Dictionary = eng.state["towns"][0]
	var s0: Vector2i = eng._find_free_adj(Vector2i(int(t0["x"]), int(t0["y"])))
	var adj: Vector2i = WorldFixture.find_clear_buildable_neighbor(eng, s0, "rail")
	assert_ne(adj, Vector2i(-1, -1), "Fixture must find a clear buildable adjacent tile next to s0")

	var p_man: Dictionary = eng.preview_path("rail", s0, adj, "player", "manual")
	assert_true(bool(p_man["valid"]), "Manual strategy must succeed on adjacent clear tiles: %s" % String(p_man.get("reason", "")))
	var expected: Array[Vector2i] = [s0, adj]
	assert_eq(p_man["tiles"], expected, "Manual segment should contain exact orthogonal tiles with zero detour")


func test_manual_strategy_rejects_city_obstacle_with_reason() -> void:
	var eng: TycoonEngine = WorldFixture.create_era3_world()
	var t0: Dictionary = eng.state["towns"][0]
	var city_tile := Vector2i(int(t0["x"]), int(t0["y"]))
	var s0: Vector2i = eng._find_free_adj(city_tile)

	var p_blocked: Dictionary = eng.preview_path("rail", s0, city_tile, "player", "manual")
	assert_false(bool(p_blocked["valid"]), "Manual strategy must reject building onto a city center tile")
	assert_ne(String(p_blocked.get("reason", "")), "", "Rejected manual path must provide a human-readable reason")
