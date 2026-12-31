class_name SpaceModels2
extends RefCounted

# 달·화성 기지 둘째 묶음 (S4): 거주 시설 7종, 작업 시설 8종, 사람과 소품 8종.
# 단위: 미터, 앞: -Z, 위: +Y, 원점: 바닥 가운데(y=0).
# 유리는 mesh_kit의 glass()/lit_glass()만 사용하고, 회사 색이 필요한 곳에만 livery()를 쓴다.

const WHITE := Color("#dcdfe0")
const OFF_WHITE := Color("#c6cac8")
const GREY := Color("#889096")
const DARK := Color("#2a2f36")
const FOIL := Color("#cfa038")
const DUST := Color("#8a8680")
const ORANGE := Color("#d46828")
const TEAL := Color("#2b8f8c")
const SOLAR_BLUE := Color("#162c5e")
const RAD_WHITE := Color("#e9ecec")
const PAD_GREY := Color("#74716b")
const GREEN_A := Color("#46873b")
const GREEN_B := Color("#6ea145")
const MARS_RED := Color("#a65536")
const MARS_DARK := Color("#753a24")
const MARS_OCHRE := Color("#be784a")
const COPPER := Color("#b56a3b")

const LIVING: Array = [
	"colony_dome_c",
	"colony_terrace_a",
	"colony_garden_b",
	"colony_school_a",
	"colony_hospital_a",
	"colony_plaza_a",
	"colony_tower_b",
]
const WORKING: Array = [
	"solar_field_a",
	"reactor_a",
	"fuel_farm_a",
	"antenna_array_a",
	"printer_a",
	"rover_garage_a",
	"mass_driver_a",
	"launch_tower_a",
]
const PROPS: Array = [
	"astronaut_a",
	"astronaut_b",
	"rover_small_a",
	"crate_space_a",
	"flag_pole_a",
	"lander_old_a",
	"crater_rock_a",
	"mars_arch_a",
]


static func names() -> Array:
	return LIVING + WORKING + PROPS


static func build(id: String, lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	match id:
		"colony_dome_c": _colony_dome_c(k)
		"colony_terrace_a": _colony_terrace_a(k)
		"colony_garden_b": _colony_garden_b(k)
		"colony_school_a": _colony_school_a(k)
		"colony_hospital_a": _colony_hospital_a(k)
		"colony_plaza_a": _colony_plaza_a(k)
		"colony_tower_b": _colony_tower_b(k)
		"solar_field_a": _solar_field_a(k)
		"reactor_a": _reactor_a(k)
		"fuel_farm_a": _fuel_farm_a(k)
		"antenna_array_a": _antenna_array_a(k)
		"printer_a": _printer_a(k)
		"rover_garage_a": _rover_garage_a(k)
		"mass_driver_a": _mass_driver_a(k)
		"launch_tower_a": _launch_tower_a(k)
		"astronaut_a": _astronaut_a(k)
		"astronaut_b": _astronaut_b(k)
		"rover_small_a": _rover_small_a(k)
		"crate_space_a": _crate_space_a(k)
		"flag_pole_a": _flag_pole_a(k)
		"lander_old_a": _lander_old_a(k)
		"crater_rock_a": _crater_rock_a(k)
		"mars_arch_a": _mars_arch_a(k)
	return k


# ===== 공통 재질/부품 도우미 =====

# 우주선/기지용 매끄러운 흰 복합재 외장(셰이더에서 골판으로 분류되지 않도록 metal < 0.09 유지)
static func _hull(k: MeshKit, col: Color = WHITE, grime: float = 0.24) -> void:
	k.paint(col, 0.36, 0.06, grime)


# 콘크리트·소결 월면토 구조물(셰이더 stuff=2 패널 결)
static func _concrete(k: MeshKit, col: Color = OFF_WHITE, grime: float = 0.38) -> void:
	k.paint(col, 0.72, 0.0, grime)


# 거친 월면토/화성토/바위(셰이더 stuff=7 알갱이 결)
static func _regolith(k: MeshKit, col: Color = DUST, grime: float = 0.45) -> void:
	k.paint(col, 0.96, 0.0, grime)


# 반구 돔 껍데기
static func _dome_shell(k: MeshKit, c: Vector3, r: float, high: float, n: int = 28) -> void:
	var prof: Array = []
	var steps: int = 10 if k.lod == 0 else (5 if k.lod == 1 else 3)
	for i: int in range(steps + 1):
		var a: float = PI * 0.5 * float(i) / float(steps)
		prof.append([sin(a) * high, maxf(0.02, cos(a) * r)])
	k.lathe(prof, c, "y", n, 0.75, false)


# 돔 외골격 갈비와 수평 띠
static func _dome_ribs(k: MeshKit, c: Vector3, r: float, high: float, rib_n: int, band_n: int, w: float = 0.075) -> void:
	if k.lod > 0:
		return
	for i: int in range(rib_n):
		var a: float = TAU * float(i) / float(rib_n)
		var pts: Array = []
		for j: int in range(9):
			var e: float = PI * 0.5 * float(j) / 8.0
			pts.append(c + Vector3(cos(a) * cos(e) * (r + 0.03), sin(e) * (high + 0.03), sin(a) * cos(e) * (r + 0.03)))
		k.tube(pts, w, 5)
	for b: int in range(band_n):
		var e: float = PI * 0.5 * float(b + 1) / float(band_n + 1.3)
		var br: float = cos(e) * r
		k.lathe([
			[-w, br + 0.01],
			[-w, br + 0.11],
			[w, br + 0.09],
			[w, br - 0.01],
			[-w, br + 0.01],
		], c + Vector3(0, sin(e) * high, 0), "y", 28, 0.35, false)


# 깊이 0.22m로 안으로 들어간 벽면 사각 창(외곽 하우징 + 움푹 들어간 유리 + LOD 0 멀리언)
# 곡면 벽 위에서도 벽면이 유리를 뚫고 나오지 않도록 하우징 상자가 창 뒤쪽을 감싼다.
static func _recessed_win(k: MeshKit, pos: Vector3, yaw: float, w: float, h: float, depth: float = 0.24, lit: bool = true, mullions: int = 1) -> void:
	if k.lod >= 2:
		return
	var keep: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.UP, yaw), pos)
	var fw: float = 0.11
	var bev: float = 0.02
	# 외곽 창틀 4면(바깥면이 -depth, 안쪽은 벽 속 +0.06까지)
	var box_d: float = depth + 0.08
	var cz: float = -depth * 0.5 + 0.04
	k.paint(GREY, 0.38, 0.65, 0.22)
	k.box(Vector3(w + fw * 2.0, fw, box_d), Vector3(0, h * 0.5 + fw * 0.5, cz), bev)
	k.box(Vector3(w + fw * 2.0, fw, box_d), Vector3(0, -h * 0.5 - fw * 0.5, cz), bev)
	k.box(Vector3(fw, h, box_d), Vector3(-w * 0.5 - fw * 0.5, 0, cz), bev)
	k.box(Vector3(fw, h, box_d), Vector3(w * 0.5 + fw * 0.5, 0, cz), bev)
	# 창 뒤쪽 마감판(곡면 벽 관통 방지) + 0.18m 안으로 들어간 유리
	var glass_z: float = -depth + 0.18
	if lit:
		k.lit_glass()
	else:
		k.glass()
	k.box(Vector3(w, h, 0.04), Vector3(0, 0, glass_z), 0.0)
	# 세부 창살(LOD 0 전용, 얇은 직각 프레임이라 베벨 불필요)
	if k.lod == 0 and mullions > 0:
		k.paint(DARK, 0.45, 0.6, 0.2)
		for m: int in range(mullions):
			var mx: float = -w * 0.5 + w * float(m + 1) / float(mullions + 1)
			k.box(Vector3(0.05, h, 0.06), Vector3(mx, 0, glass_z - 0.03), 0.0)
		k.box(Vector3(w, 0.045, 0.06), Vector3(0, 0, glass_z - 0.03), 0.0)
	k.xf = keep


# 원형 함체용 깊이 들어간 현창(porthole)
static func _recessed_porthole(k: MeshKit, center: Vector3, radius: float, y: float, angle: float, win_r: float = 0.42, depth: float = 0.22, lit: bool = true) -> void:
	if k.lod >= 2:
		return
	var keep: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.UP, angle), center + Vector3(0, y, 0))
	k.paint(GREY, 0.38, 0.65, 0.22)
	k.cyl(win_r + 0.12, depth, Vector3(0, 0, -radius - depth * 0.25), "z", 16, 0.03)
	if lit:
		k.lit_glass()
	else:
		k.glass()
	k.cyl(win_r, 0.06, Vector3(0, 0, -radius - depth * 0.68), "z", 16)
	if k.lod == 0:
		k.paint(DARK, 0.45, 0.6, 0.2)
		k.box(Vector3(win_r * 1.9, 0.045, 0.05), Vector3(0, 0, -radius - depth * 0.72), 0.0)
	k.xf = keep


# 여압 에어록 전실(받침, 경사로, 오렌지 방폭문, 창, 야간 안내등 포함)
static func _airlock(k: MeshKit, pos: Vector3, yaw: float, scale_v: float = 1.0) -> void:
	var keep: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3.ONE * scale_v), pos)
	# 바닥 받침과 진입 경사로
	_concrete(k, PAD_GREY, 0.45)
	k.box(Vector3(2.8, 0.28, 2.8), Vector3(0, 0.14, -0.2), 0.04)
	k.extrude([
		Vector2(-1.15, 0.0), Vector2(1.15, 0.0),
		Vector2(1.15, 0.26), Vector2(-1.15, 0.26),
	], -2.35, -1.55, 0.3, [
		[-2.35, 1.0, 0.15, 0.0],
		[-1.55, 1.0, 1.0, 0.0],
	])
	# 본체 여압 터널
	_hull(k, WHITE, 0.28)
	k.box(Vector3(2.5, 2.7, 2.2), Vector3(0, 1.55, 0.0), 0.14)
	# 문틀 4면(깊이 0.22m 안으로 들어간 오렌지 방폭문)
	k.paint(DARK, 0.48, 0.55, 0.3)
	k.box(Vector3(1.92, 0.16, 0.26), Vector3(0, 2.40, -1.18), 0.02)
	k.box(Vector3(1.92, 0.12, 0.26), Vector3(0, 0.34, -1.18), 0.02)
	k.box(Vector3(0.18, 2.02, 0.26), Vector3(-0.87, 1.37, -1.18), 0.02)
	k.box(Vector3(0.18, 2.02, 0.26), Vector3(0.87, 1.37, -1.18), 0.02)
	k.paint(ORANGE, 0.38, 0.06, 0.24)
	k.box(Vector3(1.56, 1.98, 0.08), Vector3(0, 1.37, -1.14), 0.0)
	if k.lod < 2:
		k.paint(GREY, 0.38, 0.7, 0.2)
		k.cyl(0.28, 0.10, Vector3(0, 1.72, -1.20), "z", 12)
		k.lit_glass()
		k.cyl(0.21, 0.05, Vector3(0, 1.72, -1.24), "z", 12)
		# 상단 조명(야간 켜짐)
		k.glow(Color("#ffb852"), 0.85, true)
		k.box(Vector3(0.95, 0.12, 0.12), Vector3(0, 2.68, -1.20), 0.0)
	if k.lod == 0:
		# 문 잠금 핸들과 상단 차양
		k.paint(GREY, 0.35, 0.75, 0.2)
		k.box(Vector3(2.2, 0.10, 0.50), Vector3(0, 2.82, -1.32), 0.02)
		k.box(Vector3(0.36, 0.07, 0.08), Vector3(0.45, 1.25, -1.21), 0.0)
		k.paint(FOIL, 0.24, 0.92, 0.12)
		k.box(Vector3(2.58, 0.22, 0.35), Vector3(0, 1.55, 0.75), 0.02)
	k.xf = keep


# 소형 방열판 날개
static func _radiator_wing(k: MeshKit, pos: Vector3, w: float, h: float, yaw: float = 0.0) -> void:
	var keep: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.UP, yaw), pos)
	k.paint(GREY, 0.38, 0.7, 0.25)
	k.cyl(0.11, 0.65, Vector3(0, 0.32, 0), "y", 8)
	k.paint(RAD_WHITE, 0.35, 0.08, 0.14)
	k.box(Vector3(w, h, 0.10), Vector3(0, h * 0.5 + 0.55, 0), 0.02)
	if k.lod == 0:
		k.paint(GREY, 0.38, 0.72, 0.2)
		var ribs_n: int = maxi(2, int(w / 0.75))
		for i: int in range(ribs_n + 1):
			var rx: float = -w * 0.5 + w * float(i) / float(ribs_n)
			k.box(Vector3(0.055, h + 0.10, 0.16), Vector3(rx, h * 0.5 + 0.55, 0), 0.01)
		k.box(Vector3(w + 0.12, 0.08, 0.18), Vector3(0, 0.55, 0), 0.01)
		k.box(Vector3(w + 0.12, 0.08, 0.18), Vector3(0, h + 0.55, 0), 0.01)
	k.xf = keep


# 소형 태양전지판
static func _solar_panel(k: MeshKit, pos: Vector3, w: float, d: float, tilt: float = 0.48, yaw: float = 0.0, post_h: float = 1.4) -> void:
	var keep: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.UP, yaw), pos)
	k.paint(GREY, 0.4, 0.72, 0.28)
	k.cyl(0.11, post_h, Vector3(0, post_h * 0.5, 0), "y", 8)
	k.cyl(0.24, 0.14, Vector3(0, 0.07, 0), "y", 10)
	k.xf = k.xf * Transform3D(Basis(Vector3.RIGHT, -tilt), Vector3(0, post_h + 0.06, 0))
	k.paint(GREY, 0.38, 0.7, 0.2)
	k.box(Vector3(w + 0.14, 0.08, d + 0.14), Vector3(0, -0.02, 0), 0.015)
	k.paint(SOLAR_BLUE, 0.18, 0.32, 0.08)
	k.box(Vector3(w, 0.06, d), Vector3(0, 0.03, 0), 0.0)
	if k.lod == 0:
		k.paint(Color("#c0c7ce"), 0.35, 0.75, 0.1)
		var cols: int = maxi(2, int(w / 0.9))
		for i: int in range(1, cols):
			k.box(Vector3(0.035, 0.07, d), Vector3(-w * 0.5 + w * float(i) / float(cols), 0.035, 0), 0.0)
		k.box(Vector3(w, 0.07, 0.04), Vector3(0, 0.035, 0), 0.0)
	k.xf = keep


# 파라볼라 통신 안테나
static func _dish(k: MeshKit, pos: Vector3, r: float, yaw: float, tilt: float) -> void:
	var keep: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.UP, yaw), pos)
	k.paint(GREY, 0.38, 0.72, 0.22)
	k.cyl(r * 0.12, r * 0.45, Vector3(0, r * 0.22, 0), "y", 8)
	k.xf = k.xf * Transform3D(Basis(Vector3.RIGHT, tilt), Vector3(0, r * 0.48, 0))
	_hull(k, Color("#ecefed"), 0.15)
	k.lathe([
		[0.0, 0.06],
		[r * 0.11, r * 0.52],
		[r * 0.34, r],
		[r * 0.39, r],
		[r * 0.17, r * 0.52],
		[r * 0.06, 0.06],
	], Vector3.ZERO, "y", 22, 0.65, false)
	if k.lod < 2:
		k.paint(GREY, 0.36, 0.75, 0.2)
		k.cyl(0.045, r * 0.72, Vector3(0, r * 0.40, 0), "y", 6)
		k.ball(maxf(0.09, r * 0.11), Vector3(0, r * 0.78, 0), 8)
	if k.lod == 0:
		for i: int in range(3):
			var a: float = TAU * float(i) / 3.0
			k.tube([
				Vector3(cos(a) * r * 0.78, r * 0.26, sin(a) * r * 0.78),
				Vector3(0, r * 0.76, 0),
			], 0.025, 4)
	k.xf = keep


# 항공 장애등 / 상태 비컨
static func _beacon(k: MeshKit, pos: Vector3, col: Color = Color("#ff3b2a"), mast_h: float = 0.65) -> void:
	k.paint(GREY, 0.38, 0.72, 0.2)
	k.cyl(0.045, mast_h, pos + Vector3(0, mast_h * 0.5, 0), "y", 6)
	k.glow(col, 0.95, false)
	k.ball(0.13, pos + Vector3(0, mast_h + 0.08, 0), 8)


# 원형 테라스 안전 난간(LOD 0 전용)
static func _ring_railing(k: MeshKit, center: Vector3, r: float, y: float, h: float = 0.95, posts: int = 16) -> void:
	if k.lod > 0:
		return
	k.paint(GREY, 0.38, 0.72, 0.2)
	for i: int in range(posts):
		var a: float = TAU * float(i) / float(posts)
		k.cyl(0.032, h, center + Vector3(cos(a) * r, y + h * 0.5, sin(a) * r), "y", 5)
	for ry: float in [y + h * 0.5, y + h]:
		var pts: Array = []
		for i: int in range(posts + 1):
			var a: float = TAU * float(i % posts) / float(posts)
			pts.append(center + Vector3(cos(a) * r, ry, sin(a) * r))
		k.tube(pts, 0.03, 4)


# ============================================================
# 1. 사는 곳 (7종)
# ============================================================

# 1-1. colony_dome_c: 층층 돔 (3단 계단식 여압 거주 돔, 바닥 지름 ~14.4m, 높이 ~11.6m)
static func _colony_dome_c(k: MeshKit) -> void:
	var c := Vector3(0, 0, 0.25)

	# 1) 지상 기초 받침(월면토 보강 링 + 2단 콘크리트 기반)
	_regolith(k, DUST, 0.5)
	k.lathe([[0.0, 7.25], [0.42, 6.85]], c, "y", 21, 0.5)
	_concrete(k, PAD_GREY, 0.42)
	k.lathe([[0.0, 6.65], [0.55, 6.55], [0.75, 6.25]], c, "y", 21, 0.35)

	# 2) 1층 주 거주 링(y=0.7 ~ 3.9m, 반지름 6.0m → 5.6m)
	_hull(k, WHITE, 0.24)
	k.lathe([
		[0.70, 6.05],
		[1.05, 6.12],
		[3.55, 5.88],
		[3.92, 5.52],
	], c, "y", 24, 0.45)

	# 1층 회사 색 식별 띠
	k.livery(1, 0.36, 0.1, 0.2)
	k.lathe([[3.12, 5.98], [3.50, 5.94]], c, "y", 24, 0.3, false)

	# 1층 테라스 바닥 데크 & 돌출 차양 처마
	k.paint(GREY, 0.42, 0.55, 0.28)
	k.lathe([[3.88, 5.65], [4.10, 5.72], [4.22, 5.20]], c, "y", 24, 0.35)

	# 3) 2층 중간 거주 돔(y=4.15 ~ 7.35m, 반지름 4.45m → 3.95m)
	_hull(k, Color("#e4e7e8"), 0.2)
	k.lathe([
		[4.15, 4.48],
		[4.45, 4.52],
		[6.85, 4.22],
		[7.32, 3.72],
	], c, "y", 22, 0.45)

	# 2층 돌출 처마 링(아래쪽 창에 깊은 그늘을 준다)
	k.paint(GREY, 0.4, 0.62, 0.24)
	k.lathe([[6.92, 4.25], [7.15, 4.58], [7.35, 4.48], [7.45, 3.65]], c, "y", 22, 0.35)

	# 4) 3층 최상단 전망 돔(y=7.35 ~ 10.25m, 반지름 2.95m)
	_hull(k, WHITE, 0.18)
	k.lathe([[7.35, 3.02], [8.15, 2.95]], c, "y", 20, 0.35)
	# 최상단 유리 천창 돔 + 외부 골조
	k.lit_glass()
	_dome_shell(k, c + Vector3(0, 8.10, 0), 2.82, 2.15, 20)
	_hull(k, Color("#e8ebec"), 0.15)
	_dome_ribs(k, c + Vector3(0, 8.10, 0), 2.84, 2.17, 8, 2, 0.065)
	# 꼭대기 허브 캡
	k.paint(GREY, 0.36, 0.72, 0.2)
	k.cyl(0.68, 0.32, c + Vector3(0, 10.28, 0), "y", 14, 0.04)

	# 정면 주 여압 에어록 (LOD 2에서도 입구 실루엣 유지)
	_airlock(k, c + Vector3(0, 0.0, -5.95), 0.0, 0.92)

	if k.lod >= 2:
		return

	# ===== LOD 0 & LOD 1 세부 =====
	# 후면 보조 에어록
	_airlock(k, c + Vector3(0, 0.0, 5.90), PI, 0.76)

	# 1층 둘레 8방향 경사 버팀벽(창 사이 기둥 자리에 정확히 배치)
	for i: int in range(8):
		var a: float = PI * 0.125 + TAU * float(i) / 8.0
		var keep: Transform3D = k.xf
		k.xf = k.xf * Transform3D(Basis(Vector3.UP, a), c)
		_concrete(k, OFF_WHITE, 0.35)
		k.extrude([
			Vector2(-0.32, 0.0), Vector2(0.32, 0.0),
			Vector2(0.26, 3.65), Vector2(-0.26, 3.65),
		], -6.55, -5.65, 0.35, [
			[-6.55, 1.0, 0.32, 0.0],
			[-6.18, 1.0, 0.82, 0.0],
			[-5.65, 1.0, 1.0, 0.0],
		])
		if k.lod == 0:
			k.paint(ORANGE, 0.38, 0.06, 0.24)
			k.box(Vector3(0.44, 0.16, 0.32), Vector3(0, 0.65, -6.48), 0.0)
		k.xf = keep

	# 1층 움푹 들어간 직사각 창 6개(앞·뒤 에어록 제외, 곡면 벽 관통 방지 오프셋 6.08m)
	for i: int in range(8):
		if i == 0 or i == 4:
			continue
		var a: float = TAU * float(i) / 8.0
		var p: Vector3 = c + Vector3(-sin(a) * 6.08, 2.18, -cos(a) * 6.08)
		_recessed_win(k, p, a, 1.50, 1.02, 0.26, true, 2)

	# 2층 360도 파노라마 움푹 들어간 창 8개(버팀벽 위 정렬, 곡면 벽 관통 방지 4.44m)
	for i: int in range(8):
		var a: float = PI * 0.125 + TAU * float(i) / 8.0
		var p: Vector3 = c + Vector3(-sin(a) * 4.44, 5.65, -cos(a) * 4.44)
		_recessed_win(k, p, a, 1.58, 1.15, 0.26, true, 2)

	# 2층·3층 테라스 둘레 안전 난간(LOD 0)
	_ring_railing(k, c, 5.38, 4.18, 0.86, 16)
	_ring_railing(k, c, 3.68, 7.36, 0.80, 12)

	# 우측(+X) 원통형 승강기 코어 & 2층 도킹 브리지
	_hull(k, OFF_WHITE, 0.26)
	k.cyl(0.68, 6.8, c + Vector3(5.35, 3.75, 0.0), "y", 14, 0.05)
	k.paint(GREY, 0.38, 0.7, 0.22)
	k.cyl(0.74, 0.24, c + Vector3(5.35, 7.18, 0.0), "y", 14)
	k.box(Vector3(1.6, 1.8, 1.05), c + Vector3(4.55, 5.55, 0.0), 0.06)
	if k.lod == 0:
		k.lit_glass()
		k.box(Vector3(0.08, 4.8, 0.42), c + Vector3(6.02, 3.85, 0.0), 0.0)

	# 좌측(-X) 금박 단열 산소/물 탱크 2기(창과 겹치지 않는 -67.5° 위치)
	k.paint(FOIL, 0.24, 0.92, 0.12)
	k.cyl(0.44, 2.5, c + Vector3(-5.82, 1.85, -2.65), "y", 12, 0.04)
	k.cyl(0.44, 2.5, c + Vector3(-5.82, 1.85, -1.65), "y", 12, 0.04)
	k.paint(GREY, 0.4, 0.7, 0.25)
	k.box(Vector3(1.15, 0.22, 2.15), c + Vector3(-5.82, 0.62, -2.15), 0.02)

	# 지붕/테라스 설비: 통신 접시, 방열판(2층 창 사이 -X 기둥에서 바깥으로 뻗은 열교환 날개), 태양전지판, 항공 비컨
	_dish(k, c + Vector3(2.45, 7.38, -2.15), 0.92, 0.55, 0.65)
	_radiator_wing(k, c + Vector3(-5.02, 4.18, 0.0), 1.55, 1.45, 0.0)
	_solar_panel(k, c + Vector3(4.45, 4.18, -2.35), 2.1, 1.35, 0.52, -0.5, 0.85)
	_beacon(k, c + Vector3(0, 10.42, 0), Color("#ff3b2a"), 0.95)

	# LOD 0 전용 배관·난간등(탱크에서 2층 방열판 하부 매니폴드로 이어지는 구리 열교환 배관)
	if k.lod == 0:
		k.paint(COPPER, 0.32, 0.85, 0.18)
		k.tube([
			c + Vector3(-5.82, 3.12, -2.15),
			c + Vector3(-5.45, 3.85, -2.15),
			c + Vector3(-5.02, 4.45, -1.15),
			c + Vector3(-5.02, 4.72, -0.05),
		], 0.085, 6)
		for i: int in range(8):
			var a: float = TAU * float(i) / 8.0
			k.glow(Color("#78dcff"), 0.75, true)
			k.ball(0.10, c + Vector3(cos(a) * 5.38, 5.06, sin(a) * 5.38), 6)


