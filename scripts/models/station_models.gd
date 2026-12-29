class_name StationModels
extends RefCounted

# 역 승강장·캐노피·역사·철도 부속 모형(M5).
# 좌표: 미터, 앞은 -Z, 위는 +Y. 선로·승강장은 Z축 방향.
# 레일 윗면 y = 0.45, 승강장 윗면 y = 1.35, 지면 y = 0.0.
# 16m 단위로 이어 붙이는 모형(z: -8..+8)은 양 끝 접합면에 마감을 넣지 않는다.

const PLATFORM_W: float = 4.2
const PLATFORM_H: float = 1.35
const RAIL_TOP_Y: float = 0.45
const SEG_HALF: float = 8.0


static func names() -> Array:
	return [
		"platform_seg",
		"platform_end",
		"canopy_1950",
		"canopy_1975",
		"canopy_2000",
		"canopy_2020",
	]


static func build(id: String, lod: int) -> MeshKit:
	match id:
		"platform_seg": return platform_seg(lod)
		"platform_end": return platform_end(lod)
		"canopy_1950": return canopy_1950(lod)
		"canopy_1975": return canopy_1975(lod)
		"canopy_2000": return canopy_2000(lod)
		"canopy_2020": return canopy_2020(lod)
	return MeshKit.new(lod)


# ===== 공통 건축 부품 =====
# 두 점을 잇는 원형 관 또는 각재 보(트러스·버팀대용)
static func strut(k: MeshKit, a: Vector3, b: Vector3, r: float, n: int = 8) -> void:
	k.tube([a, b], r, n)


# 두 점을 잇는 사각 단면 보
static func beam_between(k: MeshKit, a: Vector3, b: Vector3, w: float, h: float, bevel: float = 0.01) -> void:
	var d: Vector3 = b - a
	var length: float = d.length()
	if length < 1e-4:
		return
	var dir: Vector3 = d / length
	var up: Vector3 = Vector3.UP if absf(dir.y) < 0.95 else Vector3.RIGHT
	var side: Vector3 = up.cross(dir).normalized()
	var ortho_up: Vector3 = dir.cross(side).normalized()
	var keep: Transform3D = k.xf
	k.xf = keep * Transform3D(Basis(side, ortho_up, dir), (a + b) * 0.5)
	k.box(Vector3(w, h, length), Vector3.ZERO, bevel)
	k.xf = keep


# 양면 원형·사각 시계 (z 위치, 중심 높이 y)
static func _hang_clock(k: MeshKit, pos: Vector3, style: String) -> void:
	if k.lod == 2:
		return
	var r: float = 0.34 if style == "1950" else 0.30
	# 천장 지지봉
	k.iron()
	k.cyl(0.025, 0.72, pos + Vector3(0, 0.58, 0), "y", 8)
	if style == "1950":
		k.brass()
		k.cyl(r + 0.05, 0.16, pos, "z", 20, 0.02)
		k.iron()
		k.cyl(r + 0.07, 0.10, pos, "z", 20, 0.015)
		k.glow(Color("#fff2d4"), 0.55, true)
		k.cyl(r - 0.01, 0.18, pos, "z", 20)
		if k.lod == 0:
			k.paint(Color("#1a1c1e"), 0.4, 0.3, 0.1)
			for sz: float in [-1.0, 1.0]:
				var fz: float = pos.z + sz * 0.098
				k.box(Vector3(0.022, r * 0.62, 0.01), Vector3(pos.x, pos.y + r * 0.22, fz), 0.0)
				k.box(Vector3(r * 0.48, 0.02, 0.01), Vector3(pos.x + r * 0.18, pos.y, fz), 0.0)
	elif style == "1975":
		k.paint(Color("#2b2e33"), 0.5, 0.3, 0.2)
		k.box(Vector3(0.68, 0.68, 0.18), pos, 0.02)
		k.glow(Color("#f4f6ee"), 0.55, true)
		k.box(Vector3(0.56, 0.56, 0.20), pos, 0.0)
		if k.lod == 0:
			k.paint(Color("#18191b"), 0.4)
			for sz: float in [-1.0, 1.0]:
				var fz: float = pos.z + sz * 0.106
				k.box(Vector3(0.025, 0.22, 0.01), Vector3(pos.x, pos.y + 0.08, fz), 0.0)
				k.box(Vector3(0.18, 0.025, 0.01), Vector3(pos.x + 0.06, pos.y, fz), 0.0)
	elif style == "2000":
		k.bright_steel()
		k.cyl(r + 0.04, 0.14, pos, "z", 20, 0.02)
		k.glow(Color("#eef7ff"), 0.60, true)
		k.cyl(r - 0.01, 0.16, pos, "z", 20)
		if k.lod == 0:
			k.paint(Color("#1b222a"), 0.3)
			for sz: float in [-1.0, 1.0]:
				var fz: float = pos.z + sz * 0.086
				k.box(Vector3(0.02, 0.20, 0.01), Vector3(pos.x, pos.y + 0.07, fz), 0.0)
				k.box(Vector3(0.16, 0.018, 0.01), Vector3(pos.x + 0.06, pos.y, fz), 0.0)
	else:
		# 2020 슬림 디지털 시계·전광판
		k.paint(Color("#1c2026"), 0.25, 0.6, 0.05)
		k.box(Vector3(1.15, 0.34, 0.10), pos, 0.02)
		k.glow(Color("#cceeff"), 0.72, true)
		k.box(Vector3(1.02, 0.20, 0.115), pos, 0.0)


