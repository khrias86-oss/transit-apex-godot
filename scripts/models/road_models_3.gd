extends RefCounted

# 도로 차량 모형 묶음 3: 화물 트럭 6종
#   truck_1950_box, truck_1950_flat, truck_1975_tank,
#   truck_1975_container, truck_2000_reefer, truck_2020_ev

# ===== 트럭 공통 부품(섀시·캡 3시대·후면 도어·화물) =====

# 사다리형 트럭 섀시 프레임(C채널 좌우 레일 + 크로스멤버 + 연료탱크 + 배기관 + 흙받이)
static func truck_chassis(k: MeshKit, z_f: float, z_r: float, y_rail: float, fuel_z: float, rear_axles: Array, hw: float = 1.18) -> void:
	k.iron()
	var length: float = z_r - z_f
	var zm: float = (z_f + z_r) * 0.5
	for sx: float in [-0.46, 0.46]:
		k.box(Vector3(0.11, 0.22, length), Vector3(sx, y_rail, zm), 0.015)
	if k.lod >= 2:
		return
	# 크로스멤버
	var n_cross: int = 5 if k.lod == 0 else 3
	for i: int in range(n_cross):
		var cz: float = lerpf(z_f + 0.45, z_r - 0.35, float(i) / float(n_cross - 1))
		k.box(Vector3(0.92, 0.14, 0.12), Vector3(0, y_rail, cz), 0.01)
	# 원통형 연료탱크(좌) + 공압 탱크/배터리함(우)
	k.steel()
	k.cyl(0.24, 1.05, Vector3(-0.78, y_rail - 0.06, fuel_z), "z", 14, 0.03)
	if k.lod == 0:
		k.iron()
		for dz: float in [-0.34, 0.34]:
			k.cyl(0.255, 0.04, Vector3(-0.78, y_rail - 0.06, fuel_z + dz), "z", 14)
	k.iron()
	k.box(Vector3(0.36, 0.34, 0.72), Vector3(0.76, y_rail - 0.06, fuel_z), 0.02)
	# 뒤 바퀴 흙받이(머드플랩) + 후면 언더라이드 범퍼
	k.rubber()
	var last_ax: float = float(rear_axles[rear_axles.size() - 1])
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(0.56, 0.46, 0.025), Vector3(s * (hw - 0.30), 0.38, last_ax + 0.56), 0.0)
	k.iron()
	k.box(Vector3(hw * 1.88, 0.12, 0.10), Vector3(0, 0.44, z_r + 0.02), 0.015)
	for s: float in [-0.72, 0.72]:
		k.box(Vector3(0.08, y_rail - 0.44, 0.08), Vector3(s, (y_rail + 0.44) * 0.5, z_r - 0.04), 0.01)


# 1950년대 둥근 보닛형 트럭 운전실(긴 보닛 + 곡면 펜더 + 크롬 그릴 + 2분할 앞유리 + 실내)
# z_nose: 앞범퍼 뒤 보닛 끝 위치(예: -3.75). 캡 뒤벽은 z_nose + 2.95.
static func cab_1950(k: MeshKit, z_nose: float, ax_f: float) -> void:
	var z_c0: float = z_nose + 1.48   # 캡 앞(앞유리 하단)
	var z_c1: float = z_nose + 2.92   # 캡 뒤벽
	var y_floor: float = 1.06
	var y_belt: float = 1.62
	var y_hdr: float = 2.26
	var y_roof: float = 2.52

	if k.lod >= 2:
		k.livery(1, 0.34, 0.05, 0.28)
		k.box(Vector3(1.18, 0.88, 1.50), Vector3(0, 1.24, z_nose + 0.75), 0.0)
		k.box(Vector3(1.98, 1.42, 1.45), Vector3(0, 1.76, (z_c0 + z_c1) * 0.5), 0.0)
		k.lit_glass()
		k.box(Vector3(1.76, 0.52, 0.08), Vector3(0, 1.94, z_c0 - 0.02), 0.0)
		RoadModels.curved_bumper(k, z_nose - 0.14, -1.0, 1.04, 0.62, 0.18, 0.24, false)
		RoadModels.headlight_round(k, Vector3(-0.82, 1.04, z_nose + 0.12), 0.10, false)
		RoadModels.headlight_round(k, Vector3(0.82, 1.04, z_nose + 0.12), 0.10, false)
		return

	# 1) 둥근 보닛(앞으로 갈수록 완만히 좁아지는 아치형 단면)
	k.livery(1, 0.32, 0.06, 0.26)
	var hood_prof: Array = MeshKit.arch_profile(1.26, 0.86, 1.44, 1.68, 10 if k.lod == 0 else 6)
	k.extrude(hood_prof, z_nose, z_c0 + 0.06, 0.55, [
		[z_nose,        0.74, 0.88, 0.14],
		[z_nose + 0.14, 0.86, 0.96, 0.04],
		[z_nose + 0.55, 0.94, 0.99, 0.01],
		[z_c0 + 0.06,   1.00, 1.00, 0.00],
	])
	# 보닛 옆 통풍 루버 + 중앙 크롬 보닛 장식선
	k.bright_steel()
	k.box(Vector3(0.045, 0.035, 1.32), Vector3(0, 1.66, z_nose + 0.78), 0.01)
	if k.lod == 0:
		for s: float in [-1.0, 1.0]:
			for li: int in range(5):
				k.box(Vector3(0.024, 0.020, 0.42), Vector3(s * 0.60, 1.18 + float(li) * 0.055, z_nose + 0.85), 0.004)

	# 2) 앞 라디에이터 그릴(둥근 크롬 세로/가로 바) + 크롬 곡면 범퍼
	k.paint(Color("#121316"), 0.85, 0.2, 0.45)
	k.box(Vector3(0.84, 0.60, 0.06), Vector3(0, 1.18, z_nose - 0.01), 0.02)
	k.bright_steel()
	for i: int in range(6 if k.lod == 0 else 3):
		var gy: float = lerpf(0.94, 1.44, float(i) / float(5 if k.lod == 0 else 2))
		k.box(Vector3(0.86, 0.024, 0.05), Vector3(0, gy, z_nose - 0.028), 0.006)
	k.box(Vector3(0.05, 0.64, 0.06), Vector3(0, 1.18, z_nose - 0.032), 0.01)
	RoadModels.curved_bumper(k, z_nose - 0.16, -1.0, 1.04, 0.60, 0.18, 0.30, true)

	# 3) 불룩한 클래식 1950년대 곡면 앞 펜더(좌우) + 발판(러닝보드) + 총알형 전조등
	for s: float in [-1.0, 1.0]:
		RoadModels.wheel_arch(k, s, 1.12, ax_f, 0.56, 0.44, 0.46, Color("#181a1d"), 0.025)
		# 펜더 둥근 덮개(아치를 감싸는 조각 띠)
		k.livery(1, 0.32, 0.06, 0.26, 0.94)
		var f_steps: int = 12 if k.lod == 0 else 6
		var f_rings: Array = []
		for i: int in range(f_steps + 1):
			var a: float = lerpf(0.05, PI * 0.95, float(i) / float(f_steps))
			var py: float = 0.46 + sin(a) * 0.60
			var pz: float = ax_f - cos(a) * 0.60
			f_rings.append([
				Vector3(s * 0.62, py - 0.04, pz),
				Vector3(s * 1.10, py - 0.03, pz),
				Vector3(s * 1.13, py + 0.03, pz),
				Vector3(s * 0.62, py + 0.04, pz),
			])
		k.loft(f_rings, true, true, true, 0.5)
		# 발판(러닝보드)
		k.iron()
		k.box(Vector3(0.32, 0.05, 1.32), Vector3(s * 0.98, 0.52, (z_c0 + z_c1) * 0.5), 0.01)
		# 펜더 위 총알형 헤드램프
		k.livery(1, 0.32, 0.06, 0.24)
		k.cyl(0.115, 0.24, Vector3(s * 0.86, 1.04, z_nose + 0.20), "z", 14, 0.02)
		RoadModels.headlight_round(k, Vector3(s * 0.86, 1.04, z_nose + 0.07), 0.105, true)

	# 4) 둥근 운전실 캡(속이 빈 하부 벽 + 2분할 앞유리 + 둥근 지붕 + 실내)
	var hw_c: float = 0.98
	var c_steps: int = 4 if k.lod == 0 else 2
	var cab_pts: Array = RoadModels.rounded_rect_xz(hw_c, z_c0, z_c1, 0.22, 0.22, c_steps)
	k.livery(1, 0.32, 0.06, 0.26)
	RoadModels.sweep_wall(k, cab_pts, [Vector2(0.0, y_floor), Vector2(0.0, y_belt), Vector2(-0.08, y_belt), Vector2(-0.08, y_floor)], true, 0.5)
	k.box(Vector3(hw_c * 1.94, 0.10, z_c1 - z_c0 - 0.12), Vector3(0, y_floor, (z_c0 + z_c1) * 0.5), 0.0)
	# 캡 뒤벽(작은 뒷창 아래·위)
	k.box(Vector3(hw_c * 1.88, y_hdr - y_belt, 0.10), Vector3(0, (y_hdr + y_belt) * 0.5, z_c1 - 0.06), 0.02)
	k.lit_glass()
	k.box(Vector3(1.12, 0.36, 0.04), Vector3(0, 1.96, z_c1 + 0.005), 0.0)

	# 캡 상단 헤더 + 둥근 돔 지붕 + 앞유리 기둥
	var hdr_c: Array = RoadModels.rounded_rect_xz(hw_c - 0.04, z_c0 + 0.12, z_c1 - 0.04, 0.18, 0.18, c_steps)
	k.livery(1, 0.32, 0.06, 0.26)
	RoadModels.sweep_wall(k, hdr_c, [Vector2(0.0, y_hdr), Vector2(0.0, y_hdr + 0.10), Vector2(-0.08, y_hdr + 0.10), Vector2(-0.08, y_hdr)], true, 0.5)
	RoadModels.dome_roof(k, hw_c - 0.03, z_c0 + 0.11, z_c1 - 0.03, 0.18, 0.18, y_hdr + 0.09, y_roof - (y_hdr + 0.09), 4 if k.lod == 0 else 2, c_steps)
	for s: float in [-1.0, 1.0]:
		RoadModels.strut(k, Vector3(s * (hw_c - 0.10), y_belt, z_c0 + 0.06), Vector3(s * (hw_c - 0.14), y_hdr + 0.02, z_c0 + 0.18), 0.08, 0.08, 0.012)
		RoadModels.strut(k, Vector3(s * (hw_c - 0.06), y_belt, z_c1 - 0.16), Vector3(s * (hw_c - 0.10), y_hdr + 0.02, z_c1 - 0.16), 0.08, 0.10, 0.012)
	k.bright_steel()
	RoadModels.strut(k, Vector3(0, y_belt, z_c0 + 0.02), Vector3(0, y_hdr + 0.02, z_c0 + 0.14), 0.042, 0.048, 0.008)
	# 캡 실내(벤치 시트 + 운전대 + 실내등)
	RoadModels.interior_paint(k, Color("#5c3d28"), 0.12)
	k.box(Vector3(1.56, 0.14, 0.44), Vector3(0, y_floor + 0.36, z_c1 - 0.44), 0.02)
	k.box(Vector3(1.56, 0.52, 0.12), Vector3(0, y_floor + 0.66, z_c1 - 0.24), 0.02)
	RoadModels.steering_wheel(k, Vector3(-0.46, y_floor + 0.72, z_c0 + 0.42), 0.22, 0.78)
	if k.lod == 1:
		k.lit_glass()
		k.box(Vector3(1.74, 0.56, 0.04), Vector3(0, 1.94, z_c0 + 0.12), 0.0)
	RoadModels.wipers(k, z_c0 + 0.04, y_belt + 0.03, [-0.46, 0.26], 0.36)
	RoadModels.side_mirror(k, -1.0, Vector3(-hw_c, 1.96, z_c0 + 0.30), 0.24, -0.06, 0.22, false)
	RoadModels.side_mirror(k, 1.0, Vector3(hw_c, 1.96, z_c0 + 0.30), 0.24, -0.06, 0.22, false)
	# 지붕 주황 차폭등 3개
	if k.lod == 0:
		for mx: float in [-0.36, 0.0, 0.36]:
			k.glow(Color("#ffaa22"), 0.55, true)
			k.ball(0.028, Vector3(mx, y_roof - 0.03, z_c0 + 0.26), 8)


