class_name IndustryModels2
extends RefCounted

# 산업 시설 묶음 2: 철광산, 목재 단지, 소비재 공장, 원유 기지, 정유소, 컨테이너 허브, 실리콘 정제소 (7종)
# 공용 건축 도우미는 IndustryModels(M)를 사용한다.

const M = preload("res://scripts/models/industry_models.gd")


static func build(id: String, lod: int) -> MeshKit:
	match id:
		"ind_iron_mine": return ind_iron_mine(lod)
		"ind_forest_camp": return ind_forest_camp(lod)
		"ind_goods_factory": return ind_goods_factory(lod)
		"ind_oil_rig": return ind_oil_rig(lod)
		"ind_refinery": return ind_refinery(lod)
		"ind_container_hub": return ind_container_hub(lod)
		"ind_silicon_quarry": return ind_silicon_quarry(lod)
	return MeshKit.new(lod)


# ==============================================================================
# 철광산 (ind_iron_mine) — 48m x 48m
# ==============================================================================
static func ind_iron_mine(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	M.base_pad(k, 48.0, 48.0, Color("#6b4a3a"), Color("#4f382d"))

	if lod == 2:
		k.paint(Color("#8c442c"), 0.9, 0.0, 0.3)
		k.box(Vector3(20.0, 3.2, 22.0), Vector3(-13.0, 1.7, 9.0), 0.0)
		k.box(Vector3(14.0, 6.4, 16.0), Vector3(-16.0, 3.3, 12.0), 0.0)
		M.gabled_hall(k, Vector3(11.0, 0.14, 4.0), 12.0, 8.2, 2.8, 18.0, M.C_RUST, M.C_STEEL_DARK, false, 0.0, false)
		M.silo(k, Vector3(7.5, 0.14, -14.5), 3.0, 14.0, M.C_CONCRETE, false)
		M.silo(k, Vector3(14.5, 0.14, -14.5), 3.0, 14.0, M.C_CONCRETE, false)
		M.chimney(k, Vector3(17.5, 0.14, 14.0), 1.3, 0.65, 19.0, false, true)
		return k

	M.ground_patch(k, Vector3(10.0, 0.0, -15.0), Vector2(26.0, 14.0), M.C_GRAVEL, 0.94)
	M.rail_spur(k, Vector3(-22.5, 0.14, -19.5), Vector3(22.5, 0.14, -19.5))

	# 1. 노천 계단식 적철광 채굴 절개지(3단 테라스 벤치)
	var tiers: Array = [
		[Vector3(-12.5, 1.5, 9.0), Vector3(21.0, 2.8, 24.0), Color("#7a3c28")],
		[Vector3(-15.5, 4.1, 12.0), Vector3(15.0, 2.8, 18.0), Color("#8f4730")],
		[Vector3(-18.2, 6.7, 15.0), Vector3(9.5, 2.8, 12.0), Color("#633324")],
	]
	for tr: Array in tiers:
		k.paint(tr[2], 0.92, 0.05, 0.35)
		k.box(tr[1], tr[0], 0.08)
	# 진입 램프 + 채굴 파워 쇼벨
	k.paint(Color("#5d4436"), 0.94, 0.0, 0.4)
	k.at(Vector3(-1.8, 1.5, 2.0), Vector3(0.0, 0.0, 0.34))
	k.box(Vector3(8.5, 0.45, 5.2), Vector3.ZERO, 0.02)
	k.home()
	var sh := Vector3(-10.5, 2.9, 2.2)
	k.paint(M.C_STEEL_DARK, 0.7, 0.4, 0.5)
	k.box(Vector3(3.6, 0.9, 4.4), sh + Vector3(0.0, 0.45, 0.0), 0.02)
	k.paint(M.C_SAFETY_Y, 0.45, 0.2, 0.35)
	k.box(Vector3(3.2, 2.2, 3.8), sh + Vector3(0.0, 1.9, 0.2), 0.04)
	k.lit_glass()
	k.box(Vector3(1.1, 1.1, 1.4), sh + Vector3(1.1, 2.2, -1.2), 0.0)
	k.paint(M.C_SAFETY_Y, 0.45, 0.3, 0.35)
	k.tube([sh + Vector3(0.0, 2.6, -1.2), sh + Vector3(0.0, 7.6, -5.8)], 0.24, 6)
	k.iron()
	k.tube([sh + Vector3(0.0, 7.6, -5.8), sh + Vector3(0.0, 4.2, -7.2)], 0.14, 5)
	k.box(Vector3(1.8, 1.4, 1.6), sh + Vector3(0.0, 3.6, -7.5), 0.02)

	# 2. 1차 파쇄기 타워
	var cr := Vector3(-11.5, 0.14, -10.0)
	k.paint(M.C_CONCRETE, 0.85, 0.0, 0.48)
	k.box(Vector3(7.4, 6.2, 7.4), cr + Vector3(0.0, 3.1, 0.0), 0.04)
	k.paint(M.C_STEEL_DARK, 0.58, 0.55, 0.45)
	k.box(Vector3(6.4, 4.2, 6.4), cr + Vector3(0.0, 8.2, 0.0), 0.04)
	k.paint(M.C_RUST, 0.62, 0.4, 0.5)
	k.lathe([[10.2, 1.5], [12.4, 3.4]], cr, "y", 10)
	M.window_recess_z(k, -1.0, cr.x, cr.y + 8.4, cr.z - 3.2, 3.4, 1.4, true)

	# 3. 선광·선별동
	M.gabled_hall(k, Vector3(11.0, 0.14, 4.0), 12.2, 8.4, 3.0, 18.0, Color("#734232"), Color("#42474d"), true, 0.0, true)
	k.livery(1, 0.38, 0.15, 0.28)
	k.box(Vector3(12.4, 0.8, 18.2), Vector3(11.0, 7.5, 4.0), 0.01)
	M.industrial_door_z(k, Vector3(11.0, 0.14, -5.0), -1.0, 4.4, 4.4)
	M.conveyor(k, cr + Vector3(3.2, 5.2, 1.2), Vector3(6.0, 10.6, 2.5), 1.9, true, 2)

	# 4. 사일로 2기 + 철도 적하 포털 + 적철광 더미 + 굴뚝
	M.silo(k, Vector3(7.5, 0.14, -14.2), 3.1, 13.8, M.C_CONCRETE, false)
	M.silo(k, Vector3(14.6, 0.14, -14.2), 3.1, 13.8, M.C_CONCRETE, false)
	k.iron()
	k.box(Vector3(10.5, 0.3, 2.2), Vector3(11.0, 15.2, -14.2), 0.02)
	M.conveyor(k, Vector3(11.0, 9.6, -4.6), Vector3(11.0, 15.4, -14.0), 1.6, true, 1)
	M.conveyor(k, Vector3(11.0, 6.2, -14.2), Vector3(11.0, 7.2, -19.5), 1.5, true, 0)
	k.paint(M.C_STEEL_DARK, 0.55, 0.6, 0.45)
	for sx: float in [8.4, 13.6]:
		for sz: float in [-21.4, -17.6]:
			k.box(Vector3(0.45, 6.6, 0.45), Vector3(sx, 3.44, sz), 0.02)
	k.box(Vector3(5.8, 1.2, 4.4), Vector3(11.0, 7.1, -19.5), 0.03)
	k.paint(M.C_RUST, 0.62, 0.45, 0.5)
	k.lathe([[5.2, 0.85], [6.6, 1.95]], Vector3(11.0, 0.0, -19.5), "y", 10)
	M.cargo_pile(k, Vector3(-2.5, 0.14, -11.0), Vector2(9.0, 8.2), 4.4, M.C_IRON_ORE, 31, true)
	M.cargo_pile(k, Vector3(19.5, 0.14, -11.5), Vector2(6.5, 7.5), 3.5, Color("#6b3120"), 37, false)
	M.chimney(k, Vector3(17.5, 0.14, 14.0), 1.35, 0.68, 19.0, false, true)

	M.fence_perimeter(k, 24.0, 24.0, 6.5, 2.0)
	M.lamp_post(k, Vector3(-21.0, 0.14, -21.0), 10.0, PI * 0.25)
	M.lamp_post(k, Vector3(21.0, 0.14, -21.0), 10.0, -PI * 0.25)
	M.lamp_post(k, Vector3(21.0, 0.14, 21.0), 10.0, -PI * 0.75)
	M.lamp_post(k, Vector3(-3.0, 0.14, 21.0), 10.0, PI * 0.85)
	return k


# ==============================================================================
# 목재 단지 (ind_forest_camp) — 48m x 48m
# ==============================================================================
static func ind_forest_camp(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	M.base_pad(k, 48.0, 48.0, Color("#6b5a45"), Color("#4d3f2e"))

	if lod == 2:
		M.gabled_hall(k, Vector3(-7.0, 0.14, 8.5), 13.0, 5.8, 3.6, 22.0, Color("#7d5634"), Color("#444a42"), false, PI * 0.5, false)
		M.silo(k, Vector3(-16.0, 0.14, -4.5), 2.4, 11.5, M.C_GALV, false)
		M.chimney(k, Vector3(-15.5, 0.14, 14.5), 1.1, 0.58, 18.0, true, false)
		M.gantry_crane(k, Vector3(11.0, 0.14, -9.0), 14.0, 9.5, 0.0, M.C_SAFETY_Y, 0.0, 0.0)
		for p: Vector3 in [Vector3(-19.0, 0.14, -18.0), Vector3(19.0, 0.14, 18.0), Vector3(20.0, 0.14, 8.0)]:
			M.tree_pine(k, p, 9.5)
		return k

	M.ground_patch(k, Vector3(0.0, 0.0, -9.5), Vector2(42.0, 18.0), M.C_GRAVEL, 0.94)
	M.ground_patch(k, Vector3(14.0, 0.0, 12.0), Vector2(16.0, 18.0), M.C_CONCRETE, 0.88)
	M.gabled_hall(k, Vector3(-7.0, 0.14, 8.5), 13.0, 5.8, 3.6, 22.0, Color("#7c5533"), Color("#3e483c"), true, PI * 0.5, true)
	k.livery(1, 0.45, 0.05, 0.3)
	k.box(Vector3(22.2, 0.65, 0.14), Vector3(-7.0, 5.2, 1.92), 0.01)
	M.industrial_door_z(k, Vector3(-11.0, 0.14, 2.0), -1.0, 4.4, 4.2, Color("#ffba5c"))
	M.industrial_door_z(k, Vector3(-2.0, 0.14, 2.0), -1.0, 4.4, 4.2)

	var sil := Vector3(-16.0, 0.14, -4.5)
	M.silo(k, sil, 2.5, 11.2, M.C_GALV, false)
	k.paint(M.C_GALV, 0.42, 0.72, 0.25)
	k.lathe([[6.5, 0.35], [8.5, 1.35], [11.0, 1.35], [11.6, 0.55]], sil + Vector3(3.4, 0.0, 0.0), "y", 16)
	M.smooth_pipe(k, [Vector3(-12.5, 5.5, 2.0), Vector3(-12.6, 10.5, -1.5), sil + Vector3(3.4, 10.6, 0.0)], 0.38, 0.8, 10)
	M.smooth_pipe(k, [sil + Vector3(3.4, 11.4, 0.0), sil + Vector3(1.8, 12.6, 0.0), sil + Vector3(0.0, 12.2, 0.0)], 0.32, 0.6, 10)
	M.chimney(k, Vector3(-15.5, 0.14, 14.5), 1.15, 0.58, 18.0, true, false)

	var log_stacks: Array = [
		[Vector3(6.5, 0.14, -12.5), 9.5, 4],
		[Vector3(14.5, 0.14, -12.5), 9.5, 4],
		[Vector3(-3.5, 0.14, -13.5), 8.5, 3],
	]
	for st: Array in log_stacks:
		var base_p: Vector3 = st[0]
		var log_len: float = st[1]
		var rows_h: int = st[2]
		k.wood(M.C_WOOD_DARK)
		for sz: float in [-log_len * 0.36, log_len * 0.36]:
			k.box(Vector3(5.6, 0.28, 0.28), base_p + Vector3(0.0, 0.14, sz), 0.0)
			for sx: float in [-2.85, 2.85]:
				k.cyl(0.12, 3.0, base_p + Vector3(sx, 1.5, sz), "y", 6)
		var r_log: float = 0.42
		var use_rows: int = rows_h if lod == 0 else 2
		for r: int in range(use_rows):
			var cnt: int = (5 - r) if lod == 0 else (3 - r)
			for c: int in range(cnt):
				var lx: float = (float(c) - float(cnt - 1) * 0.5) * (r_log * (2.08 if lod == 0 else 3.2))
				var ly: float = 0.28 + r_log + float(r) * (r_log * 1.75)
				k.wood(Color("#5b3d24") if (c + r) % 2 == 0 else Color("#6e4c2e"))
				k.cyl(r_log, log_len, base_p + Vector3(lx, ly, 0.0), "z", 10 if lod == 0 else 5)
				if lod == 0:
					k.paint(M.C_WOOD_LIGHT, 0.72, 0.0, 0.15)
					for dz: float in [-log_len * 0.502, log_len * 0.502]:
						k.cyl(r_log * 0.86, 0.03, base_p + Vector3(lx, ly, dz), "z", 8)
	k.steel()
	for sx: float in [3.5, 17.5]:
		k.box(Vector3(0.18, 0.14, 20.0), Vector3(sx, 0.21, -11.0), 0.0)
	M.gantry_crane(k, Vector3(10.5, 0.14, -10.5), 14.0, 9.6, 0.0, Color("#d48a1e"), 0.0, -2.5)
	M.conveyor(k, Vector3(-3.5, 0.8, -8.5), Vector3(-6.0, 2.2, 1.8), 1.6, false, 0)

	var sh_p := Vector3(13.5, 0.14, 11.5)
	k.wood(M.C_WOOD_DARK)
	for sx: float in [-5.5, 0.0, 5.5]:
		for sz: float in [-7.0, 0.0, 7.0]:
			k.box(Vector3(0.26, 4.8, 0.26), sh_p + Vector3(sx, 2.4, sz), 0.0)
	k.paint(Color("#444d43"), 0.65, 0.2, 0.35)
	k.at(sh_p + Vector3(0.0, 5.1, 0.0), Vector3(0.0, 0.0, 0.12))
	k.box(Vector3(12.6, 0.24, 15.6), Vector3.ZERO, 0.02)
	k.home()
	for gx: float in [-2.8, 2.8]:
		for gz: float in [-4.0, 0.0, 4.0]:
			k.paint(M.C_WOOD_LIGHT, 0.72, 0.0, 0.18)
			k.box(Vector3(4.2, 1.5, 2.8), sh_p + Vector3(gx, 0.85, gz), 0.02)
			if lod == 0:
				k.paint(M.C_WOOD_LIGHT.lightened(0.08), 0.72, 0.0, 0.15)
				k.box(Vector3(3.8, 1.2, 2.5), sh_p + Vector3(gx, 2.35, gz), 0.02)

	for t: Array in [
		[Vector3(-20.5, 0.14, -19.5), 10.5], [Vector3(-16.2, 0.14, -20.8), 8.2],
		[Vector3(20.5, 0.14, -19.0), 9.4], [Vector3(21.2, 0.14, 19.5), 11.0],
		[Vector3(17.5, 0.14, 21.0), 8.4], [Vector3(-21.0, 0.14, 20.5), 9.8],
	]:
		M.tree_pine(k, t[0], t[1])
	M.fence_perimeter(k, 24.0, 24.0, 6.0, 1.7, M.C_WOOD_DARK, true)
	M.lamp_post(k, Vector3(-11.0, 0.14, -21.0), 9.0, 0.0)
	M.lamp_post(k, Vector3(11.0, 0.14, -21.0), 9.0, 0.0)
	M.lamp_post(k, Vector3(5.0, 0.14, 21.0), 9.0, PI)
	M.lamp_post(k, Vector3(-16.0, 0.14, 21.0), 9.0, PI)
	return k


# ==============================================================================
# 소비재 공장 (ind_goods_factory) — 48m x 48m
# 4연동 톱날 지붕 벽돌 공장동, 급수탑, 보일러실+벽돌 굴뚝, 3베이 하역 도크, 팔레트 야적장.
# ==============================================================================
static func ind_goods_factory(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	M.base_pad(k, 48.0, 48.0, M.C_CONCRETE, M.C_CONCRETE_DARK)

	if lod == 2:
		M.sawtooth_hall(k, Vector3(-4.5, 0.14, 6.0), 27.0, 6.8, 3.0, 21.0, 4, M.C_BRICK, M.C_STEEL_DARK)
		M.chimney(k, Vector3(16.5, 0.14, 12.5), 1.4, 0.72, 23.0, true, false)
		k.paint(M.C_STEEL_WALL, 0.5, 0.4, 0.3)
		k.cyl(2.6, 4.2, Vector3(16.0, 14.0, -9.0), "y", 18)
		k.box(Vector3(3.0, 12.0, 3.0), Vector3(16.0, 6.0, -9.0), 0.0)
		return k

	M.ground_patch(k, Vector3(-4.0, 0.0, -14.0), Vector2(36.0, 14.0), M.C_ASPHALT, 0.9)
	# 1. 4연동 톱날 지붕 적벽돌 공장동 (X=-4.5, Z=+6.0, 폭 27m x 깊이 21m)
	M.sawtooth_hall(k, Vector3(-4.5, 0.14, 6.0), 27.0, 6.8, 3.1, 21.0, 4, M.C_BRICK, Color("#40464d"))
	# 회사 색 파사드 띠
	k.livery(1, 0.38, 0.1, 0.25)
	k.box(Vector3(27.2, 0.75, 0.14), Vector3(-4.5, 6.2, -4.58), 0.01)
	k.box(Vector3(27.2, 0.75, 0.14), Vector3(-4.5, 6.2, 16.58), 0.01)
	# 전면 콘크리트 하역 도크 플랫폼 + 3개 롤업 도크 베이
	k.paint(M.C_CONCRETE, 0.86, 0.0, 0.45)
	k.box(Vector3(24.0, 1.15, 3.6), Vector3(-4.5, 0.72, -6.3), 0.03)
	for dx: float in [-12.0, -4.5, 3.0]:
		M.industrial_door_z(k, Vector3(dx, 1.25, -4.5), -1.0, 3.8, 3.8)
	# 하역 도크 지붕 캐노피
	k.paint(M.C_STEEL_DARK, 0.55, 0.45, 0.35)
	k.box(Vector3(25.2, 0.26, 4.4), Vector3(-4.5, 5.55, -6.7), 0.02)
	for sx: float in [-16.0, -8.5, -0.5, 7.0]:
		k.tube([Vector3(sx, 1.25, -7.8), Vector3(sx, 5.45, -7.8)], 0.13, 6)

	# 2. 2층 전면 사무동(공장 우측 -Z 코너)
	k.paint(Color("#c6b9a5"), 0.78, 0.0, 0.3)
	k.box(Vector3(10.0, 6.6, 8.2), Vector3(14.5, 3.44, 1.5), 0.03)
	k.paint(M.C_CONCRETE_DARK, 0.8, 0.0, 0.35)
	k.box(Vector3(10.4, 0.4, 8.6), Vector3(14.5, 6.85, 1.5), 0.02)
	for wy: float in [2.3, 5.0]:
		for wx: float in [11.6, 14.5, 17.4]:
			M.window_recess_z(k, -1.0, wx, wy, -2.6, 1.9, 1.5, true)

	# 3. 보일러실 + 적벽돌 대형 굴뚝
	k.paint(M.C_BRICK_DARK, 0.85, 0.0, 0.48)
	k.box(Vector3(8.5, 5.2, 8.0), Vector3(14.5, 2.74, 12.0), 0.03)
	M.chimney(k, Vector3(16.5, 0.14, 16.5), 1.45, 0.72, 23.0, true, false)
	M.smooth_pipe(k, [Vector3(15.5, 4.4, 15.2), Vector3(16.5, 4.4, 16.5)], 0.55, 0.5, 10)

	# 4. 트러스 급수탑(Water Tower, 우측 앞 X=+16.5, Z=-10.5)
	var wt := Vector3(16.5, 0.14, -10.5)
	M.truss_tower(k, wt, 5.0, 3.6, 11.2, 4, M.C_STEEL_DARK)
	k.paint(M.C_GALV, 0.44, 0.6, 0.3)
	k.lathe([[11.0, 1.4], [11.6, 2.65], [15.4, 2.65], [16.9, 0.08]], wt, "y", 22, 0.5)
	k.livery(2, 0.38, 0.1, 0.2)
	k.cyl(2.70, 0.75, wt + Vector3(0.0, 13.5, 0.0), "y", 22)
	k.paint(M.C_STEEL_DARK, 0.55, 0.6, 0.4)
	k.cyl(0.42, 11.2, wt + Vector3(0.0, 5.6, 0.0), "y", 10)
	k.glow(Color("#ff2820"), 0.95, true)
	k.ball(0.18, wt + Vector3(0.0, 17.2, 0.0), 8)

	# 5. 팔레트 화물 상자 야적장(좌측 앞) + 트레일러 정차 구역
	var crate_cols: Array = [M.C_WOOD_LIGHT, Color("#b86b3a"), Color("#3e6485"), Color("#8d5b34")]
	for i: int in range(8 if lod == 0 else 4):
		var cx: float = -18.0 + float(i % 4) * 3.1
		var cz: float = -13.0 - float(i / 4) * 3.4
		k.wood(M.C_WOOD_DARK)
		k.box(Vector3(2.2, 0.22, 2.2), Vector3(cx, 0.25, cz), 0.0)
		k.paint(crate_cols[i % crate_cols.size()], 0.72, 0.05, 0.25)
		k.box(Vector3(1.9, 1.45, 1.9), Vector3(cx, 1.08, cz), 0.02)
		if lod == 0 and i % 2 == 0:
			k.paint(crate_cols[(i + 1) % crate_cols.size()], 0.72, 0.05, 0.25)
			k.box(Vector3(1.5, 1.15, 1.5), Vector3(cx, 2.38, cz), 0.02)

	M.fence_perimeter(k, 24.0, 24.0, 7.0, 2.0)
	M.lamp_post(k, Vector3(-21.0, 0.14, -21.0), 9.5, PI * 0.25)
	M.lamp_post(k, Vector3(21.0, 0.14, -21.0), 9.5, -PI * 0.25)
	M.lamp_post(k, Vector3(-21.0, 0.14, 21.0), 9.5, PI * 0.75)
	M.lamp_post(k, Vector3(21.0, 0.14, 21.0), 9.5, -PI * 0.75)
	return k


# ==============================================================================
# 원유 기지 (ind_oil_rig) — 48m x 48m
# 대형 시추 데릭 타워(26m), 펌프잭 2기(spin), 원유 저장 탱크 3기+방유제, 플레어 스택, 배관망.
# ==============================================================================
static func ind_oil_rig(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	M.base_pad(k, 48.0, 48.0, Color("#595650"), Color("#3e3c38"))

	if lod == 2:
		M.truss_tower(k, Vector3(-11.0, 0.14, -7.0), 7.4, 2.2, 26.0, 3, M.C_STEEL_DARK)
		for p: Vector3 in [Vector3(12.5, 0.14, 12.0), Vector3(12.5, 0.14, -1.5), Vector3(0.5, 0.14, 12.0)]:
			M.cyl_tank(k, p, 4.8, 7.2, M.C_WHITE_WALL, M.C_SAFETY_R)
		M.truss_tower(k, Vector3(17.5, 0.14, -15.5), 2.2, 0.8, 22.0, 2, M.C_STEEL_DARK)
		return k

	M.ground_patch(k, Vector3(-11.0, 0.0, -7.0), Vector2(18.0, 18.0), M.C_CONCRETE, 0.88)
	M.ground_patch(k, Vector3(7.0, 0.0, 5.5), Vector2(26.0, 26.0), M.C_GRAVEL, 0.94)

	# 1. 대형 시추 데릭(Drilling Derrick, 높이 26m) — X=-11, Z=-7
	var dr := Vector3(-11.0, 0.14, -7.0)
	k.paint(M.C_CONCRETE_DARK, 0.86, 0.0, 0.45)
	k.box(Vector3(9.4, 2.2, 9.4), dr + Vector3(0.0, 1.1, 0.0), 0.04)
	M.truss_tower(k, dr + Vector3(0.0, 2.2, 0.0), 7.2, 2.2, 23.6, 6, Color("#3a424a"))
	# 상단 크라운 블록 + 중앙 시추 드릴 스트링 파이프 + 도르래
	k.livery(1, 0.38, 0.25, 0.25)
	k.box(Vector3(3.0, 1.4, 3.0), dr + Vector3(0.0, 26.2, 0.0), 0.03)
	k.steel()
	k.cyl(0.28, 24.0, dr + Vector3(0.0, 14.0, 0.0), "y", 10)
	k.glow(Color("#ff2820"), 0.95, true)
	k.ball(0.20, dr + Vector3(0.0, 27.3, 0.0), 8)
	# 데릭 옆 머드 펌프/엔진 하우스
	M.gabled_hall(k, Vector3(-11.5, 0.14, 7.5), 8.2, 4.4, 1.8, 10.5, M.C_STEEL_WALL, M.C_STEEL_DARK, false, 0.0, true)

	# 2. 유전 펌프잭(Pumpjack / Nodding Donkey) 2기
	for pj: Vector3 in [Vector3(-14.5, 0.14, 16.5), Vector3(3.0, 0.14, -14.0)]:
		_pumpjack(k, pj)

	# 3. 원유 저장 원통 탱크 3기 + 콘크리트 방유제 둑
	for tp: Vector3 in [Vector3(12.5, 0.14, 12.0), Vector3(12.5, 0.14, -1.5), Vector3(0.0, 0.14, 12.0)]:
		M.cyl_tank(k, tp, 4.9, 7.4, M.C_WHITE_WALL, Color("#1f5a8c"))
	# 방유제(Bund Wall)
	k.paint(M.C_CONCRETE, 0.88, 0.0, 0.45)
	k.box(Vector3(24.5, 1.4, 0.45), Vector3(7.0, 0.84, 19.2), 0.02)
	k.box(Vector3(0.45, 1.4, 27.5), Vector3(19.2, 0.84, 5.5), 0.02)
	k.box(Vector3(12.5, 1.4, 0.45), Vector3(13.0, 0.84, -8.2), 0.02)

	# 4. 매니폴드 배관망 + 고압 펌프/계량동 + 플레어 스택
	M.pipe_rack(k, Vector3(-7.0, 0.14, -2.5), Vector3(7.0, 0.14, -2.5), 3.6, 3, [M.C_GALV, M.C_SAFETY_Y, M.C_RUST])
	M.pipe_rack(k, Vector3(6.2, 0.14, -2.5), Vector3(6.2, 0.14, 12.0), 3.6, 3, [M.C_GALV, M.C_SAFETY_Y, M.C_RUST])
	# 플레어 스택(X=+17.5, Z=-15.5)
	var fl := Vector3(17.5, 0.14, -15.5)
	M.truss_tower(k, fl, 2.4, 0.9, 21.5, 5, M.C_STEEL_DARK)
	k.steel()
	k.cyl(0.24, 23.0, fl + Vector3(0.0, 11.5, 0.0), "y", 10)
	k.glow(Color("#ff7b1c"), 1.0, false)
	k.cone(0.55, 0.08, 1.9, fl + Vector3(0.0, 23.8, 0.0), "y", 10)
	k.steel()
	M.smooth_pipe(k, [Vector3(12.5, 1.8, -6.5), Vector3(17.5, 1.8, -15.5)], 0.28, 0.7, 8)

	M.fence_perimeter(k, 24.0, 24.0, 6.0, 2.2)
	M.lamp_post(k, Vector3(-21.0, 0.14, -21.0), 10.5, PI * 0.25)
	M.lamp_post(k, Vector3(21.0, 0.14, -21.0), 10.5, -PI * 0.25)
	M.lamp_post(k, Vector3(-21.0, 0.14, 21.0), 10.5, PI * 0.75)
	M.lamp_post(k, Vector3(21.0, 0.14, 21.0), 10.5, -PI * 0.75)
	return k


static func _pumpjack(k: MeshKit, p: Vector3) -> void:
	# 콘크리트 기초 패드
	k.paint(M.C_CONCRETE_DARK, 0.85, 0.0, 0.45)
	k.box(Vector3(2.8, 0.45, 7.6), p + Vector3(0.0, 0.22, 0.0), 0.02)
	# A-프레임 삼슨 포스트
	k.paint(M.C_SAFETY_Y, 0.45, 0.35, 0.35)
	for sx: float in [-0.75, 0.75]:
		k.tube([p + Vector3(sx, 0.45, -1.2), p + Vector3(sx * 0.45, 4.4, 0.0)], 0.13, 6)
		k.tube([p + Vector3(sx, 0.45, 1.2), p + Vector3(sx * 0.45, 4.4, 0.0)], 0.13, 6)
	# 워킹 빔(경사 시소 팔) + 말머리 호스헤드(-Z)
	var keep: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.RIGHT, 0.18), p + Vector3(0.0, 4.55, 0.0))
	k.paint(Color("#c4421d"), 0.45, 0.3, 0.3)
	k.box(Vector3(0.55, 0.55, 6.4), Vector3.ZERO, 0.02)
	k.paint(M.C_STEEL_DARK, 0.5, 0.6, 0.4)
	k.extrude([Vector2(-0.35, -1.1), Vector2(0.35, -1.1), Vector2(0.35, 0.9), Vector2(-0.35, 0.9)], -3.45, -2.85, 0.4)
	k.xf = keep
	# 유정 파이프(-Z) 및 크랭크 카운터웨이트(+Z)
	k.iron()
	k.cyl(0.14, 4.2, p + Vector3(0.0, 2.1, -3.15), "y", 8)
	k.box(Vector3(1.6, 1.4, 1.8), p + Vector3(0.0, 1.15, 2.4), 0.03)
	k.paint(M.C_SAFETY_Y, 0.45, 0.35, 0.3)
	for sx: float in [-0.95, 0.95]:
		k.box(Vector3(0.28, 1.6, 0.75), p + Vector3(sx, 1.65, 2.4), 0.02)
		k.tube([p + Vector3(sx, 1.9, 2.4), p + Vector3(sx * 0.4, 5.0, 2.7)], 0.09, 5)


# ==============================================================================
# 정유소 (ind_refinery) — 48m x 48m
# 분별 증류탑 3기(다단 플랫폼·배관·야간등), 구형 LPG 탱크 3기, 원통 탱크 2기,
# 가열로+대형 굴뚝, 플레어 스택, 십자 파이프랙, 제어실.
# ==============================================================================
static func ind_refinery(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	M.base_pad(k, 48.0, 48.0, M.C_CONCRETE_DARK, Color("#3e4145"))

	if lod == 2:
		M.silo(k, Vector3(-11.0, 0.14, -4.0), 2.1, 25.0, M.C_GALV, true)
		M.silo(k, Vector3(-5.0, 0.14, -7.5), 1.6, 20.0, M.C_STEEL_WALL, true)
		M.silo(k, Vector3(-15.5, 0.14, -9.5), 1.4, 16.5, M.C_GALV, true)
		for sx: float in [6.5, 13.5, 19.0]:
			M.sphere_tank(k, Vector3(sx, 0.14, -12.0), 2.9, M.C_WHITE_WALL)
		M.cyl_tank(k, Vector3(13.0, 0.14, 10.5), 5.6, 7.6, M.C_WHITE_WALL, M.C_SAFETY_R)
		M.chimney(k, Vector3(-16.0, 0.14, 14.0), 1.6, 0.8, 28.0, false, true)
		return k

	M.ground_patch(k, Vector3(-8.0, 0.0, -5.0), Vector2(22.0, 24.0), M.C_CONCRETE, 0.88)
	M.ground_patch(k, Vector3(12.0, 0.0, 10.5), Vector2(20.0, 20.0), M.C_GRAVEL, 0.94)

	# 1. 분별 증류탑(Fractionating Columns) 3기 + 다단 점검 플랫폼 + 탑 간 배관
	var towers: Array = [
		[Vector3(-11.0, 0.14, -4.0), 2.1, 25.0, M.C_GALV],
		[Vector3(-4.5, 0.14, -7.5), 1.65, 20.5, M.C_STEEL_WALL],
		[Vector3(-16.0, 0.14, -10.0), 1.45, 16.8, M.C_GALV],
	]
	for tw: Array in towers:
		var tp: Vector3 = tw[0]
		var tr: float = tw[1]
		var th: float = tw[2]
		k.paint(tw[3], 0.36, 0.72, 0.25)
		k.lathe([
			[0.0, tr * 1.15], [1.8, tr], [th * 0.45, tr],
			[th * 0.52, tr * 0.84], [th, tr * 0.84],
			[th + tr * 0.45, tr * 0.55], [th + tr * 0.75, 0.08],
		], tp, "y", 22 if lod == 0 else 12, 0.6)
		var n_pl: int = 3 if lod == 0 else 1
		for p_i: int in range(1, n_pl + 1):
			var py: float = th * (0.28 + 0.32 * float(p_i - 1))
			var pr: float = (tr if py < th * 0.48 else tr * 0.84) + 0.85
			k.iron()
			k.cyl(pr, 0.14, tp + Vector3(0.0, py, 0.0), "y", 16 if lod == 0 else 10)
			k.glow(Color("#ffdc88"), 0.85, true)
			k.ball(0.16, tp + Vector3(0.0, py + 0.95, -pr), 6)
			if lod == 0:
				k.paint(M.C_SAFETY_Y, 0.5, 0.2, 0.3)
				var pts: Array = []
				for j: int in range(13):
					var a: float = TAU * float(j) / 12.0
					pts.append(tp + Vector3(cos(a) * (pr - 0.05), py + 0.95, sin(a) * (pr - 0.05)))
				k.tube(pts, 0.032, 5)
		k.glow(Color("#ff2820"), 0.95, true)
		k.ball(0.18, tp + Vector3(0.0, th + tr * 0.85, 0.0), 8)

	# 증류탑 사이 연결 열교환기 & 오버헤드 배관
	k.paint(M.C_SAFETY_R, 0.42, 0.5, 0.28)
	M.smooth_pipe(k, [Vector3(-11.0, 24.5, -4.0), Vector3(-11.0, 26.2, -4.0), Vector3(-4.5, 26.2, -7.5), Vector3(-4.5, 20.5, -7.5)], 0.34, 0.9, 10)
	k.paint(M.C_GALV, 0.36, 0.78, 0.22)
	M.smooth_pipe(k, [Vector3(-11.0, 14.0, -4.0), Vector3(-16.0, 14.0, -10.0)], 0.28, 0.7, 8)
	# 수평 열교환기 드럼 3기
	for ex_z: float in [-1.5, 1.5, 4.5]:
		k.paint(M.C_STEEL_WALL, 0.42, 0.7, 0.3)
		k.cyl(0.85, 6.2, Vector3(-11.5, 2.2, ex_z), "x", 14, 0.04)
		k.iron()
		for sx: float in [-13.6, -9.4]:
			k.box(Vector3(0.35, 1.6, 1.4), Vector3(sx, 0.9, ex_z), 0.0)

	# 2. 구형 LPG 압력 저장 탱크 3기(우측 상단 -Z) + 원통 저장 탱크 2기(우측 하단 +Z)
	for sx: float in [6.5, 13.0, 19.2]:
		M.sphere_tank(k, Vector3(sx, 0.14, -13.0), 2.85, M.C_WHITE_WALL, Color("#1f6eb5"))
	M.cyl_tank(k, Vector3(14.5, 0.14, 12.5), 5.6, 7.8, M.C_WHITE_WALL, M.C_SAFETY_R)
	M.cyl_tank(k, Vector3(3.0, 0.14, 14.5), 4.4, 7.2, M.C_WHITE_WALL, Color("#d48a1e"))

	# 3. 중앙 십자 파이프랙 배관망
	M.pipe_rack(k, Vector3(-16.0, 0.14, 2.0), Vector3(19.0, 0.14, 2.0), 4.8, 4, [M.C_GALV, M.C_SAFETY_R, M.C_SAFETY_Y, M.C_STEEL_WALL])
	M.pipe_rack(k, Vector3(2.5, 0.14, -13.0), Vector3(2.5, 0.14, 10.0), 4.8, 3, [M.C_GALV, M.C_SAFETY_Y, M.C_STEEL_WALL])

	# 4. 가열로(Fired Heater) + 대형 적백 굴뚝 + 플레어 스택 + 제어실
	k.paint(M.C_STEEL_DARK, 0.6, 0.45, 0.45)
	k.box(Vector3(7.6, 6.4, 6.4), Vector3(-12.5, 3.34, 12.5), 0.04)
	k.livery(1, 0.38, 0.15, 0.25)
	k.box(Vector3(7.8, 0.7, 6.6), Vector3(-12.5, 5.8, 12.5), 0.01)
	M.chimney(k, Vector3(-16.8, 0.14, 15.5), 1.65, 0.82, 28.0, false, true)
	M.smooth_pipe(k, [Vector3(-14.0, 6.5, 13.5), Vector3(-16.8, 6.5, 15.5)], 0.65, 0.7, 10)
	# 플레어 스택
	var fl := Vector3(-19.5, 0.14, -18.5)
	M.truss_tower(k, fl, 2.2, 0.85, 23.0, 5, M.C_STEEL_DARK)
	k.steel()
	k.cyl(0.22, 24.5, fl + Vector3(0.0, 12.2, 0.0), "y", 10)
	k.glow(Color("#ff8020"), 1.0, false)
	k.cone(0.55, 0.08, 2.0, fl + Vector3(0.0, 25.3, 0.0), "y", 10)
	# 제어동
	k.paint(M.C_WHITE_WALL, 0.65, 0.05, 0.22)
	k.box(Vector3(8.0, 4.4, 6.5), Vector3(-6.0, 2.34, -18.5), 0.03)
	M.window_recess_z(k, -1.0, -6.0, 2.8, -21.75, 5.6, 1.5, true)

	M.fence_perimeter(k, 24.0, 24.0, 6.5, 2.2)
	M.lamp_post(k, Vector3(-21.5, 0.14, -21.5), 11.0, PI * 0.25)
	M.lamp_post(k, Vector3(21.5, 0.14, -21.5), 11.0, -PI * 0.25)
	M.lamp_post(k, Vector3(-21.5, 0.14, 21.5), 11.0, PI * 0.75)
	M.lamp_post(k, Vector3(21.5, 0.14, 21.5), 11.0, -PI * 0.75)
	return k


# ==============================================================================
# 컨테이너 허브 (ind_container_hub) — 48m x 48m
# 대형 야드 갠트리 크레인(RMG) 2기, 컬러 컨테이너 다단 적치 블록, 철도 선로, 게이트, 관제 오피스.
# ==============================================================================
static func ind_container_hub(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	M.base_pad(k, 48.0, 48.0, Color("#76797d"), Color("#4d5054"))

	if lod == 2:
		M.gantry_crane(k, Vector3(-4.0, 0.14, -7.0), 20.0, 14.5, 0.0, Color("#0c6aa8"), 0.0, 0.0)
		M.gantry_crane(k, Vector3(-4.0, 0.14, 9.5), 20.0, 14.5, 0.0, Color("#0c6aa8"), 0.0, 0.0)
		k.paint(Color("#b53428"), 0.5, 0.3, 0.2)
		k.box(Vector3(10.0, 5.2, 24.0), Vector3(-6.0, 2.74, 2.0), 0.0)
		k.paint(Color("#2a6f97"), 0.5, 0.3, 0.2)
		k.box(Vector3(10.0, 5.2, 18.0), Vector3(13.0, 2.74, 6.0), 0.0)
		return k

	M.ground_patch(k, Vector3(0.0, 0.0, -17.0), Vector2(44.0, 10.0), M.C_ASPHALT, 0.9)
	M.rail_spur(k, Vector3(-11.5, 0.14, -22.5), Vector3(-11.5, 0.14, 22.5))
	# 크레인 주행 레일 2줄
	k.steel()
	for rx: float in [-14.2, 6.2]:
		k.box(Vector3(0.22, 0.14, 42.0), Vector3(rx, 0.21, 1.0), 0.0)

	# 1. 대형 야드 갠트리 크레인(RMG) 2기 (회사 색/청색 계열)
	M.gantry_crane(k, Vector3(-4.0, 0.14, -6.5), 20.4, 14.8, 0.0, Color("#0c6ca8"), 0.0, 4.5)
	M.gantry_crane(k, Vector3(-4.0, 0.14, 10.5), 20.4, 14.8, 0.0, Color("#0c6ca8"), 0.0, -3.5)

	# 2. 컬러풀한 40ft 해상 컨테이너 적치 블록 (2~3단)
	var palette: Array = [
		Color("#b8332a"), Color("#1e5b8c"), Color("#2c7a4b"),
		Color("#d6891f"), Color("#8c3f2b"), Color("#d6dadf"),
	]
	var stacks: Array = [
		# 중앙 블록 (크레인 스팬 내부)
		[Vector3(-4.2, 0.14, -6.0), 3, 0], [Vector3(-1.2, 0.14, -6.0), 2, 1], [Vector3(1.8, 0.14, -6.0), 3, 2],
		[Vector3(-4.2, 0.14, 7.5), 2, 3], [Vector3(-1.2, 0.14, 7.5), 3, 4], [Vector3(1.8, 0.14, 7.5), 2, 5],
		# 우측 블록
		[Vector3(11.5, 0.14, 2.0), 3, 1], [Vector3(14.5, 0.14, 2.0), 2, 0], [Vector3(17.5, 0.14, 2.0), 2, 3],
		[Vector3(11.5, 0.14, 15.0), 2, 2], [Vector3(14.5, 0.14, 15.0), 3, 5],
	]
	for st: Array in stacks:
		var bp: Vector3 = st[0]
		var tiers: int = st[1] if lod == 0 else mini(2, int(st[1]))
		var ci: int = st[2]
		for t: int in range(tiers):
			M.container_box(k, bp + Vector3(0.0, float(t) * 2.62, 0.0), 11.6, palette[(ci + t) % palette.size()])

	# 3. 2층 유리 관제 오피스(우측 앞) + 트럭 입출구 게이트 캐노피
	k.paint(M.C_WHITE_WALL, 0.55, 0.1, 0.2)
	k.box(Vector3(10.5, 6.8, 7.8), Vector3(14.5, 3.54, -12.5), 0.04)
	k.livery(1, 0.35, 0.1, 0.2)
	k.box(Vector3(10.8, 0.7, 8.1), Vector3(14.5, 6.75, -12.5), 0.01)
	for wy: float in [2.3, 5.1]:
		M.window_recess_z(k, -1.0, 14.5, wy, -16.4, 8.2, 1.6, true)
		M.window_recess_x(k, -1.0, 9.25, wy, -12.5, 5.4, 1.6, true)
	# 입구 게이트 캐노피(앞 -Z)
	k.paint(M.C_STEEL_DARK, 0.5, 0.5, 0.3)
	for gx: float in [-4.5, 4.5]:
		k.box(Vector3(0.55, 5.2, 0.55), Vector3(gx, 2.74, -21.0), 0.02)
	k.livery(1, 0.36, 0.15, 0.2)
	k.box(Vector3(11.4, 0.9, 3.6), Vector3(0.0, 5.55, -21.0), 0.03)
	k.glow(Color("#38e87c"), 0.85, true)
	for lx: float in [-2.2, 2.2]:
		k.box(Vector3(0.7, 0.28, 0.12), Vector3(lx, 5.4, -22.82), 0.0)

	M.fence_perimeter(k, 24.0, 24.0, 7.0, 2.2)
	for lp: Array in [
		[Vector3(-21.5, 0.14, -21.5), PI * 0.25], [Vector3(21.5, 0.14, -21.5), -PI * 0.25],
		[Vector3(-21.5, 0.14, 21.5), PI * 0.75], [Vector3(21.5, 0.14, 21.5), -PI * 0.75],
	]:
		M.lamp_post(k, lp[0], 13.5, lp[1], true)
	return k


# ==============================================================================
# 실리콘 정제소 (ind_silicon_quarry) — 48m x 48m
# 백색 규석 야적장+파쇄기, 아크 전기로 정제동, 백필터 집진동+굴뚝, 스테인리스 사일로 3기.
# ==============================================================================
static func ind_silicon_quarry(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	M.base_pad(k, 48.0, 48.0, Color("#8f9499"), Color("#5d6369"))

	if lod == 2:
		M.gabled_hall(k, Vector3(7.0, 0.14, 5.5), 16.0, 9.2, 2.8, 22.0, Color("#bcc6d1"), Color("#314c6e"), false, 0.0, false)
		for z: float in [-13.0, -7.0, -1.0]:
			M.silo(k, Vector3(-13.5, 0.14, z), 2.3, 14.5, M.C_GALV, true)
		M.chimney(k, Vector3(17.5, 0.14, -14.0), 1.4, 0.75, 22.0, false, true)
		M.cargo_pile(k, Vector3(-11.0, 0.14, 14.0), Vector2(14.0, 10.0), 4.8, M.C_SILICON, 43, false)
		return k

	M.ground_patch(k, Vector3(-11.0, 0.0, 13.5), Vector2(20.0, 15.0), Color("#a8aeb5"), 0.92)
	M.ground_patch(k, Vector3(0.0, 0.0, -16.5), Vector2(44.0, 10.0), M.C_ASPHALT, 0.88)

	# 1. 아크 전기로 정제동(현대식 은청색 파사드)
	M.gabled_hall(k, Vector3(7.5, 0.14, 5.5), 16.0, 9.4, 2.8, 22.0, Color("#c2cbd4"), Color("#2c4a70"), true, 0.0, true)
	k.livery(1, 0.34, 0.15, 0.2)
	k.box(Vector3(16.2, 0.9, 22.2), Vector3(7.5, 8.6, 5.5), 0.01)
	M.industrial_door_z(k, Vector3(7.5, 0.14, -5.5), -1.0, 4.6, 4.6, Color("#70c8ff"))

	# 2. 백필터 집진동(하부 호퍼 지지대 + 리브 패널 + 상부 캣워크) + 대형 배기 덕트 + 굴뚝
	k.paint(M.C_STEEL_DARK, 0.55, 0.6, 0.38)
	for sx: float in [10.4, 17.6]:
		for sz: float in [-16.6, -10.4]:
			k.box(Vector3(0.55, 3.2, 0.55), Vector3(sx, 1.74, sz), 0.02)
	k.paint(M.C_STEEL_WALL, 0.5, 0.55, 0.3)
	k.box(Vector3(8.6, 6.2, 7.2), Vector3(14.0, 5.9, -13.5), 0.04)
	k.paint(M.C_STEEL_DARK, 0.52, 0.6, 0.35)
	for hx: float in [12.0, 16.0]:
		k.lathe([[1.4, 0.45], [3.0, 1.85]], Vector3(hx, 0.0, -13.5), "y", 8)
	if lod == 0:
		k.paint(M.C_GALV, 0.45, 0.65, 0.25)
		for rx: float in [10.6, 12.3, 14.0, 15.7, 17.4]:
			k.box(Vector3(0.24, 5.8, 7.45), Vector3(rx, 5.9, -13.5), 0.0)
	M.smooth_pipe(k, [Vector3(10.0, 9.2, -5.0), Vector3(10.0, 11.4, -8.5), Vector3(13.5, 11.4, -13.5), Vector3(13.5, 8.8, -13.5)], 0.72, 1.1, 12)
	M.chimney(k, Vector3(18.5, 0.14, -14.5), 1.45, 0.75, 22.5, false, true)
	M.smooth_pipe(k, [Vector3(16.5, 3.2, -13.5), Vector3(18.5, 3.2, -14.5)], 0.65, 0.6, 10)

	# 3. 고순도 스테인리스 사일로 3기 + 상부 연결 캣워크 + 배관
	for sz: float in [-13.5, -7.5, -1.5]:
		M.silo(k, Vector3(-13.5, 0.14, sz), 2.35, 14.5, Color("#cdd4db"), true)
	k.iron()
	k.box(Vector3(2.2, 0.28, 14.0), Vector3(-13.5, 14.8, -7.5), 0.02)
	M.pipe_rack(k, Vector3(-11.0, 0.14, -4.5), Vector3(0.0, 0.14, -4.5), 6.2, 3, [Color("#d0d7de"), Color("#2c6cb0"), M.C_GALV])

	# 4. 순백 규석 야적 더미 + 투입 호퍼 + 경사 컨베이어 + 태양광
	M.cargo_pile(k, Vector3(-12.0, 0.14, 14.0), Vector2(14.5, 10.5), 4.8, M.C_SILICON, 43, true)
	var hp := Vector3(-4.5, 0.14, 10.5)
	k.paint(M.C_STEEL_DARK, 0.55, 0.55, 0.35)
	k.box(Vector3(3.8, 4.2, 3.8), hp + Vector3(0.0, 2.1, 0.0), 0.03)
	k.lathe([[4.0, 1.0], [5.8, 2.3]], hp, "y", 10)
	M.conveyor(k, hp + Vector3(1.5, 4.6, -1.0), Vector3(1.0, 9.6, 5.5), 1.6, true, 1)
	M.solar_array(k, Vector3(-17.0, 0.14, -18.5), 2, 3, 2.4, 1.5, 0.0)

	M.fence_perimeter(k, 24.0, 24.0, 6.5, 2.0)
	M.lamp_post(k, Vector3(-21.5, 0.14, -21.5), 10.0, PI * 0.25)
	M.lamp_post(k, Vector3(21.5, 0.14, -21.5), 10.0, -PI * 0.25)
	M.lamp_post(k, Vector3(-21.5, 0.14, 21.5), 10.0, PI * 0.75)
	M.lamp_post(k, Vector3(21.5, 0.14, 21.5), 10.0, -PI * 0.75)
	return k
