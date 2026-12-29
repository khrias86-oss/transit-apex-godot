class_name WorldBuilder3D
extends Node3D

const TILE_SIZE: float = 4.0
const TERRAIN_SUBDIV: int = 5
const MARGIN: int = 3       # 지도 밖으로 이어지는 해변(칸)
const CHUNK_TILES: int = 7  # 숲과 건물을 묶는 구역 크기(칸)

var engine: TycoonEngine

# 38 Baked Studio 1024px/512px PBR Texture Maps!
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
var tex_industrial_albedo: Texture2D
var tex_industrial_normal: Texture2D
var tex_industrial_rough: Texture2D
var tex_concrete_albedo: Texture2D
var tex_concrete_normal: Texture2D
var tex_concrete_rough: Texture2D
var tex_roof_albedo: Texture2D
var tex_roof_normal: Texture2D
var tex_roof_rough: Texture2D
var tex_leaves_rgba: Texture2D
var tex_conifer_rgba: Texture2D
var tex_grass_tuft_rgba: Texture2D

var mat_terrain: ShaderMaterial
var mat_water: ShaderMaterial
var mat_leaves: ShaderMaterial
var mat_conifer: ShaderMaterial
var mat_grass_tuft: ShaderMaterial
var mat_stone_facade: StandardMaterial3D
var mat_glass_facade: StandardMaterial3D
var mat_industrial: StandardMaterial3D
var mat_roof_terra: StandardMaterial3D
var mat_roof_slate: StandardMaterial3D
var mat_rail_bed: StandardMaterial3D
var mat_steel_rail: StandardMaterial3D
var mat_sleeper: StandardMaterial3D
var mat_copper_wire: StandardMaterial3D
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
var weather_root: Node3D
var _weather_rain: GPUParticles3D
var _weather_snow: GPUParticles3D

var _height_cache: PackedFloat32Array = PackedFloat32Array()
var _crag_noise := FastNoiseLite.new()
var _grid_w: int = 28
var _grid_h: int = 28
var _animated_rotors: Array[Node3D] = []
var _night_factor: float = 0.0

func _ready() -> void:
	_crag_noise.seed = 4091
	_crag_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_crag_noise.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	_crag_noise.frequency = 0.14
	_crag_noise.fractal_octaves = 3
	_load_assets()
	_create_layers()
	_create_weather_particles()

func _create_layers() -> void:
	terrain_root = Node3D.new(); terrain_root.name = "TerrainLayer"; add_child(terrain_root)
	nature_root = Node3D.new(); nature_root.name = "NatureLayer"; add_child(nature_root)
	structures_root = Node3D.new(); structures_root.name = "StructuresLayer"; add_child(structures_root)
	infra_root = Node3D.new(); infra_root.name = "InfraLayer"; add_child(infra_root)
	preview_root = Node3D.new(); preview_root.name = "PreviewLayer"; add_child(preview_root)
	weather_root = Node3D.new(); weather_root.name = "WeatherLayer"; add_child(weather_root)