# 1-2. colony_terrace_a: 흙을 덮은 반지하 집 (방사선 차폐용 월면토 언덕에 계단식으로 파고든 2단 테라스 거주지)
static func _colony_terrace_a(k: MeshKit) -> void:
	# 1) 지상 소결 콘크리트 기초 받침(14.8 x 14.0m)
	_concrete(k, PAD_GREY, 0.45)
	k.box(Vector3(14.8, 0.34, 14.0), Vector3(0, 0.17, 0.0), 0.05)

	# 2) 아래층 주 여압 거주동 (y=0.34..3.15m, z=-4.8..+5.4m)
	_hull(k, WHITE, 0.25)
	k.box(Vector3(11.4, 2.85, 10.0), Vector3(0.4, 1.75, 0.3), 0.12)
	# 아래층 전면 처마 슬래브(창 위로 0.85m 돌출해 방사선·햇빛 차폐)
	_concrete(k, OFF_WHITE, 0.36)
	k.box(Vector3(12.6, 0.44, 10.8), Vector3(0.2, 3.28, 0.2), 0.06)
	# 회사 색 띠(1층 전면 처마 앞면)
	k.livery(1, 0.36, 0.1, 0.2)
	k.box(Vector3(12.64, 0.26, 0.08), Vector3(0.2, 3.28, -5.22), 0.0)

	# 3) 양옆과 뒤를 감싸는 월면토(흙) 경사 차폐 둔덕 (흰 외벽과 대비되는 짙은 월면토 색)
	var soil := Color("#6a6259")
	_regolith(k, soil, 0.52)
	# 왼쪽(-X) 경사 흙둔덕
	k.extrude([
		Vector2(-7.35, 0.25), Vector2(-5.25, 0.25),
		Vector2(-5.25, 3.45), Vector2(-6.05, 3.45),
	], -4.5, 6.2, 0.45)
	# 오른쪽(+X) 경사 흙둔덕
	k.extrude([
		Vector2(6.05, 0.25), Vector2(7.35, 0.25),
		Vector2(6.55, 3.45), Vector2(6.05, 3.45),
	], -4.5, 6.2, 0.45)
	# 뒤쪽(+Z) 계단식 흙 비탈(지붕 높이에 맞춰 매끄럽게 연결)
	k.at(Vector3(0, 0, 0), Vector3(0, PI * 0.5, 0))
	k.extrude([
		Vector2(-6.75, 0.25), Vector2(-5.15, 0.25),
		Vector2(-5.15, 5.85), Vector2(-6.15, 3.65),
	], -5.75, 6.15, 0.55)
	k.home()

	# 4) 위층 계단식 반지하 주거 갤러리(y=3.45..6.15m, 뒤쪽으로 물러난 테라스 배치)
	_hull(k, Color("#e4e7e8"), 0.22)
	k.box(Vector3(9.4, 2.55, 6.4), Vector3(0.4, 4.72, 2.0), 0.12)
	# 위층 지붕을 두껍게 덮는 아치형 흙(월면토) 차폐 지붕
	_regolith(k, soil.darkened(0.08), 0.52)
	k.extrude(MeshKit.arch_profile(11.6, 5.75, 6.05, 7.15, 10), -1.35, 5.85, 0.65)
	# 아치 흙지붕 앞면 콘크리트 옹벽 테두리
	_concrete(k, OFF_WHITE, 0.36)
	k.extrude(MeshKit.arch_profile(11.8, 5.65, 6.05, 7.22, 10), -1.52, -1.22, 0.5)

	# 5) 정면 좌측 진입 에어록 (지하로 들어가는 느낌의 반지하 포털)
	_airlock(k, Vector3(-4.2, 0.18, -5.25), 0.0, 0.88)

	if k.lod >= 2:
		return

	# ===== LOD 0 & LOD 1 세부 =====
	# 1층 전면 옹벽 기둥(창 사이 버팀벽 4개)
	_concrete(k, OFF_WHITE, 0.38)
	for x: float in [-2.15, 0.35, 2.85, 5.35]:
		k.extrude([
			Vector2(x - 0.28, 0.30), Vector2(x + 0.28, 0.30),
			Vector2(x + 0.24, 3.15), Vector2(x - 0.24, 3.15),
		], -5.45, -4.65, 0.3, [
			[-5.45, 1.0, 0.45, 0.0],
			[-5.10, 1.0, 0.92, 0.0],
			[-4.65, 1.0, 1.0, 0.0],
		])

	# 1층 전면 움푹 들어간 파노라마 창 3개
	for x: float in [-0.90, 1.60, 4.10]:
		_recessed_win(k, Vector3(x, 1.78, -4.74), 0.0, 1.85, 1.25, 0.26, true, 2)

	# 2층 전면 테라스 움푹 들어간 창 3개
	for x: float in [-2.35, 0.40, 3.15]:
		_recessed_win(k, Vector3(x, 4.70, -1.24), 0.0, 2.05, 1.28, 0.26, true, 2)

	# 2층 측면 채광창(좌·우 1개씩)
	_recessed_win(k, Vector3(-4.34, 4.70, 1.4), PI * 0.5, 1.65, 1.05, 0.24, true, 1)
	_recessed_win(k, Vector3(5.14, 4.70, 1.4), -PI * 0.5, 1.65, 1.05, 0.24, true, 1)

	# 2층 앞쪽 야외 테라스 화단(방사선 차단 흙 위 소형 화단)과 채광 천창 2기
	_concrete(k, PAD_GREY, 0.4)
	for x: float in [-3.4, 3.8]:
		k.box(Vector3(2.4, 0.45, 1.15), Vector3(x, 3.68, -3.55), 0.03)
		k.paint(GREEN_A, 0.92, 0.0, 0.2)
		k.box(Vector3(2.1, 0.26, 0.85), Vector3(x, 3.96, -3.55), 0.06)

	# 흙지붕 위 잠망경식 채광 천창 3기 (유리 + 금속 후드)
	for x: float in [-2.6, 0.4, 3.4]:
		k.paint(GREY, 0.38, 0.7, 0.24)
		k.cyl(0.55, 0.65, Vector3(x, 7.12, 2.0), "y", 12, 0.04)
		k.lit_glass()
		k.cyl(0.45, 0.10, Vector3(x, 7.46, 2.0), "y", 12)

	# 흙지붕 뒤쪽 설비: 태양전지판 2기, 방열판, 금박 단열 탱크, 후면 정비 해치
	_solar_panel(k, Vector3(-3.6, 6.45, 4.35), 2.8, 1.7, 0.50, 0.0, 0.75)
	_solar_panel(k, Vector3(3.8, 6.45, 4.35), 2.8, 1.7, 0.50, 0.0, 0.75)
	_radiator_wing(k, Vector3(0.4, 6.55, 5.15), 2.8, 1.35, 0.0)
	# 후면 정비 벙커 & 금박 탱크(뒷면 마감)
	_hull(k, OFF_WHITE, 0.32)
	k.box(Vector3(3.2, 2.1, 1.8), Vector3(0.0, 1.35, 5.95), 0.08)
	k.paint(ORANGE, 0.4, 0.08, 0.25)
	k.box(Vector3(1.2, 1.5, 0.10), Vector3(0.0, 1.25, 6.86), 0.02)
	k.paint(FOIL, 0.24, 0.92, 0.14)
	k.cyl(0.52, 2.4, Vector3(-2.6, 1.55, 6.25), "y", 12, 0.04)
	k.cyl(0.52, 2.4, Vector3(2.6, 1.55, 6.25), "y", 12, 0.04)
	_beacon(k, Vector3(0.4, 7.12, 5.45), Color("#ffb44a"), 0.65)

	# LOD 0 전용: 테라스 안전 난간, 야간 볼라드등, 옹벽 보강 리브, 외부 열배관
	if k.lod == 0:
		# 2층 앞쪽 테라스 난간
		k.paint(GREY, 0.38, 0.72, 0.2)
		for i: int in range(11):
			var rx: float = -5.4 + float(i) * 1.12
			k.cyl(0.032, 0.88, Vector3(rx, 3.92, -4.78), "y", 5)
		k.tube([Vector3(-5.4, 4.35, -4.78), Vector3(5.8, 4.35, -4.78)], 0.032, 5)
		k.tube([Vector3(-5.4, 3.95, -4.78), Vector3(5.8, 3.95, -4.78)], 0.024, 5)
		# 앞마당 야간 볼라드 조명 5개
		for x: float in [-5.8, -2.5, 0.4, 3.3, 6.2]:
			k.paint(DARK, 0.45, 0.6, 0.25)
			k.cyl(0.09, 0.65, Vector3(x, 0.64, -6.25), "y", 6)
			k.glow(Color("#ffd082"), 0.85, true)
			k.cyl(0.10, 0.16, Vector3(x, 0.98, -6.25), "y", 6)
		# 양옆 흙둔덕 옹벽 보강 콘크리트 늑골
		_concrete(k, OFF_WHITE, 0.38)
		for z: float in [-3.2, -0.5, 2.2, 4.8]:
			k.box(Vector3(0.45, 2.4, 0.35), Vector3(-6.45, 1.4, z), 0.04)
			k.box(Vector3(0.45, 2.4, 0.35), Vector3(6.85, 1.4, z), 0.04)
		# 후면 탱크-지붕 방열판 배관
		k.paint(COPPER, 0.32, 0.85, 0.18)
		k.tube([
			Vector3(2.6, 2.78, 6.25),
			Vector3(2.6, 4.85, 5.85),
			Vector3(1.4, 6.65, 5.25),
		], 0.08, 6)


# 1-3. colony_garden_b: 유리 온실 (중앙 팔각 유리 아트리움과 쌍둥이 아치형 유리 동, 식물 화단·생장등)
static func _colony_garden_b(k: MeshKit) -> void:
	# 1) 기초 콘크리트 받침(14.8 x 14.2m)
	_concrete(k, PAD_GREY, 0.42)
	k.box(Vector3(14.8, 0.38, 14.2), Vector3(0, 0.19, 0.0), 0.05)

	# 2) 중앙 팔각 온실 기단 + 유리 아트리움 돔(y=0.38..8.6m)
	_concrete(k, OFF_WHITE, 0.35)
	k.lathe([[0.38, 4.35], [1.65, 4.25], [1.85, 4.05]], Vector3(0, 0, 0.2), "y", 8, 0.25)
	# 중앙 유리 아트리움 벽과 돔(mesh_kit의 lit_glass 사용)
	k.lit_glass()
	k.lathe([[1.85, 3.88], [5.35, 3.72]], Vector3(0, 0, 0.2), "y", 8, 0.25)
	_dome_shell(k, Vector3(0, 5.35, 0.2), 3.74, 2.85, 16)
	# 중앙 유리 아트리움 상단 랜턴 캡 & 환기 루버
	_hull(k, WHITE, 0.2)
	k.lathe([[8.05, 1.25], [8.55, 1.18], [8.85, 0.42]], Vector3(0, 0, 0.2), "y", 12, 0.35)

	# 3) 좌·우 대칭 아치형 유리 온실 날개(x=-4.4, +4.4)
	var arch_st: int = 10 if k.lod == 0 else (6 if k.lod == 1 else 5)
	for s: float in [-1.0, 1.0]:
		var wx: float = s * 4.55
		# 하부 여압 콘크리트 벽(지면~1.4m)
		_concrete(k, OFF_WHITE, 0.35)
		k.box(Vector3(4.6, 1.15, 10.6), Vector3(wx, 0.92, 0.2), 0.06)
		# 아치형 유리 지붕 본체(lit_glass)
		k.at(Vector3(wx, 0.0, 0.2))
		k.lit_glass()
		k.extrude(MeshKit.arch_profile(4.25, 1.45, 2.55, 4.85, arch_st), -5.05, 5.05, 0.65)
		if k.lod < 2:
			# 앞·뒤 박공 여압 프레임 마감
			_hull(k, WHITE, 0.22)
			k.extrude(MeshKit.arch_profile(4.48, 1.42, 2.60, 5.02, arch_st), -5.22, -4.92, 0.45)
			k.extrude(MeshKit.arch_profile(4.48, 1.42, 2.60, 5.02, arch_st), 4.92, 5.22, 0.45)
		k.home()

	# 4) 정면 주 에어록 출입구 & 후면 공조 기계실
	_airlock(k, Vector3(0.0, 0.18, -5.25), 0.0, 0.90)
	_hull(k, OFF_WHITE, 0.28)
	k.box(Vector3(5.6, 3.2, 2.4), Vector3(0.0, 1.95, 5.55), 0.10)
	k.livery(1, 0.36, 0.1, 0.2)
	k.box(Vector3(5.66, 0.34, 2.46), Vector3(0.0, 3.20, 5.55), 0.0)

	if k.lod >= 2:
		return

	# ===== LOD 0 & LOD 1 세부 =====
	# 중앙 팔각 아트리움 외골격 수직 기둥 8개와 돔 갈비
	_hull(k, Color("#e8ecec"), 0.18)
	for i: int in range(8):
		var a: float = PI * 0.125 + TAU * float(i) / 8.0
		k.cyl(0.11, 3.7, Vector3(cos(a) * 3.92, 3.65, 0.2 + sin(a) * 3.92), "y", 6)
	_dome_ribs(k, Vector3(0, 5.35, 0.2), 3.78, 2.88, 8, 2, 0.07)

	# 양쪽 유리 온실 날개의 외부 아치 구조 늑골과 용마루 생장등
	for s: float in [-1.0, 1.0]:
		var wx: float = s * 4.55
		k.at(Vector3(wx, 0.0, 0.2))
		_hull(k, Color("#e4e8e8"), 0.2)
		if k.lod == 0:
			for j: int in range(6):
				var rz: float = lerpf(-4.2, 4.2, float(j) / 5.0)
				k.extrude(MeshKit.arch_profile(4.46, 1.42, 2.60, 5.00, 8), rz - 0.08, rz + 0.08, 0.5)
		# 온실 용마루 보라-분홍 원예용 LED 생장등 띠(야간 발광)
		k.glow(Color("#e88bff"), 0.85, true)
		k.box(Vector3(0.32, 0.12, 9.6), Vector3(0, 5.06, 0), 0.0)
		k.home()

	# 정면 앞마당·측면 밀폐형 생태 전시 화단(유리 온실 용도가 낮에도 한눈에 읽히도록 푸른 식물 군락 배치)
	for s: float in [-1.0, 1.0]:
		_concrete(k, OFF_WHITE, 0.36)
		k.box(Vector3(3.6, 0.65, 1.45), Vector3(s * 4.55, 0.68, -5.95), 0.04)
		k.paint(Color("#473a2d"), 0.96, 0.0, 0.4)
		k.box(Vector3(3.3, 0.16, 1.15), Vector3(s * 4.55, 0.98, -5.95), 0.0)
		for j: int in range(4):
			var px: float = s * 4.55 - 1.2 + float(j) * 0.8
			k.paint(GREEN_A if j % 2 == 0 else GREEN_B, 0.92, 0.0, 0.15)
			k.ball(0.42, Vector3(px, 1.32, -5.95), 8, Vector3(1.0, 0.85, 0.95))
	# 중앙 돔 둘레 높은 화단 링(1층 지붕 테라스 위 녹지 띠)
	for i: int in range(8):
		var a: float = TAU * float(i) / 8.0
		if absf(cos(a)) < 0.25:
			continue
		k.paint(GREEN_A if i % 2 == 0 else GREEN_B, 0.92, 0.0, 0.18)
		k.ball(0.50, Vector3(cos(a) * 3.15, 2.05, 0.2 + sin(a) * 3.15), 8, Vector3(1.1, 0.75, 1.1))

	# 후면 양액/물 재순환 탱크 2기 & 방열판 & 비컨
	for s: float in [-1.0, 1.0]:
		k.paint(Color("#429ec4"), 0.38, 0.15, 0.22)
		k.cyl(0.88, 2.8, Vector3(s * 4.35, 1.78, 6.05), "y", 14, 0.06)
		k.paint(GREY, 0.38, 0.72, 0.22)
		k.cyl(0.94, 0.18, Vector3(s * 4.35, 0.45, 6.05), "y", 14)
	_radiator_wing(k, Vector3(0.0, 3.55, 5.55), 3.4, 1.5, 0.0)
	_beacon(k, Vector3(0.0, 8.82, 0.2), Color("#6be8a8"), 0.55)

	# LOD 0 전용: 수경 배관, 외부 버팀 아치, 온실 측면 환기 루버
	if k.lod == 0:
		for s: float in [-1.0, 1.0]:
			k.paint(Color("#429ec4"), 0.35, 0.35, 0.18)
			k.tube([
				Vector3(s * 4.35, 3.18, 6.05),
				Vector3(s * 4.35, 3.55, 5.25),
				Vector3(s * 2.45, 3.55, 5.25),
			], 0.09, 6)
			# 측면 하부 옹벽 보강 리브
			k.paint(GREY, 0.4, 0.65, 0.25)
			for z: float in [-3.4, -1.1, 1.2, 3.5]:
				k.box(Vector3(0.18, 1.15, 0.26), Vector3(s * 6.92, 0.92, z), 0.02)
		# 전면 유리 아치 위 얇은 가로 창살
		k.paint(DARK, 0.45, 0.6, 0.2)
		for s: float in [-1.0, 1.0]:
			k.box(Vector3(4.1, 0.06, 0.08), Vector3(s * 4.55, 2.75, -5.06), 0.0)
			k.box(Vector3(0.06, 3.2, 0.08), Vector3(s * 4.55, 3.10, -5.06), 0.0)


