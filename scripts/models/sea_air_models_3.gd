extends RefCounted

# 항공기 5종 정밀 모형 (1950 프로펠러 여객기, 1975 협동체·광동체 제트기, 2000 화물기, 2035 전기 VTOL 화물기).
# 좌표 규약: 앞 = -Z, 위 = +Y, 우측 날개 = +X, 좌측 날개 = -X.
# 원점: 착륙 바퀴 타이어 하단이 닿는 지면(Y = 0.0).


# ==============================================================================
# 공용 항공기 지오메트리 도우미
# ==============================================================================

# 캠버드 NACA-2412 계열 익형 단면으로 날개·꼬리날개·윙렛을 loft 생성한다.
# stations: [[span_dist(>=0), y_center, le_z, chord, thick_ratio, cant_rad], ...]
static func _airfoil_wing(k: MeshKit, side: float, stations: Array, col: Color, rough: float = 0.30, metal: float = 0.45, grime: float = 0.14, flap_seams: bool = true) -> void:
	var use_st: Array = stations
	if k.lod >= 2 and stations.size() > 3:
		use_st = [stations[0], stations[stations.size() - 2], stations[stations.size() - 1]]
	var foil: Array = []
	if k.lod == 0:
		foil = [
			Vector2(0.00, 0.000), Vector2(0.05, 0.036), Vector2(0.16, 0.062),
			Vector2(0.32, 0.072), Vector2(0.55, 0.058), Vector2(0.80, 0.030),
			Vector2(1.00, 0.007), Vector2(1.00, -0.007), Vector2(0.75, -0.020),
			Vector2(0.42, -0.036), Vector2(0.15, -0.038), Vector2(0.04, -0.022),
		]
	elif k.lod == 1:
		foil = [
			Vector2(0.00, 0.000), Vector2(0.12, 0.056), Vector2(0.35, 0.072),
			Vector2(0.72, 0.038), Vector2(1.00, 0.007), Vector2(1.00, -0.007),
			Vector2(0.45, -0.035), Vector2(0.10, -0.032),
		]
	else:
		foil = [
			Vector2(0.00, 0.000), Vector2(0.30, 0.068), Vector2(1.00, 0.008),
			Vector2(1.00, -0.008), Vector2(0.30, -0.034),
		]

	var rings: Array = []
	for st: Array in use_st:
		var sx: float = float(st[0]) * side
		var sy: float = float(st[1])
		var lz: float = float(st[2])
		var ch: float = float(st[3])
		var tr: float = float(st[4])
		var cant: float = float(st[5]) if st.size() > 5 else 0.0
		var cc: float = cos(cant)
		var sc: float = sin(cant)
		var ring: Array = []
		for p: Vector2 in foil:
			var zz: float = lz + p.x * ch
			var local_y: float = p.y * ch * (tr / 0.11)
			var dx: float = -local_y * sc * side
			var dy: float = local_y * cc
			ring.append(Vector3(sx + dx, sy + dy, zz))
		rings.append(ring)

	k.paint(col, rough, metal, grime)
	k.loft(rings, true, true, true, 0.85)

	# 플랩·에일러론 경계선 (lod 0 전용)
	if flap_seams and k.lod == 0 and stations.size() >= 2:
		k.paint(col.darkened(0.42), 0.55, 0.35, 0.30)
		var main_end: int = stations.size() - 1
		# 윙렛 직전 스테이션까지만 플랩 선을 그린다
		for idx: int in range(stations.size()):
			if stations[idx].size() > 5 and absf(float(stations[idx][5])) > 0.35:
				main_end = maxi(1, idx - 1)
				break
		var s0: Array = stations[0]
		var s1: Array = stations[main_end]
		var f_pts_top: Array = []
		var f_pts_bot: Array = []
		for frac: float in [0.10, 0.42, 0.70, 0.92]:
			var sx: float = lerpf(float(s0[0]), float(s1[0]), frac) * side
			var sy: float = lerpf(float(s0[1]), float(s1[1]), frac)
			var lz: float = lerpf(float(s0[2]), float(s1[2]), frac)
			var ch: float = lerpf(float(s0[3]), float(s1[3]), frac)
			var tr: float = lerpf(float(s0[4]), float(s1[4]), frac)
			var z_hinge: float = lz + ch * 0.74
			var half_t: float = ch * tr * 0.30
			f_pts_top.append(Vector3(sx, sy + half_t, z_hinge))
			f_pts_bot.append(Vector3(sx, sy - half_t * 0.65, z_hinge))
		SeaAirModels._pipe(k, f_pts_top, 0.032, 4)
		SeaAirModels._pipe(k, f_pts_bot, 0.028, 4)
		for frac2: float in [0.42, 0.70]:
			var sx2: float = lerpf(float(s0[0]), float(s1[0]), frac2) * side
			var sy2: float = lerpf(float(s0[1]), float(s1[1]), frac2)
			var lz2: float = lerpf(float(s0[2]), float(s1[2]), frac2)
			var ch2: float = lerpf(float(s0[3]), float(s1[3]), frac2)
			var tr2: float = lerpf(float(s0[4]), float(s1[4]), frac2)
			SeaAirModels._pipe(k, [
				Vector3(sx2, sy2 + ch2 * tr2 * 0.28, lz2 + ch2 * 0.74),
				Vector3(sx2, sy2 + ch2 * tr2 * 0.08, lz2 + ch2 * 0.98),
			], 0.026, 4)


# 날개 아래 유선형 플랩 트랙 페어링(카누)
static func _flap_canoes(k: MeshKit, side: float, canoes: Array, col: Color = Color("#cfd6dd")) -> void:
	if k.lod >= 2:
		return
	k.paint(col, 0.32, 0.30, 0.16)
	for c: Array in canoes:
		var pos := Vector3(float(c[0]) * side, float(c[1]), float(c[2]))
		var r: float = float(c[3])
		var l: float = float(c[4])
		k.lathe([
			[-l * 0.5, r * 0.15], [-l * 0.25, r], [l * 0.15, r * 0.92], [l * 0.5, r * 0.12],
		], pos, "z", 10 if k.lod == 0 else 6, 1.0)


# 수직 꼬리날개 + 매끈한 경사 등지느러미 필렛
static func _vertical_tail(k: MeshKit, stations: Array, use_livery: int = 1, col: Color = Color("#d8dde2"), rudder_seam: bool = true) -> void:
	var use_st: Array = stations
	if k.lod >= 2 and stations.size() > 2:
		use_st = [stations[0], stations[stations.size() - 1]]
	var foil: Array = [
		Vector2(0.00, 0.000), Vector2(0.08, 0.038), Vector2(0.28, 0.056),
		Vector2(0.62, 0.042), Vector2(1.00, 0.008), Vector2(1.00, -0.008),
		Vector2(0.62, -0.042), Vector2(0.28, -0.056), Vector2(0.08, -0.038),
	] if k.lod < 2 else [
		Vector2(0.00, 0.000), Vector2(0.30, 0.055), Vector2(1.00, 0.008),
		Vector2(1.00, -0.008), Vector2(0.30, -0.055),
	]
	var rings: Array = []
	for st: Array in use_st:
		var yy: float = float(st[0])
		var lz: float = float(st[1])
		var ch: float = float(st[2])
		var tr: float = float(st[3])
		var ring: Array = []
		for p: Vector2 in foil:
			ring.append(Vector3(p.y * ch * (tr / 0.11), yy, lz + p.x * ch))
		rings.append(ring)
	if use_livery > 0: k.livery(use_livery, 0.28, 0.12, 0.12)
	else: k.paint(col, 0.30, 0.20, 0.14)
	k.loft(rings, true, true, true, 0.85)
	if rudder_seam and k.lod == 0 and stations.size() >= 2:
		k.paint(Color("#2a3038"), 0.50, 0.3, 0.20)
		var a: Array = stations[0]
		var b: Array = stations[stations.size() - 1]
		for s: float in [-1.0, 1.0]:
			SeaAirModels._pipe(k, [
				Vector3(s * float(a[2]) * float(a[3]) * 0.28, float(a[0]) + 0.1, float(a[1]) + float(a[2]) * 0.72),
				Vector3(s * float(b[2]) * float(b[3]) * 0.28, float(b[0]) - 0.1, float(b[1]) + float(b[2]) * 0.72),
			], 0.030, 4)


