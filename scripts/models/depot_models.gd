class_name DepotModels
extends RefCounted

# 역 건물(4종), 터널 입구(4종), 교량(4종) 모형 묶음(S2).
# 좌표: 미터, 앞은 -Z, 위는 +Y, 원점은 지면/레일 기준 가운데.
# 역 건물: 터 가로(Z) 40m(-20..+20), 깊이(X) 12m(-6..+6). 승강장 쪽은 -X, 광장 쪽은 +X.
# 터널 입구: 앞(-Z)이 입구, 길이 z -4..+4m, 바닥 비움, 안쪽 높이 6.4m.
# 교량: z -8..+8m(16m 한 칸), 교각은 y 0..-8m로 아래로 뻗음, 사장교 주탑 45m.

const B := preload("res://scripts/models/building_models.gd")
const S := preload("res://scripts/models/station_models.gd")

const TAXI_YELLOW := Color("#dfaf24")
const TAXI_DARK := Color("#23262b")
const BRICK_RICH := Color("#5e241b")
const SLATE_DEEP := Color("#242b34")
const SOLAR_BLUE := Color("#162842")
const SOLAR_FRAME := Color("#7b8590")
const TUNNEL_BLACK := Color("#0a0b0d")
const SOOT_DARK := Color("#18191b")
const BRIDGE_STEEL := Color("#465564")
const BRIDGE_STEEL_DARK := Color("#2e3842")


static func names() -> Array:
	return [
		"station_1950",
		"station_1975",
		"station_2000",
		"station_2020",
		"tunnel_rail_1",
		"tunnel_rail_2",
		"tunnel_road",
		"tunnel_highway",
		"bridge_truss_16",
		"bridge_pier",
		"bridge_girder_16",
		"bridge_cable_tower",
	]


static func build(id: String, lod: int) -> MeshKit:
	match id:
		"station_1950": return _station_1950(lod)
		"station_1975": return _station_1975(lod)
		"station_2000": return _station_2000(lod)
		"station_2020": return _station_2020(lod)
		"tunnel_rail_1": return _tunnel_rail(lod, 5.2)
		"tunnel_rail_2": return _tunnel_rail(lod, 9.6)
		"tunnel_road": return _tunnel_road(lod, 9.0, 2)
		"tunnel_highway": return _tunnel_road(lod, 15.0, 4)
		"bridge_truss_16": return _bridge_truss_16(lod)
		"bridge_pier": return _bridge_pier(lod)
		"bridge_girder_16": return _bridge_girder_16(lod)
		"bridge_cable_tower": return _bridge_cable_tower(lod)
	return MeshKit.new(lod)


# ==============================================================================
# 공통 건축 부품: 둥근 창, 아치 출입구/창, 시계 문자판, 광장 계단·택시 승강장
# ==============================================================================

# X축 면(face_dir: +1은 +X, -1은 -X)에 박히는 둥근 장미창(Oculus / Rose Window)
static func _round_window_x(
	k: MeshKit,
	x_face: float,
	y: float,
	z: float,
	r: float,
	face_dir: float,
	ring_col: Color,
	mullion_col: Color,
	spokes: int = 8
) -> void:
	var n: int = 20 if k.lod == 0 else (12 if k.lod == 1 else 8)
	var keep: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis.IDENTITY, Vector3(x_face, y, z))
	# 바깥 석재 테두리(두꺼운 원형 프레임)
	k.paint(ring_col, 0.65, 0.0, 0.24)
	k.cyl(r + 0.28, 0.34, Vector3(face_dir * 0.06, 0.0, 0.0), "x", n, 0.03)
	# 안쪽 오목 턱(어두운 창틀, 바깥 끝 0.22)
	k.paint(Color("#25282c"), 0.55, 0.2, 0.25)
	k.cyl(r + 0.04, 0.18, Vector3(face_dir * 0.13, 0.0, 0.0), "x", n)
	# 발광 유리 원판 (바깥 끝 0.245로 창틀보다 앞에 노출)
	B.set_glass(k, true, 0, 0.34)
	k.cyl(r - 0.04, 0.07, Vector3(face_dir * 0.21, 0.0, 0.0), "x", n)
	if k.lod == 0:
		# 중앙 원형 허브 + 방사형 창살 + 사방 쐐기돌(keystone)
		k.paint(mullion_col, 0.45, 0.2, 0.15)
		k.cyl(r * 0.28, 0.10, Vector3(face_dir * 0.23, 0.0, 0.0), "x", 14)
		for i: int in range(spokes):
			var a: float = TAU * float(i) / float(spokes)
			var rk: Transform3D = k.xf
			k.xf = k.xf * Transform3D(Basis(Vector3.RIGHT, a), Vector3(face_dir * 0.235, 0.0, 0.0))
			k.box(Vector3(0.06, r * 1.94, 0.065), Vector3.ZERO, 0.0)
			k.xf = rk
		k.paint(ring_col.lightened(0.06), 0.62, 0.0, 0.22)
		for i: int in range(4):
			var a: float = PI * 0.5 * float(i)
			var ky: float = sin(a) * (r + 0.24)
			var kz: float = cos(a) * (r + 0.24)
			var sz: Vector3 = Vector3(0.42, 0.32, 0.24) if i % 2 == 0 else Vector3(0.42, 0.24, 0.32)
			k.box(sz, Vector3(face_dir * 0.09, ky, kz), 0.02)
	k.xf = keep


# X축 면에 놓는 반원 아치 창문 또는 출입구 (is_door=true면 하부 목재/유리 양개문)
static func _arch_opening_x(
	k: MeshKit,
	x_face: float,
	y0: float,
	z: float,
	w: float,
	h: float,
	face_dir: float,
	stone_col: Color,
	is_door: bool,
	is_lit: bool = true
) -> void:
	var keep: Transform3D = k.xf
	# extrude는 Z축 압출이므로 +X 면은 rot_y = +PI/2 (-Z가 -X를 봄? 확인: +X가 바깥)
	# 로컬 -Z가 바깥쪽(face_dir * X)을 보도록 회전
	var rot_y: float = -PI * 0.5 if face_dir > 0.0 else PI * 0.5
	k.xf = k.xf * Transform3D(Basis(Vector3.UP, rot_y), Vector3(x_face, y0, z))
	var r: float = w * 0.5
	var side_h: float = maxf(0.8, h - r)
	var seg: int = 10 if k.lod == 0 else 6
	# 석재 아치 테두리 (바깥면 -0.22, 벽면 안쪽 +0.16)
	k.paint(stone_col, 0.66, 0.0, 0.26)
	var outer_p: Array = MeshKit.arch_profile(w + 0.52, 0.0, side_h, h + 0.26, seg)
	k.extrude(outer_p, -0.22, 0.16, 0.4)
	# 안쪽 어두운 오목 배면 (유리/문 뒤에 위치: -0.04..+0.12)
	k.paint(Color("#1a1d21"), 0.80, 0.0, 0.2)
	var inner_p: Array = MeshKit.arch_profile(w, 0.04, side_h, h, seg)
	k.extrude(inner_p, -0.04, 0.12, 0.4)
	# 유리 또는 문 (-0.23..-0.05로 오목 테두리 안에 정밀하게 노출)
	if is_door:
		var door_h: float = minf(2.45, side_h - 0.08)
		k.paint(Color("#472b1b"), 0.52, 0.05, 0.22)
		k.box(Vector3(w * 0.90, door_h, 0.12), Vector3(0.0, door_h * 0.5 + 0.04, -0.18), 0.0)
		B.set_glass(k, is_lit, 0, 0.34)
		for sx: float in [-w * 0.22, w * 0.22]:
			k.box(Vector3(w * 0.32, door_h * 0.52, 0.06), Vector3(sx, door_h * 0.58, -0.235), 0.0)
		var fan_p: Array = MeshKit.arch_profile(w * 0.90, door_h, side_h, h - 0.05, seg)
		k.extrude(fan_p, -0.24, -0.10, 0.4)
		if k.lod == 0:
			# 문틀 중앙 세로대 + 상인방 + 황동 손잡이
			k.paint(Color("#362014"), 0.50, 0.05, 0.20)
			k.box(Vector3(0.10, door_h, 0.14), Vector3(0.0, door_h * 0.5 + 0.04, -0.20), 0.0)
			k.paint(B.TRIM_CREAM, 0.48, 0.0, 0.14)
			k.box(Vector3(w * 0.92, 0.09, 0.10), Vector3(0.0, door_h + 0.06, -0.23), 0.0)
			k.brass()
			for sx: float in [-0.14, 0.14]:
				k.box(Vector3(0.04, 0.34, 0.08), Vector3(sx, 1.18, -0.26), 0.0)
	else:
		B.set_glass(k, is_lit, 0, 0.30)
		var win_p: Array = MeshKit.arch_profile(w * 0.90, 0.12, side_h, h - 0.05, seg)
		k.extrude(win_p, -0.235, -0.06, 0.4)
		if k.lod == 0:
			k.paint(B.TRIM_CREAM, 0.48, 0.0, 0.14)
			k.box(Vector3(0.065, h - 0.20, 0.07), Vector3(0.0, h * 0.5, -0.245), 0.0)
			k.box(Vector3(w * 0.90, 0.075, 0.07), Vector3(0.0, side_h, -0.245), 0.0)
			k.box(Vector3(w * 0.90, 0.06, 0.07), Vector3(0.0, side_h * 0.52, -0.245), 0.0)
			k.paint(stone_col, 0.65, 0.0, 0.24)
			k.box(Vector3(w + 0.72, 0.15, 0.40), Vector3(0.0, 0.02, -0.14), 0.015)
	# 아치 꼭대기 쐐기돌(keystone)
	if k.lod == 0:
		k.paint(stone_col.lightened(0.07), 0.60, 0.0, 0.20)
		k.box(Vector3(0.32, 0.46, 0.34), Vector3(0.0, h + 0.18, -0.12), 0.02)
	k.xf = keep


# 시계 문자판 (축 방향 axis: "x" 또는 "z", 정면 방향 dir: ±1)
static func _clock_face(k: MeshKit, center: Vector3, r: float, axis: String, dir: float, bezel_col: Color, square: bool = false) -> void:
	var n: int = 20 if k.lod == 0 else 12
	var off: Vector3 = Vector3(dir * 0.08, 0.0, 0.0) if axis == "x" else Vector3(0.0, 0.0, dir * 0.08)
	var face_off: Vector3 = Vector3(dir * 0.165, 0.0, 0.0) if axis == "x" else Vector3(0.0, 0.0, dir * 0.165)
	k.paint(bezel_col, 0.32, 0.75, 0.14)
	if square:
		var sz: Vector3 = Vector3(0.22, r * 2.25, r * 2.25) if axis == "x" else Vector3(r * 2.25, r * 2.25, 0.22)
		k.box(sz, center + off, 0.03)
		k.glow(Color("#fff3d6"), 0.78, true)
		var fsz: Vector3 = Vector3(0.08, r * 1.92, r * 1.92) if axis == "x" else Vector3(r * 1.92, r * 1.92, 0.08)
		k.box(fsz, center + face_off, 0.0)
	else:
		k.cyl(r + 0.14, 0.22, center + off, axis, n, 0.025)
		k.glow(Color("#fff3d6"), 0.78, true)
		k.cyl(r, 0.09, center + face_off, axis, n)
	if k.lod == 0:
		var hand_off: Vector3 = Vector3(dir * 0.225, 0.0, 0.0) if axis == "x" else Vector3(0.0, 0.0, dir * 0.225)
		k.paint(Color("#17191c"), 0.4, 0.4, 0.1)
		# 12개 시각 눈금
		for i: int in range(12):
			var a: float = TAU * float(i) / 12.0
			var major: bool = i % 3 == 0
			var tr: float = r * 0.80
			var pt: Vector3 = Vector3(0.0, cos(a) * tr, sin(a) * tr) if axis == "x" else Vector3(sin(a) * tr, cos(a) * tr, 0.0)
			var ms: float = 0.09 if major else 0.05
			k.box(Vector3(0.04, ms, ms), center + hand_off + pt, 0.0)
		# 시침(10시 방향) & 분침(2시 방향) — 역 시계의 클래식한 10시 10분 표정
		var keep: Transform3D = k.xf
		var rot_axis: Vector3 = Vector3.RIGHT if axis == "x" else Vector3.BACK
		k.xf = keep * Transform3D(Basis(rot_axis, -0.55), center + hand_off)
		k.box(Vector3(0.04, r * 0.56, 0.07) if axis == "x" else Vector3(0.07, r * 0.56, 0.04), Vector3(0.0, r * 0.24, 0.0), 0.0)
		k.xf = keep * Transform3D(Basis(rot_axis, 0.78), center + hand_off)
		k.box(Vector3(0.04, r * 0.76, 0.05) if axis == "x" else Vector3(0.05, r * 0.76, 0.04), Vector3(0.0, r * 0.34, 0.0), 0.0)
		k.xf = keep
		k.brass()
		k.ball(r * 0.09, center + hand_off, 8)


# 광장 계단 (+X 방향 내림 계단, x0에서 x1까지 y_top -> y_bot)
static func _plaza_stairs_x(
	k: MeshKit,
	x_top: float,
	x_bot: float,
	z_center: float,
	width_z: float,
	y_top: float,
	y_bot: float,
	steps: int,
	step_col: Color,
	rail_col: Color
) -> void:
	var n: int = steps if k.lod == 0 else maxi(3, steps / 2)
	var dx: float = (x_bot - x_top) / float(n)
	var dy: float = (y_top - y_bot) / float(n)
	k.paint(step_col, 0.74, 0.0, 0.32)
	for i: int in range(n):
		var sx0: float = x_top + float(i) * dx
		var sy_top: float = y_top - float(i) * dy
		var step_h: float = sy_top - y_bot
		k.box(Vector3(dx + 0.04, step_h, width_z), Vector3(sx0 + dx * 0.5, y_bot + step_h * 0.5, z_center), 0.012 if k.lod == 0 else 0.0)
	# 양쪽 석재 측벽(cheek walls)
	var span_x: float = x_bot - x_top
	for sz: float in [-1.0, 1.0]:
		var wz: float = z_center + sz * (width_z * 0.5 + 0.24)
		k.paint(step_col.lightened(0.06), 0.70, 0.0, 0.28)
		k.box(Vector3(span_x + 0.35, y_top - y_bot + 0.18, 0.44), Vector3((x_top + x_bot) * 0.5, y_bot + (y_top - y_bot + 0.18) * 0.5, wz), 0.02 if k.lod == 0 else 0.0)
		# 하단 기둥 받침
		k.box(Vector3(0.56, y_top - y_bot + 0.42, 0.56), Vector3(x_bot + 0.12, y_bot + (y_top - y_bot + 0.42) * 0.5, wz), 0.02 if k.lod == 0 else 0.0)
	# 중앙·측면 금속 난간
	if k.lod == 0:
		k.paint(rail_col, 0.38, 0.7, 0.2)
		for rz: float in [z_center - width_z * 0.26, z_center + width_z * 0.26]:
			k.tube([Vector3(x_top + 0.1, y_top + 0.90, rz), Vector3(x_bot - 0.1, y_bot + 0.90, rz)], 0.032, 6)
			k.cyl(0.028, 0.90, Vector3(x_top + 0.1, y_top + 0.45, rz), "y", 6)
			k.cyl(0.028, 0.90, Vector3(x_bot - 0.1, y_bot + 0.45, rz), "y", 6)


# 광장 택시 승강장 표지판과 대기 노면 표시 (x_curb 부근, +X 측)
static func _taxi_bay_markings(k: MeshKit, x_bay: float, z0: float, z1: float, y: float) -> void:
	var length: float = z1 - z0
	var zc: float = (z0 + z1) * 0.5
	# 어두운 아스팔트 택시 승차대 포켓
	k.paint(Color("#2d3035"), 0.88, 0.0, 0.40)
	k.box(Vector3(2.2, 0.06, length), Vector3(x_bay, y + 0.03, zc), 0.0)
	# 노란 택시 전용 연석 띠 + 주차 구획선
	k.paint(TAXI_YELLOW, 0.62, 0.0, 0.22)
	k.box(Vector3(0.22, 0.10, length), Vector3(x_bay - 1.15, y + 0.06, zc), 0.0)
	if k.lod < 2:
		k.box(Vector3(1.8, 0.03, 0.14), Vector3(x_bay, y + 0.065, z0 + 0.2), 0.0)
		k.box(Vector3(1.8, 0.03, 0.14), Vector3(x_bay, y + 0.065, z1 - 0.2), 0.0)
		k.box(Vector3(1.8, 0.03, 0.14), Vector3(x_bay, y + 0.065, zc), 0.0)
	# 택시 승강장 표지 기둥 (체커 띠 + 발광 사인박스)
	var px: float = x_bay - 1.32
	var pz: float = z0 + 0.55
	k.iron()
	k.cyl(0.055, 2.75, Vector3(px, y + 1.375, pz), "y", 8)
	k.paint(TAXI_YELLOW, 0.40, 0.1, 0.15)
	k.box(Vector3(0.18, 0.52, 0.88), Vector3(px, y + 2.55, pz), 0.02)
	k.glow(Color("#ffe066"), 0.72, true)
	k.box(Vector3(0.21, 0.32, 0.72), Vector3(px, y + 2.58, pz), 0.0)
	if k.lod == 0:
		k.paint(TAXI_DARK, 0.5, 0.2, 0.15)
		for i: int in range(4):
			k.box(Vector3(0.22, 0.07, 0.12), Vector3(px, y + 2.38, pz - 0.30 + float(i) * 0.20), 0.0)


# 승강장 측(-X) 역명판 (회사 색 띠 포함)
static func _station_fascia_sign(k: MeshKit, pos: Vector3, length_z: float, h: float, face_dir: float, frame_col: Color, bg_col: Color) -> void:
	if k.lod >= 2:
		return
	k.paint(frame_col, 0.45, 0.3, 0.2)
	k.box(Vector3(0.18, h + 0.16, length_z + 0.18), pos, 0.02)
	k.paint(bg_col, 0.38, 0.0, 0.15)
	k.box(Vector3(0.12, h, length_z), pos + Vector3(face_dir * 0.06, 0.0, 0.0), 0.0)
	k.livery(1, 0.32, 0.0, 0.12)
	k.box(Vector3(0.13, h * 0.22, length_z), pos + Vector3(face_dir * 0.07, -h * 0.32, 0.0), 0.0)
	if k.lod == 0:
		k.paint(Color("#1d2126"), 0.45, 0.0, 0.1)
		k.box(Vector3(0.06, h * 0.18, length_z * 0.62), pos + Vector3(face_dir * 0.11, h * 0.08, 0.0), 0.0)


