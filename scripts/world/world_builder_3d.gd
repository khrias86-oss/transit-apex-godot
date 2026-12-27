class_name WorldBuilder3D
extends Node3D

const TILE_SIZE: float = 4.0
const TERRAIN_SUBDIV: int = 4

var engine: TycoonEngine

# Cached PBR Textures & Materials (28 baked 1024px PBR maps!)
var tex_grass_albedo: Texture2D
var tex_grass_normal: Texture2D
var tex_grass_rough: Texture2D
var tex_cliff_albedo: Texture2D
var tex_cliff_normal: Texture2D
var tex_cliff_rough: Texture2D
var tex_valley_albedo: Texture2D
var tex_valley_normal: Texture2D
var tex_stone_albedo: Texture2D
var tex_stone_normal: Texture2D
var tex_stone_rough: Texture2D
var tex_stone_emissive: Texture2D
var tex_glass_albedo: Texture2D
var tex_glass_normal: Texture2D
var tex_glass_rough: Texture2D
var tex_glass_emissive: Texture2D
var tex_rail_albedo: Texture2D
var tex_rail_normal: Texture2D
var tex_rail_rough: Texture2D
var tex_bark_albedo: Texture2D
var tex_bark_normal: Texture2D
var tex_bark_rough: Texture2D
var tex_asphalt_albedo: Texture2D
var tex_asphalt_normal: Texture2D
var tex_asphalt_rough: Texture2D
var tex_leaves_rgba: Texture2D
var tex_grass_tuft_rgba: Texture2D

var mat_terrain: ShaderMaterial
var mat_water: ShaderMaterial
var mat_leaves: ShaderMaterial
var mat_grass_tuft: ShaderMaterial
var mat_stone_facade: StandardMaterial3D
var mat_glass_facade: StandardMaterial3D
var mat_rail_bed: StandardMaterial3D
var mat_steel_rail: StandardMaterial3D
var mat_road: StandardMaterial3D
var mat_bark: StandardMaterial3D
var mat_steel_dark: StandardMaterial3D
var mat_concrete: StandardMaterial3D
var mat_bridge_steel: StandardMaterial3D
var mat_hyper_tube: StandardMaterial3D
var mat_night_lamp: StandardMaterial3D
var mat_hazard: StandardMaterial3D

# Scene Layers
var terrain_root: Node3D
var nature_root: Node3D
var structures_root: Node3D
var infra_root: Node3D
var preview_root: Node3D
var popup_root: Node3D
var weather_root: Node3D
var _weather_rain: GPUParticles3D
var _weather_snow: GPUParticles3D

var _height_cache: PackedFloat32Array = PackedFloat32Array()
var _grid_w: int = 28
var _grid_h: int = 28
var _animated_rotors: Array[Node3D] = []
var _night_factor: float = 0.0
var _popups: Array[Dictionary] = []

func _ready() -> void:
	_load_assets()
	_create_layers()
	_create_weather_particles()

func _create_layers() -> void:
	terrain_root = Node3D.new(); terrain_root.name = "TerrainLayer"; add_child(terrain_root)
	nature_root = Node3D.new(); nature_root.name = "NatureLayer"; add_child(nature_root)
	structures_root = Node3D.new(); structures_root.name = "StructuresLayer"; add_child(structures_root)
	infra_root = Node3D.new(); infra_root.name = "InfraLayer"; add_child(infra_root)
	preview_root = Node3D.new(); preview_root.name = "PreviewLayer"; add_child(preview_root)
	popup_root = Node3D.new(); popup_root.name = "PopupLayer"; add_child(popup_root)
	weather_root = Node3D.new(); weather_root.name = "WeatherLayer"; add_child(weather_root)

func _create_weather_particles() -> void:
	# Rain / Storm Streaks
	_weather_rain = GPUParticles3D.new()
	_weather_rain.emitting = false
	_weather_rain.amount = 600
	_weather_rain.lifetime = 1.1
	var rpm := ParticleProcessMaterial.new()
	rpm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	rpm.emission_box_extents = Vector3(28.0, 2.0, 28.0)
	rpm.direction = Vector3(-0.18, -1.0, 0.08)
	rpm.spread = 4.0
	rpm.initial_velocity_min = 24.0
	rpm.initial_velocity_max = 32.0
	rpm.gravity = Vector3(0.0, -9.8, 0.0)
	_weather_rain.process_material = rpm
	var rmesh := BoxMesh.new()
	rmesh.size = Vector3(0.03, 0.72, 0.03)
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = Color(0.75, 0.88, 1.0, 0.48)
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rmesh.material = rmat
	_weather_rain.draw_pass_1 = rmesh
	weather_root.add_child(_weather_rain)

	# Alpine Snow Flurries
	_weather_snow = GPUParticles3D.new()
	_weather_snow.emitting = false
	_weather_snow.amount = 420
	_weather_snow.lifetime = 3.2
	var spm := ParticleProcessMaterial.new()
	spm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	spm.emission_box_extents = Vector3(28.0, 2.0, 28.0)
	spm.direction = Vector3(0.15, -1.0, 0.12)
	spm.spread = 22.0
	spm.initial_velocity_min = 2.8
	spm.initial_velocity_max = 4.5
	spm.gravity = Vector3(0.4, -1.2, 0.2)
	_weather_snow.process_material = spm
	var smesh := SphereMesh.new()
	smesh.radius = 0.07; smesh.height = 0.14; smesh.radial_segments = 5; smesh.rings = 3
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(0.96, 0.98, 1.0, 0.85)
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smesh.material = smat
	_weather_snow.draw_pass_1 = smesh
	weather_root.add_child(_weather_snow)

func set_weather(w: String) -> void:
	if _weather_rain:
		_weather_rain.emitting = (w == "rain" or w == "storm")
		_weather_rain.amount = 900 if w == "storm" else 480
	if _weather_snow:
		_weather_snow.emitting = (w == "snow")

func set_weather_anchor(wpos: Vector3) -> void:
	if weather_root:
		weather_root.position = Vector3(wpos.x, maxf(18.0, wpos.y + 18.0), wpos.z)