func _create_weather_particles() -> void:
	_weather_rain = GPUParticles3D.new()
	_weather_rain.emitting = false; _weather_rain.amount = 600; _weather_rain.lifetime = 1.1
	var rpm := ParticleProcessMaterial.new()
	rpm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	rpm.emission_box_extents = Vector3(28.0, 2.0, 28.0)
	rpm.direction = Vector3(-0.18, -1.0, 0.08); rpm.spread = 4.0
	rpm.initial_velocity_min = 24.0; rpm.initial_velocity_max = 32.0; rpm.gravity = Vector3(0.0, -9.8, 0.0)
	_weather_rain.process_material = rpm
	var rmesh := BoxMesh.new(); rmesh.size = Vector3(0.03, 0.72, 0.03)
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = Color(0.75, 0.88, 1.0, 0.45); rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rmesh.material = rmat; _weather_rain.draw_pass_1 = rmesh; weather_root.add_child(_weather_rain)

	_weather_snow = GPUParticles3D.new()
	_weather_snow.emitting = false; _weather_snow.amount = 420; _weather_snow.lifetime = 3.2
	var spm := ParticleProcessMaterial.new()
	spm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	spm.emission_box_extents = Vector3(28.0, 2.0, 28.0)
	spm.direction = Vector3(0.15, -1.0, 0.12); spm.spread = 22.0
	spm.initial_velocity_min = 2.8; spm.initial_velocity_max = 4.5; spm.gravity = Vector3(0.4, -1.2, 0.2)
	_weather_snow.process_material = spm
	var smesh := SphereMesh.new(); smesh.radius = 0.06; smesh.height = 0.12; smesh.radial_segments = 5; smesh.rings = 3
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(0.96, 0.98, 1.0, 0.80); smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smesh.material = smat; _weather_snow.draw_pass_1 = smesh; weather_root.add_child(_weather_snow)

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

	tex_industrial_albedo = load("res://assets/textures/industrial_metal_albedo.png")
	tex_industrial_normal = load("res://assets/textures/industrial_metal_normal.png")
	tex_industrial_rough = load("res://assets/textures/industrial_metal_roughness.png")

	tex_concrete_albedo = load("res://assets/textures/concrete_arch_albedo.png")
	tex_concrete_normal = load("res://assets/textures/concrete_arch_normal.png")
	tex_concrete_rough = load("res://assets/textures/concrete_arch_roughness.png")

	tex_roof_albedo = load("res://assets/textures/roof_terracotta_albedo.png")
	tex_roof_normal = load("res://assets/textures/roof_terracotta_normal.png")
	tex_roof_rough = load("res://assets/textures/roof_terracotta_roughness.png")

	tex_leaves_rgba = load("res://assets/textures/foliage_leaves_rgba.png")
	tex_conifer_rgba = load("res://assets/textures/conifer_bough_rgba.png")
	tex_grass_tuft_rgba = load("res://assets/textures/grass_tuft_rgba.png")

	# 1. Triplanar Photorealistic Terrain Material
	mat_terrain = ShaderMaterial.new()
	mat_terrain.shader = load("res://shaders/terrain_triplanar.gdshader")
	mat_terrain.set_shader_parameter("grass_albedo", tex_grass_albedo)
	mat_terrain.set_shader_parameter("grass_normal", tex_grass_normal)
	mat_terrain.set_shader_parameter("cliff_albedo", tex_cliff_albedo)
	mat_terrain.set_shader_parameter("valley_albedo", tex_valley_albedo)

	# 2. Animated Multi-Directional Ocean Water Material (two crisp 512px mipmapped wavelet normal maps + foam noise)
	mat_water = ShaderMaterial.new()
	mat_water.shader = load("res://shaders/water_ocean.gdshader")
	var water_noise_a := FastNoiseLite.new()
	water_noise_a.seed = 104729
	water_noise_a.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	water_noise_a.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	water_noise_a.fractal_octaves = 3
	water_noise_a.fractal_lacunarity = 2.15
	water_noise_a.fractal_gain = 0.44
	water_noise_a.frequency = 0.024
	var water_img_a: Image = water_noise_a.get_seamless_image(512, 512, false, true)
	water_img_a.bump_map_to_normal_map(3.1)
	water_img_a.generate_mipmaps()
	mat_water.set_shader_parameter("normal_map_a", ImageTexture.create_from_image(water_img_a))

	var water_noise_b := FastNoiseLite.new()
	water_noise_b.seed = 319993
	water_noise_b.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	water_noise_b.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	water_noise_b.fractal_octaves = 3
	water_noise_b.fractal_lacunarity = 2.25
	water_noise_b.fractal_gain = 0.46
	water_noise_b.frequency = 0.042
	var water_img_b: Image = water_noise_b.get_seamless_image(512, 512, false, true)
	water_img_b.bump_map_to_normal_map(2.7)
	water_img_b.generate_mipmaps()
	mat_water.set_shader_parameter("normal_map_b", ImageTexture.create_from_image(water_img_b))

	var water_foam_noise := FastNoiseLite.new()
	water_foam_noise.seed = 524287
	water_foam_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	water_foam_noise.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	water_foam_noise.fractal_octaves = 4
	water_foam_noise.fractal_lacunarity = 2.15
	water_foam_noise.fractal_gain = 0.50
	water_foam_noise.frequency = 0.042
	var water_foam_img: Image = water_foam_noise.get_seamless_image(256, 256, false, true)
	water_foam_img.generate_mipmaps()
	mat_water.set_shader_parameter("foam_map", ImageTexture.create_from_image(water_foam_img))

	# 3. Wind-Swaying Broadleaf Oak, Deep Alpine Spruce Conifer & Velvety Meadow Grass
	mat_leaves = ShaderMaterial.new()
	mat_leaves.shader = load("res://shaders/foliage_sway.gdshader")
	mat_leaves.set_shader_parameter("albedo_tex", tex_leaves_rgba)
	mat_leaves.set_shader_parameter("tint_color", Vector3(0.92, 0.98, 0.86))
	mat_leaves.set_shader_parameter("wind_strength", 0.11)
	mat_leaves.set_shader_parameter("wind_speed", 1.65)
	mat_leaves.set_shader_parameter("leaf_cutoff", 0.34)
	mat_leaves.set_shader_parameter("root_ao", 0.62)
	mat_leaves.set_shader_parameter("backlight_strength", 0.38)

	mat_conifer = ShaderMaterial.new()
	mat_conifer.shader = load("res://shaders/foliage_sway.gdshader")
	mat_conifer.set_shader_parameter("albedo_tex", tex_conifer_rgba)
	mat_conifer.set_shader_parameter("tint_color", Vector3(0.46, 0.58, 0.42))
	mat_conifer.set_shader_parameter("wind_strength", 0.07)
	mat_conifer.set_shader_parameter("wind_speed", 1.35)
	mat_conifer.set_shader_parameter("leaf_cutoff", 0.36)
	mat_conifer.set_shader_parameter("root_ao", 0.46)
	mat_conifer.set_shader_parameter("backlight_strength", 0.14)

	mat_grass_tuft = ShaderMaterial.new()
	mat_grass_tuft.shader = load("res://shaders/foliage_sway.gdshader")
	mat_grass_tuft.set_shader_parameter("albedo_tex", tex_grass_tuft_rgba)
	mat_grass_tuft.set_shader_parameter("tint_color", Vector3(0.94, 0.98, 0.88))
	mat_grass_tuft.set_shader_parameter("wind_strength", 0.075)
	mat_grass_tuft.set_shader_parameter("wind_speed", 2.1)
	mat_grass_tuft.set_shader_parameter("leaf_cutoff", 0.28)
	mat_grass_tuft.set_shader_parameter("root_ao", 0.42)
	mat_grass_tuft.set_shader_parameter("backlight_strength", 0.30)

	# 4. Fine-Scale City Skyscraper & Stone Facades (razor-sharp multi-story windows at night!)
	mat_stone_facade = StandardMaterial3D.new()
	mat_stone_facade.albedo_texture = tex_stone_albedo
	mat_stone_facade.normal_enabled = true; mat_stone_facade.normal_texture = tex_stone_normal; mat_stone_facade.normal_scale = 1.25
	mat_stone_facade.roughness_texture = tex_stone_rough; mat_stone_facade.roughness = 0.84
	mat_stone_facade.emission_enabled = true
	mat_stone_facade.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	mat_stone_facade.emission = Color("#ffd085")
	mat_stone_facade.emission_texture = tex_stone_emissive
	mat_stone_facade.emission_energy_multiplier = 0.0
	mat_stone_facade.uv1_triplanar = true
	mat_stone_facade.uv1_scale = Vector3(0.86, 0.86, 0.86)

	mat_glass_facade = StandardMaterial3D.new()
	mat_glass_facade.albedo_texture = tex_glass_albedo
	mat_glass_facade.normal_enabled = true; mat_glass_facade.normal_texture = tex_glass_normal; mat_glass_facade.normal_scale = 1.15
	mat_glass_facade.roughness_texture = tex_glass_rough; mat_glass_facade.roughness = 0.20; mat_glass_facade.metallic = 0.62
	mat_glass_facade.emission_enabled = true
	mat_glass_facade.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	mat_glass_facade.emission = Color("#cceeff")
	mat_glass_facade.emission_texture = tex_glass_emissive
	mat_glass_facade.emission_energy_multiplier = 0.0
	mat_glass_facade.uv1_triplanar = true
	mat_glass_facade.uv1_scale = Vector3(0.82, 0.82, 0.82)

	# 5. Architectural Poured Concrete, Corrugated Industrial Steel & Clay Terracotta Roof Tiles!
	mat_concrete = StandardMaterial3D.new()
	mat_concrete.albedo_texture = tex_concrete_albedo
	mat_concrete.albedo_color = Color("#9aa3ad")
	mat_concrete.normal_enabled = true; mat_concrete.normal_texture = tex_concrete_normal; mat_concrete.normal_scale = 1.35
	mat_concrete.roughness_texture = tex_concrete_rough; mat_concrete.roughness = 0.88
	mat_concrete.uv1_triplanar = true; mat_concrete.uv1_scale = Vector3(0.55, 0.55, 0.55)

	mat_industrial = StandardMaterial3D.new()
	mat_industrial.albedo_texture = tex_industrial_albedo
	mat_industrial.normal_enabled = true; mat_industrial.normal_texture = tex_industrial_normal; mat_industrial.normal_scale = 1.45
	mat_industrial.roughness_texture = tex_industrial_rough; mat_industrial.roughness = 0.58; mat_industrial.metallic = 0.52
	mat_industrial.uv1_triplanar = true; mat_industrial.uv1_scale = Vector3(0.62, 0.62, 0.62)

	mat_roof_terra = StandardMaterial3D.new()
	mat_roof_terra.albedo_texture = tex_roof_albedo
	mat_roof_terra.normal_enabled = true; mat_roof_terra.normal_texture = tex_roof_normal; mat_roof_terra.normal_scale = 1.6
	mat_roof_terra.roughness_texture = tex_roof_rough; mat_roof_terra.roughness = 0.82
	mat_roof_terra.uv1_triplanar = true; mat_roof_terra.uv1_scale = Vector3(1.15, 1.15, 1.15)

	mat_roof_slate = StandardMaterial3D.new()
	mat_roof_slate.albedo_texture = tex_roof_albedo
	mat_roof_slate.albedo_color = Color("#5b6978")
	mat_roof_slate.normal_enabled = true; mat_roof_slate.normal_texture = tex_roof_normal; mat_roof_slate.normal_scale = 1.4
	mat_roof_slate.roughness = 0.76
	mat_roof_slate.uv1_triplanar = true; mat_roof_slate.uv1_scale = Vector3(1.15, 1.15, 1.15)

	# 6. Railway Ballast, 3D Cross-Ties, Twin Metallic Steel Rails & Copper Catenary Wire!
	mat_rail_bed = StandardMaterial3D.new()
	mat_rail_bed.albedo_texture = tex_rail_albedo
	mat_rail_bed.normal_enabled = true; mat_rail_bed.normal_texture = tex_rail_normal; mat_rail_bed.normal_scale = 1.5
	mat_rail_bed.roughness_texture = tex_rail_rough; mat_rail_bed.roughness = 0.86; mat_rail_bed.metallic = 0.14
	mat_rail_bed.albedo_color = Color("#8d857b")
	mat_rail_bed.cull_mode = BaseMaterial3D.CULL_DISABLED

	mat_steel_rail = StandardMaterial3D.new()
	mat_steel_rail.albedo_color = Color("#e2e8f0")
	mat_steel_rail.roughness = 0.14; mat_steel_rail.metallic = 0.96
	mat_steel_rail.cull_mode = BaseMaterial3D.CULL_DISABLED

	mat_sleeper = StandardMaterial3D.new()
	mat_sleeper.albedo_texture = tex_concrete_albedo
	mat_sleeper.albedo_color = Color("#6e655c")
	mat_sleeper.roughness = 0.92; mat_sleeper.metallic = 0.05

	mat_copper_wire = StandardMaterial3D.new()
	mat_copper_wire.albedo_color = Color("#4d6b5e")
	mat_copper_wire.roughness = 0.35; mat_copper_wire.metallic = 0.82
	mat_copper_wire.cull_mode = BaseMaterial3D.CULL_DISABLED

	# 7. Bark, Asphalt, Bridge Steel & Lighting Materials
	mat_bark = StandardMaterial3D.new()
	mat_bark.albedo_texture = tex_bark_albedo
	mat_bark.normal_enabled = true; mat_bark.normal_texture = tex_bark_normal; mat_bark.normal_scale = 1.75
	mat_bark.roughness_texture = tex_bark_rough; mat_bark.roughness = 0.92
	mat_bark.uv1_scale = Vector3(2.0, 2.2, 1.0)

	mat_road = StandardMaterial3D.new()
	mat_road.albedo_texture = tex_asphalt_albedo
	mat_road.normal_enabled = true; mat_road.normal_texture = tex_asphalt_normal; mat_road.normal_scale = 1.25
	mat_road.roughness_texture = tex_asphalt_rough; mat_road.roughness = 0.84; mat_road.metallic = 0.05

	mat_steel_dark = StandardMaterial3D.new()
	mat_steel_dark.albedo_color = Color("#283444"); mat_steel_dark.roughness = 0.34; mat_steel_dark.metallic = 0.82

	mat_bridge_steel = StandardMaterial3D.new()
	mat_bridge_steel.albedo_color = Color("#4a5969"); mat_bridge_steel.roughness = 0.36; mat_bridge_steel.metallic = 0.80

	mat_hyper_tube = StandardMaterial3D.new()
	mat_hyper_tube.albedo_color = Color(0.55, 0.90, 1.0, 0.40)
	mat_hyper_tube.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat_hyper_tube.roughness = 0.14; mat_hyper_tube.metallic = 0.35
	mat_hyper_tube.emission_enabled = true; mat_hyper_tube.emission = Color("#06b6d4"); mat_hyper_tube.emission_energy_multiplier = 0.85

	mat_night_lamp = StandardMaterial3D.new()
	mat_night_lamp.albedo_color = Color("#fef3c7")
	mat_night_lamp.emission_enabled = true; mat_night_lamp.emission = Color("#fbbf24"); mat_night_lamp.emission_energy_multiplier = 0.2

	mat_hazard = StandardMaterial3D.new()
	mat_hazard.albedo_color = Color("#ef4444")
	mat_hazard.emission_enabled = true; mat_hazard.emission = Color("#ef4444"); mat_hazard.emission_energy_multiplier = 2.6

func bind_engine(eng: TycoonEngine) -> void:
	engine = eng
	engine.world_rebuilt.connect(rebuild_all)
	# 한 번의 건설이 신호를 여러 번 보내므로 표시만 해 두고 프레임마다 한 가지씩 처리한다
	engine.structures_changed.connect(func() -> void: _dirty_structures = true)
	engine.infra_changed.connect(func() -> void: _dirty_infra = true)
	engine.routes_changed.connect(func() -> void: _dirty_infra = true)
	engine.weather_changed.connect(set_weather)
	rebuild_all()

func set_night_factor(f: float) -> void:
	_night_factor = clampf(f, 0.0, 1.0)
	RenderingServer.global_shader_parameter_set("night_factor", _night_factor)
	if mat_stone_facade:
		mat_stone_facade.emission_energy_multiplier = lerpf(0.0, 1.18, _night_factor)
	if mat_glass_facade:
		mat_glass_facade.emission_energy_multiplier = lerpf(0.0, 1.05, _night_factor)
	if mat_night_lamp:
		mat_night_lamp.emission_energy_multiplier = lerpf(0.12, 2.2, _night_factor)

# ===== Coordinate & High-Precision Ridged Alpine Elevation Helpers =====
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
	# True 3D ridged Dolomite cliff crag displacement on hills & mountains!
	if h > 1.35:
		var ridge: float = _crag_noise.get_noise_2d(wx, wz)
		var amp: float = clampf((h - 1.35) * 0.24, 0.0, 1.05)
		h += ridge * amp
	# 지도 밖으로는 해변처럼 가라앉혀 네모난 땅 끝이 드러나지 않게 한다
	var out_x: float = maxf(0.0, absf(wx) - float(_grid_w) * 0.5 * TILE_SIZE)
	var out_z: float = maxf(0.0, absf(wz) - float(_grid_h) * 0.5 * TILE_SIZE)
	if out_x > 0.0 or out_z > 0.0:
		var far: float = sqrt(out_x * out_x + out_z * out_z) + _crag_noise.get_noise_2d(wx * 0.6, wz * 0.6) * 2.2
		h = lerpf(h, -1.9, smoothstep(0.0, 8.0, far))
	return h

func get_track_surface_y(wx: float, wz: float) -> float:
	var g: Vector2i = world_to_grid(Vector3(wx, 0.0, wz))
	var t: Dictionary = engine.state["tiles"][g.y * _grid_w + g.x]
	var h: float = sample_height(wx, wz)
	if t["terrain"] == "water":
		return 1.28
	if t["terrain"] == "mountain":
		return 1.38
	return maxf(0.42, h) + 0.08

