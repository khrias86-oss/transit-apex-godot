class_name WorldBuilder3D
extends Node3D

signal continent_reveal_requested(continents: Array)

const TILE_SIZE: float = 4.0
const CHUNK_TILES: int = 7  # 숲과 건물을 묶는 구역 크기(칸)
const STREAM_LOAD_MARGIN: float = 120.0    # 카메라가 대륙 경계에서 이 거리 안에 들면 이웃 대륙도 함께 불러온다
const STREAM_UNLOAD_MARGIN: float = 200.0  # 이 거리 밖으로 벗어나면 먼 대륙의 자세한 구역을 놓아준다
const OVERVIEW_PROXY_DIST: float = 980.0   # 이보다 멀리 축소하면 네 대륙 모두 먼 모습(땅 덩어리·도시 점)으로 전환
const STREAM_BUDGET_US: int = 6000         # 한 프레임 스트리밍 예산(6ms, 멈춤 0.5초 대비 여유 확보)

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
var terrain: TerrainView
var tracks: TrackView
var roads: RoadView
var cities: CityView
var stations_view: StationView
var way_view: WayView
var crossing_view: CrossingView
var streets: StreetLife
var wildlife: Wildlife
var _chimneys: Array = []
var _chimney_t: float = 0.0
var fleet_smoke: SmokeField
var nature_root: Node3D
var structures_root: Node3D
var infra_root: Node3D
var preview_root: Node3D
var weather_root: Node3D
var _weather_rain: GPUParticles3D
var _weather_snow: GPUParticles3D

var _grid_w: int = 28
var _grid_h: int = 28
var _night_factor: float = 0.0
var active_continents: Dictionary = {}     # 현재 자세히 그리는 대륙 id 집합
var overview_mode: bool = false            # 끝까지 축소해 네 대륙을 먼 모습으로 보는 상태
var _stream_focus_override: Vector3 = Vector3.INF
var _stream_dist_override: float = -1.0
var _was_expanded: bool = false
var _last_seed: int = -1
var _last_revealed_seed: int = -1
var _stream_check_t: float = 0.0

func _ready() -> void:
	_load_assets()
	_create_layers()
	_create_weather_particles()

func _create_layers() -> void:
	terrain = TerrainView.new(); terrain.name = "Terrain"; add_child(terrain)
	mat_terrain = terrain.mat
	mat_water = terrain.water
	nature_root = Node3D.new(); nature_root.name = "NatureLayer"; add_child(nature_root)
	structures_root = Node3D.new(); structures_root.name = "StructuresLayer"; add_child(structures_root)
	infra_root = Node3D.new(); infra_root.name = "InfraLayer"; add_child(infra_root)
	tracks = TrackView.new(); infra_root.add_child(tracks); tracks.setup(self)
	roads = RoadView.new(); infra_root.add_child(roads); roads.setup(self)
	cities = CityView.new(); structures_root.add_child(cities); cities.setup(self)
	stations_view = StationView.new(); structures_root.add_child(stations_view); stations_view.setup(self)
	way_view = WayView.new(); structures_root.add_child(way_view); way_view.setup(self)
	crossing_view = CrossingView.new(); structures_root.add_child(crossing_view); crossing_view.setup(self)
	streets = StreetLife.new(); structures_root.add_child(streets); streets.setup(self)
	wildlife = Wildlife.new(); structures_root.add_child(wildlife); wildlife.setup(self)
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

	# 3. Wind-Swaying Broadleaf Oak, Deep Alpine Spruce Conifer & Velvety Meadow Grass
	mat_leaves = ShaderMaterial.new()
	mat_leaves.shader = load("res://shaders/foliage_sway.gdshader")
	mat_leaves.set_shader_parameter("albedo_tex", tex_leaves_rgba)
	mat_leaves.set_shader_parameter("tint_color", Vector3(1.0, 1.0, 0.98))
	mat_leaves.set_shader_parameter("wind_strength", 0.11)
	mat_leaves.set_shader_parameter("wind_speed", 1.65)
	mat_leaves.set_shader_parameter("leaf_cutoff", 0.34)
	mat_leaves.set_shader_parameter("root_ao", 0.86)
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

func sample_height(wx: float, wz: float) -> float:
	return terrain.sample(wx, wz)


func on_map(p: Vector2) -> bool:
	return p.x >= 0.0 and p.y >= 0.0 and p.x < float(_grid_w) and p.y < float(_grid_h)


# 칸 좌표 → 바닥 좌표(높이 0)
func grid_flat(gx: float, gy: float) -> Vector3:
	return Vector3((gx - float(_grid_w) * 0.5 + 0.5) * TILE_SIZE, 0.0, (gy - float(_grid_h) * 0.5 + 0.5) * TILE_SIZE)


func tile_center(gx: float, gy: float) -> Vector3:
	return grid_flat(gx, gy)


# ===== 선로와 도로의 높이 =====
# 선로는 땅의 높낮이를 그대로 따라가지 않는다. 이웃 칸과의 차이가 GRADE를 넘지 않게 깎고 돋운 뒤, 땅을 거기에 맞춘다.
const GRADE: float = 0.26          # 한 칸(16m)에 오르내리는 한도(약 6.5%)
const ROAD_GRADE: float = 0.42
const RELIEF_STEP_Y: float = 0.45       # 높낮이 지도(relief) 고도 1단계의 화면 높이
const RELIEF_RAIL_GRADE: float = 0.46   # 높낮이 지도 선로 1칸 오르내림 한도(1단계)
const RELIEF_ROAD_GRADE: float = 0.48   # 높낮이 지도 도로 1칸 오르내림 한도(1단계)
const BRIDGE_Y: float = 1.15
var _way_y: Dictionary = {}        # 칸 번호 → 선로·도로 높이