# 1-4. colony_school_a: 우주 기지 학교 (중앙 천문대 돔이 올라간 원형 강당 + 좌우 교실동 + 앞마당 광장)
static func _colony_school_a(k: MeshKit) -> void:
	# 1) 기초 받침 & 앞마당 포장(15.0 x 14.6m)
	_concrete(k, PAD_GREY, 0.42)
	k.box(Vector3(15.0, 0.36, 14.6), Vector3(0, 0.18, 0.0), 0.05)

	# 2) 중앙 원형 강당/도서관 로툰다 (y=0.36..5.6m, 반지름 3.65m)
	var rc := Vector3(0, 0, 1.65)
	_hull(k, WHITE, 0.22)
	k.lathe([[0.36, 3.78], [5.25, 3.65], [5.62, 3.35]], rc, "y", 20, 0.35)
	k.livery(1, 0.36, 0.1, 0.2)
	k.lathe([[4.70, 3.72], [5.12, 3.70]], rc, "y", 20, 0.3, false)

	# 천문대 돔 (학교의 상징: 돔 + 어두운 관측 슬릿 + 뻗어 나온 망원경 경통)
	_hull(k, Color("#ecefed"), 0.18)
	k.lathe([[5.60, 2.55], [6.20, 2.50]], rc, "y", 18, 0.35)
	_dome_shell(k, rc + Vector3(0, 6.20, 0), 2.48, 2.35, 18)
	# 관측 슬릿 셔터 테두리와 망원경 경통(멀리서도 천문대로 읽히도록 선명하게 구성)
	k.paint(DARK, 0.45, 0.55, 0.25)
	k.at(rc + Vector3(0, 7.35, -1.18), Vector3(-0.68, 0.0, 0.0))
	k.box(Vector3(0.92, 2.45, 0.65), Vector3.ZERO, 0.03)
	k.paint(GREY, 0.32, 0.78, 0.18)
	k.cyl(0.28, 2.05, Vector3(0, 0.18, -0.78), "z", 12, 0.02)
	k.paint(Color("#c49a45"), 0.24, 0.92, 0.12)
	k.cyl(0.32, 0.22, Vector3(0, 0.18, -1.68), "z", 12)
	k.home()

	# 3) 좌·우 대칭 교실 날개 (L/U자형으로 앞마당을 포근하게 감쌈)
	for s: float in [-1.0, 1.0]:
		var wx: float = s * 4.85
		_hull(k, Color("#e2e5e6"), 0.24)
		k.box(Vector3(4.15, 3.65, 9.6), Vector3(wx, 2.18, -0.35), 0.12)
		# 경사진 파라펫 지붕 캡
		_concrete(k, OFF_WHITE, 0.34)
		k.box(Vector3(4.40, 0.32, 9.95), Vector3(wx, 4.12, -0.35), 0.05)
		# 회사 보조색 띠
		k.livery(2, 0.38, 0.1, 0.2)
		k.box(Vector3(4.24, 0.26, 9.66), Vector3(wx, 3.68, -0.35), 0.0)
		# 중앙 로툰다와 교실동을 잇는 연결 복도
		_hull(k, OFF_WHITE, 0.28)
		k.box(Vector3(2.2, 2.85, 2.8), Vector3(s * 2.95, 1.78, 1.55), 0.08)

	# 4) 정면 중앙 여압 현관 에어록 & 도형 엠블럼(글자 없음!)
	_airlock(k, Vector3(0.0, 0.18, -2.55), 0.0, 0.92)
	# 로툰다 정면 연결 로비
	_hull(k, WHITE, 0.24)
	k.box(Vector3(3.6, 3.35, 2.6), Vector3(0.0, 2.02, -1.25), 0.10)

	if k.lod >= 2:
		return

	# ===== LOD 0 & LOD 1 세부 =====
	# 좌·우 교실동 전면/외측/내측/후면 움푹 들어간 교실 창
	for s: float in [-1.0, 1.0]:
		var wx: float = s * 4.85
		# 전면 창(앞마당 방향 -Z)
		_recessed_win(k, Vector3(wx, 2.25, -5.18), 0.0, 2.35, 1.40, 0.24, true, 2)
		# 바깥쪽 긴 벽면 교실 창 3개
		for z: float in [-3.15, -0.35, 2.45]:
			_recessed_win(k, Vector3(wx + s * 2.10, 2.25, z), -s * PI * 0.5, 2.05, 1.32, 0.24, true, 2)
		# 앞마당 안쪽 복도 창 2개
		for z: float in [-3.25, -1.05]:
			_recessed_win(k, Vector3(wx - s * 2.10, 2.25, z), s * PI * 0.5, 1.65, 1.25, 0.22, true, 1)
		# 후면 교실 창
		_recessed_win(k, Vector3(wx, 2.25, 4.48), PI, 2.15, 1.32, 0.24, true, 2)

	# 중앙 로툰다 2층 파노라마 도서관 창 4개(전면/후면/측면)
	for a: float in [0.0, PI * 0.28, -PI * 0.28, PI]:
		var wp: Vector3 = rc + Vector3(-sin(a) * 3.74, 3.65, -cos(a) * 3.74)
		_recessed_win(k, wp, a, 1.55, 1.15, 0.24, true, 2)

	# 정면 현관 위 기하학 엠블럼(글자 대신 원과 세 겹 갈매기 도형)
	k.paint(ORANGE, 0.38, 0.08, 0.2)
	k.cyl(0.52, 0.12, Vector3(0.0, 3.55, -2.58), "z", 14)
	k.paint(TEAL, 0.38, 0.08, 0.15)
	k.cyl(0.32, 0.16, Vector3(0.0, 3.55, -2.62), "z", 14)

	# 앞마당 천구 모형 조각상(교육 시설 정체성)
	var sc := Vector3(0.0, 0.36, -5.65)
	_concrete(k, OFF_WHITE, 0.35)
	k.cyl(0.85, 0.42, sc + Vector3(0, 0.21, 0), "y", 12, 0.03)
	k.paint(FOIL, 0.24, 0.92, 0.12)
	k.ball(0.28, sc + Vector3(0, 1.25, 0), 10)
	k.cyl(0.06, 0.85, sc + Vector3(0, 0.82, 0), "y", 8)

	# 지붕 설비: 좌우 교실 지붕 태양전지판, 공조기, 통신 접시, 항공 비컨
	_solar_panel(k, Vector3(-4.85, 4.28, 1.65), 2.8, 1.75, 0.45, 0.0, 0.65)
	_solar_panel(k, Vector3(4.85, 4.28, 1.65), 2.8, 1.75, 0.45, 0.0, 0.65)
	k.paint(GREY, 0.42, 0.62, 0.26)
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(1.8, 0.72, 2.2), Vector3(s * 4.85, 4.62, -2.45), 0.04)
	_dish(k, Vector3(2.65, 5.62, 3.05), 0.74, 0.6, 0.65)
	_beacon(k, rc + Vector3(0.0, 8.55, 0.0), Color("#ff3b2a"), 0.55)

	# LOD 0 전용: 천구 궤도 고리, 앞마당 벤치·볼라드등, 후면 설비 탱크
	if k.lod == 0:
		# 천구 조각상 기울어진 궤도 고리 2개
		k.paint(GREY, 0.32, 0.85, 0.15)
		for tilt: float in [0.55, -0.55]:
			var keep: Transform3D = k.xf
			k.xf = k.xf * Transform3D(Basis(Vector3.FORWARD, tilt), sc + Vector3(0, 1.25, 0))
			var pts: Array = []
			for j: int in range(17):
				var a: float = TAU * float(j % 16) / 16.0
				pts.append(Vector3(cos(a) * 0.62, 0.0, sin(a) * 0.62))
			k.tube(pts, 0.032, 4)
			k.xf = keep
		# 앞마당 벤치 2개 & 볼라드 조명 4개
		for s: float in [-1.0, 1.0]:
			_concrete(k, OFF_WHITE, 0.35)
			k.box(Vector3(1.5, 0.42, 0.52), Vector3(s * 1.95, 0.57, -5.65), 0.03)
			k.paint(DARK, 0.45, 0.6, 0.25)
			k.cyl(0.08, 0.62, Vector3(s * 2.85, 0.67, -6.55), "y", 6)
			k.glow(Color("#78dcff"), 0.8, true)
			k.cyl(0.09, 0.14, Vector3(s * 2.85, 1.00, -6.55), "y", 6)
		# 후면 산소 탱크 2기
		k.paint(FOIL, 0.24, 0.92, 0.12)
		k.cyl(0.45, 2.2, Vector3(-1.8, 1.48, 5.75), "y", 12, 0.04)
		k.cyl(0.45, 2.2, Vector3(1.8, 1.48, 5.75), "y", 12, 0.04)


# 1-5. colony_hospital_a: 우주 기지 병원 (2층 여압 병동 + 옥상 응급 도약선 착륙장 + 응급 베이 + 격리 포드)
static func _colony_hospital_a(k: MeshKit) -> void:
	# 1) 기초 콘크리트 받침(15.0 x 14.6m)
	_concrete(k, PAD_GREY, 0.42)
	k.box(Vector3(15.0, 0.36, 14.6), Vector3(0, 0.18, 0.0), 0.05)

	# 2) 주 병동 2층 여압 블록(13.2 x 6.1 x 7.0m)
	_hull(k, WHITE, 0.20)
	k.box(Vector3(13.2, 5.95, 6.8), Vector3(0.0, 3.34, 1.45), 0.14)
	# 옥상 파라펫 테두리
	_concrete(k, OFF_WHITE, 0.32)
	k.box(Vector3(13.5, 0.34, 7.1), Vector3(0.0, 6.45, 1.45), 0.05)
	# 청록(의료) & 회사 색 수평 띠
	k.paint(TEAL, 0.34, 0.08, 0.15)
	k.box(Vector3(13.28, 0.42, 6.88), Vector3(0.0, 3.32, 1.45), 0.0)
	k.livery(1, 0.36, 0.1, 0.18)
	k.box(Vector3(13.28, 0.26, 6.88), Vector3(0.0, 6.08, 1.45), 0.0)

	# 3) 정면 응급 처치동 및 구급 탐사차 베이(z=-2.0..-5.8m)
	_hull(k, Color("#e8ecec"), 0.22)
	k.box(Vector3(7.4, 3.65, 3.9), Vector3(-1.8, 2.18, -3.75), 0.12)
	# 정면 구급 베이 넓은 셔터 출입문(안쪽으로 들어가고 겹침 없이 마감)
	k.paint(DARK, 0.45, 0.55, 0.28)
	k.box(Vector3(3.8, 0.16, 0.26), Vector3(-2.6, 3.02, -5.72), 0.02)
	k.box(Vector3(0.20, 2.65, 0.26), Vector3(-4.40, 1.65, -5.72), 0.02)
	k.box(Vector3(0.20, 2.65, 0.26), Vector3(-0.80, 1.65, -5.72), 0.02)
	k.paint(GREY, 0.42, 0.65, 0.25)
	k.box(Vector3(3.4, 2.62, 0.10), Vector3(-2.6, 1.65, -5.66), 0.0)
	if k.lod == 0:
		k.paint(DARK, 0.48, 0.58, 0.25)
		for sy: float in [0.95, 1.45, 1.95, 2.45]:
			k.box(Vector3(3.38, 0.045, 0.05), Vector3(-2.6, sy, -5.72), 0.0)
	# 정면 우측 여압 환자 에어록
	_airlock(k, Vector3(3.45, 0.18, -3.05), 0.0, 0.92)

	# 4) 옥상 고가 응급 도약선 착륙장(우측 지붕 위, 지름 6.6m, 기하학 H 표지)
	var hc := Vector3(2.85, 7.25, 1.35)
	k.paint(GREY, 0.42, 0.68, 0.26)
	k.cyl(3.35, 0.28, hc, "y", 16, 0.04)
	k.paint(Color("#4c5258"), 0.85, 0.0, 0.35)
	k.cyl(3.05, 0.06, hc + Vector3(0, 0.15, 0), "y", 16)
	# 노란 원형 착륙선 테두리와 기하학 십자/H 마크(상표/적십자 금지 → 청록-흰 기하학 표지)
	k.paint(Color("#e8c244"), 0.65, 0.0, 0.2)
	k.box(Vector3(0.45, 0.04, 2.6), hc + Vector3(-0.9, 0.19, 0), 0.0)
	k.box(Vector3(0.45, 0.04, 2.6), hc + Vector3(0.9, 0.19, 0), 0.0)
	k.box(Vector3(1.8, 0.04, 0.45), hc + Vector3(0.0, 0.19, 0), 0.0)
	# 착륙장 지지 기둥 4개
	k.paint(GREY, 0.38, 0.72, 0.25)
	for dx: float in [-1.8, 1.8]:
		for dz: float in [-1.8, 1.8]:
			k.cyl(0.16, 0.75, hc + Vector3(dx, -0.45, dz), "y", 8)

	# 5) 옥상 좌측 중앙 설비/승강기 펜트하우스 + 의료 기하학 마크(청록 원판 위 흰 십자형 도형)
	_hull(k, WHITE, 0.20)
	k.box(Vector3(4.2, 2.15, 3.8), Vector3(-3.35, 7.62, 1.45), 0.10)
	k.paint(TEAL, 0.32, 0.06, 0.12)
	k.cyl(0.88, 0.12, Vector3(-3.35, 7.68, -0.48), "z", 14)
	k.paint(WHITE, 0.32, 0.05, 0.10)
	k.box(Vector3(1.15, 0.34, 0.16), Vector3(-3.35, 7.68, -0.52), 0.0)
	k.box(Vector3(0.34, 1.15, 0.16), Vector3(-3.35, 7.68, -0.52), 0.0)

	# 6) 후면 격리 치료 원통 포드 2기
	for s: float in [-1.0, 1.0]:
		_hull(k, Color("#e4e8e8"), 0.22)
		k.cyl(1.45, 3.2, Vector3(s * 3.45, 1.85, 5.85), "z", 14, 0.08)

	if k.lod >= 2:
		return

	# ===== LOD 0 & LOD 1 세부 =====
	# 1·2층 병동 전면 움푹 들어간 창
	for x: float in [-4.55, -2.05, 0.45, 2.95, 5.15]:
		_recessed_win(k, Vector3(x, 4.78, -1.98), 0.0, 1.75, 1.25, 0.24, true, 2)
	_recessed_win(k, Vector3(5.35, 1.88, -1.98), 0.0, 1.65, 1.18, 0.24, true, 1)
	# 응급동 전면 우측 창 & 측면 창
	_recessed_win(k, Vector3(0.65, 2.05, -5.72), 0.0, 1.55, 1.15, 0.24, true, 1)
	_recessed_win(k, Vector3(-5.52, 2.05, -3.75), PI * 0.5, 2.15, 1.15, 0.24, true, 2)
	# 주 병동 좌·우 측면 1·2층 창
	for s: float in [-1.0, 1.0]:
		for y: float in [1.95, 4.78]:
			_recessed_win(k, Vector3(s * 6.62, y, 0.15), -s * PI * 0.5, 1.85, 1.20, 0.24, true, 2)
			_recessed_win(k, Vector3(s * 6.62, y, 2.85), -s * PI * 0.5, 1.85, 1.20, 0.24, true, 2)
	# 주 병동 후면 2층 창 3개
	for x: float in [-3.45, 0.0, 3.45]:
		_recessed_win(k, Vector3(x, 4.78, 4.88), PI, 2.10, 1.25, 0.24, true, 2)

	# 응급 베이 상단 야간 비상 조명 바(청록, 셔터 위로 선명하게 돌출)
	k.glow(Color("#5ce8ff"), 0.95, false)
	k.box(Vector3(3.4, 0.18, 0.16), Vector3(-2.6, 3.36, -5.78), 0.0)
	# 착륙장 둘레 유도등 8개
	for i: int in range(8):
		var a: float = TAU * float(i) / 8.0
		k.glow(Color("#6fe0ff") if i % 2 == 0 else Color("#ff5a4a"), 0.95, false)
		k.ball(0.11, hc + Vector3(cos(a) * 3.18, 0.22, sin(a) * 3.18), 6)

	# 후면 의료용 액체산소 탱크 2기 & 방열판 & 비컨
	k.paint(Color("#edf3f5"), 0.34, 0.12, 0.16)
	k.cyl(0.62, 3.1, Vector3(-0.75, 1.92, 6.05), "y", 14, 0.05)
	k.cyl(0.62, 3.1, Vector3(0.75, 1.92, 6.05), "y", 14, 0.05)
	k.paint(TEAL, 0.36, 0.08, 0.15)
	k.cyl(0.65, 0.28, Vector3(-0.75, 2.55, 6.05), "y", 14)
	k.cyl(0.65, 0.28, Vector3(0.75, 2.55, 6.05), "y", 14)
	_radiator_wing(k, Vector3(-3.35, 8.68, 2.55), 2.8, 1.25, 0.0)
	_beacon(k, Vector3(-4.85, 8.68, 0.25), Color("#ff3b2a"), 0.75)

	# LOD 0 전용: 격리 포드 끝 현창·금박 띠, 응급차 차양, 앞마당 안내 볼라드
	if k.lod == 0:
		for s: float in [-1.0, 1.0]:
			k.paint(FOIL, 0.24, 0.92, 0.12)
			k.cyl(1.48, 0.32, Vector3(s * 3.45, 1.85, 5.85), "z", 14)
			k.paint(GREY, 0.38, 0.7, 0.22)
			k.cyl(0.55, 0.12, Vector3(s * 3.45, 1.95, 7.45), "z", 12)
			k.lit_glass()
			k.cyl(0.42, 0.08, Vector3(s * 3.45, 1.95, 7.49), "z", 12)
		# 응급 베이 앞 캐노피 차양 & 안전 볼라드
		k.paint(GREY, 0.38, 0.72, 0.22)
		k.box(Vector3(4.2, 0.14, 1.15), Vector3(-2.6, 3.55, -6.22), 0.02)
		for x: float in [-4.95, -0.25, 5.65]:
			k.paint(TEAL, 0.38, 0.1, 0.2)
			k.cyl(0.09, 0.72, Vector3(x, 0.72, -6.65), "y", 6)
			k.glow(Color("#78dcff"), 0.8, true)
			k.ball(0.10, Vector3(x, 1.12, -6.65), 6)


# 1-6. colony_plaza_a: 기념탑과 의자 (팔각 계단 광장 + 중앙 우주 개척 기념탑 + 곡선 벤치 + 화단 + 야간 볼라드)
static func _colony_plaza_a(k: MeshKit) -> void:
	# 1) 광장 기초 포장(15.2 x 15.2m) + 중앙 2단 팔각 석단
	_concrete(k, PAD_GREY, 0.45)
	k.box(Vector3(15.2, 0.28, 15.2), Vector3(0, 0.14, 0), 0.05)
	_concrete(k, OFF_WHITE, 0.36)
	k.lathe([[0.28, 5.65], [0.44, 5.55]], Vector3.ZERO, "y", 8, 0.25)
	k.paint(Color("#54585c"), 0.82, 0.0, 0.35)
	k.lathe([[0.44, 4.35], [0.52, 4.30]], Vector3.ZERO, "y", 8, 0.25)
	_concrete(k, Color("#dadcd9"), 0.32)
	k.lathe([[0.52, 2.55], [1.05, 2.35], [1.32, 1.75]], Vector3.ZERO, "y", 8, 0.25)

	# 2) 중앙 우주 개척 기념탑(높이 ~11.4m): 4개 유선형 날개 핀 + 중앙 첨탑 + 궤도 고리
	_hull(k, WHITE, 0.18)
	k.lathe([
		[1.28, 0.88],
		[4.50, 0.62],
		[8.60, 0.34],
		[10.25, 0.14],
	], Vector3.ZERO, "y", 16, 0.4)
	# 4방향 뻗어 오른 우주선 꼬리날개형 기념 버팀 핀
	for i: int in range(4):
		var a: float = PI * 0.25 + PI * 0.5 * float(i)
		var keep: Transform3D = k.xf
		k.xf = k.xf * Transform3D(Basis(Vector3.UP, a), Vector3.ZERO)
		k.paint(GREY if i % 2 == 0 else OFF_WHITE, 0.32, 0.72, 0.18)
		k.extrude([
			Vector2(-0.14, 1.15), Vector2(0.14, 1.15),
			Vector2(0.08, 7.25), Vector2(-0.08, 7.25),
		], -1.85, -0.45, 0.35, [
			[-1.85, 1.0, 0.18, 0.95],
			[-1.35, 1.0, 0.62, 0.45],
			[-0.45, 1.0, 1.0, 0.0],
		])
		k.xf = keep
	# 기념탑 회사 색 포인트 칼라 & 금박 상단 캡 & 발광 정점 크리스탈
	k.livery(1, 0.34, 0.12, 0.15)
	k.cyl(0.68, 0.48, Vector3(0, 4.25, 0), "y", 16)
	k.paint(FOIL, 0.22, 0.94, 0.10)
	k.lathe([[9.65, 0.22], [10.45, 0.34], [10.95, 0.08]], Vector3.ZERO, "y", 14, 0.4)
	k.glow(Color("#7ae8ff"), 0.95, false)
	k.ball(0.28, Vector3(0, 11.22, 0), 10)

	# 3) 광장 사방 코너 4곳: 화단 & 유리 방풍 파빌리온 지붕(LOD 2에서는 화단 덩어리 유지)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var pc := Vector3(sx * 5.25, 0.28, sz * 5.25)
			_concrete(k, OFF_WHITE, 0.38)
			k.box(Vector3(3.15, 0.62, 3.15), pc + Vector3(0, 0.31, 0), 0.05)
			k.paint(GREEN_A, 0.92, 0.0, 0.18)
			k.ball(0.95, pc + Vector3(0, 1.05, 0), 8, Vector3(1.15, 0.72, 1.15))

	if k.lod >= 2:
		return

	# ===== LOD 0 & LOD 1 세부 =====
	# 기념탑을 감싸는 기울어진 궤도 고리 2개(금박 + 강철)
	for r_idx: int in range(2):
		var keep: Transform3D = k.xf
		var rot := Vector3(0.55 if r_idx == 0 else -0.48, 0.0, 0.38 if r_idx == 0 else -0.52)
		k.xf = k.xf * Transform3D(Basis.from_euler(rot), Vector3(0, 6.85 + float(r_idx) * 0.45, 0))
		k.paint(FOIL if r_idx == 0 else GREY, 0.26, 0.90, 0.12)
		var ring_pts: Array = []
		var rn: int = 20 if k.lod == 0 else 12
		var rr: float = 2.05 if r_idx == 0 else 1.55
		for j: int in range(rn + 1):
			var a: float = TAU * float(j % rn) / float(rn)
			ring_pts.append(Vector3(cos(a) * rr, 0.0, sin(a) * rr))
		k.tube(ring_pts, 0.075, 6)
		k.xf = keep

	# 4) 광장 둘레 벤치(의자) 8개 (LOD 1은 4개로 경량화)
	for i: int in range(8):
		if k.lod == 1 and i % 2 == 1:
			continue
		var a: float = PI * 0.125 + TAU * float(i) / 8.0
		var bp := Vector3(-sin(a) * 4.55, 0.44, -cos(a) * 4.55)
		var keep: Transform3D = k.xf
		k.xf = k.xf * Transform3D(Basis(Vector3.UP, a), bp)
		# 콘크리트 다리 받침 2개
		_concrete(k, OFF_WHITE, 0.36)
		k.box(Vector3(0.16, 0.42, 0.56), Vector3(-0.72, 0.21, 0), 0.02)
		k.box(Vector3(0.16, 0.42, 0.56), Vector3(0.72, 0.21, 0), 0.02)
		# 따뜻한 목재풍 복합재 좌석판 & 기울어진 등받이
		k.wood(Color("#8c613d"))
		k.box(Vector3(1.85, 0.09, 0.58), Vector3(0, 0.46, 0.0), 0.02)
		k.at(Vector3(0, 0.78, -0.26), Vector3(0.20, 0, 0))
		k.box(Vector3(1.85, 0.46, 0.08), Vector3.ZERO, 0.02)
		k.home()
		if k.lod == 0:
			# 팔걸이 및 등받이 강철 브래킷
			k.paint(GREY, 0.38, 0.72, 0.2)
			for bx: float in [-0.72, 0.0, 0.72]:
				k.box(Vector3(0.06, 0.44, 0.08), Vector3(bx, 0.68, -0.28), 0.0)
			for sx: float in [-0.88, 0.88]:
				k.box(Vector3(0.06, 0.22, 0.48), Vector3(sx, 0.58, -0.02), 0.01)
		k.xf = keep

	# 5) 코너 화단 위 유리 캐노피 쉼터(glass, 4기둥 위에 단단히 안착) & 야간 가로등/볼라드
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var pc := Vector3(sx * 5.25, 0.28, sz * 5.25)
			if k.lod == 0:
				k.paint(GREY, 0.38, 0.72, 0.22)
				for px: float in [-1.15, 1.15]:
					k.cyl(0.075, 2.15, pc + Vector3(px, 1.65, sz * 1.15), "y", 6)
					k.cyl(0.065, 1.95, pc + Vector3(px, 1.55, -sz * 0.45), "y", 6)
				# 기둥 상단 가로보와 경사 유리 캐노피
				k.box(Vector3(2.45, 0.08, 0.10), pc + Vector3(0, 2.72, sz * 1.15), 0.0)
				k.box(Vector3(2.45, 0.08, 0.10), pc + Vector3(0, 2.52, -sz * 0.45), 0.0)
				k.glass()
				k.at(pc + Vector3(0, 2.66, sz * 0.35), Vector3(sz * 0.125, 0, 0))
				k.box(Vector3(2.65, 0.08, 1.85), Vector3.ZERO, 0.0)
				k.home()
				k.paint(GREEN_B, 0.92, 0.0, 0.15)
				k.ball(0.55, pc + Vector3(-sx * 0.72, 1.02, -sz * 0.65), 8)
				k.ball(0.48, pc + Vector3(sx * 0.68, 0.96, -sz * 0.58), 8)

	# 사방 통로 볼라드 조명 8개 (LOD 1은 4개)
	for i: int in range(8):
		if k.lod == 1 and i % 2 == 1:
			continue
		var a: float = TAU * float(i) / 8.0
		var lp := Vector3(cos(a) * 6.55, 0.28, sin(a) * 6.55)
		k.paint(DARK, 0.45, 0.62, 0.25)
		k.cyl(0.11, 1.15, lp + Vector3(0, 0.58, 0), "y", 8)
		k.glow(Color("#ffd68a"), 0.90, true)
		k.cyl(0.13, 0.26, lp + Vector3(0, 1.24, 0), "y", 8)
		k.paint(GREY, 0.38, 0.72, 0.2)
		k.cyl(0.18, 0.08, lp + Vector3(0, 1.40, 0), "y", 8)

	# LOD 0 전용: 기념탑 기단 발광 띠와 방위 바닥 상감선
	if k.lod == 0:
		k.glow(Color("#78dcff"), 0.78, true)
		k.lathe([[1.28, 1.78], [1.38, 1.76]], Vector3.ZERO, "y", 8, 0.2, false)
		k.paint(Color("#a8acaa"), 0.68, 0.0, 0.3)
		for i: int in range(4):
			var a: float = PI * 0.5 * float(i)
			var keep: Transform3D = k.xf
			k.xf = k.xf * Transform3D(Basis(Vector3.UP, a), Vector3.ZERO)
			k.box(Vector3(1.15, 0.05, 4.2), Vector3(0, 0.30, -5.45), 0.0)
			k.xf = keep


