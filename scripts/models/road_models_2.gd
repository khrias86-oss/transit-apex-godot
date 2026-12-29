extends RefCounted

# 도로 차량 모형 묶음 2: 현대 버스(bus_2000, bus_2020) + 노면전차(tram_1950, tram_2000).
# 공통 도우미는 RoadModels(road_models.gd)를 사용한다.

# ===== 노면전차 공통 도우미(대차·팬터그래프) =====

# 노면전차 2축 궤도 대차(표준궤 1.435m, 바퀴 반지름 r=0.35~0.38m)
static func tram_bogie(k: MeshKit, z_center: float, wheelbase: float = 1.85, r: float = 0.37) -> void:
	var rx: float = 0.7535
	var h: float = wheelbase * 0.5
	if k.lod >= 2:
		k.iron()
		k.box(Vector3(1.80, 0.34, wheelbase + 0.55), Vector3(0, r + 0.06, z_center), 0.0)
		return
	for dz: float in [-h, h]:
		var wz: float = z_center + dz
		k.steel()
		k.cyl(0.06, 1.38, Vector3(0, r, wz), "x", 8)
		for s: float in [-1.0, 1.0]:
			var wx: float = s * rx
			k.bright_steel()
			k.cyl(r, 0.11, Vector3(wx, r, wz), "x", 18 if k.lod == 0 else 10)
			k.iron()
			k.cyl(r + 0.025, 0.025, Vector3(wx - s * 0.06, r, wz), "x", 18 if k.lod == 0 else 10)
			k.cyl(r * 0.55, 0.14, Vector3(wx, r, wz), "x", 10)
	# 대차 측프레임 + 자석 궤도 제동장치 + 코일 스프링
	k.iron()
	for s: float in [-1.0, 1.0]:
		var fx: float = s * 0.94
		k.box(Vector3(0.11, 0.22, wheelbase + 0.58), Vector3(fx, r + 0.06, z_center), 0.02)
		# 중앙 전자식 궤도 브레이크 슈(노면전차 대표 디테일)
		k.box(Vector3(0.10, 0.12, wheelbase * 0.52), Vector3(s * rx, 0.11, z_center), 0.015)
		if k.lod == 0:
			for dz: float in [-h, h]:
				k.paint(Color("#3a3d42"), 0.5, 0.6, 0.4)
				k.box(Vector3(0.16, 0.22, 0.24), Vector3(fx + s * 0.03, r, z_center + dz), 0.03)
			k.steel()
			for dz: float in [-0.22, 0.22]:
				k.cyl(0.085, 0.24, Vector3(fx, r + 0.24, z_center + dz), "y", 10)
	k.iron()
	k.box(Vector3(1.88, 0.16, 0.42), Vector3(0, r + 0.24, z_center), 0.02)


# 마름모 가위형 팬터그래프(1950년대 노면전차)
static func diamond_pantograph(k: MeshKit, base_pos: Vector3, rise: float = 1.05) -> void:
	if k.lod >= 2:
		k.steel()
		k.box(Vector3(1.10, 0.08, 0.14), base_pos + Vector3(0, rise, 0), 0.0)
		RoadModels.strut(k, base_pos + Vector3(0, 0.08, -0.45), base_pos + Vector3(0, rise, 0), 0.04, 0.04, 0.0)
		RoadModels.strut(k, base_pos + Vector3(0, 0.08, 0.45), base_pos + Vector3(0, rise, 0), 0.04, 0.04, 0.0)
		return
	# 애자(절연체) 4개 + 하부 프레임
	k.paint(Color("#7a3e2c"), 0.35, 0.0, 0.15)
	for sx: float in [-0.48, 0.48]:
		for sz: float in [-0.52, 0.52]:
			k.cyl(0.045, 0.12, base_pos + Vector3(sx, 0.06, sz), "y", 10)
	k.iron()
	k.box(Vector3(1.06, 0.05, 1.14), base_pos + Vector3(0, 0.13, 0), 0.01)
	# 마름모 하부암·상부암(좌우 대칭)
	var y0: float = base_pos.y + 0.16
	var ym: float = base_pos.y + 0.16 + rise * 0.48
	var yt: float = base_pos.y + 0.16 + rise
	k.steel()
	for sx: float in [-0.44, 0.44]:
		for sz: float in [-1.0, 1.0]:
			var p_bot := Vector3(base_pos.x + sx, y0, base_pos.z + sz * 0.42)
			var p_mid := Vector3(base_pos.x + sx * 0.88, ym, base_pos.z + sz * 0.86)
			var p_top := Vector3(base_pos.x + sx * 0.76, yt - 0.06, base_pos.z)
			RoadModels.strut(k, p_bot, p_mid, 0.028, 0.028, 0.004)
			RoadModels.strut(k, p_mid, p_top, 0.024, 0.024, 0.004)
	# 가로 연결봉 + 구리·카본 집전판(보우)
	k.cyl(0.022, 0.90, Vector3(base_pos.x, ym, base_pos.z - 0.86), "x", 8)
	k.cyl(0.022, 0.90, Vector3(base_pos.x, ym, base_pos.z + 0.86), "x", 8)
	k.copper()
	k.box(Vector3(1.26, 0.032, 0.16), Vector3(base_pos.x, yt, base_pos.z), 0.008)
	for s: float in [-1.0, 1.0]:
		RoadModels.strut(k, Vector3(base_pos.x + s * 0.62, yt, base_pos.z), Vector3(base_pos.x + s * 0.82, yt - 0.14, base_pos.z), 0.024, 0.06, 0.0)


# 싱글암(Z형) 현대 팬터그래프(2000년대 저상 노면전차)
static func single_arm_pantograph(k: MeshKit, base_pos: Vector3, rise: float = 0.98) -> void:
	if k.lod >= 2:
		k.steel()
		k.box(Vector3(1.18, 0.07, 0.14), base_pos + Vector3(0, rise, 0), 0.0)
		RoadModels.strut(k, base_pos + Vector3(0, 0.08, 0.45), base_pos + Vector3(0, rise, 0), 0.05, 0.05, 0.0)
		return
	k.paint(Color("#5c3a2e"), 0.35, 0.0, 0.12)
	for sx: float in [-0.42, 0.42]:
		for sz: float in [-0.36, 0.36]:
			k.cyl(0.042, 0.10, base_pos + Vector3(sx, 0.05, sz), "y", 8)
	k.iron()
	k.box(Vector3(0.94, 0.06, 0.84), base_pos + Vector3(0, 0.12, 0), 0.01)
	var p0 := base_pos + Vector3(0, 0.16, 0.28)
	var pk := base_pos + Vector3(0, 0.16 + rise * 0.48, -0.78)
	var pt := base_pos + Vector3(0, 0.16 + rise - 0.05, 0.06)
	k.paint(Color("#c43028"), 0.32, 0.2, 0.15)
	RoadModels.strut(k, p0, pk, 0.075, 0.055, 0.01)
	k.steel()
	for sx: float in [-0.26, 0.26]:
		RoadModels.strut(k, pk + Vector3(sx * 0.35, 0, 0), pt + Vector3(sx, 0, 0), 0.028, 0.028, 0.005)
	k.copper()
	k.box(Vector3(1.30, 0.032, 0.18), pt + Vector3(0, 0.05, 0), 0.008)
	for s: float in [-1.0, 1.0]:
		RoadModels.strut(k, pt + Vector3(s * 0.64, 0.05, 0), pt + Vector3(s * 0.84, -0.09, 0), 0.024, 0.06, 0.0)