# 1975년대 각진 캡오버(COE) 트럭 운전실 + 쌍 크롬 수직 배기구
static func cab_1975(k: MeshKit, z_f: float, cab_len: float, ax_f: float) -> void:
	var z_b: float = z_f + cab_len
	var hw: float = 1.20
	var y_bot: float = 0.88
	var y_belt: float = 1.88
	var y_hdr: float = 2.66
	var y_roof: float = 2.90

	if k.lod >= 2:
		k.livery(1, 0.36, 0.05, 0.28)
		k.box(Vector3(hw * 2.0, y_roof - y_bot, cab_len), Vector3(0, (y_roof + y_bot) * 0.5, (z_f + z_b) * 0.5), 0.0)
		k.lit_glass()
		k.box(Vector3(2.16, 0.66, 0.06), Vector3(0, 2.26, z_f - 0.01), 0.0)
		k.box(Vector3(hw * 2.02, 0.62, cab_len * 0.65), Vector3(0, 2.26, z_f + cab_len * 0.42), 0.0)
		k.iron()
		k.box(Vector3(hw * 2.04, 0.24, 0.16), Vector3(0, 0.62, z_f - 0.04), 0.0)
		RoadModels.headlight_rect(k, Vector3(-0.84, 0.64, z_f - 0.12), 0.34, 0.14)
		RoadModels.headlight_rect(k, Vector3(0.84, 0.64, z_f - 0.12), 0.34, 0.14)
		return

	# 캡 하부(속이 빈 벽 + 앞바퀴 흙받이 + 승강 계단)
	var c_steps: int = 3 if k.lod == 0 else 2
	var pts: Array = RoadModels.rounded_rect_xz(hw, z_f, z_b, 0.15, 0.14, c_steps)
	k.livery(1, 0.34, 0.05, 0.26)
	RoadModels.sweep_wall(k, pts, [Vector2(0.0, y_bot), Vector2(0.0, y_belt), Vector2(-0.08, y_belt), Vector2(-0.08, y_bot)], true, 0.45)
	k.box(Vector3(hw * 1.92, 0.12, cab_len - 0.12), Vector3(0, y_bot + 0.06, (z_f + z_b) * 0.5), 0.0)
	k.box(Vector3(hw * 1.94, y_hdr - y_belt, 0.12), Vector3(0, (y_hdr + y_belt) * 0.5, z_b - 0.07), 0.02)

	# 앞바퀴 휠하우스 + 승강 발판 홈
	for s: float in [-1.0, 1.0]:
		RoadModels.wheel_arch(k, s, hw, ax_f, 0.56, 0.44, 0.40, Color("#151618"), 0.032)
		k.iron()
		k.box(Vector3(0.14, 0.04, 0.48), Vector3(s * (hw - 0.06), 0.58, z_f + 0.44), 0.008)
		k.box(Vector3(0.14, 0.04, 0.48), Vector3(s * (hw - 0.06), 0.80, z_f + 0.44), 0.008)

	# 회사 보조색 줄무늬 + 검은 사각 라디에이터 그릴 + 중형 강철 범퍼(4등 헤드램프 내장)
	k.livery(2, 0.32, 0.04, 0.18)
	RoadModels.sweep_wall(k, pts, [Vector2(0.012, 1.62), Vector2(0.012, 1.82), Vector2(-0.004, 1.82), Vector2(-0.004, 1.62)], true, 0.4)
	k.paint(Color("#181a1e"), 0.55, 0.2, 0.3)
	k.box(Vector3(1.66, 0.66, 0.05), Vector3(0, 1.32, z_f - 0.01), 0.015)
	if k.lod == 0:
		k.steel()
		for i: int in range(6):
			k.box(Vector3(1.56, 0.022, 0.04), Vector3(0, 1.06 + float(i) * 0.10, z_f - 0.026), 0.004)
	k.paint(Color("#25282d"), 0.45, 0.45, 0.35)
	k.box(Vector3(hw * 2.06, 0.26, 0.22), Vector3(0, 0.64, z_f - 0.04), 0.025)
	for s: float in [-1.0, 1.0]:
		RoadModels.headlight_rect(k, Vector3(s * 0.78, 0.65, z_f - 0.13), 0.18, 0.12)
		RoadModels.headlight_rect(k, Vector3(s * 0.99, 0.65, z_f - 0.13), 0.16, 0.12)

	# 상단 헤더 + 지붕 + 기둥 + 실내 + 선바이저 + 뒤 쌍 수직 크롬 배기관
	var hdr: Array = RoadModels.rounded_rect_xz(hw - 0.03, z_f + 0.04, z_b - 0.02, 0.14, 0.14, c_steps)
	k.livery(1, 0.34, 0.05, 0.26)
	RoadModels.sweep_wall(k, hdr, [Vector2(0.0, y_hdr), Vector2(0.0, y_hdr + 0.14), Vector2(-0.07, y_hdr + 0.14), Vector2(-0.07, y_hdr)], true, 0.45)
	RoadModels.dome_roof(k, hw - 0.02, z_f + 0.03, z_b - 0.01, 0.14, 0.14, y_hdr + 0.13, y_roof - (y_hdr + 0.13), 2, c_steps)
	for s: float in [-1.0, 1.0]:
		RoadModels.strut(k, Vector3(s * (hw - 0.08), y_belt, z_f + 0.04), Vector3(s * (hw - 0.10), y_hdr + 0.02, z_f + 0.08), 0.09, 0.09, 0.012)
		RoadModels.strut(k, Vector3(s * (hw - 0.04), y_belt, z_f + 1.38), Vector3(s * (hw - 0.06), y_hdr + 0.02, z_f + 1.38), 0.08, 0.14, 0.012)
		if cab_len > 2.2:
			# 슬리퍼 캡 뒤쪽 벽
			k.livery(1, 0.34, 0.05, 0.26)
			k.box(Vector3(0.08, y_hdr - y_belt, z_b - (z_f + 1.44)), Vector3(s * (hw - 0.05), (y_hdr + y_belt) * 0.5, (z_f + 1.44 + z_b) * 0.5), 0.0)
	# 캡 실내
	RoadModels.interior_paint(k, Color("#3a3d42"), 0.10)
	k.box(Vector3(2.12, 0.48, 0.38), Vector3(0, y_belt - 0.24, z_f + 0.26), 0.02)
	RoadModels.steering_wheel(k, Vector3(-0.62, y_belt + 0.06, z_f + 0.62), 0.23, 0.80)
	RoadModels.passenger_seat(k, Vector3(-0.62, y_bot + 0.34, z_f + 0.96), -1.0, 0.52, Color("#46423d"), false)
	RoadModels.passenger_seat(k, Vector3(0.62, y_bot + 0.34, z_f + 0.96), -1.0, 0.52, Color("#46423d"), false)
	if k.lod == 1:
		k.lit_glass()
		k.box(Vector3(2.14, 0.72, 0.04), Vector3(0, 2.26, z_f + 0.06), 0.0)
		k.box(Vector3(hw * 1.98, 0.70, 1.24), Vector3(0, 2.26, z_f + 0.72), 0.0)
	# 앞 선바이저 + 와이퍼 + 대형 트럭 미러 + 뒤 쌍 크롬 수직 배기관
	k.paint(Color("#1d2025"), 0.4, 0.3, 0.2)
	k.box(Vector3(2.18, 0.06, 0.26), Vector3(0, y_hdr + 0.08, z_f - 0.08), 0.015)
	RoadModels.wipers(k, z_f + 0.02, y_belt + 0.04, [-0.54, 0.32], 0.48)
	RoadModels.side_mirror(k, -1.0, Vector3(-hw, 2.34, z_f + 0.28), 0.28, -0.14, 0.38, false)
	RoadModels.side_mirror(k, 1.0, Vector3(hw, 2.34, z_f + 0.28), 0.28, -0.14, 0.38, false)
	if k.lod == 0:
		for s: float in [-1.0, 1.0]:
			k.bright_steel()
			k.cyl(0.055, 2.15, Vector3(s * (hw - 0.14), 1.98, z_b + 0.10), "y", 12)
			k.tube([Vector3(s * (hw - 0.14), 3.04, z_b + 0.10), Vector3(s * (hw - 0.14), 3.18, z_b + 0.18)], 0.055, 10)
			# 지붕 경광/차폭등
			k.glow(Color("#ffaa22"), 0.55, true)
			k.ball(0.032, Vector3(s * 0.85, y_roof + 0.02, z_f + 0.16), 8)
		k.glow(Color("#ffaa22"), 0.55, true)
		k.ball(0.032, Vector3(0, y_roof + 0.03, z_f + 0.16), 8)


