extends GutTest

# 손가락이 아직 닿아 있다고 아는 순간에 눌린 갈래 단추도 창을 바꿔야 한다


func test_tab_changes_even_while_finger_is_down() -> void:
	var hud := HudController.new()
	add_child_autofree(hud)
	var eng: TycoonEngine = WorldFixture.flat_world([Vector2i(3, 9), Vector2i(23, 9)], [], 3)
	hud.bind_engine(eng)
	for t: Array in [["company", "co_page", "money"], ["build", "build_page", "stop"]]:
		hud.toggle_panel(t[0])
		hud._panel_scroll._id = 7
		hud.pick_page(t[1], t[2])
		hud._panel_scroll._id = -1
		await wait_process_frames(2)
		var on: Array = hud._panel_body.find_children("Tab_" + String(t[2]) + "*", "Button", true, false).filter(func(b: Button) -> bool: return not b.is_queued_for_deletion())
		assert_eq(on.size(), 1)
		if on.size() == 1:
			assert_eq(String(on[0].theme_type_variation), "TabOn", t[2])