# =========================================================================
# 3. bus_2000 : 2000년대 저상 시내버스 (12.0m)
# =========================================================================
static func bus_2000(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var hw: float = 1.275
	var z_f: float = -5.95
	var z_r: float = 5.95
	var ax_f: float = -3.40
	var ax_r: float = 2.60
	var wheel_r: float = 0.49
	var arch_r: float = 0.56
	var y_skirt: float = 0.28
	var y_arch_top: float = 0.96
	var y_belt: float = 1.08
	var y_header: float = 2.54
	var y_eave: float = 2.78
	var y_roof: float = 2.88
	var r_f: float = 0.28
	var r_r: float = 0.22

	RoadModels.road_axle(k, hw - 0.03, ax_f, wheel_r, 0.28, false, "modern")
	RoadModels.road_axle(k, hw - 0.03, ax_r, wheel_r, 0.27, true, "modern")

	if lod >= 2:
		k.livery(1, 0.28, 0.08, 0.2)
		k.box(Vector3(hw * 2.0, y_eave - y_skirt, z_r - z_f), Vector3(0, (y_eave + y_skirt) * 0.5, 0.0), 0.0)
		k.paint(Color("#d8dde2"), 0.38, 0.1, 0.2)
		k.box(Vector3(1.85, 0.28, 4.4), Vector3(0, y_eave + 0.14, -0.4), 0.0)
		k.lit_glass()
		k.box(Vector3(hw * 2.02, 1.36, 10.6), Vector3(0, 1.80, -0.15), 0.0)
		k.box(Vector3(2.30, 1.48, 0.06), Vector3(0, 1.88, z_f - 0.01), 0.0)
		k.glow(Color("#ffaa18"), 0.72, true)
		k.box(Vector3(1.55, 0.18, 0.04), Vector3(0, 2.56, z_f - 0.03), 0.0)
		RoadModels.headlight_rect(k, Vector3(-0.92, 0.66, z_f - 0.02), 0.34, 0.14)
		RoadModels.headlight_rect(k, Vector3(0.92, 0.66, z_f - 0.02), 0.34, 0.14)
		RoadModels.taillight(k, Vector3(-1.08, 1.10, z_r + 0.02), 0.18, 0.48, false)
		RoadModels.taillight(k, Vector3(1.08, 1.10, z_r + 0.02), 0.18, 0.48, false)
		return k

	k.iron()
	k.box(Vector3(1.14, 0.20, 11.2), Vector3(0, 0.38, 0.0), 0.0)

	var c_steps: int = 4 if lod == 0 else 2
	var belt_pts: Array = RoadModels.rounded_rect_xz(hw, z_f, z_r, r_f, r_r, c_steps)
	k.livery(1, 0.28, 0.08, 0.20)
	RoadModels.sweep_wall(k, belt_pts, [Vector2(0.0, y_arch_top), Vector2(0.0, y_belt), Vector2(-0.08, y_belt), Vector2(-0.08, y_arch_top)], true, 0.5)

	var fa0: float = ax_f - arch_r - 0.05
	var fa1: float = ax_f + arch_r + 0.05
	var ra0: float = ax_r - arch_r - 0.05
	var ra1: float = ax_r + arch_r + 0.05
	var y_floor: float = 0.42

	RoadModels.skirt_loft(k, [
		[z_f,        hw - 0.28, hw - 0.22, hw - 0.24, y_skirt + 0.06, 0.62, y_arch_top],
		[z_f + 0.16, hw - 0.08, hw - 0.04, hw - 0.05, y_skirt + 0.02, 0.62, y_arch_top],
		[z_f + 0.40, hw - 0.03, hw,        hw,        y_skirt,        0.62, y_arch_top],
		[fa0,        hw - 0.03, hw,        hw,        y_skirt,        0.62, y_arch_top],
	])
	k.box(Vector3(hw * 2.0, y_floor - y_skirt + 0.04, ra0 - fa1), Vector3(0, (y_floor + y_skirt) * 0.5, (fa1 + ra0) * 0.5), 0.0)
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(0.08, y_arch_top - y_floor + 0.02, ra0 - fa1), Vector3(s * (hw - 0.04), (y_arch_top + y_floor) * 0.5, (fa1 + ra0) * 0.5), 0.0)
	RoadModels.skirt_loft(k, [
		[ra1,        hw - 0.03, hw,        hw,        y_skirt,        0.64, y_arch_top],
		[z_r - 0.26, hw - 0.03, hw,        hw,        y_skirt,        0.64, y_arch_top],
		[z_r,        hw - 0.20, hw - 0.16, hw - 0.18, y_skirt + 0.04, 0.64, y_arch_top],
	])
	k.livery(1, 0.28, 0.08, 0.20)
	k.box(Vector3(hw * 1.92, y_header - y_belt, 0.68), Vector3(0, (y_header + y_belt) * 0.5, z_r - 0.36), 0.02)

	for s: float in [-1.0, 1.0]:
		RoadModels.wheel_arch(k, s, hw, ax_f, arch_r, 0.44, y_skirt, Color("#17191d"), 0.030)
		RoadModels.wheel_arch(k, s, hw, ax_r, arch_r, 0.66, y_skirt, Color("#17191d"), 0.030)
		k.livery(1, 0.28, 0.08, 0.20)
		RoadModels.arch_spandrel(k, s, s * hw, ax_f, arch_r, y_skirt, y_arch_top + 0.01, 0.05, 0.08)
		RoadModels.arch_spandrel(k, s, s * hw, ax_r, arch_r, y_skirt, y_arch_top + 0.01, 0.05, 0.08)

	# 휠아치 위로 깔끔히 올라간 회사 보조색 벨트 띠(아치와 겹치지 않음!)
	k.livery(2, 0.28, 0.06, 0.16)
	RoadModels.sweep_wall(k, belt_pts, [Vector2(0.012, 0.94), Vector2(0.012, 1.07), Vector2(-0.004, 1.07), Vector2(-0.004, 0.94)], true, 0.4)
	k.paint(Color("#191b20"), 0.45, 0.2, 0.25)
	k.box(Vector3(1.50, 0.24, 0.05), Vector3(0, 0.52, z_f - 0.01), 0.015)
	for s: float in [-1.0, 1.0]:
		RoadModels.headlight_rect(k, Vector3(s * 0.88, 0.66, z_f + 0.01), 0.34, 0.13)
		k.glow(Color("#fff2cf"), 0.60, true)
		k.cyl(0.052, 0.02, Vector3(s * 0.90, 0.45, z_f - 0.005), "z", 10)
		RoadModels.taillight(k, Vector3(s * 1.04, 1.15, z_r + 0.01), 0.16, 0.44, false)
		k.paint(Color("#f09418"), 0.2, 0.0, 0.0)
		k.box(Vector3(0.14, 0.12, 0.03), Vector3(s * 1.04, 0.84, z_r + 0.02), 0.006)
	k.glow(Color("#e81818"), 0.50, false)
	k.box(Vector3(0.56, 0.05, 0.03), Vector3(0, y_eave - 0.08, z_r + 0.01), 0.006)
	if lod == 0:
		k.paint(Color("#15171a"), 0.7, 0.2, 0.4)
		for i: int in range(6):
			k.box(Vector3(1.42, 0.04, 0.03), Vector3(0, 0.55 + float(i) * 0.095, z_r + 0.01), 0.004)

	# 실내
	k.paint(Color("#2d3138"), 0.88, 0.0, 0.35)
	k.box(Vector3(1.22, 0.05, 10.6), Vector3(0, y_floor, -0.20), 0.0)
	RoadModels.interior_paint(k, Color("#565c66"), 0.09)
	k.box(Vector3(1.16, 0.02, 10.4), Vector3(0, y_floor + 0.03, -0.20), 0.0)
	RoadModels.interior_paint(k, Color("#494e56"), 0.09)
	k.box(Vector3(2.26, 0.42, 2.6), Vector3(0, y_floor + 0.22, 4.0), 0.0)
	RoadModels.interior_paint(k, Color("#e4e8ee"), 0.24)
	k.box(Vector3(2.18, 0.04, 10.6), Vector3(0, y_header + 0.05, -0.25), 0.0)
	k.glow(Color("#fff6e0"), 0.84, true)
	for px: float in [-0.52, 0.52]:
		k.box(Vector3(0.14, 0.035, 9.6), Vector3(px, y_header + 0.01, -0.25), 0.0)

	RoadModels.interior_paint(k, Color("#2f333a"), 0.10)
	k.box(Vector3(1.45, 0.72, 0.46), Vector3(-0.46, y_floor + 0.38, z_f + 0.50), 0.02)
	RoadModels.steering_wheel(k, Vector3(-0.68, y_floor + 0.94, z_f + 0.88), 0.23, 0.82)
	RoadModels.passenger_seat(k, Vector3(-0.70, y_floor + 0.20, z_f + 1.28), -1.0, 0.52, Color("#243347"), false)
	if lod == 0:
		for sz: float in [-3.3, -2.35, -1.40, -0.45, 0.50, 1.45, 2.45]:
			RoadModels.passenger_seat(k, Vector3(-0.72, y_floor + 0.05, sz), -1.0, 0.84, Color("#255387"), false)
		for sz: float in [-2.35, -1.40, 1.45, 2.45]:
			RoadModels.passenger_seat(k, Vector3(0.72, y_floor + 0.05, sz), -1.0, 0.84, Color("#255387"), false)
		for sz: float in [3.50, 4.45]:
			RoadModels.passenger_seat(k, Vector3(-0.72, y_floor + 0.44, sz), -1.0, 0.84, Color("#255387"), false)
			RoadModels.passenger_seat(k, Vector3(0.72, y_floor + 0.44, sz), -1.0, 0.84, Color("#255387"), false)
		RoadModels.interior_paint(k, Color("#ecc024"), 0.16)
		for px: float in [-0.30, 0.30]:
			k.tube([Vector3(px, y_header - 0.14, -4.2), Vector3(px, y_header - 0.14, 4.4)], 0.019, 6)
			for pz: float in [-3.8, -1.8, 0.2, 2.2, 4.0]:
				k.tube([Vector3(px, y_floor + 0.04, pz), Vector3(px, y_header - 0.04, pz)], 0.020, 6)
	else:
		RoadModels.interior_paint(k, Color("#255387"), 0.14)
		for sz: float in [-3.0, -1.5, 0.0, 1.5, 3.0, 4.4]:
			k.box(Vector3(0.80, 0.78, 0.44), Vector3(-0.70, y_floor + 0.46, sz), 0.0)
			k.box(Vector3(0.80, 0.78, 0.44), Vector3(0.70, y_floor + 0.46, sz), 0.0)

	# 파노라마 창 + LED 행선지 + 지붕 냉방기
	var x_sill: float = hw - 0.03
	var x_top: float = hw - 0.06
	var hdr_pts: Array = RoadModels.rounded_rect_xz(x_top + 0.015, z_f + 0.08, z_r - 0.02, r_f - 0.03, r_r, c_steps)
	k.livery(1, 0.28, 0.08, 0.20)
	RoadModels.sweep_wall(k, hdr_pts, [Vector2(0.0, y_header), Vector2(0.0, y_eave), Vector2(-0.08, y_eave), Vector2(-0.08, y_header)], true, 0.5)

	k.paint(Color("#15171b"), 0.28, 0.1, 0.12)
	for zp: float in [-5.55, -4.10, -2.55, -1.00, 0.55, 2.10, 3.65, 5.15]:
		RoadModels.strut(k, Vector3(-x_sill, y_belt, zp), Vector3(-x_top, y_header + 0.02, zp), 0.056, 0.10, 0.008)
	for zp: float in [-5.55, -4.35, -2.85, -1.35, -0.10, 1.15, 2.65, 4.15, 5.15]:
		RoadModels.strut(k, Vector3(x_sill, y_belt, zp), Vector3(x_top, y_header + 0.02, zp), 0.056, 0.10, 0.008)
	RoadModels.sweep_wall(k, belt_pts, [Vector2(0.006, y_belt), Vector2(0.006, y_belt + 0.06), Vector2(-0.05, y_belt + 0.06), Vector2(-0.05, y_belt)], true, 0.4)
	RoadModels.sweep_wall(k, hdr_pts, [Vector2(0.006, y_header - 0.06), Vector2(0.006, y_header + 0.01), Vector2(-0.05, y_header + 0.01), Vector2(-0.05, y_header - 0.06)], true, 0.4)
	if lod == 1:
		k.lit_glass()
		k.box(Vector3(hw * 1.98, y_header - y_belt - 0.10, 10.6), Vector3(0, (y_header + y_belt) * 0.5, -0.2), 0.0)

	for dz: Array in [[-5.48, -4.42], [-0.04, 1.08]]:
		var dzm: float = (float(dz[0]) + float(dz[1])) * 0.5
		var dw: float = float(dz[1]) - float(dz[0])
		k.paint(Color("#16181c"), 0.4, 0.15, 0.2)
		k.box(Vector3(0.05, y_belt - y_skirt, dw), Vector3(hw - 0.01, (y_belt + y_skirt) * 0.5, dzm), 0.0)
		k.rubber()
		k.box(Vector3(0.045, y_header - y_skirt - 0.06, 0.04), Vector3(hw - 0.005, (y_header + y_skirt) * 0.5, dzm), 0.0)
		k.glass()
		k.box(Vector3(0.025, 0.58, dw - 0.10), Vector3(hw - 0.015, y_skirt + 0.36, dzm), 0.0)

	k.paint(Color("#15171b"), 0.28, 0.1, 0.12)
	for s: float in [-1.0, 1.0]:
		RoadModels.strut(k, Vector3(s * (hw - 0.18), y_belt, z_f + 0.06), Vector3(s * (x_top - 0.14), y_header + 0.04, z_f + 0.16), 0.10, 0.10, 0.015)
	k.paint(Color("#111216"), 0.3, 0.1, 0.1)
	k.box(Vector3(1.88, 0.28, 0.10), Vector3(0, y_header - 0.06, z_f + 0.12), 0.015)
	k.glow(Color("#ffaa18"), 0.72, true)
	k.box(Vector3(1.66, 0.16, 0.02), Vector3(0, y_header - 0.06, z_f + 0.065), 0.0)
	k.paint(Color("#111216"), 0.3, 0.1, 0.1)
	k.box(Vector3(0.04, 0.20, 0.92), Vector3(hw - 0.03, y_header - 0.16, -3.55), 0.008)
	k.glow(Color("#ffaa18"), 0.68, true)
	k.box(Vector3(0.02, 0.12, 0.80), Vector3(hw - 0.015, y_header - 0.16, -3.55), 0.0)
	if lod == 1:
		k.lit_glass()
		k.box(Vector3(2.16, 1.25, 0.04), Vector3(0, 1.78, z_f + 0.14), 0.0)
	RoadModels.wipers(k, z_f + 0.06, y_belt + 0.02, [-0.55, 0.42], 0.62)
	RoadModels.side_mirror(k, -1.0, Vector3(-1.20, 2.24, z_f + 0.30), 0.26, -0.32, 0.34, true)
	RoadModels.side_mirror(k, 1.0, Vector3(1.20, 2.24, z_f + 0.30), 0.26, -0.32, 0.34, true)

	k.livery(2, 0.32, 0.04, 0.18)
	RoadModels.dome_roof(k, x_top + 0.02, z_f + 0.07, z_r - 0.01, r_f - 0.03, r_r, y_eave - 0.01, y_roof - y_eave, 2, c_steps)
	k.paint(Color("#d8dde2"), 0.36, 0.12, 0.20)
	var ac_prof: Array = MeshKit.body_profile(1.88, y_roof - 0.02, y_roof + 0.30, 0.12, 0.03, 4)
	k.extrude(ac_prof, -2.55, 2.05, 0.55, [
		[-2.85, 0.78, 0.42, y_roof * 0.58],
		[-2.45, 1.0, 1.0, 0.0],
		[1.95, 1.0, 1.0, 0.0],
		[2.30, 0.82, 0.45, y_roof * 0.55],
	])
	if lod == 0:
		k.paint(Color("#24282e"), 0.6, 0.3, 0.35)
		for fz: float in [-1.55, -0.25, 1.05]:
			k.cyl(0.36, 0.04, Vector3(0, y_roof + 0.30, fz), "y", 16)
			k.steel()
			k.cyl(0.08, 0.05, Vector3(0, y_roof + 0.305, fz), "y", 10)
			k.paint(Color("#24282e"), 0.6, 0.3, 0.35)
		for s: float in [-1.0, 1.0]:
			k.box(Vector3(0.03, 0.14, 3.6), Vector3(s * 0.945, y_roof + 0.14, -0.25), 0.006)
	k.paint(Color("#cfd4da"), 0.4, 0.15, 0.22)
	k.box(Vector3(0.75, 0.06, 0.75), Vector3(0, y_roof + 0.02, 3.7), 0.015)
	return k