# 2000년대 유선형 대형 트럭 운전실(지붕 에어로 윈드 디플렉터 포함)
static func cab_2000(k: MeshKit, z_f: float, cab_len: float, ax_f: float, fairing_h: float = 3.68) -> void:
	var z_b: float = z_f + cab_len
	var hw: float = 1.24
	var y_bot: float = 0.52
	var y_belt: float = 1.88
	var y_hdr: float = 2.74
	var y_roof: float = 2.98

	if k.lod >= 2:
		k.livery(1, 0.28, 0.10, 0.20)
		k.box(Vector3(hw * 2.0, y_roof - y_bot, cab_len), Vector3(0, (y_roof + y_bot) * 0.5, (z_f + z_b) * 0.5), 0.0)
		k.box(Vector3(hw * 1.92, fairing_h - y_roof, cab_len * 0.8), Vector3(0, (fairing_h + y_roof) * 0.5, z_b - cab_len * 0.4), 0.0)
		k.lit_glass()
		k.box(Vector3(2.22, 0.74, 0.06), Vector3(0, 2.30, z_f + 0.02), 0.0)
		RoadModels.headlight_rect(k, Vector3(-0.88, 0.76, z_f - 0.02), 0.36, 0.15)
		RoadModels.headlight_rect(k, Vector3(0.88, 0.76, z_f - 0.02), 0.36, 0.15)
		return

	var c_steps: int = 4 if k.lod == 0 else 2
	var pts: Array = RoadModels.rounded_rect_xz(hw, z_f, z_b, 0.26, 0.14, c_steps)
	k.livery(1, 0.28, 0.10, 0.20)
	RoadModels.sweep_wall(k, pts, [Vector2(0.0, 1.02), Vector2(0.0, y_belt), Vector2(-0.08, y_belt), Vector2(-0.08, 1.02)], true, 0.5)
	k.box(Vector3(hw * 1.92, 0.12, cab_len - 0.12), Vector3(0, 1.02, (z_f + z_b) * 0.5), 0.0)
	k.box(Vector3(hw * 1.94, y_hdr - y_belt, 0.12), Vector3(0, (y_hdr + y_belt) * 0.5, z_b - 0.07), 0.02)
	# 유선형 일체형 범퍼 스커트 + 앞바퀴 아치
	k.livery(1, 0.28, 0.10, 0.20, 0.94)
	k.box(Vector3(hw * 1.98, 0.54, 0.58), Vector3(0, 0.76, z_f + 0.28), 0.06)
	for s: float in [-1.0, 1.0]:
		RoadModels.wheel_arch(k, s, hw, ax_f, 0.56, 0.46, 0.44, Color("#17191d"), 0.028)
		k.livery(1, 0.28, 0.10, 0.20)
		RoadModels.arch_spandrel(k, s, s * hw, ax_f, 0.56, 0.44, 1.04, 0.04, 0.08)

	# 2000년대 계단식 에어로 라디에이터 그릴 + 일체형 헤드램프
	k.paint(Color("#181b20"), 0.45, 0.25, 0.22)
	k.box(Vector3(1.86, 0.86, 0.05), Vector3(0, 1.38, z_f - 0.01), 0.02)
	if k.lod == 0:
		k.livery(2, 0.28, 0.12, 0.15)
		for i: int in range(4):
			var gw: float = lerpf(1.38, 1.78, float(i) / 3.0)
			k.box(Vector3(gw, 0.06, 0.04), Vector3(0, 1.08 + float(i) * 0.20, z_f - 0.03), 0.01)
	for s: float in [-1.0, 1.0]:
		RoadModels.headlight_rect(k, Vector3(s * 0.88, 0.76, z_f - 0.01), 0.34, 0.14)
		k.paint(Color("#f09418"), 0.2, 0.0, 0.0)
		k.box(Vector3(0.14, 0.12, 0.03), Vector3(s * 1.12, 0.76, z_f + 0.04), 0.006)

	# 헤더 + 지붕 + 유선형 에어로 윈드 디플렉터(화물함 높이까지 매끄럽게 이어짐)
	var hdr: Array = RoadModels.rounded_rect_xz(hw - 0.04, z_f + 0.16, z_b - 0.02, 0.22, 0.14, c_steps)
	k.livery(1, 0.28, 0.10, 0.20)
	RoadModels.sweep_wall(k, hdr, [Vector2(0.0, y_hdr), Vector2(0.0, y_hdr + 0.14), Vector2(-0.07, y_hdr + 0.14), Vector2(-0.07, y_hdr)], true, 0.5)
	RoadModels.dome_roof(k, hw - 0.03, z_f + 0.15, z_b - 0.01, 0.22, 0.14, y_hdr + 0.13, y_roof - (y_hdr + 0.13), 2, c_steps)
	# 유선형 루프 페어링(loft로 앞이 낮고 뒤가 높은 날렵한 바람막이)
	k.livery(1, 0.26, 0.10, 0.18)
	var f_rings: Array = []
	for st: Array in [
		[z_f + 0.35, 0.92, y_roof - 0.04, y_roof + 0.06],
		[z_f + 0.85, 1.08, y_roof - 0.04, lerpf(y_roof, fairing_h, 0.52)],
		[z_f + 1.50, 1.18, y_roof - 0.04, lerpf(y_roof, fairing_h, 0.88)],
		[z_b,        1.22, y_roof - 0.04, fairing_h],
	]:
		var fz: float = st[0]
		var fw: float = st[1]
		var fy0: float = st[2]
		var fy1: float = st[3]
		f_rings.append([
			Vector3(-fw, fy0, fz), Vector3(fw, fy0, fz),
			Vector3(fw * 0.96, fy1 - 0.06, fz), Vector3(fw * 0.86, fy1, fz),
			Vector3(-fw * 0.86, fy1, fz), Vector3(-fw * 0.96, fy1 - 0.06, fz),
		])
	k.loft(f_rings, true, true, true, 0.5)

	# 캡 창 기둥 + 실내 + 현대 미러
	k.paint(Color("#15181e"), 0.28, 0.12, 0.12)
	for s: float in [-1.0, 1.0]:
		RoadModels.strut(k, Vector3(s * (hw - 0.14), y_belt, z_f + 0.08), Vector3(s * (hw - 0.16), y_hdr + 0.02, z_f + 0.22), 0.10, 0.10, 0.014)
		RoadModels.strut(k, Vector3(s * (hw - 0.04), y_belt, z_f + 1.50), Vector3(s * (hw - 0.06), y_hdr + 0.02, z_f + 1.50), 0.08, 0.16, 0.012)
		k.livery(1, 0.28, 0.10, 0.20)
		k.box(Vector3(0.08, y_hdr - y_belt, z_b - (z_f + 1.56)), Vector3(s * (hw - 0.05), (y_hdr + y_belt) * 0.5, (z_f + 1.56 + z_b) * 0.5), 0.0)
	RoadModels.interior_paint(k, Color("#2f333a"), 0.10)
	k.box(Vector3(2.14, 0.48, 0.42), Vector3(0, y_belt - 0.24, z_f + 0.32), 0.02)
	RoadModels.steering_wheel(k, Vector3(-0.62, y_belt + 0.06, z_f + 0.68), 0.22, 0.82)
	RoadModels.passenger_seat(k, Vector3(-0.64, 1.32, z_f + 1.04), -1.0, 0.52, Color("#2d3948"), false)
	RoadModels.passenger_seat(k, Vector3(0.64, 1.32, z_f + 1.04), -1.0, 0.52, Color("#2d3948"), false)
	if k.lod == 1:
		k.lit_glass()
		k.box(Vector3(2.12, 0.78, 0.04), Vector3(0, 2.30, z_f + 0.16), 0.0)
		k.box(Vector3(hw * 1.98, 0.74, 1.32), Vector3(0, 2.30, z_f + 0.82), 0.0)
	RoadModels.wipers(k, z_f + 0.08, y_belt + 0.04, [-0.54, 0.36], 0.52)
	RoadModels.side_mirror(k, -1.0, Vector3(-hw, 2.36, z_f + 0.36), 0.28, -0.18, 0.40, true)
	RoadModels.side_mirror(k, 1.0, Vector3(hw, 2.36, z_f + 0.36), 0.28, -0.18, 0.40, true)


