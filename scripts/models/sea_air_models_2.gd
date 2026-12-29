extends RefCounted

# 선박(수소 자율운항선, 여객선 2종)과 항공기(5종) 모형 구현 파일.
# names()와 build()는 scripts/models/sea_air_models.gd 에 모여 있다.


# ==============================================================================
# 5. ship_2035_h2 — 2035년 매끈한 수소 자율운항선 (180m, X-bow + 윙세일 + LH2 탱크)
# ==============================================================================
static func ship_2035_h2(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var L: float = 180.0
	var B: float = 25.0
	var fb: float = 8.4
	var bow_sh: float = 2.4
	var stn_sh: float = 0.5
	var bow_rake: float = 10.0

	var hull: Dictionary = SeaAirModels._build_hull(k, {
		"length": L, "beam": B, "draft": -1.5, "freeboard": fb,
		"bow_sheer": bow_sh, "stern_sheer": stn_sh, "bow_rake": bow_rake,
		"bow_flare": 0.20, "stern_fullness": 0.64, "transom": true, "mid_full": 3.0,
		"x_bow": true, "camber": 0.35, "hull_color": Color("#eef1f4"),
		"hull_rough": 0.24, "hull_metal": 0.14, "hull_grime": 0.16,
		"antifoul_color": Color("#1c4d5e"), "boot_color": Color("#14222c"),
		"wl_grime": 0.35, "boot_grime": 0.38, "deck_wood": false, "deck_color": Color("#2a3540"),
		"deck_grime": 0.14, "bulwark_h": 0.0,
	})

	# 양측 유선형 회사 색 리본 & 시안색 자율운항 LED 라인 (선수 끝을 뚫고 나오지 않게 u>=0.08부터)
	if lod < 2:
		var us: Array[float] = hull["us"]
		for side: float in [-1.0, 1.0]:
			var pts_a: Array = []
			var pts_led: Array = []
			for i: int in range(us.size()):
				var u: float = us[i]
				if u < 0.08 or u > 0.94:
					continue
				var yd: float = SeaAirModels._hull_sheer_y(u, fb, bow_sh, stn_sh)
				var z: float = SeaAirModels._hull_station_z(u, 0.80, L, bow_rake, true)
				var hw: float = SeaAirModels._hull_half_width(u, 0.80, B * 0.5, 3.0, 0.20, 0.64, true, true)
				pts_a.append(Vector3(side * (hw + 0.06), yd - 1.4, z))
				if u >= 0.10 and u <= 0.44:
					pts_led.append(Vector3(side * (hw + 0.10), yd - 0.52, z))
			k.livery(1, 0.22, 0.18, 0.10)
			SeaAirModels._pipe(k, pts_a, 0.34, 8 if lod == 0 else 5)
			k.glow(Color("#1ee8ff"), 0.44, false)
			SeaAirModels._pipe(k, pts_led, 0.11, 6 if lod == 0 else 4)

	# 밀폐형 공기역학 화물창 지붕 + 태양광 패널 배열
	k.paint(Color("#dde4ea"), 0.28, 0.15, 0.12)
	if lod >= 2:
		k.box(Vector3(20.0, 2.8, 98.0), Vector3(0.0, fb + 1.5, -7.0), 0.0)
	else:
		k.extrude(MeshKit.arch_profile(20.8, fb + 0.15, fb + 1.85, fb + 3.25, 10 if lod == 0 else 6), -56.0, 42.0, 0.55, [
			[-62.0, 0.55, 0.65, 2.2], [-54.0, 0.98, 1.0, 0.0],
			[38.0, 1.0, 1.0, 0.0], [44.0, 0.92, 0.85, 0.3],
		])
		# 태양광 어레이 & 알루미늄 지지 프레임
		for iz: int in range(6):
			var pz: float = -44.0 + float(iz) * 15.5
			for s: float in [-1.0, 1.0]:
				k.at(Vector3(s * 5.2, fb + 2.95, pz), Vector3(0.0, 0.0, -s * 0.14))
				k.paint(Color("#122642"), 0.12, 0.45, 0.05)
				k.box(Vector3(6.8, 0.12, 12.2), Vector3.ZERO, 0.02)
				if lod == 0:
					k.bright_steel()
					for rx: float in [-3.4, -1.15, 1.15, 3.4]:
						k.box(Vector3(0.10, 0.16, 12.3), Vector3(rx, 0.02, 0.0), 0.01)
					for rz: float in [-6.1, -2.0, 2.0, 6.1]:
						k.box(Vector3(6.9, 0.16, 0.10), Vector3(0.0, 0.02, rz), 0.01)
		k.home()

	# 3기의 대형 리지드 윙세일(유압 회전 기단 + 익형 loft + 리브 링)
	var sail_zs: Array[float] = [-38.0, -2.0, 34.0]
	for s_idx: int in range(sail_zs.size()):
		var sz: float = sail_zs[s_idx]
		var s_base_y: float = fb + 3.2
		var sail_h: float = 28.0 if s_idx == 1 else 25.5
		if lod < 2:
			k.steel()
			k.cyl(1.55, 2.2, Vector3(0.0, s_base_y + 1.1, sz), "y", 16 if lod == 0 else 8, 0.12)
			if lod == 0:
				k.paint(Color("#2d3946"), 0.35, 0.55, 0.15)
				k.cyl(2.15, 0.65, Vector3(0.0, s_base_y + 0.35, sz), "y", 18, 0.08)
				for a_idx: int in range(6):
					var aa: float = TAU * float(a_idx) / 6.0
					k.bright_steel()
					SeaAirModels._pipe(k, [
						Vector3(cos(aa) * 1.9, s_base_y + 0.4, sz + sin(aa) * 1.9),
						Vector3(cos(aa) * 1.25, s_base_y + 2.35, sz + sin(aa) * 1.25),
					], 0.13, 6)
		var rings: Array = []
		var n_h: int = 8 if lod == 0 else (3 if lod == 1 else 1)
		var ang_y: float = 0.28
		var ca: float = cos(ang_y)
		var sa: float = sin(ang_y)
		var foil_u: Array = [
			Vector2(0.0, -0.50), Vector2(0.075, -0.35), Vector2(0.095, -0.10),
			Vector2(0.072, 0.22), Vector2(0.024, 0.50),
			Vector2(-0.024, 0.50), Vector2(-0.072, 0.22), Vector2(-0.095, -0.10),
			Vector2(-0.075, -0.35),
		] if lod < 2 else [
			Vector2(0.0, -0.50), Vector2(0.09, -0.05), Vector2(0.02, 0.50),
			Vector2(-0.02, 0.50), Vector2(-0.09, -0.05),
		]
		for hi: int in range(n_h + 1):
			var frac: float = float(hi) / float(n_h)
			var chord: float = lerpf(8.8, 5.4, frac * frac)
			var yy: float = s_base_y + 2.0 + frac * sail_h
			var ring: Array = []
			for pt: Vector2 in foil_u:
				var lx: float = pt.x * chord
				var lz: float = pt.y * chord
				ring.append(Vector3(lx * ca - lz * sa, yy, sz + lx * sa + lz * ca))
			rings.append(ring)
		k.paint(Color("#f4f7fa"), 0.22, 0.08, 0.08)
		k.loft(rings, true, true, true, 0.85)
		if lod < 2:
			k.livery(1, 0.24, 0.12, 0.08)
			SeaAirModels._pipe(k, [
				Vector3(0.50 * 8.8 * sa, s_base_y + 2.2, sz - 0.50 * 8.8 * ca),
				Vector3(0.50 * 5.4 * sa, s_base_y + 2.0 + sail_h - 0.2, sz - 0.50 * 5.4 * ca),
			], 0.28, 6)
			if lod == 0:
				# 윙세일 세그먼트 경계 리브 + 끝단 시안 상태등
				k.paint(Color("#c4d0dc"), 0.30, 0.35, 0.10)
				for frac_r: float in [0.32, 0.66]:
					var ch_r: float = lerpf(8.8, 5.4, frac_r * frac_r)
					var yr: float = s_base_y + 2.0 + frac_r * sail_h
					k.at(Vector3(0.0, yr, sz), Vector3(0.0, -ang_y, 0.0))
					k.box(Vector3(ch_r * 0.21, 0.22, ch_r * 0.96), Vector3.ZERO, 0.04)
				k.home()
				k.glow(Color("#1ee8ff"), 0.42, false)
				k.ball(0.28, Vector3(0.0, s_base_y + 2.2 + sail_h, sz), 8)

	# 후방 극저온 액화수소(LH2) 대형 압력 탱크 2기 + 보호 티타늄 아치 + 극저온 배관 매니폴드
	var tank_y: float = fb + 4.4
	for s: float in [-1.0, 1.0]:
		k.paint(Color("#e8eef4"), 0.24, 0.22, 0.10)
		if lod >= 2:
			k.cyl(3.8, 26.0, Vector3(s * 5.4, tank_y, 62.0), "z", 6)
		else:
			k.cyl(3.8, 22.0, Vector3(s * 5.4, tank_y, 62.0), "z", 20 if lod == 0 else 10, 0.3)
			k.ball(3.8, Vector3(s * 5.4, tank_y, 51.0), 16 if lod == 0 else 8)
			k.ball(3.8, Vector3(s * 5.4, tank_y, 73.0), 16 if lod == 0 else 8)
			k.livery(1, 0.30, 0.15, 0.12)
			for tz: float in [55.0, 62.0, 69.0]:
				k.cyl(3.96, 0.65, Vector3(s * 5.4, tank_y, tz), "z", 16 if lod == 0 else 8)
			k.paint(Color("#36424e"), 0.45, 0.45, 0.20)
			k.box(Vector3(5.6, 2.2, 20.0), Vector3(s * 5.4, fb + 1.1, 62.0), 0.08 if lod == 0 else 0.0)
			if lod == 0:
				# 탱크 보호 아치 프레임 & 극저온 공급 배관
				k.bright_steel()
				for tz2: float in [52.0, 58.5, 65.5, 72.0]:
					var arch_pts: Array = []
					for ai: int in range(9):
						var a: float = PI * float(ai) / 8.0
						arch_pts.append(Vector3(s * 5.4 + cos(a) * 4.5, tank_y + sin(a) * 4.6, tz2))
					SeaAirModels._pipe(k, arch_pts, 0.18, 6)
				# 탱크에서 화물/연료전지실로 연결되는 극저온 매니폴드 배관
				SeaAirModels._pipe(k, [
					Vector3(s * 5.4, tank_y + 3.9, 53.0),
					Vector3(s * 5.4, tank_y + 4.4, 47.0),
					Vector3(s * 2.2, fb + 2.4, 44.0),
				], 0.24, 8)
				SeaAirModels._pipe(k, [
					Vector3(s * 4.2, tank_y + 3.6, 53.0),
					Vector3(s * 4.2, tank_y + 4.0, 47.5),
					Vector3(s * 1.4, fb + 2.4, 44.0),
				], 0.16, 6)
	# 후방 탱크 데크 안전 난간(lod 0)
	if lod == 0:
		SeaAirModels._rect_railing(k, 0.0, fb + 0.35, 62.5, 22.0, 34.0, 1.15, 3.0)

	# 저고도 유선형 자율운항 센서·원격관제 포드 (매끈하게 감싸는 파노라마 유리 바이저)
	var pod_y: float = SeaAirModels._hull_sheer_y(0.14, fb, bow_sh, stn_sh) + 0.75
	k.paint(Color("#f2f5f8"), 0.22, 0.12, 0.08)
	if lod >= 2:
		k.box(Vector3(14.0, 5.2, 18.0), Vector3(0.0, pod_y + 2.6, -66.0), 0.0)
	else:
		k.extrude(MeshKit.body_profile(15.2, 0.0, 5.4, 1.8, 0.4, 5), -75.0, -56.0, 0.6, [
			[-75.5, 0.68, 0.72, pod_y + 0.35],
			[-69.0, 0.98, 1.0, pod_y],
			[-56.0, 1.0, 0.94, pod_y],
		])
		# 앞·옆면을 시원하게 감싸는 곡면형 파노라마 유리 바이저 (전면 z=-75.5 바깥으로 또렷이 돌출)
		var visor_rings: Array = []
		for vy: Array in [[pod_y + 2.35, 1.03], [pod_y + 3.95, 0.97]]:
			var yy: float = float(vy[0])
			var sc: float = float(vy[1])
			visor_rings.append([
				Vector3(-7.75 * sc, yy, -63.0),
				Vector3(-7.45 * sc, yy, -70.0),
				Vector3(-5.55 * sc, yy, -75.55),
				Vector3(0.0, yy, -75.95),
				Vector3(5.55 * sc, yy, -75.55),
				Vector3(7.45 * sc, yy, -70.0),
				Vector3(7.75 * sc, yy, -63.0),
				Vector3(6.80 * sc, yy, -63.0),
				Vector3(-6.80 * sc, yy, -63.0),
			])
		k.lit_glass()
		k.loft(visor_rings, true, true, true, 0.5)
		if lod == 0:
			# 바이저 세로 프레임 + 자율운항 LED 브로우
			k.paint(Color("#1f2832"), 0.30, 0.45, 0.08)
			for mx: float in [-4.5, -2.2, 0.0, 2.2, 4.5]:
				var mz: float = -76.02 + absf(mx) * 0.12
				k.box(Vector3(0.16, 1.65, 0.16), Vector3(mx, pod_y + 3.15, mz), 0.02)
			k.glow(Color("#1ee8ff"), 0.48, false)
			SeaAirModels._pipe(k, [
				Vector3(-7.4, pod_y + 4.15, -69.5), Vector3(-5.4, pod_y + 4.15, -75.4),
				Vector3(0.0, pod_y + 4.15, -75.85), Vector3(5.4, pod_y + 4.15, -75.4),
				Vector3(7.4, pod_y + 4.15, -69.5),
			], 0.12, 6)
		# LiDAR / 위성통신 구형 돔 + 유선형 레이더 윙
		k.paint(Color("#ffffff"), 0.20, 0.05, 0.04)
		k.ball(1.50, Vector3(0.0, pod_y + 6.45, -64.5), 14 if lod == 0 else 8)
		k.glow(Color("#1ee8ff"), 0.48, false)
		k.cyl(1.56, 0.24, Vector3(0.0, pod_y + 6.05, -64.5), "y", 14 if lod == 0 else 8)
		k.livery(2, 0.25, 0.15, 0.08)
		k.box(Vector3(18.8, 0.45, 1.8), Vector3(0.0, pod_y + 5.8, -62.0), 0.12 if lod == 0 else 0.0)
		SeaAirModels._ship_nav_lights(k, 9.6, pod_y + 5.8, -62.6, fb + 2.2, 87.0, 0.24)
	return k


# ==============================================================================
# 6. ferry_1950 — 1950년대 클래식 연안 여객선 (70m)
# ==============================================================================
static func ferry_1950(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var L: float = 70.0
	var B: float = 12.8
	var fb: float = 3.2
	var bow_sh: float = 1.85
	var stn_sh: float = 0.85
	var bow_rake: float = 3.6

	var hull: Dictionary = SeaAirModels._build_hull(k, {
		"length": L, "beam": B, "draft": -1.5, "freeboard": fb,
		"bow_sheer": bow_sh, "stern_sheer": stn_sh, "bow_rake": bow_rake,
		"bow_flare": 0.44, "stern_fullness": 0.18, "transom": false, "mid_full": 2.0,
		"camber": 0.20, "hull_color": Color("#1b2636"), "hull_grime": 0.46,
		"wl_grime": 0.78, "boot_grime": 0.85, "deck_wood": true, "deck_color": Color("#94754e"),
		"bulwark_h": 0.98, "bulwark_color": Color("#f0ece0"), "rail_cap_color": Color("#6e4927"),
	})

	if lod < 2:
		var us: Array[float] = hull["us"]
		k.livery(1, 0.34, 0.05, 0.28)
		for side: float in [-1.0, 1.0]:
			var pts: Array = []
			for i: int in range(2, us.size() - 2):
				var u: float = us[i]
				var yd: float = SeaAirModels._hull_sheer_y(u, fb, bow_sh, stn_sh)
				var z: float = SeaAirModels._hull_station_z(u, 0.86, L, bow_rake, false)
				var hw: float = SeaAirModels._hull_half_width(u, 0.86, B * 0.5, 2.0, 0.44, 0.18, false, false)
				pts.append(Vector3(side * (hw + 0.04), yd - 0.52, z))
			SeaAirModels._pipe(k, pts, 0.16, 6)
		SeaAirModels._porthole_row(k, -1.0, 6.22, fb - 1.15, -18.0, 18.0, 12, 0.22, true)
		SeaAirModels._porthole_row(k, 1.0, 6.22, fb - 1.15, -18.0, 18.0, 12, 0.22, true)

	var d1_y: float = fb + 0.16
	k.paint(Color("#f4f0e4"), 0.42, 0.04, 0.20)
	if lod >= 2:
		k.box(Vector3(10.6, 2.75, 46.0), Vector3(0.0, d1_y + 1.38, 0.8), 0.0)
	else:
		k.extrude(MeshKit.body_profile(10.6, d1_y, d1_y + 2.75, 0.16, 0.06, 3), -22.5, 24.5, 0.5, [
			[-23.8, 0.68, 1.0, 0.18], [-19.5, 0.98, 1.0, 0.0],
			[20.5, 0.98, 1.0, 0.0], [25.0, 0.72, 1.0, 0.10],
		])
	SeaAirModels._window_row_x(k, -1.0, 5.26, d1_y + 1.62, -18.2, 19.2, 15, 1.25, 1.08, true)
	SeaAirModels._window_row_x(k, 1.0, 5.26, d1_y + 1.62, -18.2, 19.2, 15, 1.25, 1.08, true)
	if lod < 2:
		SeaAirModels._window_row_z(k, -1.0, -23.75, d1_y + 1.72, -2.8, 2.8, 5, 0.85, 1.02, true)

	var d2_y: float = d1_y + 2.75
	if lod < 2:
		k.wood(Color("#96764e"))
		k.box(Vector3(11.6, 0.22, 46.0), Vector3(0.0, d2_y + 0.11, 0.8), 0.05 if lod == 0 else 0.0)
		SeaAirModels._rect_railing(k, 0.0, d2_y + 0.22, 0.8, 11.3, 45.6, 1.05, 2.2)
	k.paint(Color("#f7f4ea"), 0.40, 0.04, 0.18)
	k.box(Vector3(8.6, 2.65, 37.5), Vector3(0.0, d2_y + 1.54, 1.5), 0.10 if lod == 0 else 0.0)
	SeaAirModels._window_row_x(k, -1.0, 4.32, d2_y + 1.68, -15.5, 17.5, 13, 1.22, 1.05, true)
	SeaAirModels._window_row_x(k, 1.0, 4.32, d2_y + 1.68, -15.5, 17.5, 13, 1.22, 1.05, true)
	if lod < 2:
		SeaAirModels._window_row_z(k, -1.0, -17.25, d2_y + 1.68, -3.2, 3.2, 5, 0.90, 1.02, true)
	if lod == 0:
		k.paint(Color("#efebe0"), 0.45, 0.05, 0.20)
		for s: float in [-1.0, 1.0]:
			for pz: float in [-18.0, -12.0, -6.0, 0.0, 6.0, 12.0, 18.0]:
				k.cyl(0.09, 2.65, Vector3(s * 5.65, d2_y + 1.54, pz), "y", 6)

	var d3_y: float = d2_y + 2.86
	if lod < 2:
		k.wood(Color("#93744d"))
		k.box(Vector3(11.4, 0.22, 38.0), Vector3(0.0, d3_y + 0.11, 1.2), 0.05 if lod == 0 else 0.0)
		SeaAirModels._rect_railing(k, 0.0, d3_y + 0.22, 1.2, 11.1, 37.6, 1.02, 2.4)
		k.paint(Color("#f8f5ec"), 0.38, 0.04, 0.16)
		k.box(Vector3(12.2, 1.10, 0.22), Vector3(0.0, d3_y + 0.72, -16.8), 0.03)
	k.paint(Color("#f8f5ec"), 0.38, 0.04, 0.16)
	k.box(Vector3(7.6, 2.45, 6.4), Vector3(0.0, d3_y + 1.44, -13.4), 0.10 if lod == 0 else 0.0)
	SeaAirModels._window_row_z(k, -1.0, -16.62, d3_y + 1.72, -3.0, 3.0, 6, 0.78, 0.85, true)
	if lod < 2:
		SeaAirModels._window_row_x(k, -1.0, 3.82, d3_y + 1.72, -15.6, -11.4, 3, 0.82, 0.85, true)
		SeaAirModels._window_row_x(k, 1.0, 3.82, d3_y + 1.72, -15.6, -11.4, 3, 0.82, 0.85, true)
		k.paint(Color("#dad5c8"), 0.50, 0.05, 0.22)
		k.box(Vector3(8.2, 0.20, 7.0), Vector3(0.0, d3_y + 2.72, -13.4), 0.04 if lod == 0 else 0.0)
		for s: float in [-1.0, 1.0]:
			SeaAirModels._lifeboat_with_davits(k, s, 4.95, d3_y + 0.22, -2.5, 5.6, 1.95)
			SeaAirModels._lifeboat_with_davits(k, s, 4.95, d3_y + 0.22, 8.2, 5.6, 1.95)

	var fb_pos := Vector3(0.0, d3_y + 0.22, -1.5)
	var f_seg: int = 20 if lod == 0 else (12 if lod == 1 else 6)
	var f_st: Array = [[0.0, 1.45, 2.15, 0.0], [4.2, 1.32, 1.95, 0.55], [5.8, 1.26, 1.86, 0.76], [6.9, 1.22, 1.80, 0.90]]
	var mk_f := func(st: Array) -> Array:
		var r: Array = []
		for j: int in range(f_seg):
			var a: float = TAU * float(j) / float(f_seg)
			r.append(fb_pos + Vector3(cos(a) * float(st[1]), float(st[0]), sin(a) * float(st[2]) + float(st[3])))
		return r
	k.livery(1, 0.32, 0.05, 0.22)
	k.loft([mk_f.call(f_st[0]), mk_f.call(f_st[1])], true, true, false, 0.9)
	k.livery(2, 0.30, 0.05, 0.18)
	k.loft([mk_f.call(f_st[1]), mk_f.call(f_st[2])], true, false, false, 0.9)
	k.paint(Color("#15171a"), 0.76, 0.12, 0.65)
	k.loft([mk_f.call(f_st[2]), mk_f.call(f_st[3])], true, false, true, 0.9)
	if lod < 2:
		k.brass()
		k.cyl(0.11, 4.8, fb_pos + Vector3(0.0, 2.8, -2.15), "y", 8)

	k.paint(Color("#e8e2d2"), 0.45, 0.08, 0.22)
	k.cone(0.24, 0.09, 12.5, Vector3(0.0, d3_y + 8.8, -14.8), "y", 10 if lod == 0 else 5)
	k.cone(0.20, 0.08, 10.5, Vector3(0.0, d3_y + 5.4, 16.5), "y", 10 if lod == 0 else 5)
	if lod < 2:
		k.cyl(0.06, 4.8, Vector3(0.0, d3_y + 11.4, -14.8), "x", 8)
		k.iron()
		k.box(Vector3(2.4, 0.72, 1.4), Vector3(0.0, fb + 1.85, -28.5), 0.05)
	var hw_a: float = SeaAirModels._hull_half_width(0.09, 0.74, B * 0.5, 2.0, 0.44, 0.18, false, false)
	var z_a: float = SeaAirModels._hull_station_z(0.09, 0.74, L, bow_rake, false)
	SeaAirModels._bow_anchor(k, -1.0, Vector3(-hw_a, fb + 0.75, z_a), 0.85)
	SeaAirModels._bow_anchor(k, 1.0, Vector3(hw_a, fb + 0.75, z_a), 0.85)
	SeaAirModels._ship_nav_lights(k, 6.18, d3_y + 1.38, -16.6, d2_y + 1.4, 24.5, 0.16)
	if lod == 0:
		k.glow(Color("#ffe2a0"), 0.55, true)
		for z_l: float in [-14.0, -4.0, 6.0, 16.0]:
			for s: float in [-1.0, 1.0]:
				k.ball(0.16, Vector3(s * 5.4, d2_y + 2.65, z_l), 6)
		k.glow(Color("#f4f8ff"), 0.42, false)
		k.ball(0.16, Vector3(0.0, d3_y + 15.1, -14.8), 8)
	return k


# ==============================================================================
# 7. ferry_2000 — 2000년대 쌍동 고속 여객선 (45m)
# ==============================================================================
static func ferry_2000(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var L: float = 45.0
	var demi_x: float = 4.65
	var demi_b: float = 2.85

	# 1) 좌우 2개의 날렵한 쌍동선체 (LOD 2에서는 각 1개 단순 loft로 경량화)
	for s: float in [-1.0, 1.0]:
		var dh: Dictionary = SeaAirModels._build_hull(k, {
			"length": L, "beam": demi_b, "draft": -1.5, "freeboard": 2.45,
			"bow_sheer": 0.95, "stern_sheer": 0.0, "bow_rake": 2.4,
			"bow_flare": 0.10, "stern_fullness": 0.82, "transom": true, "mid_full": 2.6,
			"camber": 0.08, "x_offset": s * demi_x,
			"hull_color": Color("#eef2f6"), "hull_rough": 0.25, "hull_metal": 0.12, "hull_grime": 0.24,
			"antifoul_color": Color("#74231b"), "boot_color": Color("#16202a"),
			"wl_grime": 0.55, "boot_grime": 0.62, "deck_wood": false, "deck_color": Color("#38434e"),
			"bulwark_h": 0.0, "rudder": false,
		})
		if lod < 2:
			# 선미 워터젯 노즐 & 조향 버킷
			k.iron()
			k.cyl(0.58, 1.35, Vector3(s * demi_x, 0.15, L * 0.50 + 0.35), "z", 14 if lod == 0 else 8)
			k.steel()
			k.cone(0.52, 0.38, 0.75, Vector3(s * demi_x, 0.15, L * 0.50 + 1.2), "z", 14 if lod == 0 else 8)
			if lod == 0:
				# 외측 고무 방현재(펜더 럽레일)
				k.rubber()
				var f_pts: Array = []
				var us: Array[float] = dh["us"]
				for i: int in range(2, us.size() - 1):
					var u: float = us[i]
					var yd: float = SeaAirModels._hull_sheer_y(u, 2.45, 0.95, 0.0)
					var z: float = SeaAirModels._hull_station_z(u, 0.92, L, 2.4, false)
					var hw: float = SeaAirModels._hull_half_width(u, 0.92, demi_b * 0.5, 2.6, 0.10, 0.82, false, true)
					f_pts.append(Vector3(s * (demi_x + hw + 0.08), yd - 0.18, z))
				SeaAirModels._pipe(k, f_pts, 0.12, 8)
				# 선수 갑판 안전 난간
				SeaAirModels._ship_railing(k, [
					Vector3(s * (demi_x - 0.9), 3.05, -18.5),
					Vector3(s * (demi_x + 0.2), 3.35, -21.2),
					Vector3(s * (demi_x + 1.0), 2.95, -17.0),
				], 0.88, 1.6)

	# 2) 두 선체를 잇는 상부 연결 브리지 데크 + 중앙 웨이브 피어싱 쐐기
	k.paint(Color("#dde3ea"), 0.32, 0.12, 0.22)
	if lod >= 2:
		k.box(Vector3(12.4, 1.3, 38.0), Vector3(0.0, 2.3, 2.0), 0.0)
	else:
		k.extrude(MeshKit.body_profile(12.8, 1.65, 2.95, 0.22, 0.18, 3), -16.5, 22.0, 0.5, [
			[-18.8, 0.72, 0.75, 0.55], [-13.5, 1.0, 1.0, 0.0], [22.0, 1.0, 1.0, 0.0],
		])
		k.paint(Color("#eef2f6"), 0.26, 0.10, 0.20)
		k.extrude([
			Vector2(0.0, 0.9), Vector2(1.4, 2.4), Vector2(1.6, 2.95),
			Vector2(-1.6, 2.95), Vector2(-1.4, 2.4),
		], -21.2, -14.0, 0.5, [[-21.2, 0.12, 0.65, 0.8], [-14.0, 1.0, 1.0, 0.0]])

	# 3) 유선형 1층 주 객실 (앞면 파노라마 창이 시원하게 드러나도록 정확히 경사면 위에 배치)
	var d1_y: float = 2.95
	k.paint(Color("#f4f7fa"), 0.24, 0.08, 0.14)
	if lod >= 2:
		k.box(Vector3(11.4, 2.8, 32.0), Vector3(0.0, d1_y + 1.4, 2.5), 0.0)
	else:
		k.extrude(MeshKit.body_profile(11.6, d1_y, d1_y + 2.85, 0.45, 0.15, 4), -14.5, 18.0, 0.5, [
			[-15.2, 0.74, 0.86, 0.25], [-10.8, 0.98, 1.0, 0.0],
			[16.5, 0.98, 1.0, 0.0], [19.2, 0.92, 0.92, 0.15],
		])
	for s: float in [-1.0, 1.0]:
		k.lit_glass()
		k.box(Vector3(0.14, 1.18, 25.5), Vector3(s * 5.74, d1_y + 1.72, 2.5), 0.0)
		k.livery(1, 0.26, 0.10, 0.14)
		k.box(Vector3(0.12, 0.58, 29.0), Vector3(s * 5.78, d1_y + 0.68, 2.2), 0.0)
		if lod < 2:
			k.livery(2, 0.24, 0.08, 0.10)
			k.box(Vector3(0.12, 0.22, 26.0), Vector3(s * 5.80, d1_y + 0.28, 3.0), 0.0)
		if lod == 0:
			# 테두리 프레임과 13개 창살 멀리언
			k.paint(Color("#1f2730"), 0.32, 0.35, 0.08)
			k.box(Vector3(0.18, 0.12, 25.8), Vector3(s * 5.76, d1_y + 2.34, 2.5), 0.02)
			k.box(Vector3(0.18, 0.12, 25.8), Vector3(s * 5.76, d1_y + 1.10, 2.5), 0.02)
			for i: int in range(13):
				var wz: float = lerpf(-9.8, 14.8, float(i) / 12.0)
				k.box(Vector3(0.18, 1.24, 0.16), Vector3(s * 5.78, d1_y + 1.72, wz), 0.02)
	# 1층 전면 파노라마 유리 (앞면 z=-15.2 바깥으로 또렷하게 돌출)
	k.lit_glass()
	k.box(Vector3(7.6, 1.12, 0.20), Vector3(0.0, d1_y + 1.62, -15.22), 0.0)
	if lod == 0:
		k.paint(Color("#1e262e"), 0.30, 0.35, 0.08)
		for mx: float in [-3.8, -1.9, 0.0, 1.9, 3.8]:
			k.box(Vector3(0.14, 1.18, 0.24), Vector3(mx, d1_y + 1.62, -15.24), 0.02)

	# 4) 2층 유선형 조타실 + 상층 객실 + 후방 오픈 선데크
	var d2_y: float = d1_y + 2.85
	k.paint(Color("#f6f8fb"), 0.22, 0.08, 0.12)
	if lod >= 2:
		k.box(Vector3(9.0, 2.5, 19.0), Vector3(0.0, d2_y + 1.25, -1.0), 0.0)
	else:
		k.extrude(MeshKit.body_profile(9.2, d2_y, d2_y + 2.55, 0.52, 0.12, 4), -10.8, 8.5, 0.5, [
			[-11.6, 0.76, 0.86, 0.22], [-6.8, 1.0, 1.0, 0.0], [8.5, 1.0, 0.96, 0.0],
		])
	# 2층 조타실 전면 파노라마 윈드실드 (앞면 z=-11.6에 선명히 부착)
	k.lit_glass()
	k.box(Vector3(6.6, 1.08, 0.20), Vector3(0.0, d2_y + 1.52, -11.62), 0.0)
	if lod == 0:
		k.paint(Color("#1e262e"), 0.30, 0.35, 0.08)
		k.box(Vector3(6.9, 0.16, 0.55), Vector3(0.0, d2_y + 2.15, -11.75), 0.04)
		for mx: float in [-3.3, -1.65, 0.0, 1.65, 3.3]:
			k.box(Vector3(0.14, 1.14, 0.24), Vector3(mx, d2_y + 1.52, -11.64), 0.02)
	for s: float in [-1.0, 1.0]:
		k.lit_glass()
		k.box(Vector3(0.14, 1.05, 14.2), Vector3(s * 4.58, d2_y + 1.50, 0.8), 0.0)
		if lod == 0:
			k.paint(Color("#1f2730"), 0.32, 0.35, 0.08)
			for i: int in range(8):
				var wz: float = lerpf(-5.8, 7.4, float(i) / 7.0)
				k.box(Vector3(0.18, 1.10, 0.14), Vector3(s * 4.62, d2_y + 1.50, wz), 0.02)
	if lod < 2:
		SeaAirModels._rect_railing(k, 0.0, d2_y + 0.05, 13.5, 9.8, 9.6, 1.02, 2.0)
		if lod == 0:
			# 후방 선데크 좌석(등받이 포함) + 좌우 외부 계단 + 에어컨 유닛
			for rz: float in [10.4, 12.6, 14.8, 16.8]:
				for s: float in [-1.0, 1.0]:
					k.livery(1, 0.35, 0.05, 0.12)
					k.box(Vector3(3.4, 0.38, 0.55), Vector3(s * 2.4, d2_y + 0.36, rz), 0.04)
					k.box(Vector3(3.4, 0.52, 0.14), Vector3(s * 2.4, d2_y + 0.72, rz + 0.24), 0.03)
					k.steel()
					k.cyl(0.05, 0.38, Vector3(s * 1.1, d2_y + 0.20, rz), "y", 6)
					k.cyl(0.05, 0.38, Vector3(s * 3.7, d2_y + 0.20, rz), "y", 6)
			# 후방 외부 계단(1층->2층)
			k.steel()
			for s: float in [-1.0, 1.0]:
				SeaAirModels._pipe(k, [Vector3(s * 4.4, d1_y + 0.1, 20.5), Vector3(s * 4.4, d2_y + 0.1, 18.2)], 0.10, 6)
				for st: int in range(7):
					var tf: float = float(st) / 6.0
					k.box(Vector3(0.95, 0.06, 0.28), Vector3(s * 3.9, lerpf(d1_y + 0.3, d2_y - 0.1, tf), lerpf(20.4, 18.3, tf)), 0.01)
			# 지붕 공조기 & 태양광 패널
			k.paint(Color("#d4dce4"), 0.40, 0.25, 0.15)
			for az: float in [-4.5, 4.2]:
				k.box(Vector3(3.2, 0.55, 2.2), Vector3(0.0, d2_y + 2.82, az), 0.06)
		k.paint(Color("#444c54"), 0.62, 0.35, 0.32)
		k.box(Vector3(6.8, 0.20, 2.6), Vector3(0.0, d1_y + 0.05, 20.8), 0.04 if lod == 0 else 0.0)

	# 5) 스포티한 후퇴형 레이더 아치 윙 마스트
	var roof_y: float = d2_y + 2.55
	if lod >= 2:
		k.livery(1, 0.26, 0.12, 0.12)
		k.box(Vector3(6.0, 0.4, 1.2), Vector3(0.0, roof_y + 2.8, 1.8), 0.0)
		return k
	k.livery(1, 0.26, 0.12, 0.12)
	for s: float in [-1.0, 1.0]:
		SeaAirModels._pipe(k, [
			Vector3(s * 3.8, roof_y - 0.1, -1.5),
			Vector3(s * 3.2, roof_y + 2.5, 1.2),
			Vector3(s * 2.6, roof_y + 3.2, 2.0),
		], 0.24, 8 if lod == 0 else 5)
	k.paint(Color("#f2f5f8"), 0.25, 0.10, 0.10)
	k.box(Vector3(6.4, 0.36, 1.25), Vector3(0.0, roof_y + 3.2, 2.0), 0.08 if lod == 0 else 0.0)
	k.steel()
	k.box(Vector3(2.2, 0.18, 0.26), Vector3(0.0, roof_y + 3.85, 2.0), 0.02)
	k.paint(Color("#ffffff"), 0.20, 0.0, 0.05)
	k.ball(0.42, Vector3(1.8, roof_y + 3.65, 2.0), 10 if lod == 0 else 6)
	k.ball(0.42, Vector3(-1.8, roof_y + 3.65, 2.0), 10 if lod == 0 else 6)
	k.glow(Color("#f4f8ff"), 0.45, false)
	k.ball(0.16, Vector3(0.0, roof_y + 4.25, 2.0), 8)
	SeaAirModels._ship_nav_lights(k, 4.72, d2_y + 2.25, -8.5, d2_y + 1.2, 18.8, 0.15)
	k.paint(Color("#f4f4f2"), 0.30, 0.0, 0.10)
	for s: float in [-1.0, 1.0]:
		for lz: float in [10.5, 12.6, 14.7]:
			k.cyl(0.36, 1.25, Vector3(s * 5.2, d2_y + 0.55, lz), "z", 10 if lod == 0 else 6)
	return k