# ==============================================================================
# 1. station_1950: 붉은 벽돌과 돌, 시계탑, 둥근 창, 지붕 차양
#    터: z -20..+20 (40m), x -6..+6 (12m). 승강장 -X, 광장 +X. 높이 ~23.5m
# ==============================================================================
static func _station_1950(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var base_y: float = 0.14
	var plinth_y: float = 1.05

	# 1) 광장 포장(40m x 12m) & 화강암/석회암 기단
	k.paint(Color("#8c887e"), 0.86, 0.0, 0.38)
	k.box(Vector3(12.0, base_y, 40.0), Vector3(0.0, base_y * 0.5, 0.0), 0.0)
	# 건물 본체 기단 (x: -5.45 .. +2.05, z: -18.4 .. +18.4)
	k.paint(B.GRANITE, 0.80, 0.0, 0.42)
	k.box(Vector3(7.5, plinth_y - base_y, 36.8), Vector3(-1.70, base_y + (plinth_y - base_y) * 0.5, 0.0), 0.02 if lod == 0 else 0.0)
	# 기단 상단 석회암 테두리(water table)
	k.paint(B.LIMESTONE, 0.68, 0.0, 0.28)
	k.box(Vector3(7.75, 0.16, 37.05), Vector3(-1.70, plinth_y + 0.02, 0.0), 0.02 if lod == 0 else 0.0)

	# LOD 2 초경량 실루엣 경로 (600 삼각형 이하 유지)
	if lod == 2:
		# 좌우 2층 적벽돌 날개 + 중앙 파빌리온
		k.paint(BRICK_RICH, 0.84, 0.0, 0.42)
		k.box(Vector3(6.6, 7.8, 36.0), Vector3(-1.70, plinth_y + 3.9, 0.0), 0.0)
		k.box(Vector3(7.2, 10.2, 13.6), Vector3(-1.60, plinth_y + 5.1, 0.0), 0.0)
		# 석회암 띠 & 둥근 창/창문 띠
		k.paint(B.LIMESTONE, 0.68, 0.0, 0.28)
		k.box(Vector3(7.0, 0.5, 36.4), Vector3(-1.70, plinth_y + 7.9, 0.0), 0.0)
		k.box(Vector3(7.6, 0.6, 14.0), Vector3(-1.60, plinth_y + 10.3, 0.0), 0.0)
		B.set_glass(k, true, 0, 0.30)
		k.box(Vector3(6.8, 2.2, 33.0), Vector3(-1.70, plinth_y + 2.4, 0.0), 0.0)
		k.box(Vector3(6.8, 1.8, 33.0), Vector3(-1.70, plinth_y + 5.8, 0.0), 0.0)
		k.cyl(1.85, 7.5, Vector3(-1.60, 7.8, 0.0), "x", 8)
		# 날개 지붕 & 중앙 지붕
		B.hip_roof(k, -1.70, -12.4, 6.6, 11.2, plinth_y + 8.1, 2.6, SLATE_DEEP, B.LIMESTONE, 0.28)
		B.hip_roof(k, -1.70, 12.4, 6.6, 11.2, plinth_y + 8.1, 2.6, SLATE_DEEP, B.LIMESTONE, 0.28)
		B.hip_roof(k, -1.60, 0.0, 7.2, 13.6, plinth_y + 10.5, 2.8, SLATE_DEEP, B.LIMESTONE, 0.32)
		# 시계탑 & 구리 돔 (높이 ~23.2m)
		k.paint(BRICK_RICH, 0.84, 0.0, 0.42)
		k.box(Vector3(4.3, 6.6, 4.3), Vector3(-1.60, 14.5, 0.0), 0.0)
		k.paint(B.LIMESTONE, 0.68, 0.0, 0.28)
		k.box(Vector3(4.6, 0.6, 4.6), Vector3(-1.60, 17.8, 0.0), 0.0)
		k.glow(Color("#fff3d6"), 0.78, true)
		k.box(Vector3(4.5, 2.1, 2.1), Vector3(-1.60, 15.6, 0.0), 0.0)
		k.box(Vector3(2.1, 2.1, 4.5), Vector3(-1.60, 15.6, 0.0), 0.0)
		k.paint(B.ROOF_COPPER, 0.50, 0.35, 0.22)
		k.cone(2.1, 0.18, 4.2, Vector3(-1.60, 20.1, 0.0), "y", 8)
		# 광장 차양 & 택시 승강장 지붕
		k.paint(Color("#2a3d36"), 0.5, 0.4, 0.3)
		k.box(Vector3(2.9, 0.5, 13.4), Vector3(3.45, 4.8, 0.0), 0.0)
		k.livery(1, 0.35, 0.0, 0.2)
		k.box(Vector3(3.0, 0.22, 13.5), Vector3(3.45, 4.6, 0.0), 0.0)
		k.paint(Color("#2a3d36"), 0.5, 0.4, 0.3)
		k.box(Vector3(2.2, 0.4, 6.2), Vector3(3.5, 3.1, 13.0), 0.0)
		return k

	# 2) 좌우 적벽돌 날개 (북 z: -18.0..-6.8, 남 z: +6.8..+18.0, x: -5.0..+1.6)
	var wing_x: float = -1.70
	var wing_w: float = 6.6
	for sz: float in [-1.0, 1.0]:
		var wz: float = sz * 12.4
		var seed_w: int = 201 if sz < 0.0 else 209
		var wing_sides: Array = [0, 2, 3] if sz < 0.0 else [1, 2, 3]
		# 1층 석회암 러스터케이션(rusticated stone) + 2층 적벽돌
		B.facade_block(k, Vector2(wing_x, wz), wing_w, 11.2, plinth_y, 1, 3.85, 2, 4, B.LIMESTONE, 0.72, 0.32, B.TRIM_CREAM, seed_w, {
			"recess": 0.24, "pier_w": 0.62, "corner_w": 0.78, "sill_h": 0.85, "head_h": 0.65,
			"max_win_w": 1.35, "lit_ratio": 0.62, "sides": wing_sides
		})
		# 층간 돌림띠 (belt course)
		k.paint(B.LIMESTONE.lightened(0.05), 0.64, 0.0, 0.25)
		k.box(Vector3(wing_w + 0.32, 0.28, 11.52), Vector3(wing_x, plinth_y + 3.92, wz), 0.025 if lod == 0 else 0.0)
		# 2층 적벽돌 외벽
		B.facade_block(k, Vector2(wing_x, wz), wing_w, 11.2, plinth_y + 4.05, 1, 3.75, 2, 4, BRICK_RICH, 0.84, 0.40, B.LIMESTONE, seed_w + 5, {
			"recess": 0.24, "pier_w": 0.65, "corner_w": 0.82, "sill_h": 0.75, "head_h": 0.65,
			"max_win_w": 1.28, "lit_ratio": 0.55, "sides": wing_sides
		})
		# 모서리 석회암 꿴돌(quoins)
		if lod == 0:
			k.paint(B.LIMESTONE, 0.68, 0.0, 0.26)
			for q: int in range(6):
				var qy: float = plinth_y + 4.35 + float(q) * 0.58
				var qz: float = wz + sz * (5.6 - 0.12)
				var qlen: float = 0.70 if q % 2 == 0 else 0.46
				for sx: float in [-1.0, 1.0]:
					k.box(Vector3(qlen, 0.42, 0.42), Vector3(wing_x + sx * (wing_w * 0.5 + 0.02 - qlen * 0.45), qy, qz), 0.015)
		# 상부 치형 처마 돌림띠 + 슬레이트 모임지붕 + 지붕창/굴뚝
		var wing_top: float = plinth_y + 7.80
		B.cornice(k, wing_x, wz, wing_w, 11.2, wing_top, 0.52, B.LIMESTONE, 0.34, true)
		B.hip_roof(k, wing_x, wz, wing_w, 11.2, wing_top + 0.48, 2.75, SLATE_DEEP, B.LIMESTONE, 0.36)
		# 옥상 벽돌 굴뚝
		B.chimney(k, Vector3(wing_x, wing_top + 1.2, wz + sz * 3.4), 0.92, 0.92, 3.2, BRICK_RICH, 2)
		# 지붕창 2개씩 (+X, -X)
		if lod == 0:
			for dz: float in [-2.0, 2.0]:
				B.dormer(k, Vector3(wing_x + 2.25, wing_top + 1.65, wz + dz), -PI * 0.5, 1.22, 1.32, 1.65, B.LIMESTONE, SLATE_DEEP, dz < 0.0)
				B.dormer(k, Vector3(wing_x - 2.25, wing_top + 1.65, wz + dz), PI * 0.5, 1.22, 1.32, 1.65, B.LIMESTONE, SLATE_DEEP, dz > 0.0)

	# 3) 중앙 대합실 파빌리온 (z: -6.9..+6.9, x: -5.2..+2.0 -> 7.2m x 13.8m, 높이 11.4m)
	var hall_x: float = -1.60
	var hall_w: float = 7.2
	var hall_d: float = 13.8
	var hall_mid_y: float = plinth_y + 4.05
	var hall_top_y: float = plinth_y + 10.35
	# 1층 석회암 본체
	k.paint(B.LIMESTONE, 0.72, 0.0, 0.30)
	k.box(Vector3(hall_w, 4.05, hall_d), Vector3(hall_x, plinth_y + 2.025, 0.0), 0.02 if lod == 0 else 0.0)
	# 2~3층 적벽돌 본체
	k.paint(BRICK_RICH, 0.84, 0.0, 0.40)
	k.box(Vector3(hall_w, 6.30, hall_d), Vector3(hall_x, hall_mid_y + 3.15, 0.0), 0.02 if lod == 0 else 0.0)
	# 중앙 돌출 리잘리트(risalit) 기둥쌍 & 수평 석회암 띠
	k.paint(B.LIMESTONE, 0.68, 0.0, 0.26)
	k.box(Vector3(hall_w + 0.34, 0.34, hall_d + 0.34), Vector3(hall_x, hall_mid_y, 0.0), 0.02 if lod == 0 else 0.0)
	for sx: float in [-1.0, 1.0]:
		var fx: float = hall_x + sx * (hall_w * 0.5)
		# 네 쌍의 수직 석회암 벽기둥(pilasters)
		for pz: float in [-6.5, -2.95, 2.95, 6.5]:
			k.paint(B.LIMESTONE, 0.66, 0.0, 0.26)
			k.box(Vector3(0.42, 10.35, 0.78), Vector3(fx + sx * 0.14, plinth_y + 5.175, pz), 0.02 if lod == 0 else 0.0)
			if lod == 0:
				k.box(Vector3(0.56, 0.36, 0.96), Vector3(fx + sx * 0.16, hall_top_y - 0.18, pz), 0.02)
				k.box(Vector3(0.56, 0.38, 0.96), Vector3(fx + sx * 0.16, plinth_y + 0.19, pz), 0.02)
		# 1층 3련 아치 출입구 (광장 +X 및 승강장 -X 양면)
		for az: float in [-4.5, 0.0, 4.5]:
			var aw: float = 2.65 if az == 0.0 else 2.05
			var ah: float = 3.55 if az == 0.0 else 3.25
			_arch_opening_x(k, fx, plinth_y, az, aw, ah, sx, B.LIMESTONE, true, true)
		# 2~3층 중앙 대형 둥근 장미창(Oculus / Rose Window, 지름 3.9m)
		_round_window_x(k, fx, hall_mid_y + 3.25, 0.0, 1.95, sx, B.LIMESTONE, B.TRIM_CREAM, 8)
		# 좌우 대형 아치형 홀 창문
		for wz: float in [-4.65, 4.65]:
			_arch_opening_x(k, fx, hall_mid_y + 0.65, wz, 2.05, 4.55, sx, B.LIMESTONE, false, true)
	# 중앙 파빌리온 상부 코니스 & 삼각 페디먼트(+X, -X) & 높은 모임 지붕
	B.cornice(k, hall_x, 0.0, hall_w, hall_d, hall_top_y, 0.60, B.LIMESTONE, 0.36, true)
	# 페디먼트(+X 광장면과 -X 승강장면, 지붕 경사면 속으로 깊이 연결해 뒤쪽 틈 제거)
	for sx: float in [-1.0, 1.0]:
		var px: float = hall_x + sx * (hall_w * 0.5 + 0.14)
		var pkeep: Transform3D = k.xf
		k.xf = k.xf * Transform3D(Basis(Vector3.UP, -PI * 0.5 if sx > 0.0 else PI * 0.5), Vector3(px, hall_top_y + 0.56, 0.0))
		k.paint(B.LIMESTONE, 0.66, 0.0, 0.25)
		k.extrude([Vector2(-4.3, 0.0), Vector2(4.3, 0.0), Vector2(0.0, 1.85)], -0.26, 2.1, 0.3)
		k.paint(BRICK_RICH.darkened(0.12), 0.80, 0.0, 0.35)
		k.extrude([Vector2(-3.4, 0.20), Vector2(3.4, 0.20), Vector2(0.0, 1.44)], -0.32, -0.20, 0.3)
		k.xf = pkeep
	# 중앙 파빌리온 지붕 (깊은 슬레이트 + 상단 철제 마루 장식)
	B.hip_roof(k, hall_x, 0.0, hall_w + 0.15, hall_d + 0.15, hall_top_y + 0.54, 2.85, SLATE_DEEP, B.LIMESTONE, 0.38)
	if lod == 0:
		k.iron()
		k.box(Vector3(0.14, 0.38, 6.0), Vector3(hall_x, hall_top_y + 3.58, 0.0), 0.0)

	# 4) 상징 시계탑 (중앙 지붕 위 y = 12.6 .. 23.4m, 4.4m x 4.4m — 9~24m 범위 엄수)
	var tw_x: float = hall_x
	var tw_base: float = hall_top_y + 1.2
	# 시계탑 하부 적벽돌 몸통
	k.paint(BRICK_RICH, 0.84, 0.0, 0.38)
	k.box(Vector3(4.4, 2.4, 4.4), Vector3(tw_x, tw_base + 1.2, 0.0), 0.02 if lod == 0 else 0.0)
	k.paint(B.LIMESTONE, 0.68, 0.0, 0.25)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			k.box(Vector3(0.58, 5.7, 0.58), Vector3(tw_x + sx * 2.08, tw_base + 2.85, sz * 2.08), 0.02 if lod == 0 else 0.0)
	k.box(Vector3(4.85, 0.28, 4.85), Vector3(tw_x, tw_base + 2.45, 0.0), 0.02 if lod == 0 else 0.0)
	# 시계부(Clock Stage)
	var clk_y: float = tw_base + 4.00
	k.paint(B.LIMESTONE, 0.66, 0.0, 0.25)
	k.box(Vector3(4.3, 3.05, 4.3), Vector3(tw_x, clk_y, 0.0), 0.02 if lod == 0 else 0.0)
	# 4면 대형 조명 시계 (+X, -X, +Z, -Z)
	_clock_face(k, Vector3(tw_x + 2.15, clk_y, 0.0), 1.18, "x", 1.0, Color("#c49a45"), false)
	_clock_face(k, Vector3(tw_x - 2.15, clk_y, 0.0), 1.18, "x", -1.0, Color("#c49a45"), false)
	_clock_face(k, Vector3(tw_x, clk_y, 2.15), 1.18, "z", 1.0, Color("#c49a45"), false)
	_clock_face(k, Vector3(tw_x, clk_y, -2.15), 1.18, "z", -1.0, Color("#c49a45"), false)
	# 시계부 상단 코니스 + 종탑 랜턴(Belfry)
	var belfry_y: float = tw_base + 5.55
	B.cornice(k, tw_x, 0.0, 4.3, 4.3, belfry_y, 0.42, B.LIMESTONE, 0.32, true)
	var lan_y: float = belfry_y + 0.42
	k.paint(B.LIMESTONE, 0.66, 0.0, 0.24)
	k.cyl(1.68, 0.24, Vector3(tw_x, lan_y + 0.12, 0.0), "y", 16)
	k.glow(Color("#ffe2a0"), 0.62, true)
	k.cyl(0.98, 1.15, Vector3(tw_x, lan_y + 0.78, 0.0), "y", 12)
	k.paint(B.LIMESTONE, 0.66, 0.0, 0.24)
	var n_col: int = 8 if lod == 0 else 4
	for i: int in range(n_col):
		var a: float = TAU * float(i) / float(n_col) + PI * 0.125
		k.cyl(0.13, 1.32, Vector3(tw_x + cos(a) * 1.40, lan_y + 0.84, sin(a) * 1.40), "y", 10)
	k.cyl(1.78, 0.24, Vector3(tw_x, lan_y + 1.54, 0.0), "y", 16)
	# 청록 구리 돔(Ogee Cupola) & 황동 첨탑 (최고 높이 ~23.3m)
	var dome_y: float = lan_y + 1.64
	k.paint(B.ROOF_COPPER, 0.46, 0.40, 0.22)
	k.lathe([
		[0.0, 1.72], [0.30, 1.65], [0.80, 1.36],
		[1.30, 0.90], [1.75, 0.44], [2.15, 0.22], [2.35, 0.07]
	], Vector3(tw_x, dome_y, 0.0), "y", 16, 0.7)
	k.brass()
	k.ball(0.20, Vector3(tw_x, dome_y + 2.40, 0.0), 10)
	k.cyl(0.05, 1.05, Vector3(tw_x, dome_y + 2.95, 0.0), "y", 8)

	# 5) 지붕 차양: 광장 쪽(+X) 대형 주철·유리 현관 캐노피 + 승강장 쪽(-X) 연속 차양
	var can_y: float = plinth_y + 3.92
	var can_x0: float = 2.0
	var can_x1: float = 4.95
	var can_w: float = can_x1 - can_x0
	var can_xc: float = (can_x0 + can_x1) * 0.5
	var can_d: float = 13.6
	# 광장 현관 차양 지붕 (비발광 짙은 채광 유리 + 주철 골조)
	var ckeep: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.FORWARD, -0.14), Vector3(can_xc, can_y, 0.0))
	k.paint(Color("#253630"), 0.48, 0.45, 0.30)
	k.box(Vector3(can_w, 0.16, can_d), Vector3.ZERO, 0.015 if lod == 0 else 0.0)
	B.set_glass(k, false, 1)
	k.box(Vector3(can_w - 0.55, 0.19, can_d - 0.8), Vector3(0.0, 0.03, 0.0), 0.0)
	if lod == 0:
		k.paint(Color("#253630"), 0.48, 0.45, 0.30)
		for i: int in range(9):
			var rz: float = -6.0 + float(i) * 1.5
			k.box(Vector3(can_w - 0.2, 0.24, 0.09), Vector3(0.0, 0.04, rz), 0.0)
	k.xf = ckeep
	# 광장 차양 앞면 처마 띠(회사 색 livery(1))
	var front_y: float = can_y - can_w * 0.07
	k.paint(Color("#e8dfc8"), 0.58, 0.0, 0.24)
	k.box(Vector3(0.12, 0.44, can_d + 0.12), Vector3(can_x1, front_y - 0.14, 0.0), 0.0)
	k.livery(1, 0.35, 0.0, 0.18)
	k.box(Vector3(0.15, 0.16, can_d + 0.14), Vector3(can_x1 + 0.01, front_y - 0.08, 0.0), 0.0)
	# 차양 지지 주철 기둥 4개 + 아치 브래킷 + 매달린 둥근 전등
	for cz: float in [-6.1, -2.6, 2.6, 6.1]:
		k.paint(Color("#253630"), 0.46, 0.48, 0.34)
		k.cyl(0.14, front_y - base_y - 0.2, Vector3(can_x1 - 0.22, base_y + (front_y - base_y - 0.2) * 0.5, cz), "y", 12)
		k.cyl(0.22, 0.38, Vector3(can_x1 - 0.22, base_y + 0.19, cz), "y", 12)
		if lod == 0:
			k.tube([
				Vector3(can_x1 - 0.22, front_y - 1.1, cz),
				Vector3(can_x1 - 0.65, front_y - 0.52, cz),
				Vector3(can_x0 + 0.2, can_y - 0.10, cz)
			], 0.048, 6)
	for lz: float in [-4.5, 0.0, 4.5]:
		k.glow(Color("#ffe2a0"), 0.85, true)
		k.ball(0.16, Vector3(can_xc + 0.2, front_y - 0.42, lz), 10)
	# 광장 쪽 중앙 역명판 (차양 위)
	_station_fascia_sign(k, Vector3(can_x1, front_y + 0.48, 0.0), 6.2, 0.82, 1.0, Color("#253630"), Color("#f2ead7"))

	# 승강장 쪽(-X) 주철·유리 연속 차양 (x: -5.92..-5.0, z: -18..+18) + 역명판 + 벽등
	var pcan_keep: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.FORWARD, 0.15), Vector3(-5.48, can_y - 0.10, 0.0))
	k.paint(Color("#253630"), 0.48, 0.45, 0.30)
	k.box(Vector3(0.92, 0.14, 36.2), Vector3.ZERO, 0.012 if lod == 0 else 0.0)
	k.xf = pcan_keep
	k.paint(Color("#e8dfc8"), 0.58, 0.0, 0.24)
	k.box(Vector3(0.08, 0.30, 36.2), Vector3(-5.90, can_y - 0.26, 0.0), 0.0)
	k.livery(1, 0.35, 0.0, 0.18)
	k.box(Vector3(0.10, 0.12, 36.24), Vector3(-5.92, can_y - 0.22, 0.0), 0.0)
	if lod == 0:
		k.paint(Color("#253630"), 0.48, 0.45, 0.30)
		for bz: float in [-16.0, -11.0, -6.5, -2.95, 2.95, 6.5, 11.0, 16.0]:
			k.tube([Vector3(-5.05, can_y - 0.85, bz), Vector3(-5.85, can_y - 0.18, bz)], 0.04, 6)
	_station_fascia_sign(k, Vector3(-5.82, can_y + 0.34, 0.0), 6.2, 0.78, -1.0, Color("#253630"), Color("#f2ead7"))
	if lod < 2:
		for lz: float in [-14.0, -9.0, -4.5, 0.0, 4.5, 9.0, 14.0]:
			k.glow(Color("#ffe2a0"), 0.80, true)
			k.ball(0.14, Vector3(-5.68, can_y - 0.42, lz), 8)

	# 6) 광장 시설 (+X 측, x: +2.0 .. +6.0): 계단, 택시 승강장, 벤치, 가로등, 화단
	# 중앙 대계단 (z: -5.4 .. +5.4, x: 2.0 .. 4.15)
	_plaza_stairs_x(k, 2.0, 4.15, 0.0, 10.6, plinth_y, base_y, 7, B.GRANITE, Color("#2c3035"))
	# 북쪽 보조 계단 (z: -13.0)
	_plaza_stairs_x(k, 1.55, 3.15, -13.0, 3.6, plinth_y, base_y, 6, B.GRANITE, Color("#2c3035"))

	# 남쪽 택시 승강장 (z: +8.2 .. +18.2, x: +2.4 .. +5.9)
	_taxi_bay_markings(k, 4.85, 8.6, 18.2, base_y)
	# 1950년대 주철·유리 택시 대기 쉼터 (z: +10.2 .. +16.4, x: +2.9)
	var tx_x: float = 2.85
	var tx_z: float = 13.3
	k.paint(Color("#253630"), 0.46, 0.45, 0.32)
	for tz: float in [10.4, 13.3, 16.2]:
		k.cyl(0.08, 2.75, Vector3(tx_x - 0.55, base_y + 1.375, tz), "y", 10)
		k.cyl(0.08, 2.75, Vector3(tx_x + 0.55, base_y + 1.375, tz), "y", 10)
	# 택시 쉼터 박공 지붕 + 회사 색 띠 + 야간 등
	B.gable_roof(k, tx_x, tx_z, 1.85, 6.4, base_y + 2.72, 0.65, B.ROOF_COPPER, Color("#253630"), B.TRIM_CREAM, "z", 0.22)
	k.livery(1, 0.35, 0.0, 0.18)
	k.box(Vector3(1.98, 0.12, 6.52), Vector3(tx_x, base_y + 2.66, tx_z), 0.0)
	# 쉼터 뒤쪽 바람막이 유리
	B.set_glass(k, false, 0)
	k.box(Vector3(0.06, 2.1, 5.6), Vector3(tx_x - 0.55, base_y + 1.30, tx_z), 0.0)
	k.glow(Color("#ffe2a0"), 0.78, true)
	for tz: float in [11.8, 14.8]:
		k.ball(0.11, Vector3(tx_x + 0.10, base_y + 2.55, tz), 8)

	# 광장 벤치 4개 (+X 바라봄: rot_y = -PI * 0.5)
	B.bench_unit(k, Vector3(2.85, base_y, 11.9), -PI * 0.5)
	B.bench_unit(k, Vector3(2.85, base_y, 14.7), -PI * 0.5)
	B.bench_unit(k, Vector3(2.95, base_y, -9.2), -PI * 0.5)
	B.bench_unit(k, Vector3(2.95, base_y, -16.8), -PI * 0.5)

	# 광장 1950년대 주철 가로등 5개 (x = +5.35, 팔이 광장 안쪽 -X로 향함)
	for lz: float in [-17.6, -9.2, -5.8, 5.8, 17.6]:
		B.lamp_1950_unit(k, Vector3(5.30, base_y, lz), PI * 0.5, 4.7)

	# 북쪽 광장 석재 화단 + 관목 (균형 잡힌 광장 조경)
	for fz: float in [-16.6, -9.4]:
		k.paint(B.LIMESTONE, 0.72, 0.0, 0.30)
		k.box(Vector3(1.15, 0.56, 2.2), Vector3(4.25, base_y + 0.28, fz), 0.02 if lod == 0 else 0.0)
		k.paint(Color("#3a2c20"), 0.92, 0.0, 0.3)
		k.box(Vector3(0.95, 0.10, 2.0), Vector3(4.25, base_y + 0.54, fz), 0.0)
		B.bush(k, Vector3(4.25, base_y + 0.55, fz - 0.5), 0.48, 31 if fz < -12.0 else 37, B.FOLIAGE_A)
		B.bush(k, Vector3(4.25, base_y + 0.55, fz + 0.5), 0.48, 41 if fz < -12.0 else 47, B.FOLIAGE_B)

	return k