func rebuild_all() -> void:
	if engine == null or engine.state.is_empty():
		return
	_grid_w = int(engine.state["width"])
	_grid_h = int(engine.state["height"])
	_build_height_cache()
	_chunk_sig.clear()
	_town_sig = 0
	_build_terrain_and_ocean()
	rebuild_structures()
	rebuild_infra()
	clear_preview()

func _build_height_cache() -> void:
	_height_cache.resize(_grid_w * _grid_h)
	var tiles: Array = engine.state["tiles"]
	for y in range(_grid_h):
		for x in range(_grid_w):
			var t: Dictionary = tiles[y * _grid_w + x]
			var h: float = 0.62
			match String(t["terrain"]):
				"water": h = -1.40
				"coast": h = 0.36
				"grass": h = 0.62 + 0.14 * sin(float(x) * 0.45 + float(y) * 0.33)
				"forest": h = 0.80 + 0.18 * cos(float(x) * 0.52 - float(y) * 0.41)
				"hill": h = 2.45 if int(t["elevation"]) == 2 else 3.65
				"mountain": h = 5.80 + 1.35 * absf(sin(float(x) * 0.9 + float(y) * 0.7))
			if t["town_id"] != "" or t["industry_id"] != "":
				h = maxf(0.55, minf(h, 1.35))
			_height_cache[y * _grid_w + x] = h

func _clear_children(node: Node) -> void:
	for c in node.get_children():
		c.queue_free()

# ===== 1. High-Precision 56,000-Tri Sculpted 3D Terrain + Ocean =====
func _build_terrain_and_ocean() -> void:
	_clear_children(terrain_root)

	var nx: int = (_grid_w + MARGIN * 2) * TERRAIN_SUBDIV
	var nz: int = (_grid_h + MARGIN * 2) * TERRAIN_SUBDIV
	var total_w: float = float(_grid_w + MARGIN * 2) * TILE_SIZE
	var total_h: float = float(_grid_h + MARGIN * 2) * TILE_SIZE
	var height_img := Image.create(nx + 1, nz + 1, false, Image.FORMAT_RH)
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
			height_img.set_pixel(ix, iz, Color(vy, 0.0, 0.0))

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

	var body := StaticBody3D.new(); body.name = "TerrainCollider"
	var col := CollisionShape3D.new(); col.shape = terrain_mesh.create_trimesh_shape()
	body.add_child(col); terrain_root.add_child(body)

	mat_water.set_shader_parameter("height_map", ImageTexture.create_from_image(height_img))
	mat_water.set_shader_parameter("map_size", Vector2(total_w, total_h))
	mat_terrain.set_shader_parameter("grid_offset", Vector2(float(_grid_w), float(_grid_h)) * TILE_SIZE * 0.5)

	var ocean_plane := PlaneMesh.new()
	ocean_plane.size = Vector2(900.0, 900.0)
	ocean_plane.subdivide_width = 120; ocean_plane.subdivide_depth = 120
	var ocean_mi := MeshInstance3D.new()
	ocean_mi.name = "OceanWater"; ocean_mi.mesh = ocean_plane
	ocean_mi.position = Vector3(0.0, 0.06, 0.0)
	ocean_mi.material_override = mat_water
	ocean_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	terrain_root.add_child(ocean_mi)

# ===== 2. High-Precision Nature: Broadleaf Oaks, Alpine Spruce Pines, Craggy Rocks & Velvety Meadow =====
func _make_bowed_meadow_tuft_mesh(width: float, height: float) -> ArrayMesh:
	# 3-plane gently bowed alpine grass clump (zero flat boxy edges!)
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p in range(3):
		var ang: float = float(p) * (PI / 3.0)
		var rx: float = cos(ang) * width * 0.5
		var rz: float = sin(ang) * width * 0.5
		var bow_x: float = -sin(ang) * 0.07
		var bow_z: float = cos(ang) * 0.07
		var n := Vector3(0.0, 0.92, 0.0) + Vector3(-sin(ang), 0.0, cos(ang)) * 0.35
		n = n.normalized()
		var v0 := Vector3(-rx, 0.0, -rz)
		var v1 := Vector3(rx, 0.0, rz)
		var v2 := Vector3(rx + bow_x, height, rz + bow_z)
		var v3 := Vector3(-rx + bow_x, height, -rz + bow_z)
		st.set_normal(n); st.set_uv(Vector2(0.0, 1.0)); st.add_vertex(v0)
		st.set_normal(n); st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(v1)
		st.set_normal(n); st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(v2)
		st.set_normal(n); st.set_uv(Vector2(0.0, 1.0)); st.add_vertex(v0)
		st.set_normal(n); st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(v2)
		st.set_normal(n); st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(v3)
	return st.commit()

func _make_volumetric_oak_crown_mesh() -> ArrayMesh:
	# 10 angled & canopy-dome botanical leaf clusters with soft outward spherical normals!
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cards: Array[Dictionary] = [
		{"pos": Vector3(0.0, 1.40, 0.0), "yaw": 0.0, "tilt": 0.25, "w": 1.65, "h": 1.45},
		{"pos": Vector3(0.0, 1.40, 0.0), "yaw": 1.05, "tilt": -0.22, "w": 1.65, "h": 1.45},
		{"pos": Vector3(0.0, 1.40, 0.0), "yaw": 2.10, "tilt": 0.26, "w": 1.65, "h": 1.45},
		{"pos": Vector3(0.32, 1.68, 0.20), "yaw": 0.45, "tilt": 0.55, "w": 1.35, "h": 1.25},
		{"pos": Vector3(-0.34, 1.62, -0.18), "yaw": 1.85, "tilt": -0.52, "w": 1.35, "h": 1.25},
		{"pos": Vector3(-0.22, 1.72, 0.30), "yaw": 2.65, "tilt": 0.48, "w": 1.28, "h": 1.20},
		{"pos": Vector3(0.28, 1.18, -0.28), "yaw": 0.90, "tilt": -0.45, "w": 1.45, "h": 1.18},
		{"pos": Vector3(-0.28, 1.12, 0.24), "yaw": 2.20, "tilt": 0.42, "w": 1.45, "h": 1.18},
		{"pos": Vector3(0.0, 1.92, 0.0), "yaw": 0.30, "tilt": 1.18, "w": 1.48, "h": 1.48}, # Top horizontal canopy cap!
		{"pos": Vector3(0.0, 1.32, 0.0), "yaw": 1.50, "tilt": 1.05, "w": 1.68, "h": 1.68}  # Mid horizontal foliage spread!
	]
	var center_ref := Vector3(0.0, 1.35, 0.0)
	for c in cards:
		var basis := Basis.from_euler(Vector3(float(c["tilt"]), float(c["yaw"]), 0.0))
		var center: Vector3 = c["pos"]
		var hw: float = float(c["w"]) * 0.5; var hh: float = float(c["h"]) * 0.5
		var v0: Vector3 = center + basis * Vector3(-hw, -hh, 0.0)
		var v1: Vector3 = center + basis * Vector3(hw, -hh, 0.0)
		var v2: Vector3 = center + basis * Vector3(hw, hh, 0.0)
		var v3: Vector3 = center + basis * Vector3(-hw, hh, 0.0)
		var n0: Vector3 = (v0 - center_ref + Vector3(0.0, 0.5, 0.0)).normalized()
		var n1: Vector3 = (v1 - center_ref + Vector3(0.0, 0.5, 0.0)).normalized()
		var n2: Vector3 = (v2 - center_ref + Vector3(0.0, 0.5, 0.0)).normalized()
		var n3: Vector3 = (v3 - center_ref + Vector3(0.0, 0.5, 0.0)).normalized()
		st.set_normal(n0); st.set_uv(Vector2(0.0, 1.0)); st.add_vertex(v0)
		st.set_normal(n1); st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(v1)
		st.set_normal(n2); st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(v2)
		st.set_normal(n0); st.set_uv(Vector2(0.0, 1.0)); st.add_vertex(v0)
		st.set_normal(n2); st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(v2)
		st.set_normal(n3); st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(v3)
	return st.commit()

func _make_alpine_conifer_mesh() -> ArrayMesh:
	# Tiered European Alpine Spruce / Pine conifer with radiating drooping needle boughs!
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tiers: Array[Dictionary] = [
		{"y": 0.58, "r": 1.32, "tilt": 0.36, "cnt": 3},
		{"y": 1.08, "r": 1.08, "tilt": 0.32, "cnt": 3},
		{"y": 1.56, "r": 0.84, "tilt": 0.28, "cnt": 3},
		{"y": 2.02, "r": 0.58, "tilt": 0.22, "cnt": 2},
		{"y": 2.42, "r": 0.34, "tilt": 0.14, "cnt": 2}
	]
	for t_idx in range(tiers.size()):
		var tr: Dictionary = tiers[t_idx]
		var ty: float = float(tr["y"]); var rad: float = float(tr["r"]); var tilt: float = float(tr["tilt"])
		var cnt: int = int(tr["cnt"])
		# Horizontal star-whorl needle platter per tier + angled cross boughs
		for k in range(cnt):
			var yaw: float = float(k) * (PI / float(cnt)) + float(t_idx) * 0.62
			var basis := Basis.from_euler(Vector3(PI * 0.5 - tilt, yaw, 0.0))
			var v0: Vector3 = Vector3(0.0, ty, 0.0) + basis * Vector3(-rad, -rad, 0.0)
			var v1: Vector3 = Vector3(0.0, ty, 0.0) + basis * Vector3(rad, -rad, 0.0)
			var v2: Vector3 = Vector3(0.0, ty, 0.0) + basis * Vector3(rad, rad, 0.0)
			var v3: Vector3 = Vector3(0.0, ty, 0.0) + basis * Vector3(-rad, rad, 0.0)
			var n := Vector3(0.0, 0.85, 0.0) + basis * Vector3(0.0, 0.0, 0.35)
			n = n.normalized()
			st.set_normal(n); st.set_uv(Vector2(0.0, 1.0)); st.add_vertex(v0)
			st.set_normal(n); st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(v1)
			st.set_normal(n); st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(v2)
			st.set_normal(n); st.set_uv(Vector2(0.0, 1.0)); st.add_vertex(v0)
			st.set_normal(n); st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(v2)
			st.set_normal(n); st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(v3)
	return st.commit()

