class_name VehiclePhoto
extends SubViewportContainer

# 차량 사진. 작은 스튜디오에 진짜 모형을 놓고 천천히 돌려 보여 준다.

var _vp: SubViewport
var _turn: Node3D
var _span: float = 10.0
var spin: bool = true


static func of_spec(spec_id: String, size_px: Vector2) -> VehiclePhoto:
	var p := VehiclePhoto.new()
	p.custom_minimum_size = size_px
	p.stretch = true
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p._setup(spec_id)
	return p


static func parts(spec_id: String) -> Array:
	if FleetView.LOOKS.has(spec_id):
		return FleetView.LOOKS[spec_id]
	if FleetView.TRUCKS.has(spec_id):
		var t: Array = FleetView.TRUCKS[spec_id]
		return [["truck_%s_%s" % [t[0], t[1]], t[2]]]
	match String(GameData.get_vehicle_spec(spec_id).get("look", "")):
		"steam": return [["steam_loco", 12.6], ["steam_tender", 7.6]]
		"diesel": return [["diesel_loco", 17.0]]
		"electric": return [["electric_loco", 17.6]]
		"space": return [["space_loco", 18.0]]
		"rover": return [["rover_hauler", 11.0]]
		"hopper": return [["space_hopper", 16.0]]
	return [["hsr_head", 25.0]]


func _setup(spec_id: String) -> void:
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.transparent_bg = true
	_vp.msaa_3d = Viewport.MSAA_4X
	_vp.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	add_child(_vp)
	_turn = Node3D.new()
	_vp.add_child(_turn)
	var mat: ShaderMaterial = ModelLib.material().duplicate()
	var c: Color = (GameData.get_vehicle_spec(spec_id)["color"] as Color).srgb_to_linear()
	mat.set_shader_parameter("livery_a", Vector3(c.r, c.g, c.b))
	var list: Array = parts(spec_id)
	var total: float = 0.0
	for part: Array in list:
		total += float(part[1])
	var z: float = -total * 0.5
	for part: Array in list:
		var id: String = part[0] if ModelLib.names().has(part[0]) else "wagon_box"
		var mi := MeshInstance3D.new()
		mi.mesh = ModelLib.mesh(id, 0)
		mi.material_override = mat
		mi.position.z = z + float(part[1]) * 0.5
		z += float(part[1])
		_turn.add_child(mi)
		# 빈 짐칸만 보이지 않게 대표 짐을 얹는다
		var show: String = {"low": "goods", "coal": "coal", "stone": "stone", "container": "containers"}.get(id.get_slice("_", 2), "") if id.begins_with("truck_") else ""
		for bed: Array in (FleetView._beds(id) if show != "" else []):
			var cargo := MeshInstance3D.new()
			cargo.mesh = ModelLib.mesh("load_%s_%s" % [bed[0], show], 0)
			cargo.material_override = mat
			cargo.position = bed[1]
			mi.add_child(cargo)
	_span = maxf(total, 9.0)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.10, 0.14, 0.20)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("#c9dcf0")
	env.environment.ambient_light_energy = 1.5
	env.environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	_vp.add_child(env)
	for l: Array in [[Vector3(-38, -145, 0), 3.6, "#fff3df"], [Vector3(-14, 40, 0), 0.9, "#a9ccff"]]:
		var d := DirectionalLight3D.new()
		d.rotation_degrees = l[0]
		d.light_energy = l[1]
		d.light_color = Color(l[2])
		_vp.add_child(d)
	var cam := Camera3D.new()
	cam.fov = 26.0
	cam.near = 0.5
	cam.far = 900.0
	_vp.add_child(cam)
	var up: float = 1.7 if _span < 40.0 else _span * 0.07
	var far: float = _span * 1.35 + 4.0
	cam.look_at_from_position(Vector3(far * 0.72, up + far * 0.24, -far * 0.62), Vector3(0, up, 0))
	_turn.rotation.y = 0.25


# 한 번만 찍고 멈춘다(목록에 여러 장을 둘 때)
func once() -> void:
	_vp.render_target_update_mode = SubViewport.UPDATE_ONCE


func _process(delta: float) -> void:
	# 흔들림 줄이기(still) 설정이면 3D 차량 회전을 멈춘다(UX-20)
	if spin and _turn != null and is_visible_in_tree() and not bool(Options.read("still")):
		_turn.rotation.y += delta * 0.35