# 1-7. colony_tower_b: 전망 탑 45m (지상 로비 돔 + 4족 버팀 다리 + 유리 엘리베이터 코어 + 2단 파노라마 전망대 + 첨탑 45.0m)
static func _colony_tower_b(k: MeshKit) -> void:
	# 1) 지상 기초 받침 & 로비 파빌리온(y=0..5.2m, 지름 ~14.4m)
	_concrete(k, PAD_GREY, 0.44)
	k.lathe([[0.0, 7.20], [0.42, 7.05]], Vector3.ZERO, "y", 16, 0.35)
	_hull(k, WHITE, 0.22)
	k.lathe([[0.42, 5.45], [4.15, 5.15], [4.85, 4.25]], Vector3.ZERO, "y", 16, 0.35)
	k.livery(1, 0.36, 0.1, 0.18)
	k.lathe([[3.65, 5.26], [4.08, 5.22]], Vector3.ZERO, "y", 16, 0.3, false)

	# 2) 중앙 주 탑신(y=4.5..31.5m, 유선형 테이퍼 원통)
	_hull(k, Color("#e2e5e6"), 0.22)
	k.lathe([
		[4.50, 2.55],
		[11.0, 2.15],
		[22.0, 1.85],
		[31.5, 1.65],
	], Vector3.ZERO, "y", 16, 0.45)

	# 4방향 지반-탑신 경사 버팀 다리(y=0.3..15.5m)
	for i: int in range(4):
		var a: float = PI * 0.25 + PI * 0.5 * float(i)
		var keep: Transform3D = k.xf
		k.xf = k.xf * Transform3D(Basis(Vector3.UP, a), Vector3.ZERO)
		_concrete(k, OFF_WHITE, 0.34)
		k.tube([
			Vector3(0, 0.35, -6.35),
			Vector3(0, 6.20, -4.65),
			Vector3(0, 14.80, -2.05),
		], 0.52, 6 if k.lod == 0 else 4)
		k.xf = keep

	# 3) 2단 파노라마 전망대 포드 (y=31.0..39.2m)
	# 하부 역원뿔 콘솔(31.0..33.0m)
	_hull(k, OFF_WHITE, 0.22)
	k.lathe([
		[30.8, 1.68],
		[31.8, 3.85],
		[32.9, 5.35],
		[33.3, 5.45],
	], Vector3.ZERO, "y", 18, 0.4)
	# 1단 파노라마 유리 전망층(y=33.3..36.1m, r=5.15m -> 5.42m 역경사 유리창!)
	k.lit_glass()
	k.lathe([[33.3, 5.12], [36.05, 5.42]], Vector3.ZERO, "y", 18, 0.45)
	# 1단 전망대 지붕 테라스 & 회사 색 띠(y=36.05..36.85m)
	_hull(k, WHITE, 0.18)
	k.lathe([[36.05, 5.58], [36.65, 5.62], [36.90, 4.95]], Vector3.ZERO, "y", 18, 0.35)
	if k.lod < 2:
		k.livery(1, 0.34, 0.12, 0.16)
		k.lathe([[36.18, 5.64], [36.56, 5.65]], Vector3.ZERO, "y", 18, 0.3, false)
	# 2단 상부 스카이 라운지(y=36.85..39.2m)
	k.lit_glass()
	k.lathe([[36.85, 3.55], [38.75, 3.75]], Vector3.ZERO, "y", 16, 0.4)
	_hull(k, WHITE, 0.18)
	k.lathe([
		[38.75, 3.92],
		[39.25, 3.85],
		[40.25, 2.25],
		[40.85, 0.92],
	], Vector3.ZERO, "y", 16, 0.4)

	# 4) 상부 통신 첨탑 (y=40.85..45.00m 정확히 45m 달성!)
	k.paint(GREY, 0.36, 0.78, 0.18)
	k.cone(0.32, 0.08, 3.85, Vector3(0, 42.72, 0), "y", 10)
	k.glow(Color("#ff3b2a"), 1.0, false)
	k.ball(0.24, Vector3(0, 44.76, 0), 8)

	# 정면 주 여압 에어록 (LOD 2에서도 유지)
	_airlock(k, Vector3(0, 0.18, -5.55), 0.0, 0.92)

	if k.lod >= 2:
		return

	# ===== LOD 0 & LOD 1 세부 =====
	# 정면 외부 유리 엘리베이터 샤프트(y=4.5..32.5m, -Z 방향)
	k.paint(GREY, 0.38, 0.72, 0.22)
	k.box(Vector3(1.55, 27.8, 1.05), Vector3(0, 18.4, -2.05), 0.06)
	k.lit_glass()
	k.box(Vector3(1.05, 26.8, 0.14), Vector3(0, 18.4, -2.56), 0.0)
	# 엘리베이터 카 실루엣(중간 높이 19m에 정지/이동 중인 유리 승강기)
	k.paint(ORANGE, 0.38, 0.08, 0.2)
	k.box(Vector3(1.22, 2.45, 0.45), Vector3(0, 19.2, -2.52), 0.04)

	# 탑신 둘레 수평 보강 링 칼라(6m 간격)
	k.paint(GREY, 0.38, 0.72, 0.22)
	for ry: float in [10.5, 16.5, 22.5, 28.5]:
		var rr: float = lerpf(2.22, 1.72, (ry - 10.5) / 18.0)
		k.cyl(rr + 0.18, 0.42, Vector3(0, ry, 0), "y", 16)

	# 1단 전망대 유리창 외부 수직 창살 기둥 (LOD 0: 12개, LOD 1: 6개)
	_hull(k, WHITE, 0.20)
	var m1_n: int = 12 if k.lod == 0 else 6
	for i: int in range(m1_n):
		var a: float = TAU * float(i) / float(m1_n)
		var keep: Transform3D = k.xf
		k.xf = k.xf * Transform3D(Basis(Vector3.UP, a), Vector3.ZERO)
		k.tube([Vector3(0, 33.2, -5.28), Vector3(0, 36.1, -5.56)], 0.13, 6)
		k.xf = keep

	# 2단 스카이 라운지 창살 (LOD 0 전용)
	if k.lod == 0:
		for i: int in range(8):
			var a: float = PI * 0.125 + TAU * float(i) / 8.0
			var keep: Transform3D = k.xf
			k.xf = k.xf * Transform3D(Basis(Vector3.UP, a), Vector3.ZERO)
			k.tube([Vector3(0, 36.8, -3.68), Vector3(0, 38.8, -3.86)], 0.10, 5)
			k.xf = keep

	# 지상 로비 파빌리온 움푹 들어간 창 (LOD 0: 6개, LOD 1: 4개)
	for i: int in range(8):
		if i == 0 or i == 4:
			continue
		if k.lod == 1 and (i == 3 or i == 5):
			continue
		var a: float = TAU * float(i) / 8.0
		var wp := Vector3(-sin(a) * 5.42, 2.25, -cos(a) * 5.42)
		_recessed_win(k, wp, a, 1.48, 1.35, 0.24, true, 2)
	# 후면 보조 에어록
	if k.lod == 0:
		_airlock(k, Vector3(0, 0.18, 5.45), PI, 0.78)

	# 2단 전망대 옥상 통신 접시 2기 & 방열판
	_dish(k, Vector3(2.35, 39.25, -1.65), 0.92, 0.5, 0.65)
	if k.lod == 0:
		_dish(k, Vector3(-2.35, 39.25, 1.65), 0.78, -2.2, 0.70)
	_radiator_wing(k, Vector3(4.35, 0.42, 4.35), 2.8, 1.9, -0.78)
	_solar_panel(k, Vector3(-4.65, 0.42, 4.45), 2.8, 1.8, 0.52, 0.75, 1.1)

	# LOD 0 전용: 전망대 야외 테라스 난간, 하부 항공 유도등, 탑신 수직 외골격 파이프, 첨탑 중간 링
	if k.lod == 0:
		_ring_railing(k, Vector3.ZERO, 5.38, 36.82, 0.92, 20)
		# 전망대 하부 8방향 야간 스포트/유도등
		for i: int in range(8):
			var a: float = TAU * float(i) / 8.0
			k.glow(Color("#78dcff"), 0.85, true)
			k.ball(0.14, Vector3(cos(a) * 4.85, 32.72, sin(a) * 4.85), 6)
		# 탑신 3방향 외부 수직 구조 리브(뒤·좌·우)
		k.paint(GREY, 0.38, 0.75, 0.20)
		for a: float in [PI * 0.5, PI, -PI * 0.5]:
			k.tube([
				Vector3(-sin(a) * 2.65, 4.8, -cos(a) * 2.65),
				Vector3(-sin(a) * 2.25, 12.0, -cos(a) * 2.25),
				Vector3(-sin(a) * 1.85, 31.2, -cos(a) * 1.85),
			], 0.14, 6)
		# 첨탑 중간 통신 접시 링 & 보조 경고등
		k.cyl(0.85, 0.14, Vector3(0, 41.85, 0), "y", 14)
		k.cyl(0.55, 0.12, Vector3(0, 43.15, 0), "y", 12)
		for s: float in [-1.0, 1.0]:
			k.glow(Color("#ff3b2a"), 0.95, false)
			k.ball(0.11, Vector3(s * 0.85, 41.98, 0), 6)


# ============================================================
# 2. 일하는 곳 (8종)
# ============================================================

# 2-1. solar_field_a: 태양 따라 기운 판 16x16m (2축 추적 태양광 어레이 9기 + 인버터 변전함 + 케이블 트렌치)
static func _solar_field_a(k: MeshKit) -> void:
	# 1) 16x16m 부지 기반 패드(15.8 x 15.8m)와 둘레 경계 연석
	_concrete(k, PAD_GREY, 0.48)
	k.box(Vector3(15.8, 0.24, 15.8), Vector3(0, 0.12, 0), 0.04)
	if k.lod < 2:
		_concrete(k, OFF_WHITE, 0.4)
		for s: float in [-1.0, 1.0]:
			k.box(Vector3(15.8, 0.14, 0.22), Vector3(0, 0.28, s * 7.78), 0.02)
			k.box(Vector3(0.22, 0.14, 15.4), Vector3(s * 7.78, 0.28, 0), 0.02)

	# 2) 3x3 배치 태양 추적기 9기 (전면 중앙-좌측 인버터 자리를 피하지 않고 전 구역을 고르게 채우되,
	#    전면 -Z 가장자리 중앙에 컴팩트 인버터 변전실 배치)
	var rows: Array = [-4.65, 0.25, 5.15]
	var cols: Array = [-5.0, 0.0, 5.0]
	for rz: float in rows:
		for cx: float in cols:
			var base_p := Vector3(cx, 0.24, rz)
			var keep: Transform3D = k.xf
			# 태양을 따라 일제히 기운 방위각(약 14도)
			k.xf = k.xf * Transform3D(Basis(Vector3.UP, 0.24), base_p)
			if k.lod < 2:
				# 기초 앵커 받침 & 원통 추적 기둥
				_concrete(k, OFF_WHITE, 0.4)
				k.cyl(0.42, 0.28, Vector3(0, 0.14, 0), "y", 10)
				k.paint(GREY, 0.38, 0.72, 0.25)
				k.cyl(0.18, 1.75, Vector3(0, 1.05, 0), "y", 8)
				# 2축 구동 기어박스(금박 보온 덮개)
				k.paint(FOIL, 0.24, 0.92, 0.12)
				k.box(Vector3(0.48, 0.36, 0.48), Vector3(0, 1.98, 0), 0.03)
			else:
				k.paint(GREY, 0.38, 0.72, 0.25)
				k.box(Vector3(0.32, 1.95, 0.32), Vector3(0, 1.05, 0), 0.0)
			if k.lod == 0:
				# 유압 경사 액추에이터 실린더(추적 기구 디테일)
				k.paint(DARK, 0.45, 0.65, 0.25)
				k.tube([Vector3(0, 1.15, 0.18), Vector3(0, 1.75, 0.72)], 0.065, 6)
				k.paint(Color("#c9ced3"), 0.25, 0.9, 0.1)
				k.tube([Vector3(0, 1.72, 0.70), Vector3(0, 2.08, 1.02)], 0.042, 6)
			# 기울어진 태양전지 날개(4.1 x 2.75m)
			k.xf = k.xf * Transform3D(Basis(Vector3.RIGHT, -0.52), Vector3(0, 2.22, 0))
			k.paint(GREY, 0.38, 0.72, 0.2)
			k.box(Vector3(4.15, 0.09, 2.80), Vector3(0, -0.02, 0), 0.02)
			k.paint(SOLAR_BLUE, 0.16, 0.32, 0.06)
			k.box(Vector3(3.96, 0.06, 2.62), Vector3(0, 0.04, 0), 0.0)
			if k.lod == 0:
				# 알루미늄 셀 구획선(세로 4칸, 가로 2칸) 및 후면 보강 프레임
				k.paint(Color("#c4cbd2"), 0.32, 0.78, 0.08)
				for i: int in range(1, 4):
					var lx: float = -1.98 + 3.96 * float(i) / 4.0
					k.box(Vector3(0.04, 0.075, 2.62), Vector3(lx, 0.045, 0), 0.0)
				k.box(Vector3(3.96, 0.075, 0.045), Vector3(0, 0.045, 0), 0.0)
				# 하부 트러스 바 & 정션 박스
				k.paint(DARK, 0.45, 0.65, 0.25)
				k.box(Vector3(3.4, 0.12, 0.14), Vector3(0, -0.11, -0.65), 0.02)
				k.box(Vector3(3.4, 0.12, 0.14), Vector3(0, -0.11, 0.65), 0.02)
			k.xf = keep

	# 3) 전면(-Z) 인버터·축전 변전함(3.6 x 1.85 x 1.55m) & 상태 비컨
	var inv_p := Vector3(0.0, 0.24, -6.95)
	_hull(k, OFF_WHITE, 0.3)
	k.box(Vector3(3.6, 1.75, 1.35), inv_p + Vector3(0, 0.88, 0), 0.08)
	k.livery(1, 0.36, 0.1, 0.2)
	k.box(Vector3(3.66, 0.24, 1.40), inv_p + Vector3(0, 1.52, 0), 0.0)
	if k.lod < 2:
		# 변전함 방열 루버, 상태등, 고압 부싱
		k.paint(DARK, 0.48, 0.58, 0.28)
		k.box(Vector3(1.1, 0.85, 0.08), inv_p + Vector3(-0.95, 0.82, -0.68), 0.0)
		k.box(Vector3(1.1, 0.85, 0.08), inv_p + Vector3(0.95, 0.82, -0.68), 0.0)
		k.glow(Color("#5ce8ff"), 0.92, false)
		k.box(Vector3(0.32, 0.14, 0.08), inv_p + Vector3(0.0, 1.18, -0.68), 0.0)
		_beacon(k, inv_p + Vector3(1.55, 1.76, 0.0), Color("#ffb44a"), 0.75)

	# LOD 0 전용: 각 열을 인버터로 모으는 지면 고압 케이블 덕트 및 안전 볼라드
	if k.lod == 0:
		k.paint(DARK, 0.52, 0.55, 0.35)
		for cx: float in cols:
			k.box(Vector3(0.28, 0.12, 11.4), Vector3(cx, 0.30, -0.35), 0.01)
		k.box(Vector3(10.6, 0.14, 0.34), Vector3(0, 0.30, -6.05), 0.01)
		# 모서리 안전 볼라드 4개
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				k.paint(ORANGE, 0.4, 0.08, 0.25)
				k.cyl(0.09, 0.65, Vector3(sx * 7.35, 0.56, sz * 7.35), "y", 6)


# 2-2. reactor_a: 방열판 달린 발전소 (중앙 방사선 차폐 원자로 + 양쪽 대형 방열판 날개 + 전면 터빈/제어 벙커)
static func _reactor_a(k: MeshKit) -> void:
	# 1) 기초 중량 콘크리트 패드(15.4 x 15.0m)
	_concrete(k, PAD_GREY, 0.48)
	k.box(Vector3(15.4, 0.38, 15.0), Vector3(0, 0.19, 0), 0.05)

	# 2) 중앙 원자로 차폐 노심 격납 용기(z=+1.6, 반지름 2.95m, 높이 8.6m)
	var rc := Vector3(0.0, 0.38, 1.65)
	_concrete(k, Color("#969894"), 0.45)
	k.lathe([[0.0, 3.65], [1.65, 3.35], [1.95, 2.95]], rc, "y", 16, 0.35)
	k.paint(DARK, 0.48, 0.62, 0.35)
	k.lathe([[1.95, 2.88], [5.85, 2.75], [6.45, 2.35]], rc, "y", 16, 0.4)
	# 상부 금박 단열 돔 캡 & 제어봉 드라이브 타워
	k.paint(FOIL, 0.22, 0.94, 0.12)
	k.lathe([[6.45, 2.35], [7.25, 2.15], [7.85, 1.25], [8.15, 0.45]], rc, "y", 16, 0.5)
	# 냉각 코어 발광 표시 링(청록빛 에너지 코어)
	k.glow(Color("#48dcff"), 0.95, false)
	k.lathe([[5.25, 2.85], [5.62, 2.84]], rc, "y", 16, 0.3, false)

	# 3) 좌·우 대형 전개식 방열판 날개(방열판 달린 발전소의 핵심 실루엣!)
	for s: float in [-1.0, 1.0]:
		# 중앙 지지 붐 파이프 & 수직 지주
		k.paint(GREY, 0.38, 0.75, 0.25)
		k.cyl(0.28, 4.4, Vector3(s * 4.75, 3.95, 1.65), "x", 8)
		k.cyl(0.22, 3.95, Vector3(s * 6.55, 2.35, 1.65), "y", 8)
		# 앞·뒤 쌍둥이 V자 배치 방열판 패널(높이 4.6m, 폭 4.3m)
		for dz: float in [-1.85, 1.85]:
			var keep: Transform3D = k.xf
			k.xf = k.xf * Transform3D(Basis(Vector3.UP, s * (0.16 if dz < 0.0 else -0.16)), Vector3(s * 5.15, 4.65, 1.65 + dz))
			k.paint(RAD_WHITE, 0.34, 0.08, 0.14)
			k.box(Vector3(4.25, 4.45, 0.14), Vector3.ZERO, 0.03)
			if k.lod < 2:
				k.paint(GREY, 0.38, 0.75, 0.2)
				k.box(Vector3(4.42, 0.18, 0.26), Vector3(0, 2.26, 0), 0.02)
				k.box(Vector3(4.42, 0.18, 0.26), Vector3(0, -2.26, 0), 0.02)
			if k.lod == 0:
				# 방열판 세로 열교환 핀 6개
				for i: int in range(6):
					var fx: float = lerpf(-1.85, 1.85, float(i) / 5.0)
					k.box(Vector3(0.06, 4.35, 0.24), Vector3(fx, 0, 0), 0.0)
			k.xf = keep

	# 4) 전면(-Z) 터빈 발전실 & 제어 벙커(8.2 x 3.4 x 4.2m)
	_hull(k, WHITE, 0.26)
	k.box(Vector3(8.2, 3.35, 4.2), Vector3(0.0, 2.05, -4.25), 0.12)
	k.livery(1, 0.36, 0.1, 0.2)
	k.box(Vector3(8.28, 0.34, 4.28), Vector3(0.0, 3.38, -4.25), 0.0)
	_airlock(k, Vector3(-2.65, 0.18, -6.25), 0.0, 0.85)

	if k.lod >= 2:
		return

	# ===== LOD 0 & LOD 1 세부 =====
	# 전면 제어실 움푹 들어간 창 2개 & 좌·우 측면 창
	_recessed_win(k, Vector3(0.45, 2.15, -6.38), 0.0, 1.85, 1.12, 0.24, true, 2)
	_recessed_win(k, Vector3(2.85, 2.15, -6.38), 0.0, 1.65, 1.12, 0.24, true, 1)
	_recessed_win(k, Vector3(4.12, 2.15, -4.25), -PI * 0.5, 1.85, 1.05, 0.24, true, 2)
	_recessed_win(k, Vector3(-4.12, 2.15, -4.25), PI * 0.5, 1.85, 1.05, 0.24, true, 2)

	# 원자로-방열판-터빈을 잇는 구리/강철 냉각수 고압 배관(수직 꺾임부 비틀림 방지를 위해 직관+엘보 분리)
	for s: float in [-1.0, 1.0]:
		k.paint(COPPER, 0.30, 0.86, 0.18)
		k.tube([Vector3(s * 2.45, 4.85, 1.65), Vector3(s * 4.05, 4.85, 1.65)], 0.20, 6)
		k.ball(0.22, Vector3(s * 4.05, 4.85, 1.65), 8 if k.lod == 0 else 6)
		k.tube([Vector3(s * 4.05, 4.85, 1.65), Vector3(s * 4.45, 2.45, 1.65)], 0.20, 6)
		k.paint(GREY, 0.38, 0.78, 0.22)
		k.tube([
			Vector3(s * 1.45, 3.45, -2.25),
			Vector3(s * 1.45, 4.15, -0.85),
			Vector3(s * 1.85, 4.15, 0.35),
		], 0.22, 6)

	# 후면 보조 냉각 탱크 2기 & 고압 변압기
	k.paint(OFF_WHITE, 0.38, 0.18, 0.25)
	for s: float in [-1.0, 1.0]:
		k.cyl(0.88, 3.4, Vector3(s * 2.45, 2.08, 5.85), "y", 12, 0.06)
	# 원자로 꼭대기 제어봉 구동 마스트 & 항공 장애등
	k.paint(GREY, 0.36, 0.78, 0.2)
	k.cyl(0.26, 2.1, rc + Vector3(0, 9.05, 0), "y", 8)
	_beacon(k, rc + Vector3(0, 10.10, 0), Color("#ff3b2a"), 0.55)
	_beacon(k, Vector3(3.45, 3.74, -5.65), Color("#ffb44a"), 0.65)

	# LOD 0 전용: 원자로 외벽 수직 방사선 차폐 리브 8개, 제어동 지붕 공조기 & 고압 애자
	if k.lod == 0:
		k.paint(GREY, 0.42, 0.68, 0.3)
		for i: int in range(8):
			var a: float = PI * 0.125 + TAU * float(i) / 8.0
			var keep: Transform3D = k.xf
			k.xf = k.xf * Transform3D(Basis(Vector3.UP, a), rc)
			k.box(Vector3(0.26, 4.2, 0.38), Vector3(0, 3.95, -2.92), 0.03)
			k.xf = keep
		# 제어동 옥상 변압기 & 애자 3기
		k.paint(DARK, 0.46, 0.62, 0.28)
		k.box(Vector3(2.8, 0.95, 1.8), Vector3(-1.45, 4.20, -4.15), 0.05)
		k.paint(Color("#c9cfd4"), 0.28, 0.2, 0.15)
		for ix: float in [-2.25, -1.45, -0.65]:
			k.cyl(0.14, 0.95, Vector3(ix, 5.10, -4.15), "y", 8)
		# 전면 방열판 하단 보강 트러스
		k.paint(ORANGE, 0.4, 0.08, 0.25)
		for s: float in [-1.0, 1.0]:
			k.box(Vector3(0.32, 0.18, 3.85), Vector3(s * 6.55, 0.50, 1.65), 0.02)


