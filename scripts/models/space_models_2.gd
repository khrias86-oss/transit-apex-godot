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
]
const WORKING: Array = []
const PROPS: Array = []


static func names() -> Array:
	return ["colony_dome_c"]  # 나머지는 만들던 중이다


static func build(id: String, lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	match id:
		"colony_dome_c": _colony_dome_c(k)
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
