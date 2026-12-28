class_name Quality
extends RefCounted

# 화면 배율(1 UI 단위 = 1pt)과 그래픽 품질 세 단계.

# --ui-scale=3 처럼 주면 다른 기기의 배율을 흉내 낸다(스크린샷 검사용).
static func screen_scale() -> float:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--ui-scale="):
			return float(a.trim_prefix("--ui-scale="))
	return maxf(1.0, DisplayServer.screen_get_scale())


static func apply_scale(win: Window) -> void:
	var px := Vector2(win.size)
	if px.x < 10.0 or px.y < 10.0:
		return
	# 기기 배율을 그대로 쓰되, 태블릿·큰 창에서는 짧은 변이 700pt를 넘지 않게 키우고 작은 창에서는 340pt 아래로 줄지 않게 한다
	var short_side: float = minf(px.x, px.y)
	var factor: float = clampf(screen_scale(), short_side / 700.0, short_side / 340.0)
	win.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	win.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	win.content_scale_size = Vector2i((px / factor).round())


static func default_level() -> int:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--quality="):
			return int(a.trim_prefix("--quality="))
	return 0 if OS.has_feature("web") else (1 if OS.has_feature("mobile") else 2)


static func apply(main: Node3D, level: int) -> void:
	var vp: Viewport = main.get_viewport()
	var env: Environment = (main.get_node("WorldEnvironment") as WorldEnvironment).environment
	var sun: DirectionalLight3D = main.get_node("SunLight")
	var rich: bool = RenderingServer.get_current_rendering_method() == "forward_plus" and level == 2
	# 웹 렌더러는 톤매핑 뒤 결과가 더 밝다
	env.tonemap_exposure = 0.84 if RenderingServer.get_current_rendering_method() == "gl_compatibility" else 1.05
	env.ssr_enabled = rich
	env.ssao_enabled = rich
	env.ssil_enabled = false
	env.volumetric_fog_enabled = rich
	env.fog_density = 0.0006
	(main.get_node("WorldReflectionProbe") as ReflectionProbe).visible = rich
	env.glow_enabled = level > 0
	vp.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][level]
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	var pixels: float = float(main.get_window().size.x * main.get_window().size.y)
	# 3D만 낮은 해상도로 그린다. 낮음 약 90만, 보통 약 220만 화소
	vp.scaling_3d_scale = clampf(sqrt([900000.0, 2200000.0, 1.0e9][level] / maxf(1.0, pixels)), 0.4, 1.0)
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL if level == 0 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = [70.0, 100.0, 150.0][level]
	RenderingServer.directional_shadow_atlas_set_size([1024, 2048, 4096][level], true)
	(main.get_node("WorldBuilder3D") as WorldBuilder3D).set_detail(level)