# =========================================================================
# 4. bus_2020 : 2020년대 전기 굴절버스 (18.0m)
# =========================================================================
static func bus_2020(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var hw: float = 1.275
	var z_f: float = -8.92
	var z_a1: float = 0.85
	var z_b0: float = 2.25
	var z_r: float = 8.92
	var ax_f: float = -6.15
	var ax_m: float = -0.65
	var ax_r: float = 5.95
	var wheel_r: float = 0.49
	var arch_r: float = 0.55
	var y_skirt: float = 0.26
	var y_arch_top: float = 0.94
	var y_belt: float = 1.04
	var y_header: float = 2.52
	var y_eave: float = 2.78
	var y_roof: float = 2.86

	RoadModels.road_axle(k, hw - 0.03, ax_f, wheel_r, 0.28, false, "ev")
	RoadModels.road_axle(k, hw - 0.03, ax_m, wheel_r, 0.26, true, "ev")
	RoadModels.road_axle(k, hw - 0.03, ax_r, wheel_r, 0.26, true, "ev")

	if lod >= 2:
		k.livery(1, 0.24, 0.12, 0.15)
		k.box(Vector3(hw * 2.0, y_eave - y_skirt, z_a1 - z_f), Vector3(0, (y_eave + y_skirt) * 0.5, (z_f + z_a1) * 0.5), 0.0)
		k.box(Vector3(hw * 2.0, y_eave - y_skirt, z_r - z_b0), Vector3(0, (y_eave + y_skirt) * 0.5, (z_b0 + z_r) * 0.5), 0.0)
		k.paint(Color("#1d2025"), 0.82, 0.0, 0.35)
		k.box(Vector3(hw * 1.90, y_eave - y_skirt - 0.18, z_b0 - z_a1 + 0.12), Vector3(0, (y_eave + y_skirt) * 0.5 + 0.04, (z_a1 + z_b0) * 0.5), 0.0)
		k.livery(2, 0.26, 0.1, 0.12)
		k.box(Vector3(2.28, 0.36, 7.6), Vector3(0, y_eave + 0.18, -3.9), 0.0)
		k.box(Vector3(2.28, 0.36, 4.8), Vector3(0, y_eave + 0.18, 5.6), 0.0)
		k.lit_glass()
		k.box(Vector3(hw * 2.02, 1.38, 8.6), Vector3(0, 1.78, -4.1), 0.0)
		k.box(Vector3(hw * 2.02, 1.38, 5.4), Vector3(0, 1.78, 5.3), 0.0)
		k.box(Vector3(2.34, 1.54, 0.06), Vector3(0, 1.84, z_f - 0.01), 0.0)
		k.glow(Color("#e8f8ff"), 0.85, true)
		k.box(Vector3(2.20, 0.09, 0.04), Vector3(0, 0.78, z_f - 0.02), 0.0)
		k.glow(Color("#e81818"), 0.52, false)
		k.box(Vector3(2.24, 0.10, 0.04), Vector3(0, 1.24, z_r + 0.02), 0.0)
		return k

	k.iron()
	k.box(Vector3(1.14, 0.18, z_a1 - z_f - 0.6), Vector3(0, 0.36, (z_f + z_a1) * 0.5), 0.0)
	k.box(Vector3(1.14, 0.18, z_r - z_b0 - 0.6), Vector3(0, 0.36, (z_b0 + z_r) * 0.5), 0.0)
	k.cyl(0.95, 0.12, Vector3(0, 0.42, (z_a1 + z_b0) * 0.5), "y", 14)

	var c_steps: int = 4 if lod == 0 else 2
	var y_floor: float = 0.40
	var sections: Array = [
		[z_f, z_a1, 0.36, 0.14, [ax_f, ax_m]],
		[z_b0, z_r, 0.14, 0.24, [ax_r]],
	]
	for sec: Array in sections:
		var s0: float = sec[0]
		var s1: float = sec[1]
		var rf_s: float = sec[2]
		var rr_s: float = sec[3]
		var axs: Array = sec[4]
		var pts_s: Array = RoadModels.rounded_rect_xz(hw, s0, s1, rf_s, rr_s, c_steps)
		k.livery(1, 0.24, 0.12, 0.15)
		RoadModels.sweep_wall(k, pts_s, [Vector2(0.0, y_arch_top), Vector2(0.0, y_belt), Vector2(-0.07, y_belt), Vector2(-0.07, y_arch_top)], true, 0.5)
		# 깔끔한 은색/보조색 허리 액센트 라인
		k.livery(2, 0.26, 0.15, 0.10)
		RoadModels.sweep_wall(k, pts_s, [Vector2(0.012, 0.94), Vector2(0.012, 1.02), Vector2(-0.004, 1.02), Vector2(-0.004, 0.94)], true, 0.4)
		var cuts: Array = [s0]
		for ax: float in axs:
			cuts.append(ax - arch_r - 0.04)
			cuts.append(ax + arch_r + 0.04)
		cuts.append(s1)
		for ci: int in range(0, cuts.size(), 2):
			var cz0: float = cuts[ci]
			var cz1: float = cuts[ci + 1]
			if cz1 - cz0 < 0.10:
				continue
			k.livery(1, 0.24, 0.12, 0.15)
			k.box(Vector3(hw * 2.0, y_floor - y_skirt + 0.04, cz1 - cz0), Vector3(0, (y_floor + y_skirt) * 0.5, (cz0 + cz1) * 0.5), 0.01)
			for s: float in [-1.0, 1.0]:
				k.box(Vector3(0.08, y_arch_top - y_floor + 0.02, cz1 - cz0), Vector3(s * (hw - 0.04), (y_arch_top + y_floor) * 0.5, (cz0 + cz1) * 0.5), 0.0)
		if s0 < -5.0:
			# 유선형 앞코 노즈 콘
			k.livery(1, 0.24, 0.12, 0.15)
			RoadModels.skirt_loft(k, [
				[s0 - 0.06, hw - 0.40, hw - 0.32, hw - 0.34, y_skirt + 0.08, 0.58, y_arch_top],
				[s0 + 0.14, hw - 0.12, hw - 0.06, hw - 0.08, y_skirt + 0.02, 0.58, y_arch_top],
				[s0 + 0.42, hw - 0.03, hw,        hw,        y_skirt,        0.58, y_arch_top],
			])
		if s1 > 5.0:
			k.livery(1, 0.24, 0.12, 0.15)
			k.box(Vector3(hw * 1.92, y_header - y_skirt, 0.52), Vector3(0, (y_header + y_skirt) * 0.5, s1 - 0.26), 0.04)
		for ax: float in axs:
			var is_dual: bool = (ax > -2.0)
			for s: float in [-1.0, 1.0]:
				RoadModels.wheel_arch(k, s, hw, ax, arch_r, 0.64 if is_dual else 0.44, y_skirt, Color("#15181e"), 0.026)
				k.livery(1, 0.24, 0.12, 0.15)
				RoadModels.arch_spandrel(k, s, s * hw, ax, arch_r, y_skirt, y_arch_top + 0.01, 0.04, 0.08)

		var hdr_s: Array = RoadModels.rounded_rect_xz(hw - 0.045, s0 + (0.14 if s0 < -5.0 else 0.0), s1 - (0.04 if s1 > 5.0 else 0.0), maxf(0.11, rf_s * 0.80), maxf(0.11, rr_s * 0.80), c_steps)
		k.livery(1, 0.24, 0.12, 0.15)
		RoadModels.sweep_wall(k, hdr_s, [Vector2(0.0, y_header), Vector2(0.0, y_eave), Vector2(-0.07, y_eave), Vector2(-0.07, y_header)], true, 0.5)
		k.livery(2, 0.26, 0.08, 0.14)
		RoadModels.dome_roof(k, hw - 0.04, s0 + (0.12 if s0 < -5.0 else 0.0), s1 - (0.04 if s1 > 5.0 else 0.0), maxf(0.11, rf_s * 0.80), maxf(0.11, rr_s * 0.80), y_eave - 0.01, y_roof - y_eave, 2, c_steps)

	# 중앙 아코디언 벨로우즈 관절
	RoadModels.bellows_joint(k, hw * 1.92, y_skirt + 0.16, y_eave - 0.02, z_a1 - 0.06, z_b0 + 0.06, 7)

	# 지붕 전기 배터리 팩 & 에어로 페어링
	var roof_pods: Array = [
		[-7.35, -3.60, true],
		[-3.10,  0.40, false],
		[ 2.75,  5.55, false],
		[ 5.95,  8.25, false],
	]
	k.livery(2, 0.26, 0.10, 0.14)
	for seg: Array in [[-7.95, 0.65], [2.45, 8.55]]:
		for s: float in [-1.0, 1.0]:
			k.box(Vector3(0.08, 0.38, float(seg[1]) - float(seg[0])), Vector3(s * (hw - 0.09), y_eave + 0.18, (float(seg[0]) + float(seg[1])) * 0.5), 0.02)
	for pod: Array in roof_pods:
		var pzm: float = (float(pod[0]) + float(pod[1])) * 0.5
		var pzl: float = float(pod[1]) - float(pod[0])
		k.paint(Color("#d5dbe2"), 0.34, 0.20, 0.16)
		k.box(Vector3(2.14, 0.36, pzl), Vector3(0, y_roof + 0.17, pzm), 0.035)
		k.paint(Color("#e87518"), 0.35, 0.0, 0.1)
		k.box(Vector3(2.18, 0.036, pzl - 0.25), Vector3(0, y_roof + 0.24, pzm), 0.0)
		if lod == 0:
			k.paint(Color("#242830"), 0.55, 0.35, 0.25)
			k.box(Vector3(1.55, 0.03, pzl - 0.45), Vector3(0, y_roof + 0.355, pzm), 0.006)
			if pod[2]:
				k.copper()
				for rx: float in [-0.36, 0.36]:
					k.box(Vector3(0.07, 0.06, 1.65), Vector3(rx, y_roof + 0.39, pzm - 0.4), 0.01)

	# 2020 EV 전면 마스크·스플리터·LED 라이트바 + 후면 어두운 패널·디퓨저·라이트바
	k.paint(Color("#12151b"), 0.22, 0.2, 0.1)
	k.box(Vector3(2.10, 0.36, 0.06), Vector3(0, 0.72, z_f - 0.06), 0.018)
	k.paint(Color("#252a32"), 0.4, 0.35, 0.2)
	k.box(Vector3(2.26, 0.10, 0.14), Vector3(0, 0.34, z_f - 0.05), 0.02)
	k.glow(Color("#eef8ff"), 0.88, true)
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(0.40, 0.062, 0.03), Vector3(s * 0.78, 0.78, z_f - 0.088), 0.0)
		k.box(Vector3(0.22, 0.042, 0.03), Vector3(s * 0.86, 0.67, z_f - 0.088), 0.0)
	k.glow(Color("#54d8ff"), 0.45, true)
	k.box(Vector3(0.54, 0.028, 0.02), Vector3(0, 0.78, z_f - 0.088), 0.0)
	k.paint(Color("#101216"), 0.25, 0.1, 0.08)
	k.box(Vector3(1.94, 0.26, 0.08), Vector3(0, y_header - 0.06, z_f + 0.16), 0.012)
	k.glow(Color("#ffdd78"), 0.74, true)
	k.box(Vector3(1.74, 0.15, 0.02), Vector3(0, y_header - 0.06, z_f + 0.115), 0.0)
	# 후면 상단 검정 글라스 트림 + 풀와이드 빨강 LED 라이트바 + 하단 디퓨저 + 번호판
	k.glass()
	k.box(Vector3(2.04, 0.76, 0.03), Vector3(0, 2.02, z_r + 0.008), 0.0)
	k.paint(Color("#14171c"), 0.3, 0.15, 0.15)
	k.box(Vector3(2.24, 0.22, 0.04), Vector3(0, 1.24, z_r + 0.01), 0.01)
	k.box(Vector3(2.26, 0.20, 0.06), Vector3(0, 0.44, z_r + 0.015), 0.015)
	k.glow(Color("#e81818"), 0.52, false)
	k.box(Vector3(2.14, 0.075, 0.02), Vector3(0, 1.24, z_r + 0.032), 0.0)
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(0.08, 0.42, 0.02), Vector3(s * 1.04, 1.44, z_r + 0.03), 0.0)
	k.paint(Color("#f2f4f8"), 0.35, 0.0, 0.1)
	k.box(Vector3(0.46, 0.12, 0.02), Vector3(0, 0.80, z_r + 0.018), 0.004)

	# 실내
	for cabin: Array in [[z_f + 0.55, z_a1 - 0.15], [z_b0 + 0.15, z_r - 0.65]]:
		var cm: float = (float(cabin[0]) + float(cabin[1])) * 0.5
		var cl: float = float(cabin[1]) - float(cabin[0])
		k.paint(Color("#2a2f36"), 0.88, 0.0, 0.3)
		k.box(Vector3(1.20, 0.05, cl), Vector3(0, y_floor, cm), 0.0)
		RoadModels.interior_paint(k, Color("#5a626e"), 0.09)
		k.box(Vector3(1.14, 0.02, cl - 0.1), Vector3(0, y_floor + 0.03, cm), 0.0)
		RoadModels.interior_paint(k, Color("#e8edf2"), 0.24)
		k.box(Vector3(2.16, 0.04, cl), Vector3(0, y_header + 0.05, cm), 0.0)
		k.glow(Color("#f4f8ff"), 0.82, true)
		for px: float in [-0.56, 0.56]:
			k.box(Vector3(0.11, 0.03, cl - 0.3), Vector3(px, y_header + 0.01, cm), 0.0)

	RoadModels.interior_paint(k, Color("#262b32"), 0.10)
	k.box(Vector3(1.45, 0.72, 0.44), Vector3(-0.46, y_floor + 0.38, z_f + 0.56), 0.02)
	RoadModels.steering_wheel(k, Vector3(-0.68, y_floor + 0.94, z_f + 0.92), 0.22, 0.82)
	if lod == 0:
		for sz: float in [-6.0, -4.9, -3.8, -2.7, -1.6, -0.5, 3.3, 4.4, 5.5, 6.6, 7.6]:
			RoadModels.passenger_seat(k, Vector3(-0.72, y_floor + 0.05, sz), -1.0, 0.84, Color("#245f6b"), false)
		for sz: float in [-6.0, -4.9, -3.8, -0.5, 3.3, 4.4, 7.6]:
			RoadModels.passenger_seat(k, Vector3(0.72, y_floor + 0.05, sz), -1.0, 0.84, Color("#245f6b"), false)
		RoadModels.interior_paint(k, Color("#b8e036"), 0.16)
		for px: float in [-0.30, 0.30]:
			k.tube([Vector3(px, y_header - 0.14, -7.2), Vector3(px, y_header - 0.14, 0.4)], 0.018, 6)
			k.tube([Vector3(px, y_header - 0.14, 2.7), Vector3(px, y_header - 0.14, 7.8)], 0.018, 6)
			for pz: float in [-6.5, -4.0, -1.5, 3.4, 5.8, 7.4]:
				k.tube([Vector3(px, y_floor + 0.04, pz), Vector3(px, y_header - 0.04, pz)], 0.019, 6)
	else:
		RoadModels.interior_paint(k, Color("#245f6b"), 0.14)
		for sz: float in [-5.8, -3.6, -1.4, 3.6, 5.8, 7.4]:
			k.box(Vector3(0.80, 0.78, 0.44), Vector3(-0.70, y_floor + 0.46, sz), 0.0)
			k.box(Vector3(0.80, 0.78, 0.44), Vector3(0.70, y_floor + 0.46, sz), 0.0)

	var x_sill: float = hw - 0.03
	var x_top: float = hw - 0.055
	k.paint(Color("#14171c"), 0.25, 0.12, 0.10)
	for zp: float in [-8.40, -6.70, -5.00, -3.30, -1.60, 0.10, 0.78, 2.34, 3.90, 5.50, 7.10, 8.30]:
		RoadModels.strut(k, Vector3(-x_sill, y_belt, zp), Vector3(-x_top, y_header + 0.02, zp), 0.054, 0.095, 0.008)
		RoadModels.strut(k, Vector3(x_sill, y_belt, zp), Vector3(x_top, y_header + 0.02, zp), 0.054, 0.095, 0.008)
	for s: float in [-1.0, 1.0]:
		RoadModels.strut(k, Vector3(s * (hw - 0.22), y_belt, z_f + 0.08), Vector3(s * (x_top - 0.16), y_header + 0.04, z_f + 0.22), 0.10, 0.10, 0.014)
	for dz: Array in [[-8.35, -7.25], [-2.75, -1.65], [5.55, 6.65]]:
		var dzm: float = (float(dz[0]) + float(dz[1])) * 0.5
		var dw: float = float(dz[1]) - float(dz[0])
		k.rubber()
		k.box(Vector3(0.045, y_header - y_skirt - 0.06, 0.04), Vector3(hw - 0.005, (y_header + y_skirt) * 0.5, dzm), 0.0)
		k.glass()
		k.box(Vector3(0.025, 0.62, dw - 0.10), Vector3(hw - 0.015, y_skirt + 0.36, dzm), 0.0)
	if lod == 1:
		k.lit_glass()
		k.box(Vector3(hw * 1.98, y_header - y_belt - 0.10, 9.0), Vector3(0, (y_header + y_belt) * 0.5, -4.1), 0.0)
		k.box(Vector3(hw * 1.98, y_header - y_belt - 0.10, 5.8), Vector3(0, (y_header + y_belt) * 0.5, 5.3), 0.0)
		k.box(Vector3(2.20, 1.28, 0.04), Vector3(0, 1.78, z_f + 0.18), 0.0)
	RoadModels.wipers(k, z_f + 0.08, y_belt + 0.02, [-0.58, 0.44], 0.62)
	if lod == 0:
		k.paint(Color("#191d24"), 0.25, 0.25, 0.1)
		for s: float in [-1.0, 1.0]:
			k.tube([Vector3(s * 1.18, 2.38, z_f + 0.34), Vector3(s * 1.44, 2.38, z_f + 0.16)], 0.022, 6)
			k.box(Vector3(0.06, 0.08, 0.12), Vector3(s * 1.45, 2.38, z_f + 0.16), 0.015)
	return k


