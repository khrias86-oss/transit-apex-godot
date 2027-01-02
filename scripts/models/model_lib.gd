class_name ModelLib
extends RefCounted

# 모형 이름 → 만드는 함수. 묶음 파일마다 static func names() -> Array 와 static func build(id: String, lod: int) -> MeshKit 을 둔다.
# 게임은 tools/bake_models.gd가 구워 둔 assets/models/<이름>_lod<n>.res를 읽는다. 굽지 않은 것은 그 자리에서 만든다.

const PROVIDERS: Array = [
	"res://scripts/models/rail_models.gd",
	"res://scripts/models/rail_cars.gd",
	"res://scripts/models/road_models.gd",
	"res://scripts/models/truck_models.gd",
	"res://scripts/models/load_models.gd",
	"res://scripts/models/sea_air_models.gd",
	"res://scripts/models/building_models.gd",
	"res://scripts/models/industry_models.gd",
	"res://scripts/models/industry_models_3.gd",
	"res://scripts/models/industry_models_4.gd",
	"res://scripts/models/station_models.gd",
	"res://scripts/models/depot_models.gd",
	"res://scripts/models/port_models.gd",
	"res://scripts/models/space_models.gd",
	"res://scripts/models/way_models.gd",
	"res://scripts/models/street_models.gd",
	"res://scripts/models/landmark_models.gd",
	"res://scripts/models/country_models.gd",
	"res://scripts/models/city_models.gd",
	# 아래는 카드로 만드는 중인 파일. 없으면 건너뛴다
	"res://scripts/models/motion_models.gd",
	"res://scripts/models/rolling_models.gd",
	"res://scripts/models/forecourt_models.gd",
	"res://scripts/models/industry_models_5.gd",
	"res://scripts/models/flora_models.gd",
	"res://scripts/models/future_models.gd",
	"res://scripts/models/space_models_2.gd",
	"res://scripts/models/space_models_3.gd",
	"res://scripts/models/line_models.gd",
	"res://scripts/models/harbor_props.gd",
	"res://scripts/models/town_props.gd",
	"res://scripts/models/regional_models.gd",
	"res://scripts/models/logo_models.gd",
]

const INDEX: String = "res://assets/models/index.res"

static var _mat: ShaderMaterial = null
static var _inst_mat: ShaderMaterial = null
static var _ghost: ShaderMaterial = null
static var _cache: Dictionary = {}
static var _who: Dictionary = {}    # 모형 이름 → 설계 코드 자리
static var _spots: Dictionary = {}  # 구워 둔 연기·회전 자리


# 설계 코드 서른 묶음을 모두 읽으면 휴대폰에서 몇 초가 걸린다. 배포판은 구울 때 적어 둔 이름표만 읽고, 설계 코드는 쓸 때 연다
static func _index() -> void:
	if not _who.is_empty():
		return
	if (OS.has_feature("template") or OS.get_cmdline_user_args().has("--baked-index")) and ResourceLoader.exists(INDEX):
		var book: Resource = load(INDEX)
		_who = book.get_meta("who")
		_spots = book.get_meta("anchors")
		return
	for p: String in PROVIDERS:
		if ResourceLoader.exists(p):
			for id: String in (load(p) as GDScript).call("names"):
				_who[id] = p


# 굽는 도구가 부른다
static func write_index() -> void:
	_index()
	var spots: Dictionary = {}
	for id: String in _who:
		var a: Dictionary = anchors(id)
		if not a.is_empty():
			spots[id] = a
	var book := Resource.new()
	book.set_meta("who", _who)
	book.set_meta("anchors", spots)
	ResourceSaver.save(book, INDEX)


static func names() -> Array:
	_index()
	return _who.keys()


# 연기 나는 자리와 도는 부품 자리(모형 좌표, 미터)
static func anchors(id: String) -> Dictionary:
	_index()
	if not _spots.is_empty():
		return _spots.get(id, {})
	if not _who.has(id):
		return {}
	var s: GDScript = load(_who[id])
	return s.call("anchors", id) if s.has_method("anchors") else {}