# 후면 화물칸 양개문 잠금봉 4줄 + 경첩
static func rear_cargo_doors(k: MeshKit, z_back: float, width: float, y0: float, y1: float) -> void:
	if k.lod >= 2:
		return
	var ym: float = (y0 + y1) * 0.5
	var h: float = y1 - y0
	k.paint(Color("#25282c"), 0.5, 0.4, 0.3)
	k.box(Vector3(0.03, h - 0.06, 0.02), Vector3(0, ym, z_back + 0.01), 0.0)
	k.bright_steel()
	for rx: float in [-width * 0.32, -width * 0.12, width * 0.12, width * 0.32]:
		k.cyl(0.018, h - 0.12, Vector3(rx, ym, z_back + 0.032), "y", 8)
		if k.lod == 0:
			k.box(Vector3(0.14, 0.035, 0.03), Vector3(rx + 0.05, y0 + 0.45, z_back + 0.05), 0.005)
	if k.lod == 0:
		for s: float in [-1.0, 1.0]:
			for hy: float in [y0 + 0.32, ym, y1 - 0.32]:
				k.box(Vector3(0.14, 0.06, 0.04), Vector3(s * (width * 0.48), hy, z_back + 0.025), 0.006)


# =========================================================================
# 7. truck_1950_box : 1950년대 클래식 박스 화물 트럭 (7.7m)
# =========================================================================
static func truck_1950_box(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var ax_f: float = -2.35
	var ax_r: float = 1.95
	RoadModels.road_axle(k, 1.08, ax_f, 0.46, 0.24, false, "vintage")
	RoadModels.road_axle(k, 1.16, ax_r, 0.48, 0.24, true, "vintage")
	truck_chassis(k, -3.55, 3.65, 0.78, -0.05, [ax_r], 1.18)
	cab_1950(k, -3.72, ax_f)

	# 둥근 지붕의 1950년대 리벳 박스 화물칸(z = -0.65 ~ +3.72)
	var z0: float = -0.65
	var z1: float = 3.72
	var y0: float = 1.04
	var y1: float = 3.06
	var w_box: float = 2.34
	if lod >= 2:
		k.livery(2, 0.42, 0.12, 0.32)
		k.box(Vector3(w_box, y1 - y0, z1 - z0), Vector3(0, (y0 + y1) * 0.5, (z0 + z1) * 0.5), 0.0)
		RoadModels.taillight(k, Vector3(-0.88, 0.90, z1 + 0.02), 0.15, 0.15, true)
		RoadModels.taillight(k, Vector3(0.88, 0.90, z1 + 0.02), 0.15, 0.15, true)
		return k

	# 아치형 지붕 박스 본체
	k.livery(2, 0.40, 0.15, 0.30)
	var prof: Array = MeshKit.arch_profile(w_box, y0, y1 - 0.16, y1, 8 if lod == 0 else 4)
	k.extrude(prof, z0, z1, 0.45)
	# 회사 주색 옆면 도장 띠 + 알루미늄 외골격 리브 + 목재 방충 몰딩
	k.livery(1, 0.36, 0.05, 0.25)
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(0.02, 0.52, z1 - z0 - 0.14), Vector3(s * (w_box * 0.5 + 0.006), 1.98, (z0 + z1) * 0.5), 0.0)
		k.steel()
		var n_ribs: int = 9 if lod == 0 else 5
		for ri: int in range(n_ribs):
			var rz: float = lerpf(z0 + 0.12, z1 - 0.12, float(ri) / float(n_ribs - 1))
			k.box(Vector3(0.035, y1 - y0 - 0.22, 0.055), Vector3(s * (w_box * 0.5 + 0.012), (y0 + y1 - 0.16) * 0.5, rz), 0.008)
		k.wood(Color("#6b4c2d"))
		k.box(Vector3(0.055, 0.10, z1 - z0 + 0.02), Vector3(s * (w_box * 0.5 + 0.02), y0 + 0.08, (z0 + z1) * 0.5), 0.01)
	rear_cargo_doors(k, z1, w_box - 0.12, y0 + 0.08, y1 - 0.18)
	# 후미등 + 상단 빨강 차폭등
	for s: float in [-1.0, 1.0]:
		RoadModels.taillight(k, Vector3(s * 0.88, 0.90, z1 + 0.02), 0.14, 0.14, true)
		if lod == 0:
			k.glow(Color("#e81818"), 0.45, false)
			k.ball(0.028, Vector3(s * 1.04, y1 - 0.18, z1 + 0.02), 8)
	return k