# 현대식 광장 벤치 (style: "1975" 콘크리트+목재, "2000" 강관+타공금속, "2020" 백색+따뜻한 목재)
static func _plaza_bench_modern(k: MeshKit, pos: Vector3, style: String) -> void:
	if k.lod >= 2:
		return
	if style == "1975":
		k.paint(B.CONC_MID, 0.84, 0.0, 0.36)
		for dz: float in [-0.75, 0.75]:
			k.box(Vector3(0.62, 0.40, 0.24), pos + Vector3(0.0, 0.20, dz), 0.015)
		k.wood(B.TIMBER_WARM)
		for dx: float in [-0.20, 0.0, 0.20]:
			k.box(Vector3(0.15, 0.07, 2.1), pos + Vector3(dx, 0.44, 0.0), 0.008)
	elif style == "2000":
		k.steel()
		for dz: float in [-0.80, 0.80]:
			k.cyl(0.032, 0.42, pos + Vector3(0.0, 0.21, dz), "y", 8)
		k.paint(Color("#5e6873"), 0.36, 0.78, 0.16)
		k.box(Vector3(0.56, 0.05, 2.1), pos + Vector3(0.0, 0.44, 0.0), 0.01)
		k.box(Vector3(0.05, 0.38, 2.1), pos + Vector3(-0.26, 0.66, 0.0), 0.01)
	else:
		k.paint(Color("#e4e6e8"), 0.36, 0.0, 0.10)
		k.box(Vector3(0.66, 0.42, 2.2), pos + Vector3(0.0, 0.21, 0.0), 0.03 if k.lod == 0 else 0.0)
		k.wood(B.TIMBER_CEDAR)
		k.box(Vector3(0.62, 0.06, 2.14), pos + Vector3(0.0, 0.45, 0.0), 0.015)


# 1975/2020 전용 가로등 (+X 광장 가장자리 배치)
static func _modern_lamp(k: MeshKit, pos: Vector3, style: String, h: float = 5.4) -> void:
	if k.lod >= 2:
		return
	if style == "1975":
		k.paint(B.CONC_MID, 0.80, 0.0, 0.32)
		k.box(Vector3(0.24, 0.65, 0.24), pos + Vector3(0.0, 0.325, 0.0), 0.02)
		k.paint(Color("#363a40"), 0.45, 0.60, 0.25)
		k.box(Vector3(0.14, h, 0.14), pos + Vector3(0.0, h * 0.5, 0.0), 0.01)
		k.box(Vector3(0.76, 0.24, 0.42), pos + Vector3(-0.26, h + 0.05, 0.0), 0.02)
		k.glow(Color("#edf7de"), 0.84, true)
		k.box(Vector3(0.62, 0.08, 0.32), pos + Vector3(-0.28, h - 0.08, 0.0), 0.0)
	else:
		# 2020 슬림 차콜 LED 기둥
		k.paint(Color("#252930"), 0.32, 0.72, 0.10)
		k.cyl(0.075, h, pos + Vector3(0.0, h * 0.5, 0.0), "y", 10)
		k.box(Vector3(0.95, 0.08, 0.24), pos + Vector3(-0.40, h, 0.0), 0.015)
		k.glow(Color("#f4f9ff"), 0.88, true)
		k.box(Vector3(0.78, 0.04, 0.16), pos + Vector3(-0.42, h - 0.05, 0.0), 0.0)