# =========================================================================
# 5. tram_1950 : 1950년대 단칸 노면전차 (11.5m)
#   - 양방향 대칭 둥근 차체, 표준궤 대차 2기, 이중 채광 지붕(클레어스토리)
#   - 마름모 팬터그래프, 앞뒤 안전망(카우캐처), 목재 벤치 실내
# =========================================================================
static func tram_1950(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var hw: float = 1.18          # 전폭 2.36m
	var z_f: float = -5.65        # 길이 11.5m
	var z_r: float = 5.65
	var y_skirt: float = 0.68     # 대차가 드러나는 높은 클래식 전차 치마선
	var y_belt: float = 1.56
	var y_header: float = 2.50
	var y_eave: float = 2.66
	var y_roof: float = 2.98
	var y_clere: float = 3.22     # 이중 채광 지붕
	var r_end: float = 0.66       # 양끝 둥근 곡률

	tram_bogie(k, -3.05, 1.80, 0.37)
	tram_bogie(k, 3.05, 1.80, 0.37)
	diamond_pantograph(k, Vector3(0, y_clere, 0.0), 1.02)

	if lod >= 2:
		k.livery(1, 0.34, 0.05, 0.26)
		k.box(Vector3(hw * 2.0, y_belt - y_skirt, z_r - z_f), Vector3(0, (y_belt + y_skirt) * 0.5, 0.0), 0.0)
		k.livery(2, 0.34, 0.02, 0.22)
		k.box(Vector3(hw * 1.94, y_eave - y_belt, z_r - z_f - 0.16), Vector3(0, (y_eave + y_belt) * 0.5, 0.0), 0.0)
		RoadModels.dome_roof(k, hw * 0.96, z_f + 0.08, z_r - 0.08, 0.55, 0.55, y_eave - 0.01, y_roof - y_eave, 2, 2)
		k.paint(Color("#46423c"), 0.72, 0.05, 0.35)
		k.box(Vector3(1.26, 0.24, 7.6), Vector3(0, y_roof + 0.12, 0.0), 0.0)
		k.lit_glass()
		k.box(Vector3(hw * 1.98, 0.78, 9.2), Vector3(0, 2.02, 0.0), 0.0)
		RoadModels.headlight_round(k, Vector3(0, 1.06, z_f - 0.02), 0.14, false)
		RoadModels.taillight(k, Vector3(0, 1.06, z_r + 0.02), 0.20, 0.20, true)
		return k

	# 하부 섀시 프레임 + 양끝 안전망(카우캐처) + 연결기
	k.iron()
	k.box(Vector3(1.70, 0.22, 10.6), Vector3(0, 0.64, 0.0), 0.02)
	for dir: float in [-1.0, 1.0]:
		var ze: float = dir * 5.65
		# 전면 안전 범퍼·안전망(전차 특유의 슬랫 가드)
		k.iron()
		k.box(Vector3(1.86, 0.14, 0.14), Vector3(0, 0.68, ze + dir * 0.10), 0.02)
		if lod == 0:
			for gx: float in [-0.72, -0.48, -0.24, 0.0, 0.24, 0.48, 0.72]:
				RoadModels.strut(k, Vector3(gx, 0.56, ze - dir * 0.08), Vector3(gx, 0.24, ze + dir * 0.18), 0.026, 0.026, 0.0)
			k.box(Vector3(1.56, 0.035, 0.04), Vector3(0, 0.24, ze + dir * 0.18), 0.0)
		# 승강 계단(양끝 오른쪽 +X / 왼쪽 -X)
		for s: float in [-1.0, 1.0]:
			k.steel()
			k.box(Vector3(0.24, 0.035, 1.10), Vector3(s * (hw - 0.08), 0.40, dir * 4.45), 0.005)
			k.box(Vector3(0.20, 0.035, 1.10), Vector3(s * (hw - 0.14), 0.62, dir * 4.45), 0.005)

	# 속이 빈 하부 차체(y_skirt ~ y_belt) + 허리띠 + 황동 장식선
	var c_steps: int = 5 if lod == 0 else 2
	var belt_pts: Array = RoadModels.rounded_rect_xz(hw, z_f, z_r, r_end, r_end, c_steps)
	k.livery(1, 0.34, 0.05, 0.25)
	RoadModels.sweep_wall(k, belt_pts, [
		Vector2(-0.04, y_skirt),
		Vector2(0.0, y_skirt + 0.08),
		Vector2(0.0, y_belt),
		Vector2(-0.09, y_belt),
		Vector2(-0.09, y_skirt),
	], true, 0.55)
	k.livery(2, 0.34, 0.02, 0.18)
	RoadModels.sweep_wall(k, belt_pts, [Vector2(0.012, 1.28), Vector2(0.012, 1.50), Vector2(-0.004, 1.50), Vector2(-0.004, 1.28)], true, 0.4)
	k.brass()
	RoadModels.sweep_wall(k, belt_pts, [Vector2(0.020, 1.255), Vector2(0.020, 1.285), Vector2(-0.004, 1.285), Vector2(-0.004, 1.255)], true, 0.4)
	RoadModels.sweep_wall(k, belt_pts, [Vector2(0.020, 1.50), Vector2(0.020, 1.53), Vector2(-0.004, 1.53), Vector2(-0.004, 1.50)], true, 0.4)

	# 앞·뒤 중앙 대형 원형 전조등 + 후미등
	RoadModels.headlight_round(k, Vector3(0, 1.06, z_f - 0.02), 0.14, true)
	RoadModels.taillight(k, Vector3(-0.62, 0.96, z_r + 0.02), 0.14, 0.14, true)
	RoadModels.taillight(k, Vector3(0.62, 0.96, z_r + 0.02), 0.14, 0.14, true)
	k.brass()
	k.cyl(0.14, 0.05, Vector3(0, 1.06, z_r + 0.02), "z", 14)
	k.glass()
	k.cyl(0.11, 0.02, Vector3(0, 1.06, z_r + 0.045), "z", 12)

	# 실내(목재 바닥 + 양옆 롱 벤치 목재 좌석 + 황동 운전대 + 따뜻한 전구 조명)
	var y_floor: float = 0.80
	RoadModels.interior_paint(k, Color("#6b4b2e"), 0.10)
	k.box(Vector3(2.12, 0.06, 9.8), Vector3(0, y_floor, 0.0), 0.0)
	RoadModels.interior_paint(k, Color("#e4d5b4"), 0.24)
	k.box(Vector3(1.88, 0.04, 9.2), Vector3(0, y_header + 0.08, 0.0), 0.0)
	k.glow(Color("#ffdf94"), 0.85, true)
	for lz: float in [-3.4, -1.7, 0.0, 1.7, 3.4]:
		k.ball(0.10, Vector3(0, y_header + 0.02, lz), 8)
	# 양옆 길이 방향 클래식 목재 벤치 + 황동 손잡이 봉
	RoadModels.interior_paint(k, Color("#8a582e"), 0.15)
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(0.42, 0.10, 6.8), Vector3(s * 0.82, y_floor + 0.42, 0.0), 0.02)
		k.box(Vector3(0.08, 0.48, 6.8), Vector3(s * 1.02, y_floor + 0.68, 0.0), 0.02)
	if lod == 0:
		k.brass()
		for dir: float in [-1.0, 1.0]:
			# 앞뒤 운전 제어기 기둥(마스터 컨트롤러)
			k.cyl(0.13, 0.92, Vector3(-dir * 0.18, y_floor + 0.48, dir * 4.82), "y", 12, 0.02)
			k.box(Vector3(0.24, 0.03, 0.04), Vector3(-dir * 0.18, y_floor + 0.96, dir * 4.82), 0.006)
		for px: float in [-0.46, 0.46]:
			k.tube([Vector3(px, y_header - 0.10, -3.8), Vector3(px, y_header - 0.10, 3.8)], 0.017, 6)
			for pz: float in [-3.2, -1.0, 1.0, 3.2]:
				k.tube([Vector3(px, y_floor + 0.03, pz), Vector3(px, y_header - 0.02, pz)], 0.017, 6)

	# 상단 헤더 + 클래식 목재 창기둥 + 아치형 창틀
	var x_sill: float = hw - 0.04
	var x_top: float = hw - 0.075
	var hdr_pts: Array = RoadModels.rounded_rect_xz(x_top + 0.015, z_f + 0.06, z_r - 0.06, r_end - 0.04, r_end - 0.04, c_steps)
	k.livery(2, 0.34, 0.02, 0.20)
	RoadModels.sweep_wall(k, hdr_pts, [Vector2(0.0, y_header), Vector2(0.0, y_eave), Vector2(-0.08, y_eave), Vector2(-0.08, y_header)], true, 0.55)

	var z_ps: Array = [-4.90, -3.85, -2.75, -1.65, -0.55, 0.55, 1.65, 2.75, 3.85, 4.90]
	k.wood(Color("#6c4324"))
	for zp: float in z_ps:
		for s: float in [-1.0, 1.0]:
			RoadModels.strut(k, Vector3(s * x_sill, y_belt, zp), Vector3(s * x_top, y_header + 0.02, zp), 0.068, 0.10, 0.010)
	# 창 가로 분할 바(상단 아치 채광창)
	for i: int in range(z_ps.size() - 1):
		var zm: float = (float(z_ps[i]) + float(z_ps[i + 1])) * 0.5
		var zw: float = float(z_ps[i + 1]) - float(z_ps[i]) - 0.08
		for s: float in [-1.0, 1.0]:
			k.wood(Color("#6c4324"))
			k.box(Vector3(0.05, 0.038, zw), Vector3(s * (x_sill - 0.015), y_header - 0.24, zm), 0.005)
			if lod == 1:
				k.lit_glass()
				k.box(Vector3(0.02, y_header - y_belt - 0.08, zw - 0.04), Vector3(s * (x_sill - 0.02), (y_belt + y_header) * 0.5, zm), 0.0)
	# 앞뒤 3분할 곡면 창 기둥
	var cos45: float = 0.7071
	k.wood(Color("#6c4324"))
	for dir: float in [-1.0, 1.0]:
		var zb: float = dir * 5.65
		var zt: float = dir * 5.59
		for s: float in [-1.0, 1.0]:
			var cb := Vector3(s * (hw - r_end + r_end * cos45 - 0.03), y_belt, zb - dir * (r_end - r_end * cos45 + 0.03))
			var ct := Vector3(s * (x_top - (r_end - 0.04) + (r_end - 0.04) * cos45 - 0.02), y_header + 0.02, zt - dir * ((r_end - 0.04) - (r_end - 0.04) * cos45 + 0.02))
			RoadModels.strut(k, cb, ct, 0.085, 0.085, 0.012)
			RoadModels.strut(k, Vector3(s * 0.36, y_belt, zb - dir * 0.03), Vector3(s * 0.34, y_header + 0.02, zt - dir * 0.03), 0.055, 0.055, 0.008)
	RoadModels.wipers(k, z_f + 0.03, y_belt + 0.04, [-0.18], 0.48)

	# 둥근 하부 지붕 + 이중 채광 지붕(클레어스토리) + 지붕 저항기 상자
	k.paint(Color("#4c4740"), 0.74, 0.05, 0.38)
	RoadModels.dome_roof(k, x_top + 0.05, z_f + 0.02, z_r - 0.02, r_end - 0.02, r_end - 0.02, y_eave - 0.01, y_roof - y_eave, 4 if lod == 0 else 2, c_steps)
	# 클레어스토리(이중 채광 상부 지붕)
	k.livery(2, 0.36, 0.02, 0.24)
	k.box(Vector3(1.24, 0.20, 7.6), Vector3(0, y_roof + 0.06, 0.0), 0.02)
	k.paint(Color("#3f3c37"), 0.78, 0.05, 0.42)
	RoadModels.dome_roof(k, 0.72, -4.15, 4.15, 0.28, 0.28, y_roof + 0.15, 0.14, 3 if lod == 0 else 2, 3 if lod == 0 else 2)
	if lod == 0:
		# 채광창 작은 유리들 + 지붕 저항기 코일 박스 + 황동 전차 종 + 목재 창틀 하부 살대
		k.lit_glass()
		for vz: float in [-3.1, -2.2, -1.3, -0.4, 0.5, 1.4, 2.3, 3.2]:
			for s: float in [-1.0, 1.0]:
				k.box(Vector3(0.03, 0.11, 0.58), Vector3(s * 0.62, y_roof + 0.07, vz), 0.0)
		k.iron()
		for rz: float in [-2.4, 2.4]:
			k.box(Vector3(0.74, 0.12, 1.15), Vector3(0, y_clere + 0.05, rz), 0.015)
			k.steel()
			for ri: int in range(6):
				k.box(Vector3(0.66, 0.025, 0.04), Vector3(0, y_clere + 0.12, rz - 0.42 + float(ri) * 0.168), 0.005)
			k.iron()
		k.brass()
		for dir: float in [-1.0, 1.0]:
			k.cyl(0.11, 0.07, Vector3(0.45, y_eave + 0.24, dir * 4.55), "y", 14, 0.015)
		k.wood(Color("#5a361b"))
		for i: int in range(z_ps.size() - 1):
			var zm: float = (float(z_ps[i]) + float(z_ps[i + 1])) * 0.5
			var zw: float = float(z_ps[i + 1]) - float(z_ps[i]) - 0.08
			for s: float in [-1.0, 1.0]:
				k.box(Vector3(0.055, 0.045, zw), Vector3(s * (x_sill - 0.01), y_belt + 0.024, zm), 0.008)
				k.box(Vector3(0.055, 0.045, zw), Vector3(s * (x_top - 0.01), y_header - 0.022, zm), 0.008)
				k.brass()
				k.box(Vector3(0.02, 0.02, zw - 0.06), Vector3(s * (x_sill - 0.03), y_belt + 0.16, zm), 0.004)
				k.wood(Color("#5a361b"))
	# 양끝 행선지 표시 박스
	for dir: float in [-1.0, 1.0]:
		k.paint(Color("#1f2022"), 0.5, 0.2, 0.3)
		k.box(Vector3(0.96, 0.20, 0.18), Vector3(0, y_eave + 0.14, dir * 5.38), 0.02)
		k.glow(Color("#ffe59e"), 0.60, true)
		k.box(Vector3(0.84, 0.12, 0.02), Vector3(0, y_eave + 0.14, dir * 5.475), 0.0)
	return k


