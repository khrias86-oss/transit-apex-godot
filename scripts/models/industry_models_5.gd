class_name IndustryModels5
extends RefCounted

# 산업 시설 둘째 모습 14종 묶음(I5): 본보기와 덩어리 배치·높낮이·실루엣이 뚜렷이 다른 변형.
# 단위: 미터, 앞: -Z, 위: +Y, 원점: 지면 가운데, 부지: 48m x 48m.
# 공용 건축 도우미는 IndustryModels(M), IndustryModels3(B), IndustryModels4(F)를 함께 쓴다.

const M = preload("res://scripts/models/industry_models.gd")
const B = preload("res://scripts/models/industry_models_3.gd")
const F = preload("res://scripts/models/industry_models_4.gd")

const NAMES: Array = [
	"ind_steel_mill_b",
]


static func names() -> Array:
	return NAMES


static func build(id: String, lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	match id:
		"ind_steel_mill_b": _steel_mill_b(k)
	return k


# 연기(smoke)와 회전 부품(spin) 위치(모형 좌표, 미터)
static func anchors(id: String) -> Dictionary:
	match id:
		"ind_steel_mill_b":
			return {
				"smoke": [
					Vector3(-18.5, 34.2, 18.0),
					Vector3(19.0, 21.2, -17.0),
					Vector3(5.5, 28.4, 11.0),
				],
				"spin": [],
			}
	return {"smoke": [], "spin": []}


# ===== I5 전용 건축·설비 도우미 =====

# 아치형 배럴 볼트(Barrel Vault) 공장동: 완만한 곡면 지붕, 채광 천창, 외벽 리브 기둥, 리세스 창문
static func _barrel_hall(k: MeshKit, pos: Vector3, w: float, wall_h: float, arch_h: float, length: float, wall_col: Color, roof_col: Color, yaw: float = 0.0, skylight: bool = true, lit: bool = true) -> void:
	var keep: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.UP, yaw), pos)
	var hw: float = w * 0.5
	var hl: float = length * 0.5
	# 하부 콘크리트 기초대
	if k.lod < 2:
		k.paint(M.C_CONCRETE_DARK, 0.86, 0.0, 0.48)
		k.box(Vector3(w + 0.28, 0.85, length + 0.28), Vector3(0.0, 0.42, 0.0), 0.02)
	# 벽체 + 아치 지붕 본체
	var steps: int = 10 if k.lod == 0 else (6 if k.lod == 1 else 4)
	k.paint(wall_col, 0.72, 0.1, 0.36)
	var prof: Array = MeshKit.arch_profile(w, 0.0, wall_h, wall_h + arch_h, steps)
	k.extrude(prof, -hl, hl, 0.45)
	# 지붕 외피 아치 껍질(처마 돌출)
	k.paint(roof_col, 0.56, 0.3, 0.34)
	var r_prof: Array = MeshKit.arch_profile(w + 0.65, wall_h - 0.15, wall_h + 0.05, wall_h + arch_h + 0.28, steps)
	k.extrude(r_prof, -hl - 0.32, hl + 0.32, 0.55)
	# 지붕 정상부 연속 채광 모니터
	if skylight and k.lod < 2:
		var mw: float = w * 0.28
		var mh: float = maxf(1.1, arch_h * 0.48)
		var my: float = wall_h + arch_h + 0.18
		var ml: float = length * 0.76
		k.paint(roof_col.darkened(0.12), 0.58, 0.32, 0.3)
		k.box(Vector3(mw, mh, ml), Vector3(0.0, my + mh * 0.5, 0.0), 0.02)
		k.paint(roof_col, 0.55, 0.35, 0.3)
		k.box(Vector3(mw + 0.55, 0.2, ml + 0.4), Vector3(0.0, my + mh + 0.08, 0.0), 0.02)
		if lit:
			k.lit_glass()
		else:
			k.glass()
		for s: float in [-1.0, 1.0]:
			k.box(Vector3(0.08, mh * 0.58, ml * 0.88), Vector3(s * (mw * 0.5 + 0.02), my + mh * 0.52, 0.0), 0.0)
	# 외벽 기둥 리브와 리세스 창문
	if k.lod < 2:
		var bays: int = maxi(3, int(length / (4.5 if k.lod == 0 else 7.5)))
		var bl: float = length / float(bays)
		for s: float in [-1.0, 1.0]:
			if k.lod == 0:
				k.paint(wall_col.darkened(0.18), 0.68, 0.14, 0.42)
				for i: int in range(bays + 1):
					var pz: float = -hl + bl * float(i)
					k.box(Vector3(0.28, wall_h, 0.32), Vector3(s * (hw + 0.08), wall_h * 0.5, pz), 0.015)
			var win_y: float = wall_h * 0.66
			var win_h: float = minf(1.9, wall_h * 0.30)
			for i: int in range(bays):
				M.window_recess_x(k, s, s * hw, win_y, -hl + bl * (float(i) + 0.5), bl * 0.64, win_h, lit)
		# 앞뒤 박공벽 상단 아치 채광창(지붕 처마 끝면 바깥에 맞춤)
		if k.lod == 0:
			for sz: float in [-1.0, 1.0]:
				M.window_recess_z(k, sz, 0.0, wall_h + arch_h * 0.42, sz * (hl + 0.32), w * 0.44, arch_h * 0.40, lit)
	k.xf = keep