func _shape_ways() -> bool:
	var ways: Dictionary = {}
	var tiles: Array = engine.state["tiles"]
	var relief: bool = WorldGen.is_relief(engine.state)
	var rail_lim: float = RELIEF_RAIL_GRADE if relief else GRADE
	var road_lim: float = RELIEF_ROAD_GRADE if relief else ROAD_GRADE
	var span_ids: Array = []       # 높낮이 지도에서 양쪽 끝 높이를 이어 맞출 다리·터널 칸
	for i: int in range(tiles.size()):
		var t: Dictionary = tiles[i]
		if t["rail_owner"] == "" and t["road_owner"] == "" and t["station_id"] == "":
			continue
		var is_bridge: bool = t["terrain"] == "water" or (relief and t["bridge"] != "")
		var is_tunnel: bool = t["tunnel"] != "" or t["terrain"] == "mountain"
		var y: float = maxf(0.42 if relief else 0.50, terrain.base[i])
		if t["terrain"] == "water":
			y = BRIDGE_Y
		elif relief and t["bridge"] != "":
			y = maxf(BRIDGE_Y, terrain.base[i] + 0.9)
		elif is_tunnel:
			y = maxf(0.50, terrain.base[i] - 1.2) if relief else (1.2 if t["terrain"] != "mountain" else 2.0)
		var both: bool = t["rail_owner"] != "" and t["road_owner"] != "" and t["station_id"] == ""   # 건널목 앞뒤는 거의 평평하다
		ways[i] = [y, y, 0.04 if both else (rail_lim if t["rail_owner"] != "" else road_lim), is_bridge, String(t.get("lot_town", "")) != "", is_tunnel]
		if relief and (is_bridge or is_tunnel):
			span_ids.append(i)
	# 높낮이 지도: 협곡 다리와 절벽 터널 높이를 양쪽 지상 진입 칸 높이 사이로 부드럽게 보간한다
	if relief and not span_ids.is_empty():
		for _p: int in range(16):
			for i: int in span_ids:
				var t: Dictionary = tiles[i]
				var sum_y: float = 0.0
				var cnt: int = 0
				for d: Vector2i in SmartPathfinder.DIRS:
					var q := Vector2i(int(t["x"]) + d.x, int(t["y"]) + d.y)
					if q.x >= 0 and q.y >= 0 and q.x < _grid_w and q.y < _grid_h:
						var j: int = q.y * _grid_w + q.x
						if ways.has(j):
							sum_y += float(ways[j][0])
							cnt += 1
				if cnt > 0:
					var ny: float = sum_y / float(cnt)
					if bool(ways[i][3]):
						ny = maxf(ny, BRIDGE_Y if t["terrain"] == "water" else terrain.base[i] + 0.55)
					ways[i][0] = ny
	# 이웃을 서로 끌어당겨 한도를 맞춘다
	var ids: Array = ways.keys()
	var links: Array = []
	for i: int in ids:
		var t: Dictionary = tiles[i]
		for d: Vector2i in [Vector2i(1, 0), Vector2i(0, 1)]:
			var q := Vector2i(int(t["x"]) + d.x, int(t["y"]) + d.y)
			if q.x < _grid_w and q.y < _grid_h and ways.has(q.y * _grid_w + q.x):
				links.append([ways[i], ways[q.y * _grid_w + q.x]])
	for _pass: int in range(48):
		var worst: float = 0.0
		for l: Array in links:
			var a: Array = l[0]
			var b: Array = l[1]
			var lim: float = minf(a[2], b[2])
			var diff: float = float(b[0]) - float(a[0])
			var over: float = absf(diff) - lim
			if over > 0.005:
				worst = maxf(worst, over)
				var wa: float = (0.75 if relief else 0.12) if a[3] else (0.25 if a[4] else 1.0)
				var wb: float = (0.75 if relief else 0.12) if b[3] else (0.25 if b[4] else 1.0)
				var fix: float = signf(diff) * over
				a[0] = float(a[0]) + fix * wa / (wa + wb)
				b[0] = float(b[0]) - fix * wb / (wa + wb)
		if worst < 0.02:
			break
	# 역은 평평해야 한다
	for st: Dictionary in engine.state["stations"]:
		var cells: Array = BuildSystem.cells_of(st)
		var sum: float = 0.0
		for c: Vector2i in cells:
			sum += float((ways.get(c.y * _grid_w + c.x, [terrain.base[c.y * _grid_w + c.x]]) as Array)[0])
		for c: Vector2i in cells:
			if ways.has(c.y * _grid_w + c.x):
				ways[c.y * _grid_w + c.x][0] = sum / float(cells.size())
	# 크게 도는 선로가 건널목 옆 칸에서 길과 만나면, 그 칸의 길도 건널목 높이에 맞춘다(안 하면 선로가 길 밑으로 들어간다)
	Crossings.scan(engine)
	for near: int in engine.crossing_near:
		if ways.has(near) and ways.has(engine.crossing_near[near]):
			ways[near][0] = ways[engine.crossing_near[near]][0]
	var changed: bool = false
	var water_changed: bool = false
	var node: PackedFloat32Array = terrain.base.duplicate()
	_way_y.clear()
	for i: int in ids:
		var y: float = ways[i][0]
		_way_y[i] = y
		var t: Dictionary = tiles[i]
		if t["terrain"] == "water" or (relief and t["bridge"] != ""):
			continue
		if t["tunnel"] != "":
			node[i] = maxf(node[i], y + 2.15) # 굴 위에는 흙이 덮인다
			# 넓은 굴의 옆구리가 드러나지 않게 이웃 땅도 함께 돋운다
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]:
				var q := Vector2i(int(t["x"]) + d.x, int(t["y"]) + d.y)
				if q.x < 0 or q.y < 0 or q.x >= _grid_w or q.y >= _grid_h:
					continue
				var j: int = q.y * _grid_w + q.x
				var nt: Dictionary = tiles[j]
				if not ways.has(j) and nt["terrain"] != "water" and nt["town_id"] == "" and nt["industry_id"] == "" and String(nt.get("lot_town", "")) == "":
					node[j] = maxf(node[j], y + (1.9 if d.x == 0 or d.y == 0 else 1.4))
			continue
		node[i] = y
	var calm := PackedFloat32Array()
	calm.resize(node.size())
	for i: int in range(node.size()):
		var t: Dictionary = tiles[i]
		if (ways.has(i) and t["tunnel"] == "") or t["town_id"] != "" or t["industry_id"] != "" or String(t.get("lot_town", "")) != "":
			calm[i] = 1.0
	_grade_bends(ways, node, calm)
	for i: int in range(node.size()):
		if absf(node[i] - terrain.node[i]) > 0.004 or calm[i] != terrain.calm[i]:
			changed = true
			if terrain.node[i] < 0.72 or node[i] < 0.72:
				water_changed = true
	if changed:
		terrain.node = node
		terrain.calm = calm
		terrain.upload(water_changed or not is_continent_world())
	return changed


func way_y(p: Vector2) -> float:
	var i: int = clampi(roundi(p.y), 0, _grid_h - 1) * _grid_w + clampi(roundi(p.x), 0, _grid_w - 1)
	return float(_way_y.get(i, maxf(0.5, terrain.node[i])))


# 크게 도는 선로는 모서리 안쪽의 빈 칸을 가로지른다. 그 칸의 땅을 선로 높이에 맞춰 깎거나 돋운다(안 하면 선로가 언덕 속으로 사라진다)
func _grade_bends(ways: Dictionary, node: PackedFloat32Array, calm: PackedFloat32Array) -> void:
	var sums: Dictionary = {}
	for r: Dictionary in tracks._all_paths():
		var path: Array = r["path"]
		for turn: Array in RouteSystem.bend_turns(path, func(p: Vector2i) -> bool: return engine.tile_at(p)["station_id"] != ""):
			var t: float = turn[1]
			if t < 0.75:
				continue
			var c: int = turn[0]
			var a := Vector2(path[c]) - Vector2(path[c - 1])
			var b := Vector2(path[c + 1]) - Vector2(path[c])
			var mid: Vector2 = Vector2(path[c]) - a * t + b * t
			for k: int in range(1, 12):
				var u: float = float(k) / 12.0
				var ang: float = u * PI * 0.5
				var p: Vector2 = mid + (a * sin(ang) - b * cos(ang)) * t
				var m: float = clampf(float(c) + (u * 2.0 - 1.0) * t, 0.0, float(path.size() - 1))
				var y: float = lerpf(way_y(path[floori(m)]), way_y(path[ceili(m)]), m - floorf(m))
				for ox: int in [0, 1]:
					for oy: int in [0, 1]:
						var q := Vector2i(floori(p.x) + ox, floori(p.y) + oy)
						if q.x < 0 or q.y < 0 or q.x >= _grid_w or q.y >= _grid_h or ways.has(q.y * _grid_w + q.x):
							continue
						var near: float = (1.0 - absf(p.x - q.x)) * (1.0 - absf(p.y - q.y))
						if near > 0.05:
							var s: Array = sums.get_or_add(q.y * _grid_w + q.x, [0.0, 0.0])
							s[0] += y * near
							s[1] += near
	_grade_yards(ways, sums)
	for i: int in sums:
		var t: Dictionary = engine.state["tiles"][i]
		if t["terrain"] != "water" and t["town_id"] == "" and t["industry_id"] == "" and String(t.get("lot_town", "")) == "":
			node[i] = float(sums[i][0]) / float(sums[i][1])
			calm[i] = 1.0


# 역의 선로는 한 칸보다 넓게 벌어진다. 승강장 옆과 문 앞 양옆의 빈 칸을 역 높이로 고른다(안 하면 바깥 선로가 흙에 덮인다)
func _grade_yards(ways: Dictionary, sums: Dictionary) -> void:
	for st: Dictionary in engine.state["stations"]:
		if st["kind"] != "rail" or String(st.get("axis", "")) == "":
			continue
		var along: Vector2i = Vector2i(1, 0) if st["axis"] == "h" else Vector2i(0, 1)
		var side := Vector2i(along.y, along.x)
		var y: float = way_y(Vector2(st["x"], st["y"]))
		for c: Vector2i in BuildSystem.cells_of(st):
			for k: int in [-2, -1, 0, 1, 2]:
				for s: int in [-1, 1]:
					var q: Vector2i = c + along * k + side * s
					if q.x < 0 or q.y < 0 or q.x >= _grid_w or q.y >= _grid_h or ways.has(q.y * _grid_w + q.x):
						continue
					var w: float = 1.0 if absi(k) < 2 else 0.4
					var sum: Array = sums.get_or_add(q.y * _grid_w + q.x, [0.0, 0.0])
					sum[0] += y * w
					sum[1] += w


func track_heights(path: Array) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for p: Vector2 in path:
		out.append(way_y(p) + 0.09)
	return out


func road_heights(path: Array) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for p: Vector2 in path:
		out.append(way_y(p))
	return out


func track_height_sig(path: Array) -> int:
	var sig: int = 0
	for p: Vector2 in path:
		sig = hash([sig, snappedf(way_y(p), 0.01)])
	return sig


