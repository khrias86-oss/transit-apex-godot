class_name SkyRig
extends Node3D

# 시간대(0~24시)·날씨(clear/rain/snow/storm)·품질(0/1/2)에 따라
# 하늘 셰이더, 태양/달 직사광, 주변광, 안개, 색 보정을 하나로 제어하는 대기·조명 리그.
# 기존 WorldEnvironment/SunLight 없이 이 노드 하나로 독립 동작할 수 있게 자식을 직접 구성한다.

signal night_changed(f: float)

const SKY_SHADER_PATH: String = "res://shaders/sky_atmosphere.gdshader"

# 하루 24시간의 연속 보간 키프레임(sRGB 기준, source_color 유니폼이 선형 공간으로 변환한다).
# 밤하늘이 순수 검은색(#000)으로 죽거나 물이 땅보다 밝아지지 않도록 sRGB-선형 곡선을 고려해 맞췄다.
const TIME_KEYS: Array[Dictionary] = [
	{
		"hour": 0.0, "night": 1.0, "sky_energy": 0.98, "cubemap_scale": 0.06,
		"zenith": Color(0.055, 0.088, 0.180), "mid": Color(0.080, 0.120, 0.222), "horizon": Color(0.095, 0.128, 0.215),
		"sun_glow": Color(0.20, 0.24, 0.36), "anti_solar": Color(0.06, 0.09, 0.16), "anti_strength": 0.0,
		"ground": Color(0.012, 0.016, 0.026), "fog": Color(0.068, 0.092, 0.158),
		"sun_color": Color(0.30, 0.36, 0.52), "sun_energy": 0.0, "moon_color": Color(0.80, 0.86, 1.00), "moon_energy": 0.48,
		"ambient_color": Color(0.25, 0.285, 0.37), "ambient_energy": 0.24,
		"cloud_lit": Color(0.11, 0.14, 0.22), "cloud_shadow": Color(0.045, 0.065, 0.115), "cloud_rim": Color(0.20, 0.26, 0.40),
		"fog_density": 0.0028, "vol_fog_density": 0.0022, "fog_scatter": 0.06,
		"exposure": 1.00, "glow_intensity": 0.45, "glow_bloom": 0.10, "glow_threshold": 1.28,
		"sun_disk": 0.0, "sun_glow_str": 0.03, "moon_disk": 2.2, "moon_glow_str": 0.20, "stars": 1.0, "milky_way": 1.0,
	},
	{
		"hour": 4.8, "night": 0.78, "sky_energy": 0.98, "cubemap_scale": 0.26,
		"zenith": Color(0.068, 0.112, 0.230), "mid": Color(0.140, 0.180, 0.320), "horizon": Color(0.30, 0.25, 0.34),
		"sun_glow": Color(0.92, 0.46, 0.26), "anti_solar": Color(0.14, 0.15, 0.26), "anti_strength": 0.30,
		"ground": Color(0.025, 0.030, 0.045), "fog": Color(0.20, 0.19, 0.29),
		"sun_color": Color(0.95, 0.54, 0.32), "sun_energy": 0.05, "moon_color": Color(0.88, 0.91, 0.98), "moon_energy": 0.38,
		"ambient_color": Color(0.32, 0.34, 0.44), "ambient_energy": 0.38,
		"cloud_lit": Color(0.38, 0.31, 0.36), "cloud_shadow": Color(0.10, 0.12, 0.20), "cloud_rim": Color(0.84, 0.48, 0.32),
		"fog_density": 0.0028, "vol_fog_density": 0.0042, "fog_scatter": 0.24,
		"exposure": 1.02, "glow_intensity": 0.44, "glow_bloom": 0.11, "glow_threshold": 1.22,
		"sun_disk": 0.5, "sun_glow_str": 0.55, "moon_disk": 1.2, "moon_glow_str": 0.10, "stars": 0.50, "milky_way": 0.30,
	},
	{
		"hour": 6.0, "night": 0.14, "sky_energy": 1.02, "cubemap_scale": 0.64,
		"zenith": Color(0.11, 0.24, 0.52), "mid": Color(0.36, 0.49, 0.72), "horizon": Color(0.94, 0.67, 0.48),
		"sun_glow": Color(1.00, 0.74, 0.42), "anti_solar": Color(0.46, 0.42, 0.60), "anti_strength": 0.62,
		"ground": Color(0.09, 0.10, 0.10), "fog": Color(0.82, 0.68, 0.58),
		"sun_color": Color(1.00, 0.76, 0.48), "sun_energy": 1.60, "moon_color": Color(0.75, 0.82, 0.95), "moon_energy": 0.0,
		"ambient_color": Color(0.58, 0.60, 0.72), "ambient_energy": 0.54,
		"cloud_lit": Color(1.00, 0.85, 0.66), "cloud_shadow": Color(0.38, 0.40, 0.54), "cloud_rim": Color(1.00, 0.78, 0.46),
		"fog_density": 0.0025, "vol_fog_density": 0.0046, "fog_scatter": 0.52,
		"exposure": 1.00, "glow_intensity": 0.40, "glow_bloom": 0.10, "glow_threshold": 1.20,
		"sun_disk": 15.0, "sun_glow_str": 1.10, "moon_disk": 0.0, "moon_glow_str": 0.0, "stars": 0.0, "milky_way": 0.0,
	},
	{
		"hour": 7.5, "night": 0.0, "sky_energy": 1.04, "cubemap_scale": 0.76,
		"zenith": Color(0.10, 0.30, 0.68), "mid": Color(0.32, 0.57, 0.87), "horizon": Color(0.78, 0.84, 0.90),
		"sun_glow": Color(1.00, 0.91, 0.74), "anti_solar": Color(0.45, 0.56, 0.74), "anti_strength": 0.12,
		"ground": Color(0.11, 0.14, 0.12), "fog": Color(0.74, 0.82, 0.90),
		"sun_color": Color(1.00, 0.92, 0.78), "sun_energy": 2.00, "moon_color": Color(0.75, 0.82, 0.95), "moon_energy": 0.0,
		"ambient_color": Color(0.62, 0.74, 0.90), "ambient_energy": 0.58,
		"cloud_lit": Color(1.00, 0.97, 0.90), "cloud_shadow": Color(0.48, 0.57, 0.70), "cloud_rim": Color(1.00, 0.93, 0.78),
		"fog_density": 0.0020, "vol_fog_density": 0.0028, "fog_scatter": 0.34,
		"exposure": 0.98, "glow_intensity": 0.34, "glow_bloom": 0.08, "glow_threshold": 1.24,
		"sun_disk": 18.0, "sun_glow_str": 0.75, "moon_disk": 0.0, "moon_glow_str": 0.0, "stars": 0.0, "milky_way": 0.0,
	},
	{
		"hour": 9.0, "night": 0.0, "sky_energy": 1.05, "cubemap_scale": 0.80,
		"zenith": Color(0.085, 0.30, 0.73), "mid": Color(0.28, 0.56, 0.90), "horizon": Color(0.70, 0.84, 0.96),
		"sun_glow": Color(1.00, 0.95, 0.85), "anti_solar": Color(0.42, 0.58, 0.80), "anti_strength": 0.0,
		"ground": Color(0.12, 0.16, 0.13), "fog": Color(0.68, 0.83, 0.95),
		"sun_color": Color(1.00, 0.96, 0.89), "sun_energy": 2.18, "moon_color": Color(0.75, 0.82, 0.95), "moon_energy": 0.0,
		"ambient_color": Color(0.62, 0.77, 0.94), "ambient_energy": 0.58,
		"cloud_lit": Color(1.00, 0.99, 0.96), "cloud_shadow": Color(0.46, 0.57, 0.72), "cloud_rim": Color(1.00, 0.96, 0.88),
		"fog_density": 0.0018, "vol_fog_density": 0.0020, "fog_scatter": 0.28,
		"exposure": 0.96, "glow_intensity": 0.30, "glow_bloom": 0.07, "glow_threshold": 1.28,
		"sun_disk": 20.0, "sun_glow_str": 0.60, "moon_disk": 0.0, "moon_glow_str": 0.0, "stars": 0.0, "milky_way": 0.0,
	},
	{
		"hour": 13.0, "night": 0.0, "sky_energy": 1.06, "cubemap_scale": 0.82,
		"zenith": Color(0.08, 0.29, 0.75), "mid": Color(0.26, 0.55, 0.91), "horizon": Color(0.68, 0.84, 0.96),
		"sun_glow": Color(1.00, 0.97, 0.90), "anti_solar": Color(0.40, 0.58, 0.82), "anti_strength": 0.0,
		"ground": Color(0.13, 0.17, 0.13), "fog": Color(0.66, 0.83, 0.95),
		"sun_color": Color(1.00, 0.98, 0.93), "sun_energy": 2.25, "moon_color": Color(0.75, 0.82, 0.95), "moon_energy": 0.0,
		"ambient_color": Color(0.60, 0.77, 0.95), "ambient_energy": 0.60,
		"cloud_lit": Color(1.00, 1.00, 0.99), "cloud_shadow": Color(0.45, 0.56, 0.73), "cloud_rim": Color(1.00, 0.98, 0.92),
		"fog_density": 0.0017, "vol_fog_density": 0.0018, "fog_scatter": 0.24,
		"exposure": 0.94, "glow_intensity": 0.28, "glow_bloom": 0.07, "glow_threshold": 1.32,
		"sun_disk": 20.0, "sun_glow_str": 0.54, "moon_disk": 0.0, "moon_glow_str": 0.0, "stars": 0.0, "milky_way": 0.0,
	},
	{
		"hour": 16.5, "night": 0.0, "sky_energy": 1.03, "cubemap_scale": 0.76,
		"zenith": Color(0.10, 0.28, 0.68), "mid": Color(0.32, 0.53, 0.82), "horizon": Color(0.78, 0.79, 0.84),
		"sun_glow": Color(1.00, 0.88, 0.66), "anti_solar": Color(0.42, 0.50, 0.68), "anti_strength": 0.12,
		"ground": Color(0.11, 0.14, 0.11), "fog": Color(0.73, 0.78, 0.85),
		"sun_color": Color(1.00, 0.89, 0.72), "sun_energy": 1.98, "moon_color": Color(0.75, 0.82, 0.95), "moon_energy": 0.0,
		"ambient_color": Color(0.62, 0.72, 0.86), "ambient_energy": 0.56,
		"cloud_lit": Color(1.00, 0.94, 0.84), "cloud_shadow": Color(0.45, 0.52, 0.64), "cloud_rim": Color(1.00, 0.86, 0.64),
		"fog_density": 0.0020, "vol_fog_density": 0.0026, "fog_scatter": 0.36,
		"exposure": 0.97, "glow_intensity": 0.34, "glow_bloom": 0.08, "glow_threshold": 1.24,
		"sun_disk": 18.0, "sun_glow_str": 0.76, "moon_disk": 0.0, "moon_glow_str": 0.0, "stars": 0.0, "milky_way": 0.0,
	},
	{
		"hour": 18.0, "night": 0.22, "sky_energy": 1.02, "cubemap_scale": 0.64,
		"zenith": Color(0.11, 0.21, 0.48), "mid": Color(0.42, 0.42, 0.60), "horizon": Color(0.95, 0.59, 0.36),
		"sun_glow": Color(1.00, 0.66, 0.30), "anti_solar": Color(0.44, 0.36, 0.54), "anti_strength": 0.65,
		"ground": Color(0.08, 0.07, 0.07), "fog": Color(0.84, 0.60, 0.46),
		"sun_color": Color(1.00, 0.67, 0.36), "sun_energy": 2.05, "moon_color": Color(0.75, 0.82, 0.95), "moon_energy": 0.0,
		"ambient_color": Color(0.64, 0.60, 0.74), "ambient_energy": 0.72,
		"cloud_lit": Color(1.00, 0.76, 0.50), "cloud_shadow": Color(0.34, 0.31, 0.46), "cloud_rim": Color(1.00, 0.66, 0.30),
		"fog_density": 0.0026, "vol_fog_density": 0.0028, "fog_scatter": 0.56,
		"exposure": 1.24, "glow_intensity": 0.42, "glow_bloom": 0.11, "glow_threshold": 1.18,
		"sun_disk": 15.0, "sun_glow_str": 1.18, "moon_disk": 0.0, "moon_glow_str": 0.0, "stars": 0.0, "milky_way": 0.0,
	},
	{
		"hour": 19.5, "night": 0.85, "sky_energy": 0.98, "cubemap_scale": 0.14,
		"zenith": Color(0.075, 0.132, 0.305), "mid": Color(0.165, 0.215, 0.400), "horizon": Color(0.25, 0.24, 0.37),
		"sun_glow": Color(1.00, 0.48, 0.26), "anti_solar": Color(0.11, 0.14, 0.27), "anti_strength": 0.40,
		"ground": Color(0.025, 0.030, 0.048), "fog": Color(0.18, 0.19, 0.30),
		"sun_color": Color(0.95, 0.46, 0.26), "sun_energy": 0.06, "moon_color": Color(0.94, 0.91, 0.86), "moon_energy": 0.42,
		"ambient_color": Color(0.36, 0.35, 0.44), "ambient_energy": 0.38,
		"cloud_lit": Color(0.46, 0.36, 0.44), "cloud_shadow": Color(0.12, 0.15, 0.26), "cloud_rim": Color(0.95, 0.52, 0.32),
		"fog_density": 0.0028, "vol_fog_density": 0.0026, "fog_scatter": 0.24,
		"exposure": 1.02, "glow_intensity": 0.46, "glow_bloom": 0.12, "glow_threshold": 1.22,
		"sun_disk": 0.0, "sun_glow_str": 0.72, "moon_disk": 1.8, "moon_glow_str": 0.14, "stars": 0.62, "milky_way": 0.32,
	},
	{
		"hour": 21.0, "night": 0.98, "sky_energy": 0.98, "cubemap_scale": 0.08,
		"zenith": Color(0.058, 0.094, 0.195), "mid": Color(0.090, 0.135, 0.250), "horizon": Color(0.110, 0.148, 0.245),
		"sun_glow": Color(0.24, 0.26, 0.40), "anti_solar": Color(0.06, 0.09, 0.16), "anti_strength": 0.0,
		"ground": Color(0.015, 0.020, 0.032), "fog": Color(0.078, 0.106, 0.180),
		"sun_color": Color(0.30, 0.36, 0.52), "sun_energy": 0.0, "moon_color": Color(0.80, 0.86, 1.00), "moon_energy": 0.46,
		"ambient_color": Color(0.26, 0.295, 0.38), "ambient_energy": 0.26,
		"cloud_lit": Color(0.13, 0.16, 0.25), "cloud_shadow": Color(0.052, 0.074, 0.130), "cloud_rim": Color(0.24, 0.30, 0.45),
		"fog_density": 0.0028, "vol_fog_density": 0.0024, "fog_scatter": 0.08,
		"exposure": 1.00, "glow_intensity": 0.45, "glow_bloom": 0.10, "glow_threshold": 1.26,
		"sun_disk": 0.0, "sun_glow_str": 0.05, "moon_disk": 2.0, "moon_glow_str": 0.18, "stars": 0.95, "milky_way": 0.88,
	},
	{
		"hour": 23.0, "night": 1.0, "sky_energy": 0.98, "cubemap_scale": 0.06,
		"zenith": Color(0.055, 0.088, 0.180), "mid": Color(0.080, 0.120, 0.222), "horizon": Color(0.095, 0.128, 0.215),
		"sun_glow": Color(0.20, 0.24, 0.36), "anti_solar": Color(0.06, 0.09, 0.16), "anti_strength": 0.0,
		"ground": Color(0.012, 0.016, 0.026), "fog": Color(0.068, 0.092, 0.158),
		"sun_color": Color(0.30, 0.36, 0.52), "sun_energy": 0.0, "moon_color": Color(0.80, 0.86, 1.00), "moon_energy": 0.48,
		"ambient_color": Color(0.25, 0.285, 0.37), "ambient_energy": 0.24,
		"cloud_lit": Color(0.11, 0.14, 0.22), "cloud_shadow": Color(0.045, 0.065, 0.115), "cloud_rim": Color(0.20, 0.26, 0.40),
		"fog_density": 0.0028, "vol_fog_density": 0.0022, "fog_scatter": 0.06,
		"exposure": 1.00, "glow_intensity": 0.45, "glow_bloom": 0.10, "glow_threshold": 1.28,
		"sun_disk": 0.0, "sun_glow_str": 0.03, "moon_disk": 2.2, "moon_glow_str": 0.20, "stars": 1.0, "milky_way": 1.0,
	},
]

