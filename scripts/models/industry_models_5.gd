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
	"ind_coal_mine_b",
	"ind_iron_mine_b",
	"ind_forest_camp_b",
	"ind_goods_factory_b",
	"ind_farm_b",
	"ind_livestock_b",
	"ind_food_plant_b",
	"ind_quarry_b",
	"ind_cement_plant_b",
	"ind_paper_mill_b",
	"ind_glass_works_b",
	"ind_refinery_b",
	"ind_container_hub_b",
]


static func names() -> Array:
	return NAMES


static func build(id: String, lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	match id:
		"ind_steel_mill_b": _steel_mill_b(k)
		"ind_coal_mine_b": _coal_mine_b(k)
		"ind_iron_mine_b": _iron_mine_b(k)
		"ind_forest_camp_b": _forest_camp_b(k)
		"ind_goods_factory_b": _goods_factory_b(k)
		"ind_farm_b": _farm_b(k)
		"ind_livestock_b": _livestock_b(k)
		"ind_food_plant_b": _food_plant_b(k)
		"ind_quarry_b": _quarry_b(k)
		"ind_cement_plant_b": _cement_plant_b(k)
		"ind_paper_mill_b": _paper_mill_b(k)
		"ind_glass_works_b": _glass_works_b(k)
		"ind_refinery_b": _refinery_b(k)
		"ind_container_hub_b": _container_hub_b(k)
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
		"ind_coal_mine_b":
			return {"smoke": [Vector3(-2.5, 21.2, 18.0)], "spin": []}
		"ind_iron_mine_b":
			return {"smoke": [Vector3(-16.5, 23.2, 19.2), Vector3(-11.0, 19.7, 19.2)], "spin": []}
		"ind_forest_camp_b":
			return {"smoke": [Vector3(-15.5, 15.8, 13.5), Vector3(19.6, 19.2, 14.0)], "spin": []}
		"ind_goods_factory_b":
			return {"smoke": [Vector3(-18.0, 24.2, 16.5)], "spin": []}
		"ind_food_plant_b":
			return {"smoke": [Vector3(19.5, 21.2, 17.5)], "spin": []}
		"ind_cement_plant_b":
			return {"smoke": [Vector3(15.5, 33.2, 15.5), Vector3(19.5, 25.2, 12.0)], "spin": []}
		"ind_paper_mill_b":
			return {"smoke": [Vector3(4.5, 29.7, 19.2), Vector3(-3.5, 24.7, 19.2)], "spin": []}
		"ind_glass_works_b":
			return {"smoke": [Vector3(0.5, 31.2, -11.5), Vector3(5.5, 25.7, -14.5)], "spin": []}
		"ind_refinery_b":
			return {
				"smoke": [
					Vector3(19.0, 31.2, -7.5),
					Vector3(18.5, 28.2, -17.5),
					Vector3(15.0, 10.5, 15.5),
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


# 대형 원형 침전지 / 농축조(Thickener / Clarifier Basin): 콘크리트 원형 벽, 수면, 중앙 기둥, 회전 브리지
static func _clarifier_basin(k: MeshKit, c: Vector3, r: float, wall_h: float, water_col: Color, bridge_yaw: float = 0.35) -> void:
	var seg: int = 28 if k.lod == 0 else (16 if k.lod == 1 else 10)
	if k.lod >= 2:
		k.paint(M.C_CONCRETE, 0.85, 0.0, 0.42)
		k.cyl(r, wall_h, c + Vector3(0.0, wall_h * 0.5, 0.0), "y", seg)
		k.paint(water_col, 0.12, 0.0, 0.08)
		k.cyl(r - 0.35, 0.08, c + Vector3(0.0, wall_h + 0.02, 0.0), "y", seg)
		return
	# 외벽 링(lathe 단면으로 두께 있는 콘크리트 옹벽 표현)
	k.paint(M.C_CONCRETE, 0.84, 0.0, 0.44)
	k.lathe([
		[0.0, r + 0.18], [0.4, r], [wall_h, r], [wall_h, r - 0.48], [wall_h - 0.38, r - 0.48],
	], c, "y", seg, 0.45, false)
	# 수면 + 중앙 원형 급수통(Feedwell)
	k.paint(water_col, 0.10, 0.04, 0.08)
	k.cyl(r - 0.45, 0.08, c + Vector3(0.0, wall_h - 0.25, 0.0), "y", seg)
	k.paint(M.C_STEEL_DARK, 0.55, 0.55, 0.4)
	k.cyl(r * 0.16, wall_h + 1.4, c + Vector3(0.0, (wall_h + 1.4) * 0.5, 0.0), "y", 14 if k.lod == 0 else 8)
	# 반지름 방향 회전 점검 브리지
	var keep: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.UP, bridge_yaw), c)
	k.paint(M.C_STEEL_WALL, 0.5, 0.55, 0.35)
	k.box(Vector3(r + 0.9, 0.28, 1.35), Vector3(r * 0.5, wall_h + 0.65, 0.0), 0.02)
	if k.lod == 0:
		k.paint(M.C_SAFETY_Y, 0.48, 0.2, 0.28)
		for sz: float in [-0.62, 0.62]:
			k.box(Vector3(r + 0.8, 0.07, 0.07), Vector3(r * 0.5, wall_h + 1.65, sz), 0.0)
			var posts: int = maxi(3, int(r / 1.5))
			for i: int in range(posts + 1):
				var px: float = 0.2 + r * float(i) / float(posts)
				k.box(Vector3(0.06, 0.98, 0.06), Vector3(px, wall_h + 1.18, sz), 0.0)
	# 중앙 구동 모터 하우징
	k.paint(M.C_SAFETY_Y, 0.45, 0.25, 0.3)
	k.box(Vector3(1.5, 1.1, 1.5), Vector3(0.0, wall_h + 1.45, 0.0), 0.03)
	k.xf = keep


# 유리 온실(벽돌 하부 옹벽 + 백색 철골 리브 + 박공 채광 유리 지붕)
static func _greenhouse(k: MeshKit, pos: Vector3, w: float, wall_h: float, roof_h: float, length: float, yaw: float = 0.0) -> void:
	var keep: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.UP, yaw), pos)
	var hw: float = w * 0.5
	var hl: float = length * 0.5
	# 하부 낮은 벽돌 기초벽
	k.paint(Color("#a86446"), 0.84, 0.0, 0.35)
	k.box(Vector3(w, 0.85, length), Vector3(0.0, 0.425, 0.0), 0.02)
	# 유리 본체(밤에 따뜻한 온실 생장등 발광)
	k.lit_glass()
	var prof: Array = [
		Vector2(-hw + 0.06, 0.85), Vector2(hw - 0.06, 0.85),
		Vector2(hw - 0.06, wall_h), Vector2(0.0, wall_h + roof_h), Vector2(-hw + 0.06, wall_h),
	]
	k.extrude(prof, -hl + 0.06, hl - 0.06, 0.3)
	if k.lod < 2:
		# 백색 알루미늄 구조 프레임 리브
		k.paint(Color("#e8ecef"), 0.42, 0.45, 0.15)
		k.box(Vector3(0.18, 0.18, length + 0.1), Vector3(0.0, wall_h + roof_h + 0.04, 0.0), 0.0)
		for sx: float in [-hw, hw]:
			k.box(Vector3(0.14, 0.14, length + 0.06), Vector3(sx, wall_h, 0.0), 0.0)
		var bays: int = maxi(3, int(length / (3.0 if k.lod == 0 else 6.0)))
		var slope_len: float = sqrt(hw * hw + roof_h * roof_h)
		var slope_ang: float = atan2(roof_h, hw)
		for i: int in range(bays + 1):
			var pz: float = -hl + length * float(i) / float(bays)
			for sx: float in [-hw, hw]:
				k.box(Vector3(0.12, wall_h - 0.8, 0.12), Vector3(sx, 0.85 + (wall_h - 0.8) * 0.5, pz), 0.0)
			if k.lod == 0:
				for s: float in [-1.0, 1.0]:
					var rk: Transform3D = k.xf
					k.xf = k.xf * Transform3D(Basis(Vector3.FORWARD, s * slope_ang), Vector3(s * hw * 0.5, wall_h + roof_h * 0.5 + 0.03, pz))
					k.box(Vector3(slope_len, 0.10, 0.10), Vector3.ZERO, 0.0)
					k.xf = rk
	k.xf = keep


# 과수원 활엽수(둥근 수관)
static func _orchard_tree(k: MeshKit, p: Vector3, scale_h: float = 1.0, fruit_col: Color = Color("#4c7c36")) -> void:
	if k.lod >= 2:
		k.paint(fruit_col, 0.88, 0.0, 0.2)
		k.ball(1.55 * scale_h, p + Vector3(0.0, 2.8 * scale_h, 0.0), 8)
		return
	k.wood(Color("#5b422d"))
	k.cyl(0.18 * scale_h, 1.9 * scale_h, p + Vector3(0.0, 0.95 * scale_h, 0.0), "y", 6)
	k.paint(fruit_col, 0.88, 0.0, 0.22)
	var seg: int = 10 if k.lod == 0 else 6
	k.ball(1.55 * scale_h, p + Vector3(0.0, 2.9 * scale_h, 0.0), seg, Vector3(1.1, 0.95, 1.1))
	if k.lod == 0:
		k.paint(fruit_col.lightened(0.08), 0.88, 0.0, 0.18)
		k.ball(1.05 * scale_h, p + Vector3(0.75 * scale_h, 2.5 * scale_h, 0.55 * scale_h), 8)
		k.ball(0.95 * scale_h, p + Vector3(-0.7 * scale_h, 2.6 * scale_h, -0.5 * scale_h), 8)


# 대형 리브 돔 저장고(시멘트 클링커 돔 등): 원형 콘크리트 옹벽 + 돔 껍질 + 방사 리브 + 정상 환기탑
static func _ribbed_dome(k: MeshKit, c: Vector3, r: float, h: float, dome_col: Color, rib_col: Color) -> void:
	var seg: int = 24 if k.lod == 0 else (12 if k.lod == 1 else 10)
	var wall_h: float = h * 0.28
	var dome_h: float = h - wall_h
	# 하부 원형 콘크리트 옹벽
	k.paint(M.C_CONCRETE_DARK, 0.86, 0.0, 0.45)
	k.lathe([[0.0, r * 1.03], [0.4, r], [wall_h, r]], c, "y", seg, 0.5)
	# 돔 지붕 본체(부드러운 포물선 프로파일)
	k.paint(dome_col, 0.62, 0.22, 0.32)
	var prof: Array = []
	var steps: int = 7 if k.lod == 0 else (4 if k.lod == 1 else 3)
	for i: int in range(steps + 1):
		var t: float = float(i) / float(steps)
		var ang: float = t * PI * 0.5
		prof.append([wall_h + sin(ang) * dome_h, maxf(0.25, cos(ang) * r)])
	k.lathe(prof, c, "y", seg, 0.9)
	# 정상부 환기 란턴 + 회사 색 띠
	k.paint(rib_col, 0.55, 0.42, 0.35)
	k.cyl(r * 0.22, 1.8, c + Vector3(0.0, h + 0.7, 0.0), "y", 12 if k.lod < 2 else 6)
	k.cone(r * 0.26, 0.12, 0.85, c + Vector3(0.0, h + 1.9, 0.0), "y", 12 if k.lod < 2 else 6)
	if k.lod >= 2:
		return
	k.livery(1, 0.4, 0.12, 0.22)
	k.cyl(r + 0.06, 0.75, c + Vector3(0.0, wall_h - 0.15, 0.0), "y", seg)
	# 방사형 외골격 강철 리브(LOD 0 전용)
	if k.lod == 0:
		k.paint(rib_col, 0.52, 0.48, 0.35)
		for i: int in range(12):
			var a: float = TAU * float(i) / 12.0
			var pts: Array = []
			for s: int in range(6):
				var t: float = float(s) / 5.0
				var phi: float = t * PI * 0.47
				var rr: float = cos(phi) * (r + 0.08)
				pts.append(c + Vector3(cos(a) * rr, wall_h + sin(phi) * (dome_h + 0.06), sin(a) * rr))
			k.tube(pts, 0.12, 5)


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


# ==============================================================================
# 2. 석탄 광산 둘째 모습 (ind_coal_mine_b) — 48m x 48m
# A(철골 권양탑 + 좌측 수갱 + 전면 동서 철도)와 달리:
#   - 우측 후방 현대식 콘크리트 쾨페(Koepe) 망치머리 수갱 권양 타워(높이 29m)
#   - 좌측 남북 철도 위로 걸친 대형 원형 석탄 적하 사일로 2기(열차가 사일로 하부 포털을 관통)
#   - 우측 전면 2단 계단식 선탄동 + 대각선 쌍둥이 덮개 컨베이어 + 좌측 후방 석탄 야적장
# ==============================================================================
static func _coal_mine_b(k: MeshKit) -> void:
	M.base_pad(k, 48.0, 48.0, Color("#494a4b"), Color("#323436"))

	if k.lod == 2:
		# 망치머리 콘크리트 권양 타워
		k.paint(M.C_CONCRETE, 0.85, 0.0, 0.48)
		k.box(Vector3(7.6, 22.0, 7.6), Vector3(10.5, 11.14, 9.5), 0.0)
		k.box(Vector3(12.2, 6.8, 9.4), Vector3(10.5, 25.4, 9.5), 0.0)
		# 철도 상부 쌍둥이 사일로
		M.silo(k, Vector3(-14.0, 5.2, -9.0), 3.6, 12.5, M.C_CONCRETE_DARK, false)
		M.silo(k, Vector3(-14.0, 5.2, 0.5), 3.6, 12.5, M.C_CONCRETE_DARK, false)
		# 선탄동 + 굴뚝 + 석탄 더미
		M.gabled_hall(k, Vector3(9.0, 0.14, -10.5), 11.5, 8.2, 2.8, 15.0, Color("#4e545b"), M.C_RUST, false, PI * 0.5, false)
		M.chimney(k, Vector3(-2.5, 0.14, 18.0), 1.35, 0.7, 21.0, true, false)
		M.cargo_pile(k, Vector3(-12.5, 0.14, 14.5), Vector2(13.0, 10.5), 5.2, M.C_COAL, 61, false)
		return

	M.ground_patch(k, Vector3(-12.5, 0.0, 14.5), Vector2(17.0, 14.0), Color("#25262a"), 0.96)
	M.ground_patch(k, Vector3(-14.0, 0.0, -7.5), Vector2(10.5, 31.0), M.C_GRAVEL, 0.94)
	# 남북 인입선은 사일로 2기를 통과한 뒤 석탄 벙커 앞(Z=+6.8)에서 차막이로 마감
	M.rail_spur(k, Vector3(-14.0, 0.14, -22.5), Vector3(-14.0, 0.14, 6.8))
	k.paint(M.C_SAFETY_R, 0.5, 0.3, 0.35)
	k.box(Vector3(2.4, 1.0, 0.45), Vector3(-14.0, 0.65, 6.8), 0.02)

	# 1. 콘크리트 쾨페(Koepe) 망치머리 수갱 권양 타워 (X=+10.5, Z=+9.5, 총 높이 29.2m)
	var kt := Vector3(10.5, 0.14, 9.5)
	# 하부 갱구 홀 + 테이퍼드 콘크리트 기둥
	k.paint(M.C_CONCRETE_DARK, 0.88, 0.0, 0.52)
	k.box(Vector3(11.4, 4.8, 11.4), kt + Vector3(0.0, 2.4, 0.0), 0.04)
	k.paint(Color("#7c8082"), 0.84, 0.0, 0.48)
	k.box(Vector3(7.6, 17.5, 7.6), kt + Vector3(0.0, 13.5, 0.0), 0.05)
	# 기둥 모서리 수직 보강 필라스터 + 계단실 세로 채광창
	if k.lod == 0:
		k.paint(M.C_CONCRETE_DARK, 0.86, 0.0, 0.5)
		for sx: float in [-3.8, 3.8]:
			for sz: float in [-3.8, 3.8]:
				k.box(Vector3(0.75, 17.5, 0.75), kt + Vector3(sx, 13.5, sz), 0.02)
		for wy: float in [8.5, 13.0, 17.5]:
			M.window_recess_z(k, -1.0, kt.x, kt.y + wy, kt.z - 3.8, 2.2, 2.0, true)
			M.window_recess_z(k, 1.0, kt.x, kt.y + wy, kt.z + 3.8, 2.2, 2.0, true)
	# 상부 T자 돌출 권양기 기계실(Hammerhead Machine Room)
	k.paint(Color("#8e9396"), 0.78, 0.06, 0.42)
	k.box(Vector3(12.6, 6.6, 9.6), kt + Vector3(0.0, 25.3, 0.0), 0.06)
	# 기계실 하부 경사 받침 브래킷 4쌍
	k.paint(M.C_CONCRETE_DARK, 0.85, 0.0, 0.48)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-3.2, 3.2]:
			k.tube([kt + Vector3(sx * 3.8, 19.6, sz), kt + Vector3(sx * 5.6, 22.1, sz)], 0.34, 6)
	# 기계실 회사 색 띠 + 4면 고층 전망 창문 + 옥상 환기동 + 항공장애등
	k.livery(1, 0.38, 0.12, 0.25)
	k.box(Vector3(12.8, 0.9, 9.8), kt + Vector3(0.0, 22.7, 0.0), 0.01)
	M.window_recess_z(k, -1.0, kt.x, kt.y + 25.8, kt.z - 4.8, 9.4, 2.2, true)
	M.window_recess_z(k, 1.0, kt.x, kt.y + 25.8, kt.z + 4.8, 9.4, 2.2, true)
	if k.lod == 0:
		M.window_recess_x(k, -1.0, kt.x - 6.3, kt.y + 25.8, kt.z, 6.2, 2.2, true)
		M.window_recess_x(k, 1.0, kt.x + 6.3, kt.y + 25.8, kt.z, 6.2, 2.2, true)
	k.paint(M.C_STEEL_DARK, 0.56, 0.45, 0.38)
	k.box(Vector3(6.4, 1.5, 4.8), kt + Vector3(0.0, 29.3, 0.0), 0.03)
	k.iron()
	k.cyl(0.08, 2.2, kt + Vector3(0.0, 31.0, 0.0), "y", 6)
	k.glow(Color("#ff2820"), 0.95, true)
	k.ball(0.22, kt + Vector3(0.0, 32.15, 0.0), 8)
	# 수갱 옆 광부 갱입동(접근 계단 + 승강실)
	M.gabled_hall(k, Vector3(17.8, 0.14, 9.5), 6.2, 5.2, 1.8, 12.5, M.C_BRICK, Color("#3a3e44"), false, 0.0, true)

	# 2. 좌측 남북 철도 관통형 대형 석탄 적하 사일로 2기(X=-14.0, Z=-9.0 / +0.5)
	for sz: float in [-9.0, 0.5]:
		var sp := Vector3(-14.0, 0.14, sz)
		# 하부 철도 통과 콘크리트 포털 기둥(열차 폭 3.8m, 높이 5.6m 여유)
		k.paint(M.C_CONCRETE_DARK, 0.86, 0.0, 0.5)
		for sx: float in [-3.1, 3.1]:
			for dz: float in [-2.6, 2.6]:
				k.box(Vector3(1.15, 5.8, 1.15), sp + Vector3(sx, 2.9, dz), 0.03)
		k.box(Vector3(7.6, 1.2, 7.6), sp + Vector3(0.0, 6.2, 0.0), 0.04)
		# 하부 원뿔 적하 슈트
		k.paint(M.C_RUST, 0.62, 0.45, 0.5)
		k.lathe([[4.5, 0.95], [5.8, 2.4]], sp, "y", 10)
		# 상부 원통 사일로 본체
		M.silo(k, sp + Vector3(0.0, 6.6, 0.0), 3.45, 11.4, Color("#6e7378"), false)
	# 두 사일로 상단 연결 헤드하우스 갤러리
	k.paint(M.C_STEEL_WALL, 0.55, 0.4, 0.38)
	k.box(Vector3(4.6, 3.2, 14.5), Vector3(-14.0, 20.4, -4.25), 0.04)
	k.livery(1, 0.38, 0.15, 0.25)
	k.box(Vector3(4.8, 0.65, 14.7), Vector3(-14.0, 21.3, -4.25), 0.01)
	M.window_recess_x(k, 1.0, -11.7, 20.5, -4.25, 10.0, 1.2, true)

	# 3. 우측 전면 2단 계단식 선탄장(Coal Preparation Hall, X=+9.0, Z=-10.5)
	M.gabled_hall(k, Vector3(9.0, 0.14, -10.5), 11.6, 8.2, 2.8, 16.0, Color("#4a5159"), M.C_RUST, true, PI * 0.5, true)
	# 선탄장 상부 2층 스크린 타워
	k.paint(Color("#5b636c"), 0.62, 0.38, 0.42)
	k.box(Vector3(7.4, 5.0, 7.0), Vector3(5.2, 12.6, -10.5), 0.04)
	M.window_recess_z(k, -1.0, 5.2, 13.0, -14.0, 4.8, 1.5, true)
	M.industrial_door_z(k, Vector3(12.2, 0.14, -16.3), -1.0, 4.2, 4.2)

	# 4. 대각선 덮개 컨베이어 3줄(수갱 -> 선탄장 -> 철도 사일로 + 야적장 투입)
	M.conveyor(k, kt + Vector3(-2.5, 4.5, -5.2), Vector3(5.2, 13.4, -7.4), 1.8, true, 2)
	M.conveyor(k, Vector3(2.2, 11.8, -10.5), Vector3(-11.8, 20.2, -5.0), 1.8, true, 2)
	M.conveyor(k, Vector3(-14.0, 7.5, 3.8), Vector3(-11.0, 6.4, 13.5), 1.4, false, 1)

	# 5. 좌측 후방 대형 석탄 야적장 + 보일러실 + 벽돌 굴뚝(21m)
	M.cargo_pile(k, Vector3(-12.5, 0.14, 15.0), Vector2(12.5, 9.8), 5.2, M.C_COAL, 61, true)
	M.cargo_pile(k, Vector3(-2.0, 0.14, 8.2), Vector2(7.0, 6.5), 3.4, M.C_COAL, 67, false)
	k.paint(M.C_BRICK_DARK, 0.84, 0.0, 0.48)
	k.box(Vector3(6.8, 4.8, 6.8), Vector3(-2.5, 2.54, 14.0), 0.03)
	M.window_recess_z(k, -1.0, -2.5, 3.0, 10.6, 3.8, 1.4, true)
	M.chimney(k, Vector3(-2.5, 0.14, 18.0), 1.38, 0.70, 21.0, true, false)
	k.paint(M.C_STEEL_DARK, 0.56, 0.55, 0.45)
	M.smooth_pipe(k, [Vector3(-2.5, 3.8, 16.5), Vector3(-2.5, 3.8, 18.0)], 0.52, 0.5, 8)

	M.fence_perimeter(k, 24.0, 24.0, 6.5, 2.0)
	_lamps_4(k, 21.0, 10.5)