# 역명판 (양면, 회사 색 띠 포함, 실명 금지)
static func _sign_board(k: MeshKit, pos: Vector3, style: String) -> void:
	if k.lod == 2:
		return
	var w: float = 1.65
	var h: float = 0.46 if style != "2020" else 0.38
	# 매달림 봉 2개
	k.steel()
	for sx: float in [-0.60, 0.60]:
		k.cyl(0.018, 0.58, pos + Vector3(sx, 0.48, 0), "y", 6)
	# 테두리·바탕
	if style == "1950":
		k.iron()
		k.box(Vector3(w + 0.08, h + 0.08, 0.06), pos, 0.015)
		k.paint(Color("#f2ead7"), 0.35, 0.0, 0.18)
		k.box(Vector3(w, h, 0.075), pos, 0.0)
		k.livery(1, 0.32, 0.0, 0.12)
		k.box(Vector3(w - 0.08, 0.10, 0.085), pos + Vector3(0, -h * 0.28, 0), 0.0)
	elif style == "1975":
		k.paint(Color("#363a40"), 0.5, 0.2, 0.2)
		k.box(Vector3(w + 0.06, h + 0.06, 0.12), pos, 0.01)
		k.paint(Color("#e8e4da"), 0.4, 0.0, 0.15)
		k.box(Vector3(w, h, 0.13), pos, 0.0)
		k.livery(1, 0.35, 0.0, 0.12)
		k.box(Vector3(w, 0.12, 0.135), pos + Vector3(0, h * 0.32, 0), 0.0)
	elif style == "2000":
		k.steel()
		k.box(Vector3(w + 0.08, h + 0.08, 0.10), pos, 0.015)
		k.glow(Color("#e8f2fa"), 0.42, true)
		k.box(Vector3(w, h, 0.112), pos, 0.0)
		k.livery(1, 0.25, 0.1, 0.08)
		k.box(Vector3(w, 0.11, 0.12), pos + Vector3(0, -h * 0.34, 0), 0.0)
	else:
		k.paint(Color("#20242b"), 0.25, 0.4, 0.05)
		k.box(Vector3(w + 0.04, h + 0.04, 0.07), pos, 0.015)
		k.glow(Color("#f4f8ff"), 0.50, true)
		k.box(Vector3(w - 0.04, h - 0.06, 0.082), pos, 0.0)
		k.livery(1, 0.22, 0.1, 0.05)
		k.box(Vector3(w - 0.04, 0.08, 0.09), pos + Vector3(0, h * 0.36, 0), 0.0)
	# 추상 글자 막대 (실명 없이 표지판 인상만 표현)
	if k.lod == 0:
		k.paint(Color("#1f2329"), 0.45, 0.0, 0.1)
		for sz: float in [-1.0, 1.0]:
			k.box(Vector3(w * 0.56, 0.07, 0.012), pos + Vector3(0, 0.04, sz * 0.068), 0.0)
			k.box(Vector3(w * 0.34, 0.035, 0.012), pos + Vector3(0, -0.05, sz * 0.068), 0.0)


# 승강장용 시대별 벤치 (중심 pos, 바닥 y = pos.y, Z축 길이 2.2m, 양면 착석 가능)
static func _canopy_bench(k: MeshKit, pos: Vector3, style: String) -> void:
	if k.lod == 2:
		return
	var len_z: float = 2.2
	if style == "1950":
		# 주철 다리 + 목재 등받이 양면 벤치
		k.iron()
		for sz: float in [-0.85, 0.0, 0.85]:
			k.box(Vector3(0.95, 0.06, 0.06), pos + Vector3(0, 0.42, sz), 0.01)
			for sx: float in [-0.42, 0.42]:
				k.box(Vector3(0.06, 0.44, 0.06), pos + Vector3(sx, 0.22, sz), 0.01)
			k.box(Vector3(0.06, 0.52, 0.05), pos + Vector3(0, 0.68, sz), 0.01)
		k.wood(Color("#6b4428"))
		for sx: float in [-0.36, -0.22, 0.22, 0.36]:
			k.box(Vector3(0.11, 0.038, len_z), pos + Vector3(sx, 0.46, 0), 0.008)
		for sy: float in [0.68, 0.83]:
			k.box(Vector3(0.08, 0.11, len_z), pos + Vector3(0, sy, 0), 0.008)
	elif style == "1975":
		# 콘크리트 받침 + 굵은 목재 각재 벤치
		k.paint(Color("#a29f96"), 0.82, 0.0, 0.35)
		for sz: float in [-0.75, 0.75]:
			k.box(Vector3(0.86, 0.40, 0.24), pos + Vector3(0, 0.20, sz), 0.02)
		k.wood(Color("#8c6239"))
		for sx: float in [-0.32, -0.11, 0.11, 0.32]:
			k.box(Vector3(0.16, 0.07, len_z), pos + Vector3(sx, 0.44, 0), 0.01)
	elif style == "2000":
		# 강관 프레임 + 금속 타공 시트 벤치
		k.steel()
		for sz: float in [-0.82, 0.82]:
			k.cyl(0.035, 0.42, pos + Vector3(0, 0.21, sz), "y", 10)
			k.box(Vector3(0.92, 0.05, 0.06), pos + Vector3(0, 0.40, sz), 0.01)
		k.paint(Color("#626b75"), 0.38, 0.75, 0.18)
		for sx: float in [-0.28, 0.28]:
			k.box(Vector3(0.36, 0.035, len_z), pos + Vector3(sx, 0.44, 0), 0.012)
		k.bright_steel()
		k.cyl(0.025, len_z, pos + Vector3(0, 0.76, 0), "z", 10)
		for sz: float in [-0.82, 0.82]:
			k.cyl(0.024, 0.38, pos + Vector3(0, 0.58, sz), "y", 8)
	else:
		# 2020 곡면 백색 콘크리트 받침 + 따뜻한 목재 좌판
		k.paint(Color("#e6e8eb"), 0.35, 0.0, 0.08)
		var prof: Array = [
			Vector2(-0.34, 0.0), Vector2(0.34, 0.0),
			Vector2(0.46, 0.38), Vector2(0.42, 0.44),
			Vector2(-0.42, 0.44), Vector2(-0.46, 0.38)
		]
		k.at(pos)
		k.extrude(prof, -len_z * 0.48, len_z * 0.48, 0.5)
		k.home()
		k.wood(Color("#a87b4f"))
		k.box(Vector3(0.76, 0.045, len_z * 0.92), pos + Vector3(0, 0.46, 0), 0.015)