# 날씨별 보정치: 어떤 시간대 위에도 자연스럽게 겹쳐진다.
const WEATHER_PROFILES: Dictionary = {
	"clear": {
		"cloud_coverage": 0.40,
		"cloud_density": 0.95,
		"cloud_cirrus": 0.34,
		"sun_mult": 1.00,
		"moon_mult": 1.00,
		"ambient_mult": 1.00,
		"fog_mult": 1.00,
		"vol_fog_mult": 1.00,
		"fog_horizon_blend": 0.78,
		"sky_desat": 0.00,
		"sky_dark": 1.00,
		"cloud_dark": 1.00,
		"tint": Color(1.0, 1.0, 1.0),
		"wind": Vector2(0.014, 0.006),
		"star_mult": 1.00,
		"exposure_mult": 1.00,
	},
	"rain": {
		"cloud_coverage": 0.82,
		"cloud_density": 1.45,
		"cloud_cirrus": 0.10,
		"sun_mult": 0.32,
		"moon_mult": 0.35,
		"ambient_mult": 0.80,
		"fog_mult": 2.40,
		"vol_fog_mult": 2.40,
		"fog_horizon_blend": 0.94,
		"sky_desat": 0.64,
		"sky_dark": 0.74,
		"cloud_dark": 0.70,
		"tint": Color(0.82, 0.88, 0.96),
		"wind": Vector2(0.030, 0.014),
		"star_mult": 0.10,
		"exposure_mult": 0.98,
	},
	"snow": {
		"cloud_coverage": 0.78,
		"cloud_density": 1.22,
		"cloud_cirrus": 0.14,
		"sun_mult": 0.48,
		"moon_mult": 0.52,
		"ambient_mult": 1.02,
		"fog_mult": 2.70,
		"vol_fog_mult": 2.60,
		"fog_horizon_blend": 0.95,
		"sky_desat": 0.78,
		"sky_dark": 0.88,
		"cloud_dark": 0.88,
		"tint": Color(0.92, 0.95, 1.00),
		"wind": Vector2(0.018, 0.008),
		"star_mult": 0.12,
		"exposure_mult": 0.96,
	},
	"storm": {
		"cloud_coverage": 0.92,
		"cloud_density": 1.85,
		"cloud_cirrus": 0.04,
		"sun_mult": 0.10,
		"moon_mult": 0.18,
		"ambient_mult": 0.48,
		"fog_mult": 3.40,
		"vol_fog_mult": 2.20,
		"fog_horizon_blend": 0.97,
		"sky_desat": 0.74,
		"sky_dark": 0.66,
		"cloud_dark": 0.64,
		"tint": Color(0.78, 0.85, 0.96),
		"wind": Vector2(0.056, 0.024),
		"star_mult": 0.02,
		"exposure_mult": 0.98,
	},
}