# ==============================================================================
# 3. 철 광산 둘째 모습 (ind_iron_mine_b) — 48m x 48m
# A(좌측 노천광 + 우측 선별동·사일로)와 달리:
#   - 우측~우후방 L자형 4단 적철광 계단식 채굴 절개지 + 진입 램프 + 채굴 쇼벨
#   - 좌측 전면 초대형 원형 광석 농축조(Thickener Basin, 지름 13.6m)와 회전 브리지
#   - 좌측 후방 계단식 펠릿 소성동 + 쌍둥이 적백 굴뚝 + 전면 철도 직결 적하 호퍼
# ==============================================================================
static func _iron_mine_b(k: MeshKit) -> void:
	M.base_pad(k, 48.0, 48.0, Color("#6b4a3a"), Color("#4f382d"))

	if k.lod == 2:
		k.paint(Color("#8d442b"), 0.9, 0.0, 0.35)
		k.box(Vector3(20.0, 3.0, 24.0), Vector3(13.0, 1.6, 9.0), 0.0)
		k.box(Vector3(14.0, 6.0, 18.0), Vector3(16.0, 3.1, 12.0), 0.0)
		k.box(Vector3(8.5, 8.8, 12.0), Vector3(18.8, 4.5, 15.0), 0.0)
		_clarifier_basin(k, Vector3(-12.5, 0.14, -8.5), 6.6, 2.6, Color("#6e3824"))
		M.gabled_hall(k, Vector3(-11.0, 0.14, 8.5), 11.2, 8.6, 2.8, 16.0, Color("#734232"), M.C_STEEL_DARK, false, PI * 0.5, false)
		M.chimney(k, Vector3(-16.5, 0.14, 19.2), 1.35, 0.7, 23.0, false, true)
		M.chimney(k, Vector3(-11.0, 0.14, 19.2), 1.1, 0.6, 19.5, false, true)
		return

	M.ground_patch(k, Vector3(0.0, 0.0, -17.5), Vector2(44.0, 9.5), M.C_GRAVEL, 0.94)
	M.rail_spur(k, Vector3(-22.5, 0.14, -19.5), Vector3(22.5, 0.14, -19.5))

	# 1. 우측 후방 4단 계단식 적철광 노천 채굴지(테라스 벤치 + 램프 + 채굴 파워 쇼벨)
	var benches: Array = [
		[Vector3(12.5, 1.35, 9.0), Vector3(21.5, 2.5, 25.0), Color("#7a3c28")],
		[Vector3(15.2, 3.75, 11.8), Vector3(16.0, 2.5, 19.5), Color("#924830")],
		[Vector3(17.8, 6.15, 14.4), Vector3(10.8, 2.5, 14.2), Color("#6a3322")],
		[Vector3(19.8, 8.45, 16.8), Vector3(6.8, 2.3, 9.4), Color("#85402b")],
	]
	for tr: Array in benches:
		k.paint(tr[2], 0.92, 0.05, 0.35)
		k.box(tr[1], tr[0], 0.08)
	# 중앙으로 내려오는 광산 램프
	k.paint(Color("#5d4436"), 0.94, 0.0, 0.4)
	k.at(Vector3(1.5, 1.35, 2.5), Vector3(0.0, 0.0, -0.32))
	k.box(Vector3(8.0, 0.45, 5.2), Vector3.ZERO, 0.02)
	k.home()
	# 테라스 위 굴착기(LOD 0 전용 세밀 부품)
	if k.lod == 0:
		B._excavator(k, Vector3(11.0, 2.62, 2.5), -0.9)

	# 2. 좌측 전면 초대형 원형 광석 농축조(Thickener Basin, X=-12.5, Z=-8.5, 지름 13.4m)
	_clarifier_basin(k, Vector3(-12.5, 0.14, -8.5), 6.7, 2.8, Color("#733b24"), -0.55)
	# 농축조와 소성동을 잇는 슬러리 배관 랙
	M.pipe_rack(k, Vector3(-12.5, 0.14, -1.6), Vector3(-12.5, 0.14, 3.0), 4.2, 3, [M.C_RUST, M.C_GALV, M.C_SAFETY_Y])

	# 3. 좌측 후방 2단 계단식 펠릿·소결 공장동(Pelletizing Plant, X=-11.0, Z=+8.5)
	M.gabled_hall(k, Vector3(-11.0, 0.14, 8.5), 11.4, 8.6, 2.8, 16.4, Color("#764130"), Color("#40464d"), true, PI * 0.5, true)
	k.livery(1, 0.38, 0.15, 0.28)
	k.box(Vector3(16.6, 0.85, 0.14), Vector3(-11.0, 7.6, 2.72), 0.01)
	# 소성동 상부 고온 로 타워 + 적열 문
	k.paint(M.C_STEEL_DARK, 0.6, 0.5, 0.45)
	k.box(Vector3(6.8, 5.0, 6.6), Vector3(-6.8, 13.4, 8.5), 0.04)
	M.window_recess_z(k, -1.0, -6.8, 13.8, 5.2, 4.2, 1.5, true)
	M.industrial_door_z(k, Vector3(-5.8, 0.14, 2.8), -1.0, 4.0, 4.2, Color("#ff621c"))
	# 쌍둥이 적백 소결 배기 굴뚝(건물 뒤편 Z=+19.2에 독립 배치하여 지붕 관통 없음)
	M.chimney(k, Vector3(-16.5, 0.14, 19.2), 1.38, 0.72, 23.0, false, true)
	M.chimney(k, Vector3(-11.0, 0.14, 19.2), 1.12, 0.60, 19.5, false, true)
	k.paint(M.C_STEEL_DARK, 0.56, 0.55, 0.45)
	M.smooth_pipe(k, [Vector3(-16.5, 6.6, 14.2), Vector3(-16.5, 6.6, 19.2)], 0.62, 0.7, 8)
	M.smooth_pipe(k, [Vector3(-11.0, 6.2, 14.2), Vector3(-11.0, 6.2, 19.2)], 0.52, 0.6, 8)

	# 4. 우측 중앙 1차 파쇄기 + 적철광 원료 더미 + 전면 철도 직결 사각 적하 벙커
	var cr := Vector3(5.8, 0.14, -7.2)
	k.paint(M.C_CONCRETE, 0.86, 0.0, 0.48)
	k.box(Vector3(6.8, 5.6, 6.8), cr + Vector3(0.0, 2.8, 0.0), 0.04)
	k.paint(M.C_RUST, 0.62, 0.42, 0.5)
	k.lathe([[5.4, 1.4], [7.8, 3.1]], cr, "y", 10)
	M.cargo_pile(k, Vector3(16.2, 0.14, -10.2), Vector2(9.2, 8.6), 4.6, M.C_IRON_ORE, 71, true)
	# 철도 위 사각 콘크리트·철골 적하 포털(X=+6.5, Z=-19.5)
	var ld := Vector3(6.5, 0.14, -19.5)
	k.paint(M.C_STEEL_DARK, 0.55, 0.6, 0.45)
	for sx: float in [-3.4, 3.4]:
		for sz: float in [-2.2, 2.2]:
			k.box(Vector3(0.55, 6.8, 0.55), ld + Vector3(sx, 3.4, sz), 0.02)
	k.paint(Color("#7c4432"), 0.65, 0.35, 0.45)
	k.box(Vector3(8.2, 4.4, 5.6), ld + Vector3(0.0, 8.8, 0.0), 0.04)
	k.paint(M.C_RUST, 0.62, 0.45, 0.5)
	for dx: float in [-1.8, 1.8]:
		k.lathe([[5.0, 0.75], [6.6, 1.6]], ld + Vector3(dx, 0.0, 0.0), "y", 8)
	# 교차 없는 경사 덮개 컨베이어 2줄(파쇄기 -> 소성동 우측 상부, 소성동 전면 -> 철도 벙커 좌측)
	M.conveyor(k, cr + Vector3(-2.6, 4.2, 2.6), Vector3(-3.8, 13.6, 7.2), 1.7, true, 2)
	M.conveyor(k, Vector3(-3.6, 7.2, 2.8), ld + Vector3(-3.4, 9.4, 1.8), 1.7, true, 2)

	M.fence_perimeter(k, 24.0, 24.0, 6.5, 2.0)
	M.lamp_post(k, Vector3(-21.0, 0.14, -21.0), 10.0, PI * 0.25)
	M.lamp_post(k, Vector3(21.0, 0.14, -21.0), 10.0, -PI * 0.25)
	M.lamp_post(k, Vector3(-21.0, 0.14, 21.0), 10.0, PI * 0.75)
	M.lamp_post(k, Vector3(-2.0, 0.14, 21.0), 10.0, -PI * 0.85)


# ==============================================================================
# 4. 벌목장 둘째 모습 (ind_forest_camp_b) — 48m x 48m
# A(좌후 제재소 + 우전 갠트리 크레인 통나무 야적)와 달리:
#   - 좌측 전면 통나무 부유 연못(Log Pond) + 물에서 통나무를 끌어올리는 잭래더 컨베이어
#   - 우측 후방 L자 목조 제재소(높은 채광 모니터 지붕) + 좌후 원뿔형 톱밥 소각로(Wigwam Burner, 15.5m)
#   - 우측 전면 3연동 목재 건조 가마(Kiln Dryers) + 건조 각재 야적장 + 침엽수 군락
# ==============================================================================
static func _forest_camp_b(k: MeshKit) -> void:
	M.base_pad(k, 48.0, 48.0, Color("#675843"), Color("#4b3e2d"))

	if k.lod == 2:
		# 통나무 연못
		k.paint(Color("#2a4a52"), 0.14, 0.0, 0.1)
		k.box(Vector3(18.0, 0.2, 16.0), Vector3(-11.5, 0.24, -10.5), 0.0)
		# L자 제재소 + 원뿔형 톱밥 소각로 + 건조 가마 + 굴뚝 + 나무
		M.gabled_hall(k, Vector3(11.0, 0.14, 8.0), 12.0, 6.0, 3.6, 22.0, Color("#7d5432"), Color("#394b3a"), false, 0.0, false)
		M.gabled_hall(k, Vector3(-1.5, 0.14, 15.0), 9.0, 5.2, 2.8, 12.0, Color("#744e2e"), Color("#394b3a"), false, PI * 0.5, false)
		k.paint(M.C_STEEL_DARK, 0.65, 0.45, 0.5)
		k.cone(4.6, 1.4, 14.5, Vector3(-15.5, 7.4, 13.5), "y", 14)
		k.paint(M.C_GALV, 0.55, 0.45, 0.35)
		k.box(Vector3(15.0, 4.6, 9.5), Vector3(13.5, 2.44, -12.5), 0.0)
		M.chimney(k, Vector3(18.5, 0.14, 15.5), 1.15, 0.6, 19.0, true, false)
		for p: Vector3 in [Vector3(-20.0, 0.14, 20.0), Vector3(-20.5, 0.14, 4.5), Vector3(20.5, 0.14, 20.5)]:
			M.tree_pine(k, p, 10.5)
		return

	M.ground_patch(k, Vector3(11.0, 0.0, -11.0), Vector2(21.0, 19.0), M.C_CONCRETE, 0.88)
	M.ground_patch(k, Vector3(-13.0, 0.0, 11.0), Vector2(18.0, 20.0), M.C_GRAVEL, 0.94)

	# 1. 좌측 전면 통나무 연못(Log Pond, X=-11.5, Z=-10.5, 18m x 16m) + 부유 통나무 + 잭래더
	var lp := Vector3(-11.5, 0.14, -10.5)
	k.paint(M.C_CONCRETE_DARK, 0.86, 0.0, 0.48)
	for sz: float in [-8.2, 8.2]:
		k.box(Vector3(18.8, 0.75, 0.55), lp + Vector3(0.0, 0.38, sz), 0.02)
	for sx: float in [-9.2, 9.2]:
		k.box(Vector3(0.55, 0.75, 16.0), lp + Vector3(sx, 0.38, 0.0), 0.02)
	k.paint(Color("#264952"), 0.08, 0.04, 0.08)
	k.box(Vector3(17.9, 0.08, 15.9), lp + Vector3(0.0, 0.44, 0.0), 0.0)
	# 연못 위 부유 원목 무리(연못 안쪽 여유 확보)
	var rng := RandomNumberGenerator.new()
	rng.seed = 83
	var n_logs: int = 12 if k.lod == 0 else 4
	for i: int in range(n_logs):
		var lx: float = lp.x - 5.2 + float(i % 3) * 5.2 + rng.randf_range(-0.4, 0.4)
		var lz: float = lp.z - 5.2 + float(i / 3) * 3.5 + rng.randf_range(-0.35, 0.35)
		var lyaw: float = rng.randf_range(-0.22, 0.22)
		var keep: Transform3D = k.xf
		k.xf = k.xf * Transform3D(Basis(Vector3.UP, lyaw), Vector3(lx, 0.52, lz))
		k.wood(Color("#5c3d24") if i % 2 == 0 else Color("#6e4c2e"))
		k.cyl(0.36, rng.randf_range(3.8, 4.8), Vector3.ZERO, "x", 8 if k.lod == 0 else 5)
		k.xf = keep
	# 연못에서 제재소 측면 투입구로 통나무를 끌어올리는 경사 잭래더(Jackladder) 컨베이어
	M.conveyor(k, lp + Vector3(6.6, 0.45, 5.4), Vector3(5.6, 3.6, 3.8), 1.8, false, 1)

	# 2. 우측 후방 L자 목조 제재소(주 제재동 X=+11, Z=+8 + 연결 대패동 X=-1.5, Z=+15)
	M.gabled_hall(k, Vector3(11.0, 0.14, 8.0), 12.2, 6.2, 3.6, 22.0, Color("#7e5533"), Color("#374a38"), true, 0.0, true)
	M.gabled_hall(k, Vector3(-1.5, 0.14, 15.0), 9.2, 5.2, 2.8, 12.6, Color("#744d2e"), Color("#374a38"), false, PI * 0.5, true)
	k.livery(1, 0.42, 0.06, 0.28)
	k.box(Vector3(12.4, 0.65, 0.14), Vector3(11.0, 5.4, -3.08), 0.01)
	M.industrial_door_z(k, Vector3(11.0, 0.14, -3.0), -1.0, 4.6, 4.4, Color("#ffbe62"))
	M.industrial_door_z(k, Vector3(-1.5, 0.14, 10.4), -1.0, 4.0, 3.8)
	# 보일러 굴뚝(우측 뒤 처마 바깥으로 이격 배치)
	M.chimney(k, Vector3(19.6, 0.14, 14.0), 1.18, 0.60, 19.0, true, false)
	k.paint(M.C_STEEL_DARK, 0.55, 0.55, 0.45)
	M.smooth_pipe(k, [Vector3(17.1, 4.6, 14.0), Vector3(19.6, 4.6, 14.0)], 0.45, 0.4, 8)

	# 3. 좌측 후방 원뿔형 톱밥 소각로(Wigwam / Teepee Burner, X=-15.5, Z=+13.5, 높이 15.5m)
	var wb := Vector3(-15.5, 0.14, 13.5)
	k.paint(M.C_CONCRETE_DARK, 0.88, 0.0, 0.5)
	k.cyl(4.9, 1.0, wb + Vector3(0.0, 0.5, 0.0), "y", 20 if k.lod == 0 else 10)
	k.paint(Color("#474d52"), 0.66, 0.52, 0.58)
	k.lathe([[1.0, 4.65], [13.2, 1.55], [14.2, 1.55], [15.4, 0.55]], wb, "y", 20 if k.lod == 0 else 10, 0.55)
	# 소각로 외벽 수직 강철 보강 리브 + 하부 불씨 통풍문
	if k.lod == 0:
		k.iron()
		for i: int in range(10):
			var a: float = TAU * float(i) / 10.0
			k.tube([wb + Vector3(cos(a) * 4.68, 1.0, sin(a) * 4.68), wb + Vector3(cos(a) * 1.58, 13.2, sin(a) * 1.58)], 0.07, 5)
	k.glow(Color("#ff6e1c"), 0.85, false)
	k.box(Vector3(1.6, 1.8, 0.25), wb + Vector3(0.0, 1.9, -4.52), 0.0)
	# 제재소에서 소각로로 이어지는 고가 톱밥 집진 덕트 + 사이클론(지상 철골 지지각 포함)
	var cyc: Vector3 = wb + Vector3(5.6, 0.0, -2.5)
	k.paint(M.C_STEEL_DARK, 0.55, 0.55, 0.42)
	for sx: float in [-1.1, 1.1]:
		for sz: float in [-1.1, 1.1]:
			k.box(Vector3(0.18, 7.6, 0.18), cyc + Vector3(sx, 3.8, sz), 0.0)
	k.box(Vector3(2.4, 0.22, 2.4), cyc + Vector3(0.0, 5.2, 0.0), 0.0)
	k.paint(M.C_GALV, 0.42, 0.72, 0.28)
	k.lathe([[5.2, 0.36], [7.2, 1.25], [9.5, 1.25], [10.1, 0.5]], cyc, "y", 14 if k.lod == 0 else 8)
	M.smooth_pipe(k, [Vector3(-6.0, 6.2, 13.5), cyc + Vector3(0.0, 9.5, 0.0), wb + Vector3(2.8, 11.4, -1.2), wb + Vector3(1.4, 10.2, 0.0)], 0.36, 0.8, 10 if k.lod == 0 else 6)

	# 4. 우측 전면 3연동 목재 건조 가마(Lumber Drying Kilns, X=+13.5, Z=-12.5) + 각재 번들 야적
	var kp := Vector3(13.5, 0.14, -12.5)
	k.paint(Color("#9aa2a8"), 0.52, 0.5, 0.32)
	k.box(Vector3(14.8, 4.4, 8.8), kp + Vector3(0.0, 2.2, 0.0), 0.04)
	k.paint(M.C_STEEL_DARK, 0.56, 0.45, 0.38)
	k.box(Vector3(15.2, 0.35, 9.2), kp + Vector3(0.0, 4.55, 0.0), 0.02)
	for dx: float in [-4.6, 0.0, 4.6]:
		M.industrial_door_z(k, kp + Vector3(dx, 0.0, -4.4), -1.0, 3.6, 3.5)
		if k.lod == 0:
			k.paint(M.C_GALV, 0.45, 0.65, 0.28)
			k.cyl(0.45, 1.3, kp + Vector3(dx, 5.2, 1.2), "y", 10)
			k.cone(0.68, 0.12, 0.42, kp + Vector3(dx, 6.0, 1.2), "y", 10)
	# 건조 완료 각재 번들 야적(전면 중앙-우측)
	for i: int in range(6 if k.lod == 0 else 2):
		var bx: float = 2.5 + float(i % 3) * 3.8
		var bz: float = -19.2 + float(i / 3) * 3.4
		k.wood(M.C_WOOD_DARK)
		k.box(Vector3(3.1, 0.2, 2.4), Vector3(bx, 0.24, bz), 0.0)
		k.paint(M.C_WOOD_LIGHT, 0.72, 0.0, 0.16)
		k.box(Vector3(2.9, 1.35, 2.2), Vector3(bx, 1.0, bz), 0.02)
		if k.lod == 0 and i % 2 == 0:
			k.paint(M.C_WOOD_LIGHT.lightened(0.08), 0.72, 0.0, 0.14)
			k.box(Vector3(2.6, 1.15, 2.0), Vector3(bx, 2.26, bz), 0.02)

	# 침엽수 군락(코너 조명탑과 겹치지 않게 배치) + 목재 울타리 + 조명탑
	var pine_spots: Array = [
		[Vector3(-21.0, 0.14, 17.5), 11.2], [Vector3(-17.6, 0.14, 21.0), 8.6],
		[Vector3(-21.2, 0.14, 4.5), 9.8], [Vector3(-17.5, 0.14, -20.8), 8.8],
		[Vector3(20.6, 0.14, 20.4), 10.6], [Vector3(21.2, 0.14, -2.0), 8.4],
	]
	for idx: int in range(pine_spots.size() if k.lod == 0 else 3):
		M.tree_pine(k, pine_spots[idx][0], pine_spots[idx][1])
	M.fence_perimeter(k, 24.0, 24.0, 6.0, 1.7, M.C_WOOD_DARK, true)
	M.lamp_post(k, Vector3(-21.2, 0.14, -21.2), 9.5, PI * 0.25)
	M.lamp_post(k, Vector3(21.2, 0.14, -21.2), 9.5, -PI * 0.25)
	M.lamp_post(k, Vector3(-21.2, 0.14, 21.2), 9.5, PI * 0.75)
	M.lamp_post(k, Vector3(14.5, 0.14, 21.2), 9.5, PI)


