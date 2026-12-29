class_name SmokeField
extends Node3D

# 연기·물살 알갱이를 한 묶음으로 그린다. 알갱이마다 자리·속도·나이를 직접 굴리므로 힘쓰는 정도에 맞춰 짙어진다.

const MAX: int = 420
const WAKE_MAX: int = 160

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


# 배 뒤로 벌어지는 물살
func wake(id: String, lp: LanePath, s: float, dir: int, speed: float, length: float) -> void:
	if speed < 0.3 or absf(float(_wake_at.get(id, -99.0)) - s) < 0.9:
		return
	_wake_at[id] = s
	if _wakes.size() >= WAKE_MAX:
		_wakes.pop_front()
	var q: float = clampf(s - float(dir) * length * 0.42, 0.0, lp.length)
	_wakes.append([lp.at(q) + lp.right(q) * 0.9 * float(dir), lp.ahead(q), 0.7 + length * 0.05, 0.0])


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
		var wide: float = float(w[2]) * (1.0 + u * 3.2)
		_wake_mm.set_instance_transform(n, Transform3D(Basis(Vector3(-f.z, 0, f.x) * wide, Vector3.UP, f * 1.7), w[0] + Vector3(0, 0.10, 0)))
		_wake_mm.set_instance_color(n, Color(1, 1, 1, (1.0 - u) * 0.55))
		n += 1
	_wakes = keep
	_wake_mm.visible_instance_count = n