# 다연동 강제통풍 냉각탑 블록(하부 수조, 측면 루버, 상부 원형 팬 덕트)
static func _cooling_tower(k: MeshKit, pos: Vector3, cells: int, cell_w: float, h: float, depth: float, yaw: float = 0.0) -> void:
	var keep: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.UP, yaw), pos)
	var total_w: float = float(cells) * cell_w
	# 하부 콘크리트 집수조
	k.paint(M.C_CONCRETE_DARK, 0.86, 0.0, 0.45)
	k.box(Vector3(total_w + 0.6, 1.2, depth + 0.6), Vector3(0.0, 0.6, 0.0), 0.02)
	# 본체 케이싱
	k.paint(Color("#bfc5ca"), 0.64, 0.18, 0.32)
	k.box(Vector3(total_w, h - 1.2, depth), Vector3(0.0, 1.2 + (h - 1.2) * 0.5, 0.0), 0.03)
	if k.lod >= 2:
		k.paint(M.C_STEEL_DARK, 0.55, 0.4, 0.35)
		for i: int in range(cells):
			var cx: float = -total_w * 0.5 + cell_w * (float(i) + 0.5)
			k.cyl(cell_w * 0.36, 1.2, Vector3(cx, h + 0.6, 0.0), "y", 10)
		k.xf = keep
		return
	# 상부 원형 팬 슈라우드 + 중앙 허브
	for i: int in range(cells):
		var cx: float = -total_w * 0.5 + cell_w * (float(i) + 0.5)
		var r_fan: float = minf(cell_w, depth) * 0.36
		k.paint(Color("#8c949c"), 0.48, 0.45, 0.3)
		k.lathe([[0.0, r_fan * 1.06], [0.85, r_fan * 0.94], [1.45, r_fan * 1.02]], Vector3(cx, h, 0.0), "y", 16 if k.lod == 0 else 10, 0.5)
		k.paint(Color("#1b1f24"), 0.85, 0.2, 0.4)
		k.cyl(r_fan * 0.84, 0.12, Vector3(cx, h + 1.32, 0.0), "y", 12)
		# 셀 구분 기둥
		k.paint(M.C_STEEL_DARK, 0.55, 0.5, 0.38)
		for sz: float in [-1.0, 1.0]:
			k.box(Vector3(0.24, h - 1.2, 0.22), Vector3(-total_w * 0.5 + cell_w * float(i), 1.2 + (h - 1.2) * 0.5, sz * (depth * 0.5 + 0.05)), 0.0)
	# 측면 공기 흡입 루버 슬랫
	if k.lod == 0:
		k.paint(Color("#444c54"), 0.62, 0.35, 0.4)
		for sz: float in [-1.0, 1.0]:
			for ly: int in range(4):
				k.box(Vector3(total_w - 0.5, 0.26, 0.14), Vector3(0.0, 1.85 + float(ly) * 0.62, sz * (depth * 0.5 + 0.06)), 0.0)
		# 상부 안전 난간
		k.paint(M.C_SAFETY_Y, 0.5, 0.2, 0.3)
		for sz: float in [-1.0, 1.0]:
			k.box(Vector3(total_w, 0.06, 0.06), Vector3(0.0, h + 0.95, sz * (depth * 0.5 - 0.1)), 0.0)
	k.xf = keep