# ==============================================================================
# 5. 잡화 공장 둘째 모습 (ind_goods_factory_b) — 48m x 48m
# A(단일 톱날 적벽돌 공장 + 철골 급수탑)와 달리:
#   - L자형 중정 배치: 우측·후방 아치형 배럴 볼트(Barrel Vault) 벽돌·콘크리트 공장동 2개
#   - 중앙 21m 벽돌 시계·승강기 탑(4면 도형 시계판 + 슬레이트 모임지붕 + 첨탑)
#   - 우측 전면 벽돌 받침 원통 급수탑 + 좌측 전면 하역 도크·트레일러·좌후 벽돌 굴뚝(24m)
# ==============================================================================
static func _goods_factory_b(k: MeshKit) -> void:
	M.base_pad(k, 48.0, 48.0, M.C_CONCRETE, M.C_CONCRETE_DARK)

	if k.lod == 2:
		_barrel_hall(k, Vector3(12.0, 0.14, 4.5), 14.0, 6.8, 3.2, 26.0, Color("#b57354"), Color("#434b52"), 0.0, false, false)
		_barrel_hall(k, Vector3(-6.0, 0.14, 14.5), 12.0, 6.2, 2.8, 20.0, Color("#b57354"), Color("#434b52"), PI * 0.5, false, false)
		k.paint(M.C_BRICK, 0.82, 0.0, 0.45)
		k.box(Vector3(6.8, 17.0, 6.8), Vector3(1.5, 8.64, 11.5), 0.0)
		k.cone(4.6, 0.2, 4.4, Vector3(1.5, 19.3, 11.5), "y", 4)
		M.chimney(k, Vector3(-18.0, 0.14, 16.5), 1.4, 0.72, 24.0, true, false)
		k.paint(M.C_BRICK_DARK, 0.82, 0.0, 0.45)
		k.cyl(2.6, 11.0, Vector3(16.5, 5.64, -14.5), "y", 10)
		k.cyl(3.2, 4.2, Vector3(16.5, 13.2, -14.5), "y", 10)
		return

	M.ground_patch(k, Vector3(-8.5, 0.0, -9.5), Vector2(25.0, 24.0), M.C_ASPHALT, 0.9)

	# 1. 우측·후방 L자 아치형 배럴 볼트 공장동 2개
	_barrel_hall(k, Vector3(12.2, 0.14, 4.5), 13.8, 6.8, 3.2, 26.0, Color("#a86448"), Color("#3e464e"), 0.0, true, true)
	_barrel_hall(k, Vector3(-6.0, 0.14, 14.5), 12.0, 6.2, 2.8, 20.0, Color("#a86448"), Color("#3e464e"), PI * 0.5, true, true)
	k.livery(1, 0.38, 0.12, 0.24)
	k.box(Vector3(0.16, 0.8, 26.2), Vector3(5.24, 6.1, 4.5), 0.01)
	k.box(Vector3(20.2, 0.8, 0.16), Vector3(-6.0, 5.5, 8.42), 0.01)

	# 2. 중앙 21.5m 벽돌 시계·승강기 탑(L자 모서리 랜드마크, X=+1.5, Z=+11.5)
	var ct := Vector3(1.5, 0.14, 11.5)
	k.paint(M.C_BRICK, 0.82, 0.0, 0.44)
	k.box(Vector3(6.8, 16.8, 6.8), ct + Vector3(0.0, 8.4, 0.0), 0.04)
	# 석재 모서리 꿴돌(Quoin) + 수평 석조 코니스 띠
	k.paint(Color("#d2c7b4"), 0.78, 0.0, 0.32)
	k.box(Vector3(7.3, 0.55, 7.3), ct + Vector3(0.0, 12.6, 0.0), 0.02)
	k.box(Vector3(7.5, 0.65, 7.5), ct + Vector3(0.0, 16.7, 0.0), 0.02)
	# 4면 도형 시계판(발광 원판 + 시침/분침 도형, 글자 없음)
	for s: Array in [[Vector3(0, 0, -3.45), Vector3(0, 0, 0)], [Vector3(0, 0, 3.45), Vector3(0, PI, 0)], [Vector3(-3.45, 0, 0), Vector3(0, PI * 0.5, 0)], [Vector3(3.45, 0, 0), Vector3(0, -PI * 0.5, 0)]]:
		var keep: Transform3D = k.xf
		k.xf = k.xf * Transform3D(Basis.from_euler(s[1]), ct + Vector3(0.0, 14.6, 0.0) + s[0])
		k.paint(Color("#363b40"), 0.45, 0.5, 0.3)
		k.cyl(1.42, 0.14, Vector3.ZERO, "z", 16 if k.lod == 0 else 10)
		k.glow(Color("#fff2c8"), 0.75, true)
		k.cyl(1.22, 0.18, Vector3(0.0, 0.0, -0.02), "z", 16 if k.lod == 0 else 10)
		if k.lod == 0:
			k.iron()
			k.box(Vector3(0.12, 0.95, 0.22), Vector3(0.0, 0.35, -0.06), 0.0)
			k.box(Vector3(0.75, 0.12, 0.22), Vector3(0.28, 0.0, -0.06), 0.0)
		k.xf = keep
	# 탑 슬레이트 피라미드 지붕 + 피뢰침
	k.paint(Color("#3a424a"), 0.62, 0.25, 0.35)
	var rkeep: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.UP, PI * 0.25), ct + Vector3(0.0, 19.1, 0.0))
	k.cone(5.1, 0.18, 4.4, Vector3.ZERO, "y", 4)
	k.xf = rkeep
	k.iron()
	k.cyl(0.07, 2.2, ct + Vector3(0.0, 22.0, 0.0), "y", 6)

	# 3. 후면 공장동 전면 하역 도크 + 캐노피 + 트레일러 2대
	k.paint(M.C_CONCRETE, 0.85, 0.0, 0.45)
	k.box(Vector3(17.5, 1.1, 3.2), Vector3(-6.2, 0.68, 6.9), 0.02)
	for dx: float in [-11.5, -6.2, -1.0]:
		M.industrial_door_z(k, Vector3(dx, 1.15, 8.4), -1.0, 3.6, 3.6)
	k.paint(M.C_STEEL_DARK, 0.55, 0.45, 0.35)
	k.box(Vector3(18.2, 0.24, 3.8), Vector3(-6.2, 5.2, 6.6), 0.02)
	for sx: float in [-14.2, -9.0, -3.5, 2.0]:
		k.tube([Vector3(sx, 1.15, 5.2), Vector3(sx, 5.1, 5.2)], 0.12, 6)
	F.trailer(k, Vector3(-11.5, 0.14, -1.0), 1)
	if k.lod == 0:
		F.trailer(k, Vector3(-6.2, 0.14, -1.0), 2)

	# 4. 우측 전면 벽돌 원통 급수탑(X=+16.5, Z=-14.5) + 좌측 뒤 보일러실·벽돌 굴뚝(24m)
	var wt := Vector3(16.5, 0.14, -14.5)
	k.paint(M.C_BRICK_DARK, 0.84, 0.0, 0.48)
	k.lathe([[0.0, 2.85], [1.2, 2.65], [10.8, 2.45]], wt, "y", 18 if k.lod == 0 else 10, 0.5)
	k.paint(Color("#d2c7b4"), 0.78, 0.0, 0.32)
	k.cyl(2.75, 0.45, wt + Vector3(0.0, 10.9, 0.0), "y", 18 if k.lod == 0 else 10)
	k.paint(Color("#5a6570"), 0.46, 0.55, 0.32)
	k.lathe([[11.1, 2.95], [15.0, 2.95], [16.8, 0.12]], wt, "y", 18 if k.lod == 0 else 10, 0.45)
	k.livery(2, 0.38, 0.1, 0.2)
	k.cyl(3.0, 0.65, wt + Vector3(0.0, 13.0, 0.0), "y", 18 if k.lod == 0 else 10)
	# 좌측 뒤 보일러실 + 24m 벽돌 굴뚝
	k.paint(M.C_BRICK_DARK, 0.85, 0.0, 0.48)
	k.box(Vector3(6.8, 4.8, 6.8), Vector3(-18.0, 2.54, 10.5), 0.03)
	M.chimney(k, Vector3(-18.0, 0.14, 16.5), 1.45, 0.72, 24.0, true, false)
	k.paint(M.C_STEEL_DARK, 0.55, 0.55, 0.45)
	M.smooth_pipe(k, [Vector3(-18.0, 3.8, 13.5), Vector3(-18.0, 3.8, 16.5)], 0.52, 0.5, 8)

	# 5. 좌측 전면 화물 팔레트 적치 + 출하 검수실(파라펫 지붕 마감 + 측면 창)
	k.paint(Color("#cec4b0"), 0.76, 0.0, 0.3)
	k.box(Vector3(6.6, 3.8, 5.2), Vector3(-17.0, 2.04, -15.5), 0.03)
	k.paint(M.C_STEEL_DARK, 0.6, 0.35, 0.35)
	k.box(Vector3(7.0, 0.32, 5.6), Vector3(-17.0, 4.05, -15.5), 0.02)
	M.window_recess_z(k, -1.0, -17.0, 2.4, -18.1, 4.4, 1.4, true)
	M.window_recess_x(k, 1.0, -13.7, 2.4, -15.5, 3.2, 1.4, true)
	var cols: Array = [M.C_WOOD_LIGHT, Color("#3e6685"), Color("#b86b3a"), Color("#788c52")]
	for i: int in range(6 if k.lod == 0 else 2):
		var cx: float = -19.2 + float(i % 2) * 3.0
		var cz: float = -4.5 - float(i / 2) * 3.2
		k.wood(M.C_WOOD_DARK)
		k.box(Vector3(2.2, 0.2, 2.2), Vector3(cx, 0.24, cz), 0.0)
		k.paint(cols[i % cols.size()], 0.72, 0.05, 0.24)
		k.box(Vector3(1.85, 1.4, 1.85), Vector3(cx, 1.04, cz), 0.02)

	M.fence_perimeter(k, 24.0, 24.0, 7.0, 2.0)
	_lamps_4(k, 21.0, 9.5)


# ==============================================================================
# 6. 농장 둘째 모습 (ind_farm_b) — 48m x 48m
# A(전면 평야 밭 + 후면 붉은 헛간 + 풍차)와 달리:
#   - 좌측 3연동 유리 온실 단지(야간 생장등 발광) + 좌후 활엽수 과수원(6그루)
#   - 중앙 후방 17.5m 전통 목조 곡물 엘리베이터 타워 + 경사 곡물 스크루관 + 금속 호퍼 사일로
#   - 우측 전면 흰 농가 주택 + 황금 밀밭 + 우후 농기계 창고 + 트랙터·건초
# ==============================================================================
static func _farm_b(k: MeshKit) -> void:
	M.base_pad(k, 48.0, 48.0, Color("#6b7e44"), Color("#52612d"))
	# 우측 전면 황금 밀밭 + 중앙 앞 자갈 농장 마당
	B.field(k, Vector3(11.0, 0.0, -14.5), Vector2(21.0, 16.0), Color("#6b5136"), Color("#d4ac48"), 1.05, 0.72)
	M.ground_patch(k, Vector3(5.5, 0.0, 5.5), Vector2(26.0, 20.0), Color("#8a7757"), 0.95)
	M.ground_patch(k, Vector3(-13.0, 0.0, -5.0), Vector2(20.0, 25.0), Color("#7a7262"), 0.92)

	# 1. 좌측 3연동 유리 온실 단지(X=-19.0, -13.0, -7.0, Z=-5.0)
	for gx: float in [-18.5, -13.0, -7.5]:
		_greenhouse(k, Vector3(gx, 0.14, -5.0), 4.6, 2.3, 1.45, 22.0, 0.0)

	# 2. 중앙 후방 17.5m 전통 목조 곡물 엘리베이터 타워(X=+5.0, Z=+14.5)
	var ge := Vector3(5.0, 0.14, 14.5)
	k.paint(Color("#a63c2c"), 0.82, 0.0, 0.42)
	k.box(Vector3(7.6, 12.6, 7.6), ge + Vector3(0.0, 6.3, 0.0), 0.04)
	k.paint(Color("#52585e"), 0.65, 0.25, 0.35)
	k.at(ge)
	k.extrude([Vector2(-4.1, 12.5), Vector2(4.1, 12.5), Vector2(2.2, 14.8), Vector2(-2.2, 14.8)], -4.0, 4.0, 0.35)
	k.home()
	# 최상단 헤드하우스 큐폴라
	k.paint(Color("#b24332"), 0.8, 0.0, 0.38)
	k.box(Vector3(4.2, 2.4, 4.4), ge + Vector3(0.0, 15.9, 0.0), 0.03)
	k.paint(Color("#52585e"), 0.62, 0.28, 0.35)
	k.at(ge)
	k.extrude([Vector2(-2.4, 17.0), Vector2(2.4, 17.0), Vector2(0.0, 18.2)], -2.4, 2.4, 0.3)
	k.home()
	# 옆 금속 곡물 호퍼 사일로 + 경사 오거 파이프
	M.silo(k, Vector3(-1.5, 0.14, 15.5), 2.2, 9.5, Color("#c8cfd4"), false)
	if k.lod < 2:
		k.paint(Color("#c4cbd0"), 0.42, 0.72, 0.25)
		k.tube([Vector3(-1.5, 10.6, 15.5), ge + Vector3(-1.6, 16.0, 0.0)], 0.22, 8)
		k.paint(Color("#ece6d8"), 0.75, 0.0, 0.25)
		M.window_recess_z(k, -1.0, ge.x, ge.y + 15.9, ge.z - 2.2, 2.4, 1.1, true)
		M.industrial_door_z(k, ge + Vector3(0.0, 0.0, -3.8), -1.0, 3.4, 3.6)

	# 3. 우측 후방 농기계 창고 + 우측 중앙 흰 농가 주택
	M.gabled_hall(k, Vector3(15.5, 0.14, 14.0), 9.6, 4.2, 2.4, 12.0, Color("#856644"), Color("#4b5548"), false, PI * 0.5, true)
	M.gabled_hall(k, Vector3(16.5, 0.14, -1.0), 7.6, 3.8, 2.4, 9.8, Color("#ede8da"), Color("#8e392d"), false, 0.0, true)
	k.paint(M.C_BRICK, 0.82, 0.0, 0.4)
	k.box(Vector3(0.85, 3.0, 0.85), Vector3(17.8, 6.4, 1.2), 0.02)

	# 4. 좌측 후방 활엽수 과수원(6그루)
	var orchard: Array = [
		Vector3(-19.0, 0.14, 12.0), Vector3(-13.5, 0.14, 12.0), Vector3(-8.0, 0.14, 12.0),
		Vector3(-19.0, 0.14, 18.0), Vector3(-13.5, 0.14, 18.0), Vector3(-8.0, 0.14, 18.0),
	]
	for idx: int in range(orchard.size() if k.lod == 0 else (4 if k.lod == 1 else 2)):
		_orchard_tree(k, orchard[idx], 1.1 + 0.12 * float(idx % 2), Color("#467834") if idx % 2 == 0 else Color("#55883a"))

	if k.lod >= 2:
		return
	# 마당 건초 더미 + 트랙터 + 목재 울타리
	for i: int in range(6 if k.lod == 0 else 2):
		B.hay_bale(k, Vector3(6.5 + float(i % 3) * 1.9, 0.14 if i < 3 else 1.45, 4.5), PI * 0.5)
	if k.lod == 0:
		B._tractor(k, Vector3(5.5, 0.16, -2.5), -0.6)
	M.fence_perimeter(k, 24.0, 24.0, 5.0, 1.3, Color("#7b5a3a"), true)