# 2-3. fuel_farm_a: 둥근 탱크 여섯 (2x3 배열 극저온 구형 추진제 탱크 6기 + 중앙 매니폴드 배관 랙 + 펌프실 + 벤트 스택)
static func _fuel_farm_a(k: MeshKit) -> void:
	# 1) 누출 방지 제방이 둘러진 기초 콘크리트 패드(15.6 x 15.2m)
	_concrete(k, PAD_GREY, 0.48)
	k.box(Vector3(15.6, 0.32, 15.2), Vector3(0, 0.16, 0), 0.05)
	# 둘레 방유턱(안전 제방)
	_concrete(k, OFF_WHITE, 0.42)
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(15.6, 0.32, 0.28), Vector3(0, 0.46, s * 7.45), 0.02)
		k.box(Vector3(0.28, 0.32, 14.8), Vector3(s * 7.65, 0.46, 0), 0.02)

	# 2) 둥근 극저온 탱크 정확히 6기(2행 x 3열: 앞줄 액체산소 청색 띠, 뒷줄 메탄/수소 주황·금박 띠)
	var xs: Array = [-4.45, 0.0, 4.45]
	var zs: Array = [-2.55, 3.35]
	var r: float = 1.72
	for row: int in range(2):
		for col: int in range(3):
			var tc := Vector3(xs[col], 2.55, zs[row])
			# 구형 본체 (LOD 0: 18각, LOD 1/2: 경량화)
			_hull(k, Color("#eef2f3") if row == 0 else Color("#e4e6e5"), 0.20)
			k.ball(r, tc, 18 if k.lod == 0 else (12 if k.lod == 1 else 10))
			if k.lod < 2:
				# 적도 색 띠 (앞줄 하늘색=액체산소, 뒷줄 주황색=추진제)
				k.paint(Color("#3a92cc") if row == 0 else ORANGE, 0.36, 0.12, 0.18)
				k.cyl(r + 0.04, 0.34, tc, "y", 16 if k.lod == 0 else 10)
			# 4족 지지 강철 다리(LOD 2는 받침 기둥 1개로 단순화)
			k.paint(GREY, 0.38, 0.72, 0.28)
			if k.lod == 0:
				for li: int in range(4):
					var la: float = PI * 0.25 + TAU * float(li) / 4.0
					var top_p: Vector3 = tc + Vector3(cos(la) * (r * 0.86), -0.32, sin(la) * (r * 0.86))
					var bot_p := Vector3(tc.x + cos(la) * (r * 0.96), 0.32, tc.z + sin(la) * (r * 0.96))
					k.tube([bot_p, top_p], 0.13, 6)
				# 다리 사이 X-가새 보강 & 상부 금박 밸브 돔
				for li: int in range(4):
					var a0: float = PI * 0.25 + TAU * float(li) / 4.0
					var a1: float = PI * 0.25 + TAU * float((li + 1) % 4) / 4.0
					k.tube([
						Vector3(tc.x + cos(a0) * (r * 0.92), 1.15, tc.z + sin(a0) * (r * 0.92)),
						Vector3(tc.x + cos(a1) * (r * 0.92), 1.15, tc.z + sin(a1) * (r * 0.92)),
					], 0.06, 4)
			elif k.lod == 1:
				for li: int in range(2):
					var la: float = PI * 0.25 + PI * float(li)
					k.box(Vector3(0.24, 2.2, 0.24), Vector3(tc.x + cos(la) * (r * 0.88), 1.42, tc.z + sin(la) * (r * 0.88)), 0.0)
			else:
				k.box(Vector3(1.6, 1.4, 1.6), Vector3(tc.x, 1.02, tc.z), 0.0)
			if k.lod == 0:
				# 탱크 꼭대기 압력 밸브 돔 & 금박 보온 칼라 & 다리 하단 받침 패드
				k.paint(FOIL, 0.24, 0.92, 0.12)
				k.cyl(0.55, 0.22, tc + Vector3(0, r + 0.05, 0), "y", 10)
				k.paint(GREY, 0.38, 0.75, 0.22)
				k.cyl(0.22, 0.48, tc + Vector3(0, r + 0.34, 0), "y", 8)
				_concrete(k, OFF_WHITE, 0.4)
				k.cyl(1.45, 0.14, Vector3(tc.x, 0.38, tc.z), "y", 10)

	# 3) 전면 펌프/계측 쉘터(x=-3.2, z=-5.85) & 기화기·벤트 플레어 스택(x=+5.4, z=-5.85)
	_hull(k, WHITE, 0.26)
	k.box(Vector3(4.6, 2.35, 2.15), Vector3(-3.45, 1.48, -5.85), 0.08)
	k.livery(1, 0.36, 0.1, 0.2)
	k.box(Vector3(4.66, 0.28, 2.20), Vector3(-3.45, 2.42, -5.85), 0.0)
	# 벤트 스택 타워(높이 7.6m)
	k.paint(GREY, 0.38, 0.74, 0.25)
	k.cyl(0.32, 6.8, Vector3(5.65, 3.72, -5.75), "y", 10)
	k.paint(ORANGE, 0.4, 0.1, 0.22)
	k.cyl(0.38, 0.65, Vector3(5.65, 6.15, -5.75), "y", 10)
	k.glow(Color("#ff9d3b"), 0.95, false)
	k.ball(0.18, Vector3(5.65, 7.25, -5.75), 8)

	if k.lod >= 2:
		return

	# ===== LOD 0 & LOD 1 세부 =====
	# 중앙 고가 매니폴드 배관 랙 (z=+0.40, 6개 탱크를 연결하는 핵심 배관교)
	k.paint(GREY, 0.4, 0.72, 0.26)
	for px: float in [-5.6, -2.2, 2.2, 5.6]:
		k.box(Vector3(0.18, 2.85, 0.18), Vector3(px, 1.75, 0.05), 0.0)
		k.box(Vector3(0.18, 2.85, 0.18), Vector3(px, 1.75, 0.75), 0.0)
		k.box(Vector3(0.20, 0.16, 0.95), Vector3(px, 3.10, 0.40), 0.0)
	# 주 수평 추진제 배관 3가닥(하늘색 산소관, 은색 공용관, 구리 연료관)
	var pipe_cols: Array = [Color("#3a92cc"), Color("#ced4d8"), COPPER]
	for pi: int in range(3):
		k.paint(pipe_cols[pi], 0.32, 0.75, 0.18)
		k.cyl(0.14, 12.2, Vector3(0.0, 3.30, 0.12 + float(pi) * 0.28), "x", 8)

	# 펌프실 움푹 들어간 제어창 & 출입문
	_recessed_win(k, Vector3(-2.35, 1.55, -6.96), 0.0, 1.65, 0.95, 0.20, true, 1)
	k.paint(ORANGE, 0.4, 0.08, 0.24)
	k.box(Vector3(1.05, 1.72, 0.12), Vector3(-4.65, 1.18, -6.94), 0.02)
	# 기화기 탱크(전면 중앙)
	k.paint(FOIL, 0.24, 0.92, 0.12)
	k.cyl(0.58, 2.8, Vector3(1.65, 1.15, -5.85), "x", 12, 0.05)

	# LOD 0 전용: 각 탱크 분기 배관, 탱크 적도 사다리/지지 가새, 야간 안전등
	if k.lod == 0:
		for col: int in range(3):
			var tx: float = xs[col]
			# 앞줄 탱크 연결 분기관
			k.paint(Color("#3a92cc"), 0.34, 0.72, 0.18)
			k.tube([
				Vector3(tx, 3.30, 0.12),
				Vector3(tx, 3.30, -1.25),
				Vector3(tx, 4.45, -2.55),
			], 0.10, 6)
			# 뒷줄 탱크 연결 분기관
			k.paint(COPPER, 0.32, 0.85, 0.18)
			k.tube([
				Vector3(tx, 3.30, 0.68),
				Vector3(tx, 3.30, 2.05),
				Vector3(tx, 4.45, 3.35),
			], 0.10, 6)
		# 배관랙에서 펌프실·벤트스택 연결관
		k.paint(Color("#ced4d8"), 0.32, 0.8, 0.18)
		k.tube([
			Vector3(-4.45, 3.30, 0.40),
			Vector3(-5.85, 3.30, 0.40),
			Vector3(-5.85, 2.25, -5.85),
			Vector3(-5.65, 2.25, -5.85),
		], 0.11, 6)
		k.tube([
			Vector3(4.45, 3.30, 0.40),
			Vector3(5.65, 3.30, 0.40),
			Vector3(5.65, 2.65, -5.75),
		], 0.11, 6)
		# 야간 안전 유도등 4개
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				k.glow(Color("#ffb44a"), 0.85, true)
				k.ball(0.11, Vector3(sx * 7.25, 0.72, sz * 7.05), 6)


# 대형 심우주 파라볼라 접시 안테나 도우미 (antenna_array_a 전용)
static func _deep_dish(k: MeshKit, base_p: Vector3, ped_h: float, r: float, yaw: float, tilt: float) -> void:
	# 콘크리트 기초 + 원통 페데스탈
	if k.lod < 2:
		_concrete(k, OFF_WHITE, 0.4)
		k.lathe([[0.0, r * 0.56], [0.45, r * 0.48]], base_p, "y", 12, 0.35)
		_hull(k, Color("#dce0e2"), 0.24)
		k.lathe([[0.45, r * 0.34], [ped_h, r * 0.26]], base_p, "y", 12, 0.4)
	else:
		_hull(k, Color("#dce0e2"), 0.24)
		k.cone(r * 0.48, r * 0.26, ped_h, base_p + Vector3(0, ped_h * 0.5, 0), "y", 9)
	# 방위 회전부 + 고각 요크 암
	var keep: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.UP, yaw), base_p + Vector3(0, ped_h, 0))
	if k.lod < 2:
		k.paint(GREY, 0.38, 0.74, 0.24)
		k.box(Vector3(r * 0.56, 0.55, r * 0.44), Vector3(0, 0.28, 0), 0.04)
		for s: float in [-1.0, 1.0]:
			k.box(Vector3(0.22, r * 0.45, 0.34), Vector3(s * r * 0.24, 0.65, 0), 0.03)
	# 틸트 접시 조립체
	k.xf = k.xf * Transform3D(Basis(Vector3.RIGHT, tilt), Vector3(0, 0.85, 0))
	# 후면 카운터웨이트 & 수신기 금박 하우징
	if k.lod < 2:
		k.paint(FOIL, 0.24, 0.92, 0.12)
		k.cyl(r * 0.26, r * 0.28, Vector3(0, -r * 0.12, 0), "y", 12, 0.03)
	# 파라볼라 반사판 본체
	_hull(k, Color("#eef1f0"), 0.16)
	if k.lod < 2:
		var dn: int = 24 if k.lod == 0 else 14
		k.lathe([
			[0.0, 0.10],
			[r * 0.09, r * 0.45],
			[r * 0.28, r * 0.82],
			[r * 0.40, r],
			[r * 0.45, r],
			[r * 0.33, r * 0.82],
			[r * 0.14, r * 0.45],
			[r * 0.06, 0.08],
		], Vector3.ZERO, "y", dn, 0.65, false)
	else:
		k.lathe([
			[0.0, 0.12],
			[r * 0.38, r],
			[r * 0.44, r],
			[r * 0.08, 0.10],
		], Vector3.ZERO, "y", 15, 0.65, false)
	# 중앙 피드 혼 + 3~4가닥 지지 삼각대
	if k.lod < 2:
		k.paint(GREY, 0.36, 0.78, 0.2)
		k.cyl(maxf(0.06, r * 0.04), r * 0.82, Vector3(0, r * 0.45, 0), "y", 6)
		k.paint(ORANGE, 0.38, 0.1, 0.2)
		k.cyl(maxf(0.14, r * 0.11), r * 0.22, Vector3(0, r * 0.88, 0), "y", 10, 0.02)
	if k.lod == 0:
		k.paint(GREY, 0.36, 0.78, 0.2)
		for i: int in range(4):
			var a: float = PI * 0.25 + PI * 0.5 * float(i)
			k.tube([
				Vector3(cos(a) * r * 0.76, r * 0.26, sin(a) * r * 0.76),
				Vector3(0, r * 0.85, 0),
			], maxf(0.032, r * 0.018), 4)
		# 반사판 뒷면 방사형 보강 갈비 8개
		for i: int in range(8):
			var a: float = TAU * float(i) / 8.0
			k.tube([
				Vector3(cos(a) * r * 0.24, -r * 0.04, sin(a) * r * 0.24),
				Vector3(cos(a) * r * 0.92, r * 0.34, sin(a) * r * 0.92),
			], maxf(0.038, r * 0.022), 4)
	k.xf = keep


# 2-4. antenna_array_a: 접시 셋 (크기와 조준 각도가 다른 심우주 파라볼라 접시 3기 + 텔레메트리 벙커 + 교정 마스트)
static func _antenna_array_a(k: MeshKit) -> void:
	# 1) 기초 콘크리트 패드(15.2 x 15.0m)
	_concrete(k, PAD_GREY, 0.45)
	k.box(Vector3(15.2, 0.34, 15.0), Vector3(0, 0.17, 0), 0.05)

	# 2) 파라볼라 접시 정확히 3기(대형 주 접시 1 + 중형 중계 접시 1 + 소형 추적 접시 1)
	_deep_dish(k, Vector3(-1.45, 0.34, 2.75), 3.65, 3.25, 0.55, 0.72)
	_deep_dish(k, Vector3(4.35, 0.34, -2.55), 2.55, 2.05, -0.75, 0.62)
	_deep_dish(k, Vector3(-4.65, 0.34, -2.85), 2.15, 1.75, 0.25, 0.42)

	# 3) 텔레메트리·신호 처리 제어 벙커(우측 후면 +X/+Z, 5.2 x 2.95 x 4.4m)
	var bc := Vector3(4.45, 0.34, 3.95)
	_hull(k, WHITE, 0.26)
	k.box(Vector3(5.2, 2.95, 4.4), bc + Vector3(0, 1.48, 0), 0.10)
	k.livery(1, 0.36, 0.1, 0.2)
	k.box(Vector3(5.26, 0.32, 4.46), bc + Vector3(0, 2.68, 0), 0.0)
	# 피뢰/교정 마스트 & 항공 장애등(높이 11.4m)
	k.paint(GREY, 0.38, 0.76, 0.22)
	k.cone(0.18, 0.06, 7.6, bc + Vector3(1.85, 6.75, 1.45), "y", 8)
	k.glow(Color("#ff3b2a"), 1.0, false)
	k.ball(0.16, bc + Vector3(1.85, 10.65, 1.45), 8)

	if k.lod >= 2:
		return

	# ===== LOD 0 & LOD 1 세부 =====
	# 벙커 전면/측면 움푹 들어간 관제 창 & 에어록 해치
	_recessed_win(k, bc + Vector3(0.0, 1.62, -2.24), 0.0, 2.45, 1.15, 0.24, true, 2)
	_recessed_win(k, bc + Vector3(2.64, 1.62, 0.0), -PI * 0.5, 1.85, 1.05, 0.24, true, 1)
	_airlock(k, bc + Vector3(-2.65, 0.0, 0.0), PI * 0.5, 0.76)

	# 벙커 지붕 냉각기, 소형 방열판 & 태양전지판
	_radiator_wing(k, bc + Vector3(-0.65, 2.95, 1.15), 2.4, 1.15, 0.0)
	_solar_panel(k, Vector3(-5.35, 0.34, 4.85), 2.8, 1.8, 0.50, 0.45, 1.1)

	# 각 접시 페데스탈을 제어 벙커로 잇는 동축 케이블 덕트
	k.paint(DARK, 0.5, 0.58, 0.32)
	k.tube([
		Vector3(-1.45, 0.52, 2.75),
		Vector3(1.85, 0.52, 3.65),
	], 0.16, 6)
	k.tube([
		Vector3(4.35, 0.52, -2.55),
		Vector3(4.35, 0.52, 1.85),
	], 0.14, 6)
	k.tube([
		Vector3(-4.65, 0.52, -2.85),
		Vector3(-1.45, 0.52, -1.45),
		Vector3(2.45, 0.52, 2.25),
	], 0.14, 6)

	# LOD 0 전용: 페데스탈 정비 사다리, 피뢰 마스트 가로 바, 야간 상태 비컨 & 볼라드
	if k.lod == 0:
		k.paint(GREY, 0.36, 0.76, 0.22)
		for my: float in [6.2, 8.2]:
			k.box(Vector3(1.15, 0.06, 0.06), bc + Vector3(1.85, my, 1.45), 0.0)
		# 대형 접시 페데스탈 측면 정비 사다리
		for ly: float in [0.9, 1.45, 2.0, 2.55, 3.1]:
			k.box(Vector3(0.48, 0.05, 0.08), Vector3(-1.45, ly, 3.72), 0.0)
		# 벙커 전면 신호 수신 상태등(청록/주황) & 패드 모서리 야간 유도등
		k.glow(Color("#5ce8ff"), 0.9, false)
		k.box(Vector3(0.65, 0.12, 0.10), bc + Vector3(0.0, 2.48, -2.24), 0.0)
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				k.paint(DARK, 0.45, 0.6, 0.25)
				k.cyl(0.09, 0.65, Vector3(sx * 7.05, 0.66, sz * 6.95), "y", 6)
				k.glow(Color("#ffd68a"), 0.82, true)
				k.ball(0.10, Vector3(sx * 7.05, 1.04, sz * 6.95), 6)


# 2-5. printer_a: 집을 찍는 큰 팔 (다관절 3D 건축 로봇 팔 + 인쇄 중인 적층 월면토 돔 벽체 + 원료 사일로 + 관제실)
static func _printer_a(k: MeshKit) -> void:
	# 1) 기초 작업 패드(15.4 x 15.0m)
	_concrete(k, PAD_GREY, 0.48)
	k.box(Vector3(15.4, 0.32, 15.0), Vector3(0, 0.16, 0), 0.05)

	# 2) 현재 3D 프린팅으로 찍고 있는 반완성 적층 월면토 돔 벽체(좌측 전면 x=-2.45, z=-1.35)
	var hc := Vector3(-2.45, 0.32, -1.35)
	_concrete(k, Color("#8f8a82"), 0.45)
	k.cyl(3.65, 0.16, hc + Vector3(0, 0.08, 0), "y", 18)
	# 적층 인쇄 결이 살아있는 월면토 돔 외벽(반만 쌓인 상태 y=0.16..3.35m)
	_regolith(k, Color("#9a8f82"), 0.46)
	var layers: int = 9 if k.lod == 0 else (5 if k.lod == 1 else 3)
	var prof: Array = []
	for i: int in range(layers * 2 + 1):
		var t: float = float(i) / float(layers * 2)
		var y: float = 0.16 + t * 3.10
		var r_base: float = 3.35 - t * t * 0.65
		var ridge: float = 0.09 if (i % 2 == 1 and k.lod == 0) else 0.0
		prof.append([y, r_base + ridge])
	k.lathe(prof, hc, "y", 20 if k.lod < 2 else 10, 0.45, false)
	# 안쪽 속 빈 돔 내벽 마감(LOD 0: 정밀 내벽+테두리, LOD 1/2: 외벽 중심 경량화)
	if k.lod == 0:
		_concrete(k, Color("#736c63"), 0.5)
		k.lathe([[0.16, 2.85], [3.26, 2.25]], hc, "y", 18, 0.45, false, true)
		# 인쇄 벽체 윗면 테두리 링(막 쌓아 올린 따끈한 노즐 궤적)
		k.lathe([[3.24, 2.25], [3.34, 2.50], [3.24, 2.75]], hc, "y", 18, 0.4, false)
	# 미완성 돔 앞쪽 아치 출입구 프레임
	k.paint(GREY, 0.42, 0.68, 0.3)
	k.box(Vector3(1.65, 2.25, 0.65), hc + Vector3(0, 1.25, -3.15), 0.04)
	k.paint(DARK, 0.6, 0.4, 0.4)
	k.box(Vector3(1.25, 1.95, 0.72), hc + Vector3(0, 1.12, -3.15), 0.0)

	# 3) 대형 다관절 3D 프린터 로봇 팔(우측 후면 선회대 x=+3.45, z=+1.85 → 반완성 돔 상단으로 뻗음)
	var base_p := Vector3(3.45, 0.32, 1.85)
	_concrete(k, OFF_WHITE, 0.42)
	k.lathe([[0.0, 2.35], [0.65, 2.15]], base_p, "y", 12, 0.35)
	k.paint(DARK, 0.46, 0.64, 0.3)
	k.cyl(1.45, 0.55, base_p + Vector3(0, 0.92, 0), "y", 14)
	# 선회 터렛 본체(중장비 주황색 + 회사 색 띠)
	var tur_yaw: float = atan2(-base_p.x + hc.x, -base_p.z + hc.z)
	var keep: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.UP, tur_yaw), base_p + Vector3(0, 1.20, 0))
	k.paint(ORANGE, 0.38, 0.12, 0.28)
	k.box(Vector3(2.25, 1.65, 3.15), Vector3(0, 0.82, -0.35), 0.10)
	k.livery(1, 0.36, 0.12, 0.2)
	k.box(Vector3(2.32, 0.32, 2.15), Vector3(0, 1.35, -0.25), 0.0)
	# 후면 카운터웨이트
	k.paint(DARK, 0.5, 0.58, 0.35)
	k.box(Vector3(2.05, 1.25, 1.15), Vector3(0, 0.72, -1.95), 0.06)

	# 1단 하부 주 붐 암(터렛 → 높이 7.8m 전방 관절)
	var j0 := Vector3(0, 1.25, 0.55)
	var j1 := Vector3(0, 6.85, 2.65)
	var j2 := Vector3(0, 5.15, 6.65)
	var noz := Vector3(0, 2.35, 6.65)
	k.paint(ORANGE, 0.38, 0.14, 0.28)
	k.tube([j0, j1], 0.42, 8)
	# 2단 상부 암(관절 → 인쇄 돔 꼭대기 위 프린트 헤드)
	k.paint(Color("#e2a628"), 0.36, 0.18, 0.25)
	k.tube([j1, j2], 0.30, 8)
	# 관절 힌지 드럼 2기
	k.paint(DARK, 0.45, 0.68, 0.28)
	k.cyl(0.55, 1.15, j0, "x", 12)
	k.cyl(0.46, 0.98, j1, "x", 12)
	k.cyl(0.36, 0.78, j2, "x", 10)
	# 수직 프린트 헤드 캐리지 & 발광 레이저 소결 노즐(돔 벽체 바로 위에 위치)
	k.paint(GREY, 0.36, 0.78, 0.22)
	k.cyl(0.24, 2.45, (j2 + noz) * 0.5, "y", 10)
	k.cone(0.32, 0.12, 0.62, noz + Vector3(0, -0.08, 0), "y", 10)
	k.glow(Color("#ff9838"), 1.0, false)
	k.ball(0.16, noz + Vector3(0, -0.42, 0), 8)

	if k.lod == 0:
		# 유압 실린더 2기 & 월면토 슬러리 공급 호스
		k.paint(GREY, 0.32, 0.85, 0.18)
		k.tube([Vector3(0.42, 1.05, 1.25), Vector3(0.42, 4.45, 1.95)], 0.10, 6)
		k.tube([Vector3(-0.42, 1.05, 1.25), Vector3(-0.42, 4.45, 1.95)], 0.10, 6)
		k.tube([Vector3(0.0, 5.95, 2.15), Vector3(0.0, 6.45, 4.55)], 0.09, 6)
		k.paint(DARK, 0.75, 0.1, 0.45)
		k.tube([
			Vector3(0.55, 1.45, 0.25),
			Vector3(0.55, 7.25, 2.45),
			Vector3(0.45, 5.65, 6.45),
			Vector3(0.22, 3.65, 6.65),
		], 0.11, 6)
	k.xf = keep

	# 4) 월면토 원료 사일로 & 결합제 탱크(우측 전면 x=+4.65, z=-4.25)
	_hull(k, OFF_WHITE, 0.32)
	k.lathe([[0.85, 0.45], [2.25, 1.55], [5.85, 1.55], [6.55, 0.65]], Vector3(4.65, 0.32, -4.25), "y", 14, 0.45)
	k.paint(GREY, 0.4, 0.72, 0.28)
	for li: int in range(4 if k.lod < 2 else 2):
		var a: float = PI * 0.25 + TAU * float(li) / float(4 if k.lod < 2 else 2)
		k.cyl(0.11, 2.3, Vector3(4.65 + cos(a) * 1.35, 1.45, -4.25 + sin(a) * 1.35), "y", 6)

	# 5) 현장 관제실(좌측 후면 x=-4.15, z=+4.65 — 에어록 포함 15.6m 이내 안착)
	_hull(k, WHITE, 0.26)
	k.box(Vector3(4.2, 2.85, 3.4), Vector3(-4.15, 1.74, 4.65), 0.10)
	k.livery(1, 0.36, 0.1, 0.2)
	k.box(Vector3(4.26, 0.28, 3.46), Vector3(-4.15, 2.86, 4.65), 0.0)

	if k.lod >= 2:
		return

	# ===== LOD 0 & LOD 1 세부 =====
	# 관제실 움푹 들어간 창 2개
	_recessed_win(k, Vector3(-4.65, 1.82, 2.91), 0.0, 1.95, 1.12, 0.22, true, 2)
	_recessed_win(k, Vector3(-2.01, 1.82, 4.65), -PI * 0.5, 1.65, 1.05, 0.22, true, 1)
	# 사일로 → 로봇팔 원료 공급 스크류 컨베이어 관 & 경고 비컨
	k.paint(GREY, 0.38, 0.76, 0.25)
	k.tube([Vector3(4.65, 1.45, -4.25), Vector3(3.65, 2.15, 0.85)], 0.24, 8)
	_beacon(k, Vector3(4.65, 6.88, -4.25), Color("#ffb44a"), 0.55)
	_beacon(k, Vector3(-4.15, 3.18, 4.65), Color("#ff3b2a"), 0.65)

	if k.lod == 0:
		# 관제실 후면 에어록(16m 부지 안쪽에 깔끔히 수납)
		_airlock(k, Vector3(-4.15, 0.16, 6.45), PI, 0.72)
		# 금박 결합제 탱크 & 작업 투광등 마스트 2기
		k.paint(FOIL, 0.24, 0.92, 0.12)
		k.cyl(0.65, 2.85, Vector3(2.25, 1.75, -5.25), "y", 12, 0.05)
		for fx: float in [-6.45, 6.45]:
			k.paint(GREY, 0.38, 0.72, 0.24)
			k.cyl(0.09, 5.4, Vector3(fx, 3.0, -5.95), "y", 6)
			k.glow(Color("#fff4d2"), 0.95, true)
			k.box(Vector3(0.72, 0.28, 0.18), Vector3(fx, 5.65, -5.85), 0.0)
		# 관제실 위 태양전지판, 사일로 사다리·상단 난간·집진 파이프, 경계 말뚝
		_solar_panel(k, Vector3(-4.15, 3.18, 4.85), 2.6, 1.5, 0.45, 0.0, 0.65)
		_ring_railing(k, Vector3(4.65, 0.32, -4.25), 1.45, 5.95, 0.72, 10)
		k.paint(GREY, 0.38, 0.74, 0.24)
		for ly: float in [2.6, 3.2, 3.8, 4.4, 5.0, 5.6]:
			k.box(Vector3(0.45, 0.05, 0.08), Vector3(4.65, ly, -5.88), 0.0)
		k.tube([
			Vector3(2.25, 3.15, -5.25),
			Vector3(2.85, 3.45, -4.85),
			Vector3(3.35, 3.45, -4.25),
		], 0.10, 6)
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				k.paint(ORANGE, 0.4, 0.08, 0.24)
				k.cyl(0.09, 0.72, Vector3(sx * 7.15, 0.68, sz * 6.95), "y", 6)