func road_y(t: Dictionary) -> float:
	return way_y(Vector2(t["x"], t["y"]))


func station_y(st: Dictionary) -> float:
	return way_y(Vector2(st["x"], st["y"])) + (0.09 if st["kind"] == "rail" else 0.0)


func get_track_surface_y(wx: float, wz: float) -> float:
	var g: Vector2i = world_to_grid(Vector3(wx, 0.0, wz))
	return way_y(Vector2(g)) + 0.09


var builds: int = 0                # 세상을 통째로 다시 지은 횟수


func is_continent_world() -> bool:
	return engine != null and not engine.state.is_empty() and Continents.is_expanded(engine.state)


func continent_world_rect(c: Dictionary) -> Rect2:
	var r: Rect2i = c["rect"]
	var x0: float = (float(r.position.x) - float(_grid_w) * 0.5) * TILE_SIZE
	var z0: float = (float(r.position.y) - float(_grid_h) * 0.5) * TILE_SIZE
	return Rect2(x0, z0, float(r.size.x) * TILE_SIZE, float(r.size.y) * TILE_SIZE)


# 대륙 안 도시들의 무게중심(격자 좌표)을 구한다. 도시가 없으면 대륙 중앙을 돌려준다.
func continent_center_grid(c: Dictionary) -> Vector2:
	var r: Rect2i = c["rect"]
	if engine != null and not engine.state.is_empty():
		var sum := Vector2.ZERO
		var cnt: int = 0
		for tw: Dictionary in engine.state["towns"]:
			var p := Vector2i(int(tw["x"]), int(tw["y"]))
			if r.has_point(p):
				sum += Vector2(p)
				cnt += 1
		if cnt > 0:
			return sum / float(cnt)
	return Vector2(r.position) + Vector2(r.size) * 0.5


func set_stream_focus(wpos: Vector3, cam_dist: float = 100.0) -> void:
	_stream_focus_override = Vector3(wpos.x, 0.0, wpos.z)
	_stream_dist_override = cam_dist
	update_active_continents()


func clear_stream_focus() -> void:
	_stream_focus_override = Vector3.INF
	_stream_dist_override = -1.0


func stream_focus_pos() -> Vector3:
	if _stream_focus_override.is_finite():
		return _stream_focus_override
	var vp: Viewport = get_viewport()
	var cam: Camera3D = vp.get_camera_3d() if vp != null else null
	if cam != null:
		var rig: Node = cam.get_parent()
		if rig is CameraRig3D:
			var tp: Vector3 = (rig as CameraRig3D).target_pos
			return Vector3(tp.x, 0.0, tp.z)
		return Vector3(cam.global_position.x, 0.0, cam.global_position.z)
	if is_continent_world():
		var conts: Array = engine.state.get("continents", [])
		if not conts.is_empty():
			var c0: Vector2 = continent_center_grid(conts[0])
			return grid_flat(c0.x, c0.y)
	return Vector3.ZERO


func stream_cam_dist() -> float:
	if _stream_dist_override >= 0.0:
		return _stream_dist_override
	var vp: Viewport = get_viewport()
	var cam: Camera3D = vp.get_camera_3d() if vp != null else null
	if cam != null:
		var rig: Node = cam.get_parent()
		if rig is CameraRig3D:
			return (rig as CameraRig3D).distance
		return maxf(40.0, cam.global_position.y / 0.72)
	return 100.0


static func _dist_to_rect(p: Vector2, r: Rect2) -> float:
	var dx: float = maxf(0.0, maxf(r.position.x - p.x, p.x - r.end.x))
	var dy: float = maxf(0.0, maxf(r.position.y - p.y, p.y - r.end.y))
	return sqrt(dx * dx + dy * dy)


# 카메라 위치와 거리에 따라 자세히 그릴 대륙 집합을 갱신하고, 멀어진 대륙은 놓아준다.
func update_active_continents(force: bool = false) -> bool:
	if not is_continent_world():
		if force or not active_continents.is_empty() or overview_mode:
			active_continents.clear()
			overview_mode = false
		return false
	var focus: Vector3 = stream_focus_pos()
	var dist: float = stream_cam_dist()
	var continents: Array = engine.state.get("continents", [])
	var next_overview: bool = dist >= OVERVIEW_PROXY_DIST
	var next_active: Dictionary = {}
	if not next_overview:
		var f2 := Vector2(focus.x, focus.z)
		var g: Vector2i = world_to_grid(focus)
		var home_id: String = Continents.continent_of(engine.state, g)
		if home_id != "":
			next_active[home_id] = true
		for c: Dictionary in continents:
			var cid: String = String(c["id"])
			var wr: Rect2 = continent_world_rect(c)
			var d: float = _dist_to_rect(f2, wr)
			var margin: float = STREAM_UNLOAD_MARGIN if active_continents.has(cid) else STREAM_LOAD_MARGIN
			if d <= margin:
				next_active[cid] = true
		if next_active.is_empty() and not continents.is_empty():
			next_active[String(continents[0]["id"])] = true
	if not force and next_overview == overview_mode and next_active == active_continents:
		return false
	active_continents = next_active
	overview_mode = next_overview
	terrain.set_active_continents(active_continents, overview_mode, focus)
	cities.set_active_continents(active_continents, overview_mode)
	stations_view.set_active_continents(active_continents, overview_mode)
	roads.set_active_continents(active_continents, overview_mode)
	tracks.set_active_continents(active_continents, overview_mode)
	wildlife.set_active_continents(active_continents, overview_mode)
	_sync_nature_continents()
	return true


# 프레임 예산(budget_us) 안에서 지형·역·도시·도로·철도·자연·야생을 우선순위대로 나누어 만든다.
func step_stream(budget_us: int = STREAM_BUDGET_US) -> bool:
	if engine == null or engine.state.is_empty():
		return false
	if is_continent_world():
		update_active_continents()
	var t0: int = Time.get_ticks_usec()
	var remain: int = budget_us
	if terrain.step_stream(maxi(500, remain)):
		return true
	remain = budget_us - (Time.get_ticks_usec() - t0)
	if remain <= 0:
		return has_pending_stream()
	if stations_view.step_stream(maxi(500, remain)):
		return true
	remain = budget_us - (Time.get_ticks_usec() - t0)
	if remain <= 0:
		return has_pending_stream()
	if cities.step_stream(maxi(500, remain)):
		return true
	remain = budget_us - (Time.get_ticks_usec() - t0)
	if remain <= 0:
		return has_pending_stream()
	if roads.step_stream(maxi(500, remain)):
		return true
	remain = budget_us - (Time.get_ticks_usec() - t0)
	if remain <= 0:
		return has_pending_stream()
	if tracks.step_stream(maxi(500, remain)):
		return true
	remain = budget_us - (Time.get_ticks_usec() - t0)
	if remain <= 0:
		return has_pending_stream()
	_stream_nature(maxi(500, remain))
	remain = budget_us - (Time.get_ticks_usec() - t0)
	if remain > 0:
		wildlife.step_stream(remain)
	return has_pending_stream()


func has_pending_stream() -> bool:
	return (
		terrain.pending_chunk_count() > 0
		or stations_view.pending_count() > 0
		or cities.pending_count() > 0
		or roads.pending_count() > 0
		or tracks.pending_count() > 0
		or not _nature_dirty.is_empty()
		or wildlife.pending_sector_count() > 0
	)