var world_env: WorldEnvironment
var environment: Environment
var sky: Sky
var sky_material: ShaderMaterial
var sun_light: DirectionalLight3D
var moon_light: DirectionalLight3D

var current_hour: float = 13.0
var current_weather: String = "clear"
var quality_level: int = 1
var night_factor: float = 0.0
var auto_advance: bool = false
var day_speed_hours_per_sec: float = 0.0

var _sun_dir: Vector3 = Vector3(0.45, 0.70, 0.55).normalized()
var _moon_dir: Vector3 = Vector3(0.71, 0.42, -0.56).normalized()
var _initialized: bool = false
var _last_emitted_night: float = -1.0
var _cloud_time: float = 0.0


func _ready() -> void:
	_ensure_nodes()
	_apply_quality()
	_apply_atmosphere()


func _process(delta: float) -> void:
	_cloud_time += delta
	if sky_material:
		sky_material.set_shader_parameter("cloud_time", _cloud_time)
	if auto_advance and day_speed_hours_per_sec != 0.0:
		set_time(current_hour + delta * day_speed_hours_per_sec)


func set_time(hour: float) -> void:
	current_hour = fposmod(hour, 24.0)
	_ensure_nodes()
	_apply_atmosphere()


func set_weather(kind: String) -> void:
	var key: String = kind.to_lower()
	current_weather = key if WEATHER_PROFILES.has(key) else "clear"
	_ensure_nodes()
	_apply_atmosphere()