# =========================================================================
# 8. truck_1950_flat : 1950년대 평판 트럭 (목재·철강을 실은 모습, 7.8m)
# =========================================================================
static func truck_1950_flat(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var ax_f: float = -2.35
	var ax_r: float = 1.98
	RoadModels.road_axle(k, 1.08, ax_f, 0.46, 0.24, false, "vintage")
	RoadModels.road_axle(k, 1.16, ax_r, 0.48, 0.24, true, "vintage")
	truck_chassis(k, -3.55, 3.72, 0.78, -0.05, [ax_r], 1.18)
	cab_1950(k, -3.72, ax_f)

	var z0: float = -0.68
	var z1: float = 3.78
	var y_bed: float = 1.08
	var w_bed: float = 2.34

	# 목재 판자 평판 적재함 + 테두리 철제 프레임 + 앞쪽 보호 난간(헤드에이크 랙)
	k.wood(Color("#7c5938"))
	k.box(Vector3(w_bed - 0.08, 0.08, z1 - z0 - 0.08), Vector3(0, y_bed, (z0 + z1) * 0.5), 0.01)
	k.iron()
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(0.06, 0.12, z1 - z0), Vector3(s * (w_bed * 0.5 - 0.02), y_bed, (z0 + z1) * 0.5), 0.01)
	k.box(Vector3(w_bed, 0.12, 0.08), Vector3(0, y_bed, z0), 0.01)
	k.box(Vector3(w_bed, 0.12, 0.08), Vector3(0, y_bed, z1), 0.01)
	# 캡 뒤 화물 보호대(헤드에이크 랙)
	if lod < 2:
		k.iron()
		for sx: float in [-1.04, -0.52, 0.0, 0.52, 1.04]:
			k.box(Vector3(0.055, 1.38, 0.055), Vector3(sx, y_bed + 0.72, z0 + 0.05), 0.008)
		for ry: float in [1.42, 1.74, 2.06, 2.38]:
			k.box(Vector3(2.14, 0.05, 0.05), Vector3(0, ry, z0 + 0.05), 0.008)
		# 좌우 목재 스테이크 난간(낮은 기둥 5쌍)
		for s: float in [-1.0, 1.0]:
			for sz: float in [-0.15, 0.75, 1.65, 2.55, 3.45]:
				k.iron()
				k.box(Vector3(0.05, 0.88, 0.05), Vector3(s * (w_bed * 0.5 - 0.03), y_bed + 0.46, sz), 0.006)
			k.wood(Color("#6b4a2c"))
			k.box(Vector3(0.04, 0.14, z1 - z0 - 0.14), Vector3(s * (w_bed * 0.5 - 0.05), y_bed + 0.28, (z0 + z1) * 0.5), 0.006)
			k.box(Vector3(0.04, 0.14, z1 - z0 - 0.14), Vector3(s * (w_bed * 0.5 - 0.05), y_bed + 0.56, (z0 + z1) * 0.5), 0.006)

	# --- 적재 화물: 왼쪽은 원목 통나무 묶음, 오른쪽은 H형강/철강 파이프 묶음! ---
	var cargo_z: float = (z0 + z1) * 0.5 + 0.08
	var cargo_len: float = 4.05
	if lod >= 2:
		k.wood(Color("#5a3b20"))
		k.box(Vector3(0.95, 0.78, cargo_len), Vector3(-0.52, y_bed + 0.42, cargo_z), 0.0)
		k.steel()
		k.box(Vector3(0.92, 0.64, cargo_len), Vector3(0.52, y_bed + 0.36, cargo_z), 0.0)
		RoadModels.taillight(k, Vector3(-0.88, 0.90, z1 + 0.02), 0.15, 0.15, true)
		RoadModels.taillight(k, Vector3(0.88, 0.90, z1 + 0.02), 0.15, 0.15, true)
		return k

	# 1) 왼쪽 화물: 껍질과 절단면이 구분된 통나무 9개 피라미드 적재
	var log_r: float = 0.165
	var log_pos: Array = [
		Vector2(-0.86, y_bed + 0.21), Vector2(-0.52, y_bed + 0.21), Vector2(-0.18, y_bed + 0.21),
		Vector2(-0.69, y_bed + 0.49), Vector2(-0.35, y_bed + 0.49),
		Vector2(-0.52, y_bed + 0.77),
	]
	for lp: Vector2 in log_pos:
		k.wood(Color("#543821"))
		k.cyl(log_r, cargo_len, Vector3(lp.x, lp.y, cargo_z), "z", 14 if lod == 0 else 8)
		# 양끝 밝은 목재 절단면
		k.wood(Color("#c49a68"))
		k.cyl(log_r * 0.86, 0.02, Vector3(lp.x, lp.y, cargo_z - cargo_len * 0.5 - 0.005), "z", 12 if lod == 0 else 8)
		k.cyl(log_r * 0.86, 0.02, Vector3(lp.x, lp.y, cargo_z + cargo_len * 0.5 + 0.005), "z", 12 if lod == 0 else 8)

	# 2) 오른쪽 화물: 목재 받침목 위 철강 H형강 4본 + 강관 파이프 3본
	k.wood(Color("#8c6a43"))
	for dz: float in [0.45, 2.75]:
		k.box(Vector3(0.95, 0.08, 0.12), Vector3(0.52, y_bed + 0.08, dz), 0.008)
	# H형강 4본(상·하 플랜지 + 중앙 웨브로 진짜 I-beam 단면 구현!)
	k.steel()
	for ix: float in [0.22, 0.44, 0.66, 0.88]:
		var by: float = y_bed + 0.24
		k.box(Vector3(0.18, 0.032, cargo_len - 0.10), Vector3(ix, by - 0.09, cargo_z), 0.004)
		k.box(Vector3(0.18, 0.032, cargo_len - 0.10), Vector3(ix, by + 0.09, cargo_z), 0.004)
		k.box(Vector3(0.036, 0.16, cargo_len - 0.10), Vector3(ix, by, cargo_z), 0.0)
	# 위층 강관 파이프 3본
	k.bright_steel()
	for px: float in [0.30, 0.55, 0.80]:
		k.cyl(0.11, cargo_len - 0.25, Vector3(px, y_bed + 0.47, cargo_z), "z", 14 if lod == 0 else 8)
		if lod == 0:
			k.paint(Color("#121417"), 0.8, 0.3, 0.4)
			k.cyl(0.075, 0.02, Vector3(px, y_bed + 0.47, cargo_z + (cargo_len - 0.25) * 0.5 + 0.006), "z", 10)
	# 화물 고정 쇠사슬/결속 밴드 2줄
	if lod == 0:
		k.paint(Color("#d48a18"), 0.5, 0.2, 0.3)
		for sz: float in [0.65, 2.65]:
			k.tube([
				Vector3(-1.12, y_bed + 0.06, sz), Vector3(-1.04, y_bed + 0.56, sz),
				Vector3(-0.52, y_bed + 0.96, sz), Vector3(0.05, y_bed + 0.58, sz),
				Vector3(0.55, y_bed + 0.60, sz), Vector3(1.06, y_bed + 0.42, sz),
				Vector3(1.12, y_bed + 0.06, sz),
			], 0.020, 6)

	for s: float in [-1.0, 1.0]:
		RoadModels.taillight(k, Vector3(s * 0.88, 0.90, z1 + 0.02), 0.14, 0.14, true)
	return k