# ==============================================================================
# 7. 목장 둘째 모습 (ind_livestock_b) — 48m x 48m
# A(후면 단일 헛간 + 전면 직사각 우리 셋)와 달리:
#   - 우측 전면 대형 원형 사육 마장(Round Corral, 반지름 9.6m) + 중앙 원형 그늘막·급수조
#   - 좌측·후방 쌍둥이 젖소 자유 축사(개방형 환기 모니터 지붕) + 쌍둥이 코발트 블루 하베스토어 사일로
#   - 우측 후방 집유 탱크동 + 방목 젖소·육우 무리
# ==============================================================================
static func _livestock_b(k: MeshKit) -> void:
	M.base_pad(k, 48.0, 48.0, Color("#637c3b"), Color("#4b5d2a"))
	M.ground_patch(k, Vector3(-11.0, 0.0, 4.0), Vector2(21.0, 34.0), Color("#8c7959"), 0.95)
	M.ground_patch(k, Vector3(8.5, 0.0, -9.5), Vector2(21.0, 21.0), Color("#7d6b4c"), 0.94)

	# 1. 좌측·후방 쌍둥이 개방형 환기 젖소 축사
	M.gabled_hall(k, Vector3(-13.5, 0.14, 1.5), 10.6, 4.2, 2.8, 22.0, Color("#e8e2d4"), Color("#2f5a44"), true, 0.0, true)
	M.gabled_hall(k, Vector3(3.5, 0.14, 15.0), 9.4, 3.8, 2.4, 16.0, Color("#e8e2d4"), Color("#2f5a44"), true, PI * 0.5, true)
	# 쌍둥이 코발트 블루 하베스토어 사일로(파란 원통 + 흰 돔을 겹침 없이 분리 성형)
	for hs: Array in [[Vector3(-17.5, 0.14, 17.5), 2.35, 13.8], [Vector3(-11.8, 0.14, 17.5), 2.20, 11.2]]:
		var hp: Vector3 = hs[0]
		var hr: float = hs[1]
		var hh: float = hs[2]
		var hseg: int = 22 if k.lod == 0 else (12 if k.lod == 1 else 10)
		k.paint(Color("#245282"), 0.36, 0.32, 0.2)
		k.lathe([[0.0, hr * 1.04], [0.4, hr], [hh, hr]], hp, "y", hseg, 0.55)
		k.paint(Color("#eceff1"), 0.38, 0.2, 0.12)
		k.lathe([[hh, hr * 1.02], [hh + hr * 0.28, hr * 0.82], [hh + hr * 0.52, hr * 0.44], [hh + hr * 0.62, 0.05]], hp, "y", hseg, 0.65)
		if k.lod == 0:
			k.paint(Color("#193b60"), 0.45, 0.45, 0.25)
			for frac: float in [0.28, 0.56, 0.84]:
				k.cyl(hr + 0.05, 0.12, hp + Vector3(0.0, hh * frac, 0.0), "y", 18)

	# 2. 우측 전면 대형 원형 사육 마장(Round Corral, X=+8.5, Z=-9.5, 반지름 9.6m)
	var rc := Vector3(8.5, 0.14, -9.5)
	# 중앙 원형 그늘막 지붕(6각형 기둥 + 원뿔 지붕) + 원형 물통
	k.paint(Color("#3a5e44"), 0.62, 0.2, 0.3)
	k.cone(3.6, 0.18, 1.4, rc + Vector3(0.0, 4.1, 0.0), "y", 12 if k.lod < 2 else 6)
	if k.lod >= 2:
		k.paint(Color("#8a6944"), 0.85, 0.0, 0.35)
		k.cyl(9.6, 0.4, rc + Vector3(0.0, 0.3, 0.0), "y", 12)
		return
	k.wood(Color("#6b4c2e"))
	for i: int in range(6):
		var a: float = TAU * float(i) / 6.0
		k.box(Vector3(0.18, 3.4, 0.18), rc + Vector3(cos(a) * 2.8, 1.7, sin(a) * 2.8), 0.0)
	k.paint(Color("#8d959b"), 0.5, 0.55, 0.35)
	k.cyl(1.45, 0.65, rc + Vector3(0.0, 0.32, 0.0), "y", 14 if k.lod == 0 else 8)
	k.paint(Color("#2c5b72"), 0.08, 0.0, 0.05)
	k.cyl(1.28, 0.06, rc + Vector3(0.0, 0.66, 0.0), "y", 14 if k.lod == 0 else 8)
	# 원형 목책 울타리(18분할 기둥 + 2단 횡목)
	var n_seg: int = 18 if k.lod == 0 else 10
	k.wood(Color("#8f6c46"))
	for i: int in range(n_seg):
		var a0: float = TAU * float(i) / float(n_seg)
		var a1: float = TAU * float(i + 1) / float(n_seg)
		var p0: Vector3 = rc + Vector3(cos(a0) * 9.5, 0.0, sin(a0) * 9.5)
		var p1: Vector3 = rc + Vector3(cos(a1) * 9.5, 0.0, sin(a1) * 9.5)
		k.box(Vector3(0.16, 1.4, 0.16), p0 + Vector3(0.0, 0.7, 0.0), 0.0)
		if i == 0:
			continue  # 입구 비움
		for hy: float in [0.55, 1.12]:
			k.tube([p0 + Vector3(0.0, hy, 0.0), p1 + Vector3(0.0, hy, 0.0)], 0.06, 4)

	# 3. 우측 후방 집유 냉각 탱크실(Milk House, 박공 녹색 지붕 마감) + 스테인리스 수평 탱크 2기
	M.gabled_hall(k, Vector3(17.5, 0.14, 14.5), 6.8, 3.6, 1.6, 7.6, Color("#f0ece2"), Color("#2f5a44"), false, 0.0, true)
	k.paint(Color("#d8dfe3"), 0.2, 0.9, 0.1)
	for sz: float in [4.5, 7.5]:
		k.cyl(1.15, 5.2, Vector3(17.5, 1.85, sz), "x", 14 if k.lod == 0 else 8)
		k.iron()
		for dx: float in [-1.8, 1.8]:
			k.box(Vector3(0.32, 1.2, 1.6), Vector3(17.5 + dx, 0.7, sz), 0.0)

	# 4. 원형 마장 및 방목지 가축 18마리(LOD 1에서는 5마리) + 건초
	var rng := RandomNumberGenerator.new()
	rng.seed = 97
	var n_cow: int = 18 if k.lod == 0 else 5
	for i: int in range(n_cow):
		var cp: Vector3
		if i < 10 and (k.lod == 0 or i < 3):
			var ang: float = rng.randf_range(0.0, TAU)
			var rad: float = rng.randf_range(3.8, 8.2)
			cp = rc + Vector3(cos(ang) * rad, 0.0, sin(ang) * rad)
		else:
			cp = Vector3(rng.randf_range(-5.5, 9.5), 0.14, rng.randf_range(2.5, 8.5))
		var brown: bool = i % 3 == 0
		B.animal(k, cp, rng.randf_range(0.0, TAU), Color("#6e4329") if brown else Color("#ece8df"), Color("#4a2b18") if brown else Color("#23211f"))
	for i: int in range(6 if k.lod == 0 else 2):
		B.hay_bale(k, Vector3(-16.0 + float(i % 3) * 1.8, 0.14 if i < 3 else 1.48, -14.5), 0.0)
	M.fence_perimeter(k, 24.0, 24.0, 4.5, 1.3, Color("#8a6a45"), true)


# ==============================================================================
# 8. 식품 공장 둘째 모습 (ind_food_plant_b) — 48m x 48m
# A(좌측 넓은 평지붕 공장 + 후면 1열 사일로 4기)와 달리:
#   - 좌측 전면 2x3 육각 밀집 6연동 대형 곡물 사일로 클러스터(높이 18.5m) + 상부 헤드하우스
#   - 우측 2단 계단식 테라코타·크림 제분·포장동(전면 저층 + 후면 3층 제분 타워) + 고가 하늘다리 컨베이어
#   - 좌측 후방 수평 스테인리스 식품 탱크 4기 + 우측 전면 3셀 냉각탑 + 강철 굴뚝(21m)
# ==============================================================================
static func _food_plant_b(k: MeshKit) -> void:
	M.base_pad(k, 48.0, 48.0, M.C_CONCRETE, M.C_CONCRETE_DARK)

	if k.lod == 2:
		for ix: int in range(2):
			for iz: int in range(3):
				M.silo(k, Vector3(-16.2 + float(ix) * 5.2, 0.14, -12.5 + float(iz) * 5.2), 2.45, 18.0, Color("#dbd7cd"), true)
		B.hall(k, Vector3(7.5, 0.14, 12.8), Vector3(16.2, 13.2, 12.8), Color("#ece7dc"), Color("#9a5234"), 4, 0, false)
		B.hall(k, Vector3(7.5, 0.14, -0.5), Vector3(16.2, 7.2, 13.8), Color("#ece7dc"), Color("#9a5234"), 4, 0, false)
		_cooling_tower(k, Vector3(14.5, 0.14, -15.5), 3, 2.8, 4.8, 4.6, 0.0)
		M.chimney(k, Vector3(19.5, 0.14, 17.5), 1.2, 0.68, 21.0, false, true)
		return

	M.ground_patch(k, Vector3(8.0, 0.0, -14.5), Vector2(26.0, 14.0), M.C_ASPHALT, 0.9)

	# 1. 좌측 전면 2x3 6연동 대형 콘크리트 곡물 사일로 클러스터(X=-16.2 / -11.0, Z=-12.5 / -7.3 / -2.1)
	for ix: int in range(2):
		for iz: int in range(3):
			M.silo(k, Vector3(-16.2 + float(ix) * 5.2, 0.14, -12.5 + float(iz) * 5.2), 2.45, 18.0, Color("#dcd8ce"), true)
	# 사일로 최상단 콘크리트 헤드하우스 갤러리
	k.paint(Color("#c4bfb2"), 0.72, 0.06, 0.32)
	k.box(Vector3(7.4, 3.0, 14.4), Vector3(-13.6, 20.4, -7.3), 0.04)
	k.livery(1, 0.38, 0.1, 0.2)
	k.box(Vector3(7.6, 0.7, 14.6), Vector3(-13.6, 21.3, -7.3), 0.01)
	M.window_recess_x(k, 1.0, -9.9, 20.5, -7.3, 10.6, 1.2, true)
	if k.lod == 0:
		M.window_recess_z(k, -1.0, -13.6, 20.5, -14.5, 4.6, 1.2, true)

	# 2. 우측 2단 계단식 제분·포장 가공동(후면 3층 13.2m 타워 + 전면 7.2m 포장동, 굴뚝과 여유 이격)
	B.hall(k, Vector3(7.5, 0.14, 12.8), Vector3(16.2, 13.2, 12.8), Color("#ece7dc"), Color("#9a5234"), 4, 0, true)
	B.hall(k, Vector3(7.5, 0.14, -0.5), Vector3(16.2, 7.2, 13.8), Color("#ece7dc"), Color("#9a5234"), 4, 3, true)
	k.livery(1, 0.38, 0.1, 0.2)
	k.box(Vector3(16.5, 0.9, 0.12), Vector3(7.5, 6.4, -7.52), 0.0)
	k.box(Vector3(16.5, 1.0, 0.12), Vector3(7.5, 11.8, 6.28), 0.0)
	# 사일로 헤드하우스 -> 3층 제분 타워 고가 하늘다리 컨베이어(Y=13.6m)
	M.conveyor(k, Vector3(-10.2, 19.6, -2.5), Vector3(-0.2, 12.6, 10.0), 1.8, true, 2)

	# 3. 좌측 후방 수평 스테인리스 식품·유제품 탱크 4기 + 위생 배관 랙
	for i: int in range(4):
		var tz: float = 8.5 + float(i) * 3.8
		k.paint(Color("#dde3e6"), 0.18, 0.9, 0.08)
		k.cyl(1.45, 9.6, Vector3(-13.5, 2.55, tz), "x", 18 if k.lod == 0 else 10, 0.08)
		k.paint(M.C_CONCRETE_DARK, 0.84, 0.0, 0.4)
		for dx: float in [-3.4, 3.4]:
			k.box(Vector3(0.45, 1.8, 2.4), Vector3(-13.5 + dx, 1.0, tz), 0.02)
	M.pipe_rack(k, Vector3(-7.8, 0.14, 14.0), Vector3(-0.8, 0.14, 14.0), 5.0, 3, [Color("#dde3e6"), Color("#9a5234"), M.C_GALV])

	# 4. 우측 전면 3셀 강제통풍 냉각탑 + 배송 트레일러 + 우측 뒤 독립 강철 굴뚝(21m)
	_cooling_tower(k, Vector3(15.0, 0.14, -15.5), 3, 2.8, 4.8, 4.6, 0.0)
	F.trailer(k, Vector3(2.2, 0.14, -13.0), 1)
	M.chimney(k, Vector3(19.5, 0.14, 17.5), 1.22, 0.68, 21.0, false, true)
	k.paint(M.C_STEEL_DARK, 0.52, 0.58, 0.38)
	M.smooth_pipe(k, [Vector3(15.4, 8.2, 16.5), Vector3(19.5, 8.2, 17.5)], 0.48, 0.5, 8)

	M.fence_perimeter(k, 24.0, 24.0, 7.0, 2.0)
	_lamps_4(k, 21.2, 9.5)