# 하늘의 종류: ""(지구), "moon"(공기 없음), "mars"(붉은 먼지)
var sky_kind: String = ""

func set_world(kind: String) -> void:
	sky_kind = kind
	_ensure_nodes()
	_apply_atmosphere()


# 공기가 없는 달: 낮에도 하늘이 검고 별이 보이며 그림자가 짙다. 화성: 옅은 갈색 하늘과 먼지.
func _apply_alien() -> void:
	sky_material.set_shader_parameter("airless", 1.0 if sky_kind == "moon" else 0.0)
	var day: float = 1.0 - night_factor
	if sky_kind == "moon":
		for key: String in ["zenith_color", "mid_sky_color", "horizon_color", "anti_solar_color", "fog_color", "sun_glow_color"]:
			sky_material.set_shader_parameter(key, Color(0.004, 0.005, 0.008))
		sky_material.set_shader_parameter("ground_color", Color(0.02, 0.02, 0.02))
		sky_material.set_shader_parameter("star_intensity", 1.2)
		sky_material.set_shader_parameter("milky_way_intensity", 1.0)
		sky_material.set_shader_parameter("sun_glow_strength", 0.15)
		environment.fog_enabled = false
		environment.volumetric_fog_enabled = false
		environment.ambient_light_color = Color(0.55, 0.60, 0.70)
		environment.ambient_light_energy = lerpf(0.30, 0.22, day)
		environment.ambient_light_sky_contribution = 0.0
		sun_light.light_color = Color(1.0, 0.98, 0.95)
		sun_light.light_energy *= 1.25
	else:
		sky_material.set_shader_parameter("zenith_color", Color(0.46, 0.33, 0.24).lerp(Color(0.02, 0.02, 0.03), night_factor))
		sky_material.set_shader_parameter("mid_sky_color", Color(0.66, 0.48, 0.34).lerp(Color(0.03, 0.03, 0.04), night_factor))
		sky_material.set_shader_parameter("horizon_color", Color(0.80, 0.62, 0.45).lerp(Color(0.05, 0.04, 0.05), night_factor))
		sky_material.set_shader_parameter("fog_color", Color(0.76, 0.56, 0.40).lerp(Color(0.05, 0.04, 0.05), night_factor))
		sky_material.set_shader_parameter("ground_color", Color(0.66, 0.47, 0.33).lerp(Color(0.04, 0.03, 0.04), night_factor))
		environment.fog_enabled = true
		environment.fog_light_color = Color(0.72, 0.52, 0.37).lerp(Color(0.05, 0.04, 0.05), night_factor)
		environment.fog_density *= 1.8
		sun_light.light_color = Color(1.0, 0.90, 0.78)
		sun_light.light_energy *= 0.8
	sky_material.set_shader_parameter("cloud_coverage", 0.0)
	sky_material.set_shader_parameter("cloud_density", 0.0)
	sky_material.set_shader_parameter("cloud_cirrus_amount", 0.0)