# =========================================================================
# 9. truck_1975_tank : 1975년대 3축 탱크로리 유조차 (9.5m)
# =========================================================================
static func truck_1975_tank(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var ax_f: float = -3.35
	var ax_r1: float = 1.75
	var ax_r2: float = 3.05
	RoadModels.road_axle(k, 1.18, ax_f, 0.50, 0.27, false, "classic")
	RoadModels.road_axle(k, 1.22, ax_r1, 0.50, 0.25, true, "classic")
	RoadModels.road_axle(k, 1.22, ax_r2, 0.50, 0.25, true, "classic")
	truck_chassis(k, -4.45, 4.45, 0.84, -0.85, [ax_r1, ax_r2], 1.22)
	cab_1975(k, -4.65, 2.15, ax_f)

	# 탱크 본체(타원형 스테인리스/회사색 압력 탱크, z = -2.10 ~ +4.35)
	var z0: float = -2.10
	var z1: float = 4.35
	var zm: float = (z0 + z1) * 0.5
	var cy: float = 2.02
	if lod >= 2:
		k.bright_steel()
		k.cyl(0.95, z1 - z0, Vector3(0, cy, zm), "z", 12)
		RoadModels.taillight(k, Vector3(-0.92, 0.92, z1 + 0.06), 0.20, 0.18, false)
		RoadModels.taillight(k, Vector3(0.92, 0.92, z1 + 0.06), 0.20, 0.18, false)
		return k

	# 타원 탱크 몸통(앞뒤 돔 캡 포함)
	var keep: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis.from_scale(Vector3(1.14, 0.90, 1.0)), Vector3(0, cy, 0))
	k.bright_steel()
	k.lathe([
		[z0 - 0.24, 0.04],
		[z0 - 0.16, 0.52],
		[z0 - 0.02, 0.88],
		[z0 + 0.12, 1.00],
		[z1 - 0.12, 1.00],
		[z1 + 0.02, 0.88],
		[z1 + 0.16, 0.52],
		[z1 + 0.24, 0.04],
	], Vector3.ZERO, "z", 28 if lod == 0 else 14, 0.7, false)
	# 보강 링 밴드 4줄 + 중앙 회사 주색 띠
	k.livery(1, 0.30, 0.10, 0.22)
	k.lathe([[zm - 1.55, 1.008], [zm + 1.55, 1.008]], Vector3.ZERO, "z", 28 if lod == 0 else 14, 0.6, false)
	k.steel()
	for bz: float in [-1.50, 0.15, 1.80, 3.45]:
		k.lathe([[bz - 0.05, 1.028], [bz + 0.05, 1.028]], Vector3.ZERO, "z", 26 if lod == 0 else 14, 0.5)
	k.xf = keep

	# 탱크 받침대(새들) 4개 + 좌우 호스 수납관 + 측면 밸브함
	k.iron()
	for bz: float in [-1.50, 0.15, 1.80, 3.45]:
		k.box(Vector3(1.56, 0.36, 0.22), Vector3(0, 1.08, bz), 0.02)
	k.steel()
	for s: float in [-1.0, 1.0]:
		k.cyl(0.095, 5.4, Vector3(s * 1.12, 1.32, zm + 0.1), "z", 12, 0.015)
	# 우측 밸브 매니폴드 상자
	k.paint(Color("#2b2e33"), 0.5, 0.4, 0.3)
	k.box(Vector3(0.42, 0.48, 1.10), Vector3(0.96, 1.02, 0.35), 0.02)

	# 상단 보행 발판(캣워크) + 맨홀 주입구 3개 + 안전 난간 + 뒤 사다리
	k.steel()
	k.box(Vector3(0.76, 0.04, 5.6), Vector3(0, cy + 0.94, zm), 0.008)
	for mz: float in [-0.70, 1.10, 2.90]:
		k.iron()
		k.cyl(0.24, 0.16, Vector3(0, cy + 0.98, mz), "y", 14, 0.02)
		k.brass()
		k.cyl(0.18, 0.06, Vector3(0, cy + 1.08, mz), "y", 12, 0.01)
	if lod == 0:
		k.bright_steel()
		for s: float in [-0.46, 0.46]:
			k.tube([Vector3(s, cy + 0.94, z0 + 0.35), Vector3(s, cy + 1.24, z0 + 0.35), Vector3(s, cy + 1.24, z1 - 0.30), Vector3(s, cy + 0.94, z1 - 0.30)], 0.018, 6)
		# 뒤쪽 사다리
		for lx: float in [0.22, 0.62]:
			k.tube([Vector3(lx, 0.85, z1 + 0.32), Vector3(lx, cy + 1.02, z1 + 0.24)], 0.018, 6)
		for i: int in range(7):
			var ly: float = lerpf(0.98, cy + 0.90, float(i) / 6.0)
			var lz: float = lerpf(z1 + 0.31, z1 + 0.25, float(i) / 6.0)
			k.tube([Vector3(0.22, ly, lz), Vector3(0.62, ly, lz)], 0.014, 6)
	# 뒤쪽 위험물 주황 표지판 + 후미등
	k.paint(Color("#e86c14"), 0.4, 0.0, 0.15)
	k.box(Vector3(0.40, 0.30, 0.03), Vector3(-0.32, 1.48, z1 + 0.24), 0.006)
	for s: float in [-1.0, 1.0]:
		RoadModels.taillight(k, Vector3(s * 0.92, 0.92, z1 + 0.12), 0.20, 0.16, false)
	return k


# =========================================================================
# 10. truck_1975_container : 1975년대 대형 트랙터 + 컨테이너 세미트레일러 (13.8m)
# =========================================================================
static func truck_1975_container(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	# 트랙터 3축(-5.55, -2.55, -1.30) + 트레일러 2축(+4.15, +5.45)
	RoadModels.road_axle(k, 1.18, -5.55, 0.50, 0.27, false, "classic")
	RoadModels.road_axle(k, 1.22, -2.55, 0.50, 0.25, true, "classic")
	RoadModels.road_axle(k, 1.22, -1.30, 0.50, 0.25, true, "classic")
	RoadModels.road_axle(k, 1.22,  4.15, 0.50, 0.25, true, "classic")
	RoadModels.road_axle(k, 1.22,  5.45, 0.50, 0.25, true, "classic")
	truck_chassis(k, -6.65, -0.45, 0.84, -3.75, [-2.55, -1.30], 1.22)
	cab_1975(k, -6.82, 2.60, -5.55)

	# 5륜 커플러(트랙터-트레일러 연결판) + 세미트레일러 골격 섀시 + 착륙 지지대
	var tz0: float = -3.35
	var tz1: float = 6.75
	var y_deck: float = 1.22
	var y_top: float = 3.82
	var w_c: float = 2.44
	if lod >= 2:
		k.iron()
		k.box(Vector3(1.80, 0.24, tz1 - tz0), Vector3(0, y_deck - 0.12, (tz0 + tz1) * 0.5), 0.0)
		k.livery(1, 0.44, 0.22, 0.36)
		k.box(Vector3(w_c, y_top - y_deck, tz1 - tz0), Vector3(0, (y_top + y_deck) * 0.5, (tz0 + tz1) * 0.5), 0.0)
		RoadModels.taillight(k, Vector3(-0.96, 1.02, tz1 + 0.02), 0.22, 0.16, false)
		RoadModels.taillight(k, Vector3(0.96, 1.02, tz1 + 0.02), 0.22, 0.16, false)
		return k

	k.iron()
	k.cyl(0.48, 0.14, Vector3(0, 1.02, -2.05), "y", 14)
	for sx: float in [-0.55, 0.55]:
		k.box(Vector3(0.14, 0.24, tz1 - tz0), Vector3(sx, y_deck - 0.14, (tz0 + tz1) * 0.5), 0.015)
	# 접힌 트레일러 착륙 다리(랜딩 기어)
	for sx: float in [-0.72, 0.72]:
		k.box(Vector3(0.12, 0.68, 0.12), Vector3(sx, 0.76, 0.15), 0.01)
		k.box(Vector3(0.24, 0.05, 0.24), Vector3(sx, 0.42, 0.15), 0.006)
	# 뒤 언더라이드 범퍼 + 머드플랩
	k.box(Vector3(2.34, 0.14, 0.10), Vector3(0, 0.52, tz1 + 0.02), 0.015)
	k.rubber()
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(0.56, 0.44, 0.025), Vector3(s * 0.92, 0.40, 6.02), 0.0)

	# 40ft급 인터모달 골판 컨테이너(실제 세로 주름 패널 + 코너 캐스팅 + 뒤 잠금봉 4줄!)
	k.livery(1, 0.44, 0.22, 0.34, 0.88)
	k.box(Vector3(w_c - 0.06, y_top - y_deck, tz1 - tz0), Vector3(0, (y_top + y_deck) * 0.5, (tz0 + tz1) * 0.5), 0.02)
	# 상·하 강철 테두리 레일 + 8개 코너 캐스팅(트위스트록 블록)
	k.livery(1, 0.42, 0.25, 0.38, 0.78)
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(0.08, 0.16, tz1 - tz0), Vector3(s * (w_c * 0.5 - 0.02), y_deck + 0.08, (tz0 + tz1) * 0.5), 0.01)
		k.box(Vector3(0.08, 0.14, tz1 - tz0), Vector3(s * (w_c * 0.5 - 0.02), y_top - 0.07, (tz0 + tz1) * 0.5), 0.01)
	k.iron()
	for sx: float in [-w_c * 0.5 + 0.07, w_c * 0.5 - 0.07]:
		for sy: float in [y_deck + 0.09, y_top - 0.09]:
			for sz: float in [tz0 + 0.09, tz1 - 0.09]:
				k.box(Vector3(0.18, 0.18, 0.18), Vector3(sx, sy, sz), 0.015)
	# 실제 세로 주름 강판(코루게이션) — 멀리서도 컨테이너가 확 읽히는 핵심 디테일!
	var n_corr: int = 24 if lod == 0 else 10
	k.livery(1, 0.44, 0.24, 0.34, 0.94)
	for ci: int in range(n_corr):
		var cz: float = lerpf(tz0 + 0.28, tz1 - 0.28, float(ci) / float(n_corr - 1))
		for s: float in [-1.0, 1.0]:
			k.box(Vector3(0.042, y_top - y_deck - 0.34, 0.16), Vector3(s * (w_c * 0.5 - 0.005), (y_top + y_deck) * 0.5, cz), 0.006)
	# 옆면 회사 보조색 컨테이너 식별 스트라이프
	k.livery(2, 0.38, 0.10, 0.22)
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(0.015, 0.36, 4.8), Vector3(s * (w_c * 0.5 + 0.018), y_deck + 1.48, 1.70), 0.0)
	rear_cargo_doors(k, tz1, w_c - 0.14, y_deck + 0.12, y_top - 0.12)
	for s: float in [-1.0, 1.0]:
		RoadModels.taillight(k, Vector3(s * 0.96, 1.02, tz1 + 0.02), 0.22, 0.16, false)
	return k