func _make_craggy_rock_mesh() -> ArrayMesh:
	# Angular faceted fractured Dolomite rock crag (replaces round potato spheres!)
	var base := SphereMesh.new()
	base.radius = 0.62; base.height = 0.88; base.radial_segments = 11; base.rings = 6
	var mdt := MeshDataTool.new()
	var arr_mesh := ArrayMesh.new()
	arr_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, base.get_mesh_arrays())
	mdt.create_from_surface(arr_mesh, 0)
	for vi in range(mdt.get_vertex_count()):
		var v: Vector3 = mdt.get_vertex(vi)
		# Sharp angular geological fracture planes
		var crag: float = 0.78 + 0.28 * absf(sin(v.x * 5.2 + v.y * 3.7)) - 0.22 * absf(cos(v.z * 4.8 - v.x * 3.3))
		v *= crag
		if v.y < -0.15:
			v.y *= 0.65 # Flat grounded boulder base
		mdt.set_vertex(vi, v)
	arr_mesh.clear_surfaces()
	mdt.commit_to_surface(arr_mesh)
	var st := SurfaceTool.new()
	st.create_from(arr_mesh, 0)
	st.generate_normals()
	st.generate_tangents()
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

# 숲은 구역마다 따로 만든다. 선로나 건물이 바뀐 구역만 다시 심으므로 건설할 때 화면이 멈추지 않는다.
var _chunk_sig: Dictionary = {}
var _chunk_nodes: Dictionary = {}
var _detail: int = 1
var _mesh_oak: ArrayMesh
var _mesh_pine: ArrayMesh
var _mesh_grass: ArrayMesh
var _mesh_rock: ArrayMesh
var _mesh_trunk: CylinderMesh
var _mat_rock: StandardMaterial3D


# 0 낮음, 1 보통, 2 높음. 풀의 양과 보이는 거리를 정한다.
func set_detail(level: int) -> void:
	if level == _detail and not _chunk_sig.is_empty():
		return
	_detail = level
	_chunk_sig.clear()
	if engine != null and not engine.state.is_empty():
		_build_nature_multimeshes()


# 건설 중에 땅 위에 칸 눈금을 켠다.
func show_grid(on: bool) -> void:
	mat_terrain.set_shader_parameter("grid_amount", 1.0 if on else 0.0)


func _occupied(x: int, y: int) -> bool:
	if x < 0 or y < 0 or x >= _grid_w or y >= _grid_h:
		return false
	var t: Dictionary = engine.state["tiles"][y * _grid_w + x]
	return t["rail_owner"] != "" or t["road_owner"] != "" or t["station_id"] != "" or t["town_id"] != "" or t["industry_id"] != ""


func _build_nature_multimeshes() -> void:
	if _mesh_oak == null:
		_mesh_oak = _make_volumetric_oak_crown_mesh()
		_mesh_pine = _make_alpine_conifer_mesh()
		_mesh_grass = _make_bowed_meadow_tuft_mesh(0.62, 0.30)
		_mesh_rock = _make_craggy_rock_mesh()
		_mesh_trunk = CylinderMesh.new()
		_mesh_trunk.top_radius = 0.065; _mesh_trunk.bottom_radius = 0.165; _mesh_trunk.height = 1.42; _mesh_trunk.radial_segments = 6; _mesh_trunk.rings = 1
		_mat_rock = StandardMaterial3D.new()
		_mat_rock.albedo_texture = tex_cliff_albedo; _mat_rock.albedo_color = Color("#8a837a"); _mat_rock.roughness = 0.90
		_mat_rock.uv1_triplanar = true; _mat_rock.uv1_scale = Vector3(0.55, 0.55, 0.55)
	for cy: int in range(ceili(float(_grid_h) / CHUNK_TILES)):
		for cx: int in range(ceili(float(_grid_w) / CHUNK_TILES)):
			var sig: int = hash([engine.state["config"]["seed"], engine.state["config"].get("preset", "")])
			for y: int in range(cy * CHUNK_TILES - 1, (cy + 1) * CHUNK_TILES + 1):
				for x: int in range(cx * CHUNK_TILES - 1, (cx + 1) * CHUNK_TILES + 1):
					sig = hash(sig * 2 + int(_occupied(x, y)))
			var key := Vector2i(cx, cy)
			if _chunk_sig.get(key, 0) != sig:
				_chunk_sig[key] = sig
				_plant_chunk(key)


func _plant_chunk(key: Vector2i) -> void:
	if _chunk_nodes.has(key):
		(_chunk_nodes[key] as Node3D).queue_free()
	var root := Node3D.new()
	nature_root.add_child(root)
	_chunk_nodes[key] = root
	var center: Vector3 = Vector3((float(key.x) + 0.5) * CHUNK_TILES - _grid_w * 0.5, 0.0, (float(key.y) + 0.5) * CHUNK_TILES - _grid_h * 0.5) * TILE_SIZE
	root.position = center
	var oak: Array = []
	var pine: Array = []
	var grass: Array = []
	var rock: Array = []
	var tuft_n: int = [0, 12, 30][_detail]
	var rng := RandomNumberGenerator.new()
	for y: int in range(key.y * CHUNK_TILES, mini(_grid_h, (key.y + 1) * CHUNK_TILES)):
		for x: int in range(key.x * CHUNK_TILES, mini(_grid_w, (key.x + 1) * CHUNK_TILES)):
			var t: Dictionary = engine.state["tiles"][y * _grid_w + x]
			var terr: String = t["terrain"]
			if terr == "water" or t["town_id"] != "" or t["industry_id"] != "" or t["station_id"] != "":
				continue
			rng.seed = hash([engine.state["config"]["seed"], x, y])  # 칸마다 고정된 씨앗이라 다시 심어도 같은 숲이 된다
			var c := Vector2(float(x) - _grid_w * 0.5 + 0.5, float(y) - _grid_h * 0.5 + 0.5) * TILE_SIZE
			var trees: int = 10 if terr == "forest" else (3 if terr == "hill" else (2 if terr == "grass" and rng.randf() < 0.22 else 0))
			for _i: int in range(trees):
				var p := c + Vector2(rng.randf_range(-1.9, 1.9), rng.randf_range(-1.9, 1.9))
				var sc: float = rng.randf_range(0.52, 0.92)
				var rot: float = rng.randf_range(0.0, TAU)
				var tall: float = rng.randf_range(0.92, 1.25)
				var pick: float = rng.randf()
				var tone: float = rng.randf_range(0.82, 1.06)
				var h: float = sample_height(p.x, p.y)
				if h < 0.38 or h > 4.2 or _is_blocked_by_infra(p.x, p.y, 2.6):
					continue
				var xf := Transform3D(Basis(Vector3.UP, rot).scaled(Vector3(sc, sc * tall, sc)), Vector3(p.x, h - 0.06, p.y) - center)
				if pick < (0.72 if h > 1.55 else 0.34):
					pine.append([xf, Color(tone, tone * 1.05, tone * 0.95)])
				else:
					oak.append([xf, Color(1.06, 0.86, 0.48) if pick > 0.94 else Color(tone, tone * 1.06, tone * 0.84)])
			for _i: int in range(0 if terr in ["mountain", "coast"] else tuft_n):
				var p := c + Vector2(rng.randf_range(-1.98, 1.98), rng.randf_range(-1.98, 1.98))
				var h: float = sample_height(p.x, p.y)
				var gs: float = rng.randf_range(0.7, 1.25)
				var rot: float = rng.randf_range(0.0, TAU)
				var tone: float = rng.randf_range(0.84, 1.06)
				if h < 0.45 or h > 3.1 or _is_blocked_by_infra(p.x, p.y, 1.48):
					continue
				grass.append([Transform3D(Basis(Vector3.UP, rot).scaled(Vector3.ONE * gs), Vector3(p.x, h - 0.05, p.y) - center), Color(tone, tone * 1.04, tone * 0.86)])
			if terr == "mountain" or (terr == "hill" and rng.randf() < 0.45):
				for _i: int in range(3):
					var p := c + Vector2(rng.randf_range(-1.6, 1.6), rng.randf_range(-1.6, 1.6))
					var rs: float = rng.randf_range(0.42, 1.05)
					if _is_blocked_by_infra(p.x, p.y, 2.5):
						continue
					rock.append([Transform3D(Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(rs * 1.45, rs * 0.72, rs * 1.1)), Vector3(p.x, sample_height(p.x, p.y) - 0.16, p.y) - center), Color.WHITE])
	var trunks: Array = []
	for e: Array in oak + pine:
		var xf: Transform3D = e[0]
		xf.origin.y += 0.62 * xf.basis.y.length()
		trunks.append([xf, Color.WHITE])
	_multi(root, _mesh_oak, mat_leaves, oak, true, 0.0)
	_multi(root, _mesh_pine, mat_conifer, pine, true, 0.0)
	_multi(root, _mesh_trunk, mat_bark, trunks, false, 70.0)
	_multi(root, _mesh_grass, mat_grass_tuft, grass, false, [30.0, 46.0, 70.0][_detail])
	_multi(root, _mesh_rock, _mat_rock, rock, true, 0.0)


func _multi(root: Node3D, mesh: Mesh, mat: Material, items: Array, shadow: bool, max_dist: float) -> void:
	if items.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = items.size()
	for i: int in range(items.size()):
		mm.set_instance_transform(i, items[i][0])
		mm.set_instance_color(i, items[i][1])
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end = max_dist
	root.add_child(node)

# ===== 3. High-Precision Global Cities, Architectural PBR Industries & 5 Station Types =====
var _town_sig: int = 0
var _station_nodes: Dictionary = {}  # 역 id -> {node, sig}
var _towns_layer: Node3D
var _dirty_structures: bool = false
var _dirty_infra: bool = false