# ==============================================================================
# 2. station_1975: 콘크리트 슬래브와 유리 띠, 큰 시계 (모더니즘/브루탈리즘 역사)
#    터: z -20..+20 (40m), x -6..+6 (12m). 승강장 -X, 광장 +X. 높이 ~16.2m
# ==============================================================================
static func _station_1975(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var base_y: float = 0.14
	var plinth_y: float = 0.96

	# 1) 광장 콘크리트 포장 & 본체 기단
	k.paint(B.CONC_MID, 0.86, 0.0, 0.36)
	k.box(Vector3(12.0, base_y, 40.0), Vector3(0.0, base_y * 0.5, 0.0), 0.0)
	k.paint(B.CONC_RAW, 0.84, 0.0, 0.42)
	k.box(Vector3(7.6, plinth_y - base_y, 37.2), Vector3(-1.85, base_y + (plinth_y - base_y) * 0.5, 0.0), 0.0)

	# LOD 2 초경량 실루엣 (600 삼각형 이하)
	if lod == 2:
		k.paint(B.CONC_LIGHT, 0.78, 0.0, 0.32)
		k.box(Vector3(7.2, 8.2, 36.8), Vector3(-1.85, plinth_y + 4.1, 0.0), 0.0)
		k.box(Vector3(8.6, 1.1, 38.4), Vector3(-1.55, plinth_y + 8.6, 0.0), 0.0)
		k.box(Vector3(7.8, 10.6, 17.6), Vector3(-1.75, plinth_y + 5.3, 0.0), 0.0)
		k.box(Vector3(9.4, 1.2, 19.0), Vector3(-1.25, plinth_y + 11.0, 0.0), 0.0)
		# 유리 띠
		B.set_glass(k, true, 2, 0.32)
		k.box(Vector3(7.4, 2.4, 35.6), Vector3(-1.85, plinth_y + 2.5, 0.0), 0.0)
		k.box(Vector3(7.4, 2.0, 35.6), Vector3(-1.85, plinth_y + 6.2, 0.0), 0.0)
		k.box(Vector3(8.0, 3.6, 16.4), Vector3(-1.75, plinth_y + 8.0, 0.0), 0.0)
		# 콘크리트 시계탑과 큰 시계
		k.paint(B.CONC_LIGHT, 0.80, 0.0, 0.34)
		k.box(Vector3(3.4, 15.6, 3.8), Vector3(-1.75, plinth_y + 7.8, -8.8), 0.0)
		k.glow(Color("#fff3d6"), 0.80, true)
		k.box(Vector3(3.6, 2.4, 2.4), Vector3(-1.75, 14.3, -8.8), 0.0)
		k.box(Vector3(2.4, 2.4, 4.0), Vector3(-1.75, 14.3, -8.8), 0.0)
		# 광장 캔틸레버 차양 + 회사 색 띠 + 택시 쉼터
		k.paint(B.CONC_LIGHT, 0.78, 0.0, 0.30)
		k.box(Vector3(3.4, 0.75, 18.4), Vector3(3.45, 5.1, 0.0), 0.0)
		k.livery(1, 0.38, 0.0, 0.20)
		k.box(Vector3(3.5, 0.22, 18.5), Vector3(3.45, 4.95, 0.0), 0.0)
		k.paint(B.CONC_LIGHT, 0.78, 0.0, 0.30)
		k.box(Vector3(2.1, 0.36, 6.2), Vector3(3.0, 3.1, 13.4), 0.0)
		return k

	# 2) 좌우 모더니즘 날개 (z: -18.4..-8.8, +8.8..+18.4, x: -5.3..+1.9 -> 7.2m x 9.6m, 2층 수평 유리 띠)
	var bx: float = -1.70
	var wing_top: float = plinth_y + 8.0
	for sz: float in [-1.0, 1.0]:
		var wz: float = sz * 13.6
		# 안쪽 짙은 유리 코어(1975 브론즈 스모크 유리 띠)
		B.set_glass(k, true, 2, 0.30)
		k.box(Vector3(6.8, 7.6, 9.2), Vector3(bx, plinth_y + 3.8, wz), 0.0)
		# 굵은 수평 프리캐스트 콘크리트 슬래브 3단 (바닥·중간층·옥상 캔틸레버)
		k.paint(B.CONC_LIGHT, 0.78, 0.0, 0.32)
		k.box(Vector3(7.4, 0.95, 9.9), Vector3(bx, plinth_y + 0.475, wz), 0.02 if lod == 0 else 0.0)
		k.box(Vector3(7.6, 1.15, 10.1), Vector3(bx, plinth_y + 4.15, wz), 0.02 if lod == 0 else 0.0)
		k.box(Vector3(8.0, 1.05, 10.5), Vector3(bx, wing_top + 0.45, wz), 0.025 if lod == 0 else 0.0)
		# 바깥 끝 콘크리트 측벽 + 세로 요철 리브 + 계단실 수직 유리 띠
		var ez: float = wz + sz * 4.75
		k.paint(B.CONC_RAW, 0.82, 0.0, 0.38)
		k.box(Vector3(7.2, 8.0, 0.50), Vector3(bx, plinth_y + 4.0, ez), 0.0)
		B.set_glass(k, true, 2, 0.28)
		k.box(Vector3(1.5, 6.4, 0.14), Vector3(bx, plinth_y + 4.1, ez + sz * 0.22), 0.0)
		if lod == 0:
			k.paint(B.CONC_LIGHT, 0.78, 0.0, 0.32)
			for rx: float in [-3.1, -2.1, -1.1, 1.1, 2.1, 3.1]:
				k.box(Vector3(0.24, 7.8, 0.24), Vector3(bx + rx, plinth_y + 4.0, ez + sz * 0.24), 0.012)
			k.paint(B.TRIM_BRONZE, 0.38, 0.68, 0.18)
			for sy: float in [plinth_y + 2.4, plinth_y + 4.2, plinth_y + 6.0]:
				k.box(Vector3(1.56, 0.10, 0.18), Vector3(bx, sy, ez + sz * 0.26), 0.0)
		# 수직 콘크리트 차양 핀(brise-soleil) — 1975 브루탈리즘의 핵심 리듬
		var nfin: int = 7 if lod == 0 else 3
		k.paint(B.CONC_LIGHT, 0.76, 0.0, 0.30)
		for i: int in range(nfin):
			var fz: float = wz - 4.2 + float(i) * (8.4 / float(nfin - 1))
			for sx: float in [-1.0, 1.0]:
				k.box(Vector3(0.46, 7.6, 0.22), Vector3(bx + sx * 3.52, plinth_y + 4.0, fz), 0.015 if lod == 0 else 0.0)
		if lod == 0:
			k.paint(B.TRIM_BRONZE, 0.38, 0.68, 0.18)
			for ty: float in [plinth_y + 2.35, plinth_y + 6.15]:
				k.box(Vector3(7.05, 0.09, 9.4), Vector3(bx, ty, wz), 0.0)
		# 옥상 채광 모니터 + 공조기
		k.paint(B.CONC_MID, 0.82, 0.0, 0.38)
		k.box(Vector3(3.6, 0.85, 5.2), Vector3(bx, wing_top + 1.32, wz), 0.0)
		B.rooftop_hvac(k, Vector3(bx - 1.2, wing_top + 0.98, wz + sz * 2.8), 1.8, 0.9, 1.3)

	# 3) 중앙 2층통 대합실 (z: -8.8..+8.8, x: -5.4..+2.0 -> 7.4m x 17.6m, 높이 11.4m)
	var hall_x: float = -1.70
	var hall_top: float = plinth_y + 10.6
	# 1~2층 전면 브론즈/따뜻한 유리 띠 코어
	B.set_glass(k, true, 2, 0.34)
	k.box(Vector3(6.9, 10.2, 17.2), Vector3(hall_x, plinth_y + 5.1, 0.0), 0.0)
	# 중앙 수평 콘크리트 띠(중층 스팬드럴 + 육중한 와플형 캔틸레버 지붕 슬래브)
	k.paint(B.CONC_LIGHT, 0.78, 0.0, 0.30)
	k.box(Vector3(7.6, 0.92, 18.0), Vector3(hall_x, plinth_y + 4.35, 0.0), 0.02 if lod == 0 else 0.0)
	# 육중한 2단 캔틸레버 지붕 슬래브 (X 범위 -5.95..+2.65로 12m 터 엄수)
	k.box(Vector3(8.2, 0.52, 18.8), Vector3(hall_x + 0.10, hall_top + 0.18, 0.0), 0.02 if lod == 0 else 0.0)
	k.box(Vector3(8.6, 0.88, 19.2), Vector3(hall_x + 0.10, hall_top + 0.86, 0.0), 0.025 if lod == 0 else 0.0)
	# 지붕 슬래브 둘레 회사 색 띠 (livery 1)
	k.livery(1, 0.36, 0.0, 0.18)
	k.box(Vector3(8.66, 0.20, 19.26), Vector3(hall_x + 0.10, hall_top + 0.62, 0.0), 0.0)
	# 수직 콘크리트 구조 기둥 + 브론즈 알루미늄 창살 + 1층 자동문 입구 틀
	k.paint(B.CONC_LIGHT, 0.76, 0.0, 0.30)
	for pz: float in [-8.4, -5.6, -2.8, 0.0, 2.8, 5.6, 8.4]:
		for sx: float in [-1.0, 1.0]:
			k.box(Vector3(0.52, 10.6, 0.42), Vector3(hall_x + sx * 3.60, plinth_y + 5.3, pz), 0.015 if lod == 0 else 0.0)
	if lod == 0:
		k.paint(B.TRIM_BRONZE, 0.38, 0.68, 0.18)
		for i: int in range(15):
			var mz: float = -7.7 + float(i) * 1.1
			for sx: float in [-1.0, 1.0]:
				k.box(Vector3(0.08, 10.1, 0.08), Vector3(hall_x + sx * 3.48, plinth_y + 5.1, mz), 0.0)
		for ty: float in [plinth_y + 2.55, plinth_y + 6.4, plinth_y + 8.4, plinth_y + 9.6]:
			k.box(Vector3(7.12, 0.09, 17.4), Vector3(hall_x, ty, 0.0), 0.0)
		# 1층 브론즈 프레임 자동 출입구 3개조 (+X, -X)
		for sx: float in [-1.0, 1.0]:
			var dx: float = hall_x + sx * 3.55
			for dz: float in [-4.2, 0.0, 4.2]:
				k.paint(B.TRIM_BRONZE, 0.32, 0.78, 0.14)
				k.box(Vector3(0.18, 2.65, 2.15), Vector3(dx, plinth_y + 1.325, dz), 0.015)
				B.set_glass(k, true, 2, 0.40)
				k.box(Vector3(0.22, 2.35, 1.80), Vector3(dx, plinth_y + 1.25, dz), 0.0)
				k.paint(B.TRIM_BRONZE, 0.30, 0.80, 0.12)
				k.box(Vector3(0.24, 2.35, 0.07), Vector3(dx, plinth_y + 1.25, dz), 0.0)
		# 옥상 지붕 와플 리브 + 중앙 선라이트 채광창
		k.paint(B.CONC_MID, 0.80, 0.0, 0.36)
		for rz: float in [-6.0, -2.0, 2.0, 6.0]:
			k.box(Vector3(4.8, 0.75, 0.45), Vector3(hall_x, hall_top + 1.55, rz), 0.0)
		B.set_glass(k, false, 2)
		k.box(Vector3(4.2, 0.55, 11.6), Vector3(hall_x, hall_top + 1.48, 0.0), 0.0)
		# 광장 캐노피 천장 와플 격자 디테일
		k.paint(B.CONC_MID, 0.80, 0.0, 0.36)
		for cz_w: float in [-8.0, -6.0, -4.0, -2.0, 0.0, 2.0, 4.0, 6.0, 8.0]:
			k.box(Vector3(3.0, 0.18, 0.18), Vector3(3.55, plinth_y + 4.02, cz_w), 0.0)
		for cx_w: float in [2.6, 3.6, 4.6]:
			k.box(Vector3(0.18, 0.18, 17.2), Vector3(cx_w, plinth_y + 4.02, 0.0), 0.0)

	# 4) 기념비적 1975 콘크리트 시계탑 + 큰 시계 (z = -8.8 북측 코너에 솟아 비대칭 모더니즘 실루엣)
	var ct_x: float = hall_x + 0.1
	var ct_z: float = -8.8
	var ct_h: float = 15.2
	k.paint(B.CONC_LIGHT, 0.78, 0.0, 0.34)
	k.box(Vector3(3.4, ct_h, 3.8), Vector3(ct_x, plinth_y + ct_h * 0.5, ct_z), 0.025 if lod == 0 else 0.0)
	# 탑 외벽 수직 요철 홈(플륫 콘크리트 리브)
	if lod == 0:
		k.paint(B.CONC_RAW, 0.84, 0.0, 0.42)
		for off: float in [-1.1, 0.0, 1.1]:
			for sx: float in [-1.0, 1.0]:
				k.box(Vector3(0.14, ct_h - 3.6, 0.22), Vector3(ct_x + sx * 1.72, plinth_y + (ct_h - 3.6) * 0.5, ct_z + off), 0.0)
	# 탑 상단 4면 대형 사각 모더니즘 시계 (한 변 2.5m!)
	var clk_y: float = plinth_y + ct_h - 1.75
	_clock_face(k, Vector3(ct_x + 1.70, clk_y, ct_z), 1.15, "x", 1.0, Color("#2b2e33"), true)
	_clock_face(k, Vector3(ct_x - 1.70, clk_y, ct_z), 1.15, "x", -1.0, Color("#2b2e33"), true)
	_clock_face(k, Vector3(ct_x, clk_y, ct_z + 1.90), 1.15, "z", 1.0, Color("#2b2e33"), true)
	_clock_face(k, Vector3(ct_x, clk_y, ct_z - 1.90), 1.15, "z", -1.0, Color("#2b2e33"), true)
	# 탑 꼭대기 콘크리트 갓 슬래브
	k.paint(B.CONC_LIGHT, 0.76, 0.0, 0.30)
	k.box(Vector3(3.85, 0.45, 4.25), Vector3(ct_x, plinth_y + ct_h + 0.12, ct_z), 0.02 if lod == 0 else 0.0)

	# 5) 광장(+X) 깊은 콘크리트 캔틸레버 차양 + V/Y-형 교각 기둥 + 승강장(-X) 차양
	var can_y: float = plinth_y + 4.35
	k.paint(B.CONC_LIGHT, 0.78, 0.0, 0.32)
	k.box(Vector3(3.25, 0.58, 17.6), Vector3(3.55, can_y, 0.0), 0.02 if lod == 0 else 0.0)
	k.livery(1, 0.36, 0.0, 0.18)
	k.box(Vector3(0.08, 0.20, 17.66), Vector3(5.18, can_y - 0.08, 0.0), 0.0)
	# 차양 하부 리브 & 테이퍼 콘크리트 기둥 4개
	for cz: float in [-7.6, -2.8, 2.8, 7.6]:
		k.paint(B.CONC_MID, 0.80, 0.0, 0.36)
		var r0: Array = [Vector3(4.45, base_y, cz - 0.22), Vector3(4.85, base_y, cz - 0.22), Vector3(4.85, base_y, cz + 0.22), Vector3(4.45, base_y, cz + 0.22)]
		var r1: Array = [Vector3(4.25, can_y - 0.28, cz - 0.34), Vector3(5.00, can_y - 0.28, cz - 0.34), Vector3(5.00, can_y - 0.28, cz + 0.34), Vector3(4.25, can_y - 0.28, cz + 0.34)]
		k.loft([r0, r1], true, true, true, 0.3)
		if lod == 0:
			k.box(Vector3(3.1, 0.26, 0.34), Vector3(3.55, can_y - 0.40, cz), 0.0)
	# 박스형 형광등 (야간 발광)
	for lz: float in [-5.6, 0.0, 5.6]:
		k.glow(Color("#edf7de"), 0.82, true)
		k.box(Vector3(0.32, 0.07, 2.2), Vector3(3.65, can_y - 0.33, lz), 0.0)
	_station_fascia_sign(k, Vector3(5.16, can_y + 0.56, 0.0), 7.4, 0.78, 1.0, Color("#2f3338"), Color("#ece8de"))
	# 승강장 쪽(-X) 콘크리트 처마 띠 + 역명판 + 형광등
	k.paint(B.CONC_LIGHT, 0.78, 0.0, 0.32)
	k.box(Vector3(0.55, 0.46, 36.8), Vector3(-5.70, can_y - 0.05, 0.0), 0.0)
	k.livery(1, 0.36, 0.0, 0.18)
	k.box(Vector3(0.06, 0.18, 36.84), Vector3(-5.97, can_y - 0.10, 0.0), 0.0)
	_station_fascia_sign(k, Vector3(-5.90, can_y + 0.48, 0.0), 7.4, 0.78, -1.0, Color("#2f3338"), Color("#ece8de"))
	for lz: float in [-13.5, -5.6, 0.0, 5.6, 13.5]:
		k.glow(Color("#edf7de"), 0.78, true)
		k.box(Vector3(0.24, 0.06, 1.8), Vector3(-5.72, can_y - 0.30, lz), 0.0)

	# 6) 광장 (+X): 계단, 콘크리트 택시 승강장, 벤치, 가로등, 콘크리트 화단
	_plaza_stairs_x(k, 2.0, 4.10, 0.0, 12.0, plinth_y, base_y, 6, B.CONC_MID, Color("#40454c"))
	_taxi_bay_markings(k, 4.88, 8.8, 18.4, base_y)
	# 1975 콘크리트 슬래브 택시 쉼터
	var tx_x: float = 2.85
	var tx_z: float = 13.6
	k.paint(B.CONC_LIGHT, 0.80, 0.0, 0.32)
	k.box(Vector3(1.95, 0.34, 6.4), Vector3(tx_x, base_y + 2.82, tx_z), 0.015 if lod == 0 else 0.0)
	k.livery(1, 0.36, 0.0, 0.18)
	k.box(Vector3(1.99, 0.11, 6.44), Vector3(tx_x, base_y + 2.74, tx_z), 0.0)
	for tz: float in [10.9, 16.3]:
		k.paint(B.CONC_MID, 0.82, 0.0, 0.36)
		k.box(Vector3(0.28, 2.68, 0.42), Vector3(tx_x - 0.52, base_y + 1.34, tz), 0.0)
	B.set_glass(k, false, 2)
	k.box(Vector3(0.06, 2.2, 5.2), Vector3(tx_x - 0.52, base_y + 1.35, tx_z), 0.0)
	k.glow(Color("#edf7de"), 0.78, true)
	k.box(Vector3(0.22, 0.06, 3.8), Vector3(tx_x + 0.10, base_y + 2.62, tx_z), 0.0)
	# 벤치 4개 & 가로등 5개 & 콘크리트 화단
	_plaza_bench_modern(k, Vector3(2.85, base_y, 12.1), "1975")
	_plaza_bench_modern(k, Vector3(2.85, base_y, 15.1), "1975")
	_plaza_bench_modern(k, Vector3(2.90, base_y, -11.5), "1975")
	_plaza_bench_modern(k, Vector3(2.90, base_y, -16.2), "1975")
	for lz: float in [-17.8, -10.0, -6.4, 6.4, 17.8]:
		_modern_lamp(k, Vector3(5.32, base_y, lz), "1975", 5.2)
	for fz: float in [-14.0, -17.5]:
		k.paint(B.CONC_RAW, 0.82, 0.0, 0.35)
		k.box(Vector3(1.2, 0.58, 2.4), Vector3(4.25, base_y + 0.29, fz), 0.0)
		B.bush(k, Vector3(4.25, base_y + 0.58, fz), 0.55, 51 if fz > -15.5 else 59, B.FOLIAGE_A)
	return k


# ==============================================================================
# 3. station_2000: 곡선 유리 지붕과 강철 골조 (하이테크 아치 트러스 유리 역사)
#    터: z -20..+20 (40m), x -6..+6 (12m). 승강장 -X, 광장 +X. 높이 ~15.4m
# ==============================================================================
static func _station_2000(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var base_y: float = 0.14
	var plinth_y: float = 0.90
	var hx: float = -1.55

	# 1) 밝은 화강석 광장 바닥 & 기단
	k.paint(Color("#a8adb3"), 0.72, 0.05, 0.24)
	k.box(Vector3(12.0, base_y, 40.0), Vector3(0.0, base_y * 0.5, 0.0), 0.0)
	k.paint(Color("#707882"), 0.68, 0.12, 0.26)
	k.box(Vector3(7.4, plinth_y - base_y, 37.2), Vector3(hx, base_y + (plinth_y - base_y) * 0.5, 0.0), 0.0)

	# 포물선 아치 박공 단면 헬퍼 (지붕 쉘과 100% 일치하는 곡률)
	var para_gable := func(span_h: float, y0: float, y_eave: float, y_peak: float, segs: int) -> Array:
		var out: Array = [Vector2(hx - span_h, y0), Vector2(hx + span_h, y0)]
		for i: int in range(segs, -1, -1):
			var u: float = -1.0 + 2.0 * float(i) / float(segs)
			out.append(Vector2(hx + u * span_h, y_peak - (y_peak - y_eave) * u * u))
		return out

	if lod == 2:
		B.set_glass(k, true, 1, 0.30)
		k.box(Vector3(6.8, 7.6, 36.4), Vector3(hx, plinth_y + 3.8, 0.0), 0.0)
		k.box(Vector3(7.2, 10.6, 17.6), Vector3(hx, plinth_y + 5.3, 0.0), 0.0)
		k.paint(Color("#2a4a60"), 0.10, 0.25, 0.05)
		k.extrude(para_gable.call(3.85, plinth_y + 7.4, plinth_y + 7.6, plinth_y + 10.3, 6), -18.4, 18.4, 0.5)
		k.extrude(para_gable.call(4.15, plinth_y + 10.2, plinth_y + 10.6, plinth_y + 14.3, 6), -9.2, 9.2, 0.5)
		k.paint(Color("#cfd6de"), 0.30, 0.85, 0.12)
		k.box(Vector3(3.1, 0.45, 16.0), Vector3(3.60, 5.2, 0.0), 0.0)
		k.livery(1, 0.28, 0.2, 0.10)
		k.box(Vector3(3.2, 0.18, 16.1), Vector3(3.60, 5.05, 0.0), 0.0)
		k.paint(Color("#cfd6de"), 0.30, 0.85, 0.12)
		k.box(Vector3(2.0, 0.30, 6.2), Vector3(3.0, 3.0, 13.5), 0.0)
		return k

	# 2) 양쪽 유리 커튼월 아트리움 (지붕과 100% 동일한 포물선 아치 박공 유리벽)
	var wing_eave: float = plinth_y + 7.6
	var wing_peak: float = plinth_y + 10.4
	var main_eave: float = plinth_y + 10.6
	var main_peak: float = plinth_y + 14.3
	var arch_seg: int = 14 if lod == 0 else 6

	B.set_glass(k, true, 1, 0.20)
	k.extrude(para_gable.call(3.55, plinth_y, main_eave, main_peak - 0.06, arch_seg), -8.8, 8.8, 0.5)
	for sz: float in [-1.0, 1.0]:
		var wz: float = sz * 13.4
		B.set_glass(k, true, 1, 0.16)
		k.extrude(para_gable.call(3.35, plinth_y, wing_eave, wing_peak - 0.06, arch_seg), wz - 4.6, wz + 4.6, 0.5)

	# 3) 곡선 유리 지붕 쉘(Vaulted Glass Roof Shell) — 오목 단면 캡 뒤집힘 방지를 위해 볼록 조각으로 분할 압출
	k.paint(Color("#254459"), 0.08, 0.25, 0.04)
	for i: int in range(arch_seg):
		var u0: float = -1.0 + 2.0 * float(i) / float(arch_seg)
		var u1: float = -1.0 + 2.0 * float(i + 1) / float(arch_seg)
		var ma := Vector2(hx + u0 * 4.15, main_peak - (main_peak - main_eave) * u0 * u0)
		var mb := Vector2(hx + u1 * 4.15, main_peak - (main_peak - main_eave) * u1 * u1)
		k.extrude([ma, mb, mb + Vector2(0.0, 0.16), ma + Vector2(0.0, 0.16)], -9.4, 9.4, 0.3)
		var wa := Vector2(hx + u0 * 3.80, wing_peak - (wing_peak - wing_eave) * u0 * u0)
		var wb := Vector2(hx + u1 * 3.80, wing_peak - (wing_peak - wing_eave) * u1 * u1)
		k.extrude([wa, wb, wb + Vector2(0.0, 0.14), wa + Vector2(0.0, 0.14)], -18.5, -9.0, 0.3)
		k.extrude([wa, wb, wb + Vector2(0.0, 0.14), wa + Vector2(0.0, 0.14)], 9.0, 18.5, 0.3)

	# 4) 노출 강철 골조: 외부 보우스트링 강관 아치 트러스 + V형 강관 기둥 (LOD 1은 5개만 유지해 25% 이하 확보)
	var truss_zs: Array = [-18.0, -13.5, -9.0, -4.5, 0.0, 4.5, 9.0, 13.5, 18.0] if lod == 0 else [-18.0, -9.0, 0.0, 9.0, 18.0]
	for tz: float in truss_zs:
		var is_main: bool = absf(tz) <= 9.05
		var span_h: float = 4.15 if is_main else 3.80
		var y_e: float = main_eave if is_main else wing_eave
		var y_p: float = main_peak if is_main else wing_peak
		var low_pts: Array = []
		var top_pts: Array = []
		var steps: int = 10 if lod == 0 else 5
		for i: int in range(steps + 1):
			var u: float = -1.0 + 2.0 * float(i) / float(steps)
			var ax: float = hx + u * span_h
			var ay: float = y_p - (y_p - y_e) * u * u
			low_pts.append(Vector3(ax, ay - 0.12, tz))
			top_pts.append(Vector3(ax, ay + 0.62 * (1.0 - 0.55 * u * u), tz))
		k.paint(Color("#cfd6de"), 0.26, 0.88, 0.12)
		k.tube(low_pts, 0.11, 8 if lod == 0 else 5)
		if lod == 0:
			k.tube(top_pts, 0.13, 8)
			k.bright_steel()
			for i: int in range(steps):
				S.strut(k, low_pts[i], top_pts[i], 0.045, 6)
				S.strut(k, low_pts[i], top_pts[i + 1], 0.036, 5)
		for sx: float in [-1.0, 1.0]:
			var base_pt := Vector3(hx + sx * (span_h - 0.45), plinth_y, tz)
			var hub := Vector3(hx + sx * (span_h - 0.45), plinth_y + 2.2, tz)
			var top_a := Vector3(hx + sx * (span_h - 0.08), y_e - 0.08, tz)
			var top_b := Vector3(hx + sx * (span_h - 0.65), y_e + 0.35, tz)
			k.paint(Color("#7c8792"), 0.30, 0.85, 0.15)
			S.strut(k, base_pt, hub, 0.17, 8 if lod == 0 else 5)
			if lod == 0:
				k.bright_steel()
				k.ball(0.21, hub, 8)
			k.paint(Color("#c4ccd4"), 0.28, 0.88, 0.12)
			S.strut(k, hub, top_a, 0.10, 8 if lod == 0 else 5)
			if lod == 0:
				S.strut(k, hub, top_b, 0.095, 8)

	# 종방향 강철 지붕 퍼린 + 처마 거터 + 회사 색 띠(livery 1) + 유리 멀리온(±X 및 ±Z 박공 끝벽 포함!)
	k.paint(Color("#b6c0ca"), 0.30, 0.86, 0.14)
	for sx: float in [-1.0, 1.0]:
		k.box(Vector3(0.30, 0.32, 18.9), Vector3(hx + sx * 4.15, main_eave, 0.0), 0.015 if lod == 0 else 0.0)
		k.box(Vector3(0.26, 0.26, 37.0), Vector3(hx + sx * 3.80, wing_eave, 0.0), 0.015 if lod == 0 else 0.0)
		k.livery(1, 0.28, 0.25, 0.10)
		k.box(Vector3(0.34, 0.16, 18.96), Vector3(hx + sx * 4.18, main_eave - 0.04, 0.0), 0.0)
		k.paint(Color("#d2d8de"), 0.35, 0.70, 0.12)
		k.box(Vector3(0.22, 0.42, 36.2), Vector3(hx + sx * 3.55, plinth_y + 4.35, 0.0), 0.0)
	if lod == 0:
		k.paint(B.TRIM_ALUM, 0.28, 0.86, 0.10)
		for i: int in range(19):
			var mz: float = -17.5 + float(i) * (35.0 / 18.0)
			var mh: float = (main_eave if absf(mz) <= 8.8 else wing_eave) - plinth_y
			for sx: float in [-1.0, 1.0]:
				k.box(Vector3(0.08, mh, 0.08), Vector3(hx + sx * (3.57 if absf(mz) <= 8.8 else 3.37), plinth_y + mh * 0.5, mz), 0.0)
		# ±Z 유리 박공 끝벽(날개 z=±18.0, 중앙 z=±8.8) 수직·수평 강철 창살로 밋밋함 완전 제거
		for ez: float in [-18.02, 18.02]:
			for xi: int in range(-2, 3):
				var ux: float = float(xi) * 0.36
				var top_y: float = wing_peak - (wing_peak - wing_eave) * ux * ux - 0.06
				k.box(Vector3(0.09, top_y - plinth_y, 0.10), Vector3(hx + ux * 3.35, (plinth_y + top_y) * 0.5, ez), 0.0)
			for hy: float in [plinth_y + 2.5, plinth_y + 4.4, wing_eave]:
				k.box(Vector3(6.7, 0.10, 0.10), Vector3(hx, hy, ez), 0.0)
		for ez: float in [-8.82, 8.82]:
			for xi: int in range(-2, 3):
				var ux: float = float(xi) * 0.36
				var top_y: float = main_peak - (main_peak - main_eave) * ux * ux - 0.06
				k.box(Vector3(0.09, top_y - wing_eave, 0.10), Vector3(hx + ux * 3.55, (wing_eave + top_y) * 0.5, ez), 0.0)
			k.box(Vector3(7.1, 0.11, 0.10), Vector3(hx, main_eave, ez), 0.0)
		k.bright_steel()
		k.cyl(0.10, 18.8, Vector3(hx, main_peak + 0.62, 0.0), "z", 8)
		k.cyl(0.09, 37.0, Vector3(hx, wing_peak + 0.55, 0.0), "z", 8)

	# 5) 광장(+X) 강철 인장 케이블 유리 캐노피 + 원형 현대 시계 + 승강장(-X) 유리 차양
	var can_y: float = plinth_y + 4.25
	var ckeep: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.FORWARD, 0.10), Vector3(3.60, can_y + 0.12, 0.0))
	k.paint(Color("#c6ced6"), 0.26, 0.88, 0.12)
	k.box(Vector3(3.10, 0.14, 16.4), Vector3.ZERO, 0.015 if lod == 0 else 0.0)
	k.paint(Color("#254459"), 0.08, 0.25, 0.04)
	k.box(Vector3(2.68, 0.17, 15.6), Vector3(0.0, 0.02, 0.0), 0.0)
	k.xf = ckeep
	k.livery(1, 0.26, 0.25, 0.10)
	k.box(Vector3(0.10, 0.16, 16.46), Vector3(5.15, can_y + 0.22, 0.0), 0.0)
	for cz: float in [-7.5, -2.5, 2.5, 7.5]:
		k.bright_steel()
		S.strut(k, Vector3(2.2, main_eave - 1.2, cz), Vector3(4.95, can_y + 0.30, cz), 0.036, 6)
		k.paint(Color("#8c96a0"), 0.30, 0.86, 0.14)
		k.cyl(0.11, can_y - base_y, Vector3(4.78, base_y + (can_y - base_y) * 0.5, cz), "y", 10 if lod == 0 else 6)
	for lz: float in [-5.0, 0.0, 5.0]:
		k.glow(Color("#eef7ff"), 0.88, true)
		k.cyl(0.16, 0.05, Vector3(3.65, can_y - 0.02, lz), "y", 8)
	_clock_face(k, Vector3(2.02, main_eave - 1.55, 0.0), 1.05, "x", 1.0, Color("#cfd6de"), false)
	_clock_face(k, Vector3(-5.12, main_eave - 1.55, 0.0), 1.05, "x", -1.0, Color("#cfd6de"), false)
	_station_fascia_sign(k, Vector3(5.16, can_y + 0.72, 0.0), 6.8, 0.74, 1.0, Color("#404a54"), Color("#edf5fc"))
	_station_fascia_sign(k, Vector3(-5.68, can_y + 0.48, 0.0), 6.8, 0.74, -1.0, Color("#404a54"), Color("#edf5fc"))
	k.paint(Color("#b6c0ca"), 0.28, 0.86, 0.12)
	k.box(Vector3(0.56, 0.14, 36.4), Vector3(-5.50, can_y, 0.0), 0.0)
	for lz: float in [-13.5, -5.0, 0.0, 5.0, 13.5]:
		k.glow(Color("#eef7ff"), 0.84, true)
		k.cyl(0.14, 0.05, Vector3(-5.50, can_y - 0.10, lz), "y", 8)

	# 6) 광장 (+X): 계단, 곡면 유리·강관 택시 쉼터, 벤치, 알루미늄 가로등
	_plaza_stairs_x(k, 1.95, 4.00, 0.0, 11.4, plinth_y, base_y, 6, Color("#9ba2aa"), Color("#cfd6de"))
	_taxi_bay_markings(k, 4.88, 8.8, 18.4, base_y)
	var tx_x: float = 2.85
	var tx_z: float = 13.6
	var ts_prof: Array = MeshKit.arch_profile(2.05, base_y + 2.68, base_y + 2.74, base_y + 3.16, 8)
	k.at(Vector3(tx_x, 0.0, 0.0))
	k.paint(Color("#254459"), 0.08, 0.25, 0.04)
	k.extrude(ts_prof, tx_z - 3.2, tx_z + 3.2, 0.5)
	k.home()
	k.paint(Color("#c4ccd4"), 0.28, 0.86, 0.12)
	for tz: float in [10.8, 13.6, 16.4]:
		k.cyl(0.065, 2.72, Vector3(tx_x - 0.55, base_y + 1.36, tz), "y", 10)
		S.strut(k, Vector3(tx_x - 0.55, base_y + 2.25, tz), Vector3(tx_x + 0.75, base_y + 2.72, tz), 0.04, 6)
	k.livery(1, 0.28, 0.25, 0.10)
	k.box(Vector3(0.08, 0.12, 6.42), Vector3(tx_x + 1.02, base_y + 2.70, tx_z), 0.0)
	B.set_glass(k, false, 1)
	k.box(Vector3(0.05, 2.15, 5.4), Vector3(tx_x - 0.55, base_y + 1.32, tx_z), 0.0)
	k.glow(Color("#eef7ff"), 0.82, true)
	k.box(Vector3(0.18, 0.04, 4.2), Vector3(tx_x + 0.15, base_y + 2.76, tx_z), 0.0)
	# 벤치 4개 & 2000년대 가로등 5개
	_plaza_bench_modern(k, Vector3(2.85, base_y, 12.1), "2000")
	_plaza_bench_modern(k, Vector3(2.85, base_y, 15.1), "2000")
	_plaza_bench_modern(k, Vector3(2.90, base_y, -11.5), "2000")
	_plaza_bench_modern(k, Vector3(2.90, base_y, -16.0), "2000")
	for lz: float in [-17.8, -10.2, -6.4, 6.4, 17.8]:
		B.lamp_2000_unit(k, Vector3(5.32, base_y, lz), PI * 0.5, 5.6)
	return k