func _load_assets() -> void:
	tex_grass_albedo = load("res://assets/textures/grass_albedo.png")
	tex_grass_normal = load("res://assets/textures/grass_normal.png")
	tex_grass_rough = load("res://assets/textures/grass_roughness.png")
	tex_cliff_albedo = load("res://assets/textures/cliff_albedo.png")
	tex_cliff_normal = load("res://assets/textures/cliff_normal.png")
	tex_cliff_rough = load("res://assets/textures/cliff_roughness.png")
	tex_valley_albedo = load("res://assets/textures/valley_albedo.png")
	tex_valley_normal = load("res://assets/textures/valley_normal.png")

	tex_stone_albedo = load("res://assets/textures/facade_stone_albedo.png")
	tex_stone_normal = load("res://assets/textures/facade_stone_normal.png")
	tex_stone_rough = load("res://assets/textures/facade_stone_roughness.png")
	tex_stone_emissive = load("res://assets/textures/facade_stone_emissive.png")

	tex_glass_albedo = load("res://assets/textures/facade_glass_albedo.png")
	tex_glass_normal = load("res://assets/textures/facade_glass_normal.png")
	tex_glass_rough = load("res://assets/textures/facade_glass_roughness.png")
	tex_glass_emissive = load("res://assets/textures/facade_glass_emissive.png")

	tex_rail_albedo = load("res://assets/textures/rail_track_albedo.png")
	tex_rail_normal = load("res://assets/textures/rail_track_normal.png")
	tex_rail_rough = load("res://assets/textures/rail_track_roughness.png")

	tex_bark_albedo = load("res://assets/textures/bark_albedo.png")
	tex_bark_normal = load("res://assets/textures/bark_normal.png")
	tex_bark_rough = load("res://assets/textures/bark_roughness.png")

	tex_asphalt_albedo = load("res://assets/textures/asphalt_albedo.png")
	tex_asphalt_normal = load("res://assets/textures/asphalt_normal.png")
	tex_asphalt_rough = load("res://assets/textures/asphalt_roughness.png")

	tex_leaves_rgba = load("res://assets/textures/foliage_leaves_rgba.png")
	tex_grass_tuft_rgba = load("res://assets/textures/grass_tuft_rgba.png")

	# 1. Triplanar Photorealistic Terrain Material
	mat_terrain = ShaderMaterial.new()
	mat_terrain.shader = load("res://shaders/terrain_triplanar.gdshader")
	mat_terrain.set_shader_parameter("grass_albedo", tex_grass_albedo)
	mat_terrain.set_shader_parameter("grass_normal", tex_grass_normal)
	mat_terrain.set_shader_parameter("grass_roughness", tex_grass_rough)
	mat_terrain.set_shader_parameter("cliff_albedo", tex_cliff_albedo)
	mat_terrain.set_shader_parameter("cliff_normal", tex_cliff_normal)
	mat_terrain.set_shader_parameter("cliff_roughness", tex_cliff_rough)
	mat_terrain.set_shader_parameter("valley_albedo", tex_valley_albedo)
	mat_terrain.set_shader_parameter("valley_normal", tex_valley_normal)

	# 2. Animated Gerstner Water Material
	mat_water = ShaderMaterial.new()
	mat_water.shader = load("res://shaders/water_ocean.gdshader")

	# 3. Wind-Swaying Foliage & Wild Grass Shaders
	mat_leaves = ShaderMaterial.new()
	mat_leaves.shader = load("res://shaders/foliage_sway.gdshader")
	mat_leaves.set_shader_parameter("albedo_tex", tex_leaves_rgba)
	mat_leaves.set_shader_parameter("wind_strength", 0.14)
	mat_leaves.set_shader_parameter("wind_speed", 1.7)
	mat_leaves.set_shader_parameter("alpha_scissor", 0.34)

	mat_grass_tuft = ShaderMaterial.new()
	mat_grass_tuft.shader = load("res://shaders/foliage_sway.gdshader")
	mat_grass_tuft.set_shader_parameter("albedo_tex", tex_grass_tuft_rgba)
	mat_grass_tuft.set_shader_parameter("wind_strength", 0.10)
	mat_grass_tuft.set_shader_parameter("wind_speed", 2.3)
	mat_grass_tuft.set_shader_parameter("alpha_scissor", 0.28)

	# 4. City Building PBR Facades — CRITICAL: EMISSION_OP_MULTIPLY so ONLY windows glow at night!
	mat_stone_facade = StandardMaterial3D.new()
	mat_stone_facade.albedo_texture = tex_stone_albedo
	mat_stone_facade.normal_enabled = true
	mat_stone_facade.normal_texture = tex_stone_normal
	mat_stone_facade.normal_scale = 1.15
	mat_stone_facade.roughness_texture = tex_stone_rough
	mat_stone_facade.roughness = 0.85
	mat_stone_facade.emission_enabled = true
	mat_stone_facade.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	mat_stone_facade.emission = Color("#ffcf80")
	mat_stone_facade.emission_texture = tex_stone_emissive
	mat_stone_facade.emission_energy_multiplier = 0.0
	mat_stone_facade.uv1_triplanar = true
	mat_stone_facade.uv1_scale = Vector3(0.45, 0.45, 0.45)

	mat_glass_facade = StandardMaterial3D.new()
	mat_glass_facade.albedo_texture = tex_glass_albedo
	mat_glass_facade.normal_enabled = true
	mat_glass_facade.normal_texture = tex_glass_normal
	mat_glass_facade.normal_scale = 1.0
	mat_glass_facade.roughness_texture = tex_glass_rough
	mat_glass_facade.roughness = 0.22
	mat_glass_facade.metallic = 0.58
	mat_glass_facade.emission_enabled = true
	mat_glass_facade.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	mat_glass_facade.emission = Color("#bae6fd")
	mat_glass_facade.emission_texture = tex_glass_emissive
	mat_glass_facade.emission_energy_multiplier = 0.0
	mat_glass_facade.uv1_triplanar = true
	mat_glass_facade.uv1_scale = Vector3(0.38, 0.38, 0.38)

	# 5. Railway Track PBR Material + Gleaming Metallic Twin Steel Rails!
	mat_rail_bed = StandardMaterial3D.new()
	mat_rail_bed.albedo_texture = tex_rail_albedo
	mat_rail_bed.normal_enabled = true
	mat_rail_bed.normal_texture = tex_rail_normal
	mat_rail_bed.normal_scale = 1.45
	mat_rail_bed.roughness_texture = tex_rail_rough
	mat_rail_bed.roughness = 0.85
	mat_rail_bed.metallic = 0.18
	mat_rail_bed.cull_mode = BaseMaterial3D.CULL_DISABLED

	mat_steel_rail = StandardMaterial3D.new()
	mat_steel_rail.albedo_color = Color("#e2e8f0")
	mat_steel_rail.roughness = 0.16
	mat_steel_rail.metallic = 0.94
	mat_steel_rail.cull_mode = BaseMaterial3D.CULL_DISABLED

	# 6. Photorealistic Bark & Asphalt Highway Materials
	mat_bark = StandardMaterial3D.new()
	mat_bark.albedo_texture = tex_bark_albedo
	mat_bark.normal_enabled = true
	mat_bark.normal_texture = tex_bark_normal
	mat_bark.normal_scale = 1.65
	mat_bark.roughness_texture = tex_bark_rough
	mat_bark.roughness = 0.92
	mat_bark.uv1_scale = Vector3(2.0, 2.0, 1.0)

	mat_road = StandardMaterial3D.new()
	mat_road.albedo_texture = tex_asphalt_albedo
	mat_road.normal_enabled = true
	mat_road.normal_texture = tex_asphalt_normal
	mat_road.normal_scale = 1.15
	mat_road.roughness_texture = tex_asphalt_rough
	mat_road.roughness = 0.84
	mat_road.metallic = 0.05

	# 7. Shared Architectural & Industrial PBR Materials
	mat_steel_dark = StandardMaterial3D.new()
	mat_steel_dark.albedo_color = Color("#2e3a4b")
	mat_steel_dark.roughness = 0.36
	mat_steel_dark.metallic = 0.80

	mat_concrete = StandardMaterial3D.new()
	mat_concrete.albedo_color = Color("#5b6470")
	mat_concrete.roughness = 0.90
	mat_concrete.metallic = 0.04

	mat_bridge_steel = StandardMaterial3D.new()
	mat_bridge_steel.albedo_color = Color("#556475")
	mat_bridge_steel.roughness = 0.38
	mat_bridge_steel.metallic = 0.78

	mat_hyper_tube = StandardMaterial3D.new()
	mat_hyper_tube.albedo_color = Color(0.55, 0.90, 1.0, 0.42)
	mat_hyper_tube.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat_hyper_tube.roughness = 0.14
	mat_hyper_tube.metallic = 0.35
	mat_hyper_tube.emission_enabled = true
	mat_hyper_tube.emission = Color("#06b6d4")
	mat_hyper_tube.emission_energy_multiplier = 0.85

	mat_night_lamp = StandardMaterial3D.new()
	mat_night_lamp.albedo_color = Color("#fef3c7")
	mat_night_lamp.emission_enabled = true
	mat_night_lamp.emission = Color("#fbbf24")
	mat_night_lamp.emission_energy_multiplier = 0.2

	mat_hazard = StandardMaterial3D.new()
	mat_hazard.albedo_color = Color("#ef4444")
	mat_hazard.emission_enabled = true
	mat_hazard.emission = Color("#ef4444")
	mat_hazard.emission_energy_multiplier = 2.8

func bind_engine(eng: TycoonEngine) -> void:
	engine = eng
	engine.world_rebuilt.connect(rebuild_all)
	engine.structures_changed.connect(rebuild_structures)
	engine.infra_changed.connect(rebuild_infra)
	engine.revenue_popup.connect(spawn_revenue_popup)
	engine.weather_changed.connect(set_weather)
	rebuild_all()

func set_night_factor(f: float) -> void:
	_night_factor = clampf(f, 0.0, 1.0)
	if mat_stone_facade:
		mat_stone_facade.emission_energy_multiplier = lerpf(0.0, 1.55, _night_factor)
	if mat_glass_facade:
		mat_glass_facade.emission_energy_multiplier = lerpf(0.0, 1.45, _night_factor)
	if mat_night_lamp:
		mat_night_lamp.emission_energy_multiplier = lerpf(0.12, 2.4, _night_factor)

# ===== Coordinate & Elevation Helpers =====
func grid_to_world(gx: float, gy: float) -> Vector3:
	var wx: float = (gx - float(_grid_w) * 0.5 + 0.5) * TILE_SIZE
	var wz: float = (gy - float(_grid_h) * 0.5 + 0.5) * TILE_SIZE
	return Vector3(wx, sample_height(wx, wz), wz)

func world_to_grid(wpos: Vector3) -> Vector2i:
	var gx: int = floori(wpos.x / TILE_SIZE + float(_grid_w) * 0.5)
	var gy: int = floori(wpos.z / TILE_SIZE + float(_grid_h) * 0.5)
	return Vector2i(clampi(gx, 0, _grid_w - 1), clampi(gy, 0, _grid_h - 1))

func _tile_base_height(tx: int, ty: int) -> float:
	tx = clampi(tx, 0, _grid_w - 1)
	ty = clampi(ty, 0, _grid_h - 1)
	return _height_cache[ty * _grid_w + tx]

func sample_height(wx: float, wz: float) -> float:
	if _height_cache.is_empty():
		return 0.6
	var fx: float = wx / TILE_SIZE + float(_grid_w) * 0.5 - 0.5
	var fz: float = wz / TILE_SIZE + float(_grid_h) * 0.5 - 0.5
	var x0: int = clampi(floori(fx), 0, _grid_w - 1)
	var z0: int = clampi(floori(fz), 0, _grid_h - 1)
	var x1: int = mini(x0 + 1, _grid_w - 1)
	var z1: int = mini(z0 + 1, _grid_h - 1)
	var tx: float = clampf(fx - float(x0), 0.0, 1.0)
	var tz: float = clampf(fz - float(z0), 0.0, 1.0)
	var sx: float = tx * tx * (3.0 - 2.0 * tx)
	var sz: float = tz * tz * (3.0 - 2.0 * tz)
	var h00: float = _tile_base_height(x0, z0)
	var h10: float = _tile_base_height(x1, z0)
	var h01: float = _tile_base_height(x0, z1)
	var h11: float = _tile_base_height(x1, z1)
	var h: float = lerpf(lerpf(h00, h10, sx), lerpf(h01, h11, sx), sz)
	if h > 1.3:
		var crag: float = (sin(wx * 0.62 + wz * 0.41) * cos(wz * 0.55 - wx * 0.37)) * clampf((h - 1.3) * 0.16, 0.0, 0.55)
		h += crag
	return h