# 도시·공장은 모양이 바뀔 때만, 역은 바뀐 것만 다시 만든다.
func rebuild_structures() -> void:
	_dirty_structures = false
	if engine == null or engine.state.is_empty():
		return
	var sig: Array = [engine.state["config"]["seed"]]
	for t: Dictionary in engine.state["towns"]:
		sig.append([t["id"], t["x"], t["y"], clampi(24 + int(int(t["population"]) / 800.0), 24, 34), t["era_style"]])
	for ind: Dictionary in engine.state["industries"]:
		sig.append([ind["id"], ind["x"], ind["y"], ind["kind"]])
	var h: int = hash(sig)
	if h != _town_sig or _towns_layer == null:
		_town_sig = h
		_animated_rotors.clear()
		if _towns_layer != null:
			_towns_layer.queue_free()
		_towns_layer = Node3D.new()
		structures_root.add_child(_towns_layer)
		for town: Dictionary in engine.state["towns"]:
			_spawn_global_city(town)
		for ind: Dictionary in engine.state["industries"]:
			_spawn_industry(ind)
		MeshBaker.bake(_towns_layer, _animated_rotors)
	var alive: Dictionary = {}
	for st: Dictionary in engine.state["stations"]:
		var key: String = st["id"]
		var ssig: int = hash([st["x"], st["y"], st["kind"], st["owner_id"], engine.state["config"]["seed"]])
		alive[key] = true
		if _station_nodes.has(key):
			if _station_nodes[key]["sig"] == ssig:
				continue
			_station_nodes[key]["node"].queue_free()
		var root := Node3D.new()
		structures_root.add_child(root)
		_spawn_station(st, root)
		MeshBaker.bake(root, _animated_rotors, 0.0)
		_station_nodes[key] = {"node": root, "sig": ssig}
	for key: String in _station_nodes.keys():
		if not alive.has(key):
			_station_nodes[key]["node"].queue_free()
			_station_nodes.erase(key)
	_animated_rotors = _animated_rotors.filter(func(n: Variant) -> bool: return is_instance_valid(n) and not (n as Node).is_queued_for_deletion())


func _add_box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material, rot_y: float = 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = size
	mi.mesh = bm; mi.position = pos; mi.rotation.y = rot_y; mi.material_override = mat
	parent.add_child(mi); return mi

func _add_prism(parent: Node3D, size: Vector3, pos: Vector3, mat: Material, rot_y: float = 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); var pm := PrismMesh.new(); pm.size = size
	mi.mesh = pm; mi.position = pos; mi.rotation.y = rot_y; mi.material_override = mat
	parent.add_child(mi); return mi

func _add_cyl(parent: Node3D, r_top: float, r_bot: float, h: float, pos: Vector3, mat: Material, segs: int = 12) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); var cm := CylinderMesh.new()
	cm.top_radius = r_top; cm.bottom_radius = r_bot; cm.height = h; cm.radial_segments = segs
	mi.mesh = cm; mi.position = pos; mi.material_override = mat
	parent.add_child(mi); return mi

func _spawn_global_city(town: Dictionary) -> void:
	var root := Node3D.new()
	var base: Vector3 = grid_to_world(float(town["x"]), float(town["y"]))
	root.position = base; _towns_layer.add_child(root)

	var pop: int = int(town["population"])
	var era_style: int = int(town["era_style"])
	var rng := RandomNumberGenerator.new(); rng.seed = hash(town["id"])

	# Architectural poured-concrete & stone plaza
	_add_cyl(root, TILE_SIZE * 0.84, TILE_SIZE * 0.96, 0.14, Vector3(0.0, 0.01, 0.0), mat_concrete, 16)

	var b_count: int = clampi(24 + int(pop / 800), 24, 34)
	for i in range(b_count):
		var ring: float = 0.35 + (float(i) / float(b_count)) * 3.35
		var ang: float = float(i) * 2.39996 + rng.randf_range(-0.20, 0.20)
		var bx: float = cos(ang) * ring; var bz: float = sin(ang) * ring
		var is_core: bool = ring < 1.60
		var bw: float = rng.randf_range(0.58, 1.02); var bd: float = rng.randf_range(0.58, 1.02)
		var bh: float = rng.randf_range(2.5, 4.9) if is_core else rng.randf_range(0.78, 1.85)
		if era_style >= 3 and is_core: bh *= 1.32

		var use_glass: bool = (is_core and (era_style >= 2 or i % 2 == 0)) or (era_style >= 4 and rng.randf() < 0.65)
		var mat: Material = mat_glass_facade if use_glass else mat_stone_facade
		var ground_off: float = sample_height(base.x + bx, base.z + bz) - base.y
		var b_rot: float = 0.0 if is_core else (PI * 0.5 if i % 2 == 0 else 0.0)
		_add_box(root, Vector3(bw, bh, bd), Vector3(bx, ground_off + bh * 0.5, bz), mat, b_rot)

		# Authentic Clay Terracotta / Slate Barrel-Tile Pitched Roofs on European Townhouses!
		if not is_core and not use_glass:
			var rmat: Material = mat_roof_terra if (i % 3 != 0) else mat_roof_slate
			_add_prism(root, Vector3(bw * 1.08, 0.42, bd * 1.06), Vector3(bx, ground_off + bh + 0.21, bz), rmat, b_rot)

		# Stepped Architectural Setback, Roof Parapet, Mechanical Penthouse & Spire
		if bh > 2.8:
			_add_box(root, Vector3(bw * 1.03, 0.09, bd * 1.03), Vector3(bx, ground_off + bh + 0.04, bz), mat_concrete)
			_add_box(root, Vector3(bw * 0.66, 0.52, bd * 0.66), Vector3(bx, ground_off + bh + 0.30, bz), mat)
			_add_box(root, Vector3(bw * 0.44, 0.28, bd * 0.44), Vector3(bx, ground_off + bh + 0.68, bz), mat_steel_dark)
			if i < 2:
				_add_cyl(root, 0.018, 0.045, 1.25, Vector3(bx, ground_off + bh + 1.42, bz), mat_steel_dark, 8)
				_add_box(root, Vector3(0.08, 0.08, 0.08), Vector3(bx, ground_off + bh + 2.05, bz), mat_hazard)

	for k in range(8):
		var la: float = float(k) * (TAU / 8.0)
		var lx: float = cos(la) * 3.05; var lz: float = sin(la) * 3.05
		var ly: float = sample_height(base.x + lx, base.z + lz) - base.y
		_add_cyl(root, 0.028, 0.04, 0.72, Vector3(lx, ly + 0.36, lz), mat_steel_dark, 6)
		_add_box(root, Vector3(0.10, 0.08, 0.10), Vector3(lx, ly + 0.72, lz), mat_night_lamp)