# ==============================================================================
# 9. 채석장 둘째 모습 (ind_quarry_b) — 48m x 48m
# A(후방 일자형 돌벽 + 우측 파쇄기)와 달리:
#   - 좌측(-X)과 좌후(+Z)를 감싸는 L자형 원형극장 계단식 화강암·석회석 절개지(4단)
#   - 우측 중앙 2단 강철 진동 선별·파쇄 타워(높이 13m) + 방사형 컨베이어 3줄
#   - 전면 3종 입도별 쇄석·모래 원뿔 야적장 + 좌측 앞 계근대·배차 사무실 + 굴착기
# ==============================================================================
static func _quarry_b(k: MeshKit) -> void:
	M.base_pad(k, 48.0, 48.0, Color("#9d988c"), Color("#827d72"))

	# 1. 좌측(-X)과 후면(+Z)을 L자로 감싸는 3단 자연 절개 석회암·화강암 절벽(들쭉날쭉한 절개면, 뒤집힌 면 0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 113
	var cols: Array = [Color("#a6a090"), Color("#948e80"), Color("#b0a997")]
	# 뒤쪽 절개벽 3단(X=-24..+12, Z=edge..+24)
	for lv: int in range(3):
		var y0: float = 0.14 + float(lv) * 3.3
		var high: float = 3.3
		var edge: float = 8.0 + float(lv) * 4.8
		var x_end: float = 12.0 - float(lv) * 2.5
		var n: int = 16 if k.lod == 0 else (8 if k.lod == 1 else 4)
		var rows: int = 2 if k.lod < 2 else 1
		var grid: Array = []
		for i: int in range(n + 1):
			var line: Array = []
			var frac: float = float(i) / float(n)
			var bay: float = sin(frac * 7.5 + y0) * 1.15
			var px: float = lerpf(-24.0, x_end, frac)
			for r: int in range(rows + 1):
				var f: float = float(r) / float(rows)
				line.append(Vector3(px, y0 + high * f, edge + bay + f * 0.9 + rng.randf_range(-0.45, 0.45) * (0.35 if r == 0 else 1.0)))
			line.append(Vector3(px, y0 + high, 24.0))
			grid.append(line)
		for i: int in range(n):
			k.paint(cols[lv].darkened(rng.randf_range(0.0, 0.18)), 0.95, 0.0, 0.48)
			for r: int in range(rows + 1):
				k.quad(grid[i + 1][r], grid[i + 1][r + 1], grid[i][r + 1], grid[i][r])
		k.paint(cols[lv].darkened(0.18), 0.95, 0.0, 0.48)
		for s: float in [-1.0, 1.0]:
			var e: Array = grid[n] if s > 0.0 else grid[0]
			var back_p := Vector3(e[0].x, y0, 24.0)
			if s > 0.0:
				k.quad(back_p, e[rows + 1], e[rows], e[0])
			else:
				k.quad(e[0], e[rows], e[rows + 1], back_p)
		k.quad(Vector3(-24.0, y0, 24.0), Vector3(-24.0, y0 + high, 24.0), Vector3(x_end, y0 + high, 24.0), Vector3(x_end, y0, 24.0))
	# 좌측 직각 날개 절개벽 3단(X=-24..x_edge, Z=-10..+8, 바깥 법선 +X / +Y / -Z / -X 검증)
	for lv: int in range(3):
		var y0: float = 0.14 + float(lv) * 3.3
		var high: float = 3.3
		var x_edge: float = -6.0 - float(lv) * 4.5
		var z_start: float = -10.5 + float(lv) * 2.5
		var z_end: float = 8.4 + float(lv) * 4.8
		var n: int = 10 if k.lod == 0 else (5 if k.lod == 1 else 3)
		var rows: int = 2 if k.lod == 0 else 1
		var grid: Array = []
		for i: int in range(n + 1):
			var line: Array = []
			var frac: float = float(i) / float(n)
			var bay: float = cos(frac * 6.5 + y0) * 1.0
			var pz: float = lerpf(z_start, z_end, frac)
			for r: int in range(rows + 1):
				var f: float = float(r) / float(rows)
				line.append(Vector3(x_edge - bay - f * 0.9 + rng.randf_range(-0.4, 0.4) * (0.35 if r == 0 else 1.0), y0 + high * f, pz))
			line.append(Vector3(-24.0, y0 + high, pz))
			grid.append(line)
		for i: int in range(n):
			k.paint(cols[lv].darkened(rng.randf_range(0.0, 0.18)), 0.95, 0.0, 0.48)
			for r: int in range(rows + 1):
				k.quad(grid[i + 1][r], grid[i + 1][r + 1], grid[i][r + 1], grid[i][r])
		k.paint(cols[lv].darkened(0.18), 0.95, 0.0, 0.48)
		var e0: Array = grid[0]
		k.quad(Vector3(-24.0, y0, z_start), e0[0], e0[rows], e0[rows + 1])
		k.quad(Vector3(-24.0, y0, z_start), Vector3(-24.0, y0 + high, z_start), Vector3(-24.0, y0 + high, z_end), Vector3(-24.0, y0, z_end))

	# 2. 우측 중앙 2단 강철 진동 선별·파쇄 타워(X=+11.5, Z=+2.5, 높이 12.8m)
	var st := Vector3(11.5, 0.14, 2.5)
	k.paint(Color("#475664"), 0.56, 0.48, 0.42)
	k.box(Vector3(6.4, 4.6, 6.4), st + Vector3(0.0, 6.8, 0.0), 0.0)
	k.paint(Color("#c9942a"), 0.48, 0.32, 0.38)
	k.box(Vector3(5.2, 2.6, 5.2), st + Vector3(0.0, 10.4, 0.0), 0.0)
	if k.lod >= 2:
		M.cargo_pile(k, Vector3(15.5, 0.14, -14.0), Vector2(9.5, 8.5), 4.6, Color("#b9b4a8"), 12, false)
		M.cargo_pile(k, Vector3(3.0, 0.14, -15.0), Vector2(8.5, 8.0), 4.0, Color("#8d8a82"), 15, false)
		M.cargo_pile(k, Vector3(-7.0, 0.14, -15.5), Vector2(7.5, 7.5), 3.4, Color("#d4c39c"), 19, false)
		return
	# 타워 하부 철골 기둥 + 투입 호퍼 + 상단 안전 난간(LOD 0)
	k.paint(M.C_STEEL_DARK, 0.55, 0.58, 0.45)
	for sx: float in [-2.6, 2.6]:
		for sz: float in [-2.6, 2.6]:
			k.box(Vector3(0.45, 4.8, 0.45), st + Vector3(sx, 2.4, sz), 0.0)
	k.lathe([[11.5, 1.5], [13.4, 2.9]], st, "y", 8)
	M.window_recess_z(k, -1.0, st.x, st.y + 7.2, st.z - 3.2, 3.6, 1.4, true)
	if k.lod == 0:
		k.paint(M.C_SAFETY_Y, 0.5, 0.2, 0.3)
		for sz: float in [-3.1, 3.1]:
			k.box(Vector3(6.4, 0.08, 0.08), st + Vector3(0.0, 10.1, sz), 0.0)
		for sx: float in [-3.1, 3.1]:
			k.box(Vector3(0.08, 0.08, 6.4), st + Vector3(sx, 10.1, 0.0), 0.0)
	# 1차 투입 피더 호퍼(우측 뒤, X=+18.2, Z=+15.8) -> 완만한 경사로 선별 타워 진입
	var fd := Vector3(18.2, 0.14, 15.8)
	k.paint(M.C_CONCRETE_DARK, 0.86, 0.0, 0.48)
	k.box(Vector3(5.2, 3.4, 5.2), fd + Vector3(0.0, 1.7, 0.0), 0.0)
	k.paint(M.C_RUST, 0.62, 0.42, 0.48)
	k.lathe([[3.3, 1.1], [5.2, 2.4]], fd, "y", 8)
	M.conveyor(k, fd + Vector3(-1.4, 3.2, -2.0), st + Vector3(2.2, 10.6, 2.2), 1.3, false, 1 if k.lod == 0 else 0)

	# 3. 3방향 방사형 적치 컨베이어 + 3종 입도별 쇄석·자갈·모래 더미
	M.cargo_pile(k, Vector3(15.5, 0.14, -14.0), Vector2(9.5, 8.5), 4.6, Color("#b9b4a8"), 12, false)
	M.cargo_pile(k, Vector3(3.0, 0.14, -15.0), Vector2(8.5, 8.0), 4.0, Color("#8d8a82"), 15, false)
	M.cargo_pile(k, Vector3(-7.0, 0.14, -15.5), Vector2(7.5, 7.5), 3.4, Color("#d4c39c"), 19, false)
	M.conveyor(k, st + Vector3(1.4, 5.2, -2.8), Vector3(15.0, 5.8, -13.0), 1.2, false, 1 if k.lod == 0 else 0)
	M.conveyor(k, st + Vector3(-1.2, 5.0, -2.8), Vector3(3.5, 5.2, -14.0), 1.2, false, 1 if k.lod == 0 else 0)
	M.conveyor(k, st + Vector3(-2.8, 4.6, -1.8), Vector3(-6.2, 4.6, -14.2), 1.1, false, 2 if k.lod == 0 else 0)

	# 4. 작업 굴착기 + 광산 덤프트럭(LOD 0) + 좌측 앞 계근대·배차 사무실 + 산재 암석 블록
	if k.lod == 0:
		B._excavator(k, Vector3(1.5, 0.16, 1.5), -1.1)
		# 계근대 위 대형 노란 채석장 덤프트럭
		var dt := Vector3(-18.5, 0.42, -17.5)
		k.rubber()
		for dz: float in [-2.2, 1.8]:
			k.cyl(0.95, 3.2, dt + Vector3(0.0, 0.95, dz), "x", 14, 0.08)
		k.paint(Color("#d89c1c"), 0.42, 0.25, 0.35)
		k.box(Vector3(2.9, 1.2, 6.2), dt + Vector3(0.0, 1.7, -0.2), 0.05)
		k.box(Vector3(3.2, 1.7, 4.4), dt + Vector3(0.0, 3.1, 0.8), 0.06)
		k.box(Vector3(1.6, 1.4, 1.6), dt + Vector3(-0.6, 2.9, -2.3), 0.05)
		k.lit_glass()
		k.box(Vector3(1.3, 0.8, 0.08), dt + Vector3(-0.6, 3.0, -3.12), 0.0)
		k.paint(Color("#b5afa2"), 0.92, 0.0, 0.3)
		k.cone(1.6, 0.3, 1.1, dt + Vector3(0.0, 4.2, 0.9), "y", 8)
	# 계근대(Weighbridge) + 사무 컨테이너
	k.paint(M.C_STEEL_DARK, 0.65, 0.45, 0.4)
	k.box(Vector3(3.8, 0.28, 9.6), Vector3(-18.5, 0.28, -17.5), 0.0)
	k.paint(M.C_SAFETY_Y, 0.5, 0.15, 0.25)
	for sx: float in [-20.4, -16.6]:
		k.box(Vector3(0.18, 0.34, 9.6), Vector3(sx, 0.32, -17.5), 0.0)
	k.paint(Color("#d8d5ca"), 0.72, 0.05, 0.3)
	k.box(Vector3(5.6, 3.0, 3.2), Vector3(-13.2, 1.64, -20.0), 0.0)
	M.window_recess_z(k, -1.0, -13.2, 1.9, -21.6, 3.8, 1.1, true)
	# 채굴 바닥 산재 암석 덩어리(각진 바위, bevel 0)
	for i: int in range(14 if k.lod == 0 else 2):
		k.paint(Color("#9e988a").darkened(rng.randf_range(0.0, 0.2)), 0.94, 0.0, 0.42)
		var s: float = rng.randf_range(0.45, 1.25)
		k.at(Vector3(rng.randf_range(-5.0, 6.5), 0.14 + s * 0.32, rng.randf_range(-6.5, 4.5)), Vector3(rng.randf(), rng.randf() * 6.0, rng.randf()))
		k.box(Vector3(s, s * 0.78, s * 1.15), Vector3.ZERO, 0.0)
		k.home()
	# 조명탑(절개지 밖 평지에 배치)
	M.lamp_post(k, Vector3(-21.2, 0.14, -21.2), 9.5, PI * 0.25)
	M.lamp_post(k, Vector3(21.2, 0.14, -21.2), 9.5, -PI * 0.25)
	M.lamp_post(k, Vector3(21.2, 0.14, 21.2), 9.5, -PI * 0.75)


# ==============================================================================
# 10. 시멘트 공장 둘째 모습 (ind_cement_plant_b) — 48m x 48m
# A(후방 단일 X축 회전 가마 + 좌후 예열탑 + 중앙 4사일로)와 달리:
#   - 좌측 전면 초대형 리브 콘크리트 클링커 저장 돔(Clinker Dome, 지름 17.2m, 높이 14m)
#   - 중앙~우측 남북(Z축) 평행 쌍둥이 회전 가마 2기 + 우측 후방 예열탑(27m)·쌍굴뚝
#   - 좌측 후방 3연동 출하 사일로 + 전면 철도 인입선 + 우측 앞 포장·출하동
# ==============================================================================
static func _cement_plant_b(k: MeshKit) -> void:
	M.base_pad(k, 48.0, 48.0, Color("#96948c"), M.C_CONCRETE_DARK)

	if k.lod == 2:
		_ribbed_dome(k, Vector3(-12.5, 0.14, -9.5), 8.6, 13.8, Color("#c8c5bc"), Color("#6b737a"))
		k.paint(Color("#a8a59b"), 0.75, 0.15, 0.5)
		for kx: float in [2.5, 8.2]:
			k.at(Vector3(kx, 5.4, -0.5), Vector3(-0.055, 0.0, 0.0))
			k.cyl(1.55, 24.0, Vector3.ZERO, "z", 12)
			k.home()
		k.paint(Color("#8c9298"), 0.58, 0.38, 0.44)
		k.box(Vector3(8.5, 26.5, 8.0), Vector3(14.5, 13.39, 15.5), 0.0)
		M.chimney(k, Vector3(15.5, 26.6, 15.5), 0.9, 0.68, 6.4, false, true)
		M.chimney(k, Vector3(19.5, 0.14, 12.0), 1.35, 0.7, 25.0, false, true)
		for sz: float in [6.5, 12.8, 19.0]:
			M.silo(k, Vector3(-17.5, 0.14, sz), 2.7, 17.5, Color("#c5c2b8"), false)
		return

	M.ground_patch(k, Vector3(4.0, 0.0, -17.5), Vector2(36.0, 9.5), M.C_ASPHALT, 0.9)
	M.rail_spur(k, Vector3(-22.5, 0.14, -20.5), Vector3(22.5, 0.14, -20.5))

	# 1. 좌측 전면 초대형 리브 콘크리트 클링커 저장 돔(X=-12.5, Z=-9.5, 지름 17.2m, 높이 13.8m)
	_ribbed_dome(k, Vector3(-12.5, 0.14, -9.5), 8.6, 13.8, Color("#cbc7be"), Color("#5d666e"))

	# 2. 중앙~우측 남북(Z축) 평행 쌍둥이 회전 가마(Rotary Kilns, X=+2.5 & +8.2, 길이 25m)
	for kx: float in [2.5, 8.2]:
		k.paint(Color("#aba79d"), 0.72, 0.18, 0.48)
		k.at(Vector3(kx, 5.5, -0.5), Vector3(-0.055, 0.0, 0.0))
		k.cyl(1.55, 25.0, Vector3.ZERO, "z", 20 if k.lod == 0 else 10)
		if k.lod == 0:
			k.paint(M.C_STEEL_DARK, 0.5, 0.6, 0.45)
			for dz: float in [-8.5, 0.0, 8.5]:
				k.cyl(1.88, 0.72, Vector3(0.0, 0.0, dz), "z", 18)
		k.home()
		# 가마 지지 콘크리트 교각 3개씩
		k.paint(M.C_CONCRETE, 0.85, 0.0, 0.45)
		for pz: float in [-9.0, -0.5, 8.0]:
			var ph: float = 3.8 + (pz + 9.0) * 0.055
			k.box(Vector3(3.0, ph, 1.8), Vector3(kx, 0.14 + ph * 0.5, pz), 0.04)
	# 전면 클링커 냉각기 하우스(가마 앞단 Z=-14.0)
	k.paint(Color("#7a8086"), 0.62, 0.35, 0.42)
	k.box(Vector3(10.6, 6.2, 5.6), Vector3(5.35, 3.24, -14.0), 0.04)
	M.window_recess_z(k, -1.0, 5.35, 4.2, -16.8, 7.2, 1.4, true)

	# 3. 우측 후방 27m 사이클론 예열탑 + 상부 굴뚝(33m) + 우측 독립 적백 굴뚝(25m)
	var pt := Vector3(13.5, 0.14, 15.5)
	for py: float in [6.5, 13.0, 19.5, 26.0]:
		k.paint(Color("#bab7ac"), 0.8, 0.0, 0.4)
		k.box(Vector3(9.4, 0.5, 8.6), pt + Vector3(0.0, py, 0.0), 0.02)
	k.paint(Color("#8c9298"), 0.55, 0.42, 0.44)
	for sx: float in [-4.2, 4.2]:
		for sz: float in [-3.8, 3.8]:
			k.box(Vector3(0.62, 26.2, 0.62), pt + Vector3(sx, 13.1, sz), 0.02)
	if k.lod == 0:
		for i: int in range(3):
			var cyc: Vector3 = pt + Vector3(-1.4 if i % 2 == 0 else 1.4, 6.5 + float(i) * 6.5, 0.0)
			k.paint(Color("#c0b9a8"), 0.6, 0.25, 0.48)
			k.lathe([[0.0, 0.48], [2.4, 1.8], [4.5, 1.8], [5.0, 0.85]], cyc, "y", 14, 0.5)
			M.smooth_pipe(k, [cyc + Vector3(0.0, 5.0, 0.0), cyc + Vector3(0.0, 6.2, 0.0), cyc + Vector3(2.8 if i % 2 == 0 else -2.8, 6.6, 0.0)], 0.52, 0.5, 8)
		k.paint(M.C_SAFETY_Y, 0.5, 0.2, 0.3)
		for sz: float in [-4.2, 4.2]:
			k.box(Vector3(9.4, 0.08, 0.08), pt + Vector3(0.0, 27.2, sz), 0.0)
		for sx: float in [-4.6, 4.6]:
			k.box(Vector3(0.08, 0.08, 8.6), pt + Vector3(sx, 27.2, 0.0), 0.0)
	M.chimney(k, Vector3(15.5, 26.6, 15.5), 0.9, 0.68, 6.4, false, true)
	M.chimney(k, Vector3(19.5, 0.14, 12.0), 1.38, 0.72, 25.0, false, true)
	k.paint(M.C_STEEL_DARK, 0.55, 0.55, 0.45)
	M.smooth_pipe(k, [Vector3(16.0, 7.5, 13.5), Vector3(19.5, 7.5, 12.0)], 0.6, 0.6, 8)
	# 두 가마 후단을 예열탑에 연결하는 대형 고온 가스 덕트
	M.smooth_pipe(k, [Vector3(2.5, 6.6, 12.0), Vector3(2.5, 8.2, 15.5), Vector3(9.5, 8.2, 15.5)], 0.72, 0.9, 10 if k.lod == 0 else 6)
	M.smooth_pipe(k, [Vector3(8.2, 6.6, 12.0), Vector3(8.2, 8.2, 15.5), Vector3(9.8, 8.2, 15.5)], 0.72, 0.9, 10 if k.lod == 0 else 6)

	# 4. 좌측 후방 3연동 대형 시멘트 출하 사일로(X=-17.5, Z=+6.5, +12.8, +19.0) + 돔 연결 컨베이어
	for sz: float in [6.5, 12.8, 19.0]:
		M.silo(k, Vector3(-17.5, 0.14, sz), 2.75, 17.5, Color("#c7c4ba"), false)
	k.paint(Color("#8c9298"), 0.55, 0.35, 0.38)
	k.box(Vector3(3.6, 2.4, 16.5), Vector3(-17.5, 19.0, 12.75), 0.03)
	k.livery(1, 0.42, 0.12, 0.25)
	k.box(Vector3(3.8, 0.75, 16.7), Vector3(-17.5, 19.6, 12.75), 0.01)
	M.conveyor(k, Vector3(-12.5, 14.5, -5.0), Vector3(-16.2, 18.8, 6.0), 1.6, true, 1)
	M.conveyor(k, Vector3(0.4, 4.6, -13.5), Vector3(-11.2, 14.2, -9.5), 1.5, true, 1)

	# 5. 우측 전면 포장·출하동 + 석회석 야적 더미
	M.gabled_hall(k, Vector3(17.5, 0.14, -7.5), 9.6, 5.8, 2.4, 14.5, Color("#9ba1a6"), Color("#676e74"), true, 0.0, true)
	M.industrial_door_z(k, Vector3(17.5, 0.14, -14.75), -1.0, 4.2, 4.2)
	M.cargo_pile(k, Vector3(-6.0, 0.14, 14.5), Vector2(10.5, 9.0), 4.2, Color("#ccc5b4"), 89, true)

	M.fence_perimeter(k, 24.0, 24.0, 6.5, 2.0)
	_lamps_4(k, 21.2, 10.5)