# ==============================================================================
# 1. platform_seg: 길이 16m(z -8..8), 폭 4.2m(x -2.1..2.1), 윗면 y = 1.35
#    이어 붙이는 면(z = ±8)에는 마감을 넣지 않는다.
# ==============================================================================
static func platform_seg(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var half_w: float = PLATFORM_W * 0.5
	# 본체 단면: 아래 기초 + 안전 대피 오목면 + 상부 턱(양 끝 마감 없음)
	var body_prof: Array = [
		Vector2(-1.82, 0.0), Vector2(1.82, 0.0),
		Vector2(1.82, 0.24), Vector2(1.70, 0.28),
		Vector2(1.70, 1.12), Vector2(1.98, 1.20),
		Vector2(1.98, 1.33), Vector2(-1.98, 1.33),
		Vector2(-1.98, 1.20), Vector2(-1.70, 1.12),
		Vector2(-1.70, 0.28), Vector2(-1.82, 0.24)
	]
	k.paint(Color("#7a7c79"), 0.85, 0.0, 0.48)
	k.extrude(body_prof, -SEG_HALF, SEG_HALF, 0.4, [], false, false)

	# 아스팔트/석재 포장 중앙 상면 (y = 1.33..1.35)
	var deck_prof: Array = [
		Vector2(-1.76, 1.32), Vector2(1.76, 1.32),
		Vector2(1.76, PLATFORM_H), Vector2(-1.76, PLATFORM_H)
	]
	k.paint(Color("#5c6064"), 0.82, 0.0, 0.32)
	k.extrude(deck_prof, -SEG_HALF, SEG_HALF, 0.3, [], false, false)

	# 돌출된 가장자리 돌 (Coping stones, x = ±1.76..±2.10, y = 1.21..1.362)
	k.paint(Color("#c4bfb2"), 0.72, 0.0, 0.28)
	if lod == 0:
		# 1m 단위 석재 판과 미세 줄눈으로 입체감 확보
		for s: float in [-1.0, 1.0]:
			for i: int in range(16):
				var zc: float = -7.5 + float(i) * 1.0
				k.box(Vector3(0.36, 0.145, 0.97), Vector3(s * (half_w - 0.18), 1.29, zc), 0.018)
	else:
		for s: float in [-1.0, 1.0]:
			var cx0: float = s * (half_w - 0.36)
			var cx1: float = s * half_w
			var cprof: Array = [
				Vector2(minf(cx0, cx1), 1.22), Vector2(maxf(cx0, cx1), 1.22),
				Vector2(maxf(cx0, cx1), 1.362), Vector2(minf(cx0, cx1), 1.362)
			]
			k.extrude(cprof, -SEG_HALF, SEG_HALF, 0.3, [], false, false)

	# 노란 점자 블록 띠 (양쪽 가장자리 안쪽)
	k.paint(Color("#dfb324"), 0.65, 0.0, 0.22)
	for s: float in [-1.0, 1.0]:
		var tx: float = s * 1.50
		var tprof: Array = [
			Vector2(tx - 0.15, 1.345), Vector2(tx + 0.15, 1.345),
			Vector2(tx + 0.15, 1.364), Vector2(tx - 0.15, 1.364)
		]
		k.extrude(tprof, -SEG_HALF, SEG_HALF, 0.3, [], false, false)
		# LOD 0: 점자 타일 경계 돌기
		if lod == 0:
			for i: int in range(16):
				var zc: float = -7.5 + float(i) * 1.0
				k.box(Vector3(0.24, 0.016, 0.42), Vector3(tx, 1.368, zc - 0.24), 0.004)
				k.box(Vector3(0.24, 0.016, 0.42), Vector3(tx, 1.368, zc + 0.24), 0.004)

	# 측면 콘크리트 보강 리브·케이블 덕트·신축 줄눈
	if lod < 2:
		k.paint(Color("#6b6d6a"), 0.86, 0.0, 0.55)
		for s: float in [-1.0, 1.0]:
			# 측면 하부 배관/케이블 덕트
			k.box(Vector3(0.08, 0.12, 15.96), Vector3(s * 1.74, 0.46, 0.0), 0.0)
			for z: float in [-6.0, -2.0, 2.0, 6.0]:
				k.box(Vector3(0.14, 0.86, 0.22), Vector3(s * 1.74, 0.70, z), 0.015)
		# 중앙 배수구·포장 신축 줄눈
		k.paint(Color("#45484c"), 0.78, 0.1, 0.4)
		for z: float in [-4.0, 0.0, 4.0]:
			k.box(Vector3(2.64, 0.012, 0.05), Vector3(0.0, 1.352, z), 0.0)
		if lod == 0:
			k.iron()
			for z: float in [-6.0, 2.0]:
				k.box(Vector3(0.32, 0.018, 0.42), Vector3(0.0, 1.352, z), 0.005)
	return k


# ==============================================================================
# 2. platform_end: 끝의 비탈 (길이 4m, z: -2.0..+2.0). z=-2.0에서 승강장과 접합
# ==============================================================================
static func platform_end(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var half_w: float = PLATFORM_W * 0.5
	# 본체 경사체 (z = -2.0 높이 1.35 -> z = +1.85 높이 0.14 -> z = +2.0 높이 0.05)
	var r0: Array = [
		Vector3(-1.82, 0.0, -2.0), Vector3(1.82, 0.0, -2.0),
		Vector3(1.82, 0.24, -2.0), Vector3(1.70, 0.28, -2.0),
		Vector3(1.70, 1.12, -2.0), Vector3(1.98, 1.20, -2.0),
		Vector3(1.98, 1.35, -2.0), Vector3(-1.98, 1.35, -2.0),
		Vector3(-1.98, 1.20, -2.0), Vector3(-1.70, 1.12, -2.0),
		Vector3(-1.70, 0.28, -2.0), Vector3(-1.82, 0.24, -2.0)
	]
	var r1: Array = [
		Vector3(-1.82, 0.0, 1.82), Vector3(1.82, 0.0, 1.82),
		Vector3(1.82, 0.06, 1.82), Vector3(1.74, 0.08, 1.82),
		Vector3(1.74, 0.14, 1.82), Vector3(1.96, 0.16, 1.82),
		Vector3(1.96, 0.20, 1.82), Vector3(-1.96, 0.20, 1.82),
		Vector3(-1.96, 0.16, 1.82), Vector3(-1.74, 0.14, 1.82),
		Vector3(-1.74, 0.08, 1.82), Vector3(-1.82, 0.06, 1.82)
	]
	var r2: Array = [
		Vector3(-1.82, 0.0, 2.0), Vector3(1.82, 0.0, 2.0),
		Vector3(1.82, 0.02, 2.0), Vector3(1.78, 0.03, 2.0),
		Vector3(1.78, 0.05, 2.0), Vector3(1.92, 0.06, 2.0),
		Vector3(1.92, 0.08, 2.0), Vector3(-1.92, 0.08, 2.0),
		Vector3(-1.92, 0.06, 2.0), Vector3(-1.78, 0.05, 2.0),
		Vector3(-1.78, 0.03, 2.0), Vector3(-1.82, 0.02, 2.0)
	]
	k.paint(Color("#767876"), 0.85, 0.0, 0.46)
	k.loft([r0, r1, r2], true, false, true, 0.4)

	# 양옆 경사 가장자리 돌 (coping curb)
	k.paint(Color("#c4bfb2"), 0.72, 0.0, 0.28)
	for s: float in [-1.0, 1.0]:
		var x0: float = s * (half_w - 0.16)
		beam_between(k, Vector3(x0, 1.29, -2.0), Vector3(x0, 0.15, 1.88), 0.34, 0.14, 0.015)

	# 경사면 중앙 미끄럼 방지 포장 및 상단 노란 경고 띠
	k.paint(Color("#565a5e"), 0.86, 0.0, 0.34)
	beam_between(k, Vector3(0, 1.34, -2.0), Vector3(0, 0.19, 1.82), 3.44, 0.04, 0.0)
	k.paint(Color("#dfb324"), 0.65, 0.0, 0.20)
	k.box(Vector3(3.40, 0.03, 0.34), Vector3(0, 1.35, -1.78), 0.006)
	if lod < 2:
		# 양쪽 안전 난간(철제 파이프)
		for s: float in [-1.0, 1.0]:
			var rx: float = s * 1.94
			k.paint(Color("#2a2e33"), 0.45, 0.65, 0.30)
			for i: int in range(4):
				var t: float = float(i) / 3.0
				var pz: float = lerpf(-1.75, 1.65, t)
				var py: float = lerpf(1.28, 0.22, t)
				k.cyl(0.032, 1.02, Vector3(rx, py + 0.50, pz), "y", 10)
			k.paint(Color("#d8aa20"), 0.42, 0.2, 0.18)
			k.tube([Vector3(rx, 2.28, -1.75), Vector3(rx, 1.22, 1.65)], 0.034, 8)
			if lod == 0:
				k.paint(Color("#363b42"), 0.45, 0.65, 0.28)
				k.tube([Vector3(rx, 1.80, -1.75), Vector3(rx, 0.74, 1.65)], 0.022, 6)
		# 하단 경고 줄무늬(검정/노랑)
		k.paint(Color("#222426"), 0.7, 0.0, 0.4)
		k.box(Vector3(3.84, 0.10, 0.16), Vector3(0, 0.08, 1.92), 0.01)
		if lod == 0:
			k.paint(Color("#dfb324"), 0.6, 0.0, 0.2)
			for ix: int in range(-4, 5):
				k.box(Vector3(0.20, 0.11, 0.17), Vector3(float(ix) * 0.42, 0.085, 1.92), 0.0)
	return k


# ==============================================================================
# 3. canopy_1950: 주철 기둥과 톱니 처마 지붕 (16m, 폭 4.2m 승강장 위 y = 1.35)
# ==============================================================================
static func canopy_1950(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var base_y: float = PLATFORM_H
	var roof_eave_y: float = 4.65
	var ridge_y: float = 5.55

	# 1) 중앙 주철 기둥 2개 (z = -4, +4) + 주철 아치 브래킷
	for zc: float in [-4.0, 4.0]:
		k.paint(Color("#283a34"), 0.46, 0.45, 0.35)
		if lod < 2:
			# 팔각 주철 받침 + 홈이 파인 기둥 + 주두(capital)
			k.lathe([
				[base_y, 0.26], [base_y + 0.12, 0.26], [base_y + 0.16, 0.21],
				[base_y + 0.68, 0.19], [base_y + 0.76, 0.15],
				[base_y + 2.65, 0.125], [base_y + 2.75, 0.16],
				[base_y + 2.86, 0.135], [base_y + 3.08, 0.22],
				[base_y + 3.18, 0.26], [base_y + 3.28, 0.24]
			], Vector3(0, 0, zc), "y", 16, 0.45)
		else:
			k.cyl(0.16, 3.28, Vector3(0, base_y + 1.64, zc), "y", 8)

		# 가로 주철 아치 브래킷 (±X) 및 세로 보 브래킷 (±Z)
		if lod < 2:
			for sx: float in [-1.0, 1.0]:
				k.tube([
					Vector3(sx * 0.14, base_y + 2.35, zc),
					Vector3(sx * 0.45, base_y + 2.85, zc),
					Vector3(sx * 1.10, base_y + 3.18, zc),
					Vector3(sx * 2.02, roof_eave_y - 0.04, zc)
				], 0.055, 8)
				k.box(Vector3(1.98, 0.11, 0.10), Vector3(sx * 1.04, roof_eave_y + 0.04, zc), 0.01)
				if lod == 0:
					# 아치 내부 장식 링과 수직 살
					k.brass()
					k.cyl(0.11, 0.06, Vector3(sx * 0.72, base_y + 3.08, zc), "z", 12)
					k.paint(Color("#283a34"), 0.46, 0.45, 0.35)
					k.cyl(0.07, 0.075, Vector3(sx * 0.72, base_y + 3.08, zc), "z", 12)
					k.box(Vector3(0.05, 0.44, 0.05), Vector3(sx * 0.42, base_y + 3.05, zc), 0.0)
					k.box(Vector3(0.05, 0.22, 0.05), Vector3(sx * 1.15, base_y + 3.22, zc), 0.0)
			for sz: float in [-1.0, 1.0]:
				k.tube([
					Vector3(0, base_y + 2.45, zc + sz * 0.14),
					Vector3(0, base_y + 2.95, zc + sz * 0.65),
					Vector3(0, base_y + 3.22, zc + sz * 1.45)
				], 0.048, 8)

	# 2) 연속 종방향 강철 보 (z: -8..+8, 끝 마감 없음)
	k.paint(Color("#283a34"), 0.48, 0.45, 0.35)
	var spine_prof: Array = [
		Vector2(-0.10, roof_eave_y - 0.14), Vector2(0.10, roof_eave_y - 0.14),
		Vector2(0.10, roof_eave_y + 0.14), Vector2(-0.10, roof_eave_y + 0.14)
	]
	k.extrude(spine_prof, -SEG_HALF, SEG_HALF, 0.3, [], false, false)

	# 3) 박공 지붕 + 중앙 채광창(랜턴) (양 끝 마감 없음)
	var roof_prof: Array = [
		Vector2(-2.24, roof_eave_y), Vector2(-2.24, roof_eave_y + 0.12),
		Vector2(-0.68, ridge_y), Vector2(0.68, ridge_y),
		Vector2(2.24, roof_eave_y + 0.12), Vector2(2.24, roof_eave_y),
		Vector2(0.68, ridge_y - 0.12), Vector2(-0.68, ridge_y - 0.12)
	]
	k.paint(Color("#3b4447"), 0.70, 0.15, 0.38)
	k.extrude(roof_prof, -SEG_HALF, SEG_HALF, 0.35, [], false, false)

	# 중앙 유리 채광 랜턴 (ridge skylight)
	var sky_prof: Array = [
		Vector2(-0.68, ridge_y - 0.04), Vector2(-0.68, ridge_y + 0.16),
		Vector2(0.0, ridge_y + 0.48),
		Vector2(0.68, ridge_y + 0.16), Vector2(0.68, ridge_y - 0.04)
	]
	k.glass()
	k.extrude(sky_prof, -SEG_HALF, SEG_HALF, 0.4, [], false, false)
	# 랜턴 용마루 갓 + 유리 프레임 리브
	k.paint(Color("#283a34"), 0.48, 0.45, 0.32)
	var cap_prof: Array = [
		Vector2(-0.08, ridge_y + 0.44), Vector2(0.08, ridge_y + 0.44),
		Vector2(0.06, ridge_y + 0.56), Vector2(-0.06, ridge_y + 0.56)
	]
	k.extrude(cap_prof, -SEG_HALF, SEG_HALF, 0.3, [], false, false)
	if lod < 2:
		for i: int in range(8):
			var zf: float = -7.0 + float(i) * 2.0
			for sx: float in [-1.0, 1.0]:
				beam_between(k, Vector3(sx * 0.69, ridge_y + 0.14, zf), Vector3(0, ridge_y + 0.49, zf), 0.045, 0.055, 0.0)
				if lod == 0:
					beam_between(k, Vector3(sx * 2.18, roof_eave_y + 0.11, zf), Vector3(sx * 0.68, ridge_y + 0.01, zf), 0.055, 0.05, 0.0)

	# 4) 톱니 처마 장식(Valance) — 양쪽 처마 끝 x = ±2.22
	k.paint(Color("#e8dfc8"), 0.58, 0.0, 0.24)
	for sx: float in [-1.0, 1.0]:
		var ex: float = sx * 2.22
		# 상단 수평 처마판(연속)
		var vprof: Array = [
			Vector2(ex - 0.03, roof_eave_y - 0.18), Vector2(ex + 0.03, roof_eave_y - 0.18),
			Vector2(ex + 0.03, roof_eave_y + 0.06), Vector2(ex - 0.03, roof_eave_y + 0.06)
		]
		k.extrude(vprof, -SEG_HALF, SEG_HALF, 0.2, [], false, false)
		# 회사 색 얇은 띠
		k.livery(1, 0.35, 0.0, 0.2)
		var tprof: Array = [
			Vector2(ex - 0.04, roof_eave_y - 0.07), Vector2(ex + 0.04, roof_eave_y - 0.07),
			Vector2(ex + 0.04, roof_eave_y - 0.01), Vector2(ex - 0.04, roof_eave_y - 0.01)
		]
		k.extrude(tprof, -SEG_HALF, SEG_HALF, 0.2, [], false, false)
		k.paint(Color("#e8dfc8"), 0.58, 0.0, 0.24)
		# 톱니 모양 처마 끝(LOD 0: 32개 뾰족 톱니, LOD 1: 16개)
		if lod < 2:
			var count: int = 32 if lod == 0 else 16
			var step: float = 16.0 / float(count)
			for i: int in range(count):
				var z0: float = -SEG_HALF + float(i) * step
				var zm: float = z0 + step * 0.5
				var z1: float = z0 + step
				var yt: float = roof_eave_y - 0.18
				var yb: float = roof_eave_y - 0.44
				# 앞뒤 두께가 있는 뾰족 톱니 프리즘
				var r_in: Array = [Vector3(ex - 0.025, yt, z0 + 0.02), Vector3(ex - 0.025, yt, z1 - 0.02), Vector3(ex - 0.025, yb, zm)]
				var r_out: Array = [Vector3(ex + 0.025, yt, z0 + 0.02), Vector3(ex + 0.025, yt, z1 - 0.02), Vector3(ex + 0.025, yb, zm)]
				k.loft([r_in, r_out], true, true, true, 0.3)

	# 5) 매달린 법랑 전등 4개 (야간 발광)
	for zl: float in [-6.0, -2.0, 2.0, 6.0]:
		if lod < 2:
			k.iron()
			k.cyl(0.018, 0.55, Vector3(0, roof_eave_y - 0.24, zl), "y", 6)
			k.paint(Color("#25362f"), 0.35, 0.3, 0.2)
			k.cone(0.24, 0.06, 0.14, Vector3(0, roof_eave_y - 0.52, zl), "y", 14)
		k.glow(Color("#ffdf9a"), 0.85, true)
		k.ball(0.095, Vector3(0, roof_eave_y - 0.62, zl), 10)

	# 6) 벤치 2개, 양면 시계 1개, 역명판 2개
	_canopy_bench(k, Vector3(0, base_y, -1.6), "1950")
	_canopy_bench(k, Vector3(0, base_y, 6.2), "1950")
	_hang_clock(k, Vector3(0, 3.68, 0.0), "1950")
	_sign_board(k, Vector3(0, 3.74, -6.2), "1950")
	_sign_board(k, Vector3(0, 3.74, 2.2), "1950")
	return k


# ==============================================================================
# 4. canopy_1975: 콘크리트 나비지붕 (16m, 폭 4.2m 승강장 위 y = 1.35)
# ==============================================================================
static func canopy_1975(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var base_y: float = PLATFORM_H
	var valley_y: float = 4.48
	var tip_y: float = 5.28

	# 1) 중앙 테이퍼 콘크리트 Y-교각 2개 (z = -4, +4)
	k.paint(Color("#a8a59c"), 0.82, 0.0, 0.40)
	for zc: float in [-4.0, 4.0]:
		# 아래에서 위로 넓어지는 모더니즘 콘크리트 기둥
		var p_bot: Array = [
			Vector3(-0.22, base_y, zc - 0.26), Vector3(0.22, base_y, zc - 0.26),
			Vector3(0.22, base_y, zc + 0.26), Vector3(-0.22, base_y, zc + 0.26)
		]
		var p_mid: Array = [
			Vector3(-0.30, base_y + 2.55, zc - 0.34), Vector3(0.30, base_y + 2.55, zc - 0.34),
			Vector3(0.30, base_y + 2.55, zc + 0.34), Vector3(-0.30, base_y + 2.55, zc + 0.34)
		]
		var p_top: Array = [
			Vector3(-0.56, valley_y - 0.05, zc - 0.42), Vector3(0.56, valley_y - 0.05, zc - 0.42),
			Vector3(0.56, valley_y - 0.05, zc + 0.42), Vector3(-0.56, valley_y - 0.05, zc + 0.42)
		]
		k.loft([p_bot, p_mid, p_top], true, true, true, 0.35)
		# 하부 강철 보호대 + 중앙 우수관
		if lod < 2:
			k.paint(Color("#545759"), 0.55, 0.5, 0.35)
			k.box(Vector3(0.50, 0.48, 0.58), Vector3(0, base_y + 0.24, zc), 0.015)
			k.iron()
			k.cyl(0.055, valley_y - base_y, Vector3(0.28, (base_y + valley_y) * 0.5, zc), "y", 10)
		# 좌우 날개 캔틸레버 보
		k.paint(Color("#9e9b92"), 0.82, 0.0, 0.42)
		for sx: float in [-1.0, 1.0]:
			beam_between(k, Vector3(sx * 0.30, valley_y - 0.28, zc), Vector3(sx * 2.15, tip_y - 0.20, zc), 0.26, 0.28, 0.02)

	# 2) 콘크리트 나비지붕 슬래브 (V자 단면, 양 끝 마감 없음)
	var bfly_prof: Array = [
		Vector2(-2.28, tip_y - 0.20), Vector2(-2.28, tip_y + 0.06),
		Vector2(-2.14, tip_y + 0.06), Vector2(-2.14, tip_y - 0.06),
		Vector2(-0.18, valley_y + 0.06), Vector2(0.18, valley_y + 0.06),
		Vector2(2.14, tip_y - 0.06), Vector2(2.14, tip_y + 0.06),
		Vector2(2.28, tip_y + 0.06), Vector2(2.28, tip_y - 0.20),
		Vector2(0.28, valley_y - 0.26), Vector2(-0.28, valley_y - 0.26)
	]
	k.paint(Color("#b0ada4"), 0.80, 0.0, 0.38)
	k.extrude(bfly_prof, -SEG_HALF, SEG_HALF, 0.35, [], false, false)

	# 처마 외측 회사 색 띠 (양쪽 날개 끝)
	k.livery(1, 0.40, 0.0, 0.20)
	for sx: float in [-1.0, 1.0]:
		var fx: float = sx * 2.29
		var fprof: Array = [
			Vector2(fx - 0.015, tip_y - 0.14), Vector2(fx + 0.015, tip_y - 0.14),
			Vector2(fx + 0.015, tip_y - 0.02), Vector2(fx - 0.015, tip_y - 0.02)
		]
		k.extrude(fprof, -SEG_HALF, SEG_HALF, 0.2, [], false, false)

	# 하부 콘크리트 리브 (2m 간격)
	if lod < 2:
		k.paint(Color("#96938a"), 0.84, 0.0, 0.44)
		for i: int in range(8):
			var zr: float = -7.0 + float(i) * 2.0
			for sx: float in [-1.0, 1.0]:
				beam_between(k, Vector3(sx * 0.25, valley_y - 0.24, zr), Vector3(sx * 2.20, tip_y - 0.22, zr), 0.14, 0.12, 0.01)

	# 3) 박스형 형광등 (야간 발광)
	for zl: float in [-6.0, -2.0, 2.0, 6.0]:
		for sx: float in [-1.10, 1.10]:
			var ly: float = lerpf(valley_y - 0.24, tip_y - 0.22, 0.5) - 0.06
			if lod < 2:
				k.paint(Color("#464a4f"), 0.45, 0.5, 0.25)
				k.box(Vector3(0.24, 0.08, 1.45), Vector3(sx, ly + 0.04, zl), 0.01)
			k.glow(Color("#edf7de"), 0.80, true)
			k.box(Vector3(0.16, 0.04, 1.32), Vector3(sx, ly - 0.01, zl), 0.0)

	# 4) 벤치, 사각 시계, 역명판
	_canopy_bench(k, Vector3(0, base_y, -1.6), "1975")
	_canopy_bench(k, Vector3(0, base_y, 6.2), "1975")
	_hang_clock(k, Vector3(0, 3.66, 0.0), "1975")
	_sign_board(k, Vector3(0, 3.70, -6.2), "1975")
	_sign_board(k, Vector3(0, 3.70, 2.2), "1975")
	return k


# ==============================================================================
# 5. canopy_2000: 강관 트러스와 유리 (16m, 폭 4.2m 승강장 위 y = 1.35)
# ==============================================================================
static func canopy_2000(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var base_y: float = PLATFORM_H
	var truss_bot_y: float = 4.48
	var truss_top_y: float = 5.10
	var roof_top_y: float = 5.45

	# 1) V형 강관 기둥 2조 (z = -4, +4)
	for zc: float in [-4.0, 4.0]:
		k.paint(Color("#4b535c"), 0.36, 0.78, 0.22)
		k.cyl(0.24, 0.12, Vector3(0, base_y + 0.06, zc), "y", 14, 0.015)
		k.cyl(0.14, 1.75, Vector3(0, base_y + 0.96, zc), "y", 14)
		# V자 분기 팔 4가닥 (±X, ±Z)
		var hub := Vector3(0, base_y + 1.82, zc)
		k.bright_steel()
		k.ball(0.17, hub, 10)
		k.paint(Color("#5a646e"), 0.34, 0.80, 0.18)
		for sx: float in [-1.0, 1.0]:
			strut(k, hub, Vector3(sx * 0.72, truss_top_y - 0.06, zc), 0.072, 10)
			if lod < 2:
				strut(k, hub, Vector3(sx * 1.98, 4.78, zc), 0.042, 8)
		if lod < 2:
			for sz: float in [-1.0, 1.0]:
				strut(k, hub, Vector3(0, truss_bot_y, zc + sz * 1.15), 0.055, 8)

	# 2) 중앙 3D 삼각 강관 공간트러스 (z: -8..+8, 양 끝 마감 없음)
	k.paint(Color("#6b747e"), 0.32, 0.82, 0.18)
	# 하부 1가닥 + 상부 2가닥 연속 강관
	for p: Vector2 in [Vector2(0.0, truss_bot_y), Vector2(-0.72, truss_top_y), Vector2(0.72, truss_top_y)]:
		var r: float = 0.065 if p.x == 0.0 else 0.055
		var ring: Array = []
		var ns: int = k.segs(10)
		for j: int in range(ns):
			var a: float = TAU * float(j) / float(ns)
			ring.append(Vector2(p.x + cos(a) * r, p.y + sin(a) * r))
		k.extrude(ring, -SEG_HALF, SEG_HALF, 0.9, [], false, false)

	# 트러스 사재(지그재그 대각 강관)
	if lod < 2:
		var steps: int = 16 if lod == 0 else 8
		var dz: float = 16.0 / float(steps)
		for i: int in range(steps):
			var z0: float = -SEG_HALF + float(i) * dz
			var z1: float = z0 + dz
			var zm: float = (z0 + z1) * 0.5
			for sx: float in [-1.0, 1.0]:
				strut(k, Vector3(0, truss_bot_y, z0), Vector3(sx * 0.72, truss_top_y, zm), 0.028, 6)
				strut(k, Vector3(sx * 0.72, truss_top_y, zm), Vector3(0, truss_bot_y, z1), 0.028, 6)
			if lod == 0:
				strut(k, Vector3(-0.72, truss_top_y, zm), Vector3(0.72, truss_top_y, zm), 0.026, 6)

	# 3) 아치형 횡방향 강관 리브 (2m 간격) + 곡면 유리 지붕 (양 끝 마감 없음)
	var arch_steps: int = 12 if lod == 0 else 6
	var glass_prof: Array = []
	for i: int in range(arch_steps + 1):
		var u: float = -1.0 + 2.0 * float(i) / float(arch_steps)
		var x: float = u * 2.26
		var y: float = roof_top_y - 0.62 * u * u
		glass_prof.append(Vector2(x, y + 0.045))
	for i: int in range(arch_steps, -1, -1):
		var u: float = -1.0 + 2.0 * float(i) / float(arch_steps)
		var x: float = u * 2.26
		var y: float = roof_top_y - 0.62 * u * u
		glass_prof.append(Vector2(x, y))
	k.paint(Color("#2a4658"), 0.08, 0.15, 0.04)
	k.extrude(glass_prof, -SEG_HALF, SEG_HALF, 0.5, [], false, false)

	# 유리 지붕 양쪽 배수 거터 + 회사 색 띠
	k.paint(Color("#464e56"), 0.35, 0.78, 0.2)
	for sx: float in [-1.0, 1.0]:
		var gx: float = sx * 2.26
		var gy: float = roof_top_y - 0.62
		var gprof: Array = [
			Vector2(gx - 0.07, gy - 0.08), Vector2(gx + 0.07, gy - 0.08),
			Vector2(gx + 0.07, gy + 0.08), Vector2(gx - 0.07, gy + 0.08)
		]
		k.extrude(gprof, -SEG_HALF, SEG_HALF, 0.3, [], false, false)
		k.livery(1, 0.28, 0.2, 0.1)
		var lprof: Array = [
			Vector2(gx + sx * 0.06, gy - 0.04), Vector2(gx + sx * 0.09, gy - 0.04),
			Vector2(gx + sx * 0.09, gy + 0.04), Vector2(gx + sx * 0.06, gy + 0.04)
		]
		k.extrude(lprof, -SEG_HALF, SEG_HALF, 0.2, [], false, false)

	# 횡방향 강관 아치 프레임 (2m 간격)
	if lod < 2:
		k.bright_steel()
		var nrib: int = 8 if lod == 0 else 4
		for i: int in range(nrib):
			var zr: float = -SEG_HALF + (float(i) + 0.5) * (16.0 / float(nrib))
			var pts: Array = []
			for j: int in range(9):
				var u: float = -1.0 + 2.0 * float(j) / 8.0
				pts.append(Vector3(u * 2.24, roof_top_y - 0.62 * u * u - 0.04, zr))
			k.tube(pts, 0.036, 6)

	# 4) 현대식 LED/할로겐 팬던트 조명 (야간 발광)
	for zl: float in [-6.0, -2.0, 2.0, 6.0]:
		if lod < 2:
			k.bright_steel()
			k.cyl(0.015, 0.42, Vector3(0, truss_bot_y - 0.20, zl), "y", 6)
			k.paint(Color("#404850"), 0.3, 0.8, 0.15)
			k.cyl(0.16, 0.08, Vector3(0, truss_bot_y - 0.42, zl), "y", 12, 0.01)
		k.glow(Color("#f4f8ff"), 0.88, true)
		k.cyl(0.13, 0.04, Vector3(0, truss_bot_y - 0.47, zl), "y", 12)

	# 5) 벤치, 시계, 역명판
	_canopy_bench(k, Vector3(0, base_y, -1.6), "2000")
	_canopy_bench(k, Vector3(0, base_y, 6.2), "2000")
	_hang_clock(k, Vector3(0, 3.68, 0.0), "2000")
	_sign_board(k, Vector3(0, 3.74, -6.2), "2000")
	_sign_board(k, Vector3(0, 3.74, 2.2), "2000")
	return k


# ==============================================================================
# 6. canopy_2020: 흰 곡면 막 (16m, 폭 4.2m 승강장 위 y = 1.35)
# ==============================================================================
static func canopy_2020(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var base_y: float = PLATFORM_H

	# 1) 조각적 유선형 백색 기둥 2개 (z = -4, +4)
	k.paint(Color("#eceff2"), 0.28, 0.08, 0.08)
	for zc: float in [-4.0, 4.0]:
		var col_rings: Array = []
		var col_steps: int = 7 if lod == 0 else 4
		var cseg: int = k.segs(14)
		for i: int in range(col_steps + 1):
			var t: float = float(i) / float(col_steps)
			var y: float = lerpf(base_y, 5.20, t)
			# 바닥 넓고 중간 잘록, 상부 좌우로 크게 펼쳐짐
			var rx: float = lerpf(0.24, 0.14, sin(t * PI * 0.65)) + pow(t, 3.0) * 0.95
			var rz: float = lerpf(0.38, 0.22, t * 0.5) + pow(t, 4.0) * 0.25
			var ring: Array = []
			for j: int in range(cseg):
				var a: float = TAU * float(j) / float(cseg)
				ring.append(Vector3(cos(a) * rx, y, zc + sin(a) * rz))
			col_rings.append(ring)
		k.loft(col_rings, true, true, true, 0.9)
		# 기둥 상부 날개 곡면 리브 (좌우로 유려하게 뻗음)
		if lod < 2:
			k.paint(Color("#d4dade"), 0.25, 0.35, 0.08)
			for sx: float in [-1.0, 1.0]:
				k.tube([
					Vector3(sx * 0.40, 4.88, zc),
					Vector3(sx * 1.15, 5.26, zc),
					Vector3(sx * 1.88, 5.36, zc),
					Vector3(sx * 2.34, 5.22, zc)
				], 0.055, 8)
		# 하부 다크 메탈 칼라
		if lod == 0:
			k.paint(Color("#252a30"), 0.3, 0.7, 0.1)
			k.cyl(0.28, 0.14, Vector3(0, base_y + 0.07, zc), "y", 14, 0.02)

	# 2) 물결치는 흰 인장 막(PTFE Membrane) 지붕 (z = ±8 높이 일치로 무봉합 연결)
	var nz: int = 16 if lod == 0 else (8 if lod == 1 else 4)
	var nx: int = 12 if lod == 0 else (6 if lod == 1 else 4)
	var mem_rings: Array = []
	for iz: int in range(nz + 1):
		var z: float = lerpf(-SEG_HALF, SEG_HALF, float(iz) / float(nz))
		# z = ±4에서 마루(wave = +1), z = -8, 0, +8에서 골(wave = -1)
		var wave: float = -cos(z * PI * 0.25)
		var ring: Array = []
		# 윗면 (-2.36 -> +2.36)
		for ix: int in range(nx + 1):
			var u: float = -1.0 + 2.0 * float(ix) / float(nx)
			var x: float = u * 2.36
			var gull: float = 0.28 * sin(absf(u) * PI * 0.85) - 0.18 * u * u
			var y: float = 5.18 + gull + wave * (0.14 + 0.22 * (1.0 - absf(u) * 0.5))
			ring.append(Vector3(x, y + 0.075, z))
		# 아랫면 (+2.36 -> -2.36)
		for ix: int in range(nx, -1, -1):
			var u: float = -1.0 + 2.0 * float(ix) / float(nx)
			var x: float = u * 2.36
			var gull: float = 0.28 * sin(absf(u) * PI * 0.85) - 0.18 * u * u
			var y: float = 5.18 + gull + wave * (0.14 + 0.22 * (1.0 - absf(u) * 0.5))
			ring.append(Vector3(x, y - 0.045, z))
		mem_rings.append(ring)
	k.paint(Color("#f4f6f8"), 0.30, 0.02, 0.06)
	k.loft(mem_rings, true, false, false, 0.85)

	# 3) 중앙 따뜻한 목재 천장 루버 띠 + 연속 라인 LED (야간 발광)
	k.wood(Color("#a87b4e"))
	var sof_prof: Array = [
		Vector2(-0.46, 5.02), Vector2(0.46, 5.02),
		Vector2(0.42, 5.10), Vector2(-0.42, 5.10)
	]
	k.extrude(sof_prof, -SEG_HALF, SEG_HALF, 0.3, [], false, false)

	# 회사 색 슬림 라인 + 양쪽 라인 LED
	k.livery(1, 0.25, 0.15, 0.05)
	for sx: float in [-0.48, 0.48]:
		var lp: Array = [
			Vector2(sx - 0.025, 5.01), Vector2(sx + 0.025, 5.01),
			Vector2(sx + 0.025, 5.06), Vector2(sx - 0.025, 5.06)
		]
		k.extrude(lp, -SEG_HALF, SEG_HALF, 0.2, [], false, false)

	k.glow(Color("#fff6e8"), 0.90, true)
	for sx: float in [-0.26, 0.26]:
		var ledp: Array = [
			Vector2(sx - 0.035, 4.985), Vector2(sx + 0.035, 4.985),
			Vector2(sx + 0.035, 5.02), Vector2(sx - 0.035, 5.02)
		]
		k.extrude(ledp, -SEG_HALF, SEG_HALF, 0.2, [], false, false)

	# 외곽 스테인리스 인장 케이블
	if lod < 2:
		k.bright_steel()
		for sx: float in [-1.0, 1.0]:
			var pts: Array = []
			for iz: int in range(9):
				var z: float = lerpf(-SEG_HALF, SEG_HALF, float(iz) / 8.0)
				var wave: float = -cos(z * PI * 0.25)
				var y: float = 5.18 + 0.28 * sin(PI * 0.85) - 0.18 + wave * 0.25
				pts.append(Vector3(sx * 2.38, y, z))
			k.tube(pts, 0.026, 6)

	# 4) 벤치, 슬림 디지털 시계, 역명판
	_canopy_bench(k, Vector3(0, base_y, -1.6), "2020")
	_canopy_bench(k, Vector3(0, base_y, 6.2), "2020")
	_hang_clock(k, Vector3(0, 3.80, 0.0), "2020")
	_sign_board(k, Vector3(0, 3.84, -6.2), "2020")
	_sign_board(k, Vector3(0, 3.84, 2.2), "2020")
	return k