# 4코너 조명탑
static func _lamps_4(k: MeshKit, r: float = 21.5, h: float = 10.5) -> void:
	for s: Array in [[-1.0, -1.0, 0.25], [1.0, -1.0, -0.25], [-1.0, 1.0, 0.75], [1.0, 1.0, -0.75]]:
		M.lamp_post(k, Vector3(float(s[0]) * r, 0.14, float(s[1]) * r), h, PI * float(s[2]))


# 용광로 단위(주상실 + 용광로 몸체 + 철골 재킷 + 점검 플랫폼 + 야간등)
static func _blast_furnace_unit(k: MeshKit, bf: Vector3, height: float, radius: float, hearth_glow_dir_x: float = -1.0) -> void:
	var hs: float = height / 26.8
	var rs: float = radius / 4.5
	# 하부 주상실(Cast House)
	var cw: float = 10.4 * rs
	var ch: float = 5.0 * hs
	k.paint(M.C_STEEL_DARK, 0.68, 0.38, 0.5)
	k.box(Vector3(cw, ch, cw * 0.96), bf + Vector3(0.0, ch * 0.5, 0.0), 0.04)
	k.paint(M.C_RUST, 0.72, 0.28, 0.54)
	k.at(bf)
	k.extrude([
		Vector2(-cw * 0.54, ch - 0.1), Vector2(cw * 0.54, ch - 0.1),
		Vector2(cw * 0.38, ch + 1.8 * hs), Vector2(-cw * 0.38, ch + 1.8 * hs),
	], -cw * 0.48, cw * 0.48, 0.4)
	k.home()
	# 용광로 출선구 발광문(중앙 야드 쪽을 향함)
	var x_face: float = bf.x + hearth_glow_dir_x * (cw * 0.5 + 0.05)
	k.paint(Color("#232528"), 0.7, 0.4, 0.5)
	k.box(Vector3(0.45, 3.2 * hs, 4.0 * rs), Vector3(x_face, bf.y + 1.6 * hs, bf.z), 0.02)
	k.glow(Color("#ff5812"), 0.92, false)
	k.box(Vector3(0.18, 2.2 * hs, 2.9 * rs), Vector3(x_face + hearth_glow_dir_x * 0.16, bf.y + 1.2 * hs, bf.z), 0.0)

	# 테이퍼드 용광로 본체
	k.paint(Color("#474d54"), 0.55, 0.55, 0.52)
	k.lathe([
		[ch, 3.95 * rs], [ch + 2.0 * hs, 4.2 * rs], [ch + 4.4 * hs, 3.85 * rs],
		[height * 0.64, 3.1 * rs], [height * 0.75, 2.65 * rs],
		[height * 0.84, 2.15 * rs], [height * 0.92, 1.55 * rs], [height, 1.28 * rs],
	], bf, "y", 22 if k.lod == 0 else 10, 0.55)
	# 냉각 보강 링
	if k.lod == 0:
		k.paint(M.C_RUST, 0.58, 0.48, 0.48)
		for rf: float in [0.35, 0.48, 0.60, 0.72]:
			var ry: float = height * rf
			var rr: float = lerpf(4.15, 2.7, (rf - 0.3) / 0.45) * rs
			k.cyl(rr + 0.16, 0.32, bf + Vector3(0.0, ry, 0.0), "y", 18)
	# 외곽 철골 트러스 프레임
	M.truss_tower(k, bf + Vector3(0.0, ch, 0.0), 9.4 * rs, 7.2 * rs, height * 0.74, 4 if k.lod == 0 else 2, Color("#33383e"))
	# 다단 점검 플랫폼 + 야간 경고등
	var plat_fracs: Array = [0.46, 0.70, 0.90] if k.lod == 0 else [0.88]
	for pf: float in plat_fracs:
		var py: float = height * pf
		var pw: float = lerpf(9.6, 7.4, pf) * rs + 1.0
		k.iron()
		k.box(Vector3(pw, 0.22, pw), bf + Vector3(0.0, py, 0.0), 0.02)
		if k.lod == 0:
			k.glow(Color("#ffcf70"), 0.85, true)
			var hpw: float = pw * 0.5 - 0.12
			for sx: float in [-1.0, 1.0]:
				for sz: float in [-1.0, 1.0]:
					k.ball(0.16, bf + Vector3(sx * hpw, py + 1.02, sz * hpw), 6)
			k.paint(M.C_SAFETY_Y, 0.55, 0.2, 0.32)
			for s: float in [-1.0, 1.0]:
				k.box(Vector3(pw, 0.06, 0.06), bf + Vector3(0.0, py + 0.95, s * hpw), 0.0)
				k.box(Vector3(0.06, 0.06, pw), bf + Vector3(s * hpw, py + 0.95, 0.0), 0.0)