static func build(id: String, lod: int) -> MeshKit:
	_index()
	if not _who.has(id):
		push_error("모르는 모형: " + id)
		return MeshKit.new(lod)
	return (load(_who[id]) as GDScript).call("build", id, lod)


static func mesh(id: String, lod: int) -> Mesh:
	var key: String = "%s_lod%d" % [id, lod]
	if not _cache.has(key):
		var path: String = "res://assets/models/%s.res" % key
		# 휴대폰 웹판에는 가까이 보는 모형을 넣지 않는다. 메모리를 아끼려고 중간 모형으로 대신한다
		var mid: String = path.replace("_lod0.res", "_lod1.res")
		if lod == 0 and OS.has_feature("web") and not ResourceLoader.exists(path) and ResourceLoader.exists(mid):
			path = mid
		_cache[key] = load(path) if ResourceLoader.exists(path) else build(id, lod).commit()
	return _cache[key]


# 새 판을 시작할 때 부른다. 지난 판에서만 쓰던 모형을 놓아 준다. 아직 쓰는 것은 읽기 창고가 그대로 돌려준다
static func forget() -> void:
	_cache.clear()


# 하나씩 놓는 모형용. 회사 색은 재질 값으로 준다
static func material() -> ShaderMaterial:
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = load("res://shaders/model_pbr.gdshader")
		_mat.set_shader_parameter("detail_noise", noise())
		_mat.set_shader_parameter("surf_a", surfaces("a"))
		_mat.set_shader_parameter("surf_n", surfaces("n"))
	return _mat


# MultiMesh용. 회사 색은 개체마다 custom data로 준다
static func instanced_material() -> ShaderMaterial:
	if _inst_mat == null:
		_inst_mat = material().duplicate()
		_inst_mat.set_shader_parameter("per_instance", true)
	return _inst_mat


# 스르르 나타나고 사라지는 동안만 쓰는 재질. 화소를 솎아 내므로 늘 쓰면 느리다. custom data의 a가 보이는 정도다
static func ghost_material() -> ShaderMaterial:
	if _ghost == null:
		var sh := Shader.new()
		var code: String = (load("res://shaders/model_pbr.gdshader") as Shader).code
		code = code.replace("varying float seed;", "varying float seed;\nvarying float shown;")
		code = code.replace("seed = per_instance ? INSTANCE_CUSTOM.a : 0.37;", "seed = 0.37;\n\tshown = INSTANCE_CUSTOM.a;")
		code = code.replace("void fragment() {", "void fragment() {\n\tif (fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715)))) >= shown) discard;")
		sh.code = code
		_ghost = instanced_material().duplicate()
		_ghost.shader = sh
	return _ghost


const SURFACES: Array = ["0_brick", "1_stucco", "2_ashlar", "3_wood", "4_slate", "5_tile", "6_metal", "7_roof"]
static var _surf: Dictionary = {}


# 표면 그림 여덟 층을 한 묶음으로. tools/make_surfaces.py가 만든다
static func surfaces(kind: String) -> Texture2DArray:
	if not _surf.has(kind):
		var list: Array[Image] = []
		for n: String in SURFACES:
			var img: Image = (load("res://assets/textures/surf/%s_%s.png" % [n, kind]) as Texture2D).get_image()
			if img.is_compressed():
				img.decompress()
			img.convert(Image.FORMAT_RGBA8)
			img.generate_mipmaps()
			list.append(img)
		var arr := Texture2DArray.new()
		arr.create_from_images(list)
		_surf[kind] = arr
	return _surf[kind]


# 도시 땅이 어디인지 알려 준다. 밤에 가로등 빛이 닿는 자리다
static func set_town_map(use: Texture2D, grid: Vector2) -> void:
	for m: ShaderMaterial in [material(), instanced_material(), ghost_material()]:
		m.set_shader_parameter("tile_use", use)
		m.set_shader_parameter("grid_size", grid)


static func noise() -> Texture2D:
	var fn := FastNoiseLite.new()
	fn.seed = 7
	fn.frequency = 0.02
	fn.fractal_octaves = 5
	var img: Image = fn.get_seamless_image(256, 256)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)