func _spawn_industry(ind: Dictionary) -> void:
	var root := Node3D.new()
	var base: Vector3 = grid_to_world(float(ind["x"]), float(ind["y"]))
	root.position = base; _towns_layer.add_child(root)

	var kind: String = String(ind["kind"])
	var def: Dictionary = GameData.INDUSTRIES[kind]
	var accent_mat := StandardMaterial3D.new()
	accent_mat.albedo_texture = tex_industrial_albedo
	accent_mat.albedo_color = def["color"].lightened(0.32)
	accent_mat.normal_enabled = true; accent_mat.normal_texture = tex_industrial_normal; accent_mat.normal_scale = 1.3
	accent_mat.roughness = 0.56; accent_mat.metallic = 0.45
	accent_mat.uv1_triplanar = true; accent_mat.uv1_scale = Vector3(0.65, 0.65, 0.65)

	# Poured formwork concrete foundation apron
	_add_box(root, Vector3(TILE_SIZE * 0.94, 0.24, TILE_SIZE * 0.94), Vector3(0.0, 0.06, 0.0), mat_concrete)

	match kind:
		"coal_mine", "iron_mine", "lithium_mine", "silicon_quarry":
			# Corrugated Processing Hall + Steel Truss Headframe Tower + Angled Conveyor + Craggy Ore Heap
			_add_box(root, Vector3(1.45, 1.15, 1.05), Vector3(-0.62, 0.72, -0.35), mat_industrial)
			_add_prism(root, Vector3(1.50, 0.34, 1.08), Vector3(-0.62, 1.46, -0.35), accent_mat)
			for px in [0.42, 0.96]:
				_add_box(root, Vector3(0.11, 2.55, 0.11), Vector3(px, 1.42, -0.55), mat_steel_dark)
				_add_box(root, Vector3(0.11, 2.55, 0.11), Vector3(px, 1.42, -0.10), mat_steel_dark)
			_add_box(root, Vector3(0.75, 0.16, 0.62), Vector3(0.69, 2.66, -0.32), accent_mat)
			var conv := _add_box(root, Vector3(0.26, 0.18, 1.55), Vector3(0.55, 0.95, 0.45), mat_steel_dark)
			conv.rotation.x = 0.48
			_add_cyl(root, 0.18, 0.88, 0.74, Vector3(0.55, 0.52, 0.95), accent_mat, 9)
		"steel_mill":
			# Multi-Bay Corrugated Rolling Mill + Twin Concrete/Steel Blast Furnaces + Molten Ladle Glow
			_add_box(root, Vector3(2.65, 1.18, 1.42), Vector3(-0.12, 0.74, 0.48), mat_industrial)
			for sx in [-0.85, 0.0, 0.85]:
				_add_prism(root, Vector3(0.84, 0.36, 1.44), Vector3(sx - 0.12, 1.50, 0.48), accent_mat)
			_add_cyl(root, 0.24, 0.40, 2.95, Vector3(-0.85, 1.62, -0.78), mat_concrete, 14)
			_add_cyl(root, 0.24, 0.40, 2.95, Vector3(0.28, 1.62, -0.78), mat_concrete, 14)
			_add_box(root, Vector3(1.25, 0.14, 0.18), Vector3(-0.28, 2.15, -0.78), mat_steel_dark)
			var molten := StandardMaterial3D.new()
			molten.albedo_color = Color("#fb923c"); molten.emission_enabled = true
			molten.emission = Color("#f97316"); molten.emission_energy_multiplier = 2.6
			_add_box(root, Vector3(0.95, 0.34, 0.16), Vector3(-0.12, 0.42, 1.18), molten)
			_spawn_smoke_emitter(root, Vector3(-0.85, 3.15, -0.78), Color(0.86, 0.86, 0.90, 0.35))
		"oil_rig", "refinery":
			# Silo Storage Tanks with Catwalks + Distillation Cracking Tower + Pipe Rack + Gas Flare
			_add_cyl(root, 0.62, 0.62, 1.08, Vector3(-0.82, 0.70, 0.55), mat_concrete, 16)
			_add_cyl(root, 0.64, 0.64, 0.08, Vector3(-0.82, 1.24, 0.55), accent_mat, 16)
			_add_cyl(root, 0.54, 0.54, 0.98, Vector3(0.68, 0.65, 0.62), mat_concrete, 16)
			_add_cyl(root, 0.56, 0.56, 0.08, Vector3(0.68, 1.14, 0.62), accent_mat, 16)
			_add_cyl(root, 0.24, 0.34, 2.85, Vector3(0.0, 1.56, -0.68), mat_steel_dark, 14)
			_add_box(root, Vector3(1.55, 0.10, 0.12), Vector3(-0.08, 0.88, -0.05), mat_steel_dark)
			var flare := StandardMaterial3D.new(); flare.albedo_color = Color("#fde047")
			flare.emission_enabled = true; flare.emission = Color("#f59e0b"); flare.emission_energy_multiplier = 2.8
			_add_box(root, Vector3(0.14, 0.24, 0.14), Vector3(0.0, 3.06, -0.68), flare)
		"hydrogen_plant":
			_add_box(root, Vector3(2.05, 1.02, 1.48), Vector3(-0.45, 0.66, 0.30), mat_concrete)
			_add_box(root, Vector3(1.55, 0.55, 0.95), Vector3(-0.45, 1.38, 0.30), mat_glass_facade)
			var h2_glow := StandardMaterial3D.new(); h2_glow.albedo_color = Color("#22d3ee")
			h2_glow.emission_enabled = true; h2_glow.emission = Color("#06b6d4"); h2_glow.emission_energy_multiplier = 1.9
			_add_box(root, Vector3(2.08, 0.10, 1.52), Vector3(-0.45, 1.14, 0.30), h2_glow)
			_add_cyl(root, 0.07, 0.15, 3.35, Vector3(1.08, 1.82, -0.72), mat_concrete, 10)
			var hub := Node3D.new(); hub.position = Vector3(1.08, 3.40, -0.58); root.add_child(hub)
			for b in range(3):
				var blade := _add_box(hub, Vector3(0.10, 1.20, 0.04), Vector3.ZERO, mat_concrete)
				var ang: float = float(b) * (TAU / 3.0)
				blade.rotation.z = ang; blade.position = Vector3(-sin(ang) * 0.58, cos(ang) * 0.58, 0.0)
			_animated_rotors.append(hub)
		"semi_fab", "biolab", "gigafactory", "ev_plant":
			# High-Tech Architectural Glass & Steel Cleanroom Campus + Rooftop HVAC Units!
			_add_box(root, Vector3(2.92, 1.16, 2.16), Vector3(0.0, 0.74, 0.0), mat_industrial)
			_add_box(root, Vector3(2.96, 0.14, 2.20), Vector3(0.0, 1.36, 0.0), accent_mat)
			_add_box(root, Vector3(1.38, 0.72, 1.28), Vector3(-0.52, 1.72, -0.18), mat_glass_facade)
			for hx in [0.55, 0.98]:
				_add_box(root, Vector3(0.32, 0.28, 0.44), Vector3(hx, 1.54, 0.42), mat_concrete)
		"container_hub", "fulfillment":
			# Realistic Corrugated Intermodal Containers + Steel Truss Overhead Gantry Crane!
			var cols: Array[Color] = [Color("#b91c1c"), Color("#0369a1"), Color("#d97706"), Color("#047857")]
			for ci in range(4):
				var cm := StandardMaterial3D.new()
				cm.albedo_texture = tex_industrial_albedo; cm.albedo_color = cols[ci]
				cm.normal_enabled = true; cm.normal_texture = tex_industrial_normal
				cm.roughness = 0.60; cm.metallic = 0.42
				_add_box(root, Vector3(1.32, 0.44, 0.48), Vector3(-0.52, 0.40 + float(ci / 2) * 0.46, -0.62 + float(ci % 2) * 0.62), cm)
			# True Structural Gantry Portal Crane
			for gz in [-0.95, 0.95]:
				_add_box(root, Vector3(0.14, 2.25, 0.14), Vector3(0.82, 1.28, gz), accent_mat)
				_add_box(root, Vector3(0.14, 2.25, 0.14), Vector3(1.35, 1.28, gz), accent_mat)
			_add_box(root, Vector3(2.25, 0.22, 0.22), Vector3(0.45, 2.42, -0.95), accent_mat)
			_add_box(root, Vector3(2.25, 0.22, 0.22), Vector3(0.45, 2.42, 0.95), accent_mat)
			_add_box(root, Vector3(0.42, 0.20, 2.08), Vector3(0.25, 2.24, 0.0), mat_steel_dark)
		_:
			# Industrial Goods Factory / Alpine Timber Mill: Saw-Tooth Corrugated Steel Plant + Concrete Smokestack + Loading Bay!
			_add_box(root, Vector3(2.45, 1.08, 1.72), Vector3(-0.18, 0.70, 0.05), mat_industrial)
			for sx in [-0.88, -0.18, 0.52]:
				_add_prism(root, Vector3(0.72, 0.36, 1.74), Vector3(sx, 1.42, 0.05), accent_mat)
			_add_box(root, Vector3(0.76, 0.62, 0.85), Vector3(0.95, 0.48, 0.45), mat_concrete) # Loading office annex
			_add_cyl(root, 0.14, 0.24, 2.55, Vector3(1.02, 1.42, -0.62), mat_concrete, 12)
			_add_cyl(root, 0.18, 0.18, 0.16, Vector3(1.02, 2.66, -0.62), accent_mat, 12)
			_spawn_smoke_emitter(root, Vector3(1.02, 2.78, -0.62), Color(0.92, 0.92, 0.95, 0.32))


func _spawn_smoke_emitter(parent: Node3D, pos: Vector3, col: Color) -> void:
	var p := GPUParticles3D.new()
	p.position = pos; p.amount = 18; p.lifetime = 3.0; p.preprocess = 1.2
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0.28, 1.0, 0.14); pm.spread = 15.0
	pm.initial_velocity_min = 0.52; pm.initial_velocity_max = 1.02
	pm.gravity = Vector3(0.22, 0.24, 0.0); pm.scale_min = 0.42; pm.scale_max = 1.45
	var grad := Gradient.new()
	grad.set_color(0, Color(col.r, col.g, col.b, 0.0))
	grad.add_point(0.16, Color(col.r, col.g, col.b, 0.46))
	grad.add_point(0.62, Color(col.r, col.g, col.b, 0.22))
	grad.set_color(1, Color(col.r, col.g, col.b, 0.0))
	var gtex := GradientTexture1D.new(); gtex.gradient = grad
	pm.color_ramp = gtex
	p.process_material = pm
	var qm := QuadMesh.new(); qm.size = Vector2(0.88, 0.88)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = load("res://assets/textures/smoke_puff_rgba.png")
	mat.albedo_color = Color(0.95, 0.96, 0.98, 0.90)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	qm.material = mat; p.draw_pass_1 = qm; parent.add_child(p)

func _spawn_station(st: Dictionary, root: Node3D) -> void:
	var base: Vector3 = grid_to_world(float(st["x"]), float(st["y"]))
	base.y = maxf(0.42, base.y)
	root.position = base

	var comp: Dictionary = engine.get_company(st["owner_id"])
	var team_col: Color = comp.get("color", Color("#0ea5e9"))
	var team_mat := StandardMaterial3D.new()
	team_mat.albedo_color = team_col.darkened(0.10); team_mat.roughness = 0.34; team_mat.metallic = 0.56

	var glass_roof_mat := StandardMaterial3D.new()
	glass_roof_mat.albedo_color = Color(0.74, 0.86, 0.94, 0.42)
	glass_roof_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass_roof_mat.roughness = 0.14; glass_roof_mat.metallic = 0.30

	var safety_mat := StandardMaterial3D.new()
	safety_mat.albedo_color = Color("#eab308"); safety_mat.roughness = 0.72

	match String(st["kind"]):
		"rail":
			# Architectural European Vaulted Steel-and-Glass Grand Train Shed!
			_add_box(root, Vector3(TILE_SIZE * 0.96, 0.24, TILE_SIZE * 0.96), Vector3(0.0, 0.06, 0.0), mat_concrete)
			# Twin Raised Concrete Platforms with Yellow Tactile Safety Coping Stripes
			_add_box(root, Vector3(TILE_SIZE * 0.95, 0.30, 0.62), Vector3(0.0, 0.28, -1.50), mat_concrete)
			_add_box(root, Vector3(TILE_SIZE * 0.95, 0.30, 0.62), Vector3(0.0, 0.28, 1.50), mat_concrete)
			_add_box(root, Vector3(TILE_SIZE * 0.95, 0.03, 0.08), Vector3(0.0, 0.435, -1.23), safety_mat)
			_add_box(root, Vector3(TILE_SIZE * 0.95, 0.03, 0.08), Vector3(0.0, 0.435, 1.23), safety_mat)
			_add_box(root, Vector3(TILE_SIZE * 0.94, 0.08, 1.48), Vector3(0.0, 0.16, 0.0), mat_rail_bed)
			# 5 Curved Structural Steel Arch Ribs + Glazed Barrel Vault Canopy
			for px in [-1.62, -0.81, 0.0, 0.81, 1.62]:
				_add_box(root, Vector3(0.10, 1.22, 0.12), Vector3(px, 1.00, -1.58), mat_steel_dark)
				_add_box(root, Vector3(0.10, 1.22, 0.12), Vector3(px, 1.00, 1.58), mat_steel_dark)
				# Multi-segment barrel arch truss spanning across platforms
				var rib_l := _add_box(root, Vector3(0.09, 0.11, 1.08), Vector3(px, 1.80, -1.08), mat_steel_dark)
				rib_l.rotation.x = -0.38
				var rib_r := _add_box(root, Vector3(0.09, 0.11, 1.08), Vector3(px, 1.80, 1.08), mat_steel_dark)
				rib_r.rotation.x = 0.38
				_add_box(root, Vector3(0.09, 0.11, 1.24), Vector3(px, 1.98, 0.0), mat_steel_dark)
			# Three-Facet Curved Glazed Barrel Vault Glass Panels
			var gl_l := _add_box(root, Vector3(TILE_SIZE * 0.88, 0.05, 1.06), Vector3(0.0, 1.84, -1.08), glass_roof_mat)
			gl_l.rotation.x = -0.38
			var gl_r := _add_box(root, Vector3(TILE_SIZE * 0.88, 0.05, 1.06), Vector3(0.0, 1.84, 1.08), glass_roof_mat)
			gl_r.rotation.x = 0.38
			_add_box(root, Vector3(TILE_SIZE * 0.88, 0.05, 1.22), Vector3(0.0, 2.02, 0.0), glass_roof_mat)
			# Subtle Team Fascia Eaves & Warm Platform Pendant Lamps + Illuminated Departure Board
			_add_box(root, Vector3(TILE_SIZE * 0.90, 0.13, 0.10), Vector3(0.0, 1.62, 1.62), team_mat)
			_add_box(root, Vector3(TILE_SIZE * 0.90, 0.13, 0.10), Vector3(0.0, 1.62, -1.62), team_mat)
			_add_box(root, Vector3(0.08, 0.24, 1.15), Vector3(1.66, 1.50, 0.0), mat_steel_dark) # Overhead signage frame
			for lx in [-1.1, 0.0, 1.1]:
				_add_box(root, Vector3(0.18, 0.06, 0.18), Vector3(lx, 1.90, 0.0), mat_night_lamp)
				_add_box(root, Vector3(0.12, 0.06, 0.12), Vector3(lx, 1.56, -1.25), mat_night_lamp)
				_add_box(root, Vector3(0.12, 0.06, 0.12), Vector3(lx, 1.56, 1.25), mat_night_lamp)
		"road":
			_add_box(root, Vector3(TILE_SIZE * 0.94, 0.16, TILE_SIZE * 0.94), Vector3(0.0, 0.08, 0.0), mat_road)
			_add_box(root, Vector3(2.45, 0.98, 1.25), Vector3(0.0, 0.64, -0.95), mat_industrial)
			_add_box(root, Vector3(2.50, 0.16, 1.30), Vector3(0.0, 1.15, -0.95), team_mat)
		"port":
			_add_box(root, Vector3(TILE_SIZE * 1.18, 0.45, TILE_SIZE * 1.18), Vector3(0.0, 0.12, 0.0), mat_concrete)
			_add_box(root, Vector3(0.16, 2.45, 0.16), Vector3(-0.72, 1.42, -0.72), team_mat)
			_add_box(root, Vector3(0.16, 2.45, 0.16), Vector3(-0.72, 1.42, 0.72), team_mat)
			_add_box(root, Vector3(3.05, 0.24, 1.65), Vector3(0.35, 2.60, 0.0), team_mat)
		"airport":
			_add_box(root, Vector3(TILE_SIZE * 1.78, 0.18, TILE_SIZE * 1.28), Vector3(0.0, 0.09, 0.0), mat_road)
			_add_box(root, Vector3(2.85, 0.95, 1.15), Vector3(-0.4, 0.64, -1.25), mat_glass_facade)
			_add_box(root, Vector3(2.90, 0.16, 1.20), Vector3(-0.4, 1.14, -1.25), team_mat)
			_add_cyl(root, 0.26, 0.36, 2.25, Vector3(1.85, 1.28, -1.3), mat_concrete, 12)
			_add_cyl(root, 0.54, 0.40, 0.48, Vector3(1.85, 2.48, -1.3), mat_glass_facade, 12)
			var radar := Node3D.new(); radar.position = Vector3(1.85, 2.90, -1.3); root.add_child(radar)
			_add_box(radar, Vector3(0.78, 0.16, 0.08), Vector3.ZERO, team_mat)
			_animated_rotors.append(radar)
		"hyperloop":
			_add_box(root, Vector3(TILE_SIZE * 1.12, 0.24, TILE_SIZE * 1.12), Vector3(0.0, 0.12, 0.0), mat_steel_dark)
			_add_cyl(root, 1.38, 1.58, 1.48, Vector3(0.0, 0.86, 0.0), mat_hyper_tube, 18)
			_add_box(root, Vector3(TILE_SIZE * 1.08, 0.18, 0.32), Vector3(0.0, 1.68, 0.0), team_mat)