func rebuild_all() -> void:
	if engine == null or engine.state.is_empty():
		return
	var expanded_now: bool = Continents.is_expanded(engine.state)
	var cur_seed: int = int(engine.state["config"].get("seed", 0))
	var trigger_reveal: bool = false
	if expanded_now:
		# 2막→3막 확장 전환이거나, 3막 본편을 새로 시작할 때(저장 불러오기 제외) 한 번만 3막 열림 장면을 알린다
		var from_carry: bool = (not _was_expanded) and (_last_seed == cur_seed) and builds > 0
		var fresh_act3: bool = int(engine.state.get("tick", 0)) == 0 and Campaign.uses_continents(MissionSystem.current(engine)) and _last_revealed_seed != cur_seed
		trigger_reveal = from_carry or fresh_act3
	_was_expanded = expanded_now
	_last_seed = cur_seed

	_grid_w = int(engine.state["width"])
	_grid_h = int(engine.state["height"])
	_chunk_sig.clear()
	_nature_dirty.clear()
	for key: Vector2i in _chunk_nodes:
		if is_instance_valid(_chunk_nodes[key]):
			(_chunk_nodes[key] as Node3D).queue_free()
	_chunk_nodes.clear()
	active_continents.clear()
	overview_mode = false
	ModelLib.forget()
	builds += 1
	for part: Node3D in [tracks, roads, cities, stations_view, way_view, crossing_view, streets, wildlife]:
		part.call("clear")
	terrain.setup_continents(engine.state.get("continents", []))
	terrain.set_relief(WorldGen.is_relief(engine.state))
	terrain.setup(_grid_w, _grid_h, _natural_heights(), _use_image())
	var look: Dictionary = Lands.of(engine)["look"]
	terrain.set_look(look)
	var dry: float = 0.62 if engine.state["config"].get("preset", "") == "desert" else 0.0
	for m: ShaderMaterial in [mat_leaves, mat_conifer]:
		m.set_shader_parameter("snow", (0.9 if m == mat_leaves else 0.6) if float(look.get("snow_cover", 0.0)) > 0.5 else 0.0)
		m.set_shader_parameter("dry", dry)
	for m: ShaderMaterial in [ModelLib.material(), ModelLib.instanced_material(), ModelLib.ghost_material()]:
		m.set_shader_parameter("snow", 0.85 if float(look.get("snow_cover", 0.0)) > 0.5 else 0.0)
	_shape_ways()
	if expanded_now:
		# 300 대륙 세계: 전체 4대륙을 한 번에 짓지 않고 현재 대륙만 우선 등록한 뒤 프레임마다 나누어 만든다
		update_active_continents(true)
		way_view.refresh()
		crossing_view.refresh()
		step_stream(12000)
	else:
		rebuild_structures()
		rebuild_infra()
	clear_preview()
	if trigger_reveal:
		_last_revealed_seed = cur_seed
		continent_reveal_requested.emit(engine.state.get("continents", []))


func _natural_heights() -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(_grid_w * _grid_h)
	var tiles: Array = engine.state["tiles"]
	if WorldGen.is_relief(engine.state):
		for i: int in range(tiles.size()):
			var t: Dictionary = tiles[i]
			var x: float = float(t["x"])
			var y: float = float(t["y"])
			var elev: int = int(t["elevation"])
			var built: bool = String(t.get("lot_town", "")) != "" or t["town_id"] != "" or t["industry_id"] != "" or t["station_id"] != ""
			var v: float = float(elev) * RELIEF_STEP_Y
			match String(t["terrain"]):
				"water": v = -1.40
				"coast": v = 0.42
				"grass":
					if not built:
						v += 0.05 * sin(x * 0.45 + y * 0.33)
				"forest":
					if not built:
						v += 0.06 * cos(x * 0.52 - y * 0.41)
				"mountain":
					var peak_boost: float = 0.85 if elev >= 10 else 0.55
					v += peak_boost * maxf(0.0, terrain.crag_at(x * 5.0, y * 5.0) + 0.22)
			out[i] = v
		# 언덕·산 내부만 완만히 섞되, 절벽(3단계 이상 단차)과 도시·산업·평지 터는 그대로 날카롭게 보존한다
		var soft_r: PackedFloat32Array = out.duplicate()
		for y: int in range(1, _grid_h - 1):
			for x: int in range(1, _grid_w - 1):
				var i: int = y * _grid_w + x
				var t: Dictionary = tiles[i]
				var e: int = int(t["elevation"])
				if e < WorldGen.RELIEF_HILL_MIN or String(t.get("lot_town", "")) != "" or t["town_id"] != "" or t["industry_id"] != "":
					continue
				var sum_v: float = out[i] * 0.64
				var sum_w: float = 0.64
				for off: int in [-1, 1, -_grid_w, _grid_w]:
					var ni: int = i + off
					if absi(e - int(tiles[ni]["elevation"])) <= 2:
						sum_v += out[ni] * 0.09
						sum_w += 0.09
				soft_r[i] = sum_v / sum_w
		return soft_r
	for i: int in range(tiles.size()):
		var t: Dictionary = tiles[i]
		var x: float = float(t["x"])
		var y: float = float(t["y"])
		var v: float = 0.62
		match String(t["terrain"]):
			"water": v = -1.40
			"coast": v = 0.36
			"grass": v = 0.66 + 0.12 * sin(x * 0.45 + y * 0.33)
			"forest": v = 0.78 + 0.16 * cos(x * 0.52 - y * 0.41)
			"hill": v = 2.1 if int(t["elevation"]) == 2 else 3.4
			"mountain": v = 5.0 + 3.2 * maxf(0.0, terrain.crag_at(x * 5.0, y * 5.0) + 0.3)
		if String(t.get("lot_town", "")) != "" or t["town_id"] != "" or t["industry_id"] != "":
			v = clampf(v, 0.66, 1.1) if int(t["elevation"]) > 1 else 0.70
		out[i] = v
	# 언덕과 산은 이웃과 섞어 계단처럼 보이지 않게 한다
	var soft: PackedFloat32Array = out.duplicate()
	for y: int in range(1, _grid_h - 1):
		for x: int in range(1, _grid_w - 1):
			var i: int = y * _grid_w + x
			if int(tiles[i]["elevation"]) >= 2:
				soft[i] = out[i] * 0.52 + (out[i - 1] + out[i + 1] + out[i - _grid_w] + out[i + _grid_w]) * 0.12
	return soft


# 칸 쓰임: 빨강 도시, 초록 밭(도시·농장 둘레의 평지), 파랑 숲.
# 바이트 버퍼에 직접 써서 300×300 지도에서도 빠르게 만든다.
func _use_image() -> Image:
	var n: int = _grid_w * _grid_h
	var buf := PackedByteArray()
	buf.resize(n * 3)
	var use_crops: bool = bool(Lands.of(engine)["look"].get("crops", true))
	var sx: PackedFloat32Array = PackedFloat32Array()
	var sy: PackedFloat32Array = PackedFloat32Array()
	var sr: PackedFloat32Array = PackedFloat32Array()
	var sr_hi2: PackedFloat32Array = PackedFloat32Array()
	for town: Dictionary in engine.state["towns"]:
		sx.append(float(town["x"]))
		sy.append(float(town["y"]))
		var r: float = 9.0 + TownSystem.radius_of(town)
		sr.append(r)
		sr_hi2.append((r + 3.0) * (r + 3.0))
	var spot_n: int = sx.size()
	var tiles: Array = engine.state["tiles"]
	for i: int in range(n):
		var t: Dictionary = tiles[i]
		var off: int = i * 3
		if String(t.get("lot_town", "")) != "" or t["town_id"] != "" or t["industry_id"] != "":
			buf[off] = 64 if t.get("lot", "") in ["house", "park"] else 255
		elif t["terrain"] == "forest":
			buf[off + 2] = 255
		elif use_crops and t["terrain"] == "grass":
			var hx: float = float(t["x"])
			var hy: float = float(t["y"])
			for j: int in range(spot_n):
				var dx: float = sx[j] - hx
				var dy: float = sy[j] - hy
				var d2: float = dx * dx + dy * dy
				if d2 >= sr_hi2[j]:
					continue
				var far: float = sqrt(d2) - sr[j]
				if far < -3.0 or far < 3.0 * terrain.crag_at(hx * 6.0, hy * 6.0):
					buf[off + 1] = 255
					break
	# 숲속에 한두 칸만 남은 밭은 동그란 얼룩으로 보인다. 이웃한 밭이 둘은 있어야 밭이다
	for _pass: int in range(2):
		var was: PackedByteArray = buf.duplicate()
		for y: int in range(1, _grid_h - 1):
			var row: int = y * _grid_w
			for x: int in range(1, _grid_w - 1):
				var g_off: int = (row + x) * 3 + 1
				if was[g_off] > 127:
					var cnt: int = int(was[g_off - 3] > 127) + int(was[g_off + 3] > 127) + int(was[g_off - _grid_w * 3] > 127) + int(was[g_off + _grid_w * 3] > 127)
					if cnt < 2:
						buf[g_off] = 0
	return Image.create_from_data(_grid_w, _grid_h, false, Image.FORMAT_RGB8, buf)


func _clear_children(node: Node) -> void:
	for c in node.get_children():
		c.queue_free()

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