func get_track_surface_y(wx: float, wz: float) -> float:
	var g: Vector2i = world_to_grid(Vector3(wx, 0.0, wz))
	var t: Dictionary = engine.state["tiles"][g.y * _grid_w + g.x]
	var h: float = sample_height(wx, wz)
	if t["terrain"] == "water":
		return 1.25
	if t["terrain"] == "mountain":
		return 1.35
	return maxf(0.42, h) + 0.08

# ===== Full World Build =====
func rebuild_all() -> void:
	if engine == null or engine.state.is_empty():
		return
	_grid_w = int(engine.state["width"])
	_grid_h = int(engine.state["height"])
	_build_height_cache()
	_build_terrain_and_ocean()
	rebuild_structures()
	rebuild_infra() # rebuild_infra also clears & rebuilds nature corridors!
	clear_preview()

func _build_height_cache() -> void:
	_height_cache.resize(_grid_w * _grid_h)
	var tiles: Array = engine.state["tiles"]
	for y in range(_grid_h):
		for x in range(_grid_w):
			var t: Dictionary = tiles[y * _grid_w + x]
			var h: float = 0.62
			match String(t["terrain"]):
				"water":
					h = -1.35
				"coast":
					h = 0.38
				"grass":
					h = 0.62 + 0.14 * sin(float(x) * 0.45 + float(y) * 0.33)
				"forest":
					h = 0.78 + 0.18 * cos(float(x) * 0.52 - float(y) * 0.41)
				"hill":
					h = 2.35 if int(t["elevation"]) == 2 else 3.45
				"mountain":
					h = 5.65 + 1.25 * absf(sin(float(x) * 0.9 + float(y) * 0.7))
			if t["town_id"] != "" or t["industry_id"] != "":
				h = maxf(0.55, minf(h, 1.35))
			_height_cache[y * _grid_w + x] = h

func _clear_children(node: Node) -> void:
	for c in node.get_children():
		c.queue_free()

# ===== 1. Sculpted Photorealistic 3D Terrain + Ocean =====
func _build_terrain_and_ocean() -> void:
	_clear_children(terrain_root)

	var nx: int = _grid_w * TERRAIN_SUBDIV
	var nz: int = _grid_h * TERRAIN_SUBDIV
	var total_w: float = float(_grid_w) * TILE_SIZE
	var total_h: float = float(_grid_h) * TILE_SIZE
	var half_w: float = total_w * 0.5
	var half_h: float = total_h * 0.5

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var verts: Array[Vector3] = []
	var uvs: Array[Vector2] = []
	verts.resize((nx + 1) * (nz + 1))
	uvs.resize((nx + 1) * (nz + 1))

	for iz in range(nz + 1):
		var vz: float = -half_h + (float(iz) / float(nz)) * total_h
		for ix in range(nx + 1):
			var vx: float = -half_w + (float(ix) / float(nx)) * total_w
			var vy: float = sample_height(vx, vz)
			var idx: int = iz * (nx + 1) + ix
			verts[idx] = Vector3(vx, vy, vz)
			uvs[idx] = Vector2(vx * 0.15, vz * 0.15)

	for iz in range(nz):
		for ix in range(nx):
			var i00: int = iz * (nx + 1) + ix
			var i10: int = i00 + 1
			var i01: int = i00 + (nx + 1)
			var i11: int = i01 + 1

			st.set_uv(uvs[i00]); st.add_vertex(verts[i00])
			st.set_uv(uvs[i10]); st.add_vertex(verts[i10])
			st.set_uv(uvs[i01]); st.add_vertex(verts[i01])

			st.set_uv(uvs[i10]); st.add_vertex(verts[i10])
			st.set_uv(uvs[i11]); st.add_vertex(verts[i11])
			st.set_uv(uvs[i01]); st.add_vertex(verts[i01])

	st.generate_normals()
	st.generate_tangents()
	var terrain_mesh: ArrayMesh = st.commit()

	var terrain_mi := MeshInstance3D.new()
	terrain_mi.name = "TerrainMesh"
	terrain_mi.mesh = terrain_mesh
	terrain_mi.material_override = mat_terrain
	terrain_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	terrain_root.add_child(terrain_mi)

	var body := StaticBody3D.new()
	body.name = "TerrainCollider"
	var col := CollisionShape3D.new()
	col.shape = terrain_mesh.create_trimesh_shape()
	body.add_child(col)
	terrain_root.add_child(body)

	_build_distant_horizon_ring(half_w + 18.0)

	var ocean_plane := PlaneMesh.new()
	ocean_plane.size = Vector2(total_w * 2.8, total_h * 2.8)
	ocean_plane.subdivide_width = 88
	ocean_plane.subdivide_depth = 88

	var ocean_mi := MeshInstance3D.new()
	ocean_mi.name = "OceanWater"
	ocean_mi.mesh = ocean_plane
	ocean_mi.position = Vector3(0.0, 0.06, 0.0)
	ocean_mi.material_override = mat_water
	ocean_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	terrain_root.add_child(ocean_mi)