# 2-6. rover_garage_a: 탐사차 차고 (쌍둥이 대형 방진 셔터 아치 격납고 + 측면 정비실 + 충전대 + 예비 바퀴 랙)
static func _rover_garage_a(k: MeshKit) -> void:
	# 1) 기초 콘크리트 에이프런(15.4 x 15.0m)
	_concrete(k, PAD_GREY, 0.46)
	k.box(Vector3(15.4, 0.32, 15.0), Vector3(0, 0.16, 0), 0.05)

	# 2) 주 아치형 탐사차 격납고(x=-1.65, 폭 10.6m x 깊이 10.4m x 높이 6.1m)
	var gx: float = -1.65
	var arch_st: int = 10 if k.lod == 0 else (6 if k.lod == 1 else 5)
	k.at(Vector3(gx, 0.0, 0.65))
	_hull(k, WHITE, 0.26)
	k.extrude(MeshKit.arch_profile(10.6, 0.32, 3.35, 6.05, arch_st), -5.05, 5.05, 0.55)
	# 앞·뒤 박공 테두리 캡
	_concrete(k, OFF_WHITE, 0.36)
	k.extrude(MeshKit.arch_profile(10.9, 0.32, 3.42, 6.18, arch_st), -5.22, -4.92, 0.45)
	if k.lod < 2:
		k.extrude(MeshKit.arch_profile(10.9, 0.32, 3.42, 6.18, arch_st), 4.92, 5.22, 0.45)
	k.home()
	# 회사 색 정면 파사드 띠
	k.livery(1, 0.36, 0.1, 0.2)
	k.box(Vector3(10.2, 0.38, 0.12), Vector3(gx, 4.15, -4.58), 0.0)

	# 3) 쌍둥이 대형 탐사차 방진 셔터 베이 문 (좌·우 2베이, 깊이 0.28m 안으로 들어감)
	for dx: float in [-2.35, 2.35]:
		var bx: float = gx + dx
		k.paint(DARK, 0.46, 0.58, 0.3)
		k.box(Vector3(4.10, 0.20, 0.32), Vector3(bx, 3.45, -4.56), 0.02)
		k.box(Vector3(0.22, 3.15, 0.32), Vector3(bx - 1.94, 1.88, -4.56), 0.02)
		k.box(Vector3(0.22, 3.15, 0.32), Vector3(bx + 1.94, 1.88, -4.56), 0.02)
		k.paint(GREY, 0.42, 0.65, 0.26)
		k.box(Vector3(3.66, 3.05, 0.10), Vector3(bx, 1.85, -4.50), 0.0)
		if k.lod == 0:
			# 셔터 가로 주름살
			k.paint(DARK, 0.48, 0.58, 0.25)
			for sy: float in [0.95, 1.55, 2.15, 2.75]:
				k.box(Vector3(3.62, 0.05, 0.06), Vector3(bx, sy, -4.56), 0.0)

	# 4) 우측(+X) 여압 정비 워크숍 & 부품 관리동(3.8 x 3.65 x 9.6m)
	_hull(k, Color("#e2e5e6"), 0.24)
	k.box(Vector3(3.8, 3.55, 9.6), Vector3(5.35, 2.08, 0.65), 0.10)
	_concrete(k, OFF_WHITE, 0.34)
	k.box(Vector3(4.0, 0.28, 9.85), Vector3(5.35, 3.92, 0.65), 0.04)
	_airlock(k, Vector3(5.35, 0.16, -4.65), 0.0, 0.85)

	if k.lod >= 2:
		return

	# ===== LOD 0 & LOD 1 세부 =====
	# 격납고 외부 아치 보강 늑골 (LOD 0: 5개, LOD 1: 2개)
	k.paint(GREY, 0.4, 0.68, 0.26)
	var rib_n: int = 5 if k.lod == 0 else 2
	k.at(Vector3(gx, 0.0, 0.65))
	for j: int in range(rib_n):
		var rz: float = lerpf(-3.6, 3.6, float(j) / float(maxi(1, rib_n - 1)))
		k.extrude(MeshKit.arch_profile(10.88, 0.32, 3.40, 6.16, 8), rz - 0.10, rz + 0.10, 0.45)
	k.home()

	# 정비동 측면/후면 움푹 들어간 창 & 격납고 후면 창
	for z: float in [-1.85, 1.05, 3.65]:
		_recessed_win(k, Vector3(7.28, 2.15, z), -PI * 0.5, 1.85, 1.15, 0.24, true, 2)
	_recessed_win(k, Vector3(5.35, 2.15, 5.48), PI, 1.95, 1.15, 0.24, true, 2)
	_recessed_win(k, Vector3(gx - 2.2, 2.45, 5.90), PI, 2.45, 1.25, 0.24, true, 2)
	_recessed_win(k, Vector3(gx + 2.2, 2.45, 5.90), PI, 2.45, 1.25, 0.24, true, 2)

	# 오른쪽 베이 위로 돌출된 주황색 정비 호이스트 크레인 빔
	k.paint(ORANGE, 0.38, 0.12, 0.25)
	k.box(Vector3(0.32, 0.34, 2.35), Vector3(gx + 2.35, 3.72, -5.25), 0.02)
	k.paint(DARK, 0.45, 0.65, 0.28)
	k.box(Vector3(0.68, 0.42, 0.68), Vector3(gx + 2.35, 3.42, -5.95), 0.03)

	# 전면 야드: 고전압 탐사차 충전대 & 예비 대형 타이어 랙(차고 용도가 한눈에 읽힘!)
	var chg := Vector3(-5.85, 0.32, -6.05)
	_hull(k, WHITE, 0.26)
	k.box(Vector3(1.15, 1.85, 0.72), chg + Vector3(0, 0.92, 0), 0.05)
	k.glow(Color("#48dcff"), 0.95, false)
	k.box(Vector3(0.75, 0.22, 0.08), chg + Vector3(0, 1.52, -0.38), 0.0)
	# 예비 탐사차 타이어 3짝(고무 재질 + 금속 휠 허브)
	for ti: int in range(3):
		var tp := Vector3(-6.45, 0.88, -1.65 + float(ti) * 1.15)
		k.rubber()
		k.cyl(0.56, 0.46, tp, "x", 14, 0.05)
		k.paint(GREY, 0.38, 0.74, 0.24)
		k.cyl(0.28, 0.50, tp, "x", 10)

	# 지붕 설비: 태양전지판 2기, 방열판, 환기 팬, 항공/작업 비컨
	_solar_panel(k, Vector3(5.35, 4.08, -1.45), 2.8, 1.8, 0.46, 0.0, 0.68)
	_solar_panel(k, Vector3(5.35, 4.08, 2.85), 2.8, 1.8, 0.46, 0.0, 0.68)
	_radiator_wing(k, Vector3(gx, 6.18, 2.15), 3.6, 1.35, 0.0)
	_beacon(k, Vector3(gx, 6.18, -3.55), Color("#ffb44a"), 0.65)

	# LOD 0 전용: 진입 유도선, 베이 상단 투광등, 금박 압축가스 탱크, 타이어 랙 프레임
	if k.lod == 0:
		k.paint(ORANGE, 0.62, 0.0, 0.25)
		for dx: float in [-2.35, 2.35]:
			k.box(Vector3(0.22, 0.04, 2.65), Vector3(gx + dx - 1.55, 0.34, -5.95), 0.0)
			k.box(Vector3(0.22, 0.04, 2.65), Vector3(gx + dx + 1.55, 0.34, -5.95), 0.0)
			k.glow(Color("#fff2cf"), 0.92, true)
			k.box(Vector3(2.4, 0.14, 0.16), Vector3(gx + dx, 3.72, -4.74), 0.0)
		k.paint(FOIL, 0.24, 0.92, 0.12)
		k.cyl(0.45, 2.35, Vector3(-6.45, 1.48, 3.45), "y", 12, 0.04)
		k.cyl(0.45, 2.35, Vector3(-6.45, 1.48, 4.45), "y", 12, 0.04)
		k.paint(GREY, 0.38, 0.72, 0.25)
		k.box(Vector3(0.75, 0.14, 3.65), Vector3(-6.45, 0.39, -0.50), 0.0)


# 2-7. mass_driver_a: 길이 32m 발사 레일 (길이 정확히 32.0m, 경사 전자기 가속 코일 10단 + 커패시터 뱅크 + 장전 벙커)
static func _mass_driver_a(k: MeshKit) -> void:
	# 1) 길이 32.0m 콘크리트 기초 베드(폭 11.4m, 길이 32.0m: z=-16.0..+16.0)
	_concrete(k, PAD_GREY, 0.48)
	k.box(Vector3(11.4, 0.34, 32.0), Vector3(0, 0.17, 0.0), 0.05)

	# 발사 레일 경사 정의: 후미 장전부(z=+15.4, y=1.85) → 전방 발사구(z=-15.8, y=8.65)
	var z_breech: float = 15.4
	var z_muzzle: float = -15.8
	var y_breech: float = 1.85
	var y_muzzle: float = 8.65
	var slope_len: float = Vector2(z_breech - z_muzzle, y_muzzle - y_breech).length()
	var pitch: float = atan2(y_muzzle - y_breech, z_breech - z_muzzle)
	var rail_mid := Vector3(0.0, (y_breech + y_muzzle) * 0.5, (z_breech + z_muzzle) * 0.5)

	# 2) 경사 전자기 가속 척추 빔 & 쌍둥이 자기부상 레일(전체 32m 관통)
	var keep: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.RIGHT, pitch), rail_mid)
	# 중앙 구조 거더
	k.paint(DARK, 0.46, 0.65, 0.32)
	k.box(Vector3(1.65, 0.72, slope_len), Vector3(0, -0.58, 0), 0.04)
	# 좌·우 브러시드 스틸 자기부상 가이드 레일
	k.paint(Color("#c4cbd0"), 0.24, 0.92, 0.14)
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(0.24, 0.28, slope_len), Vector3(s * 0.98, 0.0, 0), 0.02)
	# 중앙 선형모터 리니어 스테이터 띠
	k.paint(COPPER, 0.30, 0.88, 0.16)
	k.box(Vector3(0.55, 0.12, slope_len - 0.6), Vector3(0, -0.16, 0), 0.0)

	# 전자기 유도 가속 코일 링 (LOD 0: 10단, LOD 1: 5단, LOD 2: 3단)
	var coil_n: int = 10 if k.lod == 0 else (5 if k.lod == 1 else 3)
	for ci: int in range(coil_n):
		var cz: float = lerpf(-slope_len * 0.46, slope_len * 0.46, float(ci) / float(coil_n - 1))
		# 외곽 강철 요크 링
		k.paint(GREY, 0.38, 0.74, 0.24)
		k.box(Vector3(3.15, 0.42, 0.72), Vector3(0, 1.55, cz), 0.03)
		k.box(Vector3(3.15, 0.42, 0.72), Vector3(0, -0.95, cz), 0.03)
		for s: float in [-1.0, 1.0]:
			k.box(Vector3(0.46, 2.55, 0.72), Vector3(s * 1.48, 0.30, cz), 0.03)
		if k.lod < 2:
			# 구리 권선 코일 칼라 & 청록빛 전자기 충전 표시등
			k.paint(COPPER, 0.28, 0.90, 0.15)
			for s: float in [-1.0, 1.0]:
				k.box(Vector3(0.56, 1.55, 0.44), Vector3(s * 1.48, 0.30, cz), 0.02)
			k.glow(Color("#48dcff"), 0.95, false)
			k.box(Vector3(1.85, 0.12, 0.18), Vector3(0, 1.78, cz), 0.0)

	# 레일 위 대기 중인 발사 페이로드 캡슐/슬레드(후미 측 z=+9.5m 지점)
	var sled_z: float = slope_len * 0.30
	_hull(k, WHITE, 0.18)
	k.lathe([
		[-2.2, 0.35], [-1.2, 0.72], [1.4, 0.72], [2.1, 0.45],
	], Vector3(0, 0.58, sled_z), "z", 14, 0.5)
	k.livery(1, 0.34, 0.12, 0.18)
	k.cyl(0.75, 0.65, Vector3(0, 0.58, sled_z + 0.2), "z", 14)
	k.xf = keep

	# 3) 경사 레일을 받치는 7개 철골/콘크리트 A프레임 교각
	var pier_n: int = 7 if k.lod < 2 else 4
	for pi: int in range(pier_n):
		var t: float = float(pi) / float(pier_n - 1)
		var pz: float = lerpf(z_muzzle + 0.9, z_breech - 1.2, t)
		var py: float = lerpf(y_muzzle, y_breech, t) - 0.75
		if py < 0.45:
			continue
		_concrete(k, OFF_WHITE, 0.40)
		k.box(Vector3(3.8, 0.55, 1.15), Vector3(0, 0.58, pz), 0.04)
		k.paint(GREY, 0.40, 0.72, 0.26)
		for s: float in [-1.0, 1.0]:
			k.tube([Vector3(s * 1.48, 0.72, pz), Vector3(s * 0.85, py, pz)], 0.20, 6)
		if k.lod == 0 and py > 2.8:
			# 교각 중간 수평 보강보
			k.box(Vector3(2.4, 0.22, 0.26), Vector3(0, py * 0.52, pz), 0.0)

	# 4) 양옆 고전압 커패시터 뱅크(전력 축전 캐비닛) & 후미 장전/관제 벙커
	for s: float in [-1.0, 1.0]:
		var bank_n: int = 4 if k.lod < 2 else 2
		for bi: int in range(bank_n):
			var bz: float = lerpf(-8.5, 6.5, float(bi) / float(maxi(1, bank_n - 1)))
			_hull(k, OFF_WHITE, 0.30)
			k.box(Vector3(1.85, 2.25, 3.15), Vector3(s * 4.25, 1.45, bz), 0.06)
			if k.lod < 2:
				k.paint(FOIL, 0.24, 0.92, 0.14)
				k.cyl(0.32, 1.75, Vector3(s * 4.25, 2.75, bz - 0.75), "y", 8)
				k.cyl(0.32, 1.75, Vector3(s * 4.25, 2.75, bz + 0.75), "y", 8)
	# 후미 우측 관제/장전실(x=+3.85, z=+12.8)
	_hull(k, WHITE, 0.26)
	k.box(Vector3(3.4, 2.85, 5.2), Vector3(3.85, 1.75, 12.85), 0.10)
	k.livery(1, 0.36, 0.1, 0.2)
	k.box(Vector3(3.46, 0.28, 5.26), Vector3(3.85, 2.88, 12.85), 0.0)

	if k.lod >= 2:
		return

	# ===== LOD 0 & LOD 1 세부 =====
	# 관제실 움푹 들어간 창 & 측면 에어록(전체 길이 32.00m 엄수)
	_recessed_win(k, Vector3(2.12, 1.85, 12.85), PI * 0.5, 2.45, 1.12, 0.22, true, 2)
	_recessed_win(k, Vector3(3.85, 1.85, 10.22), 0.0, 1.85, 1.05, 0.22, true, 1)
	_airlock(k, Vector3(5.45, 0.16, 12.85), -PI * 0.5, 0.72)
	# 좌측 후미 방열판 2기
	_radiator_wing(k, Vector3(-4.15, 0.34, 12.45), 3.6, 2.4, PI * 0.5)
	# 발사구 첫 번째 코일 상단에 단단히 앉힌 항공 장애등 2개
	_beacon(k, Vector3(-1.35, y_muzzle + 1.15, z_muzzle + 1.25), Color("#ff3b2a"), 0.72)
	_beacon(k, Vector3(1.35, y_muzzle + 1.15, z_muzzle + 1.25), Color("#ff3b2a"), 0.72)

	# LOD 0 전용: 커패시터 → 코일 고전압 구리 버스바 & 패드 양옆 야간 유도등
	if k.lod == 0:
		k.paint(COPPER, 0.30, 0.88, 0.16)
		for s: float in [-1.0, 1.0]:
			for bi: int in range(4):
				var bz: float = lerpf(-8.5, 6.5, float(bi) / 3.0)
				var py: float = lerpf(y_muzzle, y_breech, (bz - z_muzzle) / (z_breech - z_muzzle))
				k.tube([
					Vector3(s * 3.35, 1.85, bz),
					Vector3(s * 2.25, 1.85, bz),
					Vector3(s * 1.55, py, bz),
				], 0.095, 5)
		for iz: int in range(7):
			var lz: float = lerpf(-14.5, 14.5, float(iz) / 6.0)
			for s: float in [-1.0, 1.0]:
				k.glow(Color("#48dcff") if iz < 5 else Color("#ffb44a"), 0.85, true)
				k.ball(0.11, Vector3(s * 5.45, 0.62, lz), 6)