# ==============================================================================
# 12. 유리 공장 둘째 모습 (ind_glass_works_b) — 48m x 48m
# A(후방 용융동 + 전면 평지붕 + 우측 쌍굴뚝·사일로)와 달리:
#   - 좌측 전면 높은 용융 가마동(뜨거운 주황 용융창) + 후방 동서 관통 플로트 유리 서냉·절단동(L자 연결)
#   - 중앙 전면 어긋난 쌍둥이 굴뚝(31m + 25.5m) + 고가 연도 덕트
#   - 좌측 후방 원형 배치 하우스 타워(18m) + 규사 더미 + 우측 전면 유리 커튼월 검수·전시동 + A-프레임 유리판 랙
# ==============================================================================
static func _glass_works_b(k: MeshKit) -> void:
	M.base_pad(k, 48.0, 48.0, M.C_CONCRETE, M.C_CONCRETE_DARK)

	if k.lod == 2:
		M.gabled_hall(k, Vector3(-12.5, 0.14, -4.5), 14.5, 9.8, 3.6, 19.0, Color("#778592"), Color("#434e59"), false, 0.0, false)
		B.hall(k, Vector3(3.5, 0.14, 13.5), Vector3(31.0, 6.6, 12.0), Color("#c6d4dc"), Color("#2f5f80"), 5, 0, false)
		M.silo(k, Vector3(-17.5, 0.14, 14.5), 3.2, 16.5, Color("#d4d8da"), true)
		M.chimney(k, Vector3(0.5, 0.14, -11.5), 1.25, 0.72, 31.0, true, false)
		M.chimney(k, Vector3(5.5, 0.14, -14.5), 1.15, 0.65, 25.5, false, true)
		k.paint(Color("#69a6ba"), 0.1, 0.2, 0.0)
		k.box(Vector3(10.0, 5.5, 8.5), Vector3(15.5, 2.9, -12.5), 0.0)
		return

	M.ground_patch(k, Vector3(11.0, 0.0, -4.0), Vector2(20.0, 14.0), M.C_ASPHALT, 0.9)

	# 1. 좌측 전면 고온 용융 가마동(Furnace Crown Hall, X=-12.5, Z=-4.5)
	M.gabled_hall(k, Vector3(-12.5, 0.14, -4.5), 14.5, 9.8, 3.6, 19.0, Color("#768491"), Color("#3f4a55"), true, 0.0, true)
	# 용융로 적열 관측창(전면 및 우측)
	k.glow(Color("#ff8424"), 0.92, false)
	for gz: float in [-9.5, -4.5, 0.5]:
		k.box(Vector3(0.14, 1.5, 2.8), Vector3(-5.18, 6.2, gz), 0.0)
	M.industrial_door_z(k, Vector3(-12.5, 0.14, -14.0), -1.0, 4.4, 4.4, Color("#ff761e"))

	# 2. 후방 동서 관통 플로트 유리 서냉·절단동(X=+3.5, Z=+13.5, 길이 31m) + 청록 유리 채광 척추
	B.hall(k, Vector3(3.5, 0.14, 13.5), Vector3(31.0, 6.6, 12.0), Color("#c8d5dd"), Color("#2f5f80"), 7, 2, true)
	k.livery(1, 0.36, 0.1, 0.18)
	k.box(Vector3(31.2, 0.85, 0.14), Vector3(3.5, 5.8, 7.36), 0.0)
	# 지붕 중앙 연속 청록 유리 채광 천창
	k.paint(Color("#5da2b8"), 0.08, 0.15, 0.0)
	k.at(Vector3(3.5, 7.05, 13.5), Vector3(0.0, PI * 0.5, 0.0))
	k.extrude([Vector2(-2.2, 0.0), Vector2(2.2, 0.0), Vector2(0.0, 1.6)], -13.5, 13.5, 0.3)
	k.home()

	# 3. 좌측 후방 원형 배치 하우스 타워(16.5m) + 보조 규사 사일로 2기 + 원료 컨베이어 + 규사 더미
	M.silo(k, Vector3(-17.5, 0.14, 14.5), 3.1, 16.5, Color("#d4d9dc"), true)
	M.silo(k, Vector3(-17.5, 0.14, 7.6), 1.85, 12.0, Color("#bcc5cc"), true)
	k.paint(Color("#365f7c"), 0.45, 0.3, 0.25)
	k.box(Vector3(4.6, 2.2, 4.6), Vector3(-17.5, 18.2, 14.5), 0.03)
	M.conveyor(k, Vector3(-16.0, 17.0, 12.5), Vector3(-12.5, 10.6, 3.8), 1.5, true, 1)
	M.cargo_pile(k, Vector3(-17.0, 0.14, -17.5), Vector2(9.0, 6.8), 3.4, Color("#dfd2b0"), 127, true)

	# 4. 중앙 전면 어긋난 쌍둥이 굴뚝(31m 적벽돌 + 25.5m 적백 강철) + 고가 연도 덕트
	M.chimney(k, Vector3(0.5, 0.14, -11.5), 1.28, 0.72, 31.0, true, false)
	M.chimney(k, Vector3(5.5, 0.14, -14.5), 1.15, 0.65, 25.5, false, true)
	k.paint(M.C_STEEL_DARK, 0.56, 0.52, 0.44)
	M.smooth_pipe(k, [
		Vector3(-5.5, 7.6, -9.5), Vector3(-2.5, 7.6, -11.5),
		Vector3(0.5, 7.6, -11.5), Vector3(5.5, 7.6, -14.5),
	], 0.72, 0.9, 10 if k.lod == 0 else 6)

	# 5. 우측 전면 유리 커튼월 검수·전시동(X=+15.5, Z=-13.5) + A-프레임 청록 유리판 랙 6기
	var sh := Vector3(15.5, 0.14, -13.5)
	k.paint(Color("#dfe6ea"), 0.42, 0.35, 0.15)
	k.box(Vector3(10.2, 5.8, 8.6), sh + Vector3(0.0, 2.9, 0.0), 0.04)
	k.paint(Color("#2d5a78"), 0.45, 0.4, 0.2)
	k.box(Vector3(10.6, 0.45, 9.0), sh + Vector3(0.0, 5.95, 0.0), 0.02)
	k.lit_glass()
	k.box(Vector3(9.0, 3.8, 0.14), sh + Vector3(0.0, 3.0, -4.34), 0.0)
	k.box(Vector3(0.14, 3.8, 7.2), sh + Vector3(-5.14, 3.0, 0.0), 0.0)
	if k.lod == 0:
		k.paint(Color("#cad3d8"), 0.35, 0.6, 0.15)
		for i: int in range(5):
			k.box(Vector3(0.12, 4.0, 0.16), sh + Vector3(-4.4 + float(i) * 2.2, 3.0, -4.38), 0.0)
	# A-프레임 판유리 랙 6기(중앙~우측 마당)
	for i: int in range(6 if k.lod == 0 else 2):
		var rx: float = 7.5 + float(i % 3) * 4.4
		var rz: float = -3.8 + float(i / 3) * 4.2
		k.wood(M.C_WOOD_DARK)
		k.box(Vector3(3.0, 0.25, 1.8), Vector3(rx, 0.28, rz), 0.0)
		k.paint(Color("#69aec0"), 0.06, 0.12, 0.0)
		for s: float in [-1.0, 1.0]:
			k.at(Vector3(rx, 1.5, rz + s * 0.36), Vector3(-s * 0.14, 0.0, 0.0))
			k.box(Vector3(2.8, 2.2, 0.08), Vector3.ZERO, 0.0)
			k.home()

	M.fence_perimeter(k, 24.0, 24.0, 6.5, 2.0)
	_lamps_4(k, 21.2, 10.5)


# ==============================================================================
# 13. 정유소 둘째 모습 (ind_refinery_b) — 48m x 48m
# A(좌측 슬림 증류탑 3기 + 우전 구형탱크 3 + 우후 원통탱크 2)와 달리:
#   - 중앙~우측 초대형 유동촉매분해기(FCCU): 4단 철골 타워 속 쌍둥이 팽창 반응·재생기(28.5m)
#   - 좌측 후방 2x2 구형 LPG 압력 탱크 4기 클러스터 + 좌측 전면 원통 원유 탱크 3기 L자 배열
#   - 우측 후방 4셀 정유 냉각탑 + 우측 적백 굴뚝(31m) + 우측 전면 플레어 타워(27.5m) + L자 파이프랙
# ==============================================================================
static func _refinery_b(k: MeshKit) -> void:
	M.base_pad(k, 48.0, 48.0, M.C_CONCRETE_DARK, Color("#3c3f43"))

	if k.lod == 2:
		k.paint(M.C_STEEL_WALL, 0.45, 0.6, 0.3)
		k.lathe([[0.14, 3.2], [11.0, 3.2], [14.0, 4.4], [21.0, 4.4], [24.0, 2.0], [28.5, 1.2]], Vector3(6.5, 0.0, 1.5), "y", 12)
		for sp: Vector3 in [Vector3(-17.0, 0.14, 16.5), Vector3(-10.0, 0.14, 16.5), Vector3(-17.0, 0.14, 9.5), Vector3(-10.0, 0.14, 9.5)]:
			M.sphere_tank(k, sp, 2.6, M.C_WHITE_WALL)
		M.cyl_tank(k, Vector3(-15.5, 0.14, -12.0), 5.0, 7.6, M.C_WHITE_WALL, Color("#1f6eb5"))
		M.cyl_tank(k, Vector3(-3.5, 0.14, -14.5), 4.2, 6.8, M.C_WHITE_WALL, M.C_SAFETY_R)
		_cooling_tower(k, Vector3(14.5, 0.14, 16.5), 4, 3.0, 5.8, 5.4, 0.0)
		M.chimney(k, Vector3(19.0, 0.14, -7.5), 1.6, 0.82, 31.0, false, true)
		M.truss_tower(k, Vector3(18.5, 0.14, -17.5), 2.2, 0.8, 25.0, 2, M.C_STEEL_DARK)
		return

	M.ground_patch(k, Vector3(6.5, 0.0, 1.5), Vector2(18.0, 18.0), M.C_CONCRETE, 0.88)
	M.ground_patch(k, Vector3(-13.5, 0.0, 13.0), Vector2(16.0, 16.0), M.C_GRAVEL, 0.94)

	# 1. 중앙~우측 초대형 유동촉매분해기(FCCU, X=+6.5, Z=+1.5, 높이 28.5m)
	var fc := Vector3(6.5, 0.14, 1.5)
	# 4단 개방형 철골 구조 프레임(10.8m x 10.8m x 22m)
	M.truss_tower(k, fc, 10.8, 9.6, 22.0, 4 if k.lod == 0 else 2, Color("#3a4047"))
	for py: float in ([6.2, 12.2, 18.2, 22.2] if k.lod == 0 else [12.2, 22.2]):
		k.iron()
		k.box(Vector3(11.4, 0.24, 11.4), fc + Vector3(0.0, py, 0.0), 0.02)
		if k.lod == 0:
			k.glow(Color("#ffda82"), 0.85, true)
			for sx: float in [-5.4, 5.4]:
				for sz: float in [-5.4, 5.4]:
					k.ball(0.16, fc + Vector3(sx, py + 1.0, sz), 6)
			k.paint(M.C_SAFETY_Y, 0.5, 0.2, 0.3)
			for s: float in [-5.5, 5.5]:
				k.box(Vector3(11.2, 0.06, 0.06), fc + Vector3(0.0, py + 0.92, s), 0.0)
				k.box(Vector3(0.06, 0.06, 11.2), fc + Vector3(s, py + 0.92, 0.0), 0.0)
	# 중앙 대형 재생기(Regenerator, 팽창형 둥근 압력 용기) + 옆 촉매 반응기(Reactor)
	k.paint(Color("#c4ccd2"), 0.36, 0.68, 0.25)
	k.lathe([
		[0.4, 2.8], [8.5, 2.8], [11.5, 4.1], [18.5, 4.1],
		[21.2, 2.3], [24.8, 2.3], [26.8, 1.3], [28.4, 0.85],
	], fc + Vector3(-0.8, 0.0, 0.0), "y", 22 if k.lod == 0 else 10, 0.6)
	k.paint(Color("#8c969e"), 0.38, 0.68, 0.28)
	k.lathe([
		[2.0, 1.65], [14.5, 1.65], [16.5, 2.25], [22.0, 2.25], [23.8, 1.0],
	], fc + Vector3(3.4, 0.0, -2.2), "y", 16 if k.lod == 0 else 8, 0.6)
	# 대형 오버헤드 촉매 순환 U-배관 + 정상 항공장애등
	k.paint(M.C_SAFETY_R, 0.42, 0.48, 0.28)
	M.smooth_pipe(k, [
		fc + Vector3(-0.8, 27.6, 0.0), fc + Vector3(-0.8, 29.6, 0.0),
		fc + Vector3(3.4, 29.6, -2.2), fc + Vector3(3.4, 23.2, -2.2),
	], 0.52, 0.9, 10 if k.lod == 0 else 6)
	k.iron()
	k.cyl(0.07, 1.8, fc + Vector3(-0.8, 29.2, 0.0), "y", 6)
	k.glow(Color("#ff2820"), 0.95, true)
	k.ball(0.20, fc + Vector3(-0.8, 30.15, 0.0), 8)

	# 2. 좌측 후방 2x2 구형 LPG 압력 탱크 4기 클러스터 + 콘크리트 방유제
	var sph_cols: Array = [M.C_SAFETY_R, Color("#d48a1e"), Color("#1f6eb5"), M.C_SAFETY_R]
	var sph_pts: Array = [
		Vector3(-17.2, 0.14, 16.5), Vector3(-10.2, 0.14, 16.5),
		Vector3(-17.2, 0.14, 9.5), Vector3(-10.2, 0.14, 9.5),
	]
	for i: int in range(4):
		M.sphere_tank(k, sph_pts[i], 2.55, M.C_WHITE_WALL, sph_cols[i])
	k.paint(M.C_CONCRETE, 0.88, 0.0, 0.45)
	k.box(Vector3(16.0, 1.2, 0.4), Vector3(-13.7, 0.74, 20.5), 0.02)
	k.box(Vector3(16.0, 1.2, 0.4), Vector3(-13.7, 0.74, 5.5), 0.02)
	k.box(Vector3(0.4, 1.2, 15.0), Vector3(-21.5, 0.74, 13.0), 0.02)

	# 3. 좌측 전면 대형 원통 원유·제품 저장 탱크 3기(L자 배치)
	M.cyl_tank(k, Vector3(-15.5, 0.14, -12.5), 5.0, 7.6, M.C_WHITE_WALL, Color("#1f6eb5"))
	M.cyl_tank(k, Vector3(-3.5, 0.14, -14.5), 4.2, 6.8, M.C_WHITE_WALL, M.C_SAFETY_R)
	M.cyl_tank(k, Vector3(-16.5, 0.14, -1.5), 3.6, 8.8, Color("#e4e8ec"), Color("#d48a1e"))

	# 4. 우측 후방 4셀 정유 냉각탑 + 우측 적백 굴뚝(31m) + 우측 전면 플레어 스택(27.5m) + 제어실
	_cooling_tower(k, Vector3(13.5, 0.14, 16.5), 4, 3.1, 5.8, 5.4, 0.0)
	M.chimney(k, Vector3(19.0, 0.14, -7.5), 1.62, 0.82, 31.0, false, true)
	k.paint(M.C_STEEL_DARK, 0.55, 0.55, 0.42)
	M.smooth_pipe(k, [fc + Vector3(5.2, 5.2, -3.5), Vector3(16.0, 5.2, -7.5), Vector3(19.0, 5.2, -7.5)], 0.68, 0.9, 10 if k.lod == 0 else 6)
	# 플레어 타워(우측 앞)
	var fl := Vector3(18.5, 0.14, -17.5)
	M.truss_tower(k, fl, 2.2, 0.85, 24.5, 5 if k.lod == 0 else 2, M.C_STEEL_DARK)
	k.steel()
	k.cyl(0.22, 26.2, fl + Vector3(0.0, 13.1, 0.0), "y", 10)
	k.glow(Color("#ff7e1c"), 1.0, false)
	k.cone(0.58, 0.08, 2.1, fl + Vector3(0.0, 27.1, 0.0), "y", 10)
	# 중앙 앞 제어동 + L자 파이프랙
	k.paint(M.C_WHITE_WALL, 0.62, 0.08, 0.22)
	k.box(Vector3(7.6, 4.4, 6.2), Vector3(8.5, 2.34, -16.5), 0.03)
	k.livery(1, 0.36, 0.12, 0.2)
	k.box(Vector3(7.8, 0.65, 6.4), Vector3(8.5, 4.35, -16.5), 0.01)
	M.window_recess_z(k, -1.0, 8.5, 2.8, -19.6, 5.4, 1.5, true)
	M.pipe_rack(k, Vector3(-9.5, 0.14, -6.2), Vector3(16.5, 0.14, -6.2), 4.8, 4, [M.C_GALV, M.C_SAFETY_R, M.C_SAFETY_Y, Color("#1f6eb5")])
	M.pipe_rack(k, Vector3(-3.2, 0.14, -6.2), Vector3(-3.2, 0.14, 16.5), 4.8, 3, [M.C_GALV, M.C_SAFETY_Y, M.C_STEEL_WALL])

	M.fence_perimeter(k, 24.0, 24.0, 6.5, 2.2)
	_lamps_4(k, 21.5, 11.0)


# ==============================================================================
# 14. 컨테이너 기지 둘째 모습 (ind_container_hub_b) — 48m x 48m
# A(남북 레일 + 청색 좌측 갠트리 2기 + 우전 낮은 오피스)와 달리:
#   - 후방 동서(X축) 철도 인입선을 가로지르는 90도 회전 주황·적색 대형 갠트리 크레인 2기
#   - 좌측 전면 대형 화물 환적 창고(CFS 아치형 물류동, 도크 4베이)
#   - 중앙 동서 방향 3단 컬러 컨테이너 적치 + 우측 2단 캣워크 백색 냉동(Reefer) 컨테이너 랙
#   - 우측 전면 13m 고가 유리 관제탑 + 전면 야드 리치스태커(컨테이너 하역 장비)
# ==============================================================================
static func _container_hub_b(k: MeshKit) -> void:
	M.base_pad(k, 48.0, 48.0, Color("#74787c"), Color("#4b4e52"))

	if k.lod == 2:
		M.gantry_crane(k, Vector3(-10.0, 0.14, 9.5), 20.0, 15.2, 0.0, Color("#d4511e"), PI * 0.5, 0.0)
		M.gantry_crane(k, Vector3(10.0, 0.14, 9.5), 20.0, 15.2, 0.0, Color("#d4511e"), PI * 0.5, 0.0)
		_barrel_hall(k, Vector3(-11.5, 0.14, -12.0), 12.0, 6.2, 2.2, 20.0, Color("#5f7488"), Color("#394652"), PI * 0.5, false, false)
		k.paint(Color("#b8332a"), 0.5, 0.3, 0.2)
		k.box(Vector3(24.0, 5.2, 8.0), Vector3(0.0, 2.74, 6.0), 0.0)
		k.paint(M.C_WHITE_WALL, 0.5, 0.2, 0.2)
		k.box(Vector3(4.5, 13.0, 4.5), Vector3(18.0, 6.64, -17.0), 0.0)
		return

	M.ground_patch(k, Vector3(0.0, 0.0, -15.5), Vector2(44.0, 12.0), M.C_ASPHALT, 0.9)
	# 후방 동서(X축) 철도 인입선 + 90도 회전 크레인 주행 레일 2줄
	M.rail_spur(k, Vector3(-22.5, 0.14, 15.5), Vector3(22.5, 0.14, 15.5))
	k.steel()
	for rz: float in [-0.5, 19.5]:
		k.box(Vector3(42.0, 0.14, 0.22), Vector3(0.0, 0.21, rz), 0.0)

	# 1. 90도 회전(Z축 스팬) 주황·적색 대형 야드 갠트리 크레인 2기(X=-10.0, +10.0, Z=+9.5)
	M.gantry_crane(k, Vector3(-10.0, 0.14, 9.5), 20.0, 15.4, 0.0, Color("#d4511e"), PI * 0.5, -3.2)
	M.gantry_crane(k, Vector3(10.0, 0.14, 9.5), 20.0, 15.4, 0.0, Color("#d4511e"), PI * 0.5, 3.8)

	# 2. 동서 방향(yaw=PI/2) 40ft 컬러풀 해상 컨테이너 다단 적치 블록
	var palette: Array = [
		Color("#1e5b8c"), Color("#b8332a"), Color("#2c7a4b"),
		Color("#d6891f"), Color("#d6dadf"), Color("#8c3f2b"),
	]
	var stacks: Array = [
		# 크레인 스팬 내부 동서 적치 블록(2열 x 3열)
		[Vector3(-12.5, 0.14, 3.0), 3, 0], [Vector3(-12.5, 0.14, 6.2), 2, 1], [Vector3(-12.5, 0.14, 9.4), 3, 2],
		[Vector3(0.0, 0.14, 3.0), 2, 3], [Vector3(0.0, 0.14, 6.2), 3, 4], [Vector3(0.0, 0.14, 9.4), 2, 5],
		[Vector3(12.5, 0.14, 3.0), 3, 2], [Vector3(12.5, 0.14, 6.2), 2, 0], [Vector3(12.5, 0.14, 9.4), 3, 1],
	]
	for st: Array in stacks:
		var bp: Vector3 = st[0]
		var tiers: int = st[1] if k.lod == 0 else mini(2, int(st[1]))
		var ci: int = st[2]
		for t: int in range(tiers):
			M.container_box(k, bp + Vector3(0.0, float(t) * 2.62, 0.0), 11.4, palette[(ci + t) % palette.size()], PI * 0.5)

	# 3. 좌측 전면 화물 환적 창고(CFS Freight Warehouse, X=-12.0, Z=-12.0)
	_barrel_hall(k, Vector3(-12.0, 0.14, -12.0), 11.2, 6.0, 2.2, 20.0, Color("#5d7286"), Color("#374450"), PI * 0.5, true, true)
	k.livery(1, 0.36, 0.12, 0.22)
	k.box(Vector3(20.2, 0.75, 0.14), Vector3(-12.0, 5.4, -17.68), 0.01)
	for dx: float in [-17.5, -12.0, -6.5]:
		M.industrial_door_z(k, Vector3(dx, 0.14, -17.6), -1.0, 3.8, 3.8)

	# 4. 우측 중앙 백색 냉동(Reefer) 컨테이너 전용 구역 + 2단 점검 캣워크 랙
	for i: int in range(3):
		var cz: float = -4.2 - float(i) * 3.1
		M.container_box(k, Vector3(14.5, 0.14, cz), 11.2, Color("#e8ecef"), PI * 0.5)
		if k.lod == 0:
			M.container_box(k, Vector3(14.5, 2.76, cz), 11.2, Color("#dfe6ea"), PI * 0.5)
	if k.lod < 2:
		k.paint(M.C_STEEL_DARK, 0.55, 0.58, 0.4)
		for sz: float in [-11.4, -2.8]:
			k.box(Vector3(0.24, 5.4, 0.24), Vector3(8.4, 2.84, sz), 0.0)
		k.box(Vector3(1.1, 0.18, 9.2), Vector3(8.4, 3.0, -7.1), 0.0)
		k.box(Vector3(1.1, 0.18, 9.2), Vector3(8.4, 5.4, -7.1), 0.0)

	# 5. 우측 전면 13m 고가 유리 관제탑(Control Tower, X=+18.0, Z=-17.5)
	var ct := Vector3(18.0, 0.14, -17.5)
	k.paint(M.C_CONCRETE, 0.82, 0.0, 0.35)
	k.box(Vector3(4.2, 9.2, 4.2), ct + Vector3(0.0, 4.6, 0.0), 0.04)
	k.paint(M.C_WHITE_WALL, 0.48, 0.15, 0.2)
	k.box(Vector3(6.8, 3.4, 6.2), ct + Vector3(0.0, 10.9, 0.0), 0.04)
	k.livery(1, 0.36, 0.12, 0.2)
	k.box(Vector3(7.0, 0.65, 6.4), ct + Vector3(0.0, 9.45, 0.0), 0.01)
	M.window_recess_z(k, -1.0, ct.x, ct.y + 11.1, ct.z - 3.1, 5.4, 1.8, true)
	M.window_recess_z(k, 1.0, ct.x, ct.y + 11.1, ct.z + 3.1, 5.4, 1.8, true)
	if k.lod == 0:
		M.window_recess_x(k, -1.0, ct.x - 3.4, ct.y + 11.1, ct.z, 4.8, 1.8, true)
		M.window_recess_x(k, 1.0, ct.x + 3.4, ct.y + 11.1, ct.z, 4.8, 1.8, true)
	k.iron()
	k.cyl(0.08, 2.0, ct + Vector3(0.0, 13.6, 0.0), "y", 6)
	k.glow(Color("#ff2820"), 0.95, true)
	k.ball(0.18, ct + Vector3(0.0, 14.65, 0.0), 8)

	# 6. 전면 야드 리치스태커(Reach Stacker, 컨테이너 하역 중, LOD 0 전용)
	if k.lod == 0:
		var rs := Vector3(4.2, 0.14, -15.5)
		k.rubber()
		for dz: float in [-2.2, 2.2]:
			k.cyl(0.82, 3.0, rs + Vector3(0.0, 0.82, dz), "x", 14, 0.06)
		k.paint(Color("#d9981c"), 0.42, 0.25, 0.3)
		k.box(Vector3(2.8, 1.4, 6.2), rs + Vector3(0.0, 1.6, 0.2), 0.05)
		k.paint(Color("#c43822"), 0.42, 0.22, 0.3)
		k.box(Vector3(2.4, 1.2, 2.4), rs + Vector3(0.0, 2.8, 1.6), 0.04)
		k.lit_glass()
		k.box(Vector3(1.6, 1.2, 1.6), rs + Vector3(0.0, 2.8, -0.8), 0.0)
		k.paint(M.C_STEEL_DARK, 0.5, 0.6, 0.35)
		k.tube([rs + Vector3(0.0, 2.4, 2.2), rs + Vector3(0.0, 6.6, -4.4)], 0.32, 6)
		# 들어올린 20ft 청색 컨테이너
		M.container_box(k, rs + Vector3(0.0, 3.6, -4.8), 6.0, Color("#1e5b8c"), PI * 0.5)

	M.fence_perimeter(k, 24.0, 24.0, 7.0, 2.2)
	_lamps_4(k, 21.5, 13.0)