func _build_distant_horizon_ring(inner_r: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs: int = 72
	var outer_r: float = inner_r + 75.0
	for i in range(segs):
		var a0: float = float(i) / float(segs) * TAU
		var a1: float = float(i + 1) / float(segs) * TAU
		var p0 := Vector3(cos(a0) * inner_r, -1.6, sin(a0) * inner_r)
		var p1 := Vector3(cos(a1) * inner_r, -1.6, sin(a1) * inner_r)
		var h0: float = 5.5 + 7.2 * absf(sin(a0 * 3.0 + 0.6)) + 3.5 * cos(a0 * 7.0)
		var h1: float = 5.5 + 7.2 * absf(sin(a1 * 3.0 + 0.6)) + 3.5 * cos(a1 * 7.0)
		var q0 := Vector3(cos(a0) * outer_r, h0, sin(a0) * outer_r)
		var q1 := Vector3(cos(a1) * outer_r, h1, sin(a1) * outer_r)

		st.set_uv(Vector2(float(i), 0.0)); st.add_vertex(p0)
		st.set_uv(Vector2(float(i + 1), 0.0)); st.add_vertex(p1)
		st.set_uv(Vector2(float(i), 1.0)); st.add_vertex(q0)

		st.set_uv(Vector2(float(i + 1), 0.0)); st.add_vertex(p1)
		st.set_uv(Vector2(float(i + 1), 1.0)); st.add_vertex(q1)
		st.set_uv(Vector2(float(i), 1.0)); st.add_vertex(q0)

	st.generate_normals()
	st.generate_tangents()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat_terrain
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	terrain_root.add_child(mi)

# ===== 2. GPU-Instanced Nature with Smart Rail/Road Corridor Clearance! =====
func _make_crossed_tuft_mesh(width: float, height: float, planes: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p in range(planes):
		var ang: float = float(p) * (PI / float(planes))
		var dx: float = cos(ang) * width * 0.5
		var dz: float = sin(ang) * width * 0.5
		var v0 := Vector3(-dx, 0.0, -dz)
		var v1 := Vector3(dx, 0.0, dz)
		var v2 := Vector3(dx, height, dz)
		var v3 := Vector3(-dx, height, -dz)
		var n := Vector3(-sin(ang), 0.35, cos(ang)).normalized()

		st.set_normal(n); st.set_uv(Vector2(0.0, 1.0)); st.add_vertex(v0)
		st.set_normal(n); st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(v1)
		st.set_normal(n); st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(v2)

		st.set_normal(n); st.set_uv(Vector2(0.0, 1.0)); st.add_vertex(v0)
		st.set_normal(n); st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(v2)
		st.set_normal(n); st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(v3)
	return st.commit()

func _make_leafy_crown_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cards: Array[Dictionary] = [
		{"pos": Vector3(0.0, 1.35, 0.0), "yaw": 0.0, "tilt": 0.12, "w": 1.65, "h": 1.55},
		{"pos": Vector3(0.0, 1.35, 0.0), "yaw": 1.05, "tilt": -0.10, "w": 1.65, "h": 1.55},
		{"pos": Vector3(0.0, 1.35, 0.0), "yaw": 2.10, "tilt": 0.14, "w": 1.65, "h": 1.55},
		{"pos": Vector3(0.18, 1.78, -0.12), "yaw": 0.52, "tilt": 0.32, "w": 1.35, "h": 1.25},
		{"pos": Vector3(-0.16, 1.05, 0.16), "yaw": 1.68, "tilt": -0.22, "w": 1.48, "h": 1.20}
	]
	for c in cards:
		var basis := Basis.from_euler(Vector3(float(c["tilt"]), float(c["yaw"]), 0.0))
		var center: Vector3 = c["pos"]
		var hw: float = float(c["w"]) * 0.5
		var hh: float = float(c["h"]) * 0.5
		var v0: Vector3 = center + basis * Vector3(-hw, -hh, 0.0)
		var v1: Vector3 = center + basis * Vector3(hw, -hh, 0.0)
		var v2: Vector3 = center + basis * Vector3(hw, hh, 0.0)
		var v3: Vector3 = center + basis * Vector3(-hw, hh, 0.0)
		var n: Vector3 = (basis * Vector3(0.0, 0.4, 1.0)).normalized()

		st.set_normal(n); st.set_uv(Vector2(0.0, 1.0)); st.add_vertex(v0)
		st.set_normal(n); st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(v1)
		st.set_normal(n); st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(v2)

		st.set_normal(n); st.set_uv(Vector2(0.0, 1.0)); st.add_vertex(v0)
		st.set_normal(n); st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(v2)
		st.set_normal(n); st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(v3)
	return st.commit()

func _is_blocked_by_infra(wx: float, wz: float, clearance_r: float) -> bool:
	var g: Vector2i = world_to_grid(Vector3(wx, 0.0, wz))
	var tiles: Array = engine.state["tiles"]
	var r2: float = clearance_r * clearance_r
	for dy in [-1, 0, 1]:
		var ny: int = g.y + dy
		if ny < 0 or ny >= _grid_h: continue
		for dx in [-1, 0, 1]:
			var nx: int = g.x + dx
			if nx < 0 or nx >= _grid_w: continue
			var nt: Dictionary = tiles[ny * _grid_w + nx]
			if nt["rail_owner"] != "" or nt["road_owner"] != "" or nt["station_id"] != "" or nt["town_id"] != "" or nt["industry_id"] != "":
				var tcx: float = (float(nx) - float(_grid_w) * 0.5 + 0.5) * TILE_SIZE
				var tcz: float = (float(ny) - float(_grid_h) * 0.5 + 0.5) * TILE_SIZE
				var dist_sq: float = (wx - tcx) * (wx - tcx) + (wz - tcz) * (wz - tcz)
				if dist_sq < r2:
					return true
	return false

func _build_nature_multimeshes() -> void:
	_clear_children(nature_root)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(engine.state["config"]["seed"]) + 777

	var tree_transforms: Array[Transform3D] = []
	var tree_colors: Array[Color] = []
	var grass_transforms: Array[Transform3D] = []
	var grass_colors: Array[Color] = []
	var rock_transforms: Array[Transform3D] = []

	var tiles: Array = engine.state["tiles"]
	for y in range(_grid_h):
		for x in range(_grid_w):
			var t: Dictionary = tiles[y * _grid_w + x]
			var terr: String = t["terrain"]
			if terr == "water" or t["town_id"] != "" or t["industry_id"] != "" or t["station_id"] != "":
				continue
			var cx: float = (float(x) - float(_grid_w) * 0.5 + 0.5) * TILE_SIZE
			var cz: float = (float(y) - float(_grid_h) * 0.5 + 0.5) * TILE_SIZE

			# Dense Leafy Botanical Trees (guaranteed clear of all rail/road/station corridors!)
			var tree_count: int = 8 if terr == "forest" else (2 if terr == "hill" else (1 if (terr == "grass" and rng.randf() < 0.25) else 0))
			if t["rail_owner"] != "" or t["road_owner"] != "":
				tree_count = 0
			for _i in range(tree_count):
				var ox: float = rng.randf_range(-1.75, 1.75)
				var oz: float = rng.randf_range(-1.75, 1.75)
				var tx: float = cx + ox
				var tz: float = cz + oz
				if _is_blocked_by_infra(tx, tz, 2.95):
					continue
				var wy: float = sample_height(tx, tz)
				if wy < 0.38 or wy > 3.6:
					continue
				var sc: float = rng.randf_range(0.74, 1.44)
				var xf := Transform3D(Basis.from_euler(Vector3(rng.randf_range(-0.06, 0.06), rng.randf_range(0.0, TAU), rng.randf_range(-0.06, 0.06))).scaled(Vector3(sc, sc * rng.randf_range(0.88, 1.18), sc)), Vector3(tx, wy - 0.06, tz))
				tree_transforms.append(xf)
				var hue_pick: float = rng.randf()
				if hue_pick < 0.65:
					tree_colors.append(Color(rng.randf_range(0.75, 1.05), rng.randf_range(0.88, 1.12), rng.randf_range(0.72, 0.92)))
				elif hue_pick < 0.88:
					tree_colors.append(Color(0.65, 0.88, 0.58))
				else:
					tree_colors.append(Color(1.05, 0.86, 0.48))

			# Wind-Swaying 3D Wild Grass & Wildflower Tufts lining track embankments cleanly
			var tuft_count: int = 24 if (terr == "grass" or terr == "forest") else (18 if terr == "hill" else 0)
			if t["rail_owner"] != "" or t["road_owner"] != "":
				tuft_count = 8
			for _g in range(tuft_count):
				var gx: float = cx + rng.randf_range(-1.95, 1.95)
				var gz: float = cz + rng.randf_range(-1.95, 1.95)
				if _is_blocked_by_infra(gx, gz, 1.45):
					continue
				var gy: float = sample_height(gx, gz)
				if gy < 0.42 or gy > 3.2:
					continue
				var gs: float = rng.randf_range(0.55, 1.25)
				var gxf := Transform3D(Basis.from_euler(Vector3(0.0, rng.randf_range(0.0, TAU), 0.0)).scaled(Vector3(gs, gs * rng.randf_range(0.8, 1.35), gs)), Vector3(gx, gy - 0.04, gz))
				grass_transforms.append(gxf)
				grass_colors.append(Color(rng.randf_range(0.82, 1.12), rng.randf_range(0.90, 1.15), rng.randf_range(0.76, 1.02)))

			# Craggy Dolomite Boulders along hills & peaks
			if terr == "mountain" or (terr == "hill" and rng.randf() < 0.45):
				for _r in range(3):
					var rx: float = cx + rng.randf_range(-1.6, 1.6)
					var rz: float = cz + rng.randf_range(-1.6, 1.6)
					if _is_blocked_by_infra(rx, rz, 2.4):
						continue
					var ry: float = sample_height(rx, rz)
					var rs: float = rng.randf_range(0.35, 0.92)
					rock_transforms.append(Transform3D(Basis.from_euler(Vector3(rng.randf_range(0.0, TAU), rng.randf_range(0.0, TAU), rng.randf_range(0.0, TAU))).scaled(Vector3(rs * 1.3, rs * 0.78, rs)), Vector3(rx, ry - 0.12, rz)))

	# Spawn Photorealistic Textured-Bark Tree Trunks MultiMesh
	if not tree_transforms.is_empty():
		var trunk_mesh := CylinderMesh.new()
		trunk_mesh.top_radius = 0.075
		trunk_mesh.bottom_radius = 0.165
		trunk_mesh.height = 1.28
		trunk_mesh.radial_segments = 9

		var mm_trunk := MultiMesh.new()
		mm_trunk.transform_format = MultiMesh.TRANSFORM_3D
		mm_trunk.mesh = trunk_mesh
		mm_trunk.instance_count = tree_transforms.size()
		for i in range(tree_transforms.size()):
			var txf: Transform3D = tree_transforms[i]
			txf.origin += Vector3(0.0, 0.56 * txf.basis.get_scale().y, 0.0)
			mm_trunk.set_instance_transform(i, txf)
		var mmi_trunk := MultiMeshInstance3D.new()
		mmi_trunk.multimesh = mm_trunk
		mmi_trunk.material_override = mat_bark
		nature_root.add_child(mmi_trunk)

		var mm_crown := MultiMesh.new()
		mm_crown.transform_format = MultiMesh.TRANSFORM_3D
		mm_crown.use_colors = true
		mm_crown.mesh = _make_leafy_crown_mesh()
		mm_crown.instance_count = tree_transforms.size()
		for i in range(tree_transforms.size()):
			mm_crown.set_instance_transform(i, tree_transforms[i])
			mm_crown.set_instance_color(i, tree_colors[i])
		var mmi_crown := MultiMeshInstance3D.new()
		mmi_crown.multimesh = mm_crown
		mmi_crown.material_override = mat_leaves
		nature_root.add_child(mmi_crown)

	if not grass_transforms.is_empty():
		var mm_grass := MultiMesh.new()
		mm_grass.transform_format = MultiMesh.TRANSFORM_3D
		mm_grass.use_colors = true
		mm_grass.mesh = _make_crossed_tuft_mesh(0.58, 0.44, 3)
		mm_grass.instance_count = grass_transforms.size()
		for i in range(grass_transforms.size()):
			mm_grass.set_instance_transform(i, grass_transforms[i])
			mm_grass.set_instance_color(i, grass_colors[i])
		var mmi_grass := MultiMeshInstance3D.new()
		mmi_grass.multimesh = mm_grass
		mmi_grass.material_override = mat_grass_tuft
		mmi_grass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		nature_root.add_child(mmi_grass)

	if not rock_transforms.is_empty():
		var rock_mesh := SphereMesh.new()
		rock_mesh.radius = 0.55; rock_mesh.height = 0.85; rock_mesh.radial_segments = 7; rock_mesh.rings = 4
		var rock_mat := StandardMaterial3D.new()
		rock_mat.albedo_texture = tex_cliff_albedo
		rock_mat.albedo_color = Color("#746f69")
		rock_mat.normal_enabled = true
		rock_mat.normal_texture = tex_cliff_normal
		rock_mat.roughness = 0.90

		var mm_rock := MultiMesh.new()
		mm_rock.transform_format = MultiMesh.TRANSFORM_3D
		mm_rock.mesh = rock_mesh
		mm_rock.instance_count = rock_transforms.size()
		for i in range(rock_transforms.size()):
			mm_rock.set_instance_transform(i, rock_transforms[i])
		var mmi_rock := MultiMeshInstance3D.new()
		mmi_rock.multimesh = mm_rock
		mmi_rock.material_override = rock_mat
		nature_root.add_child(mmi_rock)

# ===== 3. Global 3D Metropolis Cities, 16 Bespoke Industries & 5 Station Types =====
func rebuild_structures() -> void:
	if engine == null or engine.state.is_empty():
		return
	_clear_children(structures_root)
	_animated_rotors.clear()

	for town in engine.state["towns"]:
		_spawn_global_city(town)
	for ind in engine.state["industries"]:
		_spawn_industry(ind)
	for st in engine.state["stations"]:
		_spawn_station(st)

func _add_box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material, rot_y: float = 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.position = pos
	mi.rotation.y = rot_y
	mi.material_override = mat
	parent.add_child(mi)
	return mi

func _add_prism(parent: Node3D, size: Vector3, pos: Vector3, mat: Material, rot_y: float = 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var pm := PrismMesh.new()
	pm.size = size
	mi.mesh = pm
	mi.position = pos
	mi.rotation.y = rot_y
	mi.material_override = mat
	parent.add_child(mi)
	return mi

func _add_cyl(parent: Node3D, r_top: float, r_bot: float, h: float, pos: Vector3, mat: Material, segs: int = 12) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r_top; cm.bottom_radius = r_bot; cm.height = h; cm.radial_segments = segs
	mi.mesh = cm
	mi.position = pos
	mi.material_override = mat
	parent.add_child(mi)
	return mi

func _add_label(parent: Node3D, text: String, pos: Vector3, col: Color = Color.WHITE, font_sz: int = 40) -> Label3D:
	var lbl := Label3D.new()
	lbl.text = text
	lbl.position = pos
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.no_depth_test = false
	lbl.font_size = font_sz
	lbl.pixel_size = 0.0082
	lbl.visibility_range_begin = 9.0
	lbl.visibility_range_begin_margin = 3.0
	lbl.visibility_range_end = 85.0
	lbl.visibility_range_end_margin = 10.0
	lbl.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	lbl.modulate = col
	lbl.outline_size = 9
	lbl.outline_modulate = Color(0.03, 0.06, 0.12, 0.92)
	parent.add_child(lbl)
	return lbl

func _spawn_global_city(town: Dictionary) -> void:
	var root := Node3D.new()
	var base: Vector3 = grid_to_world(float(town["x"]), float(town["y"]))
	root.position = base
	structures_root.add_child(root)

	var pop: int = int(town["population"])
	var era_style: int = int(town["era_style"])
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(town["id"])

	# Low-profile architectural cobblestone plaza
	_add_cyl(root, TILE_SIZE * 0.82, TILE_SIZE * 0.94, 0.14, Vector3(0.0, 0.01, 0.0), mat_concrete, 12)

	var roof_terra := StandardMaterial3D.new()
	roof_terra.albedo_color = Color("#9b4832")
	roof_terra.roughness = 0.82

	var roof_slate := StandardMaterial3D.new()
	roof_slate.albedo_color = Color("#465362")
	roof_slate.roughness = 0.78

	# Dense 22~30 building global metropolis (downtown skyscrapers + pitched-roof European residential ring)
	var b_count: int = clampi(22 + int(pop / 850), 22, 32)
	for i in range(b_count):
		var ring: float = 0.35 + (float(i) / float(b_count)) * 3.25
		var ang: float = float(i) * 2.39996 + rng.randf_range(-0.22, 0.22)
		var bx: float = cos(ang) * ring
		var bz: float = sin(ang) * ring
		var is_core: bool = ring < 1.55
		var bw: float = rng.randf_range(0.56, 0.98)
		var bd: float = rng.randf_range(0.56, 0.98)
		var bh: float = rng.randf_range(2.4, 4.7) if is_core else rng.randf_range(0.75, 1.85)
		if era_style >= 3 and is_core:
			bh *= 1.32

		var use_glass: bool = (is_core and (era_style >= 2 or i % 2 == 0)) or (era_style >= 4 and rng.randf() < 0.65)
		var mat: Material = mat_glass_facade if use_glass else mat_stone_facade
		var ground_off: float = sample_height(base.x + bx, base.z + bz) - base.y
		var b_rot: float = 0.0 if is_core else (PI * 0.5 if i % 2 == 0 else 0.0)
		_add_box(root, Vector3(bw, bh, bd), Vector3(bx, ground_off + bh * 0.5, bz), mat, b_rot)

		# Peaked European gable roof on suburban residential townhouses!
		if not is_core and not use_glass:
			var rmat: Material = roof_terra if (i % 3 != 0) else roof_slate
			_add_prism(root, Vector3(bw * 1.06, 0.38, bd * 1.04), Vector3(bx, ground_off + bh + 0.19, bz), rmat, b_rot)

		if bh > 2.8:
			_add_box(root, Vector3(bw * 0.68, 0.45, bd * 0.68), Vector3(bx, ground_off + bh + 0.22, bz), mat_steel_dark)
			if i < 2:
				_add_cyl(root, 0.02, 0.05, 1.15, Vector3(bx, ground_off + bh + 0.98, bz), mat_steel_dark, 6)
				_add_box(root, Vector3(0.09, 0.09, 0.09), Vector3(bx, ground_off + bh + 1.56, bz), mat_hazard)

	for k in range(8):
		var la: float = float(k) * (TAU / 8.0)
		var lx: float = cos(la) * 2.95
		var lz: float = sin(la) * 2.95
		var ly: float = sample_height(base.x + lx, base.z + lz) - base.y
		_add_cyl(root, 0.03, 0.04, 0.68, Vector3(lx, ly + 0.34, lz), mat_steel_dark, 6)
		_add_box(root, Vector3(0.11, 0.08, 0.11), Vector3(lx, ly + 0.68, lz), mat_night_lamp)

	var pop_str: String = "%.1fK" % (float(pop) / 1000.0)
	_add_label(root, "%s  ·  %s" % [town["name"], pop_str], Vector3(0.0, 5.8, 0.0), Color("#f8fafc"), 46)

func _spawn_industry(ind: Dictionary) -> void:
	var root := Node3D.new()
	var base: Vector3 = grid_to_world(float(ind["x"]), float(ind["y"]))
	root.position = base
	structures_root.add_child(root)

	var kind: String = String(ind["kind"])
	var def: Dictionary = GameData.INDUSTRIES[kind]
	var accent_mat := StandardMaterial3D.new()
	accent_mat.albedo_color = def["color"]
	accent_mat.roughness = 0.52
	accent_mat.metallic = 0.38

	_add_box(root, Vector3(TILE_SIZE * 0.92, 0.22, TILE_SIZE * 0.92), Vector3(0.0, 0.06, 0.0), mat_concrete)

	match kind:
		"coal_mine", "iron_mine", "lithium_mine", "silicon_quarry":
			_add_box(root, Vector3(1.1, 1.15, 0.95), Vector3(-0.6, 0.72, -0.4), accent_mat)
			_add_box(root, Vector3(0.18, 2.35, 0.18), Vector3(0.55, 1.32, -0.5), mat_steel_dark)
			_add_box(root, Vector3(0.18, 2.35, 0.18), Vector3(1.05, 1.32, -0.5), mat_steel_dark)
			_add_box(root, Vector3(0.75, 0.18, 0.35), Vector3(0.8, 2.42, -0.5), mat_steel_dark)
			_add_cyl(root, 0.15, 0.85, 0.78, Vector3(0.55, 0.54, 0.75), accent_mat, 8)
		"steel_mill":
			_add_box(root, Vector3(2.4, 1.1, 1.35), Vector3(-0.15, 0.7, 0.45), accent_mat)
			_add_cyl(root, 0.28, 0.38, 2.8, Vector3(-0.8, 1.55, -0.7), mat_steel_dark, 10)
			_add_cyl(root, 0.28, 0.38, 2.8, Vector3(0.3, 1.55, -0.7), mat_steel_dark, 10)
			var molten := StandardMaterial3D.new()
			molten.albedo_color = Color("#fb923c")
			molten.emission_enabled = true; molten.emission = Color("#f97316"); molten.emission_energy_multiplier = 2.6
			_add_box(root, Vector3(0.9, 0.35, 0.25), Vector3(-0.15, 0.45, 1.12), molten)
			_spawn_smoke_emitter(root, Vector3(-0.8, 3.0, -0.7), Color(0.85, 0.85, 0.88, 0.5))
		"oil_rig", "refinery":
			_add_cyl(root, 0.62, 0.62, 1.05, Vector3(-0.75, 0.68, 0.55), mat_concrete, 14)
			_add_cyl(root, 0.55, 0.55, 0.95, Vector3(0.65, 0.63, 0.65), mat_concrete, 14)
			_add_cyl(root, 0.26, 0.32, 2.65, Vector3(0.0, 1.48, -0.65), accent_mat, 10)
			var flare := StandardMaterial3D.new()
			flare.albedo_color = Color("#fde047")
			flare.emission_enabled = true; flare.emission = Color("#f59e0b"); flare.emission_energy_multiplier = 2.8
			_add_box(root, Vector3(0.16, 0.28, 0.16), Vector3(0.0, 2.95, -0.65), flare)
		"hydrogen_plant":
			_add_box(root, Vector3(1.9, 0.95, 1.4), Vector3(-0.45, 0.62, 0.3), mat_concrete)
			var h2_glow := StandardMaterial3D.new()
			h2_glow.albedo_color = Color("#22d3ee")
			h2_glow.emission_enabled = true; h2_glow.emission = Color("#06b6d4"); h2_glow.emission_energy_multiplier = 2.0
			_add_box(root, Vector3(1.94, 0.12, 1.44), Vector3(-0.45, 1.08, 0.3), h2_glow)
			_add_cyl(root, 0.07, 0.14, 3.2, Vector3(1.05, 1.75, -0.7), mat_concrete, 8)
			var hub := Node3D.new(); hub.position = Vector3(1.05, 3.25, -0.56); root.add_child(hub)
			for b in range(3):
				var blade := _add_box(hub, Vector3(0.11, 1.15, 0.04), Vector3.ZERO, mat_concrete)
				var ang: float = float(b) * (TAU / 3.0)
				blade.rotation.z = ang
				blade.position = Vector3(-sin(ang) * 0.55, cos(ang) * 0.55, 0.0)
			_animated_rotors.append(hub)
		"semi_fab", "biolab", "gigafactory", "ev_plant":
			_add_box(root, Vector3(2.85, 1.18, 2.1), Vector3(0.0, 0.74, 0.0), mat_concrete)
			_add_box(root, Vector3(2.90, 0.14, 2.14), Vector3(0.0, 1.32, 0.0), accent_mat)
			_add_box(root, Vector3(1.2, 0.55, 1.2), Vector3(-0.5, 1.62, -0.2), mat_glass_facade)
		"container_hub", "fulfillment":
			var cols: Array[Color] = [Color("#ef4444"), Color("#0284c7"), Color("#f59e0b"), Color("#10b981")]
			for ci in range(4):
				var cm := StandardMaterial3D.new(); cm.albedo_color = cols[ci]; cm.roughness = 0.65
				_add_box(root, Vector3(1.25, 0.42, 0.46), Vector3(-0.55, 0.38 + float(ci / 2) * 0.44, -0.6 + float(ci % 2) * 0.58), cm)
			_add_box(root, Vector3(0.16, 2.1, 0.16), Vector3(0.95, 1.2, -0.9), accent_mat)
			_add_box(root, Vector3(0.16, 2.1, 0.16), Vector3(0.95, 1.2, 0.9), accent_mat)
			_add_box(root, Vector3(1.9, 0.22, 2.1), Vector3(0.45, 2.25, 0.0), accent_mat)
		_:
			_add_box(root, Vector3(2.3, 1.05, 1.6), Vector3(0.0, 0.68, 0.0), accent_mat)
			_add_cyl(root, 0.16, 0.22, 2.1, Vector3(0.9, 1.2, -0.6), mat_steel_dark, 8)
			_spawn_smoke_emitter(root, Vector3(0.9, 2.3, -0.6), Color(0.92, 0.92, 0.95, 0.4))

	var lv: int = int(ind["level"])
	var own_pct: int = int(ind["owner_shares"].get("player", 0))
	var tag: String = "%s (Lv.%d)" % [def["name"], lv]
	if own_pct > 0:
		tag += " · %d%%" % own_pct
	_add_label(root, tag, Vector3(0.0, 3.6, 0.0), Color("#fde68a") if own_pct > 0 else Color("#e2e8f0"), 34)

func _spawn_smoke_emitter(parent: Node3D, pos: Vector3, col: Color) -> void:
	var p := GPUParticles3D.new()
	p.position = pos; p.amount = 14; p.lifetime = 2.6; p.preprocess = 1.0
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0.25, 1.0, 0.12); pm.spread = 16.0
	pm.initial_velocity_min = 0.55; pm.initial_velocity_max = 1.1
	pm.gravity = Vector3(0.18, 0.22, 0.0); pm.scale_min = 0.22; pm.scale_max = 0.68; pm.color = col
	p.process_material = pm
	var sm := SphereMesh.new(); sm.radius = 0.24; sm.height = 0.48; sm.radial_segments = 8; sm.rings = 5
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(col.r, col.g, col.b, 0.28)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	sm.material = mat
	p.draw_pass_1 = sm
	parent.add_child(p)

func _spawn_station(st: Dictionary) -> void:
	var root := Node3D.new()
	var base: Vector3 = grid_to_world(float(st["x"]), float(st["y"]))
	base.y = maxf(0.42, base.y)
	root.position = base
	structures_root.add_child(root)

	var comp: Dictionary = engine.get_company(st["owner_id"])
	var team_col: Color = comp.get("color", Color("#0ea5e9"))
	var team_mat := StandardMaterial3D.new()
	team_mat.albedo_color = team_col; team_mat.roughness = 0.35; team_mat.metallic = 0.45

	var glass_roof_mat := StandardMaterial3D.new()
	glass_roof_mat.albedo_color = Color(0.75, 0.88, 0.96, 0.36)
	glass_roof_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass_roof_mat.roughness = 0.18; glass_roof_mat.metallic = 0.15

	match String(st["kind"]):
		"rail":
			_add_box(root, Vector3(TILE_SIZE * 0.95, 0.18, TILE_SIZE * 0.92), Vector3(0.0, 0.09, 0.0), mat_concrete)
			_add_box(root, Vector3(TILE_SIZE * 0.92, 0.26, 0.85), Vector3(0.0, 0.28, -1.25), mat_concrete)
			_add_box(root, Vector3(TILE_SIZE * 0.92, 0.26, 0.85), Vector3(0.0, 0.28, 1.25), mat_concrete)
			_add_box(root, Vector3(TILE_SIZE * 0.92, 0.08, 1.45), Vector3(0.0, 0.16, 0.0), mat_rail_bed)
			for px in [-1.45, 0.0, 1.45]:
				_add_box(root, Vector3(0.12, 1.35, 0.12), Vector3(px, 0.95, -1.45), mat_steel_dark)
				_add_box(root, Vector3(0.12, 1.35, 0.12), Vector3(px, 0.95, 1.45), mat_steel_dark)
				_add_box(root, Vector3(0.14, 0.14, 3.05), Vector3(px, 1.65, 0.0), mat_steel_dark)
			_add_box(root, Vector3(TILE_SIZE * 0.88, 0.09, 3.0), Vector3(0.0, 1.72, 0.0), glass_roof_mat)
			_add_box(root, Vector3(TILE_SIZE * 0.90, 0.18, 0.14), Vector3(0.0, 1.68, 1.52), team_mat)
			_add_box(root, Vector3(TILE_SIZE * 0.90, 0.18, 0.14), Vector3(0.0, 1.68, -1.52), team_mat)
			# Warm station platform lamps
			_add_box(root, Vector3(0.16, 0.08, 0.16), Vector3(-0.9, 1.58, 0.0), mat_night_lamp)
			_add_box(root, Vector3(0.16, 0.08, 0.16), Vector3(0.9, 1.58, 0.0), mat_night_lamp)
		"road":
			_add_box(root, Vector3(TILE_SIZE * 0.92, 0.16, TILE_SIZE * 0.92), Vector3(0.0, 0.08, 0.0), mat_road)
			_add_box(root, Vector3(2.4, 0.95, 1.2), Vector3(0.0, 0.62, -0.95), mat_concrete)
			_add_box(root, Vector3(2.46, 0.18, 1.24), Vector3(0.0, 1.12, -0.95), team_mat)
		"port":
			_add_box(root, Vector3(TILE_SIZE * 1.15, 0.45, TILE_SIZE * 1.15), Vector3(0.0, 0.12, 0.0), mat_concrete)
			_add_box(root, Vector3(0.18, 2.3, 0.18), Vector3(-0.7, 1.35, -0.7), team_mat)
			_add_box(root, Vector3(0.18, 2.3, 0.18), Vector3(-0.7, 1.35, 0.7), team_mat)
			_add_box(root, Vector3(2.9, 0.24, 1.6), Vector3(0.35, 2.45, 0.0), team_mat)
		"airport":
			_add_box(root, Vector3(TILE_SIZE * 1.75, 0.18, TILE_SIZE * 1.25), Vector3(0.0, 0.09, 0.0), mat_road)
			_add_box(root, Vector3(2.8, 0.92, 1.1), Vector3(-0.4, 0.62, -1.25), mat_glass_facade)
			_add_box(root, Vector3(2.86, 0.16, 1.16), Vector3(-0.4, 1.12, -1.25), team_mat)
			_add_cyl(root, 0.26, 0.34, 2.2, Vector3(1.85, 1.25, -1.3), mat_concrete, 10)
			_add_cyl(root, 0.52, 0.38, 0.48, Vector3(1.85, 2.45, -1.3), mat_glass_facade, 10)
			var radar := Node3D.new(); radar.position = Vector3(1.85, 2.86, -1.3); root.add_child(radar)
			_add_box(radar, Vector3(0.75, 0.16, 0.08), Vector3.ZERO, team_mat)
			_animated_rotors.append(radar)
		"hyperloop":
			_add_box(root, Vector3(TILE_SIZE * 1.1, 0.24, TILE_SIZE * 1.1), Vector3(0.0, 0.12, 0.0), mat_steel_dark)
			_add_cyl(root, 1.35, 1.55, 1.45, Vector3(0.0, 0.85, 0.0), mat_hyper_tube, 16)
			_add_box(root, Vector3(TILE_SIZE * 1.05, 0.18, 0.32), Vector3(0.0, 1.65, 0.0), team_mat)

	_add_label(root, st["name"], Vector3(0.0, 3.0, 0.0), team_col.lightened(0.45), 32)

# ===== 4. Smooth Curved Spline Rails, Twin Steel Tracks, Catenaries, Arch Bridges & Tunnels =====
func rebuild_infra() -> void:
	if engine == null or engine.state.is_empty():
		return
	_clear_children(infra_root)

	# Automatically clear trees & boulders along every newly built track/road corridor!
	_build_nature_multimeshes()

	# 1. Build tile-level bridges, tunnels, damaged beacons, roads, and non-route rail stubs
	var route_tiles: Dictionary = {}
	for r in engine.state["routes"]:
		if r["mode"] == "rail" or r["mode"] == "hyperloop":
			for p in r["path"]:
				route_tiles[Vector2i(int(round(p.x)), int(round(p.y)))] = true

	var tiles: Array = engine.state["tiles"]
	for y in range(_grid_h):
		for x in range(_grid_w):
			var t: Dictionary = tiles[y * _grid_w + x]
			if t["rail_owner"] == "" and t["road_owner"] == "":
				continue
			var pos: Vector3 = grid_to_world(float(x), float(y))
			pos.y = get_track_surface_y(pos.x, pos.z)

			if t["rail_owner"] != "":
				var owner: String = t["rail_owner"]
				var lvl: int = int(t["rail_level"])
				var conns: Array[Vector2i] = _get_owner_neighbors(x, y, "rail", owner)
				var is_spline_covered: bool = route_tiles.has(Vector2i(x, y))
				_build_tile_track(pos, t, conns, lvl, is_spline_covered)

			if t["road_owner"] != "":
				var rowner: String = t["road_owner"]
				var rconns: Array[Vector2i] = _get_owner_neighbors(x, y, "road", rowner)
				_build_tile_road(pos, t, rconns)

	# 2. Extrude TRUE SMOOTH CURVED 3D BALLAST + TWIN GLEAMING STEEL RAILS + CATENARY POLES along every active route!
	for r in engine.state["routes"]:
		if r["mode"] == "rail" or r["mode"] == "hyperloop":
			_build_smooth_spline_corridor(r)

func _build_smooth_spline_corridor(route: Dictionary) -> void:
	var pts: Array = route["path"]
	var n: int = pts.size()
	if n < 2:
		return

	var curve := Curve3D.new()
	var wpts: Array[Vector3] = []
	for i in range(n):
		var gp: Vector2 = pts[i]
		var wp: Vector3 = grid_to_world(gp.x, gp.y)
		wp.y = get_track_surface_y(wp.x, wp.z)
		wpts.append(wp)

	for i in range(n):
		var p: Vector3 = wpts[i]
		var prev_p: Vector3 = wpts[maxi(0, i - 1)]
		var next_p: Vector3 = wpts[mini(n - 1, i + 1)]
		var tang: Vector3 = (next_p - prev_p) * 0.24
		if i == 0 or i == n - 1:
			tang = Vector3.ZERO
		curve.add_point(p, -tang, tang)

	var total_len: float = curve.get_baked_length()
	if total_len < 0.5:
		return

	var is_hyper: bool = (route["mode"] == "hyperloop")
	var step_m: float = 0.85
	var samples: int = maxi(4, int(ceil(total_len / step_m)))

	var st_bed := SurfaceTool.new()
	st_bed.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_rails := SurfaceTool.new()
	st_rails.begin(Mesh.PRIMITIVE_TRIANGLES)

	var half_bed: float = 0.84
	var rail_gauge: float = 0.34
	var rail_half_w: float = 0.058
	var rail_y: float = 0.24

	var prev_pos := Vector3.ZERO
	var prev_right := Vector3.RIGHT

	for i in range(samples + 1):
		var s: float = minf(total_len, float(i) / float(samples) * total_len)
		var p: Vector3 = curve.sample_baked(s)
		var p_a: Vector3 = curve.sample_baked(maxf(0.0, s - 0.35))
		var p_b: Vector3 = curve.sample_baked(minf(total_len, s + 0.35))
		var fwd: Vector3 = (p_b - p_a).normalized()
		if fwd.length_squared() < 0.001:
			fwd = Vector3.FORWARD
		var right: Vector3 = fwd.cross(Vector3.UP).normalized()

		if i > 0:
			var v0: float = float(i - 1) * 0.55
			var v1: float = float(i) * 0.55
			# Ballast Ribbon Top Face (proper clockwise upward winding!)
			var b00: Vector3 = prev_pos - prev_right * half_bed + Vector3(0.0, 0.16, 0.0)
			var b10: Vector3 = prev_pos + prev_right * half_bed + Vector3(0.0, 0.16, 0.0)
			var b01: Vector3 = p - right * half_bed + Vector3(0.0, 0.16, 0.0)
			var b11: Vector3 = p + right * half_bed + Vector3(0.0, 0.16, 0.0)
			_emit_quad(st_bed, b00, b10, b11, b01, Vector3.UP, v0, v1)

			# Sloped granite embankment skirts down to terrain
			var sk_l0: Vector3 = prev_pos - prev_right * (half_bed + 0.42) + Vector3(0.0, -0.45, 0.0)
			var sk_l1: Vector3 = p - right * (half_bed + 0.42) + Vector3(0.0, -0.45, 0.0)
			_emit_quad(st_bed, sk_l0, b00, b01, sk_l1, -right, v0, v1)
			var sk_r0: Vector3 = prev_pos + prev_right * (half_bed + 0.42) + Vector3(0.0, -0.45, 0.0)
			var sk_r1: Vector3 = p + right * (half_bed + 0.42) + Vector3(0.0, -0.45, 0.0)
			_emit_quad(st_bed, b10, sk_r0, sk_r1, b11, right, v0, v1)

			# Twin Raised Gleaming Metallic Steel Rails!
			for side in [-rail_gauge, rail_gauge]:
				var r00: Vector3 = prev_pos + prev_right * (side - rail_half_w) + Vector3(0.0, rail_y, 0.0)
				var r10: Vector3 = prev_pos + prev_right * (side + rail_half_w) + Vector3(0.0, rail_y, 0.0)
				var r01: Vector3 = p + right * (side - rail_half_w) + Vector3(0.0, rail_y, 0.0)
				var r11: Vector3 = p + right * (side + rail_half_w) + Vector3(0.0, rail_y, 0.0)
				_emit_quad(st_rails, r00, r10, r11, r01, Vector3.UP, v0, v1)

		# Overhead Electric Catenary Gantry Masts strictly plumb vertical & deeply grounded on slopes!
		if not is_hyper and int(engine.state["era"]) >= 2 and i > 2 and i < samples - 2 and i % 9 == 0:
			var fwd_flat := Vector3(fwd.x, 0.0, fwd.z)
			if fwd_flat.length_squared() > 0.001:
				var mast := Node3D.new()
				infra_root.add_child(mast)
				mast.look_at_from_position(p, p + fwd_flat.normalized(), Vector3.UP)
				_add_box(mast, Vector3(0.08, 2.85, 0.08), Vector3(1.42, 0.98, 0.0), mat_steel_dark)
				_add_box(mast, Vector3(1.78, 0.055, 0.06), Vector3(0.58, 2.38, 0.0), mat_steel_dark)

		prev_pos = p
		prev_right = right

	st_bed.generate_normals()
	st_bed.generate_tangents()
	var mi_bed := MeshInstance3D.new()
	mi_bed.mesh = st_bed.commit()
	mi_bed.material_override = mat_hyper_tube if is_hyper else mat_rail_bed
	infra_root.add_child(mi_bed)

	st_rails.generate_normals()
	var mi_rails := MeshInstance3D.new()
	mi_rails.mesh = st_rails.commit()
	mi_rails.material_override = mat_steel_rail
	infra_root.add_child(mi_rails)

func _emit_quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, nrm: Vector3, v0: float, v1: float) -> void:
	# Clockwise front-face winding for Godot 4 SurfaceTool (+Y upward visible!)
	st.set_normal(nrm); st.set_uv(Vector2(0.0, v0)); st.add_vertex(a)
	st.set_normal(nrm); st.set_uv(Vector2(0.0, v1)); st.add_vertex(d)
	st.set_normal(nrm); st.set_uv(Vector2(1.0, v1)); st.add_vertex(c)
	st.set_normal(nrm); st.set_uv(Vector2(0.0, v0)); st.add_vertex(a)
	st.set_normal(nrm); st.set_uv(Vector2(1.0, v1)); st.add_vertex(c)
	st.set_normal(nrm); st.set_uv(Vector2(1.0, v0)); st.add_vertex(b)

func _get_owner_neighbors(x: int, y: int, kind: String, owner: String) -> Array[Vector2i]:
	var res: Array[Vector2i] = []
	var tiles: Array = engine.state["tiles"]
	for d in SmartPathfinder.DIRS:
		var nx: int = x + d.x; var ny: int = y + d.y
		if nx < 0 or ny < 0 or nx >= _grid_w or ny >= _grid_h: continue
		var nt: Dictionary = tiles[ny * _grid_w + nx]
		if kind == "rail" and nt["rail_owner"] == owner: res.append(d)
		elif kind == "road" and nt["road_owner"] == owner: res.append(d)
	return res

func _dominant_axis_rot(conns: Array[Vector2i]) -> float:
	var h_cnt: int = 0
	var v_cnt: int = 0
	for d in conns:
		if d.x != 0: h_cnt += 1
		if d.y != 0: v_cnt += 1
	return PI * 0.5 if h_cnt >= v_cnt else 0.0

func _build_tile_track(pos: Vector3, t: Dictionary, conns: Array[Vector2i], lvl: int, is_spline_covered: bool) -> void:
	var root := Node3D.new()
	root.position = pos
	infra_root.add_child(root)

	var is_bridge: bool = String(t["bridge"]) != ""
	var is_tunnel: bool = String(t["tunnel"]) != ""
	var is_damaged: bool = bool(t["damaged"])
	var track_w: float = 1.65 if lvl == 2 else 1.08
	var mat: Material = mat_hyper_tube if lvl == 3 else mat_rail_bed

	# Only draw flat grid track segments if not already covered by our smooth Curve3D extruded spline!
	if not is_spline_covered:
		_add_box(root, Vector3(track_w, 0.14, track_w), Vector3(0.0, 0.05, 0.0), mat)
		var dirs_to_draw: Array = conns if not conns.is_empty() else [Vector2i(1, 0), Vector2i(-1, 0)]
		for d in dirs_to_draw:
			var seg_len: float = TILE_SIZE * 0.52
			var offset := Vector3(float(d.x) * TILE_SIZE * 0.26, 0.05, float(d.y) * TILE_SIZE * 0.26)
			var rot_y: float = 0.0 if d.y != 0 else PI * 0.5
			if lvl == 3:
				var tube := _add_cyl(root, 0.48, 0.48, seg_len, offset + Vector3(0.0, 0.46, 0.0), mat_hyper_tube, 10)
				tube.rotation.x = PI * 0.5; tube.rotation.y = rot_y
			else:
				_add_box(root, Vector3(track_w, 0.14, seg_len), offset, mat_rail_bed, rot_y)
				# Raised gleaming steel rails on stubs too!
				var r_node := Node3D.new(); r_node.position = offset; r_node.rotation.y = rot_y; root.add_child(r_node)
				_add_box(r_node, Vector3(0.08, 0.05, seg_len), Vector3(-0.28, 0.09, 0.0), mat_steel_rail)
				_add_box(r_node, Vector3(0.08, 0.05, seg_len), Vector3(0.28, 0.09, 0.0), mat_steel_rail)

	# 3D Parabolic Steel Truss Arch Bridge over water tiles (always aligned along dominant axis!)
	if is_bridge:
		var b_node := Node3D.new()
		b_node.rotation.y = _dominant_axis_rot(conns)
		root.add_child(b_node)
		_add_box(b_node, Vector3(2.25, 0.28, TILE_SIZE), Vector3(0.0, -0.14, 0.0), mat_concrete)
		_add_cyl(b_node, 0.36, 0.50, 3.0, Vector3(0.0, -1.6, 0.0), mat_concrete, 10)
		for sx in [-1.02, 1.02]:
			# Vertical truss posts & parabolic arch chords
			for pz in [-1.5, -0.5, 0.5, 1.5]:
				var arch_h: float = 1.25 - absf(pz) * 0.28
				_add_box(b_node, Vector3(0.11, arch_h, 0.11), Vector3(sx, arch_h * 0.5, pz), mat_bridge_steel)
			_add_box(b_node, Vector3(0.14, 0.16, 3.2), Vector3(sx, 1.24, 0.0), mat_bridge_steel)
		_add_box(b_node, Vector3(2.15, 0.12, 0.16), Vector3(0.0, 1.24, -0.6), mat_bridge_steel)
		_add_box(b_node, Vector3(2.15, 0.12, 0.16), Vector3(0.0, 1.24, 0.6), mat_bridge_steel)

	if is_tunnel:
		var t_node := Node3D.new()
		t_node.rotation.y = _dominant_axis_rot(conns)
		root.add_child(t_node)
		_add_box(t_node, Vector3(2.2, 1.65, 0.55), Vector3(0.0, 0.78, -1.75), mat_concrete)
		_add_box(t_node, Vector3(2.2, 1.65, 0.55), Vector3(0.0, 0.78, 1.75), mat_concrete)

	if is_damaged:
		_add_box(root, Vector3(0.45, 0.45, 0.45), Vector3(0.0, 0.95, 0.0), mat_hazard)
		_add_label(root, "⚠ DAMAGED ($12K)", Vector3(0.0, 1.85, 0.0), Color("#f87171"), 32)

func _build_tile_road(pos: Vector3, t: Dictionary, conns: Array[Vector2i]) -> void:
	var root := Node3D.new()
	root.position = pos
	infra_root.add_child(root)
	_add_box(root, Vector3(1.22, 0.10, 1.22), Vector3(0.0, 0.03, 0.0), mat_road)
	var dirs_to_draw: Array = conns if not conns.is_empty() else [Vector2i(1, 0), Vector2i(-1, 0)]
	for d in dirs_to_draw:
		var rot_y: float = 0.0 if d.y != 0 else PI * 0.5
		var offset := Vector3(float(d.x) * TILE_SIZE * 0.26, 0.03, float(d.y) * TILE_SIZE * 0.26)
		_add_box(root, Vector3(1.22, 0.10, TILE_SIZE * 0.52), offset, mat_road, rot_y)
	if String(t["bridge"]) == "road":
		var b_node := Node3D.new(); b_node.rotation.y = _dominant_axis_rot(conns); root.add_child(b_node)
		_add_box(b_node, Vector3(1.65, 0.22, TILE_SIZE), Vector3(0.0, -0.14, 0.0), mat_concrete)
		_add_cyl(b_node, 0.28, 0.36, 2.6, Vector3(0.0, -1.4, 0.0), mat_concrete, 8)

# ===== 5. Interactive 3D Ghost Previews & Floating Revenue Popups =====
func clear_preview() -> void:
	_clear_children(preview_root)

func show_path_preview(prev: Dictionary) -> void:
	clear_preview()
	var valid: bool = bool(prev.get("valid", false))
	var col: Color = Color(0.15, 0.92, 0.62, 0.68) if valid else Color(0.95, 0.28, 0.28, 0.68)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col; mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.emission_enabled = true; mat.emission = col; mat.emission_energy_multiplier = 1.4
	for p in prev.get("tiles", []):
		var wpos: Vector3 = grid_to_world(float(p.x), float(p.y))
		wpos.y = maxf(0.55, wpos.y) + 0.35
		_add_box(preview_root, Vector3(TILE_SIZE * 0.62, 0.22, TILE_SIZE * 0.62), wpos, mat)

func show_station_preview(tile_pos: Vector2i, radius: int, valid: bool) -> void:
	clear_preview()
	var wpos: Vector3 = grid_to_world(float(tile_pos.x), float(tile_pos.y))
	wpos.y = maxf(0.55, wpos.y) + 0.35
	var col: Color = Color(0.22, 0.78, 1.0, 0.65) if valid else Color(0.95, 0.28, 0.28, 0.65)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col; mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.emission_enabled = true; mat.emission = col; mat.emission_energy_multiplier = 1.3
	_add_box(preview_root, Vector3(TILE_SIZE * 0.9, 0.9, TILE_SIZE * 0.9), wpos + Vector3(0.0, 0.35, 0.0), mat)

	var ring_mat := StandardMaterial3D.new()
	ring_mat.albedo_color = Color(col.r, col.g, col.b, 0.22)
	ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var r_world: float = (float(radius) + 0.5) * TILE_SIZE
	_add_cyl(preview_root, r_world, r_world, 0.12, Vector3(wpos.x, wpos.y + 0.15, wpos.z), ring_mat, 32)

func spawn_revenue_popup(grid_pos: Vector2, text: String, col: Color) -> void:
	var wpos: Vector3 = grid_to_world(grid_pos.x, grid_pos.y) + Vector3(0.0, 3.4, 0.0)
	var lbl := _add_label(popup_root, text, wpos, col, 44)
	_popups.append({"node": lbl, "age": 0.0})

func _process(delta: float) -> void:
	for r in _animated_rotors:
		if is_instance_valid(r):
			if r.get_child_count() == 3:
				r.rotate_z(delta * 1.45)
			else:
				r.rotate_y(delta * 1.8)

	var alive: Array[Dictionary] = []
	for p in _popups:
		var lbl: Label3D = p["node"]
		if not is_instance_valid(lbl):
			continue
		p["age"] = float(p["age"]) + delta
		lbl.position.y += delta * 1.35
		var alpha: float = clampf(1.0 - float(p["age"]) / 2.2, 0.0, 1.0)
		lbl.modulate.a = alpha
		if float(p["age"]) < 2.2:
			alive.append(p)
		else:
			lbl.queue_free()
	_popups = alive