func set_quality(level: int) -> void:
	quality_level = clampi(level, 0, 2)
	_ensure_nodes()
	_apply_quality()
	_apply_atmosphere()


func get_night_factor() -> float:
	return night_factor


func get_sun_direction() -> Vector3:
	return _sun_dir


func get_moon_direction() -> Vector3:
	return _moon_dir


# 외부에서 _ready() 전에 setter를 호출해도 안전하게 동작하도록 노드와 리소스를 지연 생성한다.
func _ensure_nodes() -> void:
	if _initialized:
		return
	_initialized = true

	sky_material = ShaderMaterial.new()
	sky_material.shader = load(SKY_SHADER_PATH)

	sky = Sky.new()
	sky.sky_material = sky_material
	# AT_CUBEMAP_PASS가 매우 가볍기 때문에 REALTIME 모드로 시간 변화 시 즉시 반사광이 동기화된다.
	sky.process_mode = Sky.PROCESS_MODE_REALTIME
	sky.radiance_size = _radiance(1)

	environment = Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.ambient_light_sky_contribution = 0.65
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	environment.tonemap_white = 6.0
	environment.fog_enabled = true
	environment.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	environment.fog_sky_affect = 0.0 # 수평선 안개는 하늘 셰이더에서 직접 연속 블렌딩한다
	environment.volumetric_fog_anisotropy = 0.52
	environment.volumetric_fog_length = 140.0
	environment.volumetric_fog_sky_affect = 0.25
	environment.glow_normalized = true
	environment.glow_strength = 0.80
	environment.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	environment.adjustment_enabled = true
	environment.adjustment_brightness = 1.00
	environment.adjustment_contrast = 1.04
	environment.adjustment_saturation = 1.05
	environment.adjustment_color_correction = _film()

	world_env = WorldEnvironment.new()
	world_env.name = "WorldEnvironment"
	world_env.environment = environment
	add_child(world_env)

	sun_light = DirectionalLight3D.new()
	sun_light.name = "SunLight"
	sun_light.shadow_enabled = true
	sun_light.shadow_bias = 0.04
	sun_light.shadow_normal_bias = 1.25
	sun_light.directional_shadow_blend_splits = true
	sun_light.directional_shadow_fade_start = 0.82
	add_child(sun_light)

	moon_light = DirectionalLight3D.new()
	moon_light.name = "MoonLight"
	moon_light.shadow_enabled = false
	moon_light.shadow_bias = 0.05
	moon_light.shadow_normal_bias = 1.35
	moon_light.directional_shadow_blend_splits = true
	moon_light.directional_shadow_fade_start = 0.80
	moon_light.visible = false
	add_child(moon_light)


# 필름 색: 그늘은 푸르게, 밝은 곳은 따뜻하게, 가운데는 조금 또렷하게. 이미 켜 둔 색 보정에 표 하나를 더하는 것이라 값이 거의 들지 않는다
static func _film() -> GradientTexture1D:
	var g := Gradient.new()
	var at := PackedFloat32Array()
	var tone := PackedColorArray()
	for i: int in range(17):
		var x: float = float(i) / 16.0
		var y: float = lerpf(x, x * x * (3.0 - 2.0 * x), 0.20)
		var low: float = (1.0 - x) * (1.0 - x) * x * 4.0
		var high: float = x * x * (1.0 - x) * 4.0
		at.append(x)
		tone.append(Color(clampf(y - 0.020 * low + 0.022 * high, 0.0, 1.0), clampf(y - 0.002 * low + 0.006 * high, 0.0, 1.0), clampf(y + 0.026 * low - 0.026 * high, 0.0, 1.0)))
	g.offsets = at
	g.colors = tone
	var t := GradientTexture1D.new()
	t.gradient = g
	t.width = 256
	return t


func _apply_quality() -> void:
	var method: String = RenderingServer.get_current_rendering_method()
	var is_forward_plus: bool = (method == "forward_plus")
	var is_compat: bool = (method == "gl_compatibility")
	var use_pc_fx: bool = (quality_level >= 2 and is_forward_plus)

	# PC(forward_plus)에서만 볼류메트릭 안개·SSR·SDFGI를 활성화하고,
	# iPad(mobile)와 웹(gl_compatibility)은 가벼운 지수 안개와 하늘 큐브맵으로 대체한다.
	environment.volumetric_fog_enabled = use_pc_fx
	environment.ssr_enabled = use_pc_fx
	environment.ssr_max_steps = 48
	environment.ssr_fade_in = 0.12
	environment.ssr_fade_out = 1.8
	environment.ssr_depth_tolerance = 0.20
	# 간접광(SDFGI)은 넓은 지도에서 하늘색을 그늘에 그대로 퍼 올려 그림자가 새파래진다. 무겁기만 해서 쓰지 않는다
	environment.sdfgi_enabled = false
	environment.sdfgi_use_occlusion = use_pc_fx
	environment.sdfgi_cascades = 4
	environment.sdfgi_max_distance = 128.0
	environment.ssao_enabled = use_pc_fx
	environment.ssao_radius = 1.2
	environment.ssao_intensity = 1.15
	environment.ssil_enabled = false

	# 웹/가벼움 단계에서는 번짐과 큐브맵 해상도를 낮춰 모바일·웹 GPU 부담을 줄인다.
	environment.glow_enabled = (quality_level >= 1)
	sky.radiance_size = _radiance(quality_level)

	sky_material.set_shader_parameter("quality_mode", quality_level)

	var shadow_mode: DirectionalLight3D.ShadowMode = DirectionalLight3D.SHADOW_ORTHOGONAL
	var shadow_dist: float = 75.0
	if quality_level == 1:
		shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		shadow_dist = 120.0
	elif quality_level >= 2:
		shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if is_compat else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
		shadow_dist = 165.0

	for l: DirectionalLight3D in [sun_light, moon_light]:
		l.directional_shadow_mode = shadow_mode
		l.directional_shadow_max_distance = shadow_dist
	_shadow_near = shadow_dist
	_shadow_now = shadow_dist