# 동체에서 수직꼬리로 부드럽게 이어지는 삼각 등지느러미 필렛(상자 대신 매끈한 경사 익형)
static func _dorsal_fillet(k: MeshKit, y_base: float, y_top: float, z_fwd: float, z_aft: float, half_w: float, col: Color = Color("#f2f0e8")) -> void:
	if k.lod >= 2:
		return
	var rings: Array = [
		[Vector3(0.0, y_base, z_fwd), Vector3(half_w, y_base, z_aft), Vector3(-half_w, y_base, z_aft)],
		[Vector3(0.0, y_base + 0.08, z_fwd + 0.3), Vector3(half_w * 0.6, y_top, z_aft), Vector3(-half_w * 0.6, y_top, z_aft)],
	]
	k.paint(col, 0.24, 0.12, 0.12)
	k.loft(rings, true, true, true, 0.6)


# 유선형 동체 loft. stations: [[z, rx, ry_top, ry_bot, y_center], ...]
static func _fuselage_loft(k: MeshKit, stations: Array, n_seg: int, crown_col: Color, belly_col: Color, belly_metal: float = 0.65, rough: float = 0.24, grime: float = 0.12) -> void:
	var use_st: Array = stations
	if k.lod >= 2 and stations.size() > 6:
		# 먼 거리(LOD 2)는 5개 핵심 스테이션으로 100삼각형 이내 유지
		var n: int = stations.size()
		use_st = [stations[0], stations[2], stations[n / 2], stations[n - 3], stations[n - 1]]
	var s: int = n_seg if k.lod == 0 else (maxi(10, n_seg / 2) if k.lod == 1 else 6)
	var rings_full: Array = []
	for st: Array in use_st:
		var z: float = float(st[0])
		var rx: float = float(st[1])
		var ryt: float = float(st[2])
		var ryb: float = float(st[3])
		var yc: float = float(st[4])
		var ring: Array = []
		for j: int in range(s):
			var a: float = TAU * float(j) / float(s)
			var ca: float = cos(a)
			var sa: float = sin(a)
			var ry: float = ryt if sa >= 0.0 else ryb
			ring.append(Vector3(ca * rx, yc + sa * ry, z))
		rings_full.append(ring)
	k.paint(crown_col, rough, 0.10, grime)
	k.loft(rings_full, true, true, true, 1.15)

	# 하부 금속/회색 배면 껍질(lod 0~1)
	if k.lod < 2:
		var half_s: int = maxi(5, s / 2)
		var rings_bot: Array = []
		for st: Array in use_st:
			var z: float = float(st[0])
			var rx: float = float(st[1]) + 0.016
			var ryb: float = float(st[3]) + 0.016
			var yc: float = float(st[4])
			var r_b: Array = []
			for j: int in range(half_s + 1):
				var a: float = PI + PI * float(j) / float(half_s)
				r_b.append(Vector3(cos(a) * rx, yc + sin(a) * ryb, z))
			r_b.append(Vector3(0.0, yc - float(st[3]) * 0.18, z))
			rings_bot.append(r_b)
		k.paint(belly_col, rough + 0.04, belly_metal, grime + 0.08)
		k.loft(rings_bot, true, true, true, 0.95)


# 동체 양측 회사 색 치트라인 + 객실 창문 줄 + 동체 곡면에 밀착된 탑승문 윤곽
static func _fuselage_cheatline_and_windows(k: MeshKit, z0: float, z1: float, y_win: float, y_center: float, rx: float, ry: float, win_count: int, win_w: float, win_h: float, has_windows: bool = true) -> void:
	var dy: float = y_win - y_center
	var x_surf: float = rx * sqrt(maxf(0.20, 1.0 - (dy * dy) / maxf(0.01, ry * ry)))
	# 회사 주색 치트라인 띠
	k.livery(1, 0.26, 0.12, 0.10)
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(0.06, win_h * 1.48, absf(z1 - z0) + 1.8), Vector3(s * (x_surf + 0.015), y_win - win_h * 0.12, (z0 + z1) * 0.5), 0.0)
	if not has_windows or win_count <= 0:
		return
	if k.lod >= 2:
		k.lit_glass()
		for s: float in [-1.0, 1.0]:
			k.box(Vector3(0.06, win_h * 0.85, absf(z1 - z0)), Vector3(s * (x_surf + 0.035), y_win, (z0 + z1) * 0.5), 0.0)
		return
	var step: int = 1 if k.lod == 0 else 2
	for i: int in range(0, win_count, step):
		var t: float = 0.5 if win_count == 1 else float(i) / float(win_count - 1)
		var wz: float = lerpf(z0, z1, t)
		for s: float in [-1.0, 1.0]:
			if k.lod == 0:
				k.bright_steel()
				k.box(Vector3(0.05, win_h + 0.07, win_w + 0.07), Vector3(s * (x_surf + 0.022), y_win, wz), 0.015)
			k.lit_glass()
			k.box(Vector3(0.06, win_h, win_w), Vector3(s * (x_surf + 0.038), y_win, wz), 0.0)
	# 동체 원통 곡면에 꼭 맞게 휘어진 승객 탑승문 외곽선 (lod 0 전용, 돌출 없음!)
	if k.lod == 0:
		for dz: float in [z0 - 1.15, z1 + 1.15]:
			for s: float in [-1.0, 1.0]:
				var door_pts: Array = []
				for a_deg: float in [-26.0, -10.0, 8.0, 24.0]:
					var a: float = deg_to_rad(a_deg)
					door_pts.append(Vector3(s * (rx * cos(a) + 0.022), y_center + ry * sin(a), dz))
				k.paint(Color("#2a323a"), 0.50, 0.35, 0.15)
				for dd: float in [-0.42, 0.42]:
					var side_p: Array = []
					for p: Vector3 in door_pts:
						side_p.append(p + Vector3(0.0, 0.0, dd))
					SeaAirModels._pipe(k, side_p, 0.022, 4)
				# 문 위 작은 창
				k.lit_glass()
				k.box(Vector3(0.06, win_h * 0.9, win_w * 0.72), Vector3(s * (x_surf + 0.035), y_win + 0.12, dz), 0.0)


# 동체 곡면 바깥으로 선명히 감싸는 조종석 랩어라운드 다면 앞유리(정면·모서리·측면 6창)
# nose_z: 앞유리 정중앙 Z, y_bot/y_top: 유리 하단·상단 Y, rx_front/rx_side: 해당 위치 동체 반폭보다 +0.05m 크게 지정
static func _cockpit_visor(k: MeshKit, nose_z: float, side_z: float, y_bot: float, y_top: float, rx_mid: float, rx_side: float, slope_back: float = 0.48) -> void:
	var rings: Array = []
	for step_i: int in range(2):
		var yy: float = y_bot if step_i == 0 else y_top
		var dz: float = 0.0 if step_i == 0 else slope_back
		var sc: float = 1.0 if step_i == 0 else 0.90
		rings.append([
			Vector3(-rx_side * sc, yy, side_z + dz * 0.4),
			Vector3(-rx_mid * sc, yy, lerpf(nose_z, side_z, 0.32) + dz * 0.8),
			Vector3(-rx_mid * 0.44 * sc, yy, nose_z + 0.08 + dz),
			Vector3(0.0, yy, nose_z + dz),
			Vector3(rx_mid * 0.44 * sc, yy, nose_z + 0.08 + dz),
			Vector3(rx_mid * sc, yy, lerpf(nose_z, side_z, 0.32) + dz * 0.8),
			Vector3(rx_side * sc, yy, side_z + dz * 0.4),
			Vector3(0.0, yy, side_z + dz * 0.4),
		])
	k.lit_glass()
	k.loft(rings, true, true, true, 0.55)
	# 조종석 유리 창살(멀리언, lod 0~1)
	if k.lod < 2:
		k.paint(Color("#d8dee4"), 0.30, 0.30, 0.10)
		var b_r: Array = rings[0]
		var t_r: Array = rings[1]
		for idx: int in [1, 2, 3, 4, 5]:
			SeaAirModels._pipe(k, [b_r[idx] + Vector3(0, 0, -0.025), t_r[idx] + Vector3(0, 0, -0.025)], 0.042, 5)
		if k.lod == 0:
			# 상하 금속 테두리 띠
			SeaAirModels._pipe(k, [b_r[0], b_r[1], b_r[2], b_r[3], b_r[4], b_r[5], b_r[6]], 0.036, 5)
			SeaAirModels._pipe(k, [t_r[0], t_r[1], t_r[2], t_r[3], t_r[4], t_r[5], t_r[6]], 0.036, 5)