# ==============================================================================
# 11. 제지 공장 둘째 모습 (ind_paper_mill_b) — 48m x 48m
# A(후방 동서 초지기동 + 좌전 통나무 갠트리 + 우측 단일 침전지)와 달리:
#   - 우측 남북(Z축) 관통 초대형 아치형 초지기동(길이 34m) + 중앙 후방 회수 보일러 타워(22m)·쌍굴뚝
#   - 좌측 전면 쌍둥이 원형 폐수 침전지(Clarifier Basins, 반지름 5.2m x 2)
#   - 좌측 후방 거대 황금 우드칩 야적 더미 + 고압 펄프 증해탑(19.5m) + 고가 칩 컨베이어 + 대형 종이 롤 야적
# ==============================================================================
static func _paper_mill_b(k: MeshKit) -> void:
	M.base_pad(k, 48.0, 48.0, M.C_CONCRETE, M.C_CONCRETE_DARK)

	if k.lod == 2:
		_barrel_hall(k, Vector3(13.5, 0.14, 1.5), 13.5, 8.8, 3.2, 34.0, Color("#7d978c"), Color("#3c5048"), 0.0, false, false)
		k.paint(Color("#9aaea4"), 0.65, 0.15, 0.35)
		k.box(Vector3(9.5, 20.5, 9.5), Vector3(0.0, 10.39, 13.5), 0.0)
		_clarifier_basin(k, Vector3(-15.5, 0.14, -12.5), 5.2, 2.0, Color("#3f635a"))
		_clarifier_basin(k, Vector3(-4.0, 0.14, -13.5), 4.8, 2.0, Color("#3f635a"))
		M.silo(k, Vector3(-10.5, 0.14, 12.5), 2.4, 18.5, Color("#cdd3cf"), true)
		M.cargo_pile(k, Vector3(-16.5, 0.14, 12.0), Vector2(10.5, 11.5), 5.2, Color("#c79b52"), 101, false)
		M.chimney(k, Vector3(4.5, 0.14, 19.2), 1.45, 0.8, 29.5, false, true)
		M.chimney(k, Vector3(-3.5, 0.14, 19.2), 1.2, 0.68, 24.5, false, true)
		return

	M.ground_patch(k, Vector3(-15.5, 0.0, 12.0), Vector2(15.0, 18.0), Color("#7d6b4c"), 0.94)
	M.ground_patch(k, Vector3(1.0, 0.0, -4.0), Vector2(12.0, 16.0), M.C_ASPHALT, 0.9)

	# 1. 우측 남북 관통 초대형 아치형 초지기동(Paper Machine Hall, X=+13.5, Z=+1.5, 길이 34m)
	_barrel_hall(k, Vector3(13.5, 0.14, 1.5), 13.5, 8.8, 3.2, 34.0, Color("#7c968b"), Color("#394d45"), 0.0, true, true)
	k.livery(1, 0.38, 0.12, 0.24)
	k.box(Vector3(0.16, 0.9, 34.2), Vector3(6.68, 7.9, 1.5), 0.01)
	k.box(Vector3(0.16, 0.9, 34.2), Vector3(20.32, 7.9, 1.5), 0.01)
	M.industrial_door_z(k, Vector3(13.5, 0.14, -15.5), -1.0, 5.2, 4.8)
	# 초지기동 지붕 증기 배출 후드 4기
	for vz: float in [-9.0, -2.0, 5.0, 12.0]:
		k.paint(M.C_GALV, 0.44, 0.68, 0.28)
		k.cyl(0.75, 1.3, Vector3(13.5, 14.1, vz), "y", 10)
		k.cone(1.0, 0.16, 0.48, Vector3(13.5, 14.95, vz), "y", 10)

	# 2. 중앙 후방 21m 회수 보일러 타워(Recovery Boiler) + 쌍둥이 적백 굴뚝(29.5m + 24.5m)
	k.paint(Color("#9aaea4"), 0.62, 0.18, 0.34)
	k.box(Vector3(9.4, 20.5, 9.2), Vector3(0.0, 10.39, 12.5), 0.04)
	k.paint(Color("#43544c"), 0.58, 0.32, 0.35)
	k.box(Vector3(9.8, 0.55, 9.6), Vector3(0.0, 20.8, 12.5), 0.02)
	for wy: float in [6.5, 12.0, 17.5]:
		M.window_recess_z(k, -1.0, 0.0, wy, 7.9, 6.2, 1.6, true)
		if k.lod == 0:
			M.window_recess_z(k, 1.0, 0.0, wy, 17.1, 6.2, 1.6, true)
	M.chimney(k, Vector3(4.5, 0.14, 19.2), 1.48, 0.80, 29.5, false, true)
	M.chimney(k, Vector3(-3.5, 0.14, 19.2), 1.22, 0.68, 24.5, false, true)
	k.paint(M.C_STEEL_DARK, 0.55, 0.55, 0.42)
	M.smooth_pipe(k, [Vector3(2.8, 11.0, 16.5), Vector3(4.5, 11.0, 19.2)], 0.65, 0.6, 8)
	M.smooth_pipe(k, [Vector3(-2.2, 10.0, 16.5), Vector3(-3.5, 10.0, 19.2)], 0.55, 0.6, 8)

	# 3. 좌측 전면 쌍둥이 원형 폐수 침전지(Clarifier Basins, X=-15.5, Z=-12.5 / X=-4.0, Z=-13.5)
	_clarifier_basin(k, Vector3(-15.5, 0.14, -12.5), 5.2, 2.0, Color("#3e645a"), 0.45)
	_clarifier_basin(k, Vector3(-4.0, 0.14, -13.5), 4.8, 2.0, Color("#466e62"), -0.85)
	M.pipe_rack(k, Vector3(-15.5, 0.14, -6.5), Vector3(6.2, 0.14, -6.5), 4.5, 3, [Color("#7c968b"), M.C_GALV, M.C_SAFETY_Y])

	# 4. 좌측 후방 거대 우드칩 야적 더미 + 고압 펄프 증해탑 2기 + 고가 칩 컨베이어
	M.cargo_pile(k, Vector3(-17.0, 0.14, 13.0), Vector2(10.5, 12.0), 5.2, Color("#c79b52"), 101, true)
	M.silo(k, Vector3(-9.5, 0.14, 12.5), 2.35, 18.5, Color("#cfd5d1"), true)
	M.silo(k, Vector3(-9.5, 0.14, 5.8), 1.95, 14.5, Color("#b9c4be"), true)
	M.conveyor(k, Vector3(-15.5, 2.5, 7.2), Vector3(-9.5, 19.4, 12.0), 1.5, true, 1)
	M.pipe_rack(k, Vector3(-7.0, 0.14, 11.5), Vector3(6.5, 0.14, 11.5), 8.2, 3, [Color("#d0d6d2"), Color("#7c968b"), M.C_SAFETY_Y])

	# 5. 중앙 전면 점보 백색 종이 롤 출하 야적장 + 캐노피
	for i: int in range(8 if k.lod == 0 else 4):
		var rx: float = -1.8 + float(i % 2) * 2.5
		var rz: float = -4.2 + float(i / 2) * 2.5
		k.paint(Color("#efede6"), 0.8, 0.0, 0.1)
		k.cyl(0.95, 2.2, Vector3(rx, 1.24, rz), "y", 16 if k.lod == 0 else 8, 0.05)
		k.paint(Color("#6b4a2f"), 0.8, 0.0, 0.2)
		k.cyl(0.18, 2.25, Vector3(rx, 1.24, rz), "y", 8)

	M.fence_perimeter(k, 24.0, 24.0, 6.5, 2.0)
	_lamps_4(k, 21.2, 10.5)


# ==============================================================================
# 12. 유리 공장 둘째 모습 (ind_glass_works_b) — 48m x 48m
# A(후방 용융동 + 전면 평지붕 + 우측 쌍굴뚝·사일로)와 달리:
#   - 좌측 전면 높은 용융 가마동(뜨거운 주황 용융창) + 후방 동서 관통 플로트 유리 서냉·절단동(L자 연결)
#   - 중앙 전면 어긋난 쌍둥이 굴뚝(31m + 25.5m) + 고가 연도 덕트
#   - 좌측 후방 원형 배치 하우스 타워(18m) + 규사 더미 + 우측 전면 유리 커튼월 검수·전시동 + A-프레임 유리판 랙
# ==============================================================================
static func _glass_works_b(k: MeshKit) -> void:
	M.base_pad(k, 48.0, 48.0, M.C_CONCRETE, M.C_CONCRETE_DARK)

	if k.lod == 2:
		M.gabled_hall(k, Vector3(-12.5, 0.14, -4.5), 14.5, 9.8, 3.6, 19.0, Color("#778592"), Color("#434e59"), false, 0.0, false)
		B.hall(k, Vector3(3.5, 0.14, 13.5), Vector3(31.0, 6.6, 12.0), Color("#c6d4dc"), Color("#2f5f80"), 5, 0, false)
		M.silo(k, Vector3(-17.5, 0.14, 14.5), 3.2, 16.5, Color("#d4d8da"), true)
		M.chimney(k, Vector3(0.5, 0.14, -11.5), 1.25, 0.72, 31.0, true, false)
		M.chimney(k, Vector3(5.5, 0.14, -14.5), 1.15, 0.65, 25.5, false, true)
		k.paint(Color("#69a6ba"), 0.1, 0.2, 0.0)
		k.box(Vector3(10.0, 5.5, 8.5), Vector3(15.5, 2.9, -12.5), 0.0)
		return

	M.ground_patch(k, Vector3(11.0, 0.0, -4.0), Vector2(20.0, 14.0), M.C_ASPHALT, 0.9)

	# 1. 좌측 전면 고온 용융 가마동(Furnace Crown Hall, X=-12.5, Z=-4.5)
	M.gabled_hall(k, Vector3(-12.5, 0.14, -4.5), 14.5, 9.8, 3.6, 19.0, Color("#768491"), Color("#3f4a55"), true, 0.0, true)
	# 용융로 적열 관측창(전면 및 우측)
	k.glow(Color("#ff8424"), 0.92, false)
	for gz: float in [-9.5, -4.5, 0.5]:
		k.box(Vector3(0.14, 1.5, 2.8), Vector3(-5.18, 6.2, gz), 0.0)
	M.industrial_door_z(k, Vector3(-12.5, 0.14, -14.0), -1.0, 4.4, 4.4, Color("#ff761e"))

	# 2. 후방 동서 관통 플로트 유리 서냉·절단동(X=+3.5, Z=+13.5, 길이 31m) + 청록 유리 채광 척추
	B.hall(k, Vector3(3.5, 0.14, 13.5), Vector3(31.0, 6.6, 12.0), Color("#c8d5dd"), Color("#2f5f80"), 7, 2, true)
	k.livery(1, 0.36, 0.1, 0.18)
	k.box(Vector3(31.2, 0.85, 0.14), Vector3(3.5, 5.8, 7.36), 0.0)
	# 지붕 중앙 연속 청록 유리 채광 천창
	k.paint(Color("#5da2b8"), 0.08, 0.15, 0.0)
	k.at(Vector3(3.5, 7.05, 13.5), Vector3(0.0, PI * 0.5, 0.0))
	k.extrude([Vector2(-2.2, 0.0), Vector2(2.2, 0.0), Vector2(0.0, 1.6)], -13.5, 13.5, 0.3)
	k.home()

	# 3. 좌측 후방 원형 배치 하우스 타워(16.5m) + 보조 규사 사일로 2기 + 원료 컨베이어 + 규사 더미
	M.silo(k, Vector3(-17.5, 0.14, 14.5), 3.1, 16.5, Color("#d4d9dc"), true)
	M.silo(k, Vector3(-17.5, 0.14, 7.6), 1.85, 12.0, Color("#bcc5cc"), true)
	k.paint(Color("#365f7c"), 0.45, 0.3, 0.25)
	k.box(Vector3(4.6, 2.2, 4.6), Vector3(-17.5, 18.2, 14.5), 0.03)
	M.conveyor(k, Vector3(-16.0, 17.0, 12.5), Vector3(-12.5, 10.6, 3.8), 1.5, true, 1)
	M.cargo_pile(k, Vector3(-17.0, 0.14, -17.5), Vector2(9.0, 6.8), 3.4, Color("#dfd2b0"), 127, true)

	# 4. 중앙 전면 어긋난 쌍둥이 굴뚝(31m 적벽돌 + 25.5m 적백 강철) + 고가 연도 덕트
	M.chimney(k, Vector3(0.5, 0.14, -11.5), 1.28, 0.72, 31.0, true, false)
	M.chimney(k, Vector3(5.5, 0.14, -14.5), 1.15, 0.65, 25.5, false, true)
	k.paint(M.C_STEEL_DARK, 0.56, 0.52, 0.44)
	M.smooth_pipe(k, [
		Vector3(-5.5, 7.6, -9.5), Vector3(-2.5, 7.6, -11.5),
		Vector3(0.5, 7.6, -11.5), Vector3(5.5, 7.6, -14.5),
	], 0.72, 0.9, 10 if k.lod == 0 else 6)

	# 5. 우측 전면 유리 커튼월 검수·전시동(X=+15.5, Z=-13.5) + A-프레임 청록 유리판 랙 6기
	var sh := Vector3(15.5, 0.14, -13.5)
	k.paint(Color("#dfe6ea"), 0.42, 0.35, 0.15)
	k.box(Vector3(10.2, 5.8, 8.6), sh + Vector3(0.0, 2.9, 0.0), 0.04)
	k.paint(Color("#2d5a78"), 0.45, 0.4, 0.2)
	k.box(Vector3(10.6, 0.45, 9.0), sh + Vector3(0.0, 5.95, 0.0), 0.02)
	k.lit_glass()
	k.box(Vector3(9.0, 3.8, 0.14), sh + Vector3(0.0, 3.0, -4.34), 0.0)
	k.box(Vector3(0.14, 3.8, 7.2), sh + Vector3(-5.14, 3.0, 0.0), 0.0)
	if k.lod == 0:
		k.paint(Color("#cad3d8"), 0.35, 0.6, 0.15)
		for i: int in range(5):
			k.box(Vector3(0.12, 4.0, 0.16), sh + Vector3(-4.4 + float(i) * 2.2, 3.0, -4.38), 0.0)
	# A-프레임 판유리 랙 6기(중앙~우측 마당)
	for i: int in range(6 if k.lod == 0 else 2):
		var rx: float = 7.5 + float(i % 3) * 4.4
		var rz: float = -3.8 + float(i / 3) * 4.2
		k.wood(M.C_WOOD_DARK)
		k.box(Vector3(3.0, 0.25, 1.8), Vector3(rx, 0.28, rz), 0.0)
		k.paint(Color("#69aec0"), 0.06, 0.12, 0.0)
		for s: float in [-1.0, 1.0]:
			k.at(Vector3(rx, 1.5, rz + s * 0.36), Vector3(-s * 0.14, 0.0, 0.0))
			k.box(Vector3(2.8, 2.2, 0.08), Vector3.ZERO, 0.0)
			k.home()

	M.fence_perimeter(k, 24.0, 24.0, 6.5, 2.0)
	_lamps_4(k, 21.2, 10.5)