# 2-8. launch_tower_a: 발사대와 로켓 50m (화염 트렌치 발사대 + 철골 엄빌리컬 서비스 타워 + 다단 중형 우주 로켓 50.0m)
static func _launch_tower_a(k: MeshKit) -> void:
	# 1) 중량 콘크리트 발사대 기단 & 화염 편향 트렌치(15.6 x 15.6m, 높이 3.2m)
	_concrete(k, PAD_GREY, 0.48)
	k.box(Vector3(15.6, 0.48, 15.6), Vector3(0, 0.24, 0), 0.05)
	# 발사 테이블 좌·우 콘크리트 방폭벽(중앙 화염 트렌치 통로 확보)
	_concrete(k, OFF_WHITE, 0.42)
	k.box(Vector3(3.4, 2.75, 11.2), Vector3(-5.55, 1.85, 0.0), 0.08)
	k.box(Vector3(5.6, 2.75, 11.2), Vector3(4.25, 1.85, 0.0), 0.08)
	# 화염 편향기 경사 쐐기(로켓 노즐 바로 아래)
	k.paint(DARK, 0.56, 0.52, 0.48)
	k.extrude([
		Vector2(-3.65, 0.45), Vector2(1.25, 0.45),
		Vector2(0.85, 2.25), Vector2(-3.25, 2.25),
	], -2.65, 2.65, 0.35, [
		[-2.65, 1.0, 0.22, 0.35],
		[0.0, 1.0, 1.0, 0.0],
		[2.65, 1.0, 0.22, 0.35],
	])
	# 발사 링 테이블 상판(y=3.1..3.7m)
	k.paint(GREY, 0.42, 0.70, 0.32)
	k.box(Vector3(6.8, 0.55, 6.8), Vector3(-1.65, 3.35, 0.0), 0.05)

	# 2) 다단 중형 우주 로켓 본체(중심 x=-1.65, z=0.0, 꼭대기 정확히 y=50.00m!)
	var rx: float = -1.65
	var rc := Vector3(rx, 0.0, 0.0)
	var rn: int = 20 if k.lod < 2 else 12
	# 1단 코어(y=5.0..26.4m, 반지름 1.92m)
	_hull(k, WHITE, 0.18)
	k.lathe([[5.0, 1.95], [26.4, 1.92]], rc, "y", rn, 0.4)
	# 1단 하부 방열 스커트 & 어두운 인터스테이지 링(겹침 없이 깔끔히 이어짐)
	k.paint(DARK, 0.46, 0.62, 0.3)
	k.lathe([[4.3, 2.02], [5.0, 1.96]], rc, "y", rn, 0.35)
	k.lathe([[26.4, 1.94], [28.5, 1.90]], rc, "y", rn, 0.35)
	if k.lod < 2:
		# 1단 회사 주색 식별 띠
		k.livery(1, 0.34, 0.12, 0.18)
		k.lathe([[19.5, 1.97], [21.6, 1.97]], rc, "y", rn, 0.3, false)
	# 2단 추진체(y=28.5..38.6m) + 금박 단분리 칼라
	_hull(k, Color("#e8ecec"), 0.16)
	k.lathe([[28.5, 1.88], [38.6, 1.86]], rc, "y", rn, 0.4)
	if k.lod < 2:
		k.paint(FOIL, 0.22, 0.94, 0.10)
		k.lathe([[34.2, 1.91], [35.4, 1.91]], rc, "y", rn, 0.3, false)
		k.livery(2, 0.36, 0.12, 0.18)
		k.lathe([[37.2, 1.90], [38.4, 1.90]], rc, "y", rn, 0.3, false)
	# 유선형 페이로드 페어링(y=38.6..47.4m, 반지름 2.18m 오자이브 곡선)
	_hull(k, WHITE, 0.14)
	k.lathe([
		[38.6, 1.88],
		[39.6, 2.18],
		[42.8, 2.18],
		[45.0, 1.72],
		[46.5, 0.92],
		[47.4, 0.24],
	], rc, "y", rn, 0.65)
	# 비상 탈출 타워/첨탑(y=47.4..50.00m → 정확히 50.00m 달성!)
	k.paint(ORANGE, 0.38, 0.10, 0.18)
	k.cone(0.24, 0.08, 2.60, rc + Vector3(0, 48.70, 0), "y", 10)

	# 좌·우 보조 고체/액체 부스터 2기(z=-2.85, +2.85)
	for s: float in [-1.0, 1.0]:
		var bp := Vector3(rx, 0.0, s * 2.88)
		_hull(k, Color("#e4e7e8"), 0.20)
		k.lathe([
			[4.4, 0.92],
			[22.4, 0.90],
			[24.2, 0.62],
			[25.6, 0.12],
		], bp, "y", 14 if k.lod < 2 else 9, 0.55)
		if k.lod < 2:
			k.paint(ORANGE, 0.38, 0.10, 0.20)
			k.lathe([[20.8, 0.93], [22.1, 0.93]], bp, "y", 14, 0.3, false)
			# 코어-부스터 결합 스트럿
			k.paint(GREY, 0.38, 0.75, 0.25)
			k.box(Vector3(0.45, 0.45, 1.15), Vector3(rx, 7.2, s * 2.15), 0.02)
			k.box(Vector3(0.45, 0.45, 1.15), Vector3(rx, 20.5, s * 2.15), 0.02)

	# 3) 철골 엄빌리컬 서비스 타워(우측 x=+4.35, z=0.0, 높이 44.8m + 피뢰침 48.2m)
	var tx: float = 4.35
	var tw: float = 1.45
	# 타워 4개 주 수직 철골 기둥(y=3.2..44.6m)
	k.paint(Color("#a83c2a") if false else GREY, 0.40, 0.74, 0.28)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			k.box(Vector3(0.32, 41.4, 0.32), Vector3(tx + sx * tw, 23.9, sz * tw), 0.0)
	# 서비스 타워 수평 작업 층판(LOD 0/1: 7단, LOD 2: 3단)
	var decks: Array = [8.5, 14.5, 20.5, 26.5, 32.5, 38.5, 44.5] if k.lod < 2 else [16.0, 30.0, 44.5]
	k.paint(DARK, 0.48, 0.62, 0.32)
	for dy: float in decks:
		k.box(Vector3(tw * 2.35, 0.36, tw * 2.35), Vector3(tx, dy, 0.0), 0.02)
	# 로켓으로 뻗은 3개 엄빌리컬 스윙 암(하부 연료암, 중부 2단암, 상부 승무원 탑승 브리지)
	k.paint(ORANGE, 0.38, 0.12, 0.24)
	k.box(Vector3(3.45, 0.65, 0.72), Vector3(1.85, 14.8, 0.0), 0.03)
	k.box(Vector3(3.45, 0.65, 0.72), Vector3(1.85, 28.5, 0.0), 0.03)
	# 승무원 탑승용 밀폐 화이트 액세스 암(y=39.2m)
	_hull(k, WHITE, 0.22)
	k.box(Vector3(3.85, 1.85, 1.35), Vector3(1.95, 39.4, 0.0), 0.06)
	# 타워 꼭대기 해머헤드 크레인 & 피뢰침
	k.paint(ORANGE, 0.38, 0.12, 0.24)
	k.box(Vector3(6.2, 0.72, 0.95), Vector3(tx - 1.25, 45.2, 0.0), 0.03)
	k.paint(GREY, 0.36, 0.78, 0.22)
	k.cone(0.16, 0.05, 3.6, Vector3(tx + 1.15, 46.6, 0.0), "y", 6)

	if k.lod >= 2:
		return

	# ===== LOD 0 & LOD 1 세부 =====
	# 로켓 하부 주 엔진 노즐 벨 5기 + 부스터 노즐 2기
	k.paint(DARK, 0.42, 0.78, 0.32)
	for ei: int in range(5):
		var ex: float = rx if ei == 0 else rx + cos(TAU * float(ei - 1) / 4.0) * 1.05
		var ez: float = 0.0 if ei == 0 else sin(TAU * float(ei - 1) / 4.0) * 1.05
		k.cone(0.54, 0.28, 1.15, Vector3(ex, 3.92, ez), "y", 10)
	for s: float in [-1.0, 1.0]:
		k.cone(0.62, 0.34, 1.15, Vector3(rx, 3.92, s * 2.88), "y", 10)

	# 발사대 홀드다운 클램프 4개(주황색) & 승무원 브리지 유리창
	k.paint(ORANGE, 0.40, 0.10, 0.26)
	for a: float in [PI * 0.25, PI * 0.75, -PI * 0.75, -PI * 0.25]:
		k.box(Vector3(0.55, 1.45, 0.75), Vector3(rx + cos(a) * 2.35, 4.15, sin(a) * 2.35), 0.03)
	k.lit_glass()
	k.box(Vector3(2.8, 0.72, 1.40), Vector3(1.95, 39.45, 0.0), 0.0)

	# 타워 내부 유리 엘리베이터 코어(야간에 세로로 빛남)
	k.paint(GREY, 0.38, 0.72, 0.24)
	k.box(Vector3(1.15, 41.0, 1.15), Vector3(tx + 0.55, 23.8, 0.0), 0.03)
	k.lit_glass()
	k.box(Vector3(0.14, 39.5, 0.72), Vector3(tx + 1.14, 23.8, 0.0), 0.0)

	# 항공 경고 비컨 & 발사대 투광등 4개
	k.glow(Color("#ff3b2a"), 1.0, false)
	k.ball(0.22, Vector3(tx + 1.15, 48.55, 0.0), 8)
	k.ball(0.18, Vector3(tx - 4.15, 45.65, 0.0), 6)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			k.paint(GREY, 0.38, 0.72, 0.25)
			k.cyl(0.12, 4.2, Vector3(sx * 6.85, 2.55, sz * 6.85), "y", 6)
			k.glow(Color("#fff2cf"), 0.95, true)
			k.box(Vector3(0.65, 0.28, 0.22), Vector3(sx * 6.65, 4.72, sz * 6.65), 0.0)

	# LOD 0 전용: 서비스 타워 X-트러스 대각 가새(6단), 로켓 외부 추진제 배관 & 그리드 핀 4개, 방폭 기단 출입문
	if k.lod == 0:
		k.paint(GREY, 0.40, 0.74, 0.26)
		for bay: int in range(6):
			var y0: float = 8.5 + float(bay) * 6.0
			var y1: float = y0 + 6.0
			# 앞(-Z)·뒤(+Z) 대각 가새
			for sz: float in [-1.0, 1.0]:
				k.tube([Vector3(tx - tw, y0, sz * tw), Vector3(tx + tw, y1, sz * tw)], 0.085, 4)
				k.tube([Vector3(tx + tw, y0, sz * tw), Vector3(tx - tw, y1, sz * tw)], 0.085, 4)
			# 바깥(+X) 대각 가새
			k.tube([Vector3(tx + tw, y0, -tw), Vector3(tx + tw, y1, tw)], 0.085, 4)
		# 로켓 1단 수직 LOX 외부 배관, 접이식 그리드 핀 4개, 하부 착륙 다리 페어링 4개, 타워 작업층 안전 난간
		k.paint(OFF_WHITE, 0.34, 0.12, 0.18)
		k.cyl(0.16, 21.0, Vector3(rx - 2.02, 16.0, 0.0), "y", 8)
		k.paint(DARK, 0.45, 0.68, 0.28)
		for i: int in range(4):
			var a: float = PI * 0.25 + PI * 0.5 * float(i)
			k.box(Vector3(0.55, 1.35, 0.14), Vector3(rx + cos(a) * 2.12, 25.8, sin(a) * 2.12), 0.02)
			# 하부 접이식 착륙 다리 페어링
			var keep_f: Transform3D = k.xf
			k.xf = k.xf * Transform3D(Basis(Vector3.UP, a), Vector3(rx, 0.0, 0.0))
			k.box(Vector3(0.52, 4.6, 0.38), Vector3(0, 7.4, -2.06), 0.06)
			k.xf = keep_f
		# 서비스 타워 각 층판 안전 난간
		k.paint(ORANGE, 0.40, 0.12, 0.22)
		for dy: float in [8.5, 14.5, 20.5, 26.5, 32.5, 38.5, 44.5]:
			for sz: float in [-1.0, 1.0]:
				k.box(Vector3(tw * 2.35, 0.08, 0.08), Vector3(tx, dy + 1.05, sz * tw * 1.14), 0.0)
			k.box(Vector3(0.08, 0.08, tw * 2.35), Vector3(tx + tw * 1.14, dy + 1.05, 0.0), 0.0)
		# 우측 콘크리트 기단 정비 에어록 해치 & 급유 매니폴드 배관
		_airlock(k, Vector3(4.35, 0.48, -5.65), 0.0, 0.78)
		k.paint(Color("#3a92cc"), 0.32, 0.72, 0.18)
		k.tube([
			Vector3(6.85, 1.25, 4.55),
			Vector3(4.35, 3.65, 2.25),
			Vector3(4.35, 14.8, 1.25),
		], 0.14, 6)


# ============================================================
# 3. 사람과 소품 (8종, LOD 0: 200~2,500, LOD 1: <=25%, LOD 2: <=120)
# ============================================================

# 우주인 공통 상체·헬멧·생명유지 배낭 도우미 (몸통 기울임 lean_x로 걷기/삽질 자세 전환)
static func _astronaut_upper(k: MeshKit, hip_y: float, lean_x: float, orange_patch: bool) -> void:
	var keep: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.RIGHT, -lean_x), Vector3(0, hip_y, 0))
	if k.lod == 2:
		# 먼 거리(<=120 삼각형): 몸통+배낭+헬멧 단순 덩어리
		_hull(k, WHITE, 0.22)
		k.box(Vector3(0.46, 0.62, 0.30), Vector3(0, 0.32, 0), 0.0)
		k.box(Vector3(0.38, 0.52, 0.20), Vector3(0, 0.34, 0.24), 0.0)
		k.box(Vector3(0.34, 0.34, 0.34), Vector3(0, 0.80, -0.02), 0.0)
		k.xf = keep
		return

	var seg_n: int = 12 if k.lod == 0 else 6
	# 1) 여압 우주복 상체(허리→가슴→어깨 볼륨)
	_hull(k, WHITE, 0.20)
	k.lathe([
		[0.0, 0.19],
		[0.14, 0.22],
		[0.44, 0.24],
		[0.58, 0.20],
	], Vector3.ZERO, "y", seg_n, 0.6)
	# 허리 관절 링(LOD 0 전용) & 가슴 텔레메트리 제어팩(DCM)
	if k.lod == 0:
		k.paint(GREY, 0.38, 0.68, 0.22)
		k.cyl(0.21, 0.06, Vector3(0, 0.04, 0), "y", seg_n)
	_hull(k, OFF_WHITE, 0.22)
	k.box(Vector3(0.22, 0.20, 0.11), Vector3(0, 0.36, -0.24), 0.02)
	# 회사 색 또는 EVA 주황 식별 띠
	if orange_patch:
		k.paint(ORANGE, 0.38, 0.08, 0.2)
	else:
		k.livery(1, 0.36, 0.1, 0.18)
	k.box(Vector3(0.24, 0.05, 0.12), Vector3(0, 0.43, -0.24), 0.0)
	if k.lod == 0:
		k.glow(Color("#48dcff"), 0.85, false)
		k.box(Vector3(0.08, 0.04, 0.04), Vector3(-0.04, 0.35, -0.29), 0.0)

	# 2) 등쪽 생명유지 배낭(PLSS) & 통신 안테나
	_hull(k, Color("#e4e7e8"), 0.24)
	k.box(Vector3(0.40, 0.56, 0.22), Vector3(0, 0.34, 0.26), 0.04)
	if k.lod == 0:
		k.paint(GREY, 0.38, 0.74, 0.22)
		k.box(Vector3(0.32, 0.10, 0.16), Vector3(0, 0.64, 0.25), 0.02)
		k.cyl(0.015, 0.36, Vector3(0.14, 0.84, 0.28), "y", 5)
		k.paint(FOIL, 0.24, 0.92, 0.12)
		k.box(Vector3(0.26, 0.22, 0.04), Vector3(0, 0.24, 0.38), 0.0)

	# 3) 버블 헬멧 + 넓은 금빛 반사 바이저(얼굴 전면이 시원하게 반사되도록 앞쪽 -0.082에 배치)
	if k.lod == 0:
		k.paint(GREY, 0.38, 0.74, 0.2)
		k.cyl(0.14, 0.06, Vector3(0, 0.61, 0), "y", seg_n)
	_hull(k, WHITE, 0.16)
	k.ball(0.19, Vector3(0, 0.79, 0.0), 14 if k.lod == 0 else 6)
	# 전면 금박 EVA 바이저(앞 -Z, LOD 1은 단순 상자로 경량화)
	k.paint(FOIL, 0.12, 0.96, 0.05)
	if k.lod == 0:
		k.ball(0.168, Vector3(0, 0.79, -0.082), 12, Vector3(0.96, 0.80, 0.72))
	else:
		k.box(Vector3(0.24, 0.18, 0.10), Vector3(0, 0.79, -0.15), 0.0)
	if k.lod == 0:
		# 헬멧 측면 헤드램프
		k.glow(Color("#fff3d6"), 0.95, true)
		k.box(Vector3(0.05, 0.05, 0.06), Vector3(-0.18, 0.84, -0.04), 0.0)
	k.xf = keep


# 우주인 팔/다리 관절 도우미 (LOD 1에서는 단순 상자 팔다리로 25% 이하 예산 준수)
static func _limb(k: MeshKit, pts: Array, r: float, col: Color = WHITE) -> void:
	_hull(k, col, 0.22)
	if k.lod == 0:
		k.tube(pts, r, 8)
	else:
		k.tube([pts[0], pts[pts.size() - 1]], r, 4)


# 3-1. astronaut_a: 걷는 모습 (높이 ~1.86m, 자연스러운 보행 보폭과 팔 흔들기)
static func _astronaut_a(k: MeshKit) -> void:
	_astronaut_upper(k, 0.90, 0.08, false)
	if k.lod == 2:
		# 먼 거리 다리+팔 단순 상자
		_hull(k, WHITE, 0.22)
		k.box(Vector3(0.14, 0.88, 0.16), Vector3(-0.12, 0.44, -0.10), 0.0)
		k.box(Vector3(0.14, 0.88, 0.16), Vector3(0.12, 0.44, 0.10), 0.0)
		k.box(Vector3(0.12, 0.56, 0.12), Vector3(-0.30, 1.12, 0.06), 0.0)
		k.box(Vector3(0.12, 0.56, 0.12), Vector3(0.30, 1.12, -0.06), 0.0)
		return

	# 왼다리(앞 -Z로 내디딤) & 오른다리(뒤 +Z로 밀어냄)
	_limb(k, [Vector3(-0.12, 0.92, -0.02), Vector3(-0.13, 0.48, -0.16), Vector3(-0.13, 0.12, -0.22)], 0.088)
	_limb(k, [Vector3(0.12, 0.92, 0.02), Vector3(0.13, 0.46, 0.10), Vector3(0.13, 0.14, 0.24)], 0.088)
	# 월면 부츠(y=0 정확 접지)
	k.paint(GREY, 0.55, 0.35, 0.4)
	k.box(Vector3(0.16, 0.13, 0.28), Vector3(-0.13, 0.065, -0.25), 0.02)
	k.at(Vector3(0.13, 0.08, 0.24), Vector3(-0.22, 0, 0))
	k.box(Vector3(0.16, 0.13, 0.28), Vector3.ZERO, 0.02)
	k.home()
	# 오른팔(앞으로 흔듦) & 왼팔(뒤로 흔듦)
	_limb(k, [Vector3(0.24, 1.38, -0.02), Vector3(0.31, 1.12, -0.14), Vector3(0.28, 0.94, -0.32)], 0.068)
	_limb(k, [Vector3(-0.24, 1.38, 0.02), Vector3(-0.31, 1.12, 0.14), Vector3(-0.28, 0.92, 0.26)], 0.068)
	# EVA 장갑 & 무릎 패드(LOD 0)
	k.paint(GREY, 0.48, 0.4, 0.3)
	k.ball(0.068, Vector3(0.28, 0.93, -0.34), 8 if k.lod == 0 else 5)
	k.ball(0.068, Vector3(-0.28, 0.91, 0.28), 8 if k.lod == 0 else 5)
	if k.lod == 0:
		k.paint(ORANGE, 0.4, 0.08, 0.24)
		k.cyl(0.095, 0.09, Vector3(-0.13, 0.48, -0.16), "y", 8)
		k.cyl(0.095, 0.09, Vector3(0.13, 0.46, 0.10), "y", 8)


# 3-2. astronaut_b: 삽 든 모습 (높이 ~1.82m, 앞쪽으로 살짝 숙여 지질 채취용 삽을 두 손으로 쥔 작업 자세)
static func _astronaut_b(k: MeshKit) -> void:
	_astronaut_upper(k, 0.86, 0.22, true)
	if k.lod == 2:
		_hull(k, WHITE, 0.22)
		k.box(Vector3(0.15, 0.84, 0.16), Vector3(-0.15, 0.42, -0.05), 0.0)
		k.box(Vector3(0.15, 0.84, 0.16), Vector3(0.15, 0.42, 0.06), 0.0)
		k.paint(GREY, 0.38, 0.72, 0.25)
		k.box(Vector3(0.06, 1.35, 0.06), Vector3(0.12, 0.68, -0.52), 0.0)
		k.box(Vector3(0.26, 0.06, 0.32), Vector3(0.12, 0.05, -0.62), 0.0)
		return

	# 작업 버팀 자세 다리(양발 넓게 디딤, y=0 접지)
	_limb(k, [Vector3(-0.14, 0.88, 0.0), Vector3(-0.18, 0.45, -0.12), Vector3(-0.18, 0.12, -0.08)], 0.088)
	_limb(k, [Vector3(0.14, 0.88, 0.02), Vector3(0.18, 0.45, 0.02), Vector3(0.18, 0.12, 0.12)], 0.088)
	k.paint(GREY, 0.55, 0.35, 0.4)
	k.box(Vector3(0.16, 0.13, 0.28), Vector3(-0.18, 0.065, -0.12), 0.02)
	k.box(Vector3(0.16, 0.13, 0.28), Vector3(0.18, 0.065, 0.08), 0.02)

	# 양팔을 앞으로 뻗어 삽 자루를 쥠
	var grip_top := Vector3(-0.08, 1.06, -0.36)
	var grip_bot := Vector3(0.12, 0.76, -0.50)
	_limb(k, [Vector3(-0.24, 1.32, -0.10), Vector3(-0.26, 1.12, -0.24), grip_top], 0.068)
	_limb(k, [Vector3(0.24, 1.32, -0.10), Vector3(0.28, 1.00, -0.30), grip_bot], 0.068)
	k.paint(GREY, 0.48, 0.4, 0.3)
	k.ball(0.068, grip_top, 8 if k.lod == 0 else 5)
	k.ball(0.068, grip_bot, 8 if k.lod == 0 else 5)

	# 긴 자루 우주 지질 채취용 삽(손잡이 T바 + 티타늄 샤프트 + 삽날 + 채취한 월면토)
	var sh_top := Vector3(-0.18, 1.24, -0.28)
	var sh_blade := Vector3(0.26, 0.18, -0.68)
	k.paint(GREY, 0.34, 0.82, 0.2)
	k.tube([sh_top, sh_blade], 0.026, 6)
	# T자 손잡이
	k.cyl(0.024, 0.20, sh_top, "x", 6)
	# 삽날(살짝 기울여 지면 흙을 뜨는 모습)
	k.at(sh_blade + Vector3(0.04, -0.09, -0.10), Vector3(0.55, -0.35, 0.0))
	k.paint(Color("#a8b0b6"), 0.30, 0.86, 0.22)
	k.box(Vector3(0.26, 0.035, 0.34), Vector3.ZERO, 0.01)
	if k.lod == 0:
		# 삽날 양옆 접힌 날개 & 떠 올린 흙 덩어리
		k.box(Vector3(0.03, 0.07, 0.30), Vector3(-0.12, 0.035, 0.0), 0.0)
		k.box(Vector3(0.03, 0.07, 0.30), Vector3(0.12, 0.035, 0.0), 0.0)
		_regolith(k, Color("#73685e"), 0.5)
		k.ball(0.095, Vector3(0, 0.06, -0.02), 6, Vector3(1.1, 0.6, 1.2))
	k.home()
	if k.lod == 0:
		# 허리 옆 지질 시료 주머니
		k.paint(FOIL, 0.28, 0.88, 0.16)
		k.box(Vector3(0.10, 0.18, 0.16), Vector3(-0.24, 0.86, 0.04), 0.02)