# 프로펠러 엔진 나셀(카울링 + 흡입구 + 스피너 + 3~5엽 프로펠러)
static func _prop_nacelle(k: MeshKit, pos: Vector3, radius: float, length: float, prop_r: float, blades: int = 3) -> void:
	var n_seg: int = 18 if k.lod == 0 else (10 if k.lod == 1 else 5)
	if k.lod >= 2:
		k.paint(Color("#c4ccd4"), 0.26, 0.72, 0.22)
		k.cyl(radius * 0.92, length, pos, "z", n_seg)
		return
	k.paint(Color("#c4ccd4"), 0.26, 0.72, 0.22)
	k.lathe([
		[-length * 0.52, radius * 0.74], [-length * 0.46, radius * 0.96],
		[-length * 0.20, radius], [length * 0.18, radius * 0.94],
		[length * 0.52, radius * 0.52], [length * 0.62, radius * 0.18],
	], pos, "z", n_seg, 0.85)
	k.livery(1, 0.28, 0.15, 0.15)
	k.lathe([
		[-length * 0.51, radius * 0.80], [-length * 0.42, radius * 1.01], [-length * 0.34, radius * 1.01],
	], pos, "z", n_seg, 0.85, false)
	k.paint(Color("#121518"), 0.85, 0.2, 0.5)
	k.cyl(radius * 0.68, 0.14, pos + Vector3(0.0, 0.0, -length * 0.50), "z", 12 if k.lod == 0 else 6)
	if k.lod == 0:
		k.paint(Color("#aeb6be"), 0.30, 0.68, 0.28)
		k.box(Vector3(radius * 0.65, radius * 0.42, length * 0.42), pos + Vector3(0.0, -radius * 0.92, -length * 0.12), 0.05)
		k.paint(Color("#15181c"), 0.85, 0.2, 0.5)
		k.box(Vector3(radius * 0.50, radius * 0.28, 0.08), pos + Vector3(0.0, -radius * 0.92, -length * 0.34), 0.0)
	var prop_z: float = pos.z - length * 0.58
	k.bright_steel()
	k.lathe([
		[-0.58, 0.04], [-0.42, radius * 0.24], [-0.12, radius * 0.34], [0.16, radius * 0.32],
	], Vector3(pos.x, pos.y, prop_z), "z", 12 if k.lod == 0 else 6, 1.0)
	for b: int in range(blades):
		var ang: float = TAU * float(b) / float(blades) + 0.35
		k.at(Vector3(pos.x, pos.y, prop_z), Vector3(0.0, 0.0, ang))
		k.paint(Color("#1f2328"), 0.36, 0.55, 0.16)
		k.box(Vector3(0.18, prop_r * 0.82, 0.045), Vector3(0.0, prop_r * 0.48, 0.0), 0.012 if k.lod == 0 else 0.0)
		if k.lod == 0:
			k.paint(Color("#e8b824"), 0.32, 0.05, 0.10)
			k.box(Vector3(0.16, prop_r * 0.14, 0.048), Vector3(0.0, prop_r * 0.92, 0.0), 0.01)
	k.home()


# 고바이패스 터보팬 제트 엔진(외피 카울링 + 금속 흡입구 립 + 오목 덕트 + 팬 날개 + 스피너 + 배기 노즐 + 파일론)
static func _turbofan_engine(k: MeshKit, pos: Vector3, radius: float, length: float, pylon_top: Vector3) -> void:
	var n_seg: int = 22 if k.lod == 0 else (12 if k.lod == 1 else 5)
	if k.lod >= 2:
		k.paint(Color("#eceff2"), 0.25, 0.22, 0.14)
		k.cyl(radius, length, pos, "z", n_seg)
		return
	k.paint(Color("#eceff2"), 0.25, 0.22, 0.14)
	k.lathe([
		[-length * 0.48, radius * 0.90], [-length * 0.36, radius * 1.03],
		[0.0, radius * 1.05], [length * 0.34, radius * 0.92], [length * 0.48, radius * 0.78],
	], pos, "z", n_seg, 0.9, false)
	k.livery(1, 0.26, 0.15, 0.12)
	k.lathe([[-length * 0.22, radius * 1.062], [length * 0.12, radius * 1.062]], pos, "z", n_seg, 0.9, false)
	# 금속 흡입구 립
	k.bright_steel()
	k.lathe([
		[-length * 0.50, radius * 0.84], [-length * 0.48, radius * 0.92], [-length * 0.41, radius * 0.99],
	], pos, "z", n_seg, 1.0, false)
	# 안쪽으로 파인 어두운 흡입구 덕트(inside=true) + 스피너 콘 + 터보팬 날개
	k.paint(Color("#1e2228"), 0.55, 0.45, 0.30)
	k.lathe([[-length * 0.50, radius * 0.83], [-length * 0.18, radius * 0.80]], pos, "z", n_seg, 1.0, false, true)
	k.paint(Color("#0c0e12"), 0.85, 0.2, 0.4)
	k.cyl(radius * 0.80, 0.08, pos + Vector3(0.0, 0.0, -length * 0.16), "z", n_seg)
	k.paint(Color("#20242a"), 0.35, 0.4, 0.15)
	k.lathe([[-length * 0.34, 0.03], [-length * 0.16, radius * 0.26]], pos, "z", 12, 1.0)
	var n_fan: int = 16 if k.lod == 0 else 8
	k.steel()
	for fi: int in range(n_fan):
		var fa: float = TAU * float(fi) / float(n_fan)
		k.at(pos + Vector3(0.0, 0.0, -length * 0.21), Vector3(0.0, 0.0, fa))
		k.box(Vector3(radius * 0.11, radius * 0.54, 0.05), Vector3(0.0, radius * 0.50, 0.0), 0.0)
	k.home()
	# 후방 티타늄 코어 배기 노즐 & 배기 콘
	k.paint(Color("#54504c"), 0.38, 0.85, 0.35)
	k.lathe([
		[length * 0.46, radius * 0.62], [length * 0.72, radius * 0.44], [length * 0.92, radius * 0.14],
	], pos, "z", n_seg, 0.9)
	# 날개 연결 파일론
	k.paint(Color("#dde2e8"), 0.30, 0.25, 0.15)
	var p_mid: Vector3 = (pos + Vector3(0.0, radius * 0.95, 0.0) + pylon_top) * 0.5
	var p_h: float = maxf(0.35, pylon_top.y - (pos.y + radius * 0.85))
	k.box(Vector3(radius * 0.28, p_h + 0.3, length * 0.72), Vector3(pos.x, p_mid.y, (pos.z + pylon_top.z) * 0.5), 0.05 if k.lod == 0 else 0.0)