# 넓은잎나무의 잎: 큰 덩이 몇 개를 정하고, 그 겉을 잎가지 그림으로 비늘처럼 덮는다.
# 법선은 덩이 바깥을 보게 해서 둥근 볼륨으로 빛을 받고, 안쪽과 아래쪽은 꼭짓점 색으로 어둡다.
func _make_leafy_crown(lobes: Array, card: float, seed_val: int) -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var low: float = 99.0
	var high: float = -99.0
	for l: Array in lobes:
		low = minf(low, (l[0] as Vector3).y - float(l[1])); high = maxf(high, (l[0] as Vector3).y + float(l[1]))
	for l: Array in lobes:
		var c: Vector3 = l[0]
		var r: float = l[1]
		var n: int = l[2]
		for i: int in range(n):
			# 구면에 고르게 뿌리되 바닥은 비운다
			var y: float = lerpf(0.96, -0.55, (float(i) + 0.5) / float(n))
			var a: float = float(i) * 2.39996 + rng.randf_range(-0.3, 0.3)
			var d := Vector3(cos(a) * sqrt(1.0 - y * y), y, sin(a) * sqrt(1.0 - y * y))
			var face: Vector3 = (d + Vector3(rng.randf_range(-0.35, 0.35), rng.randf_range(-0.1, 0.4), rng.randf_range(-0.35, 0.35))).normalized()
			var side: Vector3 = Vector3.UP.cross(face)
			side = Vector3.RIGHT if side.length_squared() < 0.02 else side.normalized()
			var up: Vector3 = face.cross(side)
			var spin: float = rng.randf_range(-0.7, 0.7)
			var u: Vector3 = (side * cos(spin) + up * sin(spin)) * card * rng.randf_range(0.42, 0.56)
			var v: Vector3 = (up * cos(spin) - side * sin(spin)) * card * rng.randf_range(0.42, 0.56)
			var m: Vector3 = c + d * r * 0.78
			var pts: Array = [m - u - v, m + u - v, m + u + v, m - u + v]
			var uvs: Array = [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]
			for k: int in [0, 1, 2, 0, 2, 3]:
				var p: Vector3 = pts[k]
				var shade: float = lerpf(0.62, 1.12, clampf((p.y - low) / (high - low) * 1.25, 0.0, 1.0)) * lerpf(0.7, 1.0, clampf((p - c).length() / r, 0.0, 1.0))
				st.set_color(Color(shade, shade, shade)); st.set_uv(uvs[k])
				st.set_normal(((p - c).normalized() + Vector3(0, 0.35, 0) + Vector3(c.x, 0, c.z) * 0.5).normalized())
				st.add_vertex(p)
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
	for yard: Rect2 in _yards:
		if yard.has_point(Vector2(wx, wz)):
			return true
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
var _mesh_birch: ArrayMesh
var _mat_rock: StandardMaterial3D


# 0 낮음(휴대폰 화질), 1 보통, 2 높음. 풀과 소품의 양·보이는 거리를 정한다.
func set_detail(level: int) -> void:
	if level == _detail and not _chunk_sig.is_empty():
		return
	_detail = level
	_mark_nature()
	if engine != null and not engine.state.is_empty():
		cities.refresh()
		roads.refresh()
		stations_view.refresh()
		wildlife.clear()


func low_detail() -> bool:
	return _detail == 0


# 건설 중에 땅 위에 칸 눈금을 켠다.
func show_grid(on: bool) -> void:
	mat_terrain.set_shader_parameter("grid_amount", 1.0 if on else 0.0)


# 활주로 앞뒤 여덟 칸은 비행기가 낮게 지나는 자리라 나무와 건물을 두지 않는다
func _under_flight(x: int, y: int) -> bool:
	for st: Dictionary in engine.state["stations"]:
		if st["kind"] != "airport":
			continue
		var dx: int = absi(x - int(st["x"]))
		var dy: int = absi(y - int(st["y"]))
		if String(st.get("axis", "h")) == "v":
			var swap: int = dx
			dx = dy
			dy = swap
		if dx <= 9 and dy <= (0 if dx < 6 else 1):
			return true
	return false


func _occupied(x: int, y: int) -> bool:
	if x < 0 or y < 0 or x >= _grid_w or y >= _grid_h:
		return false
	var t: Dictionary = engine.state["tiles"][y * _grid_w + x]
	return t["rail_owner"] != "" or t["road_owner"] != "" or t["station_id"] != "" or t["town_id"] != "" or t["industry_id"] != ""


# 건물이나 공장 터인가. 선로가 크게 돌 때 비켜 간다
func built_on(p: Vector2i) -> bool:
	if not on_map(Vector2(p)):
		return false
	var t: Dictionary = engine.state["tiles"][p.y * _grid_w + p.x]
	return (t["town_id"] != "" or t["industry_id"] != "") and t["rail_owner"] == ""


func _build_nature_multimeshes() -> void:
	if _mesh_oak == null:
		_mesh_oak = _make_leafy_crown([[Vector3(0, 1.62, 0), 0.82, 10], [Vector3(0.52, 1.22, 0.14), 0.56, 6], [Vector3(-0.40, 1.26, 0.40), 0.56, 6], [Vector3(-0.14, 1.20, -0.52), 0.58, 6]], 1.12, 5)
		_mesh_birch = _make_leafy_crown([[Vector3(0, 2.36, 0), 0.44, 7], [Vector3(0.08, 1.76, 0.06), 0.58, 9], [Vector3(-0.08, 1.14, -0.04), 0.52, 7]], 0.94, 9)
		_mesh_pine = _make_alpine_conifer_mesh()
		_mesh_grass = _make_bowed_meadow_tuft_mesh(0.62, 0.30)
		_mesh_rock = _make_craggy_rock_mesh()
		_mesh_trunk = CylinderMesh.new()
		_mesh_trunk.top_radius = 0.065; _mesh_trunk.bottom_radius = 0.165; _mesh_trunk.height = 1.42; _mesh_trunk.radial_segments = 6; _mesh_trunk.rings = 1
		_mat_rock = StandardMaterial3D.new()
		_mat_rock.albedo_texture = tex_cliff_albedo; _mat_rock.albedo_color = Color("#8a837a"); _mat_rock.roughness = 0.90
		_mat_rock.uv1_triplanar = true; _mat_rock.uv1_scale = Vector3(0.55, 0.55, 0.55)


# 나무는 카메라 가까운 구역부터 한 프레임에 한두 구역씩 심는다. 큰 지도도 멈추지 않고 뜬다.
var _nature_dirty: Dictionary = {}


func _nature_chunk_in_active(key: Vector2i) -> bool:
	if not is_continent_world():
		return true
	if overview_mode:
		return false
	if active_continents.is_empty():
		return true
	var cr := Rect2i(key.x * CHUNK_TILES, key.y * CHUNK_TILES, CHUNK_TILES, CHUNK_TILES)
	for c: Dictionary in engine.state.get("continents", []):
		if active_continents.has(String(c["id"])) and cr.intersects(c["rect"] as Rect2i):
			return true
	return false


# 대륙이 바뀔 때 비활성 대륙의 숲 청크를 놓아주고, 새로 들어온 대륙의 숲 청크만 대기열에 올린다.
func _sync_nature_continents() -> void:
	if engine == null or engine.state.is_empty():
		return
	_build_nature_multimeshes()
	_mark_bends()
	for key: Vector2i in _chunk_nodes.keys():
		if not _nature_chunk_in_active(key):
			if is_instance_valid(_chunk_nodes[key]):
				(_chunk_nodes[key] as Node3D).queue_free()
			_chunk_nodes.erase(key)
			_chunk_sig.erase(key)
	for key: Vector2i in _nature_dirty.keys():
		if not _nature_chunk_in_active(key):
			_nature_dirty.erase(key)
	if overview_mode:
		return
	var nx: int = ceili(float(_grid_w) / CHUNK_TILES)
	var ny: int = ceili(float(_grid_h) / CHUNK_TILES)
	for cy: int in range(ny):
		for cx: int in range(nx):
			var key := Vector2i(cx, cy)
			if _nature_chunk_in_active(key) and not _chunk_nodes.has(key):
				_nature_dirty[key] = true