# =========================================================================
# 11. truck_2000_reefer : 2000년대 3축 냉동탑차 (10.6m)
# =========================================================================
static func truck_2000_reefer(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var ax_f: float = -3.65
	var ax_r1: float = 2.05
	var ax_r2: float = 3.35
	RoadModels.road_axle(k, 1.22, ax_f, 0.50, 0.28, false, "modern")
	RoadModels.road_axle(k, 1.24, ax_r1, 0.50, 0.26, true, "modern")
	RoadModels.road_axle(k, 1.24, ax_r2, 0.50, 0.26, true, "modern")
	truck_chassis(k, -4.95, 5.05, 0.86, -0.75, [ax_r1, ax_r2], 1.24)
	cab_2000(k, -5.20, 2.35, ax_f, 3.12)

	var z0: float = -2.42
	var z1: float = 5.25
	var y0: float = 1.12
	var y1: float = 3.84
	var w_b: float = 2.50

	if lod >= 2:
		k.paint(Color("#eef2f6"), 0.30, 0.08, 0.14)
		k.box(Vector3(w_b, y1 - y0, z1 - z0), Vector3(0, (y0 + y1) * 0.5, (z0 + z1) * 0.5), 0.0)
		k.paint(Color("#dce2e8"), 0.36, 0.15, 0.18)
		k.box(Vector3(1.66, 0.96, 0.44), Vector3(0, 3.12, z0 - 0.22), 0.0) # 앞 냉동기 유닛
		RoadModels.taillight(k, Vector3(-1.02, 0.96, z1 + 0.02), 0.26, 0.14, false)
		RoadModels.taillight(k, Vector3(1.02, 0.96, z1 + 0.02), 0.26, 0.14, false)
		return k

	# 매끈한 흰색 단열 냉동탑차 본체 + 알루미늄 모서리 몰딩 + 회사색 냉동 스트라이프
	k.paint(Color("#eef2f6"), 0.28, 0.06, 0.14)
	k.box(Vector3(w_b, y1 - y0, z1 - z0), Vector3(0, (y0 + y1) * 0.5, (z0 + z1) * 0.5), 0.04)
	k.bright_steel()
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(0.05, 0.12, z1 - z0 + 0.02), Vector3(s * (w_b * 0.5 - 0.01), y0 + 0.06, (z0 + z1) * 0.5), 0.01)
		k.box(Vector3(0.05, 0.12, z1 - z0 + 0.02), Vector3(s * (w_b * 0.5 - 0.01), y1 - 0.06, (z0 + z1) * 0.5), 0.01)
		# 하부 에어로 사이드 스커트(축 사이)
		k.paint(Color("#dce2e8"), 0.34, 0.12, 0.18)
		k.box(Vector3(0.06, 0.58, 3.70), Vector3(s * (w_b * 0.5 - 0.05), 0.72, -0.45), 0.015)
		# 냉동탑차 옆면 회사색 + 아이스블루 2줄 띠
		k.livery(1, 0.28, 0.08, 0.15)
		k.box(Vector3(0.016, 0.34, z1 - z0 - 0.20), Vector3(s * (w_b * 0.5 + 0.006), 2.15, (z0 + z1) * 0.5), 0.0)
		k.paint(Color("#3494d8"), 0.26, 0.10, 0.10)
		k.box(Vector3(0.016, 0.12, z1 - z0 - 0.20), Vector3(s * (w_b * 0.5 + 0.006), 1.88, (z0 + z1) * 0.5), 0.0)

	# 앞면 상단 냉동기 유닛(캡 위로 당당히 드러나는 냉동탑차 핵심 상징!)
	k.paint(Color("#e2e7ed"), 0.34, 0.15, 0.18)
	k.box(Vector3(1.88, 0.92, 0.48), Vector3(0, 3.32, z0 - 0.24), 0.05)
	k.paint(Color("#1d2128"), 0.55, 0.30, 0.30)
	k.box(Vector3(1.56, 0.54, 0.06), Vector3(0, 3.38, z0 - 0.46), 0.012)
	if lod == 0:
		k.steel()
		for i: int in range(6):
			k.box(Vector3(1.48, 0.024, 0.04), Vector3(0, 3.16 + float(i) * 0.085, z0 - 0.48), 0.004)
		k.glow(Color("#38e878"), 0.55, false)
		k.box(Vector3(0.12, 0.05, 0.02), Vector3(-0.68, 2.98, z0 - 0.48), 0.0)

	# 후면 스테인리스 문틀 + 잠금봉 4줄 + 유압 테일리프트 발판 + 후미등
	k.bright_steel()
	k.box(Vector3(w_b + 0.02, 0.10, 0.06), Vector3(0, y0 + 0.05, z1 + 0.01), 0.01)
	k.box(Vector3(w_b + 0.02, 0.10, 0.06), Vector3(0, y1 - 0.05, z1 + 0.01), 0.01)
	rear_cargo_doors(k, z1, w_b - 0.16, y0 + 0.10, y1 - 0.10)
	for s: float in [-1.0, 1.0]:
		RoadModels.taillight(k, Vector3(s * 1.02, 0.96, z1 + 0.02), 0.28, 0.14, false)
		k.glow(Color("#e81818"), 0.45, false)
		k.ball(0.03, Vector3(s * 1.16, y1 - 0.08, z1 + 0.03), 8)
	return k