# ===== 4. Smooth Curved Spline Rails, GPU 3D Sleepers, Overhead Contact Wire & Warren-Truss Bridges =====
func rebuild_infra() -> void:
	if engine == null or engine.state.is_empty():
		return
	_dirty_infra = false
	_clear_children(infra_root)
	_build_nature_multimeshes()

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
				_build_tile_track(pos, t, conns, lvl, route_tiles.has(Vector2i(x, y)))

			if t["road_owner"] != "":
				var rowner: String = t["road_owner"]
				var rconns: Array[Vector2i] = _get_owner_neighbors(x, y, "road", rowner)
				_build_tile_road(pos, t, rconns)

	var done: Dictionary = {}
	for r in engine.state["routes"]:
		var key: String = str(r["path"])
		if r["mode"] in ["rail", "hyperloop"] and not done.has(key):
			done[key] = true
			_build_smooth_spline_corridor(r)
	MeshBaker.bake(infra_root)

# 선로 중심에서 옆 선로까지의 거리. 복선과 역에서는 두 줄, 단선에서는 한 줄(0)이다.
func track_sep(route: Dictionary, f_idx: float) -> float:
	if route["mode"] == "road":
		return 0.30
	if route["mode"] != "rail":
		return 0.0
	var path: Array = route["path"]
	var i: int = clampi(floori(f_idx), 0, path.size() - 1)
	var a: float = _sep_at(path[i])
	return lerpf(a, _sep_at(path[mini(i + 1, path.size() - 1)]), smoothstep(0.0, 1.0, clampf(f_idx - float(i), 0.0, 1.0)))


# 역에 선 열차는 맡은 승강장 번호대로 나란히 선다. 대기선 열차는 그 바깥에 선다.
func platform_sep(v: Dictionary, route: Dictionary, f_idx: float, sep: float) -> float:
	if route["mode"] != "rail" or not route.has("halts"):
		return sep
	var sid: String = route["halts"][clampi(roundi(f_idx), 0, (route["halts"] as PackedStringArray).size() - 1)]
	if sid == "":
		return sep
	var no: int = int((v["plats"] as Dictionary).get(sid, Balance.PLATFORMS_MAX))
	var slot: float = 0.50 + float(no / 2) * 0.85
	var into: float = 1.0 - smoothstep(0.0, 0.5, absf(f_idx - roundf(f_idx)))
	# 진행 방향이 바뀌어도 같은 승강장에 남도록 방향을 곱한다
	return lerpf(sep, slot * (1.0 if no % 2 == 0 else -1.0) * float(v["direction"]), into)


func _sep_at(p: Vector2) -> float:
	var t: Dictionary = engine.state["tiles"][roundi(p.y) * _grid_w + roundi(p.x)]
	if t["station_id"] != "":
		return 0.50
	return 0.62 if int(t["rail_level"]) == 2 else 0.0


func _build_smooth_spline_corridor(route: Dictionary) -> void:
	var pts: Array = route["path"]
	var n: int = pts.size()
	if n < 2:
		return

	var wpts: Array[Vector3] = []
	for gp: Vector2 in pts:
		var wp: Vector3 = grid_to_world(gp.x, gp.y)
		wp.y = get_track_surface_y(wp.x, wp.z)
		wpts.append(wp)
	var shape: PathCurve = PathCurve.build(wpts)
	var curve: Curve3D = shape.curve
	var total_len: float = curve.get_baked_length()
	if total_len < 0.5:
		return

	var is_hyper: bool = (route["mode"] == "hyperloop")
	var is_elec: bool = (not is_hyper and int(engine.state["era"]) >= 2)
	var step_m: float = 0.72
	var samples: int = maxi(5, int(ceil(total_len / step_m)))

	var st_bed := SurfaceTool.new(); st_bed.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_rails := SurfaceTool.new(); st_rails.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_wire := SurfaceTool.new(); st_wire.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sleeper_xfs: Array[Transform3D] = []

	var base_bed: float = 0.74
	var rail_gauge: float = 0.43
	var rail_half_w: float = 0.05
	var prev_sep: float = 0.0
	var rail_y: float = 0.25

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
		var sep: float = track_sep(route, shape.index_at(s))
		var half_bed: float = base_bed + sep

		if i > 0:
			var v0: float = float(i - 1) * 0.52
			var v1: float = float(i) * 0.52
			var b00: Vector3 = prev_pos - prev_right * (base_bed + prev_sep) + Vector3(0.0, 0.16, 0.0)
			var b10: Vector3 = prev_pos + prev_right * (base_bed + prev_sep) + Vector3(0.0, 0.16, 0.0)
			var b01: Vector3 = p - right * half_bed + Vector3(0.0, 0.16, 0.0)
			var b11: Vector3 = p + right * half_bed + Vector3(0.0, 0.16, 0.0)
			_emit_quad(st_bed, b00, b10, b11, b01, Vector3.UP, v0, v1)

			var sk_l0: Vector3 = prev_pos - prev_right * (base_bed + prev_sep + 0.45) + Vector3(0.0, -1.65, 0.0)
			var sk_l1: Vector3 = p - right * (half_bed + 0.45) + Vector3(0.0, -1.65, 0.0)
			_emit_quad(st_bed, sk_l0, b00, b01, sk_l1, -right, v0, v1)
			var sk_r0: Vector3 = prev_pos + prev_right * (base_bed + prev_sep + 0.45) + Vector3(0.0, -1.65, 0.0)
			var sk_r1: Vector3 = p + right * (half_bed + 0.45) + Vector3(0.0, -1.65, 0.0)
			_emit_quad(st_bed, b10, sk_r0, sk_r1, b11, right, v0, v1)

			# Twin Raised Gleaming Metallic Steel Rails (Top + Side Web Profiles!)
			for lane in ([-1.0, 1.0] if maxf(sep, prev_sep) > 0.02 else [0.0]):
				for side in [-rail_gauge, rail_gauge]:
					var o0: float = prev_sep * lane + side
					var o1: float = sep * lane + side
					_emit_quad(st_rails, prev_pos + prev_right * (o0 - rail_half_w) + Vector3(0.0, rail_y, 0.0), prev_pos + prev_right * (o0 + rail_half_w) + Vector3(0.0, rail_y, 0.0), p + right * (o1 + rail_half_w) + Vector3(0.0, rail_y, 0.0), p + right * (o1 - rail_half_w) + Vector3(0.0, rail_y, 0.0), Vector3.UP, v0, v1)

			# Continuous Overhead Copper Catenary Contact Wire (at y = +2.24m)!
			if is_elec:
				var w00: Vector3 = prev_pos - prev_right * 0.018 + Vector3(0.0, 2.90, 0.0)
				var w10: Vector3 = prev_pos + prev_right * 0.018 + Vector3(0.0, 2.90, 0.0)
				var w01: Vector3 = p - right * 0.018 + Vector3(0.0, 2.90, 0.0)
				var w11: Vector3 = p + right * 0.018 + Vector3(0.0, 2.90, 0.0)
				_emit_quad(st_wire, w00, w10, w11, w01, Vector3.UP, v0, v1)

		# GPU MultiMesh 3D Raised Concrete Cross-Ties (Sleepers) every 0.72m!
		if not is_hyper:
			var up_v: Vector3 = right.cross(fwd).normalized()
			var tie_basis := Basis(right, up_v, fwd)
			for lane in ([-1.0, 1.0] if sep > 0.02 else [0.0]):
				sleeper_xfs.append(Transform3D(tie_basis, p + right * sep * lane + Vector3(0.0, 0.19, 0.0)))

		# Plumb Vertical Overhead Electrification Catenary Gantry Masts with Insulator Dropper!
		if is_elec and i > 2 and i < samples - 2 and i % 10 == 0:
			var fwd_flat := Vector3(fwd.x, 0.0, fwd.z)
			if fwd_flat.length_squared() > 0.001:
				var mast := Node3D.new()
				infra_root.add_child(mast)
				mast.look_at_from_position(p, p + fwd_flat.normalized(), Vector3.UP)
				_add_box(mast, Vector3(0.085, 3.7, 0.085), Vector3(1.72, 1.35, 0.0), mat_steel_dark)
				_add_box(mast, Vector3(2.00, 0.055, 0.055), Vector3(0.76, 3.12, 0.0), mat_steel_dark)
				_add_box(mast, Vector3(0.04, 0.22, 0.04), Vector3(0.0, 3.0, 0.0), mat_bridge_steel) # Insulator dropper to wire

		prev_pos = p
		prev_right = right
		prev_sep = sep

	st_bed.generate_normals(); st_bed.generate_tangents()
	var mi_bed := MeshInstance3D.new(); mi_bed.mesh = st_bed.commit()
	mi_bed.material_override = mat_hyper_tube if is_hyper else mat_rail_bed
	infra_root.add_child(mi_bed)

	st_rails.generate_normals()
	var mi_rails := MeshInstance3D.new(); mi_rails.mesh = st_rails.commit()
	mi_rails.material_override = mat_steel_rail
	infra_root.add_child(mi_rails)

	if is_elec:
		st_wire.generate_normals()
		var mi_wire := MeshInstance3D.new(); mi_wire.mesh = st_wire.commit()
		mi_wire.material_override = mat_copper_wire
		mi_wire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		infra_root.add_child(mi_wire)

	if not sleeper_xfs.is_empty():
		var tie_mesh := BoxMesh.new(); tie_mesh.size = Vector3(1.06, 0.065, 0.16)
		var mm_tie := MultiMesh.new()
		mm_tie.transform_format = MultiMesh.TRANSFORM_3D; mm_tie.mesh = tie_mesh; mm_tie.instance_count = sleeper_xfs.size()
		for ti in range(sleeper_xfs.size()):
			mm_tie.set_instance_transform(ti, sleeper_xfs[ti])
		var mmi_tie := MultiMeshInstance3D.new(); mmi_tie.multimesh = mm_tie; mmi_tie.material_override = mat_sleeper
		mmi_tie.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		infra_root.add_child(mmi_tie)