func _mark_nature() -> void:
	if engine == null or engine.state.is_empty():
		return
	_build_nature_multimeshes()
	_mark_bends()
	if is_continent_world():
		if overview_mode:
			return
		var nx: int = ceili(float(_grid_w) / CHUNK_TILES)
		var ny: int = ceili(float(_grid_h) / CHUNK_TILES)
		for cy: int in range(ny):
			for cx: int in range(nx):
				var key := Vector2i(cx, cy)
				if _nature_chunk_in_active(key):
					_nature_dirty[key] = true
		return
	for cy: int in range(ceili(float(_grid_h) / CHUNK_TILES)):
		for cx: int in range(ceili(float(_grid_w) / CHUNK_TILES)):
			_nature_dirty[Vector2i(cx, cy)] = true


# 이 구역에 걸치는 역 건물 터. 나무 잎이 벽에 닿지 않게 조금 넓힌다.
var _yards: Array = []

func _yards_near(key: Vector2i) -> Array:
	var here := Rect2(Vector2(key.x * CHUNK_TILES - _grid_w * 0.5, key.y * CHUNK_TILES - _grid_h * 0.5) * TILE_SIZE, Vector2.ONE * CHUNK_TILES * TILE_SIZE).grow(4.0)
	var out: Array = stations_view.yards().map(func(r: Rect2) -> Rect2: return r.grow(0.8)).filter(func(r: Rect2) -> bool: return r.intersects(here))
	out += cities.prop_yards().filter(func(r: Rect2) -> bool: return r.intersects(here))
	return out + _bends.get(key, [])


# 크게 도는 선로는 모서리 칸을 가로질러 옆 칸으로 나간다. 그 자리의 나무를 치우도록 구역마다 적어 둔다
var _bends: Dictionary = {}

func _mark_bends() -> void:
	_bends.clear()
	for rid: String in tracks.lanes:
		var lp: LanePath = tracks.lanes[rid]
		var k: int = 0
		while k < lp.pos.size():
			var p: Vector3 = lp.pos[k]
			k += 4
			# 역 문 앞에서는 승강장마다 선로가 부채꼴로 벌어진다
			var half: float = 1.5
			for d: Vector2i in [Vector2i(2, 0), Vector2i(-2, 0), Vector2i(0, 2), Vector2i(0, -2)]:
				var n: Vector2i = world_to_grid(p) + d
				if on_map(Vector2(n)) and engine.tile_at(n)["station_id"] != "":
					half = 3.4
			var free: bool = false
			for d: Vector2 in [Vector2(half, 0), Vector2(-half, 0), Vector2(0, half), Vector2(0, -half)]:
				var g: Vector2i = world_to_grid(p + Vector3(d.x, 0, d.y))
				free = free or not _occupied(g.x, g.y)
			if not free:
				continue
			var r := Rect2(p.x - half, p.z - half, half * 2.0, half * 2.0)
			var a := Vector2i(floori((r.position.x / TILE_SIZE + _grid_w * 0.5) / CHUNK_TILES), floori((r.position.y / TILE_SIZE + _grid_h * 0.5) / CHUNK_TILES))
			var b := Vector2i(floori((r.end.x / TILE_SIZE + _grid_w * 0.5) / CHUNK_TILES), floori((r.end.y / TILE_SIZE + _grid_h * 0.5) / CHUNK_TILES))
			for cy: int in range(a.y, b.y + 1):
				for cx: int in range(a.x, b.x + 1):
					(_bends.get_or_add(Vector2i(cx, cy), []) as Array).append(r)


func _nature_sig(key: Vector2i) -> int:
	var sig: int = hash([engine.state["config"]["seed"], engine.state["config"].get("preset", ""), _detail, int(engine.state["era"]), _yards_near(key)])
	for y: int in range(key.y * CHUNK_TILES - 1, (key.y + 1) * CHUNK_TILES + 1):
		for x: int in range(key.x * CHUNK_TILES - 1, (key.x + 1) * CHUNK_TILES + 1):
			sig = hash(sig * 4 + int(_occupied(x, y)) + 2 * int(_under_flight(x, y)))
	return sig


func _stream_nature(budget_us: int) -> void:
	if _nature_dirty.is_empty():
		return
	var eye: Vector3 = stream_focus_pos()
	var order: Array = []
	for key: Vector2i in _nature_dirty:
		var c := Vector2((float(key.x) + 0.5) * CHUNK_TILES - _grid_w * 0.5, (float(key.y) + 0.5) * CHUNK_TILES - _grid_h * 0.5) * TILE_SIZE
		order.append([c.distance_squared_to(Vector2(eye.x, eye.z)), key])
	order.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var t0: int = Time.get_ticks_usec()
	for e: Array in order:
		_nature_dirty.erase(e[1])
		if not _nature_chunk_in_active(e[1]):
			continue
		var sig: int = _nature_sig(e[1])
		if _chunk_sig.get(e[1], 0) != sig or not _chunk_nodes.has(e[1]):
			_chunk_sig[e[1]] = sig
			_plant_chunk(e[1])
		if Time.get_ticks_usec() - t0 > budget_us:
			return


# 빈 땅 가운데 몇 곳에는 농가, 풍차, 등대 같은 시골 풍경을 놓는다. 보기만 하는 것이라 길이나 건물이 들어서면 비켜난다.
# [모형, 땅, 나오는 시대, 사라지는 시대, 무게]
const COUNTRY: Array = [
	["farmhouse_a", "grass", 1, 9, 5], ["barn_a", "grass", 1, 9, 4], ["silo_a", "grass", 1, 9, 2], ["windmill_a", "grass", 1, 2, 2], ["greenhouse_a", "grass", 2, 9, 2], ["watertower_a", "grass", 1, 3, 1],
	["chapel_a", "grass", 1, 9, 1], ["gasstation_a", "grass", 1, 4, 1], ["solar_a", "grass", 4, 9, 3], ["windturbine_a", "grass", 4, 9, 2], ["camp_a", "forest", 1, 9, 3], ["ruin_a", "hill", 1, 9, 3], ["windturbine_a", "hill", 3, 9, 4],
	["lighthouse_a", "coast", 1, 9, 5], ["camp_a", "coast", 1, 9, 1]]
# 그 땅에서만 보이는 풍경. [모형, 땅, 무게]. 사막은 유럽 시골 대신 이것만 놓는다
const LAND_SPOTS: Dictionary = {
	"desert": [["sandrock_a", "grass", 5], ["sandarch_a", "grass", 1], ["oasis_a", "grass", 3], ["gasstation_a", "grass", 1], ["watertower_a", "grass", 1], ["solar_a", "grass", 1], ["sandrock_a", "hill", 4], ["sandarch_a", "hill", 2], ["ruin_a", "hill", 1], ["oasis_a", "forest", 3], ["lighthouse_a", "coast", 1], ["oasis_a", "coast", 2]],
	"arctic": [["igloo_a", "grass", 6], ["aurora_hut_a", "grass", 6], ["snowrock_a", "grass", 6], ["aurora_hut_a", "forest", 4], ["snowrock_a", "hill", 6], ["igloo_a", "coast", 3]],
	"delta": [["rice_field_a", "grass", 22], ["stilt_house_a", "grass", 8], ["shrine_a", "grass", 2], ["stilt_house_a", "forest", 3], ["stilt_house_a", "coast", 8], ["shrine_a", "hill", 3]],
	"archipelago": [["stilt_house_a", "coast", 6], ["stilt_house_a", "grass", 4], ["shrine_a", "hill", 3], ["rice_field_a", "grass", 4]],
	"highland": [["chalet_a", "grass", 10], ["chalet_a", "forest", 3], ["boulder_a", "grass", 4], ["boulder_a", "hill", 4], ["waterfall_a", "hill", 4], ["shrine_a", "hill", 2]],
	"moon": [["moon_rock_a", "grass", 9], ["moon_rock_a", "hill", 6], ["lander_old_a", "grass", 1], ["rover_small_a", "grass", 2], ["astronaut_a", "grass", 2], ["solar_field_a", "grass", 2]],
	"mars": [["mars_rock_a", "grass", 9], ["mars_arch_a", "grass", 2], ["mars_rock_a", "hill", 6], ["mars_arch_a", "hill", 3], ["rover_small_a", "grass", 2], ["astronaut_a", "grass", 1], ["solar_field_a", "grass", 2]],
	"balanced": [["boulder_a", "grass", 2], ["boulder_a", "hill", 3], ["waterfall_a", "hill", 2], ["chalet_a", "forest", 1]]
}
# 그 땅에서만 자라는 나무. share: 보통 나무 가운데 이만큼을 바꾼다. shore: 바닷가에 심는 나무
# one_per_chunk: 구역마다 한 종류만 골라 군락처럼 보이게 하고 그리기 호출을 아낀다
const FLORA: Dictionary = {
	"balanced": {"share": 0.14, "trees": ["cherry_a", "maple_a", "apple_a"], "shore": ["willow_a"], "one_per_chunk": true},
	"desert": {"share": 1.0, "trees": ["cactus_a", "cactus_b", "cactus_a", "joshua_a", "joshua_a", "dead_tree_a", "cactus_a"], "shore": ["palm_a", "palm_b"]},
	"arctic": {"share": 0.22, "trees": ["snowpine_a", "snowpine_b"], "shore": []},
	"delta": {"share": 0.26, "trees": ["bamboo_a", "banana_a", "bamboo_a", "palm_a", "cherry_a"], "shore": ["mangrove_a", "mangrove_a", "palm_b", "willow_a"]},
	"archipelago": {"share": 0.22, "trees": ["palm_a", "banana_a", "palm_b"], "shore": ["palm_a", "palm_b", "palm_b"]},
	"highland": {"share": 0.20, "trees": ["alpine_fir_a", "maple_a", "apple_a"], "shore": [], "one_per_chunk": true}
}