var _shadow_near: float = 75.0
var _shadow_now: float = 75.0
var _fog: float = 0.0            # 날씨와 시각이 정한 안개
var _fog_far: float = 1.0        # 멀리 물러나 내려다보면 그만큼 옅게 한다. 안 그러면 지도가 뿌옇게 바랜다


# 멀리 물러나 내려다볼 때도 나무와 건물의 그림자가 남게 한다. 그림자가 한꺼번에 사라지면 땅이 납작하고 바래 보인다
func set_view_distance(dist: float) -> void:
	_fog_far = minf(1.0, 150.0 / maxf(1.0, dist))
	environment.fog_density = _fog * _fog_far
	var want: float = maxf(_shadow_near, minf(560.0, ceilf(dist * 1.75 / 20.0) * 20.0))
	if want == _shadow_now:
		return
	_shadow_now = want
	for l: DirectionalLight3D in [sun_light, moon_light]:
		l.directional_shadow_max_distance = want


# 색은 그대로 두고 해와 달만 옮긴다. 화면마다 불러 그림자가 끊기지 않고 미끄러지게 한다
func move_sun(hour: float) -> void:
	current_hour = fposmod(hour, 24.0)
	_ensure_nodes()
	_orbit()
	_aim_lights()
	sky_material.set_shader_parameter("sun_dir", _sun_dir)
	sky_material.set_shader_parameter("moon_dir", _moon_dir)


# 해가 지평선에 붙으면 그림자가 한없이 길어지며 마구 달린다. 그림자를 만드는 빛은 어느 높이 아래로 내려가지 않게 하고,
# 해질 녘에는 그림자를 옅게 지웠다가 달그림자를 서서히 드리운다
const LOW_SUN: float = 0.17

func _aim_lights() -> void:
	var sun: Vector3 = _sun_dir
	if sun.y < LOW_SUN:
		sun = Vector3(sun.x, lerpf(LOW_SUN, maxf(sun.y, 0.05), 0.35), sun.z).normalized()
	_aim_light(sun_light, sun)
	_aim_light(moon_light, _moon_dir)
	var by_sun: float = smoothstep(0.05, 0.16, _sun_dir.y)
	var by_moon: float = smoothstep(0.06, 0.20, _moon_dir.y) * (1.0 - smoothstep(0.0, 0.05, _sun_dir.y))
	sun_light.shadow_opacity = by_sun
	moon_light.shadow_opacity = by_moon
	sun_light.shadow_enabled = sun_light.visible and by_sun > 0.01
	moon_light.shadow_enabled = moon_light.visible and by_moon > 0.01 and not sun_light.shadow_enabled


func _orbit() -> void:
	# ----- 1. 해와 달의 연속 궤도 계산 -----
	# 6시 새벽(+5°), 9시 아침(+41°), 13시 한낮(+65°), 18시 노을(+9°), 19시반 황혼(-8°), 23시 밤(-39°)
	var solar_phase: float = (current_hour - 12.2) / 24.0 * TAU
	var sun_sin_el: float = clampf(0.13 + 0.80 * cos(solar_phase), -0.96, 0.96)
	var sun_el: float = asin(sun_sin_el)
	var sun_cos_el: float = cos(sun_el)
	var sun_az: float = deg_to_rad(180.0 + (current_hour - 12.2) * 15.0)
	_sun_dir = Vector3(-sin(sun_az) * sun_cos_el, sun_sin_el, -cos(sun_az) * sun_cos_el).normalized()

	# 달은 19:30 황혼에 떠올라 23:00에 우측 상단(고도 +22°)에 걸리고, 6:00 새벽에는 지평선 아래로 진다
	var moon_phase: float = (current_hour - 23.0) / 24.0 * TAU
	var moon_sin_el: float = clampf(-0.14 + 0.52 * cos(moon_phase), -0.85, 0.85)
	var moon_el: float = asin(moon_sin_el)
	var moon_cos_el: float = cos(moon_el)
	var moon_az: float = deg_to_rad(284.0 + (current_hour - 23.0) * 14.0)
	_moon_dir = Vector3(-sin(moon_az) * moon_cos_el, moon_sin_el, -cos(moon_az) * moon_cos_el).normalized()