func _emit_quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, nrm: Vector3, v0: float, v1: float) -> void:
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
	var h_cnt: int = 0; var v_cnt: int = 0
	for d in conns:
		if d.x != 0: h_cnt += 1
		if d.y != 0: v_cnt += 1
	return PI * 0.5 if h_cnt >= v_cnt else 0.0

func _build_tile_track(pos: Vector3, t: Dictionary, conns: Array[Vector2i], lvl: int, is_spline_covered: bool) -> void:
	var root := Node3D.new(); root.position = pos; infra_root.add_child(root)
	var is_bridge: bool = String(t["bridge"]) != ""
	var is_tunnel: bool = String(t["tunnel"]) != ""
	var is_damaged: bool = bool(t["damaged"])
	var track_w: float = 1.65 if lvl == 2 else 1.08
	var mat: Material = mat_hyper_tube if lvl == 3 else mat_rail_bed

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
				var r_node := Node3D.new(); r_node.position = offset; r_node.rotation.y = rot_y; root.add_child(r_node)
				_add_box(r_node, Vector3(0.08, 0.05, seg_len), Vector3(-0.30, 0.09, 0.0), mat_steel_rail)
				_add_box(r_node, Vector3(0.08, 0.05, seg_len), Vector3(0.30, 0.09, 0.0), mat_steel_rail)

	# Precision Steel Warren-Truss Arch Bridge (Diagonal X-Bracing + Concrete Formwork Cutwater Piers + Night Lamps!)
	if is_bridge:
		var b_node := Node3D.new(); b_node.rotation.y = _dominant_axis_rot(conns); root.add_child(b_node)
		_add_box(b_node, Vector3(2.9, 0.30, TILE_SIZE * 1.06), Vector3(0.0, -0.15, 0.0), mat_concrete)
		_add_cyl(b_node, 0.38, 0.56, 3.1, Vector3(0.0, -1.65, 0.0), mat_concrete, 12)
		_add_box(b_node, Vector3(1.15, 0.42, 0.72), Vector3(0.0, -0.45, 0.0), mat_concrete) # Pier capital
		for sx in [-1.36, 1.36]:
			_add_box(b_node, Vector3(0.14, 0.16, TILE_SIZE * 1.04), Vector3(sx, 0.08, 0.0), mat_bridge_steel) # Lower girder
			_add_box(b_node, Vector3(0.14, 0.16, 3.15), Vector3(sx, 1.32, 0.0), mat_bridge_steel) # Upper chord
			for pz in [-1.5, -0.5, 0.5, 1.5]:
				_add_box(b_node, Vector3(0.10, 1.28, 0.10), Vector3(sx, 0.70, pz), mat_bridge_steel)
			# Diagonal Warren-Truss Web Bracing!
			for dz in [-1.0, 0.0, 1.0]:
				var diag := _add_box(b_node, Vector3(0.08, 1.48, 0.08), Vector3(sx, 0.70, dz), mat_bridge_steel)
				diag.rotation.x = 0.68 if int(round(dz)) % 2 == 0 else -0.68
			# Warm Architectural Bridge Deck Accent Lamps
			_add_box(b_node, Vector3(0.14, 0.10, 0.18), Vector3(sx, 1.42, -1.45), mat_night_lamp)
			_add_box(b_node, Vector3(0.14, 0.10, 0.18), Vector3(sx, 1.42, 1.45), mat_night_lamp)

	if is_tunnel:
		var t_node := Node3D.new(); t_node.rotation.y = _dominant_axis_rot(conns); root.add_child(t_node)
		_add_box(t_node, Vector3(2.35, 1.75, 0.58), Vector3(0.0, 0.82, -1.78), mat_concrete)
		_add_box(t_node, Vector3(2.35, 1.75, 0.58), Vector3(0.0, 0.82, 1.78), mat_concrete)

	if is_damaged:
		_add_box(root, Vector3(0.45, 0.45, 0.45), Vector3(0.0, 0.95, 0.0), mat_hazard)

func _build_tile_road(pos: Vector3, t: Dictionary, conns: Array[Vector2i]) -> void:
	var root := Node3D.new(); root.position = pos; infra_root.add_child(root)
	_add_box(root, Vector3(1.24, 0.10, 1.24), Vector3(0.0, 0.03, 0.0), mat_road)
	var dirs_to_draw: Array = conns if not conns.is_empty() else [Vector2i(1, 0), Vector2i(-1, 0)]
	for d in dirs_to_draw:
		var rot_y: float = 0.0 if d.y != 0 else PI * 0.5
		var offset := Vector3(float(d.x) * TILE_SIZE * 0.26, 0.03, float(d.y) * TILE_SIZE * 0.26)
		_add_box(root, Vector3(1.24, 0.10, TILE_SIZE * 0.52), offset, mat_road, rot_y)
	if String(t["bridge"]) == "road":
		var b_node := Node3D.new(); b_node.rotation.y = _dominant_axis_rot(conns); root.add_child(b_node)
		_add_box(b_node, Vector3(1.75, 0.24, TILE_SIZE), Vector3(0.0, -0.14, 0.0), mat_concrete)
		_add_cyl(b_node, 0.30, 0.40, 2.7, Vector3(0.0, -1.45, 0.0), mat_concrete, 10)

# ===== 5. Interactive 3D Ghost Previews, Glowing A/WP/B Pin Beacons & Revenue Popups =====
func clear_preview() -> void:
	show_grid(false)
	_clear_children(preview_root)

func show_path_preview(prev: Dictionary, waypoints: Array = []) -> void:
	clear_preview()
	show_grid(true)
	var valid: bool = bool(prev.get("valid", false))
	var col: Color = Color(0.02, 0.62, 0.36, 0.78) if valid else Color(0.85, 0.12, 0.12, 0.78)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col; mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.emission_enabled = true; mat.emission = col; mat.emission_energy_multiplier = 0.35
	var bridge_mat := StandardMaterial3D.new()
	bridge_mat.albedo_color = Color(0.22, 0.78, 1.0, 0.78); bridge_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bridge_mat.emission_enabled = true; bridge_mat.emission = Color("#38bdf8"); bridge_mat.emission_energy_multiplier = 0.4
	var bridge_set: Dictionary = {}
	for bp in prev.get("bridges", []):
		bridge_set[bp] = true
	for p in prev.get("tiles", []):
		var wpos: Vector3 = grid_to_world(float(p.x), float(p.y))
		wpos.y = maxf(0.55, wpos.y) + 0.32
		_add_box(preview_root, Vector3(TILE_SIZE * 0.62, 0.16, TILE_SIZE * 0.62), wpos, bridge_mat if bridge_set.has(p) else mat)

	# Glowing 3D Origin [A], Waypoint [WP1..N], and Destination [B] Beacon Pins!
	for idx in range(waypoints.size()):
		var wp: Vector2i = waypoints[idx]
		var bpos: Vector3 = grid_to_world(float(wp.x), float(wp.y))
		bpos.y = maxf(0.55, bpos.y)
		var is_start: bool = (idx == 0)
		var is_end: bool = (idx == waypoints.size() - 1 and waypoints.size() >= 2)
		var pin_col: Color = Color("#10b981") if is_start else (Color("#38bdf8") if is_end else Color("#f59e0b"))
		var pmat := StandardMaterial3D.new()
		pmat.albedo_color = pin_col; pmat.emission_enabled = true; pmat.emission = pin_col; pmat.emission_energy_multiplier = 2.2
		_add_cyl(preview_root, 0.14, 0.14, 2.35, bpos + Vector3(0.0, 1.20, 0.0), pmat, 12)
		_add_cyl(preview_root, 0.75, 0.75, 0.10, bpos + Vector3(0.0, 0.35, 0.0), pmat, 18)


func _process(delta: float) -> void:
	if _dirty_structures:
		rebuild_structures()
	elif _dirty_infra:
		rebuild_infra()
	for r in _animated_rotors:
		if is_instance_valid(r):
			if r.get_child_count() == 3:
				r.rotate_z(delta * 1.45)
			else:
				r.rotate_y(delta * 1.8)