# =========================================================================
# 6. tram_2000 : 2000년대 저상 3칸 관절 노면전차 (22.0m)
#   - 앞·중·뒤 3개 차체 + 관절 벨로우즈 2개 + 궤도 대차 3기 + 싱글암 팬터그래프
#   - 유선형 앞뒤 운전실, 대형 파노라마 저상 창, 지붕 공조·전장 장비
# =========================================================================
static func tram_2000(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var hw: float = 1.23          # 전폭 2.46m
	var y_skirt: float = 0.26     # 100% 저상 노면전차
	var y_belt: float = 0.96
	var y_header: float = 2.52
	var y_eave: float = 2.80
	var y_roof: float = 2.92

	# 3개 대차(앞칸 -7.4, 중앙칸 0.0, 뒤칸 +7.4) + 중앙 싱글암 팬터그래프
	tram_bogie(k, -7.40, 1.75, 0.34)
	tram_bogie(k, 0.0, 1.75, 0.34)
	tram_bogie(k, 7.40, 1.75, 0.34)
	single_arm_pantograph(k, Vector3(0, y_roof + 0.18, 0.0), 0.96)

	# 3개 모듈 범위: 앞[-10.90..-4.20], 중[-3.25..+3.25], 뒤[+4.20..+10.90]
	var mods: Array = [
		[-10.90, -4.20, -1],  # 앞 선두칸
		[-3.25,   3.25,  0],  # 중앙칸
		[ 4.20,  10.90,  1],  # 뒤 선두칸
	]

	if lod >= 2:
		for m: Array in mods:
			var mz0: float = m[0]
			var mz1: float = m[1]
			k.livery(1, 0.26, 0.10, 0.18)
			k.box(Vector3(hw * 2.0, y_eave - y_skirt, mz1 - mz0), Vector3(0, (y_eave + y_skirt) * 0.5, (mz0 + mz1) * 0.5), 0.0)
			k.livery(2, 0.28, 0.08, 0.15)
			k.box(Vector3(2.14, 0.30, (mz1 - mz0) - 0.6), Vector3(0, y_eave + 0.15, (mz0 + mz1) * 0.5), 0.0)
			k.lit_glass()
			k.box(Vector3(hw * 2.02, 1.44, (mz1 - mz0) - 0.5), Vector3(0, 1.74, (mz0 + mz1) * 0.5), 0.0)
		k.paint(Color("#1d2026"), 0.84, 0.0, 0.35)
		k.box(Vector3(hw * 1.90, y_eave - y_skirt - 0.16, 1.05), Vector3(0, (y_eave + y_skirt) * 0.5, -3.72), 0.0)
		k.box(Vector3(hw * 1.90, y_eave - y_skirt - 0.16, 1.05), Vector3(0, (y_eave + y_skirt) * 0.5, 3.72), 0.0)
		k.glow(Color("#fff4d6"), 0.85, true)
		k.box(Vector3(1.80, 0.14, 0.04), Vector3(0, 0.72, -10.92), 0.0)
		k.glow(Color("#e81818"), 0.48, false)
		k.box(Vector3(1.80, 0.14, 0.04), Vector3(0, 0.72, 10.92), 0.0)
		return k

	# 2개 관절 벨로우즈
	RoadModels.bellows_joint(k, hw * 1.92, y_skirt + 0.16, y_eave - 0.02, -4.26, -3.19, 6)
	RoadModels.bellows_joint(k, hw * 1.92, y_skirt + 0.16, y_eave - 0.02, 3.19, 4.26, 6)

	var c_steps: int = 4 if lod == 0 else 2
	var y_floor: float = 0.38

	for m: Array in mods:
		var z0: float = m[0]
		var z1: float = m[1]
		var kind: int = m[2]  # -1 앞, 0 중, +1 뒤
		var zm: float = (z0 + z1) * 0.5
		var ml: float = z1 - z0
		var rf_m: float = 0.44 if kind == -1 else 0.14
		var rr_m: float = 0.44 if kind == 1 else 0.14

		# 하부 속빈 차체 + 매끈한 대차 커버 스커트
		var pts_m: Array = RoadModels.rounded_rect_xz(hw, z0, z1, rf_m, rr_m, c_steps)
		k.livery(1, 0.26, 0.10, 0.18)
		RoadModels.sweep_wall(k, pts_m, [
			Vector2(-0.04, y_skirt),
			Vector2(0.0, y_skirt + 0.08),
			Vector2(0.0, y_belt),
			Vector2(-0.07, y_belt),
			Vector2(-0.07, y_skirt),
		], true, 0.5)
		# 회사 보조색(실버/크림) 현대식 띠
		k.livery(2, 0.26, 0.12, 0.14)
		RoadModels.sweep_wall(k, pts_m, [Vector2(0.012, 0.80), Vector2(0.012, 0.94), Vector2(-0.004, 0.94), Vector2(-0.004, 0.80)], true, 0.4)

		# 상단 헤더 + 지붕 + 지붕 장비 페어링
		var z0_h: float = z0 + (0.32 if kind == -1 else 0.0)
		var z1_h: float = z1 - (0.32 if kind == 1 else 0.0)
		var hdr_m: Array = RoadModels.rounded_rect_xz(hw - 0.045, z0_h, z1_h, maxf(0.11, rf_m * 0.78), maxf(0.11, rr_m * 0.78), c_steps)
		k.livery(1, 0.26, 0.10, 0.18)
		RoadModels.sweep_wall(k, hdr_m, [Vector2(0.0, y_header), Vector2(0.0, y_eave), Vector2(-0.07, y_eave), Vector2(-0.07, y_header)], true, 0.5)
		k.livery(2, 0.28, 0.08, 0.14)
		RoadModels.dome_roof(k, hw - 0.04, z0_h, z1_h, maxf(0.11, rf_m * 0.78), maxf(0.11, rr_m * 0.78), y_eave - 0.01, y_roof - y_eave, 2, c_steps)

		# 지붕 좌우 일체형 페어링 스커트 + 냉방기/전장 모듈
		var fz0: float = z0_h + 0.35
		var fz1: float = z1_h - 0.35
		k.livery(2, 0.28, 0.10, 0.14)
		for s: float in [-1.0, 1.0]:
			k.box(Vector3(0.07, 0.32, fz1 - fz0), Vector3(s * (hw - 0.10), y_eave + 0.16, (fz0 + fz1) * 0.5), 0.02)
		k.paint(Color("#cfd5dc"), 0.38, 0.20, 0.20)
		if kind == 0:
			# 중앙칸: 팬터그래프 받침 좌우로 고전압 모듈
			k.box(Vector3(1.94, 0.24, 1.75), Vector3(0, y_roof + 0.11, -1.95), 0.025)
			k.box(Vector3(1.94, 0.24, 1.75), Vector3(0, y_roof + 0.11, 1.95), 0.025)
			k.box(Vector3(1.88, 0.14, 1.85), Vector3(0, y_roof + 0.08, 0.0), 0.015)
		else:
			k.box(Vector3(1.96, 0.28, (fz1 - fz0) - 0.35), Vector3(0, y_roof + 0.13, (fz0 + fz1) * 0.5), 0.03)

		# 실내(바닥 + 천장 LED + 파란 현대 좌석 + 노란 기둥)
		var c0: float = z0 + (0.95 if kind == -1 else 0.12)
		var c1: float = z1 - (0.95 if kind == 1 else 0.12)
		var cl: float = c1 - c0
		var cm: float = (c0 + c1) * 0.5
		k.paint(Color("#2a2f36"), 0.88, 0.0, 0.3)
		k.box(Vector3(2.14, 0.05, cl), Vector3(0, y_floor, cm), 0.0)
		RoadModels.interior_paint(k, Color("#565e68"), 0.09)
		k.box(Vector3(1.80, 0.02, cl - 0.1), Vector3(0, y_floor + 0.03, cm), 0.0)
		RoadModels.interior_paint(k, Color("#e8edf2"), 0.24)
		k.box(Vector3(2.10, 0.04, cl), Vector3(0, y_header + 0.05, cm), 0.0)
		k.glow(Color("#f4f8ff"), 0.82, true)
		k.box(Vector3(0.44, 0.03, cl - 0.4), Vector3(0, y_header + 0.01, cm), 0.0)
		if lod == 0:
			var n_rows: int = 4
			for ri: int in range(n_rows):
				var sz: float = lerpf(c0 + 0.65, c1 - 0.65, float(ri) / float(n_rows - 1))
				RoadModels.passenger_seat(k, Vector3(-0.74, y_floor + 0.04, sz), -1.0, 0.64, Color("#24588a"), false)
				RoadModels.passenger_seat(k, Vector3(0.74, y_floor + 0.04, sz), -1.0, 0.64, Color("#24588a"), false)
			RoadModels.interior_paint(k, Color("#ecc024"), 0.16)
			for px: float in [-0.36, 0.36]:
				k.tube([Vector3(px, y_header - 0.14, c0 + 0.3), Vector3(px, y_header - 0.14, c1 - 0.3)], 0.018, 6)
				for pz: float in [cm - 1.4, cm + 1.4]:
					k.tube([Vector3(px, y_floor + 0.04, pz), Vector3(px, y_header - 0.04, pz)], 0.019, 6)
		else:
			RoadModels.interior_paint(k, Color("#24588a"), 0.14)
			k.box(Vector3(0.62, 0.72, cl * 0.72), Vector3(-0.72, y_floor + 0.42, cm), 0.0)
			k.box(Vector3(0.62, 0.72, cl * 0.72), Vector3(0.72, y_floor + 0.42, cm), 0.0)

		# 검은 접합 파노라마 창 기둥 + 슬라이딩 도어
		k.paint(Color("#15181e"), 0.25, 0.12, 0.10)
		var x_sill: float = hw - 0.03
		var x_top: float = hw - 0.055
		for bi: int in range(5):
			var zp: float = lerpf(z0_h + 0.28, z1_h - 0.28, float(bi) / 4.0)
			for s: float in [-1.0, 1.0]:
				RoadModels.strut(k, Vector3(s * x_sill, y_belt, zp), Vector3(s * x_top, y_header + 0.02, zp), 0.055, 0.095, 0.008)
		if lod == 1:
			k.lit_glass()
			k.box(Vector3(hw * 1.98, y_header - y_belt - 0.10, ml - 0.6), Vector3(0, (y_header + y_belt) * 0.5, zm), 0.0)

		# 앞/뒤 선두칸 유선형 운전실 전면(경사진 A필러·대형 LED 행선지·헤드램프/후미등·연결기 커버)
		if kind != 0:
			var dir: float = float(kind)
			var ze: float = z0 if kind == -1 else z1
			var ze_h: float = z0_h if kind == -1 else z1_h
			k.paint(Color("#15181e"), 0.25, 0.12, 0.10)
			for s: float in [-1.0, 1.0]:
				RoadModels.strut(k, Vector3(s * (hw - 0.28), y_belt, ze - dir * 0.12), Vector3(s * (x_top - 0.22), y_header + 0.04, ze_h - dir * 0.06), 0.11, 0.11, 0.015)
			# 앞/뒤 경사진 유선형 앞코 덮개(범퍼/커플러 커버)
			k.paint(Color("#1b1e24"), 0.35, 0.2, 0.15)
			k.box(Vector3(1.88, 0.44, 0.16), Vector3(0, 0.52, ze + dir * 0.02), 0.04)
			# LED 행선지 표시판
			k.paint(Color("#101216"), 0.25, 0.1, 0.08)
			k.box(Vector3(1.66, 0.26, 0.08), Vector3(0, y_header - 0.08, ze_h - dir * 0.02), 0.012)
			k.glow(Color("#ffaa18"), 0.72, true)
			k.box(Vector3(1.48, 0.14, 0.02), Vector3(0, y_header - 0.08, ze_h + dir * 0.025), 0.0)
			# 앞칸은 전조등, 뒤칸은 빨강 후미등
			for s: float in [-1.0, 1.0]:
				if kind == -1:
					RoadModels.headlight_rect(k, Vector3(s * 0.76, 0.74, ze - 0.02), 0.30, 0.11)
				else:
					RoadModels.taillight(k, Vector3(s * 0.76, 0.74, ze + 0.02), 0.30, 0.11, false)
			if kind == -1:
				RoadModels.wipers(k, ze - dir * 0.14, y_belt + 0.04, [-0.15], 0.68)
			if lod == 1:
				k.lit_glass()
				k.box(Vector3(1.96, 1.32, 0.04), Vector3(0, 1.74, (ze + ze_h) * 0.5), 0.0)
	return k