# ==============================================================================
# 4. station_2020: 나무 격자와 태양전지 지붕, 큰 유리 홀 (친환경 매스팀버 역사)
#    터: z -20..+20 (40m), x -6..+6 (12m). 승강장 -X, 광장 +X. 높이 ~14.4m
# ==============================================================================
static func _station_2020(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var base_y: float = 0.14
	var plinth_y: float = 0.88
	var hx: float = -1.55

	# 1) 밝은 친환경 석재 포장 & 기단
	k.paint(Color("#c4c1b8"), 0.78, 0.0, 0.20)
	k.box(Vector3(12.0, base_y, 40.0), Vector3(0.0, base_y * 0.5, 0.0), 0.0)
	k.paint(Color("#aba89f"), 0.76, 0.0, 0.24)
	k.box(Vector3(7.6, plinth_y - base_y, 37.2), Vector3(hx, base_y + (plinth_y - base_y) * 0.5, 0.0), 0.0)

	# LOD 2 초경량 실루엣 (600 삼각형 이하)
	if lod == 2:
		B.set_glass(k, true, 3, 0.34)
		k.box(Vector3(7.0, 8.6, 36.0), Vector3(hx, plinth_y + 4.3, 0.0), 0.0)
		k.box(Vector3(7.4, 10.6, 18.8), Vector3(hx, plinth_y + 5.3, 0.0), 0.0)
		# 넓은 나무 격자 지붕 캔틸레버
		k.wood(B.TIMBER_CEDAR)
		k.box(Vector3(10.8, 0.95, 38.4), Vector3(-0.45, plinth_y + 9.1, 0.0), 0.0)
		k.box(Vector3(11.4, 1.05, 20.6), Vector3(-0.25, plinth_y + 11.2, 0.0), 0.0)
		# 태양전지 지붕 어레이
		k.paint(SOLAR_BLUE, 0.14, 0.45, 0.05)
		k.box(Vector3(8.4, 0.45, 36.4), Vector3(-0.45, plinth_y + 9.8, 0.0), 0.0)
		k.box(Vector3(9.2, 0.55, 19.2), Vector3(-0.25, plinth_y + 12.1, 0.0), 0.0)
		k.livery(1, 0.24, 0.15, 0.06)
		k.box(Vector3(0.16, 0.22, 20.66), Vector3(5.48, plinth_y + 11.0, 0.0), 0.0)
		k.wood(B.TIMBER_WARM)
		k.box(Vector3(2.0, 0.26, 6.2), Vector3(3.0, 3.0, 13.5), 0.0)
		return k

	# 2) 큰 유리 홀 (높이 10.4m 중앙 홀 + 8.4m 좌우 투명 유리 홀)
	var wing_h: float = plinth_y + 8.3
	var main_h: float = plinth_y + 10.5
	B.set_glass(k, true, 3, 0.18)
	k.box(Vector3(7.0, wing_h - plinth_y, 35.6), Vector3(hx, (plinth_y + wing_h) * 0.5, 0.0), 0.0)
	B.set_glass(k, true, 3, 0.22)
	k.box(Vector3(7.4, main_h - plinth_y, 19.0), Vector3(hx, (plinth_y + main_h) * 0.5, 0.0), 0.0)

	# 양쪽 끝(±Z) 따뜻한 수직 목재 루버 파사드 포인트 + 내부 중층 목재 데크 띠
	k.wood(B.TIMBER_WARM)
	k.box(Vector3(7.52, 0.38, 35.8), Vector3(hx, plinth_y + 4.4, 0.0), 0.0)
	for sz: float in [-1.0, 1.0]:
		var ez: float = sz * 17.88
		var nl: int = 9 if lod == 0 else 5
		for i: int in range(nl):
			var lx: float = hx - 3.2 + float(i) * (6.4 / float(nl - 1))
			k.box(Vector3(0.14, wing_h - plinth_y, 0.32), Vector3(lx, (plinth_y + wing_h) * 0.5, ez), 0.0)

	# 3) 조각적 글루램 나무 기둥(가지를 뻗는 Y-트리 기둥) & 나무 격자(Waffle/Diagrid Lattice) 지붕!
	var col_zs: Array = [-16.0, -9.6, -3.2, 3.2, 9.6, 16.0]
	for cz: float in col_zs:
		var is_main: bool = absf(cz) <= 9.8
		var top_y: float = main_h if is_main else wing_h
		var z_lo: float = -9.9 if is_main else (-18.7 if cz < 0.0 else 10.6)
		var z_hi: float = 9.9 if is_main else (-10.6 if cz < 0.0 else 18.7)
		var x_hi: float = 5.30 if is_main else 4.70
		for sx: float in [-1.0, 1.0]:
			var cx: float = hx + sx * 3.85 if sx < 0.0 else 4.25
			var base_p := Vector3(cx, base_y if sx > 0.0 else plinth_y, cz)
			var fork_p := Vector3(cx, top_y - 3.2, cz)
			k.wood(B.TIMBER_WARM)
			S.strut(k, base_p, fork_p, 0.22, 8 if lod == 0 else 5)
			# 4방향으로 뻗는 나무 가지 버팀대 — 지붕 테두리 안에 엄격히 클램핑해 삐져나옴 0
			if lod == 0:
				k.wood(B.TIMBER_CEDAR)
				for dx: float in [-1.30, 1.30]:
					for dz: float in [-1.35, 1.35]:
						var tx: float = clampf(cx + dx, -5.60, x_hi)
						var tz: float = clampf(cz + dz, z_lo, z_hi)
						S.strut(k, fork_p, Vector3(tx, top_y - 0.14, tz), 0.11, 6)
			else:
				k.wood(B.TIMBER_CEDAR)
				S.strut(k, fork_p, Vector3(clampf(cx - sx * 1.1, -5.5, x_hi), top_y - 0.14, cz), 0.11, 5)
			# 하부 다크 메탈 슈즈(기둥 밑받침)
			k.paint(Color("#252a30"), 0.35, 0.72, 0.14)
			k.cyl(0.28, 0.36, base_p + Vector3(0.0, 0.18, 0.0), "y", 10 if lod == 0 else 6)

	# 굵은 나무 격자(Timber Waffle + Diagrid) 처마 천장과 깊은 캔틸레버 지붕 (중앙 높음 + 좌우 낮음)
	k.wood(B.TIMBER_CEDAR)
	k.box(Vector3(11.3, 0.42, 20.8), Vector3(-0.15, main_h + 0.35, 0.0), 0.02 if lod == 0 else 0.0)
	if lod == 0:
		k.wood(B.TIMBER_WARM)
		for i: int in range(9):
			var gx: float = -5.5 + float(i) * (10.7 / 8.0)
			k.box(Vector3(0.18, 0.48, 20.6), Vector3(gx, main_h - 0.06, 0.0), 0.0)
		for j: int in range(13):
			var gz: float = -10.0 + float(j) * (20.0 / 12.0)
			k.box(Vector3(11.1, 0.48, 0.18), Vector3(-0.15, main_h - 0.06, gz), 0.0)
		# 광장 돌출부(x: 2.2..5.4) 대각선 나무 격자(Diagrid) 리브 — 아래에서 올려다볼 때 압도적 디테일
		k.wood(B.TIMBER_CEDAR)
		for j: int in range(6):
			var za: float = -9.6 + float(j) * 3.2
			var zb: float = za + 3.2
			S.beam_between(k, Vector3(2.2, main_h - 0.16, za), Vector3(5.3, main_h - 0.16, zb), 0.14, 0.28, 0.0)
			S.beam_between(k, Vector3(5.3, main_h - 0.16, za), Vector3(2.2, main_h - 0.16, zb), 0.14, 0.28, 0.0)
	else:
		k.wood(B.TIMBER_WARM)
		for j: int in range(4):
			var gz: float = -9.0 + float(j) * 6.0
			k.box(Vector3(11.0, 0.42, 0.20), Vector3(-0.15, main_h - 0.05, gz), 0.0)

	# 좌우 날개 나무 격자 지붕 (x: -5.85..+4.95, z: -19.2..-10.2 & +10.2..+19.2)
	for sz: float in [-1.0, 1.0]:
		var wz: float = sz * 14.7
		k.wood(B.TIMBER_CEDAR)
		k.box(Vector3(10.7, 0.38, 9.0), Vector3(-0.45, wing_h + 0.32, wz), 0.02 if lod == 0 else 0.0)
		if lod == 0:
			k.wood(B.TIMBER_WARM)
			for i: int in range(6):
				var gx: float = -5.5 + float(i) * (10.0 / 5.0)
				k.box(Vector3(0.16, 0.42, 8.8), Vector3(gx, wing_h - 0.05, wz), 0.0)
			for j: int in range(6):
				var gz: float = wz - 4.1 + float(j) * (8.2 / 5.0)
				k.box(Vector3(10.5, 0.42, 0.16), Vector3(-0.45, wing_h - 0.05, gz), 0.0)

	# 지붕 외곽 다크 알루미늄 마감 + 회사 색(livery 1) 슬림 라인 + 유리 홀 멀리온/자동문
	k.paint(Color("#252a30"), 0.32, 0.72, 0.10)
	k.box(Vector3(11.46, 0.56, 20.96), Vector3(-0.15, main_h + 0.42, 0.0), 0.0)
	k.livery(1, 0.24, 0.20, 0.06)
	k.box(Vector3(11.54, 0.18, 21.04), Vector3(-0.15, main_h + 0.30, 0.0), 0.0)
	if lod == 0:
		k.paint(Color("#232830"), 0.30, 0.75, 0.10)
		for i: int in range(21):
			var mz: float = -17.5 + float(i) * (35.0 / 20.0)
			var mh: float = (main_h if absf(mz) <= 9.5 else wing_h) - plinth_y
			for sx: float in [-1.0, 1.0]:
				k.box(Vector3(0.07, mh, 0.07), Vector3(hx + sx * (3.72 if absf(mz) <= 9.5 else 3.52), plinth_y + mh * 0.5, mz), 0.0)
		for ty: float in [plinth_y + 2.65, plinth_y + 6.55, plinth_y + 8.65]:
			k.box(Vector3(7.46, 0.08, 19.04), Vector3(hx, ty, 0.0), 0.0)
		# 중앙 홀 대형 유리 자동 출입구 (+X, -X)
		for sx: float in [-1.0, 1.0]:
			var dx: float = hx + sx * 3.74
			for dz: float in [-4.5, 0.0, 4.5]:
				k.paint(Color("#232830"), 0.28, 0.78, 0.08)
				k.box(Vector3(0.16, 2.75, 2.45), Vector3(dx, plinth_y + 1.375, dz), 0.015)
				B.set_glass(k, true, 3, 0.42)
				k.box(Vector3(0.20, 2.48, 2.15), Vector3(dx, plinth_y + 1.30, dz), 0.0)

	# 4) 지붕 위 경사진 태양전지(PV Solar Array) 패널 열 — 다리는 패널 아랫면까지만 정확히 지지!
	var solar_rows_main: Array = [-3.6, -0.2, 3.2]
	var tilt: float = -0.24
	var half_pw: float = 1.22
	var roof_deck_y: float = main_h + 0.70
	var panel_cy: float = roof_deck_y + 0.48
	for sx_row: float in solar_rows_main:
		var skeep: Transform3D = k.xf
		k.xf = k.xf * Transform3D(Basis(Vector3.FORWARD, tilt), Vector3(sx_row, panel_cy, 0.0))
		k.paint(SOLAR_FRAME, 0.32, 0.85, 0.10)
		k.box(Vector3(half_pw * 2.0, 0.09, 19.2), Vector3.ZERO, 0.015 if lod == 0 else 0.0)
		k.paint(SOLAR_BLUE, 0.12, 0.45, 0.04)
		k.box(Vector3(half_pw * 2.0 - 0.14, 0.11, 18.9), Vector3(0.0, 0.02, 0.0), 0.0)
		if lod == 0:
			k.paint(SOLAR_FRAME, 0.30, 0.85, 0.08)
			for p: int in range(13):
				var pz: float = -9.0 + float(p) * 1.5
				k.box(Vector3(half_pw * 2.0 - 0.04, 0.13, 0.055), Vector3(0.0, 0.03, pz), 0.0)
			k.box(Vector3(0.055, 0.13, 19.0), Vector3(0.0, 0.03, 0.0), 0.0)
		k.xf = skeep
		# 경사 패널 아래 지지 다리 (Vector3.FORWARD=-Z 회전이므로 하면은 panel_cy - dx_leg * sin(tilt) - 0.10)
		if lod == 0:
			k.steel()
			for sz_l: float in [-8.0, 0.0, 8.0]:
				for dx_leg: float in [-0.78, 0.78]:
					var leg_top: float = panel_cy - dx_leg * sin(tilt) - 0.10
					var leg_h: float = maxf(0.10, leg_top - roof_deck_y)
					k.box(Vector3(0.09, leg_h, 0.09), Vector3(sx_row + dx_leg, roof_deck_y + leg_h * 0.5, sz_l), 0.0)
	# 좌우 날개 지붕에도 태양전지 어레이 2열씩 (정확한 하면 지지 포함)
	var wing_deck_y: float = wing_h + 0.51
	var wing_pcy: float = wing_deck_y + 0.42
	for sz: float in [-1.0, 1.0]:
		var wz: float = sz * 14.7
		for sx_row: float in [-3.1, 0.8]:
			var skeep: Transform3D = k.xf
			k.xf = k.xf * Transform3D(Basis(Vector3.FORWARD, tilt), Vector3(sx_row, wing_pcy, wz))
			k.paint(SOLAR_FRAME, 0.32, 0.85, 0.10)
			k.box(Vector3(2.35, 0.09, 7.6), Vector3.ZERO, 0.0)
			k.paint(SOLAR_BLUE, 0.12, 0.45, 0.04)
			k.box(Vector3(2.20, 0.11, 7.35), Vector3(0.0, 0.02, 0.0), 0.0)
			if lod == 0:
				k.paint(SOLAR_FRAME, 0.30, 0.85, 0.08)
				for p: int in range(5):
					var pz: float = -3.0 + float(p) * 1.5
					k.box(Vector3(2.30, 0.13, 0.05), Vector3(0.0, 0.03, pz), 0.0)
				k.box(Vector3(0.05, 0.13, 7.4), Vector3(0.0, 0.03, 0.0), 0.0)
			k.xf = skeep
			if lod == 0:
				k.steel()
				for dz_l: float in [-2.8, 2.8]:
					for dx_leg: float in [-0.72, 0.72]:
						var leg_top: float = wing_pcy - dx_leg * sin(tilt) - 0.10
						var leg_h: float = maxf(0.08, leg_top - wing_deck_y)
						k.box(Vector3(0.08, leg_h, 0.08), Vector3(sx_row + dx_leg, wing_deck_y + leg_h * 0.5, wz + dz_l), 0.0)

	# 처마 아래 따뜻한 라인 LED 조명 (야간 발광) + 디지털 역 시계/역명판
	for lz: float in [-14.5, -6.5, 0.0, 6.5, 14.5]:
		var ly: float = (main_h if absf(lz) <= 9.5 else wing_h) - 0.32
		k.glow(Color("#fff5e2"), 0.88, true)
		k.box(Vector3(0.16, 0.05, 4.2), Vector3(3.6, ly, lz), 0.0)
		k.box(Vector3(0.16, 0.05, 4.2), Vector3(-5.2, ly, lz), 0.0)
	# 디지털 LED 전광판 & 역명판 (+X, -X)
	for sx: float in [-1.0, 1.0]:
		var dx: float = 5.45 if sx > 0.0 else -5.80
		k.paint(Color("#1b2026"), 0.25, 0.65, 0.06)
		k.box(Vector3(0.18, 0.92, 6.4), Vector3(dx, main_h - 0.82, 0.0), 0.02)
		k.glow(Color("#d4f0ff"), 0.78, true)
		k.box(Vector3(0.10, 0.56, 5.9), Vector3(dx + sx * 0.06, main_h - 0.82, 0.0), 0.0)
		k.livery(1, 0.24, 0.20, 0.06)
		k.box(Vector3(0.12, 0.14, 6.3), Vector3(dx + sx * 0.06, main_h - 0.44, 0.0), 0.0)

	# 5) 광장 (+X): 계단, 나무·태양전지 택시 쉼터, 벤치, LED 가로등, 에코 화단
	_plaza_stairs_x(k, 2.25, 4.15, 0.0, 12.2, plinth_y, base_y, 6, Color("#c8c5bc"), Color("#252a30"))
	_taxi_bay_markings(k, 4.88, 8.8, 18.4, base_y)
	# 2020 목재+태양전지 지붕 택시 쉼터
	var tx_x: float = 2.85
	var tx_z: float = 13.6
	k.wood(B.TIMBER_CEDAR)
	k.box(Vector3(1.95, 0.20, 6.4), Vector3(tx_x, base_y + 2.75, tx_z), 0.015 if lod == 0 else 0.0)
	k.paint(SOLAR_BLUE, 0.12, 0.45, 0.04)
	k.box(Vector3(1.72, 0.07, 5.9), Vector3(tx_x, base_y + 2.88, tx_z), 0.0)
	k.livery(1, 0.24, 0.20, 0.06)
	k.box(Vector3(1.98, 0.09, 6.44), Vector3(tx_x, base_y + 2.66, tx_z), 0.0)
	k.paint(Color("#252a30"), 0.32, 0.72, 0.10)
	for tz: float in [10.8, 13.6, 16.4]:
		k.box(Vector3(0.14, 2.68, 0.14), Vector3(tx_x - 0.56, base_y + 1.34, tz), 0.0)
	B.set_glass(k, false, 3)
	k.box(Vector3(0.05, 2.2, 5.4), Vector3(tx_x - 0.56, base_y + 1.32, tx_z), 0.0)
	k.glow(Color("#fff5e2"), 0.82, true)
	k.box(Vector3(0.14, 0.04, 4.4), Vector3(tx_x + 0.12, base_y + 2.63, tx_z), 0.0)
	# 벤치 4개 & 슬림 LED 가로등 5개 & 에코 나무 화단
	_plaza_bench_modern(k, Vector3(2.85, base_y, 12.1), "2020")
	_plaza_bench_modern(k, Vector3(2.85, base_y, 15.1), "2020")
	_plaza_bench_modern(k, Vector3(2.90, base_y, -11.4), "2020")
	_plaza_bench_modern(k, Vector3(2.90, base_y, -16.2), "2020")
	for lz: float in [-17.8, -10.4, -6.5, 6.5, 17.8]:
		_modern_lamp(k, Vector3(5.32, base_y, lz), "2020", 5.2)
	for fz: float in [-13.8, -17.6]:
		k.wood(B.TIMBER_WARM)
		k.box(Vector3(1.25, 0.54, 2.4), Vector3(4.25, base_y + 0.27, fz), 0.02 if lod == 0 else 0.0)
		B.bush(k, Vector3(4.25, base_y + 0.54, fz - 0.45), 0.52, 61 if fz > -15.5 else 67, B.FOLIAGE_B)
		B.bush(k, Vector3(4.25, base_y + 0.54, fz + 0.45), 0.46, 71 if fz > -15.5 else 73, B.FOLIAGE_A)
	return k


# ==============================================================================
# 공통 터널 부품: 양옆 경사 날개벽 & 상부 안전 난간
# ==============================================================================

# 양옆으로 벌어지며 낮아지는 날개벽 (볼록 사각 2단 loft)
static func _tunnel_wing_walls(
	k: MeshKit,
	outer_hw: float,
	top_y: float,
	flare_x: float,
	reach_z: float,
	wall_col: Color,
	cap_col: Color
) -> void:
	var thick: float = 0.95
	var tip_y: float = 2.35
	for sx: float in [-1.0, 1.0]:
		var x0: float = sx * (outer_hw - 0.35)
		var x1: float = sx * (outer_hw + flare_x)
		var z0: float = -4.0
		var z1: float = -4.0 - reach_z
		var dir: Vector2 = Vector2(x1 - x0, z1 - z0).normalized()
		var nrm: Vector2 = Vector2(-dir.y, dir.x) * (thick * 0.5)
		var r_back: Array = [
			Vector3(x0 - nrm.x, 0.0, z0 - nrm.y),
			Vector3(x0 + nrm.x, 0.0, z0 + nrm.y),
			Vector3(x0 + nrm.x, top_y, z0 + nrm.y),
			Vector3(x0 - nrm.x, top_y, z0 - nrm.y),
		]
		var r_front: Array = [
			Vector3(x1 - nrm.x, 0.0, z1 - nrm.y),
			Vector3(x1 + nrm.x, 0.0, z1 + nrm.y),
			Vector3(x1 + nrm.x, tip_y, z1 + nrm.y),
			Vector3(x1 - nrm.x, tip_y, z1 - nrm.y),
		]
		k.paint(wall_col, 0.82, 0.0, 0.42)
		k.loft([r_back, r_front], true, true, true, 0.3)
		# 경사진 날개벽 두겁석(coping cap)
		if k.lod < 2:
			var cn: Vector2 = nrm * 1.18
			var c_back: Array = [
				Vector3(x0 - cn.x, top_y - 0.04, z0 - cn.y),
				Vector3(x0 + cn.x, top_y - 0.04, z0 + cn.y),
				Vector3(x0 + cn.x, top_y + 0.24, z0 + cn.y),
				Vector3(x0 - cn.x, top_y + 0.24, z0 - cn.y),
			]
			var c_front: Array = [
				Vector3(x1 - cn.x, tip_y - 0.04, z1 - cn.y),
				Vector3(x1 + cn.x, tip_y - 0.04, z1 + cn.y),
				Vector3(x1 + cn.x, tip_y + 0.24, z1 + cn.y),
				Vector3(x1 - cn.x, tip_y + 0.24, z1 - cn.y),
			]
			k.paint(cap_col, 0.68, 0.0, 0.28)
			k.loft([c_back, c_front], true, true, true, 0.3)
		# LOD 0: 날개벽 수직 보강 버트레스 (두겁석 아래로 0.18m 낮춰 돌출 0)
		if k.lod == 0:
			k.paint(wall_col.darkened(0.08), 0.84, 0.0, 0.44)
			for t: float in [0.35, 0.70]:
				var px: float = lerpf(x0, x1, t)
				var pz: float = lerpf(z0, z1, t)
				var py: float = lerpf(top_y, tip_y, t) - 0.20
				k.box(Vector3(0.42, py, 0.42), Vector3(px - sx * 0.26, py * 0.5, pz - 0.16), 0.015)


# 터널 상단 전면 안전 난간 (z_pos, 폭 -half_w..+half_w, 바닥 y_base)
static func _tunnel_top_railing(k: MeshKit, half_w: float, y_base: float, z_pos: float, col: Color) -> void:
	if k.lod >= 2:
		return
	var rh: float = 1.05
	k.paint(col, 0.42, 0.68, 0.24)
	# 상단·중간 수평 레일
	k.box(Vector3(half_w * 2.0, 0.065, 0.065), Vector3(0.0, y_base + rh, z_pos), 0.0)
	k.box(Vector3(half_w * 2.0, 0.045, 0.045), Vector3(0.0, y_base + rh * 0.52, z_pos), 0.0)
	var nposts: int = maxi(4, int(half_w * 2.0 / (1.35 if k.lod == 0 else 2.8)))
	for i: int in range(nposts + 1):
		var px: float = -half_w + float(i) * (half_w * 2.0 / float(nposts))
		k.box(Vector3(0.06, rh, 0.06), Vector3(px, y_base + rh * 0.5, z_pos), 0.0)


# ==============================================================================
# 5~6. tunnel_rail_1 (단선 5.2m) & tunnel_rail_2 (복선 9.6m)
#      앞(-Z) 입구, z: -4..+4m 개착 상자, 안쪽 높이 6.4m, 바닥 비움, 다듬은 돌 아치
# ==============================================================================
static func _tunnel_rail(lod: int, inner_w: float) -> MeshKit:
	var k := MeshKit.new(lod)
	var hw: float = inner_w * 0.5
	var inner_h: float = 6.4
	var spring_y: float = 4.0 if inner_w < 7.0 else 3.8
	var rise: float = inner_h - spring_y
	var wall_t: float = 1.65
	var outer_hw: float = hw + wall_t
	var top_y: float = 8.45
	var stone_main := Color("#8a7860")
	var stone_trim := Color("#b6a48a")
	var stone_dark := Color("#5f5242")

	# 1) 양쪽 외벽 (석재 본체 x: ±(hw+0.12)..±outer_hw, z: -4..+4) & 검은 내벽 (x: ±hw..±(hw+0.14))
	for sx: float in [-1.0, 1.0]:
		var wall_cx: float = sx * (hw + 0.10 + (wall_t - 0.10) * 0.5)
		k.paint(stone_main, 0.84, 0.0, 0.44)
		k.box(Vector3(wall_t - 0.10, top_y, 8.0), Vector3(wall_cx, top_y * 0.5, 0.0), 0.02 if lod == 0 else 0.0)
		# 안쪽 칠흑 같은 검은 벽면 (깊고 어두운 터널 내부 연출)
		k.paint(TUNNEL_BLACK, 0.98, 0.0, 0.60)
		k.box(Vector3(0.14, spring_y + 0.15, 7.65), Vector3(sx * (hw + 0.07), (spring_y + 0.15) * 0.5, 0.12), 0.0)

	# 2) 볼록 방사형 아치 천장 + 다듬은 돌 부소와(Voussoir) 아치 고리 + 스팬드럴 벽체 (오목 캡 0!)
	var segs: int = 16 if lod == 0 else (8 if lod == 1 else 6)
	for i: int in range(segs):
		var a0: float = PI * float(i) / float(segs)
		var a1: float = PI * float(i + 1) / float(segs)
		var p0 := Vector2(cos(a0) * hw, spring_y + sin(a0) * rise)
		var p1 := Vector2(cos(a1) * hw, spring_y + sin(a1) * rise)
		# 안쪽 검은 아치 라이너 (두께 0.18m, z: -3.72..+3.96)
		var n0 := Vector2(cos(a0), sin(a0))
		var n1 := Vector2(cos(a1), sin(a1))
		var l0: Vector2 = p0 + n0 * 0.18
		var l1: Vector2 = p1 + n1 * 0.18
		k.paint(TUNNEL_BLACK, 0.98, 0.0, 0.65)
		k.extrude([p0, l0, l1, p1], -3.72, 3.96, 0.5)
		# 아치 위 석재 스팬드럴 벽체 & 지붕(l0..l1 -> top_y, 모든 조각이 볼록 사다리꼴!)
		k.paint(stone_main, 0.84, 0.0, 0.42)
		k.extrude([l0, Vector2(l0.x, top_y), Vector2(l1.x, top_y), l1], -4.0, 4.0, 0.35)
		# 앞면(-Z) 돌출 다듬은 돌 아치(Voussoir Stones, 교차 음영 & 두께 변화)
		var v_thick: float = 0.82 if (i % 2 == 0 or lod > 0) else 0.92
		var v0: Vector2 = p0 + n0 * v_thick
		var v1: Vector2 = p1 + n1 * v_thick
		k.paint(stone_trim if i % 2 == 0 else stone_trim.darkened(0.08), 0.72, 0.0, 0.34)
		k.extrude([p0, v0, v1, p1], -4.26, -3.68, 0.3)

	# 3) 터널 깊은 끝 검은 차광벽 (z = +3.90, 바닥은 y=0 비움 유지, 내부가 깊고 검어 보이게)
	k.paint(TUNNEL_BLACK, 0.99, 0.0, 0.70)
	k.box(Vector3(inner_w + 0.18, inner_h + 0.12, 0.14), Vector3(0.0, (inner_h + 0.12) * 0.5, 3.92), 0.0)

	# 4) 아치 꼭대기 대형 쐐기돌(Keystone) & 아치 받침 석재 문설주(Jamb) & 버트레스 기둥
	k.paint(stone_trim.lightened(0.06), 0.66, 0.0, 0.28)
	var ks_prof: Array = [
		Vector2(-0.34, inner_h - 0.06), Vector2(0.34, inner_h - 0.06),
		Vector2(0.50, inner_h + 1.18), Vector2(-0.50, inner_h + 1.18)
	]
	k.extrude(ks_prof, -4.42, -3.85, 0.3)
	# 좌우 아치 문설주(spring_y까지 이어지는 다듬은 돌 기둥) & 버트레스 필라스터
	for sx: float in [-1.0, 1.0]:
		var jx: float = sx * (hw + 0.42)
		k.paint(stone_trim, 0.72, 0.0, 0.34)
		k.box(Vector3(0.84, spring_y, 0.56), Vector3(jx, spring_y * 0.5, -3.98), 0.02 if lod == 0 else 0.0)
		k.paint(stone_trim.lightened(0.05), 0.68, 0.0, 0.30)
		k.box(Vector3(0.96, 0.26, 0.68), Vector3(jx, spring_y - 0.05, -4.02), 0.02 if lod == 0 else 0.0)
		var px: float = sx * (outer_hw - 0.56)
		k.paint(stone_dark, 0.80, 0.0, 0.44)
		k.box(Vector3(1.10, top_y, 0.56), Vector3(px, top_y * 0.5, -4.18), 0.025 if lod == 0 else 0.0)
		k.paint(stone_trim, 0.70, 0.0, 0.32)
		k.box(Vector3(1.30, 0.48, 0.72), Vector3(px, 0.24, -4.22), 0.02 if lod == 0 else 0.0)
		if lod == 0:
			for b: int in range(6):
				var by: float = 1.1 + float(b) * 1.15
				k.paint(stone_trim if b % 2 == 0 else stone_main, 0.76, 0.0, 0.36)
				k.box(Vector3(1.18, 0.44, 0.14), Vector3(px, by, -4.44), 0.015)

	# 상단 석재 코니스 + 파라펫 벽 + 철제 안전 난간
	k.paint(stone_trim, 0.70, 0.0, 0.34)
	k.box(Vector3(outer_hw * 2.0 + 0.55, 0.48, 8.55), Vector3(0.0, top_y + 0.24, -0.18), 0.025 if lod == 0 else 0.0)
	k.paint(stone_main, 0.80, 0.0, 0.38)
	k.box(Vector3(outer_hw * 2.0 + 0.15, 0.58, 0.48), Vector3(0.0, top_y + 0.77, -4.12), 0.02 if lod == 0 else 0.0)
	k.paint(stone_trim, 0.68, 0.0, 0.28)
	k.box(Vector3(outer_hw * 2.0 + 0.32, 0.16, 0.62), Vector3(0.0, top_y + 1.12, -4.12), 0.015 if lod == 0 else 0.0)
	_tunnel_top_railing(k, outer_hw, top_y + 1.20, -4.12, Color("#2a2f35"))

	# 5) 양옆 석재 날개벽 (Flaring Wing Walls)
	_tunnel_wing_walls(k, outer_hw, top_y, 2.2, 3.0, stone_main, stone_trim)

	# 6) LOD 0 철도 터널 세부: 아치 상부 그을음 자국, 입구 표지등, 내부 안내등 & 배수구
	if lod == 0:
		# 아치 꼭대기 위 석재 명판(연도·번호판 인상, 글자 없음)
		k.paint(stone_dark, 0.76, 0.0, 0.45)
		k.box(Vector3(1.85, 0.56, 0.14), Vector3(0.0, top_y - 0.52, -4.08), 0.015)
		k.paint(SOOT_DARK, 0.94, 0.0, 0.70)
		k.box(Vector3(inner_w * 0.42, 0.35, 0.08), Vector3(0.0, inner_h + 0.25, -3.96), 0.0)
		# 입구 우측 안전등 & 내부 벽면 은은한 호박색 유도등
		k.iron()
		k.box(Vector3(0.22, 0.36, 0.22), Vector3(hw + 0.72, 3.6, -4.48), 0.01)
		k.glow(Color("#ffcf70"), 0.78, true)
		k.ball(0.11, Vector3(hw + 0.72, 3.55, -4.58), 8)
		for iz: float in [-1.5, 1.5]:
			for sx: float in [-1.0, 1.0]:
				k.glow(Color("#ffb855"), 0.48, false)
				k.box(Vector3(0.08, 0.18, 0.45), Vector3(sx * (hw - 0.02), 3.3, iz), 0.0)
	return k


# ==============================================================================
# 7~8. tunnel_road (2차로 9.0m) & tunnel_highway (4차로 15.0m)
#      앞(-Z) 입구, z: -4..+4m 콘크리트 개착 상자, 안쪽 높이 6.4m, 바닥 비움
# ==============================================================================
static func _tunnel_road(lod: int, inner_w: float, lanes: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var hw: float = inner_w * 0.5
	var inner_h: float = 6.4
	var wall_t: float = 1.60 if lanes <= 2 else 1.85
	var outer_hw: float = hw + wall_t
	var top_y: float = 8.45 if lanes <= 2 else 9.05
	var conc_wall := Color("#9e9c94")
	var conc_trim := Color("#bbb9b0")
	var conc_dark := Color("#6a6964")

	# 1) 콘크리트 개착 상자 외벽(±X) 및 상부 지붕 슬래브(y: 6.52..top_y, z: -4..+4)
	for sx: float in [-1.0, 1.0]:
		var wall_cx: float = sx * (hw + 0.12 + (wall_t - 0.12) * 0.5)
		k.paint(conc_wall, 0.80, 0.0, 0.36)
		k.box(Vector3(wall_t - 0.12, top_y, 8.0), Vector3(wall_cx, top_y * 0.5, 0.0), 0.02 if lod == 0 else 0.0)
		# 내부 칠흑 같은 검은 벽면 (x: ±hw..±(hw+0.14), 바닥 y=0 비움)
		k.paint(TUNNEL_BLACK, 0.98, 0.0, 0.55)
		k.box(Vector3(0.14, inner_h + 0.12, 7.75), Vector3(sx * (hw + 0.07), (inner_h + 0.12) * 0.5, 0.10), 0.0)

	# 상부 콘크리트 지붕 슬래브 + 앞으로 살짝 돌출된 사선 차양/소음 후드
	k.paint(conc_wall, 0.80, 0.0, 0.34)
	k.box(Vector3(outer_hw * 2.0, top_y - (inner_h + 0.12), 8.0), Vector3(0.0, inner_h + 0.12 + (top_y - inner_h - 0.12) * 0.5, 0.0), 0.02 if lod == 0 else 0.0)
	# 내부 칠흑 같은 검은 천장 & 깊은 끝 검은 차광벽
	k.paint(TUNNEL_BLACK, 0.98, 0.0, 0.60)
	k.box(Vector3(inner_w + 0.24, 0.14, 7.80), Vector3(0.0, inner_h + 0.07, 0.08), 0.0)
	k.box(Vector3(inner_w + 0.20, inner_h + 0.14, 0.14), Vector3(0.0, (inner_h + 0.14) * 0.5, 3.92), 0.0)

	# 2) 앞면(-Z) 콘크리트 포털 프레임(돌출된 굵은 모따기 테두리) + 상부 차양 후드
	k.paint(conc_trim, 0.74, 0.0, 0.28)
	# 좌우 콘크리트 입구 기둥
	for sx: float in [-1.0, 1.0]:
		k.box(Vector3(1.15, top_y + 0.15, 0.72), Vector3(sx * (hw + 0.62), (top_y + 0.15) * 0.5, -4.22), 0.03 if lod == 0 else 0.0)
	# 상단 돌출 콘크리트 이마(lintel/visor) + 코니스 + 파라펫 + 아연도금 강관 난간
	k.box(Vector3(outer_hw * 2.0 + 0.45, 0.62, 0.92), Vector3(0.0, inner_h + 0.34, -4.32), 0.03 if lod == 0 else 0.0)
	k.box(Vector3(outer_hw * 2.0 + 0.55, 0.42, 8.65), Vector3(0.0, top_y + 0.21, -0.22), 0.025 if lod == 0 else 0.0)
	k.paint(conc_dark, 0.80, 0.0, 0.38)
	k.box(Vector3(outer_hw * 2.0 + 0.20, 0.52, 0.42), Vector3(0.0, top_y + 0.68, -4.22), 0.02 if lod == 0 else 0.0)
	_tunnel_top_railing(k, outer_hw, top_y + 0.94, -4.22, Color("#88929c"))

	# 3) 양옆 콘크리트 옹벽 날개벽 (Flaring Concrete Wing Walls)
	_tunnel_wing_walls(k, outer_hw, top_y, 2.6 if lanes <= 2 else 3.2, 3.2, conc_wall, conc_trim)

	# 4) 차선 안내 신호등(초록 화살표/표시등), 높이 제한 띠, 입구 쉐브론 경고판, 내부 천장 조명열
	if lod < 2:
		# 입구 이마(visor) 위에 차선 표시 신호 박스 (2차로=2개, 4차로=4개 — 방면 표지판과 겹치지 않게 아래단 배치)
		var lane_w: float = inner_w / float(lanes)
		var sig_y: float = inner_h + 0.42
		for i: int in range(lanes):
			var lx: float = -hw + (float(i) + 0.5) * lane_w
			k.paint(Color("#20242a"), 0.40, 0.55, 0.15)
			k.box(Vector3(0.76, 0.58, 0.24), Vector3(lx, sig_y, -4.74), 0.02)
			k.glow(Color("#44ee88"), 0.88, false)
			k.box(Vector3(0.46, 0.34, 0.08), Vector3(lx, sig_y, -4.87), 0.0)
			# 터널 내부 천장 나트륨/LED 조명 띠 (깊이감 극대화!)
			k.glow(Color("#ffdf94"), 0.78, false)
			k.box(Vector3(0.24, 0.06, 5.6), Vector3(lx, inner_h - 0.03, 0.55), 0.0)
		# 입구 양옆 노란/검정 안전 경고 쉐브론 기둥띠
		for sx: float in [-1.0, 1.0]:
			var cx: float = sx * (hw + 0.35)
			k.paint(TAXI_YELLOW, 0.48, 0.0, 0.18)
			k.box(Vector3(0.42, 1.95, 0.08), Vector3(cx, 1.65, -4.60), 0.0)
			if lod == 0:
				k.paint(TAXI_DARK, 0.55, 0.1, 0.2)
				for s: int in range(4):
					k.box(Vector3(0.44, 0.18, 0.10), Vector3(cx, 0.90 + float(s) * 0.46, -4.61), 0.0)
		# 상단 방면 표지판(2차로=파랑 소형, 4차로=녹색 대형) + 4차로 상부 환기 루버(겹침 0!)
		if lod == 0:
			if lanes >= 4:
				k.paint(Color("#2d3238"), 0.55, 0.50, 0.30)
				k.box(Vector3(11.6, 0.62, 0.22), Vector3(0.0, top_y - 0.42, -4.10), 0.015)
				k.paint(conc_trim, 0.68, 0.0, 0.25)
				for g: int in range(9):
					var gx: float = -5.2 + float(g) * 1.3
					k.box(Vector3(0.14, 0.62, 0.26), Vector3(gx, top_y - 0.42, -4.12), 0.0)
				k.paint(Color("#19593a"), 0.38, 0.15, 0.12)
				k.box(Vector3(4.6, 0.92, 0.16), Vector3(0.0, inner_h + 1.35, -4.16), 0.02)
				k.paint(Color("#eef2f5"), 0.35, 0.0, 0.08)
				k.box(Vector3(3.1, 0.14, 0.18), Vector3(0.0, inner_h + 1.46, -4.18), 0.0)
				k.box(Vector3(2.0, 0.10, 0.18), Vector3(0.0, inner_h + 1.22, -4.18), 0.0)
			else:
				k.paint(Color("#204c7a"), 0.38, 0.15, 0.12)
				k.box(Vector3(3.0, 0.78, 0.16), Vector3(0.0, inner_h + 1.32, -4.16), 0.02)
				k.paint(Color("#eef2f5"), 0.35, 0.0, 0.08)
				k.box(Vector3(2.0, 0.12, 0.18), Vector3(0.0, inner_h + 1.40, -4.18), 0.0)
				k.box(Vector3(1.3, 0.09, 0.18), Vector3(0.0, inner_h + 1.20, -4.18), 0.0)
			# 양쪽 외벽 콘크리트 수직 리브(거푸집 줄눈) + 내부 비상 소화전함 + 상단 배수구
			k.paint(conc_dark, 0.85, 0.0, 0.40)
			for rz: float in [-3.2, -1.6, 0.0, 1.6, 3.2]:
				k.box(Vector3(outer_hw * 2.0 + 0.12, 0.22, 0.26), Vector3(0.0, top_y + 0.02, rz), 0.0)
				for sx: float in [-1.0, 1.0]:
					k.box(Vector3(0.10, top_y - 0.3, 0.14), Vector3(sx * (outer_hw + 0.03), (top_y - 0.3) * 0.5, rz), 0.0)
			k.paint(Color("#b52822"), 0.42, 0.25, 0.18)
			k.box(Vector3(0.20, 0.92, 0.58), Vector3(hw - 0.08, 1.35, -2.2), 0.015)
	return k


# ==============================================================================
# 9. bridge_truss_16: 강철 트러스 한 칸 16m (z: -8..+8), 복선 폭(안쪽 폭 9.8m)
#    레일/바닥 상면 y = 0.0, 하부 바닥보 y = -1.30, 상부 가새 여유 높이 >= 6.75m
# ==============================================================================
static func _bridge_truss_16(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var half_l: float = 8.0
	var tx: float = 5.30          # 좌우 트러스 중심 X (안쪽 순폭 ~9.8m로 복선 여유)
	var bot_y: float = -0.22      # 하현재 중심
	var top_y: float = 7.45       # 상현재 중심 (하단 여유 >= 6.75m)

	# 1) 교량 상판 슬래브 (윗면 y = 0.0, 어두운 강철/도상 바닥 + 양쪽 마감 없음) & 하부 가로·세로 강철 보
	k.paint(Color("#3b3f44"), 0.86, 0.20, 0.48)
	var deck_p: Array = [
		Vector2(-tx + 0.15, -0.34), Vector2(tx - 0.15, -0.34),
		Vector2(tx - 0.15, 0.0), Vector2(-tx + 0.15, 0.0)
	]
	k.extrude(deck_p, -half_l, half_l, 0.3, [], false, false)
	# 복선 중앙 분리 턱 & 양쪽 도상 가드 앵글 (LOD 0)
	if lod == 0:
		k.paint(BRIDGE_STEEL_DARK, 0.50, 0.72, 0.38)
		for gx: float in [-4.45, 0.0, 4.45]:
			var gp: Array = [
				Vector2(gx - 0.08, 0.0), Vector2(gx + 0.08, 0.0),
				Vector2(gx + 0.08, 0.14), Vector2(gx - 0.08, 0.14)
			]
			k.extrude(gp, -half_l, half_l, 0.2, [], false, false)

	# 하부 세로 거더(4가닥, 선로 레일 직하부 보강)
	k.paint(BRIDGE_STEEL_DARK, 0.44, 0.78, 0.34)
	for sx: float in ([-3.0, -1.5, 1.5, 3.0] if lod < 2 else [-2.25, 2.25]):
		var sp: Array = [
			Vector2(sx - 0.14, -1.25), Vector2(sx + 0.14, -1.25),
			Vector2(sx + 0.14, -0.32), Vector2(sx - 0.14, -0.32)
		]
		k.extrude(sp, -half_l, half_l, 0.3, [], false, false)

	# 하부 가로 바닥보(4m 간격)
	var beam_zs: Array = [-7.85, -4.0, 0.0, 4.0, 7.85] if lod < 2 else [-7.85, 0.0, 7.85]
	k.paint(BRIDGE_STEEL, 0.42, 0.80, 0.32)
	for bz: float in beam_zs:
		k.box(Vector3(tx * 2.0 + 0.55, 0.96, 0.32), Vector3(0.0, -0.82, bz), 0.015 if lod == 0 else 0.0)

	# 2) 좌우 워런/프랫 강철 트러스 측벽 (x = ±5.30)
	for sx: float in [-1.0, 1.0]:
		var x: float = sx * tx
		# 상현재 & 하현재 (연속 강철 박스 단면, 끝 마감 없음)
		k.paint(BRIDGE_STEEL, 0.40, 0.82, 0.30)
		var b_prof: Array = [
			Vector2(x - 0.28, bot_y - 0.32), Vector2(x + 0.28, bot_y - 0.32),
			Vector2(x + 0.28, bot_y + 0.32), Vector2(x - 0.28, bot_y + 0.32)
		]
		k.extrude(b_prof, -half_l, half_l, 0.3, [], false, false)
		var t_prof: Array = [
			Vector2(x - 0.26, top_y - 0.28), Vector2(x + 0.26, top_y - 0.28),
			Vector2(x + 0.26, top_y + 0.28), Vector2(x - 0.26, top_y + 0.28)
		]
		k.extrude(t_prof, -half_l, half_l, 0.3, [], false, false)
		# 하현재 외측 회사 색 띠(livery 1)
		if lod < 2:
			k.livery(1, 0.36, 0.35, 0.20)
			var lp: Array = [
				Vector2(x + sx * 0.27, bot_y - 0.10), Vector2(x + sx * 0.31, bot_y - 0.10),
				Vector2(x + sx * 0.31, bot_y + 0.10), Vector2(x + sx * 0.27, bot_y + 0.10)
			]
			k.extrude(lp, -half_l, half_l, 0.2, [], false, false)

		# 수직 기둥 (z = -7.85, -4, 0, +4, +7.85 / LOD2는 3개)
		var post_zs: Array = [-7.85, -4.0, 0.0, 4.0, 7.85] if lod < 2 else [-7.85, 0.0, 7.85]
		k.paint(BRIDGE_STEEL, 0.40, 0.82, 0.30)
		for pz: float in post_zs:
			var pw: float = 0.26 if absf(pz) > 7.0 else 0.34
			k.box(Vector3(0.44, top_y - bot_y, pw), Vector3(x, (bot_y + top_y) * 0.5, pz), 0.015 if lod == 0 else 0.0)
			# LOD 0: 상·하부 강철 거셋 플레이트(접합 판재, 끝단은 z ±8.00 안에 엄격히 맞춤)
			if lod == 0:
				k.paint(BRIDGE_STEEL_DARK, 0.44, 0.80, 0.34)
				var gw: float = 0.30 if absf(pz) > 7.0 else 1.10
				k.box(Vector3(0.56, 0.92, gw), Vector3(x, bot_y + 0.32, pz), 0.01)
				k.box(Vector3(0.56, 0.88, gw), Vector3(x, top_y - 0.30, pz), 0.01)
				k.paint(BRIDGE_STEEL, 0.40, 0.82, 0.30)

		# 워런/프랫 대각선 트러스 부재 (4패널 지그재그, LOD2는 2패널)
		k.paint(BRIDGE_STEEL_DARK, 0.42, 0.80, 0.32)
		if lod < 2:
			var pairs: Array = [
				[Vector3(x, bot_y + 0.15, -7.85), Vector3(x, top_y - 0.15, -4.0)],
				[Vector3(x, top_y - 0.15, -4.0), Vector3(x, bot_y + 0.15, 0.0)],
				[Vector3(x, bot_y + 0.15, 0.0), Vector3(x, top_y - 0.15, 4.0)],
				[Vector3(x, top_y - 0.15, 4.0), Vector3(x, bot_y + 0.15, 7.85)],
			]
			for pr: Array in pairs:
				S.beam_between(k, pr[0], pr[1], 0.34, 0.34, 0.012 if lod == 0 else 0.0)
			# LOD 0: 대각 교차 보조 타이바 & 하현재 리벳 줄 + 점검 통로 난간
			if lod == 0:
				k.paint(BRIDGE_STEEL, 0.40, 0.82, 0.28)
				S.beam_between(k, Vector3(x, top_y - 0.15, -7.85), Vector3(x, bot_y + 0.15, -4.0), 0.16, 0.16, 0.0)
				S.beam_between(k, Vector3(x, bot_y + 0.15, 4.0), Vector3(x, top_y - 0.15, 7.85), 0.16, 0.16, 0.0)
				k.rivets(sx, tx + 0.28, bot_y + 0.18, -7.6, 7.6, 0.55, 0.028)
				k.rivets(sx, tx + 0.28, bot_y - 0.18, -7.6, 7.6, 0.55, 0.028)
				# 내부 안전 점검 보도 및 핸드레일 (x = ±4.75)
				var wx: float = sx * 4.78
				k.paint(Color("#3a424a"), 0.52, 0.72, 0.35)
				k.box(Vector3(0.46, 0.08, 16.0), Vector3(wx, 0.10, 0.0), 0.0)
				k.box(Vector3(0.05, 0.05, 16.0), Vector3(sx * 4.55, 1.05, 0.0), 0.0)
				for rz: float in [-7.5, -5.0, -2.5, 0.0, 2.5, 5.0, 7.5]:
					k.box(Vector3(0.05, 0.96, 0.05), Vector3(sx * 4.55, 0.58, rz), 0.0)
		else:
			S.beam_between(k, Vector3(x, bot_y, -7.85), Vector3(x, top_y, 0.0), 0.34, 0.34, 0.0)
			S.beam_between(k, Vector3(x, top_y, 0.0), Vector3(x, bot_y, 7.85), 0.34, 0.34, 0.0)

	# 3) 상부 횡방향 브레이싱(Portal & Lateral X-Bracing, 높이 y = 7.35 -> 순여유 >= 6.75m)
	k.paint(BRIDGE_STEEL, 0.40, 0.82, 0.30)
	var top_zs: Array = [-7.85, -4.0, 0.0, 4.0, 7.85] if lod < 2 else [-7.85, 7.85]
	for tz: float in top_zs:
		k.box(Vector3(tx * 2.0, 0.42, 0.28), Vector3(0.0, top_y, tz), 0.012 if lod == 0 else 0.0)
		# 모서리 니브레이스(Knee Braces)
		if lod == 0:
			for sx: float in [-1.0, 1.0]:
				S.beam_between(k, Vector3(sx * tx, top_y - 1.35, tz), Vector3(sx * (tx - 1.35), top_y, tz), 0.18, 0.18, 0.0)
	if lod < 2:
		k.paint(BRIDGE_STEEL_DARK, 0.44, 0.80, 0.32)
		var x_segs: Array = [[-7.85, -4.0], [-4.0, 0.0], [0.0, 4.0], [4.0, 7.85]] if lod == 0 else [[-7.85, 0.0], [0.0, 7.85]]
		for xs: Array in x_segs:
			S.beam_between(k, Vector3(-tx, top_y + 0.05, xs[0]), Vector3(tx, top_y + 0.05, xs[1]), 0.18, 0.16, 0.0)
			S.beam_between(k, Vector3(tx, top_y + 0.05, xs[0]), Vector3(-tx, top_y + 0.05, xs[1]), 0.18, 0.16, 0.0)
		# 야간 교량 점검 조명(상부 포털 중앙 따뜻한 등)
		k.glow(Color("#ffe2a0"), 0.78, true)
		for lz: float in [-4.0, 4.0]:
			k.box(Vector3(0.65, 0.10, 0.22), Vector3(0.0, top_y - 0.24, lz), 0.0)
	return k


# ==============================================================================
# 10. bridge_pier: 교각, 높이 8m, 아래로 뻗음 (y: 0.0 .. -8.0m)
#     상부 받침대 폭 10.6m로 복선 트러스/콘크리트 거더 모두 정확히 지지
# ==============================================================================
static func _bridge_pier(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var conc_a := Color("#a29f96")
	var conc_b := Color("#88857c")
	var conc_wet := Color("#545650")

	# 1) 상단 교좌장치(강철/탄성 받침 4개, y = -0.24 .. 0.0)
	k.paint(BRIDGE_STEEL_DARK, 0.42, 0.80, 0.35)
	for bx: float in ([-4.2, -1.5, 1.5, 4.2] if lod < 2 else [-3.5, 3.5]):
		k.box(Vector3(0.76, 0.24, 0.92), Vector3(bx, -0.12, 0.0), 0.015 if lod == 0 else 0.0)
		if lod == 0:
			k.paint(Color("#24272b"), 0.72, 0.2, 0.4)
			k.box(Vector3(0.62, 0.10, 0.76), Vector3(bx, -0.05, 0.0), 0.0)
			k.paint(BRIDGE_STEEL_DARK, 0.42, 0.80, 0.35)

	# 2) 상부 해머헤드 코핑 보(Flared Hammerhead Pier Cap, y = -1.65 .. -0.24)
	var cap_top: Array = [
		Vector3(-5.30, -0.24, -1.25), Vector3(5.30, -0.24, -1.25),
		Vector3(5.30, -0.24, 1.25), Vector3(-5.30, -0.24, 1.25)
	]
	var cap_mid: Array = [
		Vector3(-5.30, -0.88, -1.25), Vector3(5.30, -0.88, -1.25),
		Vector3(5.30, -0.88, 1.25), Vector3(-5.30, -0.88, 1.25)
	]
	var cap_bot: Array = [
		Vector3(-3.85, -1.65, -1.05), Vector3(3.85, -1.65, -1.05),
		Vector3(3.85, -1.65, 1.05), Vector3(-3.85, -1.65, 1.05)
	]
	k.paint(conc_a, 0.80, 0.0, 0.38)
	k.loft([cap_top, cap_mid, cap_bot], true, true, true, 0.35)

	# 3) 쌍기둥 테이퍼 콘크리트 교각 몸체 (x = ±2.45, y = -6.85 .. -1.60) + 중앙 내진 연결보
	for sx: float in [-1.0, 1.0]:
		var cx: float = sx * 2.45
		k.paint(conc_b, 0.82, 0.0, 0.44)
		if lod == 2:
			k.box(Vector3(1.65, 5.30, 1.75), Vector3(cx, -4.25, 0.0), 0.0)
		else:
			# 모따기 팔각형 단면 테이퍼 기둥 (아래로 갈수록 단단하게 넓어짐)
			var oct_ring := func(y: float, rx: float, rz: float, ch: float) -> Array:
				return [
					Vector3(cx - rx + ch, y, -rz), Vector3(cx + rx - ch, y, -rz),
					Vector3(cx + rx, y, -rz + ch), Vector3(cx + rx, y, rz - ch),
					Vector3(cx + rx - ch, y, rz), Vector3(cx - rx + ch, y, rz),
					Vector3(cx - rx, y, rz - ch), Vector3(cx - rx, y, -rz + ch),
				]
			k.loft([
				oct_ring.call(-1.60, 0.82, 0.90, 0.22),
				oct_ring.call(-4.50, 0.92, 1.02, 0.24),
				oct_ring.call(-6.85, 1.06, 1.15, 0.26)
			], true, true, true, 0.45)
			if lod == 0:
				# 수직 콘크리트 줄눈 홈 & 강철 점검 사다리(오른쪽 기둥)
				k.paint(conc_a, 0.78, 0.0, 0.35)
				k.box(Vector3(1.88, 0.24, 2.02), Vector3(cx, -1.72, 0.0), 0.015)
				k.box(Vector3(2.26, 0.26, 2.44), Vector3(cx, -6.72, 0.0), 0.015)
	# 중앙 수평 내진 연결보(Strut Beam, y = -4.25)
	k.paint(conc_b, 0.82, 0.0, 0.42)
	k.box(Vector3(3.4, 0.88, 1.18), Vector3(0.0, -4.25, 0.0), 0.02 if lod == 0 else 0.0)
	if lod == 0:
		# 점검 사다리(기둥 외벽에 강철 브래킷으로 고정) & 항로 표지등(야간 발광)
		k.iron()
		for dz: float in [-0.20, 0.20]:
			k.cyl(0.025, 5.1, Vector3(3.52, -4.2, dz), "y", 6)
			for by: float in [-2.1, -3.5, -5.0, -6.3]:
				k.box(Vector3(0.36, 0.04, 0.04), Vector3(3.36, by, dz), 0.0)
		for r: int in range(13):
			k.box(Vector3(0.05, 0.03, 0.40), Vector3(3.52, -6.5 + float(r) * 0.38, 0.0), 0.0)
		k.glow(Color("#ffe08a"), 0.78, true)
		for sx: float in [-1.0, 1.0]:
			k.ball(0.16, Vector3(sx * 5.25, -0.55, 0.0), 8)

	# 4) 하부 유수 분할 기초(Cutwater Footing Plinth, y = -8.0 .. -6.80, ±X 뾰족한 물가름 형상)
	var cw_ring := func(y: float, hw: float, hd: float, nose: float) -> Array:
		return [
			Vector3(-hw, y, -hd), Vector3(hw, y, -hd),
			Vector3(hw + nose, y, 0.0),
			Vector3(hw, y, hd), Vector3(-hw, y, hd),
			Vector3(-hw - nose, y, 0.0),
		]
	k.paint(conc_wet, 0.88, 0.0, 0.68)
	k.loft([
		cw_ring.call(-6.80, 4.10, 1.48, 0.95),
		cw_ring.call(-8.00, 4.35, 1.68, 1.15)
	], true, true, true, 0.35)
	return k


# ==============================================================================
# 11. bridge_girder_16: 콘크리트 거더 한 칸 16m (z: -8..+8)
#     상면 y = 0.0, 폭 10.8m, 하부 프리스트레스트 박스/I거더 y = -1.62..0.0
# ==============================================================================
static func _bridge_girder_16(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var half_l: float = 8.0
	var conc_deck := Color("#aca9a0")
	var conc_beam := Color("#949188")
	var conc_dark := Color("#6b6a64")

	# 1) 상부 콘크리트 데크 슬래브 + 양쪽 캔틸레버 날개 (폭 10.8m, 윗면 y = 0.0, 끝 마감 없음)
	var deck_prof: Array = [
		Vector2(-5.40, -0.32), Vector2(-4.00, -0.52),
		Vector2(4.00, -0.52), Vector2(5.40, -0.32),
		Vector2(5.40, -0.02), Vector2(-5.40, -0.02)
	]
	k.paint(conc_deck, 0.78, 0.0, 0.32)
	k.extrude(deck_prof, -half_l, half_l, 0.35, [], false, false)
	# 중앙 어두운 아스팔트/도상 주행면 (x: -4.65..+4.65, 윗면 y = 0.0) — 상판과 방호벽의 선명한 대비!
	k.paint(Color("#474b52"), 0.88, 0.0, 0.40)
	var road_p: Array = [
		Vector2(-4.68, -0.02), Vector2(4.68, -0.02),
		Vector2(4.68, 0.0), Vector2(-4.68, 0.0)
	]
	k.extrude(road_p, -half_l, half_l, 0.2, [], false, false)

	# 2) 하부 프리스트레스트 콘크리트 거더(4가닥 I형/박스 거더, LOD 2는 중앙 박스 1개)
	k.paint(conc_beam, 0.82, 0.0, 0.42)
	if lod == 2:
		var box_p: Array = [
			Vector2(-3.7, -1.60), Vector2(3.7, -1.60),
			Vector2(4.0, -0.50), Vector2(-4.0, -0.50)
		]
		k.extrude(box_p, -half_l, half_l, 0.3, [], false, false)
	else:
		for gx: float in [-3.45, -1.15, 1.15, 3.45]:
			# 하부 플랜지 + 웹(I-girder 단면)
			var web_p: Array = [
				Vector2(gx - 0.24, -1.45), Vector2(gx + 0.24, -1.45),
				Vector2(gx + 0.24, -0.48), Vector2(gx - 0.24, -0.48)
			]
			k.extrude(web_p, -half_l, half_l, 0.3, [], false, false)
			var flg_p: Array = [
				Vector2(gx - 0.44, -1.64), Vector2(gx + 0.44, -1.64),
				Vector2(gx + 0.44, -1.36), Vector2(gx - 0.44, -1.36)
			]
			k.extrude(flg_p, -half_l, half_l, 0.3, [], false, false)
		# 가로 격벽(Diaphragm ribs)
		var dzs: Array = [-7.85, -4.0, 0.0, 4.0, 7.85] if lod == 0 else [-7.85, 0.0, 7.85]
		k.paint(conc_dark, 0.84, 0.0, 0.45)
		for dz: float in dzs:
			k.box(Vector3(7.4, 1.02, 0.30), Vector3(0.0, -1.02, dz), 0.0)

	# 3) 양쪽 콘크리트 방호벽(경사형 Jersey Barrier Parapet, y: 0.0..0.88) + 상단 강관 난간 + 외측 회사색 띠
	for sx: float in [-1.0, 1.0]:
		var bp: Array
		if sx > 0.0:
			bp = [
				Vector2(4.65, 0.0), Vector2(5.40, 0.0),
				Vector2(5.40, 0.88), Vector2(4.92, 0.88),
				Vector2(4.84, 0.32), Vector2(4.65, 0.16)
			]
		else:
			bp = [
				Vector2(-5.40, 0.0), Vector2(-4.65, 0.0),
				Vector2(-4.65, 0.16), Vector2(-4.84, 0.32),
				Vector2(-4.92, 0.88), Vector2(-5.40, 0.88)
			]
		k.paint(conc_deck, 0.76, 0.0, 0.30)
		k.extrude(bp, -half_l, half_l, 0.35, [], false, false)
		# 외측 장식 띠 & 배수구
		if lod < 2:
			k.livery(1, 0.35, 0.0, 0.18)
			var lp: Array = [
				Vector2(sx * 5.39, 0.18), Vector2(sx * 5.44, 0.18),
				Vector2(sx * 5.44, 0.34), Vector2(sx * 5.39, 0.34)
			]
			k.extrude(lp, -half_l, half_l, 0.2, [], false, false)
			# 아연도금 강관 안전 난간 (y: 0.88..1.40)
			k.paint(Color("#8d96a0"), 0.34, 0.82, 0.18)
			var rx: float = sx * 5.18
			var r_prof: Array = [
				Vector2(rx - 0.035, 1.34), Vector2(rx + 0.035, 1.34),
				Vector2(rx + 0.035, 1.41), Vector2(rx - 0.035, 1.41)
			]
			k.extrude(r_prof, -half_l, half_l, 0.2, [], false, false)
			var np: int = 8 if lod == 0 else 4
			for i: int in range(np):
				var pz: float = -7.0 + float(i) * (14.0 / float(np - 1))
				k.box(Vector3(0.06, 0.50, 0.06), Vector3(rx, 1.12, pz), 0.0)
			if lod == 0:
				var r2_prof: Array = [
					Vector2(rx - 0.025, 1.10), Vector2(rx + 0.025, 1.10),
					Vector2(rx + 0.025, 1.15), Vector2(rx - 0.025, 1.15)
				]
				k.extrude(r2_prof, -half_l, half_l, 0.2, [], false, false)
				# 외측 캔틸레버 콘크리트 브래킷 리브(2m 간격) + 방호벽 수직 줄눈 필라스터 + 배수구
				k.paint(conc_beam, 0.82, 0.0, 0.40)
				for i: int in range(8):
					var rz: float = -7.0 + float(i) * 2.0
					k.box(Vector3(1.15, 0.28, 0.18), Vector3(sx * 4.55, -0.46, rz), 0.0)
					k.box(Vector3(0.08, 0.86, 0.22), Vector3(sx * 5.42, 0.44, rz), 0.01)
				# 상판 하부 강철 케이블 덕트 배관
				k.iron()
				k.cyl(0.09, 16.0, Vector3(sx * 4.25, -0.68, 0.0), "z", 8)
				# 교량 방호벽 배수 그레이팅 3개
				for dz: float in [-5.0, 0.0, 5.0]:
					k.box(Vector3(0.26, 0.04, 0.42), Vector3(sx * 4.52, 0.01, dz), 0.0)
				# 교량 중앙 현대식 LED 교량등 1쌍 (z = 0.0, 야간 발광)
				k.paint(Color("#76808a"), 0.34, 0.82, 0.16)
				k.cyl(0.065, 3.85, Vector3(sx * 5.22, 2.75, 0.0), "y", 8)
				k.box(Vector3(1.05, 0.10, 0.24), Vector3(sx * 4.78, 4.65, 0.0), 0.015)
				k.glow(Color("#eef5ff"), 0.86, true)
				k.box(Vector3(0.75, 0.05, 0.16), Vector3(sx * 4.68, 4.58, 0.0), 0.0)
	return k


# ==============================================================================
# 12. bridge_cable_tower: 사장교 주탑 45m (y: 0.0 .. 45.0m)
#     A형/다이아몬드형 백색 콘크리트 주탑 + 좌우 대칭 반부채형(Semi-Fan) 강철 케이블
#     중앙 10.8m 교량 데크 구간은 비워 두어 bridge_girder_16과 겹침 없이 결합
# ==============================================================================
static func _bridge_cable_tower(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var pylon_w := Color("#dadce0")
	var pylon_s := Color("#b6bcc4")
	var cable_c := Color("#d4dbe2")

	# 모따기 사각 기둥 단면(볼록 8각) 생성 헬퍼 — 주탑 다리 loft용
	var leg_ring := func(cx: float, y: float, rx: float, rz: float) -> Array:
		var ch: float = minf(rx, rz) * 0.22
		return [
			Vector3(cx - rx + ch, y, -rz), Vector3(cx + rx - ch, y, -rz),
			Vector3(cx + rx, y, -rz + ch), Vector3(cx + rx, y, rz - ch),
			Vector3(cx + rx - ch, y, rz), Vector3(cx - rx + ch, y, rz),
			Vector3(cx - rx, y, rz - ch), Vector3(cx - rx, y, -rz + ch),
		]

	# 1) 하부 데크 밑 가로 연결보 (y = -1.65 .. -0.55, 상판 y=0과 간섭 없음)
	k.paint(pylon_s, 0.72, 0.05, 0.28)
	k.box(Vector3(14.8, 1.10, 3.2), Vector3(0.0, -1.10, 0.0), 0.03 if lod == 0 else 0.0)

	# 2) 좌우 A-프레임 / 다이아몬드 주탑 다리 (y = 0.0 -> 11.5 -> 41.2 -> 44.6m)
	for sx: float in [-1.0, 1.0]:
		# 하부 보호 페데스탈 (y = -1.65 .. 2.4)
		k.paint(pylon_s, 0.76, 0.0, 0.34)
		k.box(Vector3(2.8, 4.05, 3.6), Vector3(sx * 6.55, 0.375, 0.0), 0.04 if lod == 0 else 0.0)
		# 경사 주탑 몸체 (y = 1.8 -> 12.2 -> 27.0 -> 41.6)
		k.paint(pylon_w, 0.62, 0.06, 0.18)
		if lod == 2:
			var r0: Array = [Vector3(sx * 6.5 - 1.0, 0.0, -1.3), Vector3(sx * 6.5 + 1.0, 0.0, -1.3), Vector3(sx * 6.5 + 1.0, 0.0, 1.3), Vector3(sx * 6.5 - 1.0, 0.0, 1.3)]
			var r1: Array = [Vector3(sx * 5.9 - 0.9, 12.0, -1.2), Vector3(sx * 5.9 + 0.9, 12.0, -1.2), Vector3(sx * 5.9 + 0.9, 12.0, 1.2), Vector3(sx * 5.9 - 0.9, 12.0, 1.2)]
			var r2: Array = [Vector3(sx * 1.1 - 0.85, 42.0, -1.1), Vector3(sx * 1.1 + 0.85, 42.0, -1.1), Vector3(sx * 1.1 + 0.85, 42.0, 1.1), Vector3(sx * 1.1 - 0.85, 42.0, 1.1)]
			k.loft([r0, r1, r2], true, true, true, 0.4)
		else:
			k.loft([
				leg_ring.call(sx * 6.50, 1.8, 1.18, 1.55),
				leg_ring.call(sx * 5.90, 12.2, 1.08, 1.45),
				leg_ring.call(sx * 3.65, 26.8, 0.96, 1.32),
				leg_ring.call(sx * 1.25, 41.6, 0.92, 1.24),
			], true, true, true, 0.5)

	# 3) 주탑 가로 보(Portal Crossbeams at y = 12.2m & 26.8m) & 꼭대기 왕관(Apex 41.4..45.0m)
	k.paint(pylon_w, 0.60, 0.08, 0.16)
	# 하부 포털 가로보 (y = 11.4 .. 13.4 -> 열차/전차선 7m 여유 충분!)
	k.box(Vector3(11.6, 1.95, 2.10), Vector3(0.0, 12.35, 0.0), 0.04 if lod == 0 else 0.0)
	# 중부 가로보 (y = 26.0 .. 27.6)
	k.box(Vector3(7.4, 1.55, 1.85), Vector3(0.0, 26.80, 0.0), 0.04 if lod == 0 else 0.0)
	# 상부 합류 헤드 & 꼭대기 첨탑 (y = 41.0 .. 44.6)
	k.box(Vector3(4.2, 3.2, 2.6), Vector3(0.0, 42.6, 0.0), 0.05 if lod == 0 else 0.0)
	k.paint(Color("#545e68"), 0.34, 0.80, 0.14)
	k.box(Vector3(4.4, 0.45, 2.8), Vector3(0.0, 44.35, 0.0), 0.02 if lod == 0 else 0.0)
	# 회사 색(livery 1) 주탑 장식 띠 (가로보 & 상부 헤드)
	k.livery(1, 0.30, 0.20, 0.10)
	k.box(Vector3(11.7, 0.32, 2.22), Vector3(0.0, 12.35, 0.0), 0.0)
	k.box(Vector3(4.32, 0.42, 2.72), Vector3(0.0, 43.2, 0.0), 0.0)
	# 항공 장애등(빨간 비컨, 높이 정확히 45.0m) + 야간 건축 경관 조명
	k.steel()
	for sx: float in [-1.45, 1.45]:
		k.cyl(0.05, 0.45, Vector3(sx, 44.65, 0.0), "y", 6)
		k.glow(Color("#ff3b2f"), 1.0, false)
		k.ball(0.18, Vector3(sx, 44.92, 0.0), 8)
	if lod < 2:
		# 야간 주탑 가로보 은은한 경관 조명 띠
		k.glow(Color("#ffe9c2"), 0.68, true)
		for sz: float in [-1.08, 1.08]:
			k.box(Vector3(9.4, 0.16, 0.06), Vector3(0.0, 11.48, sz), 0.0)
			k.box(Vector3(5.4, 0.14, 0.06), Vector3(0.0, 26.10, sz), 0.0)

	# 4) 외측 케이블 정착 윈드페어링 엣지 거더 (x = ±5.65, z: -26..+26 -> 중앙 10.8m 데크 비움!)
	k.paint(Color("#8c949c"), 0.42, 0.68, 0.22)
	for sx: float in [-1.0, 1.0]:
		var ex: float = sx * 5.68
		var ep: Array = [
			Vector2(ex - 0.24, -0.42), Vector2(ex + 0.24, -0.42),
			Vector2(ex + 0.24, 0.28), Vector2(ex - 0.24, 0.28)
		]
		k.extrude(ep, -26.4, 26.4, 0.3)

	# 5) 대칭 반부채형(Semi-Fan) 강철 사장 케이블 (LOD0: 편측 6줄x4=24줄, LOD1: 3줄x4=12줄, LOD2: 2줄x4=8줄)
	var n_cables: int = 6 if lod == 0 else (3 if lod == 1 else 2)
	var c_seg: int = 8 if lod == 0 else (5 if lod == 1 else 4)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			for i: int in range(n_cables):
				var t: float = float(i) / float(maxi(1, n_cables - 1))
				var ay: float = lerpf(24.5, 40.5, t)
				# 주탑 경사선 위의 정확한 정착 X 좌표 보간
				var ax: float = sx * lerpf(4.02, 1.42, clampf((ay - 24.5) / 16.0, 0.0, 1.0))
				var az: float = sz * 1.10
				var bx: float = sx * 5.68
				var bz: float = sz * lerpf(6.5, 25.5, t)
				var top_pt := Vector3(ax, ay, az)
				var bot_pt := Vector3(bx, 0.22, bz)
				# 케이블 본체 (백색/은회색 HDPE 피복 강선)
				k.paint(cable_c, 0.32, 0.55, 0.10)
				S.strut(k, top_pt, bot_pt, 0.095 if lod < 2 else 0.12, c_seg)
				# 상·하부 케이블 정착 소켓(Anchor Collars, LOD 0)
				if lod == 0:
					var dir: Vector3 = (top_pt - bot_pt).normalized()
					k.paint(BRIDGE_STEEL_DARK, 0.38, 0.80, 0.18)
					S.strut(k, bot_pt, bot_pt + dir * 1.35, 0.15, 8)
					S.strut(k, top_pt, top_pt - dir * 1.15, 0.15, 8)
					k.livery(1, 0.30, 0.25, 0.10)
					S.strut(k, bot_pt + dir * 1.20, bot_pt + dir * 1.55, 0.165, 8)
	return k