# 착륙 장치(지면 Y=0.0에 바퀴 하단이 정확히 접지)
static func _landing_gear(k: MeshKit, ground_pos: Vector3, strut_h: float, wheel_r: float, tire_w: float, wheels_x: Array, wheels_z: Array, door_side: float = 0.0) -> void:
	var axle_y: float = wheel_r
	var gx: float = ground_pos.x
	var gz: float = ground_pos.z
	if k.lod >= 2:
		k.rubber()
		k.box(Vector3(tire_w * 2.2, wheel_r * 2.0, wheel_r * 2.0), Vector3(gx, wheel_r, gz), 0.0)
		return
	var strut_r: float = clampf(wheel_r * 0.24, 0.07, 0.24)
	k.steel()
	k.cyl(strut_r, strut_h * 0.68, Vector3(gx, axle_y + strut_h * 0.66, gz), "y", 10 if k.lod == 0 else 6)
	k.bright_steel()
	k.cyl(strut_r * 0.78, strut_h * 0.36, Vector3(gx, axle_y + strut_h * 0.18, gz), "y", 10 if k.lod == 0 else 6)
	k.steel()
	SeaAirModels._pipe(k, [
		Vector3(gx, axle_y + strut_h * 0.38, gz),
		Vector3(gx, axle_y + strut_h * 0.92, gz - strut_h * 0.42),
	], strut_r * 0.52, 5)
	if door_side != 0.0:
		k.paint(Color("#d4dae0"), 0.32, 0.35, 0.18)
		k.box(Vector3(0.08, strut_h * 0.72, wheel_r * 2.1), Vector3(gx + door_side * (strut_r * 2.2), axle_y + strut_h * 0.62, gz), 0.02)
	if wheels_z.size() > 1:
		k.steel()
		k.box(Vector3(strut_r * 1.5, strut_r * 1.5, absf(float(wheels_z[wheels_z.size() - 1]) - float(wheels_z[0])) + 0.2), Vector3(gx, axle_y, gz), 0.02)
	var w_seg: int = 16 if k.lod == 0 else 8
	for wz_v in wheels_z:
		var wz: float = gz + float(wz_v)
		if wheels_x.size() > 1:
			k.steel()
			k.cyl(strut_r * 0.65, absf(float(wheels_x[wheels_x.size() - 1]) - float(wheels_x[0])), Vector3(gx, axle_y, wz), "x", 8)
		for wx_v in wheels_x:
			var wx: float = gx + float(wx_v)
			k.rubber()
			k.cyl(wheel_r, tire_w, Vector3(wx, axle_y, wz), "x", w_seg, tire_w * 0.22 if k.lod == 0 else 0.0)
			k.bright_steel()
			k.cyl(wheel_r * 0.48, tire_w + 0.03, Vector3(wx, axle_y, wz), "x", 10 if k.lod == 0 else 6)


static func _plane_nav_lights(k: MeshKit, left_tip: Vector3, right_tip: Vector3, tail_tip: Vector3, top_b: Vector3, bot_b: Vector3, sz: float = 0.14) -> void:
	if k.lod >= 2:
		return
	k.glow(Color("#ff1810"), 0.50, false)
	k.ball(sz, left_tip, 8)
	k.glow(Color("#10f548"), 0.50, false)
	k.ball(sz, right_tip, 8)
	k.glow(Color("#f6faff"), 0.46, false)
	k.ball(sz * 0.9, tail_tip, 8)
	if k.lod == 0:
		k.glow(Color("#ff2218"), 0.48, false)
		k.ball(sz * 0.85, top_b, 6)
		k.ball(sz * 0.85, bot_b, 6)