func _apply_atmosphere() -> void:
	var s: Dictionary = _sample_time_state(current_hour)
	var w: Dictionary = WEATHER_PROFILES[current_weather]

	_orbit()

	# ----- 2. 날씨 보정(채도·밝기·색조) -----
	var desat: float = float(w["sky_desat"])
	var sky_dark: float = float(w["sky_dark"])
	var cloud_dark: float = float(w["cloud_dark"])
	var tint: Color = w["tint"]

	var zenith_col: Color = _apply_weather_color(s["zenith"], desat, sky_dark, tint)
	var mid_col: Color = _apply_weather_color(s["mid"], desat, sky_dark, tint)
	var horizon_col: Color = _apply_weather_color(s["horizon"], desat, sky_dark, tint)
	var fog_col: Color = _apply_weather_color(s["fog"], desat * 0.85, mix_f(1.0, sky_dark, 0.72), tint)
	var sun_glow_col: Color = _apply_weather_color(s["sun_glow"], desat * 0.65, mix_f(1.0, sky_dark, 0.55), tint)
	var cloud_lit_col: Color = _apply_weather_color(s["cloud_lit"], desat * 0.72, cloud_dark, tint)
	var cloud_shadow_col: Color = _apply_weather_color(s["cloud_shadow"], desat * 0.78, cloud_dark * 0.78, tint)
	var cloud_rim_col: Color = _apply_weather_color(s["cloud_rim"], desat * 0.60, mix_f(1.0, cloud_dark, 0.65), tint)

	# ----- 3. 직사광(해와 달) 적용 -----
	# 성능 보호를 위해 해와 달 중 주광 하나만 그림자를 드리운다.
	var sun_e: float = float(s["sun_energy"]) * float(w["sun_mult"])
	var moon_e: float = (2.1 if RenderingServer.get_current_rendering_method() == "gl_compatibility" else 2.0) * float(s["moon_energy"]) * float(w["moon_mult"])
	var sun_active: bool = (sun_e > 0.02 and _sun_dir.y > -0.04)
	var moon_active: bool = (moon_e > 0.02 and _moon_dir.y > 0.02)

	sun_light.visible = sun_active
	sun_light.light_color = _apply_weather_color(s["sun_color"], desat * 0.45, 1.0, tint)
	sun_light.light_energy = sun_e

	moon_light.visible = moon_active
	moon_light.light_color = s["moon_color"]
	moon_light.light_energy = moon_e
	# 달의 실제 고도(~22°)를 유지해 수평 바다보다 경사진 산·건물이 더 밝게 빛나도록 한다
	_aim_lights()

	# ----- 4. 주변광·안개·노출·번짐 -----
	var method: String = RenderingServer.get_current_rendering_method()
	var web: bool = method == "gl_compatibility"
	# 노을을 밝힌 만큼은 PC 화면에서 도로 뺀다. PC는 빛이 여러 번 튀어 이미 밝다
	var renderer_exp: float = 0.96 if web else minf(1.0, 1.0 / float(s["exposure"]))

	environment.ambient_light_color = _apply_weather_color(s["ambient_color"], desat * 0.65, mix_f(1.0, sky_dark, 0.50), tint)
	# 달빛 아래에서도 땅과 건물의 모양이 읽혀야 한다
	environment.ambient_light_energy = float(s["ambient_energy"]) * float(w["ambient_mult"]) * (lerpf(1.95, 19.0, float(s["night"])) if web else lerpf(1.35, 5.2, float(s["night"])))
	# 밤에는 하늘 반사 기반 주변광 비중을 낮춰 푸른 바다보다 지형이 자연스럽게 읽히게 한다.
	environment.ambient_light_sky_contribution = lerpf(0.45, 0.05, float(s["night"]))

	environment.fog_light_color = fog_col
	# 지도가 600단위로 넓어져 안개를 그만큼 옅게 한다
	_fog = 0.26 * float(s["fog_density"]) * float(w["fog_mult"])
	environment.fog_density = _fog * _fog_far
	# 새벽과 저녁에는 물가와 골짜기에 낮은 안개가 깔린다
	environment.fog_height = 1.4
	environment.fog_height_density = 0.035 * clampf(float(s["fog_scatter"]) * 2.2 - 0.45, 0.0, 1.0) * float(w["fog_mult"])
	environment.fog_sun_scatter = float(s["fog_scatter"]) * float(w["sun_mult"])

	environment.volumetric_fog_density = float(s["vol_fog_density"]) * float(w["vol_fog_mult"])
	environment.volumetric_fog_albedo = fog_col.lerp(Color.WHITE, 0.18 * (1.0 - float(s["night"])))

	environment.tonemap_exposure = float(s["exposure"]) * float(w["exposure_mult"]) * renderer_exp
	environment.glow_intensity = float(s["glow_intensity"])
	environment.glow_bloom = float(s["glow_bloom"])
	environment.glow_hdr_threshold = float(s["glow_threshold"])
	environment.adjustment_contrast = 1.08 if current_weather == "storm" else 1.04
	# 사람 눈은 어두우면 빛깔을 잘 못 느낀다. 밤에는 잎과 칠의 색을 덜어 낸다
	environment.adjustment_saturation = lerpf(1.02, 0.92, desat * 0.55) * lerpf(1.0, 0.80, float(s["night"]))
	if not web:
		# PC와 iPad 렌더러는 같은 값이라도 밝은 곳이 하얗게 뜨고 색이 옅다. 웹 화면과 같은 짙기로 맞춘다
		var day: float = 1.0 - float(s["night"])
		# 밤에는 가로등과 창이 웹보다 밝게 떠서 땅까지 바랜다
		environment.tonemap_exposure *= lerpf(1.0, 0.70, float(s["night"]))
		# 노을은 원래 어둑하므로 낮만 누른다
		environment.tonemap_exposure *= lerpf(1.0, lerpf(0.88, 0.70, clampf(float(w["sun_mult"]), 0.0, 1.0)), day * (1.0 - smoothstep(0.98, 1.25, float(s["exposure"])))) * lerpf(1.0, 1.18, smoothstep(0.98, 1.25, float(s["exposure"])))
		environment.adjustment_contrast += 0.12 * day
		environment.adjustment_saturation += 0.12 * day
		# 간접광까지 더해져 그늘이 새파래지므로 주변빛의 푸른기를 덜어 낸다
		var grey: float = environment.ambient_light_color.get_luminance()
		environment.ambient_light_color = environment.ambient_light_color.lerp(Color(grey * 1.04, grey, grey * 0.94), 0.70 * day)
		environment.ambient_light_sky_contribution *= lerpf(1.0, 0.45, day)
		environment.ambient_light_energy *= lerpf(1.0, 0.42, smoothstep(0.98, 1.25, float(s["exposure"])) * day)

	# ----- 5. 하늘 셰이더 유니폼 갱신 -----
	sky_material.set_shader_parameter("sun_dir", _sun_dir)
	sky_material.set_shader_parameter("moon_dir", _moon_dir)
	sky_material.set_shader_parameter("zenith_color", zenith_col)
	sky_material.set_shader_parameter("mid_sky_color", mid_col)
	sky_material.set_shader_parameter("horizon_color", horizon_col)
	sky_material.set_shader_parameter("sun_glow_color", sun_glow_col)
	sky_material.set_shader_parameter("anti_solar_color", s["anti_solar"])
	sky_material.set_shader_parameter("anti_solar_strength", float(s["anti_strength"]) * (1.0 - desat * 0.8))
	sky_material.set_shader_parameter("ground_color", s["ground"])
	sky_material.set_shader_parameter("fog_color", fog_col)
	sky_material.set_shader_parameter("fog_horizon_blend", float(w["fog_horizon_blend"]))

	sky_material.set_shader_parameter("sun_disk_intensity", float(s["sun_disk"]) * float(w["sun_mult"]))
	sky_material.set_shader_parameter("sun_glow_strength", float(s["sun_glow_str"]) * mix_f(1.0, float(w["sun_mult"]), 0.75))
	sky_material.set_shader_parameter("mie_eccentricity", 0.82 if current_weather == "clear" else 0.68)

	sky_material.set_shader_parameter("moon_disk_intensity", float(s["moon_disk"]) * mix_f(1.0, float(w["moon_mult"]), 0.6))
	sky_material.set_shader_parameter("moon_glow_strength", float(s["moon_glow_str"]) * float(w["moon_mult"]))
	sky_material.set_shader_parameter("moon_color", s["moon_color"])

	sky_material.set_shader_parameter("star_intensity", float(s["stars"]) * float(w["star_mult"]))
	sky_material.set_shader_parameter("milky_way_intensity", float(s["milky_way"]) * float(w["star_mult"]))

	sky_material.set_shader_parameter("cloud_coverage", float(w["cloud_coverage"]))
	sky_material.set_shader_parameter("cloud_density", float(w["cloud_density"]))
	sky_material.set_shader_parameter("cloud_cirrus_amount", float(w["cloud_cirrus"]))
	sky_material.set_shader_parameter("cloud_lit_color", cloud_lit_col)
	sky_material.set_shader_parameter("cloud_shadow_color", cloud_shadow_col)
	sky_material.set_shader_parameter("cloud_rim_color", cloud_rim_col)
	sky_material.set_shader_parameter("cloud_wind", w["wind"])

	sky_material.set_shader_parameter("sky_energy", float(s["sky_energy"]))
	sky_material.set_shader_parameter("cubemap_energy_scale", float(s["cubemap_scale"]) * mix_f(1.0, sky_dark, 0.35))

	# ----- 6. 밤 계수(night_factor) 전역 셰이더 값 및 시그널 동기화 -----
	var weather_night_boost: float = 0.28 if current_weather == "storm" else (0.10 if current_weather == "rain" else 0.0)
	night_factor = clampf(maxf(float(s["night"]), weather_night_boost), 0.0, 1.0)
	RenderingServer.global_shader_parameter_set("night_factor", night_factor)
	environment.fog_enabled = true
	if sky_kind != "":
		_apply_alien()
	if not is_equal_approx(night_factor, _last_emitted_night):
		_last_emitted_night = night_factor
		night_changed.emit(night_factor)