func _country_at(x: int, y: int, t: Dictionary) -> String:
	var roll: int = absi(hash([engine.state["config"]["seed"], x, y, "country"]))
	var land: String = engine.state["config"].get("preset", "balanced")
	# 삼각주의 논은 여러 칸이 이어져 들판을 이룬다
	var paddy: bool = land == "delta" and t["terrain"] == "grass" and absi(hash([engine.state["config"]["seed"], x / 4, y / 3, "paddy"])) % 100 < 13
	if (not paddy and roll % 1000 >= {"grass": 16, "forest": 6, "hill": 14, "coast": 30}.get(t["terrain"], 0) * (4 if land == "desert" else (3 if Lands.world(engine) == "space" else 1))) or _occupied(x, y):
		return ""
	var c := Vector2(float(x) - _grid_w * 0.5 + 0.5, float(y) - _grid_h * 0.5 + 0.5) * TILE_SIZE
	var low: float = 99.0
	var high: float = -99.0
	for d: Vector2 in [Vector2(-1.8, -1.8), Vector2(1.8, -1.8), Vector2(-1.8, 1.8), Vector2(1.8, 1.8), Vector2.ZERO]:
		var h: float = sample_height(c.x + d.x, c.y + d.y)
		low = minf(low, h)
		high = maxf(high, h)
	if high - low > {"hill": 0.9, "coast": 1.5}.get(t["terrain"], 0.45) or low < (-1.2 if t["terrain"] == "coast" else 0.4) or sample_height(c.x, c.y) < 0.3 or _is_blocked_by_infra(c.x, c.y, 3.2):
		return ""
	if paddy and ModelLib.names().has("rice_field_a"):
		return "rice_field_a"
	var era: int = int(engine.state["era"])
	var bag: Array = []
	for e: Array in COUNTRY:
		if e[1] == t["terrain"] and era >= int(e[2]) and era <= int(e[3]) and ModelLib.names().has(e[0]):
			for _i: int in range(int(e[4])):
				bag.append(e[0])
	if land == "desert" or Lands.world(engine) == "space":
		bag.clear()
	for e: Array in LAND_SPOTS.get(land, []):
		if e[1] == t["terrain"] and ModelLib.names().has(e[0]):
			for _i: int in range(int(e[2])):
				bag.append(e[0])
	return "" if bag.is_empty() else bag[(roll / 1000) % bag.size()]


# (wx, wz) 둘레 반경 r의 최저 높이와 고저차(max - min). 절벽 위 나무 부유를 막는다.
func _root_min_and_drop(wx: float, wz: float, r: float) -> Vector2:
	var h0: float = sample_height(wx, wz)
	var lo: float = h0
	var hi: float = h0
	for d: Vector2 in [Vector2(r, 0.0), Vector2(-r, 0.0), Vector2(0.0, r), Vector2(0.0, -r)]:
		var h: float = sample_height(wx + d.x, wz + d.y)
		lo = minf(lo, h)
		hi = maxf(hi, h)
	return Vector2(lo, hi - lo)


func _plant_chunk(key: Vector2i) -> void:
	if _chunk_nodes.has(key):
		(_chunk_nodes[key] as Node3D).queue_free()
	var root := Node3D.new()
	nature_root.add_child(root)
	_chunk_nodes[key] = root
	var center: Vector3 = Vector3((float(key.x) + 0.5) * CHUNK_TILES - _grid_w * 0.5, 0.0, (float(key.y) + 0.5) * CHUNK_TILES - _grid_h * 0.5) * TILE_SIZE
	root.position = center
	var oak: Array = []
	var cold: bool = float(Lands.of(engine)["look"].get("snow_cover", 0.0)) > 0.5
	var birch: Array = []
	var pine: Array = []
	var grass: Array = []
	var rock: Array = []
	var spots: Dictionary = {}
	_yards = _yards_near(key)
	var flights: bool = (engine.state["stations"] as Array).any(func(st: Dictionary) -> bool: return st["kind"] == "airport")
	var tuft_n: int = 0
	var wood: float = Lands.of(engine)["look"].get("trees", 1.0)
	var low: bool = low_detail()
	var own: Dictionary = FLORA.get(engine.state["config"].get("preset", "balanced"), {})
	var native: Array = (own.get("trees", []) as Array).filter(func(id: String) -> bool: return ModelLib.names().has(id))
	# 온대·고원은 구역마다 한 종만 군락으로 심어 자연스럽고 그리기 호출도 늘리지 않는다
	if bool(own.get("one_per_chunk", false)) and native.size() > 1:
		var grove_roll: int = absi(hash([engine.state["config"]["seed"], key.x, key.y, "grove"]))
		if engine.state["config"].get("preset", "balanced") == "balanced" and grove_roll % 2 == 1:
			native = []
		else:
			native = [native[(grove_roll / 2) % native.size()]]
	var shore: Array = (own.get("shore", []) as Array).filter(func(id: String) -> bool: return ModelLib.names().has(id))
	var rng := RandomNumberGenerator.new()
	var relief: bool = WorldGen.is_relief(engine.state)
	var max_tree_h: float = 4.6 if relief else 4.2
	for y: int in range(key.y * CHUNK_TILES, mini(_grid_h, (key.y + 1) * CHUNK_TILES)):
		for x: int in range(key.x * CHUNK_TILES, mini(_grid_w, (key.x + 1) * CHUNK_TILES)):
			var t: Dictionary = engine.state["tiles"][y * _grid_w + x]
			var terr: String = t["terrain"]
			if terr == "water" or t["town_id"] != "" or t["industry_id"] != "" or t["station_id"] != "" or (flights and _under_flight(x, y)):
				continue
			rng.seed = hash([engine.state["config"]["seed"], x, y])  # 칸마다 고정된 씨앗이라 다시 심어도 같은 숲이 된다
			var c := Vector2(float(x) - _grid_w * 0.5 + 0.5, float(y) - _grid_h * 0.5 + 0.5) * TILE_SIZE
			var spot: String = _country_at(x, y, t)
			if spot != "":
				# 가장 낮은 화질에서는 시골 장식 소품을 4분의 1로 줄인다
				if low and absi(hash([x, y, "low_spot"])) % 4 != 0:
					continue
				var turn: float = float(rng.randi() % 4) * PI * 0.5 + (0.0 if spot == "rice_field_a" else rng.randf_range(-0.25, 0.25))
				var ground: float = _root_min_and_drop(c.x, c.y, 1.2).x if relief else sample_height(c.x, c.y)
				(spots.get_or_add(spot, []) as Array).append(Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * 0.25), Vector3(c.x, ground - 0.06, c.y) - center))
				continue
			var trees: int = 10 if terr == "forest" else (3 if terr == "hill" else (2 if terr == "grass" and rng.randf() < 0.22 else 0))
			if terr == "coast" and not shore.is_empty() and rng.randf() < 0.4:
				trees = 2
			trees = roundi(float(trees) * wood + rng.randf_range(-0.49, 0.49)) if wood < 1.0 else trees
			for _i: int in range(trees):
				var p := c + Vector2(rng.randf_range(-1.9, 1.9), rng.randf_range(-1.9, 1.9))
				var sc: float = rng.randf_range(0.52, 0.92)
				var rot: float = rng.randf_range(0.0, TAU)
				var tall: float = rng.randf_range(0.92, 1.25)
				var pick: float = rng.randf()
				var tone: float = rng.randf_range(0.82, 1.06)
				var h: float = sample_height(p.x, p.y)
				if h < (0.12 if terr == "coast" else 0.38) or h > max_tree_h or _is_blocked_by_infra(p.x, p.y, 2.6):
					continue
				var root_y: float = h
				if relief:
					var md: Vector2 = _root_min_and_drop(p.x, p.y, 0.45)
					# 절벽 벽면(급경사)에는 나무가 공중에 뜨지 않게 심지 않는다
					if md.y > 0.42:
						continue
					root_y = md.x
				var kinds: Array = shore if terr == "coast" else native
				if not kinds.is_empty() and (terr == "coast" or fmod(pick * 53.0, 1.0) < float(own["share"])):
					if low and absi(hash([x, y, _i, "low_flora"])) % 4 != 0:
						continue
					var id: String = kinds[int(pick * 991.0) % kinds.size()]
					(spots.get_or_add(id, []) as Array).append(Transform3D(Basis(Vector3.UP, rot).scaled(Vector3.ONE * (0.17 if id == "alpine_fir_a" else 0.25) * (0.75 + sc * 0.5)), Vector3(p.x, root_y - 0.04, p.y) - center))
					continue
				if terr == "coast":
					continue
				var xf := Transform3D(Basis(Vector3.UP, rot).scaled(Vector3(sc, sc * tall, sc)), Vector3(p.x, root_y - 0.06, p.y) - center)
				if pick < (0.82 if cold else (0.72 if h > 1.55 else 0.34)):
					pine.append([xf, Color(tone, tone * 1.05, tone * 0.95)])
				else:
					(birch if fmod(pick * 97.0, 1.0) < 0.38 else oak).append([xf, Color(1.06, 0.86, 0.48) if pick > 0.94 else Color(tone, tone * 1.06, tone * 0.84)])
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
					var ry: float = _root_min_and_drop(p.x, p.y, 0.55).x if relief else sample_height(p.x, p.y)
					rock.append([Transform3D(Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(rs * 1.45, rs * 0.72, rs * 1.1)), Vector3(p.x, ry - 0.18, p.y) - center), Color.WHITE])
	_yards = []
	for id: String in spots:
		var far: float = 80.0 if low else (180.0 if id in ["cherry_a", "maple_a", "willow_a", "apple_a"] else 0.0)
		ModelPlacer.place(root, id, spots[id], [], far)
	var trunks: Array = []
	for e: Array in oak + birch + pine:
		var xf: Transform3D = e[0]
		xf.origin.y += 0.62 * xf.basis.y.length()
		trunks.append([xf, Color.WHITE])
	_multi(root, _mesh_oak, mat_leaves, oak, true, 0.0)
	_multi(root, _mesh_birch, mat_leaves, birch, true, 0.0)
	_multi(root, _mesh_pine, mat_conifer, pine, true, 0.0)
	_multi(root, _mesh_trunk, mat_bark, trunks, false, 70.0)
	_multi(root, _mesh_grass, mat_grass_tuft, grass, false, [30.0, 46.0, 70.0][_detail])
	# 바위는 그 땅의 바위산과 같은 색이다
	_mat_rock.albedo_color = {"moon": Color("#8c8c8c"), "mars": Color("#94593d"), "desert": Color("#b0714c")}.get(engine.state["config"].get("preset", ""), Color("#8a837a"))
	_multi(root, _mesh_rock, _mat_rock, rock, true, 0.0)


