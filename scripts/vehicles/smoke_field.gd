class_name SmokeField
extends Node3D

# 연기·물살 알갱이를 한 묶음으로 그린다. 알갱이마다 자리·속도·나이를 직접 굴리므로 힘쓰는 정도에 맞춰 짙어진다.

const MAX: int = 420
const WAKE_MAX: int = 240

var _p: Array = []               # [자리, 속도, 크기, 색, 나이, 수명, 도는 각]
var _mm := MultiMesh.new()
var _wake_mm := MultiMesh.new()
var _wakes: Array = []           # [자리, 방향, 폭, 나이]
var _wake_at: Dictionary = {}


func _ready() -> void:
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_colors = true
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	_mm.mesh = q
	_mm.instance_count = MAX
	_mm.visible_instance_count = 0
	_mm.custom_aabb = AABB(Vector3(-2000, -50, -2000), Vector3(4000, 300, 4000))
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/puff.gdshader")
	mat.set_shader_parameter("noise", ModelLib.noise())
	_node(_mm, mat)
	_wake_mm.transform_format = MultiMesh.TRANSFORM_3D
	_wake_mm.use_colors = true
	var w := PlaneMesh.new()
	w.size = Vector2.ONE
	_wake_mm.mesh = w
	_wake_mm.instance_count = WAKE_MAX
	_wake_mm.visible_instance_count = 0
	_wake_mm.custom_aabb = _mm.custom_aabb
	var wm := ShaderMaterial.new()
	wm.shader = load("res://shaders/wake.gdshader")
	wm.set_shader_parameter("noise", ModelLib.noise())
	_node(_wake_mm, wm)


func _node(mm: MultiMesh, mat: Material) -> void:
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.material_override = mat
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)


func emit(at: Vector3, vel: Vector3, size: float, col: Color, life: float) -> void:
	if _p.size() >= MAX:
		_p.pop_front()
	_p.append([at, vel + Vector3(randf_range(-0.12, 0.12), 0, randf_range(-0.12, 0.12)), size, col, 0.0, life * randf_range(0.8, 1.25), randf() * TAU])


# 배 뒤로 벌어지는 물살(구 호출 호환)
func wake(id: String, lp: LanePath, s: float, dir: int, speed: float, length: float) -> void:
	var q: float = clampf(s - float(dir) * length * 0.42, 0.0, lp.length)
	var at: Vector3 = lp.at(q) + lp.right(q) * 0.9 * float(dir)
	var fwd: Vector3 = lp.ahead(q) * float(dir)
	wake_at(id, at, fwd, speed, length, maxf(0.8, length * 0.14))


# 선박의 실제 3D 선미 위치에서 V자 켈빈 꼬리물결을 생성한다
func wake_at(id: String, at: Vector3, fwd: Vector3, speed: float, length: float, beam: float) -> void:
	if speed < 0.25:
		return
	var stern: Vector3 = at - fwd * (length * 0.44)
	var last_p: Variant = _wake_at.get(id, null)
	if last_p is Vector3 and (last_p as Vector3).distance_to(stern) < maxf(0.85, beam * 0.65):
		return
	_wake_at[id] = stern
	var f_flat := Vector3(fwd.x, 0.0, fwd.z)
	if f_flat.length_squared() < 0.0001:
		f_flat = Vector3.FORWARD
	else:
		f_flat = f_flat.normalized()
	var right: Vector3 = f_flat.cross(Vector3.UP).normalized()
	var spread: float = maxf(0.55, beam * 0.48)
	var alpha_k: float = clampf(speed / 4.5, 0.35, 1.0)
	# 중앙 프로펠러 거품 + 좌우 18도 V자 꼬리물결
	for arm: Array in [
		[stern, f_flat, maxf(0.65, beam * 0.72), alpha_k],
		[stern + right * spread, (f_flat + right * 0.32).normalized(), maxf(0.45, beam * 0.42), alpha_k * 0.72],
		[stern - right * spread, (f_flat - right * 0.32).normalized(), maxf(0.45, beam * 0.42), alpha_k * 0.72]
	]:
		if _wakes.size() >= WAKE_MAX:
			_wakes.pop_front()
		_wakes.append([arm[0], arm[1], arm[2], 0.0, arm[3]])


func _process(delta: float) -> void:
	var wind := Vector3(0.55, 0.0, 0.25)
	var n: int = 0
	var keep: Array = []
	for e: Array in _p:
		e[4] += delta
		if e[4] >= e[5]:
			continue
		keep.append(e)
		e[1] = (e[1] as Vector3).lerp(wind + Vector3(0, 0.35, 0), clampf(delta * 1.1, 0.0, 1.0))
		e[0] += e[1] * delta
		var u: float = e[4] / e[5]
		var size: float = e[2] * (0.6 + 4.2 * sqrt(u))
		_mm.set_instance_transform(n, Transform3D(Basis(Vector3(size, 0, 0), Vector3(0, size, 0), Vector3(0, 0, size)), e[0]))
		var c: Color = e[3]
		c.a *= (1.0 - u) * (1.0 - u) * smoothstep(0.0, 0.08, u)
		_mm.set_instance_color(n, c)
		n += 1
	_p = keep
	_mm.visible_instance_count = n
	n = 0
	keep = []
	for w: Array in _wakes:
		w[3] += delta
		if w[3] > 5.0:
			continue
		keep.append(w)
		var u: float = w[3] / 5.0
		var f: Vector3 = w[1]
		var wide: float = float(w[2]) * (1.0 + u * 3.0)
		var strength: float = float(w[4]) if w.size() > 4 else 1.0
		_wake_mm.set_instance_transform(n, Transform3D(Basis(Vector3(-f.z, 0, f.x) * wide, Vector3.UP, f * (1.5 + u * 1.4)), w[0] + Vector3(0, 0.11, 0)))
		_wake_mm.set_instance_color(n, Color(1, 1, 1, (1.0 - u) * 0.58 * strength))
		n += 1
	_wakes = keep
	_wake_mm.visible_instance_count = n