# =========================================================================
# 12. truck_2020_ev : 2020년대 운전석 없는 자율주행 전기 트럭 (9.6m)
#   - 운전실/앞유리/미러가 전혀 없는 매끈한 자율주행 화물 포드 실루엣!
#   - 바닥 스케이트보드 대형 배터리팩 + 전면 라이다 센서 돔 + 청록 LED 자율등
# =========================================================================
static func truck_2020_ev(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var hw: float = 1.25          # 전폭 2.50m
	var z_f: float = -4.78        # 길이 9.6m
	var z_r: float = 4.78
	var ax_f: float = -2.85
	var ax_r1: float = 1.95
	var ax_r2: float = 3.25
	var y_skirt: float = 0.28
	var y_mid: float = 1.06
	var y_top: float = 3.42

	RoadModels.road_axle(k, hw - 0.02, ax_f, 0.49, 0.28, false, "ev")
	RoadModels.road_axle(k, hw - 0.02, ax_r1, 0.49, 0.26, true, "ev")
	RoadModels.road_axle(k, hw - 0.02, ax_r2, 0.49, 0.26, true, "ev")

	if lod >= 2:
		k.paint(Color("#1d222a"), 0.35, 0.25, 0.15)
		k.box(Vector3(hw * 1.96, y_mid - y_skirt, z_r - z_f), Vector3(0, (y_mid + y_skirt) * 0.5, 0.0), 0.0)
		k.livery(1, 0.22, 0.15, 0.12)
		k.box(Vector3(hw * 2.0, y_top - y_mid, z_r - z_f - 0.3), Vector3(0, (y_top + y_mid) * 0.5, 0.15), 0.0)
		k.glow(Color("#3ee8ff"), 0.65, true)
		k.box(Vector3(2.10, 0.09, 0.04), Vector3(0, 2.86, z_f + 0.16), 0.0)
		k.glow(Color("#eef8ff"), 0.88, true)
		k.box(Vector3(2.16, 0.08, 0.04), Vector3(0, 0.78, z_f - 0.02), 0.0)
		k.glow(Color("#e81818"), 0.54, false)
		k.box(Vector3(2.20, 0.10, 0.04), Vector3(0, 1.18, z_r + 0.02), 0.0)
		return k

	# 1) 하부 EV 스케이트보드 배터리 섀시(축 사이 대형 리브 배터리 팩 노출)
	k.paint(Color("#1a1f27"), 0.38, 0.28, 0.16)
	k.box(Vector3(1.40, 0.28, 8.8), Vector3(0, 0.54, 0.0), 0.02)
	# 축 사이 좌우 배터리 냉각 케이스 + 오렌지 HV 마크
	k.paint(Color("#242a34"), 0.36, 0.32, 0.16)
	k.box(Vector3(hw * 1.94, 0.66, 3.45), Vector3(0, 0.66, -0.45), 0.04)
	if lod == 0:
		k.steel()
		for s: float in [-1.0, 1.0]:
			for ry: float in [0.46, 0.58, 0.70, 0.82]:
				k.box(Vector3(0.022, 0.026, 3.10), Vector3(s * (hw - 0.02), ry, -0.45), 0.005)
			# 고전압 주황 포트 표시
			k.paint(Color("#f07818"), 0.35, 0.0, 0.1)
			k.box(Vector3(0.025, 0.14, 0.28), Vector3(s * (hw - 0.015), 0.66, -1.75), 0.005)
			k.steel()

	# 앞·뒤 에어로 스커트 + 휠아치(어두운 휠하우스 + 매끈한 아치 덮개)
	k.paint(Color("#1d222a"), 0.35, 0.25, 0.15)
	k.box(Vector3(hw * 1.96, y_mid - y_skirt, 1.32), Vector3(0, (y_mid + y_skirt) * 0.5, z_f + 0.66), 0.05)
	k.box(Vector3(hw * 1.96, y_mid - y_skirt, 0.90), Vector3(0, (y_mid + y_skirt) * 0.5, z_r - 0.45), 0.04)
	for ax: float in [ax_f, ax_r1, ax_r2]:
		for s: float in [-1.0, 1.0]:
			RoadModels.wheel_arch(k, s, hw, ax, 0.56, 0.62 if ax > 0.0 else 0.44, y_skirt, Color("#141820"), 0.024)
			k.paint(Color("#1d222a"), 0.35, 0.25, 0.15)
			RoadModels.arch_spandrel(k, s, s * hw, ax, 0.56, y_skirt, y_mid + 0.02, 0.04, 0.08)

	# 2) 운전석 없는 일체형 에어로 화물 포드(앞코가 유선형으로 매끈히 뒤로 흐름!)
	k.livery(1, 0.22, 0.14, 0.12)
	var pod_prof: Array = MeshKit.body_profile(hw * 2.0, y_mid, y_top, 0.24, 0.06, 5 if lod == 0 else 2)
	k.extrude(pod_prof, z_f, z_r, 0.55, [
		[z_f,        0.74, 0.50, 0.66],
		[z_f + 0.20, 0.90, 0.78, 0.36],
		[z_f + 0.58, 0.98, 0.95, 0.10],
		[z_f + 1.15, 1.00, 1.00, 0.00],
		[z_r - 0.18, 1.00, 1.00, 0.00],
		[z_r,        0.96, 0.98, 0.02],
	])
	# 전면 검은 광택 자율주행 센서 바이저(경사진 앞코 표면에 정확히 밀착해 노출!)
	k.paint(Color("#0d1016"), 0.10, 0.28, 0.04)
	var v_keep: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.RIGHT, 0.32), Vector3(0, 2.38, z_f + 0.16))
	k.box(Vector3(1.88, 0.68, 0.16), Vector3.ZERO, 0.04)
	# 스테레오 카메라·레이더 렌즈 3개 + 자율주행 청록 LED 상태바
	k.glow(Color("#38e8ff"), 0.78, true)
	k.box(Vector3(1.72, 0.06, 0.03), Vector3(0, 0.24, -0.09), 0.0)
	if lod == 0:
		k.bright_steel()
		for cx: float in [-0.46, 0.0, 0.46]:
			k.cyl(0.065, 0.05, Vector3(cx, -0.04, -0.08), "z", 12)
			k.paint(Color("#102438"), 0.06, 0.4, 0.0)
			k.cyl(0.046, 0.02, Vector3(cx, -0.04, -0.105), "z", 10)
			k.bright_steel()
	k.xf = v_keep
	# 전면 하부 검은 라디에이터/센서 인테이크 + 크롬 엠블럼 바
	k.paint(Color("#11151c"), 0.28, 0.25, 0.1)
	k.box(Vector3(1.76, 0.42, 0.10), Vector3(0, 1.56, z_f - 0.01), 0.03)
	# 전면 상단 자율주행 라이다(LIDAR) 센서 포드 3기 + 지붕 태양광 충전 패널
	k.paint(Color("#191e26"), 0.25, 0.35, 0.1)
	k.box(Vector3(1.16, 0.16, 0.36), Vector3(0, y_top + 0.06, z_f + 1.12), 0.04)
	for lx: float in [-0.38, 0.0, 0.38]:
		k.cyl(0.068, 0.12, Vector3(lx, y_top + 0.14, z_f + 1.04), "y", 14)
	if lod == 0:
		k.paint(Color("#122034"), 0.15, 0.35, 0.05)
		for sz: float in [-2.2, -0.5, 1.2, 2.9]:
			k.box(Vector3(1.92, 0.03, 1.48), Vector3(0, y_top + 0.015, sz), 0.008)
		# 측면 패널 분할 이음선 리브 + 상단 에어로 윙렛
		k.paint(Color("#191e26"), 0.3, 0.25, 0.1)
		for s: float in [-1.0, 1.0]:
			for dz: float in [-2.4, -0.6, 1.2, 3.0]:
				k.box(Vector3(0.02, 2.05, 0.03), Vector3(s * (hw + 0.004), 2.20, dz), 0.004)
	# 측면 자율주행 상태 표시 LED + 미래형 회사 보조색 스트라이프
	k.livery(2, 0.24, 0.16, 0.10)
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(0.018, 0.22, 7.6), Vector3(s * (hw + 0.006), 1.48, 0.45), 0.0)
		k.glow(Color("#38e8ff"), 0.55, true)
		k.box(Vector3(0.022, 0.04, 0.95), Vector3(s * (hw + 0.008), 2.86, z_f + 1.35), 0.0)
		if lod == 0:
			k.paint(Color("#151920"), 0.3, 0.3, 0.1)
			k.box(Vector3(0.08, 0.10, 0.26), Vector3(s * (hw + 0.03), 1.08, z_f + 1.10), 0.02)

	# 전면 풀와이드 백색 LED 헤드라이트 바 + 후면 풀와이드 빨강 LED 라이트바 + 전동 롤업 도어
	k.glow(Color("#eef8ff"), 0.88, true)
	k.box(Vector3(2.14, 0.075, 0.03), Vector3(0, 0.84, z_f - 0.015), 0.0)
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(0.06, 0.26, 0.03), Vector3(s * 1.04, 0.72, z_f - 0.015), 0.0)
	k.paint(Color("#141820"), 0.3, 0.2, 0.15)
	k.box(Vector3(2.26, 0.22, 0.05), Vector3(0, 1.18, z_r + 0.01), 0.012)
	k.glow(Color("#e81818"), 0.54, false)
	k.box(Vector3(2.16, 0.075, 0.02), Vector3(0, 1.18, z_r + 0.035), 0.0)
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(0.07, 0.56, 0.02), Vector3(s * 1.06, 1.46, z_r + 0.035), 0.0)
	# 후면 자동 롤업 셔터 도어 슬랫
	if lod == 0:
		k.paint(Color("#cfd5dc"), 0.32, 0.25, 0.14)
		for i: int in range(8):
			k.box(Vector3(2.04, 0.16, 0.03), Vector3(0, 1.54 + float(i) * 0.21, z_r + 0.008), 0.005)
	return k
