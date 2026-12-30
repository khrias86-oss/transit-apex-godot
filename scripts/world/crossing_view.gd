class_name CrossingView
extends Node3D

# 건널목: 고무 판, 경보등, 내려오는 차단봉. 닫힘은 엔진(Crossings)이 정하고 여기서는 보여 주기만 한다.

const REACH: float = 150.0
const UP: float = 1.40            # 차단봉이 섰을 때의 각도
const SPEED: float = 1.5          # 초당 라디안

var world: WorldBuilder3D
var _sig: int = 0
var _gates: Array = []            # {id, at, arms: [Node3D], lamps: [[MeshInstance3D, …]], a}
var _on: StandardMaterial3D
var _t: float = 0.0


func setup(wb: WorldBuilder3D) -> void:
	world = wb
	_on = StandardMaterial3D.new()
	_on.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_on.albedo_color = Color(3.2, 0.35, 0.20)


func clear() -> void:
	for n: Node in get_children():
		n.queue_free()
	_gates.clear()
	_sig = 0


func refresh() -> void:
	var eng: TycoonEngine = world.engine
	var sig: int = hash([eng.state["config"]["seed"], eng.infra_version, world.shape_version, (eng.state["routes"] as Array).size()]) + 1
	if sig == _sig:
		return
	clear()
	_sig = sig
	if not ModelLib.names().has("crossing_post"):
		return
	var posts: Array = []
	var decks: Array = []
	var w: int = int(eng.state["width"])
	for t: Dictionary in eng.state["tiles"]:
		if t["rail_owner"] == "" or t["road_owner"] == "" or t["station_id"] != "" or t["terrain"] == "water" or t["tunnel"] != "":
			continue
		var mask: int = world.way_view._links(t, "road_owner")
		var d := Vector3.ZERO
		if mask in [1, 2, 3]:
			d = Vector3(1, 0, 0)
		elif mask in [4, 8, 12]:
			d = Vector3(0, 0, 1)
		else:
			continue
		var c: Vector3 = world.tile_center(t["x"], t["y"])
		var ground: float = world.road_y(t)
		# 크게 도는 선로는 칸 가운데에서 비켜 지난다. 실제로 길과 만나는 자리와 방향을 곡선에서 찾는다
		var meet: Array = _meet(int(t["y"]) * w + int(t["x"]), c, d)
		c += d * float(meet[0])
		var along: Vector3 = meet[1]
		var slant: float = minf(1.2, absf(along.dot(d)) / maxf(0.3, absf(along.cross(d).y)) * 0.95)
		# 고무 판의 Z가 선로 방향
		var face := Basis(-along.cross(Vector3.UP) * signf(-along.cross(Vector3.UP).dot(d)), Vector3.UP, Vector3.ZERO)
		face.z = face.x.cross(Vector3.UP)
		var wide: Array = [0.0] if int(t["rail_level"]) < 2 else [-TrackView.DOUBLE_SEP, TrackView.DOUBLE_SEP]
		for off: float in wide:
			decks.append(Transform3D(face.scaled_local(Vector3.ONE * 0.25), Vector3(c.x, ground + 0.09 + TrackView.RAIL_TOP - 0.012, c.z) + d * off))
		var gate: Dictionary = {"id": int(t["y"]) * w + int(t["x"]), "at": c, "arms": [], "lamps": [], "a": UP}
		var half: float = RoadView._half(t)
		for s: float in [-1.0, 1.0]:
			# 오른쪽으로 다니므로, 다가오는 차의 오른편에 선다. ahead: 차가 가는 쪽
			var ahead: Vector3 = d * s
			var right: Vector3 = ahead.cross(Vector3.UP)
			var at: Vector3 = Vector3(c.x, ground + RoadView.LIFT, c.z) - ahead * (1.35 + slant + float(wide.size() - 1) * TrackView.DOUBLE_SEP) + right * (half + 0.16)
			# 모형은 -Z를 본다: 기둥의 앞은 차가 오는 쪽(-ahead), 차단봉(+X)은 길 쪽(-right)
			var b := Basis(-right, Vector3.UP, ahead)
			posts.append(Transform3D(b.scaled_local(Vector3.ONE * 0.25), at))
			var arm := MeshInstance3D.new()
			arm.mesh = ModelLib.mesh("crossing_arm", 1)
			arm.material_override = ModelLib.material()
			arm.visibility_range_end = REACH
			arm.transform = Transform3D(b.scaled_local(Vector3.ONE * 0.25), at + Vector3(0, 0.95 * 0.25, 0) - ahead * 0.05)
			add_child(arm)
			gate["arms"].append([arm, b, arm.position])
			for x: float in [-0.32, 0.32]:
				var lamp := MeshInstance3D.new()
				var ball := SphereMesh.new()
				ball.radius = 0.034
				ball.height = 0.05
				ball.radial_segments = 8
				ball.rings = 4
				lamp.mesh = ball
				lamp.material_override = _on
				lamp.visibility_range_end = REACH
				lamp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				lamp.position = at + b * (Vector3(x, 2.2, -0.16) * 0.25)
				lamp.visible = false
				add_child(lamp)
				gate["lamps"].append(lamp)
		_gates.append(gate)
	ModelPlacer.place(self, "crossing_post", posts, [], 160.0)
	ModelPlacer.place(self, "crossing_deck", decks, [], 260.0, false)


# 건널목 칸을 지나는 선로가 찻길 가운데 줄과 만나는 자리: [길을 따라 비킨 거리, 선로 방향]
func _meet(id: int, c: Vector3, d: Vector3) -> Array:
	var side: Vector3 = d.cross(Vector3.UP)
	for r: Dictionary in world.engine.state["routes"]:
		if r["mode"] != "rail" or not r.has("tile_ids"):
			continue
		var i: int = (r["tile_ids"] as PackedInt32Array).find(id)
		if i < 0:
			continue
		var lp: LanePath = world.tracks.lane_of(r)
		var mid: float = lp.dist_at(float(i))
		var best: float = INF
		var out: Array = [0.0, side]
		for k: int in range(-12, 13):
			var s: float = clampf(mid + float(k) * 0.5, 0.0, lp.length)
			var off: Vector3 = lp.at(s) - c
			var gap: float = absf(off.dot(side))
			if gap < best and absf(off.dot(d)) < 6.0:
				best = gap
				var f: Vector3 = lp.ahead(s)
				out = [off.dot(d), Vector3(f.x, 0, f.z).normalized()]
		if best < 0.6:
			return out
	return [0.0, side]


func _process(delta: float) -> void:
	if _gates.is_empty() or world.engine == null:
		return
	var cam: Camera3D = get_viewport().get_camera_3d()
	if cam == null:
		return
	_t += delta
	for g: Dictionary in _gates:
		if cam.global_position.distance_squared_to(g["at"]) > REACH * REACH:
			continue
		var closed: bool = world.engine.shut.has(g["id"])
		var goal: float = 0.0 if closed else UP
		if not is_equal_approx(float(g["a"]), goal):
			g["a"] = move_toward(float(g["a"]), goal, SPEED * delta)
			for e: Array in g["arms"]:
				(e[0] as Node3D).transform = Transform3D(((e[1] as Basis) * Basis(Vector3.BACK, float(g["a"]))).scaled_local(Vector3.ONE * 0.25), e[2])
		var flash: int = int(_t * 2.4) % 2
		for i: int in range((g["lamps"] as Array).size()):
			(g["lamps"][i] as Node3D).visible = closed and i % 2 == flash