# 3-3. rover_small_a: 소형 탐사차 (길이 3.2m, 폭 2.0m, 4륜 개방형 월면·화성 정찰 버기)
static func _rover_small_a(k: MeshKit) -> void:
	if k.lod == 2:
		# 먼 거리(<=120 삼각형): 차대+좌석+바퀴 4개
		k.paint(FOIL, 0.26, 0.9, 0.16)
		k.box(Vector3(1.35, 0.34, 2.85), Vector3(0, 0.58, 0), 0.0)
		k.livery(1, 0.36, 0.1, 0.2)
		k.box(Vector3(1.25, 0.55, 0.95), Vector3(0, 0.98, 0.85), 0.0)
		k.rubber()
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				k.box(Vector3(0.30, 0.72, 0.72), Vector3(sx * 0.88, 0.36, sz * 1.05), 0.0)
		return

	# 1) 4륜 메쉬/고무 바퀴 + 현가 위시본 + 주황 흙받이 휀더
	var wn: int = 16 if k.lod == 0 else 8
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var wp := Vector3(sx * 0.90, 0.40, sz * 1.08)
			k.rubber()
			k.cyl(0.40, 0.28, wp, "x", wn, 0.03)
			if k.lod == 0:
				k.paint(GREY, 0.36, 0.78, 0.22)
				k.cyl(0.20, 0.31, wp, "x", 8)
				# 현가 서스펜션 암 & 주황색 휀더
				k.paint(DARK, 0.46, 0.65, 0.28)
				k.tube([Vector3(sx * 0.55, 0.52, sz * 1.02), wp], 0.042, 5)
			k.paint(ORANGE, 0.38, 0.10, 0.22)
			k.box(Vector3(0.34, 0.06, 0.58), wp + Vector3(0, 0.46, 0), 0.015)

	# 2) 저상 튜브 섀시 & 금박 단열 본체 + 회사 색 노즈 카울
	k.paint(FOIL, 0.24, 0.92, 0.14)
	k.box(Vector3(1.28, 0.24, 2.75), Vector3(0, 0.54, 0.0), 0.04)
	k.livery(1, 0.36, 0.12, 0.20)
	k.box(Vector3(1.18, 0.36, 0.78), Vector3(0, 0.76, -1.06), 0.06)
	# 후면 RTG 배터리·장비 팩
	_hull(k, WHITE, 0.22)
	k.box(Vector3(1.22, 0.64, 0.78), Vector3(0, 0.98, 1.04), 0.06)

	# 3) 2인승 개방형 버킷 시트 & 조종 T-스틱
	k.paint(DARK, 0.65, 0.2, 0.3)
	for sx: float in [-0.34, 0.34]:
		k.box(Vector3(0.46, 0.09, 0.48), Vector3(sx, 0.72, 0.08), 0.02)
		k.at(Vector3(sx, 1.05, 0.32), Vector3(-0.18, 0, 0))
		k.box(Vector3(0.44, 0.60, 0.09), Vector3.ZERO, 0.02)
		k.home()
	# 전조등 2개(야간 점등)
	k.glow(Color("#fff3d6"), 1.0, true)
	for sx: float in [-0.42, 0.42]:
		k.cyl(0.08, 0.08, Vector3(sx, 0.78, -1.46), "z", 8)

	# 4) 전방 카메라 마스트 & 고이득 파라볼라 접시 안테나
	k.paint(GREY, 0.36, 0.78, 0.20)
	k.cyl(0.04, 0.95, Vector3(-0.46, 1.38, -1.02), "y", 6)
	_hull(k, WHITE, 0.20)
	k.box(Vector3(0.32, 0.14, 0.18), Vector3(-0.46, 1.88, -1.04), 0.02)
	if k.lod == 0:
		k.glass()
		k.cyl(0.045, 0.05, Vector3(-0.54, 1.88, -1.14), "z", 8)
		k.cyl(0.045, 0.05, Vector3(-0.38, 1.88, -1.14), "z", 8)
		_dish(k, Vector3(0.42, 1.30, 1.12), 0.46, 0.45, 0.55)
	else:
		_hull(k, Color("#ecefed"), 0.15)
		k.cyl(0.42, 0.10, Vector3(0.42, 1.68, 1.12), "y", 8)

	# LOD 0 전용: 안전 롤바 프레임, 조종 스틱, 후면 방열 핀
	if k.lod == 0:
		k.paint(GREY, 0.36, 0.76, 0.22)
		k.tube([
			Vector3(-0.62, 0.68, 0.55),
			Vector3(-0.56, 1.56, 0.52),
			Vector3(0.56, 1.56, 0.52),
			Vector3(0.62, 0.68, 0.55),
		], 0.032, 5)
		k.tube([Vector3(0, 0.66, -0.42), Vector3(0, 1.04, -0.24)], 0.024, 5)
		k.cyl(0.022, 0.26, Vector3(0, 1.05, -0.24), "x", 5)


# 3-4. crate_space_a: 우주 화물 상자 (모서리 완충재·보강 리브·잠금 걸쇠·압력 밸브를 갖춘 여압 컨테이너)
static func _crate_space_a(k: MeshKit) -> void:
	if k.lod == 2:
		_hull(k, OFF_WHITE, 0.28)
		k.box(Vector3(2.20, 1.36, 1.60), Vector3(0, 0.80, 0), 0.0)
		k.paint(DARK, 0.5, 0.55, 0.35)
		k.box(Vector3(2.28, 0.14, 1.66), Vector3(0, 0.07, 0), 0.0)
		return

	# 1) 하부 알루미늄 팔레트 스키드(y=0 접지)
	k.paint(GREY, 0.42, 0.72, 0.30)
	for sx: float in [-0.88, 0.0, 0.88]:
		k.box(Vector3(0.24, 0.16, 1.56), Vector3(sx, 0.08, 0), 0.02)
	k.box(Vector3(2.14, 0.08, 1.56), Vector3(0, 0.19, 0), 0.01)

	# 2) 모따기된 주 여압 컨테이너 본체 + 회사 색 식별 띠
	_hull(k, Color("#dde0df"), 0.26)
	k.box(Vector3(2.10, 1.18, 1.52), Vector3(0, 0.82, 0), 0.08)
	k.livery(1, 0.36, 0.12, 0.20)
	k.box(Vector3(2.14, 0.22, 1.56), Vector3(0, 1.14, 0), 0.0)

	# 3) 4모서리 검은 고무 범퍼 가드 & 상단 보강 프레임
	k.paint(DARK, 0.58, 0.35, 0.38)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			k.box(Vector3(0.18, 1.24, 0.18), Vector3(sx * 1.02, 0.82, sz * 0.73), 0.025)
	# 상단 뚜껑 테두리
	k.paint(GREY, 0.38, 0.72, 0.24)
	k.box(Vector3(1.94, 0.10, 1.36), Vector3(0, 1.44, 0), 0.02)

	# LOD 0 전용: 측면 보강 리브, 주황 잠금 래치, 금박 단열 패널, 압력 밸브, 밀봉 상태등
	if k.lod == 0:
		k.paint(OFF_WHITE, 0.40, 0.25, 0.28)
		for rx: float in [-0.55, 0.0, 0.55]:
			for sz: float in [-1.0, 1.0]:
				k.box(Vector3(0.10, 0.78, 0.08), Vector3(rx, 0.74, sz * 0.77), 0.01)
		# 주황 잠금 걸쇠 4개
		k.paint(ORANGE, 0.40, 0.08, 0.24)
		for rx: float in [-0.68, 0.68]:
			for sz: float in [-1.0, 1.0]:
				k.box(Vector3(0.12, 0.34, 0.09), Vector3(rx, 1.28, sz * 0.78), 0.01)
		# 양옆 금박 단열재 패드 & 원형 압력 조절 밸브
		k.paint(FOIL, 0.24, 0.92, 0.12)
		for sx: float in [-1.0, 1.0]:
			k.box(Vector3(0.05, 0.58, 0.88), Vector3(sx * 1.06, 0.72, 0), 0.0)
		k.paint(GREY, 0.35, 0.78, 0.20)
		k.cyl(0.12, 0.08, Vector3(-0.28, 0.78, -0.78), "z", 10)
		k.glow(Color("#48f09c"), 0.90, false)
		k.ball(0.045, Vector3(0.28, 0.96, -0.78), 6)


# 3-5. flag_pole_a: 무늬 없는 깃발 (진공에서 펼쳐지는 상단 가로대 + 회사 색 무지(무늬 없는) 주름 깃발, 높이 ~3.45m)
static func _flag_pole_a(k: MeshKit) -> void:
	# 1) 지상 고정 삼각/원판 앵커 받침(y=0 접지)
	k.paint(GREY, 0.40, 0.74, 0.26)
	if k.lod == 2:
		k.box(Vector3(0.75, 0.12, 0.75), Vector3(0, 0.06, 0), 0.0)
		k.box(Vector3(0.08, 3.35, 0.08), Vector3(0, 1.72, 0), 0.0)
		k.livery(1, 0.55, 0.0, 0.12)
		k.box(Vector3(1.55, 0.92, 0.04), Vector3(0.80, 2.86, 0), 0.0)
		return

	if k.lod == 1:
		k.box(Vector3(0.75, 0.14, 0.75), Vector3(0, 0.07, 0), 0.0)
		k.paint(Color("#cfd4d8"), 0.28, 0.85, 0.14)
		k.cyl(0.036, 3.35, Vector3(0, 1.75, 0), "y", 6)
		k.box(Vector3(1.62, 0.05, 0.05), Vector3(0.81, 3.36, 0), 0.0)
		k.livery(1, 0.62, 0.0, 0.12)
		k.box(Vector3(1.54, 0.94, 0.03), Vector3(0.81, 2.86, 0.0), 0.0)
		return

	k.lathe([[0.0, 0.46], [0.10, 0.42], [0.22, 0.16]], Vector3.ZERO, "y", 12, 0.35)
	# 신축식 알루미늄 깃대 + 마디 링 + 상단 가로대 + 꼭대기 구체
	k.paint(Color("#cfd4d8"), 0.28, 0.85, 0.14)
	k.cyl(0.036, 3.35, Vector3(0, 1.75, 0), "y", 10)
	k.cyl(0.024, 1.62, Vector3(0.81, 3.36, 0), "x", 8)
	k.paint(FOIL, 0.22, 0.94, 0.10)
	k.ball(0.075, Vector3(0, 3.46, 0), 8)
	if k.lod == 0:
		k.paint(DARK, 0.48, 0.62, 0.25)
		for y: float in [1.15, 2.25, 3.34]:
			k.cyl(0.052, 0.08, Vector3(0, y, 0), "y", 8)
		# 삼각 지지 지주 3개
		k.paint(GREY, 0.38, 0.72, 0.24)
		for i: int in range(3):
			var a: float = TAU * float(i) / 3.0
			k.tube([Vector3(cos(a) * 0.42, 0.08, sin(a) * 0.42), Vector3(0, 0.58, 0)], 0.024, 5)

	# 2) 무늬 없는(단색 회사 색) 자연스러운 물결 주름 깃발 천(닫힌 얇은 로프트로 뒤집힌 면 0)
	k.livery(1, 0.62, 0.0, 0.12)
	var cols: int = 10 if k.lod == 0 else 4
	var rings: Array = []
	for i: int in range(cols + 1):
		var t: float = float(i) / float(cols)
		var x: float = 0.04 + t * 1.54
		var wave: float = sin(t * TAU * 1.15) * 0.065 * t
		var sag: float = -0.04 * t * t
		var y0: float = 2.40 + sag
		var y1: float = 3.34 + sag * 0.2
		var th: float = 0.014
		rings.append([
			Vector3(x, y0, wave - th),
			Vector3(x, y1, wave - th),
			Vector3(x, y1, wave + th),
			Vector3(x, y0, wave + th),
		])
	k.loft(rings, true, true, true, 0.4)


# 3-6. lander_old_a: 오래된 착륙선 (먼지 앉은 금박 팔각 하강단 + 4족 착륙다리 + 사다리 + 각진 상승선, 폭 5.2m x 높이 4.4m)
static func _lander_old_a(k: MeshKit) -> void:
	# 오래된 기념물 느낌의 바랜 금박·먼지 낀 외장
	var old_foil := Color("#a88332")
	var old_hull := Color("#b8b9b4")

	if k.lod == 2:
		k.paint(old_foil, 0.36, 0.80, 0.55)
		k.lathe([[0.95, 1.55], [2.05, 1.55]], Vector3.ZERO, "y", 8, 0.25)
		k.paint(old_hull, 0.58, 0.22, 0.58)
		k.box(Vector3(2.25, 1.65, 2.05), Vector3(0, 2.90, 0), 0.0)
		k.paint(GREY, 0.48, 0.65, 0.50)
		for i: int in range(4):
			var a: float = PI * 0.25 + PI * 0.5 * float(i)
			k.box(Vector3(0.45, 1.05, 0.45), Vector3(cos(a) * 1.95, 0.52, sin(a) * 1.95), 0.0)
		return

	# 1) 팔각 금박 단열 하강단(y=0.95..2.10m) & 하부 하강 엔진 노즐
	k.paint(old_foil, 0.32, 0.84, 0.55)
	k.lathe([[0.95, 1.58], [2.08, 1.62]], Vector3.ZERO, "y", 8, 0.25)
	k.paint(DARK, 0.55, 0.68, 0.60)
	k.cone(0.58, 0.28, 0.72, Vector3(0, 0.65, 0), "y", 12)

	# 2) 4족 착륙 다리 + 원반형 발판(y=0 정확 접지) + 앞쪽 EVA 사다리
	for i: int in range(4):
		var a: float = PI * 0.25 + PI * 0.5 * float(i)
		var d := Vector3(cos(a), 0, sin(a))
		k.paint(GREY, 0.46, 0.72, 0.48)
		k.tube([d * 1.48 + Vector3(0, 1.95, 0), d * 2.48 + Vector3(0, 0.14, 0)], 0.075, 6 if k.lod == 0 else 4)
		if k.lod == 0:
			k.tube([d * 1.45 + Vector3(0, 1.05, 0), d * 2.18 + Vector3(0, 0.72, 0)], 0.055, 5)
		# 발판 접시(오랜 먼지가 앉은 금박/회색)
		k.paint(old_foil, 0.42, 0.75, 0.60)
		k.cyl(0.42, 0.10, d * 2.48 + Vector3(0, 0.05, 0), "y", 10 if k.lod == 0 else 6)

	# 3) 각진 다면체 상승선 승무원실(y=2.10..3.95m, 오래된 우주선 고유의 비대칭 실루엣)
	k.paint(old_hull, 0.52, 0.24, 0.56)
	k.box(Vector3(2.25, 1.68, 1.95), Vector3(0, 2.95, 0.05), 0.14)
	# 뒤쪽 연료/장비 돌출부 & 상단 도킹 해치
	k.paint(Color("#8c8e8a"), 0.55, 0.32, 0.55)
	k.box(Vector3(1.65, 1.25, 0.85), Vector3(0, 2.85, 1.22), 0.08)
	if k.lod == 0:
		k.cyl(0.55, 0.32, Vector3(0, 3.92, 0.0), "y", 12, 0.03)

	# 전면 각진 조종석 유리창 2개(전원 꺼진 어두운 glass, 안으로 0.15m 들어감) & 앞쪽 승하차 해치
	for sx: float in [-0.46, 0.46]:
		k.paint(DARK, 0.48, 0.58, 0.45)
		k.box(Vector3(0.58, 0.52, 0.18), Vector3(sx, 3.35, -0.96), 0.02)
		k.glass()
		k.box(Vector3(0.46, 0.40, 0.06), Vector3(sx, 3.35, -1.01), 0.0)
	k.paint(DARK, 0.55, 0.52, 0.50)
	k.box(Vector3(0.76, 0.78, 0.10), Vector3(0, 2.52, -0.96), 0.02)

	# 상단 낡은 파라볼라 안테나(LOD 0 전용 정밀 접시, LOD 1은 단순 원반)
	if k.lod == 0:
		_dish(k, Vector3(0.68, 3.80, -0.35), 0.52, -0.45, 0.78)
	else:
		_hull(k, old_hull, 0.4)
		k.cyl(0.45, 0.12, Vector3(0.68, 4.10, -0.35), "y", 8)

	# LOD 0 전용: 앞다리 사다리(양쪽 세로 레일+가로 발판), 측면 RCS 추력기 쿼드, 휜 채찍 안테나
	if k.lod == 0:
		k.paint(GREY, 0.42, 0.75, 0.45)
		# 앞쪽 착륙 현관 플랫폼 & 양쪽 세로 난간이 지면까지 이어진 사다리
		k.box(Vector3(0.95, 0.08, 0.58), Vector3(0, 2.08, -1.68), 0.01)
		for sx: float in [-0.21, 0.21]:
			k.tube([Vector3(sx, 2.08, -1.72), Vector3(sx, 0.04, -2.14)], 0.028, 5)
		for ri: int in range(6):
			var t: float = float(ri) / 5.0
			var lz: float = lerpf(-1.76, -2.08, t)
			var ly: float = lerpf(1.88, 0.35, t)
			k.box(Vector3(0.42, 0.04, 0.045), Vector3(0, ly, lz), 0.0)
		# 측면 RCS 자세제어 추력기 포드
		for sx: float in [-1.0, 1.0]:
			k.box(Vector3(0.24, 0.24, 0.24), Vector3(sx * 1.24, 3.15, -0.42), 0.02)
			k.cone(0.08, 0.03, 0.18, Vector3(sx * 1.24, 3.36, -0.42), "y", 6)
			k.cone(0.08, 0.03, 0.18, Vector3(sx * 1.24, 2.94, -0.42), "y", 6)
		# 약간 휜 통신 막대 안테나
		k.tube([Vector3(-0.72, 3.78, 0.35), Vector3(-0.82, 4.35, 0.45), Vector3(-0.98, 4.62, 0.58)], 0.022, 4)


# 각진 자연 암석 생성 도우미(뒤집힌 면 0 보장, 결정적 시드 기반 평탄·각진 바위 로프트)
static func _sculpt_rock(k: MeshKit, center: Vector3, rx: float, ry: float, rz: float, seed_v: float, col: Color) -> void:
	_regolith(k, col, 0.48)
	var stacks: int = 5 if k.lod == 0 else (3 if k.lod == 1 else 2)
	var slices: int = 10 if k.lod == 0 else (6 if k.lod == 1 else 5)
	var rings: Array = []
	for si: int in range(stacks + 1):
		var v: float = float(si) / float(stacks)
		# 꼭대기가 뾰족한 원뿔이나 오목 구멍이 되지 않도록 elev 상한을 0.41*PI로 제한(자연스러운 평탄 암반 능선)
		var elev: float = v * (PI * 0.41)
		var y: float = sin(elev) * ry * 1.04
		var rad_scale: float = maxf(0.28, cos(elev))
		var ring: Array = []
		for j: int in range(slices):
			var a: float = TAU * float(j) / float(slices)
			var n1: float = 1.0 + 0.20 * sin(a * 3.0 + seed_v + v * 1.8) + 0.12 * cos(a * 4.0 - seed_v * 1.5 + v * 2.2)
			var px: float = cos(a) * rx * rad_scale * n1
			var pz: float = sin(a) * rz * rad_scale * n1
			var py: float = y * (0.94 + 0.08 * sin(a * 2.0 + seed_v)) if si > 0 else 0.0
			ring.append(center + Vector3(px, py, pz))
		rings.append(ring)
	k.loft(rings, true, true, true, 0.42)


# 3-7. crater_rock_a: 분화구 바위 (각진 현무암 주 바위 + 옆 돌무더기 + 어두운 암석 기단, ~3.4 x 1.8 x 3.0m)
static func _crater_rock_a(k: MeshKit) -> void:
	var rock_a := Color("#65615b")
	var rock_b := Color("#54514c")
	var rock_c := Color("#746f68")
	# 주 거대 분화구 현무암
	_sculpt_rock(k, Vector3(-0.18, 0.0, 0.10), 1.38, 1.72, 1.22, 1.3, rock_a)
	if k.lod == 2:
		_sculpt_rock(k, Vector3(1.05, 0.0, -0.52), 0.72, 0.85, 0.68, 4.1, rock_b)
		return
	# 보조 바위(LOD 1은 1개, LOD 0은 4개 군락으로 자연스러운 크레이터 파편 형성)
	_sculpt_rock(k, Vector3(1.05, 0.0, -0.48), 0.82, 0.96, 0.74, 4.1, rock_b)
	if k.lod == 0:
		_sculpt_rock(k, Vector3(-0.98, 0.0, -0.78), 0.68, 0.72, 0.62, 7.2, rock_c)
		_sculpt_rock(k, Vector3(0.45, 0.0, 1.05), 0.58, 0.52, 0.54, 9.5, rock_b)
		_sculpt_rock(k, Vector3(-1.12, 0.0, 0.65), 0.46, 0.42, 0.48, 2.7, rock_b)
		_sculpt_rock(k, Vector3(1.38, 0.0, 0.42), 0.42, 0.36, 0.38, 6.4, rock_c)


# 3-8. mars_arch_a: 화성 자연 아치 (바람에 깎인 붉은 사암 자연 석교, 폭 ~12.4m x 높이 ~7.3m x 깊이 ~4.6m)
static func _mars_arch_a(k: MeshKit) -> void:
	# 1) 아치 본체: 왼기둥(-4.85, 0) → 평탄한 풍화 석교 정상(0, 6.5) → 오른기둥(+4.85, 0)
	var rust_main := Color("#8e4226")
	var rust_dark := Color("#612b18")
	var rust_ochre := Color("#a45934")
	_regolith(k, rust_main, 0.48)
	var span_steps: int = 16 if k.lod == 0 else (8 if k.lod == 1 else 5)
	var ring_n: int = 10 if k.lod == 0 else (6 if k.lod == 1 else 5)
	var rings: Array = []
	for i: int in range(span_steps + 1):
		var t: float = float(i) / float(span_steps)
		var ang: float = PI * (1.0 - t)
		var cx: float = cos(ang) * 4.95
		var cy: float = sin(ang) * 6.35
		# 양쪽 기둥은 굵고 아치 꼭대기는 두툼한 풍화 사암 브리지로 자연스럽게 이어짐
		var thick_r: float = lerpf(1.85, 1.08, pow(sin(ang), 0.85)) * (0.94 + 0.14 * t)
		var depth_r: float = lerpf(2.05, 1.32, sin(ang))
		# 아치 중심에서 바깥으로 향하는 연속 법선(정상부 꼬임 방지)
		var nrm_v := Vector3(cos(ang) * 6.35, sin(ang) * 4.95, 0.0).normalized()
		var ring: Array = []
		for j: int in range(ring_n):
			var a: float = TAU * float(j) / float(ring_n)
			var rough_f: float = 1.0 + 0.16 * sin(a * 3.0 + t * 8.0) + 0.09 * cos(a * 4.0 - t * 5.5)
			var local_n: float = cos(a) * thick_r * rough_f
			var local_z: float = sin(a) * depth_r * rough_f
			var p: Vector3 = Vector3(cx, cy, 0.0) + nrm_v * local_n + Vector3(0.0, 0.0, local_z)
			if i == 0 or i == span_steps:
				p.y = 0.0
			ring.append(p)
		rings.append(ring)
	k.loft(rings, true, true, true, 0.55)

	if k.lod == 2:
		return

	# 2) 양쪽 기둥 바닥의 붉은 퇴적암 층리 단차 & 암설(테일러스) 바위 무더기(별도 뜬 지붕 바위 제거!)
	_sculpt_rock(k, Vector3(-5.25, 0.0, 0.35), 2.15, 2.35, 1.95, 2.2, rust_dark)
	_sculpt_rock(k, Vector3(5.15, 0.0, -0.25), 2.35, 2.65, 2.05, 5.4, rust_dark)

	if k.lod == 0:
		# 기둥 주변 작은 퇴적 바위 조각 & 지층 돌출부
		_sculpt_rock(k, Vector3(-3.35, 0.0, -1.25), 1.05, 0.92, 0.95, 8.1, rust_ochre)
		_sculpt_rock(k, Vector3(3.45, 0.0, 1.35), 1.15, 1.05, 1.02, 6.3, rust_main)
		_sculpt_rock(k, Vector3(-5.95, 0.0, -1.25), 0.95, 1.25, 0.88, 1.9, rust_main)
		_sculpt_rock(k, Vector3(6.15, 0.0, 1.05), 0.92, 1.05, 0.92, 4.8, rust_ochre)
		_sculpt_rock(k, Vector3(-4.55, 0.0, 1.65), 0.85, 0.78, 0.82, 3.1, rust_ochre)
		_sculpt_rock(k, Vector3(4.45, 0.0, -1.65), 0.82, 0.72, 0.85, 7.7, rust_main)