# 가로수: 들판의 나무와 같은 잎을 쓴다
func plant_street(root: Node3D, places: Array) -> void:
	if engine.state["config"].get("preset", "") in ["desert", "archipelago"] and ModelLib.names().has("palm_a"):
		var palms: Array = []
		for t: Transform3D in places:
			palms.append(Transform3D(Basis(Vector3.UP, t.origin.x * 3.7).scaled(Vector3.ONE * (0.15 + 0.03 * absf(sin(t.origin.z * 5.1)))), t.origin + Vector3(0, 0.04, 0)))
		ModelPlacer.place(root, "palm_a", palms)
		return
	_build_nature_multimeshes()
	var crowns: Array = []
	var trunks: Array = []
	var lift_y: float = 0.0 if WorldGen.is_relief(engine.state) else 0.12
	for t: Transform3D in places:
		var k: float = 0.52 + 0.14 * absf(sin(t.origin.x * 7.1 + t.origin.z * 3.3))
		var xf := Transform3D(t.basis.orthonormalized().scaled(Vector3(k * 0.86, k, k * 0.86)), t.origin + Vector3(0, lift_y, 0))
		crowns.append([xf, Color(0.98, 1.04, 0.86)])
		xf.origin.y += 0.62 * k
		trunks.append([xf, Color.WHITE])
	_multi(root, _mesh_oak, mat_leaves, crowns, true, 260.0)
	_multi(root, _mesh_trunk, mat_bark, trunks, true, 120.0)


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

# ===== 3. 도시·산업·역·선로·도로 =====
var _dirty_structures: bool = false
var _dirty_infra: bool = false
var shape_version: int = 0


func rebuild_structures() -> void:
	_dirty_structures = false
	if engine == null or engine.state.is_empty():
		return
	if is_continent_world():
		cities.queue_refresh()
		stations_view.queue_refresh()
		return
	cities.refresh()
	stations_view.refresh()


func rebuild_infra() -> void:
	_dirty_infra = false
	if engine == null or engine.state.is_empty():
		return
	_shape_ways()
	shape_version += 1
	if is_continent_world():
		roads.queue_refresh()
		tracks.queue_refresh()
		way_view.refresh()
		crossing_view.refresh()
		stations_view.queue_refresh()
		cities.queue_refresh_props()
		_mark_nature()
		return
	roads.refresh()
	tracks.refresh()
	way_view.refresh()
	crossing_view.refresh()
	stations_view.refresh()
	cities.refresh_props()
	_mark_nature()


# 굴뚝 연기
func add_smoke(parent: Node3D, at: Vector3, size: float) -> void:
	_chimneys.append([weakref(parent), at, size, randf()])


func _add_box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material, rot_y: float = 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = size
	mi.mesh = bm; mi.position = pos; mi.rotation.y = rot_y; mi.material_override = mat
	parent.add_child(mi); return mi


func _add_cyl(parent: Node3D, r_top: float, r_bot: float, h: float, pos: Vector3, mat: Material, segs: int = 12) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); var cm := CylinderMesh.new()
	cm.top_radius = r_top; cm.bottom_radius = r_bot; cm.height = h; cm.radial_segments = segs
	mi.mesh = cm; mi.position = pos; mi.material_override = mat
	parent.add_child(mi); return mi


# ===== 5. Interactive 3D Ghost Previews, Glowing A/WP/B Pin Beacons & Revenue Popups =====
func clear_preview() -> void:
	show_grid(false)
	_clear_children(preview_root)

func show_path_preview(prev: Dictionary, waypoints: Array = []) -> void:
	clear_preview()
	show_grid(true)
	var valid: bool = bool(prev.get("valid", false))
	var col: Color = Color(0.02, 0.62, 0.36, 0.78) if valid else Color(0.85, 0.12, 0.12, 0.78)
	if UiKit.safe:
		col = Color(0.08, 0.40, 0.95, 0.78) if valid else Color(0.95, 0.42, 0.02, 0.78)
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
	if is_continent_world():
		_stream_check_t += delta
		if _stream_check_t >= 0.12:
			_stream_check_t = 0.0
			update_active_continents()
		step_stream(STREAM_BUDGET_US)
	else:
		_stream_nature(2500)
	if fleet_smoke != null and not _chimneys.is_empty():
		_chimney_t += delta
		if _chimney_t > 0.12:
			_chimney_t = 0.0
			var c: Array = _chimneys[randi() % _chimneys.size()]
			if (c[0] as WeakRef).get_ref() == null:
				_chimneys.erase(c)
			else:
				var cam: Camera3D = get_viewport().get_camera_3d()
				if cam != null and cam.global_position.distance_to(c[1]) < 230.0:
					fleet_smoke.emit(c[1], Vector3(0.2, 1.1, 0.1), 0.42, Color(0.62, 0.61, 0.60, 0.34), 5.0)