func _aim_light(light: DirectionalLight3D, dir_to_body: Vector3) -> void:
	var ray_dir: Vector3 = (-dir_to_body).normalized()
	var up: Vector3 = Vector3.FORWARD if absf(ray_dir.y) > 0.98 else Vector3.UP
	light.transform = Transform3D(Basis.looking_at(ray_dir, up), Vector3(0.0, 32.0, 0.0))


func _sample_time_state(hour: float) -> Dictionary:
	var n: int = TIME_KEYS.size()
	var a: Dictionary = TIME_KEYS[n - 1]
	var b: Dictionary = TIME_KEYS[0]
	var span: float = 24.0 - float(a["hour"]) + float(b["hour"])
	var offset: float = fposmod(hour - float(a["hour"]), 24.0)

	for i: int in range(n - 1):
		var ka: Dictionary = TIME_KEYS[i]
		var kb: Dictionary = TIME_KEYS[i + 1]
		if hour >= float(ka["hour"]) and hour <= float(kb["hour"]):
			a = ka
			b = kb
			span = maxf(0.001, float(kb["hour"]) - float(ka["hour"]))
			offset = hour - float(ka["hour"])
			break

	var t: float = clampf(offset / span, 0.0, 1.0)
	t = t * t * (3.0 - 2.0 * t)

	var out: Dictionary = {}
	for k: String in a.keys():
		if k == "hour":
			continue
		var va: Variant = a[k]
		var vb: Variant = b[k]
		if va is Color:
			out[k] = (va as Color).lerp(vb as Color, t)
		else:
			out[k] = lerpf(float(va), float(vb), t)
	return out


func _apply_weather_color(col: Color, desat: float, dark: float, tint: Color) -> Color:
	var lum: float = col.r * 0.299 + col.g * 0.587 + col.b * 0.114
	var gray := Color(lum, lum, lum, col.a)
	var c: Color = col.lerp(gray, desat) * dark
	return Color(c.r * tint.r, c.g * tint.g, c.b * tint.b, col.a)


static func mix_f(a: float, b: float, t: float) -> float:
	return lerpf(a, b, t)


# 앱 화면은 바로바로 바뀌는 하늘에 256만 쓸 수 있다(다른 값이면 경고가 쌓인다). 웹에서는 단계마다 줄인다
func _radiance(level: int) -> Sky.RadianceSize:
	if RenderingServer.get_current_rendering_method() != "gl_compatibility":
		return Sky.RADIANCE_SIZE_256
	return [Sky.RADIANCE_SIZE_64, Sky.RADIANCE_SIZE_128, Sky.RADIANCE_SIZE_256][level]