# ==============================================================================
# 13. 정유소 둘째 모습 (ind_refinery_b) — 48m x 48m
# A(좌측 슬림 증류탑 3기 + 우전 구형탱크 3 + 우후 원통탱크 2)와 달리:
#   - 중앙~우측 초대형 유동촉매분해기(FCCU): 4단 철골 타워 속 쌍둥이 팽창 반응·재생기(28.5m)
#   - 좌측 후방 2x2 구형 LPG 압력 탱크 4기 클러스터 + 좌측 전면 원통 원유 탱크 3기 L자 배열
#   - 우측 후방 4셀 정유 냉각탑 + 우측 적백 굴뚝(31m) + 우측 전면 플레어 타워(27.5m) + L자 파이프랙
# ==============================================================================
static func _refinery_b(k: MeshKit) -> void:
	M.base_pad(k, 48.0, 48.0, M.C_CONCRETE_DARK, Color("#3c3f43"))

	if k.lod == 2:
		k.paint(M.C_STEEL_WALL, 0.45, 0.6, 0.3)
		k.lathe([[0.14, 3.2], [11.0, 3.2], [14.0, 4.4], [21.0, 4.4], [24.0, 2.0], [28.5, 1.2]], Vector3(6.5, 0.0, 1.5), "y", 12)
		for sp: Vector3 in [Vector3(-17.0, 0.14, 16.5), Vector3(-10.0, 0.14, 16.5), Vector3(-17.0, 0.14, 9.5), Vector3(-10.0, 0.14, 9.5)]:
			M.sphere_tank(k, sp, 2.6, M.C_WHITE_WALL)
		M.cyl_tank(k, Vector3(-15.5, 0.14, -12.0), 5.0, 7.6, M.C_WHITE_WALL, Color("#1f6eb5"))
		M.cyl_tank(k, Vector3(-3.5, 0.14, -14.5), 4.2, 6.8, M.C_WHITE_WALL, M.C_SAFETY_R)
		_cooling_tower(k, Vector3(14.5, 0.14, 16.5), 4, 3.0, 5.8, 5.4, 0.0)
		M.chimney(k, Vector3(19.0, 0.14, -7.5), 1.6, 0.82, 31.0, false, true)
		M.truss_tower(k, Vector3(18.5, 0.14, -17.5), 2.2, 0.8, 25.0, 2, M.C_STEEL_DARK)
		return

	M.ground_patch(k, Vector3(6.5, 0.0, 1.5), Vector2(18.0, 18.0), M.C_CONCRETE, 0.88)
	M.ground_patch(k, Vector3(-13.5, 0.0, 13.0), Vector2(16.0, 16.0), M.C_GRAVEL, 0.94)

	# 1. 중앙~우측 초대형 유동촉매분해기(FCCU, X=+6.5, Z=+1.5, 높이 28.5m)
	var fc := Vector3(6.5, 0.14, 1.5)
	# 4단 개방형 철골 구조 프레임(10.8m x 10.8m x 22m)
	M.truss_tower(k, fc, 10.8, 9.6, 22.0, 4 if k.lod == 0 else 2, Color("#3a4047"))
	for py: float in ([6.2, 12.2, 18.2, 22.2] if k.lod == 0 else [12.2, 22.2]):
		k.iron()
		k.box(Vector3(11.4, 0.24, 11.4), fc + Vector3(0.0, py, 0.0), 0.02)
		if k.lod == 0:
			k.glow(Color("#ffda82"), 0.85, true)
			for sx: float in [-5.4, 5.4]:
				for sz: float in [-5.4, 5.4]:
					k.ball(0.16, fc + Vector3(sx, py + 1.0, sz), 6)
			k.paint(M.C_SAFETY_Y, 0.5, 0.2, 0.3)
			for s: float in [-5.5, 5.5]:
				k.box(Vector3(11.2, 0.06, 0.06), fc + Vector3(0.0, py + 0.92, s), 0.0)
				k.box(Vector3(0.06, 0.06, 11.2), fc + Vector3(s, py + 0.92, 0.0), 0.0)
	# 중앙 대형 재생기(Regenerator, 팽창형 둥근 압력 용기) + 옆 촉매 반응기(Reactor)
	k.paint(Color("#c4ccd2"), 0.36, 0.68, 0.25)
	k.lathe([
		[0.4, 2.8], [8.5, 2.8], [11.5, 4.1], [18.5, 4.1],
		[21.2, 2.3], [24.8, 2.3], [26.8, 1.3], [28.4, 0.85],
	], fc + Vector3(-0.8, 0.0, 0.0), "y", 22 if k.lod == 0 else 10, 0.6)
	k.paint(Color("#8c969e"), 0.38, 0.68, 0.28)
	k.lathe([
		[2.0, 1.65], [14.5, 1.65], [16.5, 2.25], [22.0, 2.25], [23.8, 1.0],
	], fc + Vector3(3.4, 0.0, -2.2), "y", 16 if k.lod == 0 else 8, 0.6)
	# 대형 오버헤드 촉매 순환 U-배관 + 정상 항공장애등
	k.paint(M.C_SAFETY_R, 0.42, 0.48, 0.28)
	M.smooth_pipe(k, [
		fc + Vector3(-0.8, 27.6, 0.0), fc + Vector3(-0.8, 29.6, 0.0),
		fc + Vector3(3.4, 29.6, -2.2), fc + Vector3(3.4, 23.2, -2.2),
	], 0.52, 0.9, 10 if k.lod == 0 else 6)
	k.iron()
	k.cyl(0.07, 1.8, fc + Vector3(-0.8, 29.2, 0.0), "y", 6)
	k.glow(Color("#ff2820"), 0.95, true)
	k.ball(0.20, fc + Vector3(-0.8, 30.15, 0.0), 8)

	# 2. 좌측 후방 2x2 구형 LPG 압력 탱크 4기 클러스터 + 콘크리트 방유제
	var sph_cols: Array = [M.C_SAFETY_R, Color("#d48a1e"), Color("#1f6eb5"), M.C_SAFETY_R]
	var sph_pts: Array = [
		Vector3(-17.2, 0.14, 16.5), Vector3(-10.2, 0.14, 16.5),
		Vector3(-17.2, 0.14, 9.5), Vector3(-10.2, 0.14, 9.5),
	]
	for i: int in range(4):
		M.sphere_tank(k, sph_pts[i], 2.55, M.C_WHITE_WALL, sph_cols[i])
	k.paint(M.C_CONCRETE, 0.88, 0.0, 0.45)
	k.box(Vector3(16.0, 1.2, 0.4), Vector3(-13.7, 0.74, 20.5), 0.02)
	k.box(Vector3(16.0, 1.2, 0.4), Vector3(-13.7, 0.74, 5.5), 0.02)
	k.box(Vector3(0.4, 1.2, 15.0), Vector3(-21.5, 0.74, 13.0), 0.02)

	# 3. 좌측 전면 대형 원통 원유·제품 저장 탱크 3기(L자 배치)
	M.cyl_tank(k, Vector3(-15.5, 0.14, -12.5), 5.0, 7.6, M.C_WHITE_WALL, Color("#1f6eb5"))
	M.cyl_tank(k, Vector3(-3.5, 0.14, -14.5), 4.2, 6.8, M.C_WHITE_WALL, M.C_SAFETY_R)
	M.cyl_tank(k, Vector3(-16.5, 0.14, -1.5), 3.6, 8.8, Color("#e4e8ec"), Color("#d48a1e"))

	# 4. 우측 후방 4셀 정유 냉각탑 + 우측 적백 굴뚝(31m) + 우측 전면 플레어 스택(27.5m) + 제어실
	_cooling_tower(k, Vector3(13.5, 0.14, 16.5), 4, 3.1, 5.8, 5.4, 0.0)
	M.chimney(k, Vector3(19.0, 0.14, -7.5), 1.62, 0.82, 31.0, false, true)
	k.paint(M.C_STEEL_DARK, 0.55, 0.55, 0.42)
	M.smooth_pipe(k, [fc + Vector3(5.2, 5.2, -3.5), Vector3(16.0, 5.2, -7.5), Vector3(19.0, 5.2, -7.5)], 0.68, 0.9, 10 if k.lod == 0 else 6)
	# 플레어 타워(우측 앞)
	var fl := Vector3(18.5, 0.14, -17.5)
	M.truss_tower(k, fl, 2.2, 0.85, 24.5, 5 if k.lod == 0 else 2, M.C_STEEL_DARK)
	k.steel()
	k.cyl(0.22, 26.2, fl + Vector3(0.0, 13.1, 0.0), "y", 10)
	k.glow(Color("#ff7e1c"), 1.0, false)
	k.cone(0.58, 0.08, 2.1, fl + Vector3(0.0, 27.1, 0.0), "y", 10)
	# 중앙 앞 제어동 + L자 파이프랙
	k.paint(M.C_WHITE_WALL, 0.62, 0.08, 0.22)
	k.box(Vector3(7.6, 4.4, 6.2), Vector3(8.5, 2.34, -16.5), 0.03)
	k.livery(1, 0.36, 0.12, 0.2)
	k.box(Vector3(7.8, 0.65, 6.4), Vector3(8.5, 4.35, -16.5), 0.01)
	M.window_recess_z(k, -1.0, 8.5, 2.8, -19.6, 5.4, 1.5, true)
	M.pipe_rack(k, Vector3(-9.5, 0.14, -6.2), Vector3(16.5, 0.14, -6.2), 4.8, 4, [M.C_GALV, M.C_SAFETY_R, M.C_SAFETY_Y, Color("#1f6eb5")])
	M.pipe_rack(k, Vector3(-3.2, 0.14, -6.2), Vector3(-3.2, 0.14, 16.5), 4.8, 3, [M.C_GALV, M.C_SAFETY_Y, M.C_STEEL_WALL])

	M.fence_perimeter(k, 24.0, 24.0, 6.5, 2.2)
	_lamps_4(k, 21.5, 11.0)


# ==============================================================================
# 14. 컨테이너 기지 둘째 모습 (ind_container_hub_b) — 48m x 48m
# A(남북 레일 + 청색 좌측 갠트리 2기 + 우전 낮은 오피스)와 달리:
#   - 후방 동서(X축) 철도 인입선을 가로지르는 90도 회전 주황·적색 대형 갠트리 크레인 2기
#   - 좌측 전면 대형 화물 환적 창고(CFS 아치형 물류동, 도크 4베이)
#   - 중앙 동서 방향 3단 컬러 컨테이너 적치 + 우측 2단 캣워크 백색 냉동(Reefer) 컨테이너 랙
#   - 우측 전면 13m 고가 유리 관제탑 + 전면 야드 리치스태커(컨테이너 하역 장비)
# ==============================================================================
static func _container_hub_b(k: MeshKit) -> void:
	M.base_pad(k, 48.0, 48.0, Color("#74787c"), Color("#4b4e52"))

	if k.lod == 2:
		M.gantry_crane(k, Vector3(-10.0, 0.14, 9.5), 20.0, 15.2, 0.0, Color("#d4511e"), PI * 0.5, 0.0)
		M.gantry_crane(k, Vector3(10.0, 0.14, 9.5), 20.0, 15.2, 0.0, Color("#d4511e"), PI * 0.5, 0.0)
		_barrel_hall(k, Vector3(-11.5, 0.14, -12.0), 12.0, 6.2, 2.2, 20.0, Color("#5f7488"), Color("#394652"), PI * 0.5, false, false)
		k.paint(Color("#b8332a"), 0.5, 0.3, 0.2)
		k.box(Vector3(24.0, 5.2, 8.0), Vector3(0.0, 2.74, 6.0), 0.0)
		k.paint(M.C_WHITE_WALL, 0.5, 0.2, 0.2)
		k.box(Vector3(4.5, 13.0, 4.5), Vector3(18.0, 6.64, -17.0), 0.0)
		return

	M.ground_patch(k, Vector3(0.0, 0.0, -15.5), Vector2(44.0, 12.0), M.C_ASPHALT, 0.9)
	# 후방 동서(X축) 철도 인입선 + 90도 회전 크레인 주행 레일 2줄
	M.rail_spur(k, Vector3(-22.5, 0.14, 15.5), Vector3(22.5, 0.14, 15.5))
	k.steel()
	for rz: float in [-0.5, 19.5]:
		k.box(Vector3(42.0, 0.14, 0.22), Vector3(0.0, 0.21, rz), 0.0)

	# 1. 90도 회전(Z축 스팬) 주황·적색 대형 야드 갠트리 크레인 2기(X=-10.0, +10.0, Z=+9.5)
	M.gantry_crane(k, Vector3(-10.0, 0.14, 9.5), 20.0, 15.4, 0.0, Color("#d4511e"), PI * 0.5, -3.2)
	M.gantry_crane(k, Vector3(10.0, 0.14, 9.5), 20.0, 15.4, 0.0, Color("#d4511e"), PI * 0.5, 3.8)

	# 2. 동서 방향(yaw=PI/2) 40ft 컬러풀 해상 컨테이너 다단 적치 블록
	var palette: Array = [
		Color("#1e5b8c"), Color("#b8332a"), Color("#2c7a4b"),
		Color("#d6891f"), Color("#d6dadf"), Color("#8c3f2b"),
	]
	var stacks: Array = [
		# 크레인 스팬 내부 동서 적치 블록(2열 x 3열)
		[Vector3(-12.5, 0.14, 3.0), 3, 0], [Vector3(-12.5, 0.14, 6.2), 2, 1], [Vector3(-12.5, 0.14, 9.4), 3, 2],
		[Vector3(0.0, 0.14, 3.0), 2, 3], [Vector3(0.0, 0.14, 6.2), 3, 4], [Vector3(0.0, 0.14, 9.4), 2, 5],
		[Vector3(12.5, 0.14, 3.0), 3, 2], [Vector3(12.5, 0.14, 6.2), 2, 0], [Vector3(12.5, 0.14, 9.4), 3, 1],
	]
	for st: Array in stacks:
		var bp: Vector3 = st[0]
		var tiers: int = st[1] if k.lod == 0 else mini(2, int(st[1]))
		var ci: int = st[2]
		for t: int in range(tiers):
			M.container_box(k, bp + Vector3(0.0, float(t) * 2.62, 0.0), 11.4, palette[(ci + t) % palette.size()], PI * 0.5)

	# 3. 좌측 전면 화물 환적 창고(CFS Freight Warehouse, X=-12.0, Z=-12.0)
	_barrel_hall(k, Vector3(-12.0, 0.14, -12.0), 11.2, 6.0, 2.2, 20.0, Color("#5d7286"), Color("#374450"), PI * 0.5, true, true)
	k.livery(1, 0.36, 0.12, 0.22)
	k.box(Vector3(20.2, 0.75, 0.14), Vector3(-12.0, 5.4, -17.68), 0.01)
	for dx: float in [-17.5, -12.0, -6.5]:
		M.industrial_door_z(k, Vector3(dx, 0.14, -17.6), -1.0, 3.8, 3.8)

	# 4. 우측 중앙 백색 냉동(Reefer) 컨테이너 전용 구역 + 2단 점검 캣워크 랙
	for i: int in range(3):
		var cz: float = -4.2 - float(i) * 3.1
		M.container_box(k, Vector3(14.5, 0.14, cz), 11.2, Color("#e8ecef"), PI * 0.5)
		if k.lod == 0:
			M.container_box(k, Vector3(14.5, 2.76, cz), 11.2, Color("#dfe6ea"), PI * 0.5)
	if k.lod < 2:
		k.paint(M.C_STEEL_DARK, 0.55, 0.58, 0.4)
		for sz: float in [-11.4, -2.8]:
			k.box(Vector3(0.24, 5.4, 0.24), Vector3(8.4, 2.84, sz), 0.0)
		k.box(Vector3(1.1, 0.18, 9.2), Vector3(8.4, 3.0, -7.1), 0.0)
		k.box(Vector3(1.1, 0.18, 9.2), Vector3(8.4, 5.4, -7.1), 0.0)

	# 5. 우측 전면 13m 고가 유리 관제탑(Control Tower, X=+18.0, Z=-17.5)
	var ct := Vector3(18.0, 0.14, -17.5)
	k.paint(M.C_CONCRETE, 0.82, 0.0, 0.35)
	k.box(Vector3(4.2, 9.2, 4.2), ct + Vector3(0.0, 4.6, 0.0), 0.04)
	k.paint(M.C_WHITE_WALL, 0.48, 0.15, 0.2)
	k.box(Vector3(6.8, 3.4, 6.2), ct + Vector3(0.0, 10.9, 0.0), 0.04)
	k.livery(1, 0.36, 0.12, 0.2)
	k.box(Vector3(7.0, 0.65, 6.4), ct + Vector3(0.0, 9.45, 0.0), 0.01)
	M.window_recess_z(k, -1.0, ct.x, ct.y + 11.1, ct.z - 3.1, 5.4, 1.8, true)
	M.window_recess_z(k, 1.0, ct.x, ct.y + 11.1, ct.z + 3.1, 5.4, 1.8, true)
	if k.lod == 0:
		M.window_recess_x(k, -1.0, ct.x - 3.4, ct.y + 11.1, ct.z, 4.8, 1.8, true)
		M.window_recess_x(k, 1.0, ct.x + 3.4, ct.y + 11.1, ct.z, 4.8, 1.8, true)
	k.iron()
	k.cyl(0.08, 2.0, ct + Vector3(0.0, 13.6, 0.0), "y", 6)
	k.glow(Color("#ff2820"), 0.95, true)
	k.ball(0.18, ct + Vector3(0.0, 14.65, 0.0), 8)

	# 6. 전면 야드 리치스태커(Reach Stacker, 컨테이너 하역 중, LOD 0 전용)
	if k.lod == 0:
		var rs := Vector3(4.2, 0.14, -15.5)
		k.rubber()
		for dz: float in [-2.2, 2.2]:
			k.cyl(0.82, 3.0, rs + Vector3(0.0, 0.82, dz), "x", 14, 0.06)
		k.paint(Color("#d9981c"), 0.42, 0.25, 0.3)
		k.box(Vector3(2.8, 1.4, 6.2), rs + Vector3(0.0, 1.6, 0.2), 0.05)
		k.paint(Color("#c43822"), 0.42, 0.22, 0.3)
		k.box(Vector3(2.4, 1.2, 2.4), rs + Vector3(0.0, 2.8, 1.6), 0.04)
		k.lit_glass()
		k.box(Vector3(1.6, 1.2, 1.6), rs + Vector3(0.0, 2.8, -0.8), 0.0)
		k.paint(M.C_STEEL_DARK, 0.5, 0.6, 0.35)
		k.tube([rs + Vector3(0.0, 2.4, 2.2), rs + Vector3(0.0, 6.6, -4.4)], 0.32, 6)
		# 들어올린 20ft 청색 컨테이너
		M.container_box(k, rs + Vector3(0.0, 3.6, -4.8), 6.0, Color("#1e5b8c"), PI * 0.5)

	M.fence_perimeter(k, 24.0, 24.0, 7.0, 2.2)
	_lamps_4(k, 21.5, 13.0)