# ==============================================================================
# 1. 제철소 둘째 모습 (ind_steel_mill_b) — 48m x 48m
# A(단일 중앙 용광로 + 후면 압연동)와 달리:
#   - 우측 후방 쌍둥이 용광로(28m + 22.5m)와 상부 연결 브리지 + 쌍둥이 열풍로
#   - 좌측 남북 관통 초대형 아치형 제강·압연동(32m 길이) + 중앙 슬래브 야드 문형 기중기
#   - 좌측 뒤 초대형 적백 굴뚝(34m) + 우측 앞 보조 벽돌 굴뚝(21m) + 중앙 남북 철도 인입선
# ==============================================================================
static func _steel_mill_b(k: MeshKit) -> void:
	M.base_pad(k, 48.0, 48.0, M.C_CONCRETE_DARK, Color("#3a3d40"))

	if k.lod == 2:
		_barrel_hall(k, Vector3(-13.5, 0.14, -2.0), 13.5, 8.2, 3.8, 30.0, M.C_STEEL_WALL, Color("#4e565e"), 0.0, false, false)
		k.paint(M.C_STEEL_DARK, 0.6, 0.5, 0.5)
		k.lathe([[0.14, 4.8], [5.5, 4.4], [19.0, 2.9], [28.0, 1.4]], Vector3(5.5, 0.0, 11.0), "y", 14)
		k.lathe([[0.14, 4.0], [4.5, 3.6], [15.5, 2.4], [22.5, 1.2]], Vector3(16.5, 0.0, 12.0), "y", 14)
		M.silo(k, Vector3(18.5, 0.14, -2.5), 2.1, 18.0, Color("#8b4a32"), true)
		M.silo(k, Vector3(18.5, 0.14, -8.2), 2.1, 18.0, Color("#8b4a32"), true)
		M.chimney(k, Vector3(-18.5, 0.14, 18.0), 2.0, 1.0, 34.0, false, true)
		M.chimney(k, Vector3(19.0, 0.14, -17.0), 1.4, 0.72, 21.0, true, false)
		M.gantry_crane(k, Vector3(2.0, 0.14, -10.5), 14.0, 11.0, 0.0, M.C_SAFETY_Y, 0.0, 0.0)
		return

	# 바닥 구역: 중앙 도로, 우측 원료장, 남북 인입 철도
	M.ground_patch(k, Vector3(1.5, 0.0, -4.0), Vector2(14.0, 38.0), M.C_ASPHALT, 0.9)
	M.ground_patch(k, Vector3(14.5, 0.0, -14.0), Vector2(14.0, 14.0), Color("#49443e"), 0.95)
	M.rail_spur(k, Vector3(-2.8, 0.14, -22.5), Vector3(-2.8, 0.14, 22.5))

	# 1. 좌측 남북 관통 초대형 아치형 제강·연속주조 압연동(X=-13.8, Z=-2.0, 길이 31m)
	_barrel_hall(k, Vector3(-13.8, 0.14, -2.0), 13.6, 8.4, 3.8, 31.0, Color("#606972"), Color("#434a52"), 0.0, true, true)
	# 압연동 상단 회사 색 파사드 띠 + 전면·측면 출입구(용광로 열기 발광)
	k.livery(1, 0.36, 0.12, 0.25)
	k.box(Vector3(0.16, 0.9, 31.2), Vector3(-6.94, 7.6, -2.0), 0.01)
	k.box(Vector3(0.16, 0.9, 31.2), Vector3(-20.66, 7.6, -2.0), 0.01)
	M.industrial_door_z(k, Vector3(-13.8, 0.14, -17.5), -1.0, 5.2, 4.8, Color("#ff6a1c"))
	# 동측(중앙 야드 쪽) 고온 슬래브 반출구 2개
	for dz: float in [-9.0, 5.0]:
		k.paint(M.C_STEEL_DARK, 0.55, 0.5, 0.38)
		k.box(Vector3(0.28, 4.6, 4.8), Vector3(-6.95, 2.44, dz), 0.02)
		k.glow(Color("#ff5a14"), 0.72, false)
		k.box(Vector3(0.12, 3.4, 3.6), Vector3(-6.86, 1.9, dz), 0.0)
	# 압연동 지붕 대형 배기 후드 3기
	for vz: float in [-10.0, -2.0, 6.0]:
		k.paint(M.C_GALV, 0.45, 0.7, 0.3)
		k.cyl(0.85, 1.2, Vector3(-13.8, 14.4, vz), "y", 12)
		k.cone(1.15, 0.18, 0.55, Vector3(-13.8, 15.25, vz), "y", 12)

	# 2. 우측 후방 쌍둥이 용광로(주 28.0m + 부 22.5m) + 상부 연결 브리지 + 제진탑
	var bf1 := Vector3(5.5, 0.14, 11.0)
	var bf2 := Vector3(16.5, 0.14, 12.0)
	_blast_furnace_unit(k, bf1, 28.0, 4.5, -1.0)
	_blast_furnace_unit(k, bf2, 22.5, 3.7, -1.0)
	# 두 용광로를 잇는 상부 트러스 브리지(Y=19.8m)
	k.paint(M.C_STEEL_DARK, 0.52, 0.62, 0.42)
	k.box(Vector3(11.4, 1.6, 2.6), Vector3(11.0, 19.8, 11.5), 0.03)
	k.paint(M.C_SAFETY_Y, 0.5, 0.2, 0.3)
	k.box(Vector3(11.2, 0.12, 0.12), Vector3(11.0, 21.1, 10.25), 0.0)
	k.box(Vector3(11.2, 0.12, 0.12), Vector3(11.0, 21.1, 12.75), 0.0)
	# 가스 제진기(Dust Catcher) + 상부 다운커머 대형 곡관
	var dc := Vector3(10.8, 0.14, 3.2)
	k.paint(Color("#555c63"), 0.5, 0.6, 0.45)
	k.lathe([[3.0, 0.55], [5.4, 2.3], [12.8, 2.3], [15.0, 1.05], [16.0, 0.78]], dc, "y", 18, 0.55)
	k.iron()
	for a: int in range(4):
		var ang: float = PI * 0.25 + PI * 0.5 * float(a)
		k.tube([dc + Vector3(cos(ang) * 2.3, 0.0, sin(ang) * 2.3), dc + Vector3(cos(ang) * 1.9, 5.8, sin(ang) * 1.9)], 0.2, 6)
	k.paint(M.C_STEEL_WALL, 0.46, 0.68, 0.38)
	M.smooth_pipe(k, [
		bf1 + Vector3(0.8, 26.8, -0.8), bf1 + Vector3(2.0, 29.4, -2.5),
		dc + Vector3(-0.6, 17.6, 0.6), dc + Vector3(0.0, 15.6, 0.0),
	], 0.74, 1.3, 12 if k.lod == 0 else 7)
	M.smooth_pipe(k, [
		bf2 + Vector3(-0.8, 21.5, -0.8), bf2 + Vector3(-2.4, 23.6, -3.0),
		dc + Vector3(0.8, 16.5, 0.4), dc + Vector3(0.0, 15.4, 0.0),
	], 0.56, 1.0, 10 if k.lod == 0 else 6)
	# 용광로 정상부 항공장애등 마스트(떠 있지 않게 파이프 지지대 연결)
	k.iron()
	k.cyl(0.08, 1.8, bf1 + Vector3(0.0, 28.8, 0.0), "y", 6)
	k.cyl(0.07, 1.6, bf2 + Vector3(0.0, 23.2, 0.0), "y", 6)
	k.glow(Color("#ff2820"), 0.95, true)
	k.ball(0.22, bf1 + Vector3(0.0, 29.75, 0.0), 8)
	k.ball(0.18, bf2 + Vector3(0.0, 24.05, 0.0), 8)

	# 3. 우측 쌍둥이 카우퍼 열풍로(Hot Blast Stoves) + 고압 열풍관
	for sz: float in [-2.5, -8.2]:
		var sp := Vector3(18.5, 0.14, sz)
		M.silo(k, sp, 2.15, 18.4, Color("#8b4a32"), true)
		k.paint(M.C_SAFETY_R.darkened(0.15), 0.48, 0.55, 0.4)
		M.smooth_pipe(k, [sp + Vector3(-1.8, 3.2, 0.0), sp + Vector3(-4.2, 3.2, 0.0)], 0.48, 0.5, 8)
	k.iron()
	k.box(Vector3(1.8, 0.24, 7.6), Vector3(18.5, 18.6, -5.35), 0.02)
	k.paint(M.C_SAFETY_R.darkened(0.15), 0.46, 0.55, 0.38)
	M.smooth_pipe(k, [
		Vector3(14.3, 3.34, -8.2), Vector3(14.3, 3.34, 4.5),
		bf2 + Vector3(-2.5, 5.8, -1.5),
	], 0.62, 1.1, 10 if k.lod == 0 else 6)
	M.smooth_pipe(k, [
		Vector3(14.3, 3.34, 4.5), bf1 + Vector3(3.4, 6.2, -1.8),
	], 0.58, 1.0, 10 if k.lod == 0 else 6)

	# 4. 원료 야적장(석탄 + 철광석) + 원료 투입 호퍼 + 경사 스킵 컨베이어(크레인과 간섭 없게 우측 통로로 상승)
	M.cargo_pile(k, Vector3(11.5, 0.14, -17.5), Vector2(8.8, 7.2), 4.4, M.C_COAL, 51, true)
	M.cargo_pile(k, Vector3(18.2, 0.14, 4.0), Vector2(7.2, 6.6), 3.6, M.C_IRON_ORE, 57, true)
	var hop := Vector3(10.8, 0.14, -10.8)
	k.paint(M.C_STEEL_DARK, 0.6, 0.55, 0.48)
	k.box(Vector3(3.6, 4.0, 3.6), hop + Vector3(0.0, 2.0, 0.0), 0.03)
	k.paint(M.C_RUST, 0.64, 0.42, 0.48)
	k.lathe([[3.8, 1.0], [5.8, 2.2]], hop, "y", 8)
	M.conveyor(k, hop + Vector3(-0.3, 4.6, 1.2), bf1 + Vector3(1.8, 24.5, -3.2), 2.0, true, 2)

	# 5. 중앙 슬래브 야드 문형 기중기(Gantry Crane, X=-4.6~+6.6) + 강철 슬래브·코일 적치
	k.steel()
	for sx: float in [-4.6, 6.6]:
		k.box(Vector3(0.18, 0.14, 18.0), Vector3(sx, 0.21, -11.0), 0.0)
	M.gantry_crane(k, Vector3(1.0, 0.14, -11.0), 11.2, 11.4, 0.0, M.C_SAFETY_Y, 0.0, -1.5)
	# 야드 내 강철 슬래브 더미(약간 달궈진 주황 열선 표현)
	for i: int in range(4 if k.lod == 0 else 2):
		var sx: float = 0.6 + float(i % 2) * 3.0
		var sz: float = -14.0 + float(i / 2) * 4.5
		k.paint(M.C_STEEL_DARK, 0.52, 0.72, 0.45)
		k.box(Vector3(2.3, 0.9, 3.5), Vector3(sx, 0.6, sz), 0.02)
		if i == 0:
			k.glow(Color("#ff5010"), 0.55, false)
			k.box(Vector3(2.0, 0.22, 3.1), Vector3(sx, 1.12, sz), 0.0)
	# 인입선 위 토페도카(용선 운반차) 1량
	k.paint(M.C_RUST.darkened(0.12), 0.62, 0.55, 0.55)
	k.lathe([[-3.0, 0.48], [-2.0, 1.32], [2.0, 1.32], [3.0, 0.48]], Vector3(-2.8, 1.72, 11.5), "z", 16 if k.lod == 0 else 10, 0.6)
	k.iron()
	for dz: float in [-2.1, 2.1]:
		k.box(Vector3(1.8, 0.85, 1.1), Vector3(-2.8, 0.65, 11.5 + dz), 0.02)

	# 6. 초대형 적백 주 굴뚝(좌측 뒤 34m) + 보조 벽돌 굴뚝(우측 앞 21m) + 3셀 냉각탑
	M.chimney(k, Vector3(-18.5, 0.14, 18.0), 2.05, 1.0, 34.0, false, true)
	k.paint(M.C_STEEL_DARK, 0.56, 0.55, 0.45)
	M.smooth_pipe(k, [Vector3(-13.8, 7.2, 13.5), Vector3(-13.8, 7.2, 18.0), Vector3(-18.5, 7.2, 18.0)], 0.75, 1.0, 10)
	M.chimney(k, Vector3(19.0, 0.14, -17.0), 1.45, 0.72, 21.0, true, false)
	k.paint(M.C_STEEL_DARK, 0.56, 0.55, 0.45)
	M.smooth_pipe(k, [Vector3(18.5, 2.8, -10.5), Vector3(19.0, 2.8, -17.0)], 0.62, 0.8, 8)
	_cooling_tower(k, Vector3(-9.5, 0.14, 18.0), 3, 3.2, 5.2, 5.4, 0.0)

	# 배관 랙 + 울타리 + 야간 투광등
	M.pipe_rack(k, Vector3(-6.5, 0.14, 16.5), Vector3(5.0, 0.14, 16.5), 5.4, 3)
	M.fence_perimeter(k, 24.0, 24.0, 6.5, 2.2)
	_lamps_4(k, 21.5, 11.0)