# ==============================================================================
# 8. plane_1950_prop — 1950년대 4발 프로펠러 여객기 (35m)
# ==============================================================================
static func plane_1950_prop(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var fc_y: float = 3.25
	var rx: float = 1.68
	var ry: float = 1.76

	var fuse_st: Array = [
		[-17.50, 0.10, 0.10, 0.10, fc_y - 0.18],
		[-17.15, 0.58, 0.56, 0.52, fc_y - 0.15],
		[-16.20, 1.08, 1.02, 0.96, fc_y - 0.10],
		[-14.60, 1.46, 1.38, 1.32, fc_y - 0.04],
		[-12.20, rx, ry, ry * 0.96, fc_y],
		[-5.00, rx, ry, ry * 0.96, fc_y],
		[5.50, rx, ry, ry * 0.96, fc_y],
		[10.20, 1.44, 1.48, 1.30, fc_y + 0.15],
		[14.20, 0.92, 1.02, 0.72, fc_y + 0.42],
		[16.80, 0.36, 0.44, 0.28, fc_y + 0.65],
		[17.50, 0.12, 0.16, 0.12, fc_y + 0.72],
	]
	_fuselage_loft(k, fuse_st, 28, Color("#f2f0e8"), Color("#b8c0c8"), 0.78, 0.22, 0.16)

	# 동체 앞 곡면 바깥으로 또렷하게 감싸는 6면 조종석 앞유리
	_cockpit_visor(k, -15.35, -13.35, fc_y + 0.42, fc_y + 1.04, 1.32, 1.54, 0.55)
	if lod < 2:
		k.paint(Color("#1d2024"), 0.42, 0.10, 0.15)
		k.lathe([[-17.54, 0.08], [-17.15, 0.60], [-16.65, 0.92]], Vector3(0.0, fc_y - 0.14, 0.0), "z", 16 if lod == 0 else 8, 1.0)

	_fuselage_cheatline_and_windows(k, -11.4, 7.6, fc_y + 0.22, fc_y, rx, ry, 18, 0.42, 0.50, true)

	for s: float in [-1.0, 1.0]:
		_airfoil_wing(k, s, [
			[0.9, fc_y - 1.15, -4.4, 5.4, 0.15, 0.0],
			[4.5, fc_y - 0.92, -4.1, 4.9, 0.14, 0.0],
			[10.2, fc_y - 0.42, -3.5, 3.8, 0.12, 0.0],
			[16.2, fc_y + 0.12, -2.7, 2.5, 0.10, 0.0],
			[18.7, fc_y + 0.34, -2.1, 1.6, 0.09, 0.0],
			[19.1, fc_y + 0.38, -1.8, 0.95, 0.08, 0.0],
		], Color("#c4cbd2"), 0.24, 0.76, 0.16, true)
		if lod == 0:
			k.rubber()
			SeaAirModels._pipe(k, [
				Vector3(s * 2.0, fc_y - 1.08, -4.35), Vector3(s * 10.2, fc_y - 0.42, -3.54),
				Vector3(s * 18.4, fc_y + 0.31, -2.18),
			], 0.09, 6)
		_prop_nacelle(k, Vector3(s * 4.9, fc_y - 0.85, -4.85), 0.82, 3.85, 2.15, 3)
		_prop_nacelle(k, Vector3(s * 9.8, fc_y - 0.44, -4.25), 0.78, 3.60, 2.05, 3)
		if lod == 0:
			k.glow(Color("#fff6dc"), 0.65, true)
			k.ball(0.14, Vector3(s * 12.6, fc_y - 0.20, -3.22), 6)

	for s: float in [-1.0, 1.0]:
		_airfoil_wing(k, s, [
			[0.35, fc_y + 0.65, 13.0, 3.2, 0.11, 0.0],
			[4.2, fc_y + 0.82, 13.8, 2.1, 0.10, 0.0],
			[6.2, fc_y + 0.90, 14.3, 1.3, 0.09, 0.0],
		], Color("#c4cbd2"), 0.24, 0.76, 0.14, true)
	_vertical_tail(k, [
		[fc_y + 0.65, 11.4, 5.6, 0.12], [fc_y + 1.85, 12.8, 4.4, 0.11],
		[fc_y + 4.40, 13.9, 3.2, 0.10], [fc_y + 6.40, 14.6, 2.1, 0.09], [fc_y + 7.15, 15.1, 1.2, 0.08],
	], 1, Color.WHITE, true)
	_dorsal_fillet(k, fc_y + 1.30, fc_y + 2.35, 7.6, 12.6, 0.26, Color("#f2f0e8"))

	_landing_gear(k, Vector3(0.0, 0.0, -13.6), fc_y - 1.55, 0.42, 0.22, [-0.24, 0.24], [0.0], 1.0)
	for s: float in [-1.0, 1.0]:
		_landing_gear(k, Vector3(s * 4.9, 0.0, -3.4), fc_y - 1.55, 0.64, 0.32, [-0.34, 0.34], [0.0], -s)

	_plane_nav_lights(k, Vector3(-19.1, fc_y + 0.38, -1.6), Vector3(19.1, fc_y + 0.38, -1.6), Vector3(0.0, fc_y + 0.72, 17.55), Vector3(0.0, fc_y + ry + 0.12, -2.5), Vector3(0.0, fc_y - ry - 0.08, 2.0), 0.15)
	if lod == 0:
		k.steel()
		k.box(Vector3(0.06, 0.55, 0.45), Vector3(0.0, fc_y + ry + 0.22, -7.8), 0.01)
		SeaAirModels._pipe(k, [Vector3(0.0, fc_y + ry + 0.48, -7.8), Vector3(0.0, fc_y + 6.3, 14.8)], 0.018, 4)
	return k


# ==============================================================================
# 9. plane_1975_narrow — 1975년대 쌍발 협동체 제트 여객기 (38m, 날개폭 34.5m)
# ==============================================================================
static func plane_1975_narrow(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var fc_y: float = 3.55
	var rx: float = 1.88
	var ry: float = 1.98

	var fuse_st: Array = [
		[-19.00, 0.10, 0.10, 0.10, fc_y - 0.35],
		[-18.45, 0.62, 0.60, 0.56, fc_y - 0.28],
		[-17.20, 1.24, 1.18, 1.10, fc_y - 0.18],
		[-15.20, 1.68, 1.72, 1.62, fc_y - 0.05],
		[-12.60, rx, ry, ry * 0.96, fc_y],
		[7.50, rx, ry, ry * 0.96, fc_y],
		[12.00, 1.60, 1.70, 1.42, fc_y + 0.18],
		[16.20, 0.92, 1.10, 0.68, fc_y + 0.52],
		[18.50, 0.34, 0.42, 0.28, fc_y + 0.85],
		[19.00, 0.14, 0.16, 0.14, fc_y + 0.92],
	]
	_fuselage_loft(k, fuse_st, 28, Color("#f4f6f8"), Color("#c0c7ce"), 0.55, 0.20, 0.12)
	# 조종석 랩어라운드 6면 앞유리
	_cockpit_visor(k, -16.85, -14.70, fc_y + 0.35, fc_y + 1.02, 1.40, 1.68, 0.65)
	_fuselage_cheatline_and_windows(k, -12.6, 8.8, fc_y + 0.34, fc_y, rx, ry, 24, 0.34, 0.44, true)
	# 날개-동체 하부 페어링 벌지
	if lod < 2:
		k.paint(Color("#d8dee4"), 0.28, 0.25, 0.14)
		k.box(Vector3(rx * 2.08, 1.25, 9.6), Vector3(0.0, fc_y - 1.42, -0.5), 0.35 if lod == 0 else 0.0)

	# 26도 후퇴익 + 상반각 + 윙렛 + 플랩 경계선 + 플랩 카누 + 쌍발 터보팬
	for s: float in [-1.0, 1.0]:
		_airfoil_wing(k, s, [
			[1.1, fc_y - 1.15, -4.6, 6.4, 0.14, 0.0],
			[5.4, fc_y - 0.78, -2.5, 4.9, 0.12, 0.0],
			[11.4, fc_y - 0.18, 0.4, 3.2, 0.10, 0.0],
			[16.8, fc_y + 0.38, 3.0, 1.7, 0.09, 0.0],
			[17.3, fc_y + 1.95, 3.9, 0.95, 0.08, 1.32],
		], Color("#d2d8de"), 0.24, 0.45, 0.12, true)
		_flap_canoes(k, s, [
			[5.0, fc_y - 0.98, 2.0, 0.24, 2.4],
			[8.8, fc_y - 0.60, 2.8, 0.20, 2.1],
			[12.4, fc_y - 0.24, 3.7, 0.17, 1.8],
		])
		# 주날개 아래 고바이패스 터보팬 엔진 1기씩 (총 2발)
		_turbofan_engine(k, Vector3(s * 5.6, fc_y - 1.65, -3.55), 0.96, 3.65, Vector3(s * 5.6, fc_y - 0.65, -2.1))
		if lod == 0:
			k.glow(Color("#fff6dc"), 0.65, true)
			k.ball(0.15, Vector3(s * 2.5, fc_y - 1.05, -4.0), 6)

	# 후퇴 수평 꼬리날개 + 수직 꼬리날개(회사 색) + APU 배기구
	for s: float in [-1.0, 1.0]:
		_airfoil_wing(k, s, [
			[0.35, fc_y + 0.65, 14.0, 3.4, 0.10, 0.0],
			[4.2, fc_y + 0.92, 16.0, 2.0, 0.09, 0.0],
			[6.4, fc_y + 1.08, 17.2, 1.15, 0.08, 0.0],
		], Color("#d2d8de"), 0.24, 0.45, 0.12, true)
	_vertical_tail(k, [
		[fc_y + 0.72, 11.8, 6.2, 0.11], [fc_y + 2.40, 13.5, 4.9, 0.10],
		[fc_y + 5.60, 15.8, 3.2, 0.09], [fc_y + 7.90, 17.4, 1.9, 0.08],
	], 1, Color.WHITE, true)
	_dorsal_fillet(k, fc_y + 1.40, fc_y + 2.45, 8.2, 13.0, 0.28, Color("#f4f6f8"))
	if lod < 2:
		k.paint(Color("#2a2e34"), 0.55, 0.75, 0.35)
		k.cyl(0.16, 0.55, Vector3(0.0, fc_y + 0.92, 19.05), "z", 8)

	# 삼륜 착륙 장치 (지면 Y=0.0 정확 접지)
	_landing_gear(k, Vector3(0.0, 0.0, -14.8), fc_y - 1.75, 0.42, 0.22, [-0.24, 0.24], [0.0], 1.0)
	for s: float in [-1.0, 1.0]:
		_landing_gear(k, Vector3(s * 3.1, 0.0, 0.4), fc_y - 1.85, 0.62, 0.34, [-0.36, 0.36], [0.0], s)

	_plane_nav_lights(k, Vector3(-17.3, fc_y + 0.42, 3.2), Vector3(17.3, fc_y + 0.42, 3.2), Vector3(0.0, fc_y + 0.92, 19.15), Vector3(0.0, fc_y + ry + 0.14, -2.0), Vector3(0.0, fc_y - ry - 0.15, 2.5), 0.15)
	return k


# ==============================================================================
# 10. plane_1975_wide — 1975년대 4발 광동체 여객기 (68m, 날개폭 62m, 2층 앞등 혹)
# ==============================================================================
static func plane_1975_wide(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var fc_y: float = 5.15
	var rx: float = 3.25
	var ry: float = 3.30

	# 앞부분에 상징적인 2층 조종실·상층 객실 혹(Hump)이 솟은 광동체 loft (길이 68m: -34 ~ +34)
	var fuse_st: Array = [
		[-34.0, 0.14, 0.14, 0.14, fc_y - 0.85],
		[-33.0, 1.05, 0.98, 0.92, fc_y - 0.72],
		[-30.5, 2.15, 2.10, 1.88, fc_y - 0.42],
		[-27.5, 2.88, 3.65, 2.65, fc_y - 0.12], # 조종석 2층 혹 시작
		[-23.5, 3.18, 4.55, 3.10, fc_y],        # 상층 객실 최고 높이
		[-14.0, rx, 4.50, 3.25, fc_y],          # 상층 객실 유지
		[-8.5, rx, 3.85, 3.28, fc_y],           # 2층 혹 하강 경사
		[-3.5, rx, ry, 3.28, fc_y],             # 주 객실 1층 원형 동체
		[15.0, rx, ry, 3.28, fc_y],
		[23.0, 2.65, 2.85, 2.20, fc_y + 0.45],
		[29.5, 1.45, 1.75, 1.05, fc_y + 1.25],
		[33.2, 0.52, 0.65, 0.38, fc_y + 1.85],
		[34.0, 0.18, 0.22, 0.18, fc_y + 1.98],
	]
	_fuselage_loft(k, fuse_st, 30, Color("#f5f7f9"), Color("#bfc7cf"), 0.58, 0.20, 0.12)

	# 2층 높은 조종석 앞유리 + 2층 상층 객실 창 + 1층 전체 객실 창(밤에 2층 불빛이 빛남!)
	_cockpit_visor(k, -28.65, -25.60, fc_y + 2.85, fc_y + 3.68, 1.95, 2.42, 0.85)
	_fuselage_cheatline_and_windows(k, -28.0, 18.5, fc_y + 0.55, fc_y, rx, ry, 34, 0.40, 0.52, true)
	# 상층 2층 객실 창문(z = -24.2 ~ -14.2)
	if lod < 2:
		SeaAirModels._window_row_x(k, -1.0, 2.38, fc_y + 2.95, -24.2, -14.2, 10, 0.38, 0.46, true)
		SeaAirModels._window_row_x(k, 1.0, 2.38, fc_y + 2.95, -24.2, -14.2, 10, 0.38, 0.46, true)
		# 하부 날개-동체 페어링
		k.paint(Color("#d8dee4"), 0.28, 0.25, 0.14)
		k.box(Vector3(rx * 2.15, 2.0, 18.5), Vector3(0.0, fc_y - 2.35, -1.0), 0.55 if lod == 0 else 0.0)

	# 35도 후퇴 대형 주날개 (폭 62m) + 윙렛 + 4발 대형 터보팬 + 플랩 카누
	for s: float in [-1.0, 1.0]:
		_airfoil_wing(k, s, [
			[2.2, fc_y - 1.95, -9.8, 13.8, 0.14, 0.0],
			[10.8, fc_y - 1.15, -3.5, 9.8, 0.12, 0.0],
			[21.2, fc_y - 0.10, 4.2, 5.8, 0.10, 0.0],
			[30.2, fc_y + 0.82, 10.8, 2.9, 0.09, 0.0],
			[31.0, fc_y + 3.35, 12.2, 1.65, 0.08, 1.28],
		], Color("#d2d8de"), 0.24, 0.42, 0.12, true)
		_flap_canoes(k, s, [
			[9.2, fc_y - 1.55, 5.5, 0.35, 3.8],
			[15.2, fc_y - 0.95, 7.6, 0.30, 3.2],
			[21.0, fc_y - 0.35, 9.6, 0.26, 2.8],
			[26.2, fc_y + 0.15, 11.4, 0.22, 2.4],
		])
		# 내측 & 외측 4발 터보팬 엔진
		_turbofan_engine(k, Vector3(s * 11.2, fc_y - 2.65, -5.2), 1.42, 5.4, Vector3(s * 11.2, fc_y - 1.05, -2.5))
		_turbofan_engine(k, Vector3(s * 20.6, fc_y - 1.55, 2.6), 1.38, 5.2, Vector3(s * 20.6, fc_y - 0.05, 4.5))
		if lod == 0:
			k.glow(Color("#fff6dc"), 0.68, true)
			k.ball(0.22, Vector3(s * 4.5, fc_y - 1.75, -8.2), 6)

	# 수평 꼬리날개 + 웅장한 대형 수직 꼬리날개
	for s: float in [-1.0, 1.0]:
		_airfoil_wing(k, s, [
			[0.7, fc_y + 1.55, 24.5, 6.2, 0.10, 0.0],
			[7.2, fc_y + 2.05, 28.5, 3.6, 0.09, 0.0],
			[11.4, fc_y + 2.38, 31.2, 2.0, 0.08, 0.0],
		], Color("#d2d8de"), 0.24, 0.42, 0.12, true)
	_vertical_tail(k, [
		[fc_y + 1.55, 21.2, 11.2, 0.11], [fc_y + 4.80, 24.5, 8.6, 0.10],
		[fc_y + 10.50, 29.0, 5.2, 0.09], [fc_y + 14.40, 32.0, 3.2, 0.08],
	], 1, Color.WHITE, true)
	_dorsal_fillet(k, fc_y + 2.60, fc_y + 4.20, 16.5, 23.0, 0.42, Color("#f5f7f9"))

	# 대형 5지주 18륜 착륙 장치 (지면 Y=0.0 정확 접지)
	_landing_gear(k, Vector3(0.0, 0.0, -25.8), fc_y - 2.6, 0.62, 0.34, [-0.42, 0.42], [0.0], 1.0)
	for s: float in [-1.0, 1.0]:
		_landing_gear(k, Vector3(s * 5.6, 0.0, 1.2), fc_y - 2.75, 0.72, 0.36, [-0.46, 0.46], [-0.82, 0.82], s)
		if lod < 2:
			_landing_gear(k, Vector3(s * 2.1, 0.0, 4.4), fc_y - 2.95, 0.72, 0.36, [-0.44, 0.44], [-0.82, 0.82], 0.0)

	_plane_nav_lights(k, Vector3(-31.0, fc_y + 0.90, 11.2), Vector3(31.0, fc_y + 0.90, 11.2), Vector3(0.0, fc_y + 1.98, 34.15), Vector3(0.0, fc_y + 4.65, -18.0), Vector3(0.0, fc_y - 3.35, 3.0), 0.22)
	return k


# ==============================================================================
# 11. plane_2000_cargo — 2000년대 대형 화물기 (64m, 고익 + T자 꼬리 + 창문 없음 + 큰 화물문)
# ==============================================================================
static func plane_2000_cargo(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var fc_y: float = 4.35   # 화물 적재가 쉽도록 지면에 가깝게 낮춘 동체
	var rx: float = 3.35
	var ry_t: float = 3.45
	var ry_b: float = 2.65   # 넓은 화물창 바닥을 위한 납작한 하부 단면

	# 1) 육중한 광동체 화물기 동체 (길이 64m: -32 ~ +32, 뒤쪽은 화물 램프용으로 위로 솟음)
	var fuse_st: Array = [
		[-32.0, 0.16, 0.16, 0.16, fc_y - 0.55],
		[-30.8, 1.28, 1.22, 1.05, fc_y - 0.45],
		[-28.0, 2.48, 2.38, 1.95, fc_y - 0.22],
		[-24.0, 3.18, 3.25, 2.50, fc_y - 0.06],
		[-18.0, rx, ry_t, ry_b, fc_y],
		[12.0, rx, ry_t, ry_b, fc_y],
		[19.5, 2.88, 3.15, 1.75, fc_y + 0.72], # 후방 상향 화물 램프 경사
		[26.5, 1.85, 2.15, 0.95, fc_y + 1.85],
		[31.2, 0.72, 0.92, 0.45, fc_y + 2.65],
		[32.0, 0.20, 0.26, 0.20, fc_y + 2.78],
	]
	_fuselage_loft(k, fuse_st, 28, Color("#e4e8ec"), Color("#8e98a2"), 0.35, 0.28, 0.22)

	# 높은 조종석 앞유리 (객실 창문은 절대 넣지 않음 — 화물기 정체성!)
	_cockpit_visor(k, -28.60, -25.40, fc_y + 1.68, fc_y + 2.48, 2.12, 2.65, 0.78)
	# 회사 색 화물기 띠 (창문 없이 깔끔하고 굵은 2줄 리버리)
	_fuselage_cheatline_and_windows(k, -22.5, 14.5, fc_y + 0.15, fc_y, rx, ry_t, 0, 0.0, 0.0, false)
	if lod < 2:
		k.livery(2, 0.28, 0.12, 0.16)
		for s: float in [-1.0, 1.0]:
			k.box(Vector3(0.06, 0.42, 38.0), Vector3(s * (rx + 0.012), fc_y - 0.45, -4.0), 0.0)

	# 큰 화물문(앞측면 초대형 상향 화물 도어 + 기수 바이저 이음새 + 후방 화물 램프 도어!)
	if lod < 2:
		# 좌현 대형 주 화물문(폭 7.8m x 높이 3.4m, 짙은 테두리 + 노란 경고선 + 상단 유압 경첩)
		k.paint(Color("#252c34"), 0.55, 0.35, 0.30)
		k.box(Vector3(0.10, 3.45, 7.90), Vector3(-rx - 0.01, fc_y + 0.45, -13.5), 0.02)
		k.paint(Color("#d8dde2"), 0.32, 0.20, 0.22)
		k.box(Vector3(0.11, 3.22, 7.65), Vector3(-rx - 0.005, fc_y + 0.45, -13.5), 0.02)
		k.paint(Color("#e6b022"), 0.35, 0.05, 0.15)
		k.box(Vector3(0.12, 0.18, 7.85), Vector3(-rx - 0.012, fc_y - 1.18, -13.5), 0.0)
		if lod == 0:
			# 화물문 상단 대형 경첩 5개 + 기수 힌지선
			k.steel()
			for hz: float in [-16.6, -15.05, -13.5, -11.95, -10.4]:
				k.box(Vector3(0.24, 0.32, 0.34), Vector3(-rx - 0.04, fc_y + 2.15, hz), 0.03)
			# 후방 하부 대형 화물 램프 도어 윤곽
			k.paint(Color("#2c343c"), 0.58, 0.30, 0.35)
			k.at(Vector3(0.0, fc_y + 0.12, 22.8), Vector3(0.24, 0.0, 0.0))
			k.box(Vector3(4.2, 0.16, 8.8), Vector3.ZERO, 0.02)
			k.paint(Color("#e6b022"), 0.35, 0.05, 0.15)
			k.box(Vector3(4.35, 0.18, 0.24), Vector3(0.0, 0.0, -4.3), 0.0)
			k.home()

	# 고익 대형 주날개 (폭 64m, 약간의 하반각 -2도, 28도 후퇴각, 높은 윙렛, 4발 터보팬) + 측면 스폰슨 포드
	var wing_y: float = fc_y + 2.95
	for s: float in [-1.0, 1.0]:
		# 스폰슨 포드를 좌우 정확한 위치에 배치
		k.at(Vector3(s * (rx + 0.55), 0.0, 0.0))
		k.paint(Color("#cfd6dd"), 0.30, 0.25, 0.22)
		if lod >= 2:
			k.box(Vector3(1.85, 2.0, 16.0), Vector3(0.0, fc_y - 1.65, 2.0), 0.0)
		else:
			k.extrude(MeshKit.body_profile(1.95, fc_y - 2.65, fc_y - 0.55, 0.45, 0.35, 4), -6.5, 11.5, 0.5, [
				[-7.8, 0.25, 0.55, 0.5], [-4.8, 1.0, 1.0, 0.0],
				[8.8, 1.0, 1.0, 0.0], [12.2, 0.22, 0.50, 0.5],
			])
		k.home()

		_airfoil_wing(k, s, [
			[1.8, wing_y, -8.8, 11.8, 0.14, 0.0],
			[11.2, wing_y - 0.32, -3.6, 8.6, 0.12, 0.0],
			[21.8, wing_y - 0.68, 2.2, 5.2, 0.10, 0.0],
			[31.0, wing_y - 0.98, 7.2, 2.7, 0.09, 0.0],
			[31.9, wing_y + 1.95, 8.8, 1.55, 0.08, 1.32],
		], Color("#c8d0d8"), 0.28, 0.35, 0.18, true)
		_flap_canoes(k, s, [
			[9.4, wing_y - 0.62, 4.2, 0.32, 3.6],
			[15.8, wing_y - 0.82, 5.6, 0.28, 3.2],
			[22.4, wing_y - 1.02, 7.0, 0.24, 2.6],
		])
		# 고익 아래 4발 대형 터보팬 엔진
		_turbofan_engine(k, Vector3(s * 10.6, wing_y - 2.05, -4.8), 1.44, 5.3, Vector3(s * 10.6, wing_y - 0.30, -2.2))
		_turbofan_engine(k, Vector3(s * 20.4, wing_y - 2.30, 0.6), 1.38, 5.1, Vector3(s * 20.4, wing_y - 0.65, 2.5))
		if lod == 0:
			k.glow(Color("#fff6dc"), 0.68, true)
			k.ball(0.20, Vector3(s * (rx + 0.65), fc_y - 1.6, -7.2), 6)

	# 상징적인 대형 T-Tail (높은 수직 꼬리 + 최상단 수평 꼬리!)
	var tail_top_y: float = fc_y + 15.2
	_vertical_tail(k, [
		[fc_y + 2.55, 20.5, 10.6, 0.11], [fc_y + 6.50, 23.8, 8.4, 0.10],
		[fc_y + 11.80, 27.6, 6.2, 0.09], [tail_top_y, 30.2, 5.2, 0.09],
	], 1, Color.WHITE, true)
	_dorsal_fillet(k, fc_y + 3.10, fc_y + 4.80, 15.0, 22.0, 0.45, Color("#e4e8ec"))
	# T-Tail 최상단 수평 꼬리날개 + 교차점 페어링 불릿
	for s: float in [-1.0, 1.0]:
		_airfoil_wing(k, s, [
			[0.35, tail_top_y - 0.25, 29.8, 5.2, 0.10, 0.0],
			[6.2, tail_top_y - 0.42, 32.8, 3.4, 0.09, 0.0],
			[10.8, tail_top_y - 0.58, 35.0, 2.0, 0.08, 0.0],
		], Color("#c8d0d8"), 0.28, 0.35, 0.16, true)
	if lod < 2:
		k.livery(2, 0.26, 0.15, 0.12)
		k.lathe([[-3.2, 0.12], [-1.5, 0.68], [2.4, 0.62], [3.6, 0.14]], Vector3(0.0, tail_top_y - 0.15, 32.2), "z", 12, 1.0)

	# 다륜 중화물 착륙 장치 (스폰슨 아래 6륜 탠덤 보기 좌우 + 쌍륜 노즈 기어, 지면 Y=0.0 정확 접지)
	_landing_gear(k, Vector3(0.0, 0.0, -24.5), fc_y - 2.35, 0.58, 0.34, [-0.42, 0.42], [0.0], 1.0)
	for s: float in [-1.0, 1.0]:
		_landing_gear(k, Vector3(s * (rx + 0.62), 0.0, 1.8), fc_y - 2.50, 0.66, 0.38, [-0.46, 0.46], [-1.65, 0.0, 1.65], 0.0)

	_plane_nav_lights(k, Vector3(-31.9, wing_y - 0.95, 7.6), Vector3(31.9, wing_y - 0.95, 7.6), Vector3(0.0, tail_top_y - 0.15, 35.85), Vector3(0.0, tail_top_y + 0.58, 31.8), Vector3(0.0, fc_y - ry_b - 0.15, -4.0), 0.22)
	return k


# ==============================================================================
# 12. plane_2035_vtol — 2035년 전기 수직이착륙 화물기 (18m, 날개폭 19.4m, 6틸트로터)
# ==============================================================================
static func plane_2035_vtol(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var fc_y: float = 2.45
	var rx: float = 1.65
	var ry_t: float = 1.48
	var ry_b: float = 1.15

	# 1) 미래형 복합소재 유선형 화물 동체(길이 18.0m: -9.0 ~ +9.0)
	var fuse_st: Array = [
		[-9.00, 0.12, 0.10, 0.10, fc_y - 0.22],
		[-8.40, 0.72, 0.58, 0.50, fc_y - 0.18],
		[-7.10, 1.32, 1.12, 0.90, fc_y - 0.08],
		[-5.20, rx, ry_t, ry_b, fc_y],
		[2.20, rx, ry_t, ry_b, fc_y],
		[5.20, 1.35, 1.25, 0.75, fc_y + 0.22],
		[7.80, 0.68, 0.72, 0.38, fc_y + 0.45],
		[9.00, 0.18, 0.22, 0.16, fc_y + 0.55],
	]
	_fuselage_loft(k, fuse_st, 28, Color("#f2f6fa"), Color("#283442"), 0.32, 0.18, 0.08)

	# 파노라마 랩어라운드 캐노피 바이저 + 시안 자율/전기 상태등
	_cockpit_visor(k, -7.85, -5.25, fc_y + 0.20, fc_y + 0.98, 1.28, 1.62, 0.85)
	if lod < 2:
		# 동체 측면 회사 색 유선형 리본 + 시안 전기 상태 띠 + 화물창 측면 해치 윤곽
		for s: float in [-1.0, 1.0]:
			k.livery(1, 0.20, 0.15, 0.06)
			SeaAirModels._pipe(k, [
				Vector3(s * 1.48, fc_y - 0.25, -6.2),
				Vector3(s * 1.68, fc_y - 0.12, -2.5),
				Vector3(s * 1.68, fc_y - 0.05, 2.4),
				Vector3(s * 1.28, fc_y + 0.15, 5.4),
			], 0.14, 6)
			k.glow(Color("#1ee8ff"), 0.46, false)
			SeaAirModels._pipe(k, [
				Vector3(s * 1.56, fc_y + 0.08, -5.5),
				Vector3(s * 1.70, fc_y + 0.12, 2.2),
			], 0.045, 5)
		# 좌현 화물 적재 도어 프레임 (창문 없음 — 전기 화물 VTOL!)
		if lod == 0:
			k.paint(Color("#242e38"), 0.48, 0.30, 0.12)
			k.box(Vector3(0.08, 1.35, 3.85), Vector3(-rx - 0.01, fc_y - 0.10, -0.5), 0.02)
			k.paint(Color("#e8eef4"), 0.22, 0.10, 0.08)
			k.box(Vector3(0.09, 1.22, 3.70), Vector3(-rx - 0.005, fc_y - 0.10, -0.5), 0.02)
			k.paint(Color("#e6b022"), 0.30, 0.05, 0.08)
			k.box(Vector3(0.10, 0.10, 3.80), Vector3(-rx - 0.012, fc_y - 0.72, -0.5), 0.0)

	# 2) 고익 유선형 후퇴 주날개 (폭 19.4m, 윙렛 + 플랩 경계선) + 쌍동 테일 붐 + V-Tail
	var wing_y: float = fc_y + 1.32
	for s: float in [-1.0, 1.0]:
		_airfoil_wing(k, s, [
			[0.7, wing_y, -2.2, 3.2, 0.14, 0.0],
			[4.2, wing_y + 0.18, -1.6, 2.6, 0.12, 0.0],
			[7.8, wing_y + 0.36, -0.8, 1.8, 0.10, 0.0],
			[9.4, wing_y + 0.45, -0.3, 1.25, 0.09, 0.0],
			[9.7, wing_y + 1.55, 0.35, 0.72, 0.08, 1.28],
		], Color("#eef2f6"), 0.20, 0.20, 0.06, true)

		# 좌우 쌍동 테일 붐 (날개 아래~뒤쪽 꼬리까지 매끈하게 연결)
		var boom_x: float = s * 3.85
		k.paint(Color("#dde4ec"), 0.22, 0.22, 0.08)
		if lod >= 2:
			k.box(Vector3(0.45, 0.45, 11.2), Vector3(boom_x, wing_y - 0.05, 2.2), 0.0)
		else:
			k.lathe([
				[-3.6, 0.08], [-2.8, 0.30], [3.5, 0.28], [6.6, 0.24], [7.6, 0.10],
			], Vector3(boom_x, wing_y - 0.05, 0.2), "z", 12 if lod == 0 else 6, 1.0)

		# 역 V-Tail (쌍동 붐 끝에서 위로 모여 중앙 연결 — 미래형 eVTOL 실루엣!)
		_airfoil_wing(k, s, [
			[0.05, wing_y + 2.55, 6.2, 1.55, 0.10, 0.56],
			[3.85, wing_y + 0.05, 5.5, 1.95, 0.11, 0.56],
		], Color("#f2f6fa"), 0.22, 0.18, 0.06, false)
		# V-Tail 회사 색 외측 장식 팁
		if lod < 2:
			k.livery(1, 0.22, 0.15, 0.06)
			k.box(Vector3(0.20, 0.85, 1.85), Vector3(boom_x, wing_y + 0.42, 6.45), 0.04)

		# 6기의 전기 틸트로터 추진 포드 (좌우 각 3기: 앞내측 틸트·앞외측 틸트·후방 수직 리프트!)
		_vtol_rotor_pod(k, Vector3(boom_x, wing_y + 0.02, -3.55), 0.34, 1.55, 1.75, 0.0)       # 전방 순항 자세
		_vtol_rotor_pod(k, Vector3(s * 7.45, wing_y + 0.36, -2.15), 0.30, 1.45, 1.65, -0.45)  # 틸트 전환 자세
		_vtol_rotor_pod(k, Vector3(boom_x, wing_y + 0.12, 3.85), 0.30, 1.35, 1.60, -PI * 0.5) # 수직 이착륙 리프트 자세

	# 3) 유선형 휠 스패츠(페어링) 착륙 장치 (지면 Y=0.0 정확 접지!)
	_landing_gear(k, Vector3(0.0, 0.0, -6.4), fc_y - 1.15, 0.34, 0.20, [0.0], [0.0], 0.0)
	for s: float in [-1.0, 1.0]:
		_landing_gear(k, Vector3(s * 2.15, 0.0, 0.85), fc_y - 0.95, 0.42, 0.24, [-0.18, 0.18], [0.0], 0.0)
		if lod < 2:
			# 동체에서 메인 기어로 뻗는 유선형 카본 다리 페어링
			k.paint(Color("#283442"), 0.32, 0.35, 0.12)
			SeaAirModels._pipe(k, [Vector3(s * 1.45, fc_y - 0.72, 0.85), Vector3(s * 2.15, 0.75, 0.85)], 0.14, 6)

	_plane_nav_lights(k, Vector3(-9.7, wing_y + 1.55, 0.55), Vector3(9.7, wing_y + 1.55, 0.55), Vector3(0.0, wing_y + 2.58, 7.80), Vector3(0.0, fc_y + ry_t + 0.12, -2.8), Vector3(0.0, fc_y - ry_b - 0.10, 1.2), 0.13)
	if lod == 0:
		k.glow(Color("#fff8e4"), 0.65, true)
		k.ball(0.14, Vector3(0.0, fc_y - 0.65, -8.55), 6)
	return k


# 전기 VTOL용 틸트로터 추진 포드(tilt_x: 0=전방 순항, -PI/2=수직 이착륙)
static func _vtol_rotor_pod(k: MeshKit, pos: Vector3, r: float, length: float, rotor_r: float, tilt_x: float) -> void:
	if k.lod >= 2:
		k.paint(Color("#2a3542"), 0.30, 0.40, 0.10)
		k.at(pos, Vector3(tilt_x, 0.0, 0.0))
		k.cyl(r, length, Vector3.ZERO, "z", 5)
		k.home()
		return
	k.at(pos, Vector3(tilt_x, 0.0, 0.0))
	# 유선형 전기모터 나셀
	k.paint(Color("#2b3644"), 0.28, 0.45, 0.10)
	k.lathe([
		[-length * 0.55, r * 0.35], [-length * 0.38, r * 0.95],
		[0.0, r], [length * 0.45, r * 0.72], [length * 0.62, r * 0.18],
	], Vector3.ZERO, "z", 14 if k.lod == 0 else 8, 1.0)
	# 시안 전기 상태 링
	k.glow(Color("#1ee8ff"), 0.42, false)
	k.cyl(r * 1.03, 0.12, Vector3(0.0, 0.0, -length * 0.15), "z", 14 if k.lod == 0 else 8)
	# 5엽 저소음 복합재 프로프로터 날개
	var hub_z: float = -length * 0.58
	k.bright_steel()
	k.lathe([[-0.28, 0.03], [0.05, r * 0.48]], Vector3(0.0, 0.0, hub_z), "z", 10 if k.lod == 0 else 6, 1.0)
	var n_blades: int = 5 if k.lod == 0 else 3
	for bi: int in range(n_blades):
		var ba: float = TAU * float(bi) / float(n_blades) + 0.25
		var keep: Transform3D = k.xf
		k.xf = k.xf * Transform3D(Basis(Vector3.FORWARD, ba), Vector3(0.0, 0.0, hub_z))
		k.paint(Color("#1a2028"), 0.30, 0.40, 0.08)
		k.box(Vector3(0.14, rotor_r * 0.85, 0.032), Vector3(0.0, rotor_r * 0.48, 0.0), 0.01 if k.lod == 0 else 0.0)
		if k.lod == 0:
			k.livery(1, 0.25, 0.10, 0.05)
			k.box(Vector3(0.13, rotor_r * 0.14, 0.036), Vector3(0.0, rotor_r * 0.92, 0.0), 0.008)
		k.xf = keep
	k.home()
