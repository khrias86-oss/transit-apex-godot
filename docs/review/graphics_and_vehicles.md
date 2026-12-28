# TRANSIT APEX — Code Bundle 2/3: Forward+ Vulkan Scene, Shaders, 56K World Builder & Next-Gen Mirror/Clearcoat Vehicles

> Auto-generated verbatim from repository `khrias86-oss/transit-apex-godot` (`main`) for external AI code auditing.

## Included Files

- `scenes/main.tscn` (118 lines)
- `shaders/terrain_triplanar.gdshader` (120 lines)
- `shaders/water_ocean.gdshader` (77 lines)
- `shaders/foliage_sway.gdshader` (32 lines)
- `scripts/world/camera_rig_3d.gd` (317 lines)
- `scripts/world/world_builder_3d.gd` (1461 lines)
- `scripts/vehicles/vehicle_manager_3d.gd` (709 lines)

---


## FILE: `scenes/main.tscn`

```ini
[gd_scene load_steps=11 format=3 uid="uid://transit_apex_main_scene"]

[ext_resource type="Script" path="res://scripts/main.gd" id="1_main"]
[ext_resource type="Script" path="res://scripts/world/world_builder_3d.gd" id="2_world"]
[ext_resource type="Script" path="res://scripts/vehicles/vehicle_manager_3d.gd" id="3_vehicles"]
[ext_resource type="Script" path="res://scripts/world/camera_rig_3d.gd" id="4_camrig"]
[ext_resource type="Script" path="res://scripts/subgame/cab_driving_3d.gd" id="5_cab"]
[ext_resource type="Script" path="res://scripts/ui/hud_controller.gd" id="6_hud"]
[ext_resource type="Script" path="res://scripts/audio/audio_manager.gd" id="7_audio"]

[sub_resource type="PhysicalSkyMaterial" id="PhysicalSkyMaterial_1"]
rayleigh_coefficient = 1.85
mie_coefficient = 0.0055
mie_eccentricity = 0.82
turbidity = 3.8
sun_disk_scale = 1.35
ground_color = Color(0.24, 0.30, 0.22, 1)
energy_multiplier = 1.15

[sub_resource type="Sky" id="Sky_1"]
sky_material = SubResource("PhysicalSkyMaterial_1")

[sub_resource type="Environment" id="Environment_1"]
background_mode = 2
sky = SubResource("Sky_1")
ambient_light_source = 3
ambient_light_sky_contribution = 0.72
ambient_light_energy = 0.58
reflected_light_source = 2
tonemap_mode = 3
tonemap_exposure = 1.12
tonemap_white = 6.0
ssr_enabled = true
ssr_max_steps = 64
ssr_fade_in = 0.08
ssr_fade_out = 1.6
ssr_depth_tolerance = 0.15
ssao_enabled = true
ssao_radius = 1.3
ssao_intensity = 1.35
ssil_enabled = true
ssil_radius = 3.2
ssil_intensity = 0.85
sdfgi_enabled = false
glow_enabled = true
glow_normalized = true
glow_intensity = 0.42
glow_strength = 0.84
glow_bloom = 0.14
glow_blend_mode = 1
glow_hdr_threshold = 1.15
fog_enabled = true
fog_light_color = Color(0.66, 0.83, 0.96, 1)
fog_sun_scatter = 0.30
fog_density = 0.0015
fog_sky_affect = 0.35
volumetric_fog_enabled = true
volumetric_fog_density = 0.0018
volumetric_fog_albedo = Color(0.86, 0.94, 1.0, 1)
volumetric_fog_anisotropy = 0.52
volumetric_fog_length = 135.0
adjustment_enabled = true
adjustment_brightness = 1.02
adjustment_contrast = 1.07
adjustment_saturation = 1.10

[node name="Main" type="Node3D"]
script = ExtResource("1_main")

[node name="WorldEnvironment" type="WorldEnvironment" parent="."]
environment = SubResource("Environment_1")

[node name="WorldReflectionProbe" type="ReflectionProbe" parent="."]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 12, 0)
update_mode = 0
intensity = 1.15
max_distance = 160.0
size = Vector3(180, 70, 180)
box_projection = true
enable_shadows = false
ambient_mode = 1

[node name="SunLight" type="DirectionalLight3D" parent="."]
transform = Transform3D(0.848048, -0.368295, 0.381264, 0, 0.71934, 0.694658, -0.529919, -0.589103, 0.610035, 0, 32, 0)
light_color = Color(1, 0.972549, 0.921569, 1)
light_energy = 2.15
shadow_enabled = true
shadow_bias = 0.04
shadow_normal_bias = 1.2
directional_shadow_mode = 2
directional_shadow_max_distance = 160.0

[node name="WorldBuilder3D" type="Node3D" parent="."]
script = ExtResource("2_world")

[node name="VehicleManager3D" type="Node3D" parent="."]
script = ExtResource("3_vehicles")

[node name="CameraRig3D" type="Node3D" parent="." node_paths=PackedStringArray("camera", "sun_light", "world_env")]
script = ExtResource("4_camrig")
camera = NodePath("MainCamera3D")
sun_light = NodePath("../SunLight")
world_env = NodePath("../WorldEnvironment")

[node name="MainCamera3D" type="Camera3D" parent="CameraRig3D"]
transform = Transform3D(1, 0, 0, 0, 0.819152, 0.573576, 0, -0.573576, 0.819152, 0, 28, 32)
fov = 48.0
near = 0.08
far = 420.0

[node name="CabDriving3D" type="Node" parent="."]
script = ExtResource("5_cab")

[node name="AudioManager" type="Node" parent="."]
script = ExtResource("7_audio")

[node name="HudController" type="CanvasLayer" parent="."]
script = ExtResource("6_hud")

```


## FILE: `shaders/terrain_triplanar.gdshader`

```glsl
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Photorealistic 1024px PBR Texture Maps with Multi-Scale Micro-Detail Blending
uniform sampler2D grass_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_roughness : filter_linear_mipmap_anisotropic, repeat_enable;

uniform sampler2D cliff_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cliff_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cliff_roughness : filter_linear_mipmap_anisotropic, repeat_enable;

uniform sampler2D valley_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D valley_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;

uniform float grass_scale = 0.21;
uniform float cliff_scale = 0.22;
uniform float valley_scale = 0.052;
uniform float normal_strength = 1.65;

varying vec3 v_world_pos;
varying vec3 v_world_normal;

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_normal = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

vec3 sample_triplanar(sampler2D tex, vec3 wp, vec3 tri_w, float scale) {
	vec3 cx = texture(tex, wp.zy * scale).rgb;
	vec3 cy = texture(tex, wp.xz * scale).rgb;
	vec3 cz = texture(tex, wp.xy * scale).rgb;
	return cx * tri_w.x + cy * tri_w.y + cz * tri_w.z;
}

void fragment() {
	vec3 wp = v_world_pos;
	vec3 wn = normalize(v_world_normal);
	float h = wp.y;

	// High-sharpness Triplanar projection eliminates all stretching on sheer vertical cliffs
	vec3 tri_w = pow(abs(wn), vec3(5.0));
	tri_w /= max(0.0001, tri_w.x + tri_w.y + tri_w.z);

	// 1. Dual-Scale Velvety Alpine Meadow & Micro-Detail Normal Layering (zero tiling repetition!)
	vec3 g_near = texture(grass_albedo, wp.xz * grass_scale).rgb;
	vec3 g_micro = texture(grass_albedo, wp.xz * (grass_scale * 2.35) + vec2(0.17, 0.63)).rgb;
	vec3 g_far = texture(grass_albedo, wp.xz * (grass_scale * 0.32) + vec2(0.41, 0.23)).rgb;
	vec3 grass_col = mix(mix(g_near, g_micro, 0.30), g_far, 0.34) * vec3(1.04, 1.15, 0.94);

	vec3 g_nrm_near = texture(grass_normal, wp.xz * grass_scale).rgb;
	vec3 g_nrm_micro = texture(grass_normal, wp.xz * (grass_scale * 2.35) + vec2(0.17, 0.63)).rgb;
	vec3 grass_nrm = normalize(mix(g_nrm_near, g_nrm_micro, 0.42));
	float grass_rgh = texture(grass_roughness, wp.xz * grass_scale).r;

	// 2. Sweeping European Patchwork Agricultural Valley Farmlands (photo-1.png aesthetic!)
	vec2 v_uv = mat2(vec2(0.866, -0.5), vec2(0.5, 0.866)) * (wp.xz * valley_scale);
	vec3 valley_col = texture(valley_albedo, v_uv).rgb * vec3(1.02, 1.08, 0.94);
	vec3 valley_nrm = texture(valley_normal, v_uv).rgb;
	float valley_height = smoothstep(0.36, 0.64, h) * (1.0 - smoothstep(1.30, 2.25, h));
	float patch_mask = smoothstep(0.22, 0.70, 0.5 + 0.5 * sin(wp.x * 0.082 + cos(wp.z * 0.072) * 1.45));
	float valley_w = valley_height * patch_mask * 0.80;

	vec3 base_col = mix(grass_col, valley_col, valley_w);
	vec3 base_nrm = mix(grass_nrm, valley_nrm, valley_w);
	float base_rgh = mix(grass_rgh, 0.88, valley_w);

	// 3. Organic Riverbank Pebbles & Damp Shingle Shoreline (breaks up smooth ring edges!)
	float shore_noise = 0.08 * sin(wp.x * 1.9 + wp.z * 1.6) + 0.05 * cos(wp.x * 4.3 - wp.z * 3.7);
	float h_sh = h + shore_noise;
	float wet_band = 1.0 - smoothstep(0.02, 0.20, h_sh);
	float sand_w = (1.0 - smoothstep(0.16, 0.42, h_sh)) * (1.0 - wet_band * 0.55);
	vec3 gravel_col = mix(vec3(0.46, 0.43, 0.35), g_micro * 0.85, 0.35);
	base_col = mix(base_col, gravel_col, sand_w);
	base_col = mix(base_col, vec3(0.18, 0.19, 0.16), wet_band * 0.72);
	float seabed_w = 1.0 - smoothstep(-0.45, 0.02, h);
	base_col = mix(base_col, vec3(0.04, 0.16, 0.22), seabed_w);

	// 4. Razor-Crisp Dual-Scale Dolomite Limestone Cliffs (Macro Crags + Micro Rock Grain!)
	vec3 cliff_macro = sample_triplanar(cliff_albedo, wp, tri_w, cliff_scale);
	vec3 cliff_micro = sample_triplanar(cliff_albedo, wp + vec3(3.1, 1.7, 2.3), tri_w, cliff_scale * 2.7);
	vec3 cliff_raw = mix(cliff_macro, cliff_micro, 0.35);

	vec3 cliff_nrm_a = sample_triplanar(cliff_normal, wp, tri_w, cliff_scale);
	vec3 cliff_nrm_b = sample_triplanar(cliff_normal, wp + vec3(3.1, 1.7, 2.3), tri_w, cliff_scale * 2.7);
	vec3 cliff_nrm = normalize(mix(cliff_nrm_a, cliff_nrm_b, 0.45));
	float cliff_rgh = sample_triplanar(cliff_roughness, wp, tri_w, cliff_scale).r;

	float strata = 0.76 + 0.24 * sin(wp.y * 5.6 + wp.x * 0.38 + wp.z * 0.31);
	vec3 cliff_col = pow(max(cliff_raw, vec3(0.01)), vec3(1.52)) * vec3(0.60, 0.57, 0.52) * strata;
	// Ambient occlusion inside rock fractures + organic moss on flatter cliff ledges
	float moss_w = smoothstep(0.62, 0.90, wn.y) * (1.0 - smoothstep(3.8, 5.4, h)) * 0.56;
	cliff_col = mix(cliff_col, grass_col * 0.82, moss_w);

	float slope = 1.0 - clamp(wn.y, 0.0, 1.0);
	float cliff_w = clamp(
		max(smoothstep(0.13, 0.32, slope) * smoothstep(0.32, 0.72, h),
		    smoothstep(4.2, 6.2, h) * 0.84),
		0.0, 1.0
	);

	vec3 final_col = mix(base_col, cliff_col, cliff_w);
	vec3 final_nrm = mix(base_nrm, cliff_nrm, cliff_w);
	float final_rgh = mix(base_rgh, cliff_rgh, cliff_w);

	// 5. Crisp Alpine Snow Dusting strictly on highest jagged peaks
	float rock_break = clamp(cliff_raw.r * 1.18 - 0.14, 0.0, 1.0);
	float snow_w = smoothstep(6.75, 7.9, h) * smoothstep(0.56, 0.88, wn.y) * smoothstep(0.30, 0.72, rock_break);
	final_col = mix(final_col, vec3(0.93, 0.96, 1.0), snow_w * 0.84);
	final_rgh = mix(final_rgh, 0.36, snow_w);

	// Cloud-dappled sunlit alpine macro shading
	float macro_shade = 0.89 + 0.16 * sin(wp.x * 0.055 + wp.z * 0.042) * cos(wp.z * 0.038);

	ALBEDO = final_col * macro_shade;
	NORMAL_MAP = final_nrm;
	NORMAL_MAP_DEPTH = normal_strength;
	ROUGHNESS = clamp(final_rgh, 0.28, 0.96);
	METALLIC = 0.02;
}

```


## FILE: `shaders/water_ocean.gdshader`

```glsl
shader_type spatial;
render_mode blend_mix, depth_draw_always, cull_back, diffuse_burley, specular_schlick_ggx;

// Ultra-Crisp 6-Octave Gerstner + Wind-Capillary Micro-Ripple + Beer-Lambert Ocean Shader
uniform sampler2D DEPTH_TEXTURE : hint_depth_texture, filter_linear_mipmap;
uniform sampler2D SCREEN_TEXTURE : hint_screen_texture, filter_linear_mipmap;

uniform vec3 shallow_color : source_color = vec3(0.06, 0.62, 0.74);
uniform vec3 deep_color : source_color = vec3(0.02, 0.18, 0.38);
uniform vec3 foam_color : source_color = vec3(0.95, 0.98, 1.0);
uniform float wave_speed = 1.38;
uniform float foam_distance = 1.25;
uniform float beers_law = 0.72;

varying vec3 v_world_pos;

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float t = TIME * wave_speed;
	float w1 = sin(dot(wp.xz, vec2(0.42, 0.28)) + t * 1.4) * 0.055;
	float w2 = cos(dot(wp.xz, vec2(-0.34, 0.51)) - t * 1.15) * 0.042;
	float w3 = sin(dot(wp.xz, vec2(0.75, -0.48)) + t * 1.8) * 0.022;
	VERTEX.y += w1 + w2 + w3;
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = v_world_pos.xz;
	float t = TIME * wave_speed;

	// 6-octave non-orthogonal waves + high-frequency wind-capillary micro-ripples!
	float wA = sin(dot(p, vec2(0.72, 0.41)) + t * 1.55);
	float wB = sin(dot(p, vec2(-0.52, 0.85)) - t * 1.32);
	float wC = sin(dot(p, vec2(1.45, -0.92)) + t * 2.15 + wA * 0.5);
	float wD = sin(dot(p, vec2(-2.35, -1.78)) - t * 2.75 + wB * 0.5);
	float wE = sin(dot(p, vec2(4.60, 2.85)) + t * 3.60);
	float wF = cos(dot(p, vec2(-5.40, 4.10)) - t * 4.15);

	vec3 wave_n = normalize(vec3(
		wA * 0.055 + wC * 0.048 + wD * 0.036 + wE * 0.028 + wF * 0.022,
		1.0,
		wB * 0.055 - wC * 0.044 + wD * 0.038 - wE * 0.024 + wF * 0.026
	));

	// Reconstruct true linear depth
	float depth_raw = texture(DEPTH_TEXTURE, SCREEN_UV).r;
	vec3 ndc = vec3(SCREEN_UV * 2.0 - 1.0, depth_raw);
	vec4 view_pos = INV_PROJECTION_MATRIX * vec4(ndc, 1.0);
	view_pos.xyz /= view_pos.w;
	float water_depth = max(0.0, VERTEX.z - view_pos.z);

	// Refracted seabed view
	vec2 refr_uv = clamp(SCREEN_UV + wave_n.xz * 0.022 * clamp(water_depth * 0.45, 0.0, 1.0), vec2(0.002), vec2(0.998));
	vec3 screen_col = texture(SCREEN_TEXTURE, refr_uv).rgb;

	// Beer-Lambert optical absorption (crystal turquoise shallows -> deep alpine navy)
	float absorb = exp(-water_depth * beers_law);
	vec3 water_tint = mix(deep_color, shallow_color, clamp(absorb * 1.18, 0.0, 1.0));
	vec3 refracted = mix(water_tint, screen_col * shallow_color * 1.35, clamp(absorb * 0.68, 0.0, 0.72));

	// Crisp Fresnel reflection & sun-sparkle micro-glint
	float ndv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float fresnel = pow(1.0 - ndv, 3.8);

	// Organic multi-frequency broken lacy surf foam (zero uniform ribbon edge!)
	float foam_turb = 0.5 + 0.28 * wC + 0.24 * wD + 0.22 * wE + 0.18 * wF;
	float edge_wisp = smoothstep(0.32, 0.0, water_depth) * smoothstep(0.46, 0.84, foam_turb);
	float ripple_lacy = smoothstep(0.85, 0.08, water_depth) * smoothstep(0.58, 0.92, sin(water_depth * 9.5 - t * 2.6 + (wA + wC) * 2.4)) * smoothstep(0.50, 0.86, foam_turb);
	float foam_mask = clamp(edge_wisp * 0.58 + ripple_lacy * 0.34, 0.0, 0.78);

	ALBEDO = mix(refracted, foam_color, foam_mask);
	NORMAL_MAP = wave_n * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = 0.58;
	ROUGHNESS = mix(0.035, 0.58, foam_mask);
	METALLIC = mix(0.06 + fresnel * 0.34, 0.0, foam_mask);
	SPECULAR = 0.90;
}

```


## FILE: `shaders/foliage_sway.gdshader`

```glsl
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic;
uniform vec3 tint_color : source_color = vec3(1.0, 1.0, 1.0);
uniform float wind_strength = 0.11;
uniform float wind_speed = 1.85;
uniform float alpha_scissor = 0.34;
uniform float root_ao = 0.52;
uniform float backlight_strength = 0.42;

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float weight = clamp(1.0 - UV.y, 0.0, 1.0);
	float wave = sin(TIME * wind_speed + wp.x * 0.48 + wp.z * 0.38) * wind_strength * weight;
	float gust = cos(TIME * (wind_speed * 0.68) - wp.z * 0.32) * (wind_strength * 0.52) * weight;
	VERTEX.x += wave;
	VERTEX.z += gust;
}

void fragment() {
	vec4 tex = texture(albedo_tex, UV);
	// Realistic ground-root ambient occlusion darkening -> sunlit foliage tips!
	float tip_factor = clamp(1.0 - UV.y, 0.0, 1.0);
	float ao_grad = mix(root_ao, 1.06, pow(tip_factor, 0.78));
	ALBEDO = tex.rgb * tint_color * COLOR.rgb * ao_grad;
	ALPHA = tex.a;
	ALPHA_SCISSOR_THRESHOLD = alpha_scissor;
	ROUGHNESS = mix(0.86, 0.68, tip_factor);
	METALLIC = 0.0;
	BACKLIGHT = tex.rgb * tint_color * vec3(0.75, 1.0, 0.40) * backlight_strength * (0.40 + 0.60 * tip_factor);
}

```


## FILE: `scripts/world/camera_rig_3d.gd`

```gdscript
class_name CameraRig3D
extends Node3D

# Unified Mac (Mouse / Trackpad / Keyboard) & iPhone 17 Pro (Multi-Touch) 3D Camera + Atmosphere Controller

signal tile_hovered(tile_pos: Vector2i)
signal tile_clicked(tile_pos: Vector2i)
signal tile_drag_start(tile_pos: Vector2i)
signal tile_drag_move(tile_pos: Vector2i)
signal tile_drag_end(tile_pos: Vector2i)

@export var camera: Camera3D
@export var sun_light: DirectionalLight3D
@export var world_env: WorldEnvironment

var world: WorldBuilder3D
var build_drag_enabled: bool = false
var driving_locked: bool = false

# Smooth Orbit Target State
var target_pos := Vector3(0.0, 1.0, 0.0)
var yaw: float = 0.68
var pitch: float = 0.62 # radians down from horizontal
var distance: float = 42.0

var _target_yaw: float = 0.68
var _target_pitch: float = 0.62
var _target_dist: float = 42.0
var _target_goal := Vector3(0.0, 1.0, 0.0)

# Input Tracking (Mouse + Multi-Touch)
var _touches: Dictionary = {}
var _prev_pinch_dist: float = 0.0
var _prev_pinch_angle: float = 0.0
var _mouse_panning: bool = false
var _mouse_orbiting: bool = false
var _is_build_dragging: bool = false
var _drag_origin_screen := Vector2.ZERO
var _last_drag_tile := Vector2i(-1, -1)

# Atmosphere Lighting Mode ("day" | "sunset" | "night")
var lighting_mode: String = "day"

func _ready() -> void:
	_apply_lighting_preset("day")

func set_world(wb: WorldBuilder3D) -> void:
	world = wb
	_apply_lighting_preset(lighting_mode)

func cycle_lighting_mode() -> String:
	match lighting_mode:
		"day": lighting_mode = "sunset"
		"sunset": lighting_mode = "night"
		_: lighting_mode = "day"
	_apply_lighting_preset(lighting_mode)
	return lighting_mode

func _apply_lighting_preset(mode: String) -> void:
	if sun_light == null or world_env == null or world_env.environment == null:
		return
	var env: Environment = world_env.environment
	var sky_mat: PhysicalSkyMaterial = null
	if env.sky and env.sky.sky_material is PhysicalSkyMaterial:
		sky_mat = env.sky.sky_material

	var probe: ReflectionProbe = get_node_or_null("../WorldReflectionProbe")
	match mode:
		"day":
			sun_light.rotation_degrees = Vector3(-42.0, 34.0, 0.0)
			sun_light.light_color = Color("#fff8eb")
			sun_light.light_energy = 2.15
			env.ambient_light_energy = 0.58
			env.fog_light_color = Color("#aed4f2")
			env.fog_density = 0.0016
			env.volumetric_fog_density = 0.0020
			env.volumetric_fog_albedo = Color("#dceef9")
			env.glow_intensity = 0.42
			env.glow_hdr_threshold = 1.18
			if sky_mat:
				sky_mat.rayleigh_coefficient = 1.85
				sky_mat.mie_coefficient = 0.0055
				sky_mat.turbidity = 3.8
			if probe:
				probe.intensity = 1.05
				probe.ambient_color = Color("#c8e2f8")
				probe.ambient_color_energy = 0.35
			if world: world.set_night_factor(0.0)
		"sunset":
			sun_light.rotation_degrees = Vector3(-14.0, 65.0, 0.0)
			sun_light.light_color = Color("#ff9c54")
			sun_light.light_energy = 2.15
			env.ambient_light_energy = 0.42
			env.fog_light_color = Color("#e09f7d")
			env.fog_density = 0.0036
			env.volumetric_fog_density = 0.0068
			env.volumetric_fog_albedo = Color("#f5b895")
			env.glow_intensity = 0.55
			env.glow_hdr_threshold = 1.12
			if sky_mat:
				sky_mat.rayleigh_coefficient = 2.6
				sky_mat.mie_coefficient = 0.012
				sky_mat.turbidity = 8.5
			if probe:
				probe.intensity = 0.62
				probe.ambient_color = Color("#f5a66c")
				probe.ambient_color_energy = 0.45
			if world: world.set_night_factor(0.45)
		"night":
			sun_light.rotation_degrees = Vector3(-48.0, -35.0, 0.0)
			sun_light.light_color = Color("#7ca8e8")
			sun_light.light_energy = 0.68
			env.ambient_light_energy = 0.32
			env.fog_light_color = Color("#112038")
			env.fog_density = 0.0032
			env.volumetric_fog_density = 0.0046
			env.volumetric_fog_albedo = Color("#1e3454")
			env.glow_intensity = 0.60
			env.glow_hdr_threshold = 1.10
			if sky_mat:
				sky_mat.rayleigh_coefficient = 0.8
				sky_mat.mie_coefficient = 0.0045
				sky_mat.turbidity = 2.2
			if probe:
				probe.intensity = 0.24
				probe.ambient_color = Color("#162844")
				probe.ambient_color_energy = 0.55
			if world: world.set_night_factor(1.0)

func zoom_step(delta_dist: float) -> void:
	_target_dist = clampf(_target_dist + delta_dist, 7.5, 96.0)

func rotate_step(delta_yaw: float) -> void:
	_target_yaw += delta_yaw

func tilt_step() -> void:
	# Toggle between tactical 3D angle and low cinematic valley overlook!
	_target_pitch = 0.34 if _target_pitch > 0.52 else 0.78

func focus_world_pos(wpos: Vector3, dist: float = 28.0) -> void:
	_target_goal = Vector3(wpos.x, maxf(0.8, wpos.y), wpos.z)
	_target_dist = clampf(dist, 7.5, 82.0)

func _process(delta: float) -> void:
	if driving_locked or camera == null:
		return

	# Mac Keyboard Camera Navigation (WASD / Arrow keys + Q/E rotate)
	var move_dir := Vector2.ZERO
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP): move_dir.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN): move_dir.y += 1.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): move_dir.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): move_dir.x += 1.0
	if Input.is_key_pressed(KEY_Q): _target_yaw -= delta * 1.4
	if Input.is_key_pressed(KEY_E): _target_yaw += delta * 1.4

	if move_dir.length_squared() > 0.01:
		var pan_spd: float = delta * (_target_dist * 0.85)
		var fwd := Vector3(-sin(yaw), 0.0, -cos(yaw))
		var right := Vector3(cos(yaw), 0.0, -sin(yaw))
		_target_goal += (right * move_dir.x - fwd * move_dir.y) * pan_spd
		_clamp_target()

	# Smooth 120Hz exponential damping
	var k: float = clampf(delta * 10.5, 0.0, 1.0)
	yaw = lerpf(yaw, _target_yaw, k)
	pitch = lerpf(pitch, _target_pitch, k)
	distance = lerpf(distance, _target_dist, k)
	target_pos = target_pos.lerp(_target_goal, k)

	var horiz: float = cos(pitch) * distance
	var vert: float = sin(pitch) * distance
	var cam_offset := Vector3(sin(yaw) * horiz, vert, cos(yaw) * horiz)
	camera.global_position = target_pos + cam_offset
	camera.look_at(target_pos, Vector3.UP)

func _clamp_target() -> void:
	_target_goal.x = clampf(_target_goal.x, -56.0, 56.0)
	_target_goal.z = clampf(_target_goal.z, -56.0, 56.0)

func _unhandled_input(event: InputEvent) -> void:
	if driving_locked or camera == null:
		return

	# ===== iPhone 17 Pro Multi-Touch Controls =====
	if event is InputEventScreenTouch:
		var st: InputEventScreenTouch = event
		if st.pressed:
			_touches[st.index] = st.position
			if _touches.size() == 1:
				_drag_origin_screen = st.position
				if build_drag_enabled:
					var tile := _raycast_tile(st.position)
					if tile.x >= 0:
						_is_build_dragging = true
						_last_drag_tile = tile
						tile_drag_start.emit(tile)
			elif _touches.size() == 2:
				_is_build_dragging = false
				var pts := _touches.values()
				_prev_pinch_dist = pts[0].distance_to(pts[1])
				_prev_pinch_angle = (pts[1] - pts[0]).angle()
		else:
			if _touches.size() == 1 and _touches.has(st.index):
				if _is_build_dragging:
					var end_t := _raycast_tile(st.position)
					tile_drag_end.emit(end_t if end_t.x >= 0 else _last_drag_tile)
					_is_build_dragging = false
				elif st.position.distance_to(_drag_origin_screen) < 16.0:
					var tap_tile := _raycast_tile(st.position)
					if tap_tile.x >= 0:
						tile_clicked.emit(tap_tile)
			_touches.erase(st.index)
		return

	if event is InputEventScreenDrag:
		var sd: InputEventScreenDrag = event
		_touches[sd.index] = sd.position
		if _touches.size() == 1:
			if _is_build_dragging:
				var dtile := _raycast_tile(sd.position)
				if dtile.x >= 0 and dtile != _last_drag_tile:
					_last_drag_tile = dtile
					tile_drag_move.emit(dtile)
			else:
				_pan_by_screen_delta(sd.relative)
		elif _touches.size() >= 2:
			var pts := _touches.values()
			var cur_dist: float = pts[0].distance_to(pts[1])
			var cur_ang: float = (pts[1] - pts[0]).angle()
			if _prev_pinch_dist > 1.0:
				_target_dist = clampf(_target_dist * (_prev_pinch_dist / maxf(1.0, cur_dist)), 12.0, 96.0)
			var ang_diff: float = wrapf(cur_ang - _prev_pinch_angle, -PI, PI)
			_target_yaw -= ang_diff * 1.15
			_prev_pinch_dist = cur_dist
			_prev_pinch_angle = cur_ang
		return

	# ===== Mac Mouse & Trackpad Controls =====
	if event is InputEventMagnifyGesture:
		var mg: InputEventMagnifyGesture = event
		_target_dist = clampf(_target_dist / maxf(0.5, mg.factor), 12.0, 96.0)
		return

	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			zoom_step(-4.2)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			zoom_step(4.2)
		elif mb.button_index == MOUSE_BUTTON_RIGHT or mb.button_index == MOUSE_BUTTON_MIDDLE:
			_mouse_orbiting = mb.pressed
		elif mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_drag_origin_screen = mb.position
				if Input.is_key_pressed(KEY_SHIFT):
					_mouse_orbiting = true
				elif build_drag_enabled:
					var tile := _raycast_tile(mb.position)
					if tile.x >= 0:
						_is_build_dragging = true
						_last_drag_tile = tile
						tile_drag_start.emit(tile)
				else:
					_mouse_panning = true
			else:
				if _is_build_dragging:
					var end_tile := _raycast_tile(mb.position)
					tile_drag_end.emit(end_tile if end_tile.x >= 0 else _last_drag_tile)
					_is_build_dragging = false
				elif _mouse_panning and mb.position.distance_to(_drag_origin_screen) < 9.0:
					var click_tile := _raycast_tile(mb.position)
					if click_tile.x >= 0:
						tile_clicked.emit(click_tile)
				_mouse_panning = false
				_mouse_orbiting = false

	elif event is InputEventMouseMotion:
		var mm: InputEventMouseMotion = event
		if _mouse_orbiting:
			_target_yaw -= mm.relative.x * 0.0075
			_target_pitch = clampf(_target_pitch + mm.relative.y * 0.0065, 0.22, 1.32)
		elif _is_build_dragging:
			var dtile := _raycast_tile(mm.position)
			if dtile.x >= 0 and dtile != _last_drag_tile:
				_last_drag_tile = dtile
				tile_drag_move.emit(dtile)
		elif _mouse_panning:
			_pan_by_screen_delta(mm.relative)
		else:
			var htile := _raycast_tile(mm.position)
			if htile.x >= 0:
				tile_hovered.emit(htile)

func _pan_by_screen_delta(rel: Vector2) -> void:
	var scale: float = _target_dist * 0.0018
	var fwd := Vector3(-sin(yaw), 0.0, -cos(yaw))
	var right := Vector3(cos(yaw), 0.0, -sin(yaw))
	_target_goal -= (right * rel.x - fwd * rel.y) * scale
	_clamp_target()

func _raycast_tile(screen_pos: Vector2) -> Vector2i:
	if camera == null or world == null:
		return Vector2i(-1, -1)
	var from_p: Vector3 = camera.project_ray_origin(screen_pos)
	var dir: Vector3 = camera.project_ray_normal(screen_pos)
	var space := get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(from_p, from_p + dir * 280.0)
	var hit: Dictionary = space.intersect_ray(query)
	if not hit.is_empty():
		return world.world_to_grid(hit["position"])
	# Fallback horizontal plane intersection at y = 0.6
	if absf(dir.y) > 0.001:
		var t: float = (0.6 - from_p.y) / dir.y
		if t > 0.0:
			return world.world_to_grid(from_p + dir * t)
	return Vector2i(-1, -1)

```


## FILE: `scripts/world/world_builder_3d.gd`

```gdscript
class_name WorldBuilder3D
extends Node3D

const TILE_SIZE: float = 4.0
const TERRAIN_SUBDIV: int = 6 # 168x168 = 56,448 sculpted 3D triangles!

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
var popup_root: Node3D
var weather_root: Node3D
var _weather_rain: GPUParticles3D
var _weather_snow: GPUParticles3D

var _height_cache: PackedFloat32Array = PackedFloat32Array()
var _crag_noise := FastNoiseLite.new()
var _grid_w: int = 28
var _grid_h: int = 28
var _animated_rotors: Array[Node3D] = []
var _night_factor: float = 0.0
var _popups: Array[Dictionary] = []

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
	popup_root = Node3D.new(); popup_root.name = "PopupLayer"; add_child(popup_root)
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
	mat_terrain.set_shader_parameter("grass_roughness", tex_grass_rough)
	mat_terrain.set_shader_parameter("cliff_albedo", tex_cliff_albedo)
	mat_terrain.set_shader_parameter("cliff_normal", tex_cliff_normal)
	mat_terrain.set_shader_parameter("cliff_roughness", tex_cliff_rough)
	mat_terrain.set_shader_parameter("valley_albedo", tex_valley_albedo)
	mat_terrain.set_shader_parameter("valley_normal", tex_valley_normal)

	# 2. Animated 6-Octave Gerstner Water Material
	mat_water = ShaderMaterial.new()
	mat_water.shader = load("res://shaders/water_ocean.gdshader")

	# 3. Wind-Swaying Broadleaf Oak, Deep Alpine Spruce Conifer & Velvety Meadow Grass
	mat_leaves = ShaderMaterial.new()
	mat_leaves.shader = load("res://shaders/foliage_sway.gdshader")
	mat_leaves.set_shader_parameter("albedo_tex", tex_leaves_rgba)
	mat_leaves.set_shader_parameter("tint_color", Vector3(0.92, 0.98, 0.86))
	mat_leaves.set_shader_parameter("wind_strength", 0.11)
	mat_leaves.set_shader_parameter("wind_speed", 1.65)
	mat_leaves.set_shader_parameter("alpha_scissor", 0.34)
	mat_leaves.set_shader_parameter("root_ao", 0.62)
	mat_leaves.set_shader_parameter("backlight_strength", 0.38)

	mat_conifer = ShaderMaterial.new()
	mat_conifer.shader = load("res://shaders/foliage_sway.gdshader")
	mat_conifer.set_shader_parameter("albedo_tex", tex_conifer_rgba)
	mat_conifer.set_shader_parameter("tint_color", Vector3(0.46, 0.58, 0.42))
	mat_conifer.set_shader_parameter("wind_strength", 0.07)
	mat_conifer.set_shader_parameter("wind_speed", 1.35)
	mat_conifer.set_shader_parameter("alpha_scissor", 0.36)
	mat_conifer.set_shader_parameter("root_ao", 0.46)
	mat_conifer.set_shader_parameter("backlight_strength", 0.14)

	mat_grass_tuft = ShaderMaterial.new()
	mat_grass_tuft.shader = load("res://shaders/foliage_sway.gdshader")
	mat_grass_tuft.set_shader_parameter("albedo_tex", tex_grass_tuft_rgba)
	mat_grass_tuft.set_shader_parameter("tint_color", Vector3(0.94, 0.98, 0.88))
	mat_grass_tuft.set_shader_parameter("wind_strength", 0.075)
	mat_grass_tuft.set_shader_parameter("wind_speed", 2.1)
	mat_grass_tuft.set_shader_parameter("alpha_scissor", 0.28)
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
	engine.structures_changed.connect(rebuild_structures)
	engine.infra_changed.connect(rebuild_infra)
	engine.revenue_popup.connect(spawn_revenue_popup)
	engine.weather_changed.connect(set_weather)
	rebuild_all()

func set_night_factor(f: float) -> void:
	_night_factor = clampf(f, 0.0, 1.0)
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

	var body := StaticBody3D.new(); body.name = "TerrainCollider"
	var col := CollisionShape3D.new(); col.shape = terrain_mesh.create_trimesh_shape()
	body.add_child(col); terrain_root.add_child(body)

	_build_distant_horizon_ring(half_w + 18.0)

	var ocean_plane := PlaneMesh.new()
	ocean_plane.size = Vector2(total_w * 2.8, total_h * 2.8)
	ocean_plane.subdivide_width = 96; ocean_plane.subdivide_depth = 96
	var ocean_mi := MeshInstance3D.new()
	ocean_mi.name = "OceanWater"; ocean_mi.mesh = ocean_plane
	ocean_mi.position = Vector3(0.0, 0.06, 0.0)
	ocean_mi.material_override = mat_water
	ocean_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	terrain_root.add_child(ocean_mi)

func _build_distant_horizon_ring(inner_r: float) -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs: int = 84; var outer_r: float = inner_r + 78.0
	for i in range(segs):
		var a0: float = float(i) / float(segs) * TAU
		var a1: float = float(i + 1) / float(segs) * TAU
		var p0 := Vector3(cos(a0) * inner_r, -1.6, sin(a0) * inner_r)
		var p1 := Vector3(cos(a1) * inner_r, -1.6, sin(a1) * inner_r)
		var h0: float = 5.5 + 7.5 * absf(sin(a0 * 3.0 + 0.6)) + 3.8 * cos(a0 * 7.0)
		var h1: float = 5.5 + 7.5 * absf(sin(a1 * 3.0 + 0.6)) + 3.8 * cos(a1 * 7.0)
		var q0 := Vector3(cos(a0) * outer_r, h0, sin(a0) * outer_r)
		var q1 := Vector3(cos(a1) * outer_r, h1, sin(a1) * outer_r)
		st.set_uv(Vector2(float(i), 0.0)); st.add_vertex(p0)
		st.set_uv(Vector2(float(i + 1), 0.0)); st.add_vertex(p1)
		st.set_uv(Vector2(float(i), 1.0)); st.add_vertex(q0)
		st.set_uv(Vector2(float(i + 1), 0.0)); st.add_vertex(p1)
		st.set_uv(Vector2(float(i + 1), 1.0)); st.add_vertex(q1)
		st.set_uv(Vector2(float(i), 1.0)); st.add_vertex(q0)
	st.generate_normals(); st.generate_tangents()
	var mi := MeshInstance3D.new(); mi.mesh = st.commit(); mi.material_override = mat_terrain
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	terrain_root.add_child(mi)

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

func _build_nature_multimeshes() -> void:
	_clear_children(nature_root)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(engine.state["config"]["seed"]) + 777

	var oak_transforms: Array[Transform3D] = []
	var oak_colors: Array[Color] = []
	var pine_transforms: Array[Transform3D] = []
	var pine_colors: Array[Color] = []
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

			# Mixed European Broadleaf Oak + Alpine Spruce Conifer Forests!
			var tree_count: int = 8 if terr == "forest" else (3 if terr == "hill" else (1 if (terr == "grass" and rng.randf() < 0.25) else 0))
			if t["rail_owner"] != "" or t["road_owner"] != "":
				tree_count = 0
			for _i in range(tree_count):
				var tx: float = cx + rng.randf_range(-1.75, 1.75)
				var tz: float = cz + rng.randf_range(-1.75, 1.75)
				if _is_blocked_by_infra(tx, tz, 3.05):
					continue
				var wy: float = sample_height(tx, tz)
				if wy < 0.38 or wy > 3.9:
					continue
				var sc: float = rng.randf_range(0.76, 1.45)
				var xf := Transform3D(Basis.from_euler(Vector3(rng.randf_range(-0.05, 0.05), rng.randf_range(0.0, TAU), rng.randf_range(-0.05, 0.05))).scaled(Vector3(sc, sc * rng.randf_range(0.88, 1.22), sc)), Vector3(tx, wy - 0.08, tz))
				# Higher elevation hills & northern groves favor Swiss Alpine Spruce Pines!
				var is_pine: bool = (wy > 1.55 and rng.randf() < 0.72) or (terr == "forest" and rng.randf() < 0.38)
				if is_pine:
					pine_transforms.append(xf)
					pine_colors.append(Color(rng.randf_range(0.78, 1.02), rng.randf_range(0.86, 1.08), rng.randf_range(0.80, 0.98)))
				else:
					oak_transforms.append(xf)
					var hue_pick: float = rng.randf()
					if hue_pick < 0.65:
						oak_colors.append(Color(rng.randf_range(0.76, 1.02), rng.randf_range(0.86, 1.08), rng.randf_range(0.70, 0.88)))
					elif hue_pick < 0.88:
						oak_colors.append(Color(0.68, 0.86, 0.58))
					else:
						oak_colors.append(Color(1.02, 0.84, 0.46))

			# Velvety Fine Alpine Meadow Grass Carpet (36,000+ low natural tufts!)
			var tuft_count: int = 44 if (terr == "grass" or terr == "forest") else (28 if terr == "hill" else 0)
			if t["rail_owner"] != "" or t["road_owner"] != "":
				tuft_count = 14
			for _g in range(tuft_count):
				var gx: float = cx + rng.randf_range(-1.98, 1.98)
				var gz: float = cz + rng.randf_range(-1.98, 1.98)
				if _is_blocked_by_infra(gx, gz, 1.48):
					continue
				var gy: float = sample_height(gx, gz)
				if gy < 0.42 or gy > 3.1:
					continue
				var gs: float = rng.randf_range(0.68, 1.18)
				var gxf := Transform3D(Basis.from_euler(Vector3(0.0, rng.randf_range(0.0, TAU), 0.0)).scaled(Vector3(gs, gs * rng.randf_range(0.75, 1.15), gs)), Vector3(gx, gy - 0.05, gz))
				grass_transforms.append(gxf)
				grass_colors.append(Color(rng.randf_range(0.80, 1.04), rng.randf_range(0.86, 1.08), rng.randf_range(0.72, 0.92)))

			# Angular Craggy Dolomite Cliff Outcrops & Boulders
			if terr == "mountain" or (terr == "hill" and rng.randf() < 0.45):
				for _r in range(3):
					var rx: float = cx + rng.randf_range(-1.6, 1.6)
					var rz: float = cz + rng.randf_range(-1.6, 1.6)
					if _is_blocked_by_infra(rx, rz, 2.5):
						continue
					var ry: float = sample_height(rx, rz)
					var rs: float = rng.randf_range(0.42, 1.05)
					rock_transforms.append(Transform3D(Basis.from_euler(Vector3(rng.randf_range(-0.3, 0.3), rng.randf_range(0.0, TAU), rng.randf_range(-0.3, 0.3))).scaled(Vector3(rs * 1.45, rs * 0.72, rs * 1.1)), Vector3(rx, ry - 0.16, rz)))

	# Shared Textured-Bark Tree Trunks (for both Oaks & Pines!)
	var all_trunks: Array[Transform3D] = []
	for xf in oak_transforms: all_trunks.append(xf)
	for xf in pine_transforms: all_trunks.append(xf)

	if not all_trunks.is_empty():
		var trunk_mesh := CylinderMesh.new()
		trunk_mesh.top_radius = 0.065; trunk_mesh.bottom_radius = 0.165; trunk_mesh.height = 1.42; trunk_mesh.radial_segments = 10
		var mm_trunk := MultiMesh.new()
		mm_trunk.transform_format = MultiMesh.TRANSFORM_3D; mm_trunk.mesh = trunk_mesh; mm_trunk.instance_count = all_trunks.size()
		for i in range(all_trunks.size()):
			var txf: Transform3D = all_trunks[i]
			txf.origin += Vector3(0.0, 0.62 * txf.basis.get_scale().y, 0.0)
			mm_trunk.set_instance_transform(i, txf)
		var mmi_trunk := MultiMeshInstance3D.new(); mmi_trunk.multimesh = mm_trunk; mmi_trunk.material_override = mat_bark
		nature_root.add_child(mmi_trunk)

	if not oak_transforms.is_empty():
		var mm_oak := MultiMesh.new()
		mm_oak.transform_format = MultiMesh.TRANSFORM_3D; mm_oak.use_colors = true
		mm_oak.mesh = _make_volumetric_oak_crown_mesh(); mm_oak.instance_count = oak_transforms.size()
		for i in range(oak_transforms.size()):
			mm_oak.set_instance_transform(i, oak_transforms[i]); mm_oak.set_instance_color(i, oak_colors[i])
		var mmi_oak := MultiMeshInstance3D.new(); mmi_oak.multimesh = mm_oak; mmi_oak.material_override = mat_leaves
		nature_root.add_child(mmi_oak)

	if not pine_transforms.is_empty():
		var mm_pine := MultiMesh.new()
		mm_pine.transform_format = MultiMesh.TRANSFORM_3D; mm_pine.use_colors = true
		mm_pine.mesh = _make_alpine_conifer_mesh(); mm_pine.instance_count = pine_transforms.size()
		for i in range(pine_transforms.size()):
			mm_pine.set_instance_transform(i, pine_transforms[i]); mm_pine.set_instance_color(i, pine_colors[i])
		var mmi_pine := MultiMeshInstance3D.new(); mmi_pine.multimesh = mm_pine; mmi_pine.material_override = mat_conifer
		nature_root.add_child(mmi_pine)

	if not grass_transforms.is_empty():
		var mm_grass := MultiMesh.new()
		mm_grass.transform_format = MultiMesh.TRANSFORM_3D; mm_grass.use_colors = true
		mm_grass.mesh = _make_bowed_meadow_tuft_mesh(0.56, 0.30); mm_grass.instance_count = grass_transforms.size()
		for i in range(grass_transforms.size()):
			mm_grass.set_instance_transform(i, grass_transforms[i]); mm_grass.set_instance_color(i, grass_colors[i])
		var mmi_grass := MultiMeshInstance3D.new(); mmi_grass.multimesh = mm_grass; mmi_grass.material_override = mat_grass_tuft
		mmi_grass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		nature_root.add_child(mmi_grass)

	if not rock_transforms.is_empty():
		var rock_mat := StandardMaterial3D.new()
		rock_mat.albedo_texture = tex_cliff_albedo; rock_mat.albedo_color = Color("#726c65")
		rock_mat.normal_enabled = true; rock_mat.normal_texture = tex_cliff_normal; rock_mat.normal_scale = 1.5
		rock_mat.roughness_texture = tex_cliff_rough; rock_mat.roughness = 0.90
		rock_mat.uv1_triplanar = true; rock_mat.uv1_scale = Vector3(0.55, 0.55, 0.55)
		var mm_rock := MultiMesh.new()
		mm_rock.transform_format = MultiMesh.TRANSFORM_3D; mm_rock.mesh = _make_craggy_rock_mesh(); mm_rock.instance_count = rock_transforms.size()
		for i in range(rock_transforms.size()):
			mm_rock.set_instance_transform(i, rock_transforms[i])
		var mmi_rock := MultiMeshInstance3D.new(); mmi_rock.multimesh = mm_rock; mmi_rock.material_override = rock_mat
		nature_root.add_child(mmi_rock)

# ===== 3. High-Precision Global Cities, Architectural PBR Industries & 5 Station Types =====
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

func _add_label(parent: Node3D, text: String, pos: Vector3, col: Color = Color.WHITE, font_sz: int = 38) -> Label3D:
	var lbl := Label3D.new()
	lbl.text = text; lbl.position = pos
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED; lbl.no_depth_test = false
	lbl.font_size = font_sz; lbl.pixel_size = 0.0080
	lbl.visibility_range_begin = 9.5; lbl.visibility_range_begin_margin = 3.0
	lbl.visibility_range_end = 85.0; lbl.visibility_range_end_margin = 10.0
	lbl.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	lbl.modulate = col; lbl.outline_size = 9; lbl.outline_modulate = Color(0.03, 0.06, 0.12, 0.92)
	parent.add_child(lbl); return lbl

func _spawn_global_city(town: Dictionary) -> void:
	var root := Node3D.new()
	var base: Vector3 = grid_to_world(float(town["x"]), float(town["y"]))
	root.position = base; structures_root.add_child(root)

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

	var pop_str: String = "%.1fK" % (float(pop) / 1000.0)
	_add_label(root, "%s  ·  %s" % [town["name"], pop_str], Vector3(0.0, 7.6, 0.0), Color("#f8fafc"), 42)

func _spawn_industry(ind: Dictionary) -> void:
	var root := Node3D.new()
	var base: Vector3 = grid_to_world(float(ind["x"]), float(ind["y"]))
	root.position = base; structures_root.add_child(root)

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

	var lv: int = int(ind["level"])
	var own_pct: int = int(ind["owner_shares"].get("player", 0))
	var tag: String = "%s (Lv.%d)" % [def["name"], lv]
	if own_pct > 0:
		tag += " · %d%%" % own_pct
	_add_label(root, tag, Vector3(0.0, 3.8, 0.0), Color("#fde68a") if own_pct > 0 else Color("#e2e8f0"), 34)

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

func _spawn_station(st: Dictionary) -> void:
	var root := Node3D.new()
	var base: Vector3 = grid_to_world(float(st["x"]), float(st["y"]))
	base.y = maxf(0.42, base.y)
	root.position = base; structures_root.add_child(root)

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
			_add_box(root, Vector3(TILE_SIZE * 0.95, 0.30, 0.94), Vector3(0.0, 0.28, -1.26), mat_concrete)
			_add_box(root, Vector3(TILE_SIZE * 0.95, 0.30, 0.94), Vector3(0.0, 0.28, 1.26), mat_concrete)
			_add_box(root, Vector3(TILE_SIZE * 0.95, 0.03, 0.08), Vector3(0.0, 0.435, -0.84), safety_mat)
			_add_box(root, Vector3(TILE_SIZE * 0.95, 0.03, 0.08), Vector3(0.0, 0.435, 0.84), safety_mat)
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

	_add_label(root, st["name"], Vector3(0.0, 3.1, 0.0), team_col.lightened(0.45), 32)

# ===== 4. Smooth Curved Spline Rails, GPU 3D Sleepers, Overhead Contact Wire & Warren-Truss Bridges =====
func rebuild_infra() -> void:
	if engine == null or engine.state.is_empty():
		return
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
	var is_elec: bool = (not is_hyper and int(engine.state["era"]) >= 2)
	var step_m: float = 0.72
	var samples: int = maxi(5, int(ceil(total_len / step_m)))

	var st_bed := SurfaceTool.new(); st_bed.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_rails := SurfaceTool.new(); st_rails.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_wire := SurfaceTool.new(); st_wire.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sleeper_xfs: Array[Transform3D] = []

	var half_bed: float = 0.88
	var rail_gauge: float = 0.34
	var rail_half_w: float = 0.056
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

		if i > 0:
			var v0: float = float(i - 1) * 0.52
			var v1: float = float(i) * 0.52
			var b00: Vector3 = prev_pos - prev_right * half_bed + Vector3(0.0, 0.16, 0.0)
			var b10: Vector3 = prev_pos + prev_right * half_bed + Vector3(0.0, 0.16, 0.0)
			var b01: Vector3 = p - right * half_bed + Vector3(0.0, 0.16, 0.0)
			var b11: Vector3 = p + right * half_bed + Vector3(0.0, 0.16, 0.0)
			_emit_quad(st_bed, b00, b10, b11, b01, Vector3.UP, v0, v1)

			var sk_l0: Vector3 = prev_pos - prev_right * (half_bed + 0.82) + Vector3(0.0, -1.65, 0.0)
			var sk_l1: Vector3 = p - right * (half_bed + 0.82) + Vector3(0.0, -1.65, 0.0)
			_emit_quad(st_bed, sk_l0, b00, b01, sk_l1, -right, v0, v1)
			var sk_r0: Vector3 = prev_pos + prev_right * (half_bed + 0.82) + Vector3(0.0, -1.65, 0.0)
			var sk_r1: Vector3 = p + right * (half_bed + 0.82) + Vector3(0.0, -1.65, 0.0)
			_emit_quad(st_bed, b10, sk_r0, sk_r1, b11, right, v0, v1)

			# Twin Raised Gleaming Metallic Steel Rails (Top + Side Web Profiles!)
			for side in [-rail_gauge, rail_gauge]:
				var r00: Vector3 = prev_pos + prev_right * (side - rail_half_w) + Vector3(0.0, rail_y, 0.0)
				var r10: Vector3 = prev_pos + prev_right * (side + rail_half_w) + Vector3(0.0, rail_y, 0.0)
				var r01: Vector3 = p + right * (side - rail_half_w) + Vector3(0.0, rail_y, 0.0)
				var r11: Vector3 = p + right * (side + rail_half_w) + Vector3(0.0, rail_y, 0.0)
				_emit_quad(st_rails, r00, r10, r11, r01, Vector3.UP, v0, v1)

			# Continuous Overhead Copper Catenary Contact Wire (at y = +2.24m)!
			if is_elec:
				var w00: Vector3 = prev_pos - prev_right * 0.018 + Vector3(0.0, 2.24, 0.0)
				var w10: Vector3 = prev_pos + prev_right * 0.018 + Vector3(0.0, 2.24, 0.0)
				var w01: Vector3 = p - right * 0.018 + Vector3(0.0, 2.24, 0.0)
				var w11: Vector3 = p + right * 0.018 + Vector3(0.0, 2.24, 0.0)
				_emit_quad(st_wire, w00, w10, w11, w01, Vector3.UP, v0, v1)

		# GPU MultiMesh 3D Raised Concrete Cross-Ties (Sleepers) every 0.72m!
		if not is_hyper:
			var up_v: Vector3 = right.cross(fwd).normalized()
			var tie_basis := Basis(right, up_v, fwd)
			sleeper_xfs.append(Transform3D(tie_basis, p + Vector3(0.0, 0.19, 0.0)))

		# Plumb Vertical Overhead Electrification Catenary Gantry Masts with Insulator Dropper!
		if is_elec and i > 2 and i < samples - 2 and i % 10 == 0:
			var fwd_flat := Vector3(fwd.x, 0.0, fwd.z)
			if fwd_flat.length_squared() > 0.001:
				var mast := Node3D.new()
				infra_root.add_child(mast)
				mast.look_at_from_position(p, p + fwd_flat.normalized(), Vector3.UP)
				_add_box(mast, Vector3(0.085, 2.95, 0.085), Vector3(1.66, 1.02, 0.0), mat_steel_dark)
				_add_box(mast, Vector3(2.00, 0.055, 0.055), Vector3(0.72, 2.44, 0.0), mat_steel_dark)
				_add_box(mast, Vector3(0.04, 0.22, 0.04), Vector3(0.0, 2.34, 0.0), mat_bridge_steel) # Insulator dropper to wire

		prev_pos = p
		prev_right = right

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
		_add_box(b_node, Vector3(2.45, 0.30, TILE_SIZE * 1.06), Vector3(0.0, -0.15, 0.0), mat_concrete)
		_add_cyl(b_node, 0.38, 0.56, 3.1, Vector3(0.0, -1.65, 0.0), mat_concrete, 12)
		_add_box(b_node, Vector3(1.15, 0.42, 0.72), Vector3(0.0, -0.45, 0.0), mat_concrete) # Pier capital
		for sx in [-1.14, 1.14]:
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
		for tz in [-1.2, 0.0, 1.2]:
			_add_box(b_node, Vector3(2.38, 0.11, 0.12), Vector3(0.0, 1.32, tz), mat_bridge_steel)

	if is_tunnel:
		var t_node := Node3D.new(); t_node.rotation.y = _dominant_axis_rot(conns); root.add_child(t_node)
		_add_box(t_node, Vector3(2.35, 1.75, 0.58), Vector3(0.0, 0.82, -1.78), mat_concrete)
		_add_box(t_node, Vector3(2.35, 1.75, 0.58), Vector3(0.0, 0.82, 1.78), mat_concrete)

	if is_damaged:
		_add_box(root, Vector3(0.45, 0.45, 0.45), Vector3(0.0, 0.95, 0.0), mat_hazard)
		_add_label(root, "⚠ DAMAGED ($12K)", Vector3(0.0, 1.85, 0.0), Color("#f87171"), 32)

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
	_clear_children(preview_root)

func show_path_preview(prev: Dictionary, waypoints: Array = []) -> void:
	clear_preview()
	var valid: bool = bool(prev.get("valid", false))
	var col: Color = Color(0.15, 0.92, 0.62, 0.68) if valid else Color(0.95, 0.28, 0.28, 0.68)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col; mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.emission_enabled = true; mat.emission = col; mat.emission_energy_multiplier = 1.35
	var bridge_mat := StandardMaterial3D.new()
	bridge_mat.albedo_color = Color(0.22, 0.78, 1.0, 0.78); bridge_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bridge_mat.emission_enabled = true; bridge_mat.emission = Color("#38bdf8"); bridge_mat.emission_energy_multiplier = 1.6
	var bridge_set: Dictionary = {}
	for bp in prev.get("bridges", []):
		bridge_set[bp] = true
	for p in prev.get("tiles", []):
		var wpos: Vector3 = grid_to_world(float(p.x), float(p.y))
		wpos.y = maxf(0.55, wpos.y) + 0.32
		_add_box(preview_root, Vector3(TILE_SIZE * 0.56, 0.20, TILE_SIZE * 0.56), wpos, bridge_mat if bridge_set.has(p) else mat)

	# Glowing 3D Origin [A], Waypoint [WP1..N], and Destination [B] Beacon Pins!
	for idx in range(waypoints.size()):
		var wp: Vector2i = waypoints[idx]
		var bpos: Vector3 = grid_to_world(float(wp.x), float(wp.y))
		bpos.y = maxf(0.55, bpos.y)
		var is_start: bool = (idx == 0)
		var is_end: bool = (idx == waypoints.size() - 1 and waypoints.size() >= 2)
		var pin_col: Color = Color("#10b981") if is_start else (Color("#38bdf8") if is_end else Color("#f59e0b"))
		var tag: String = "A · START" if is_start else ("B · END" if is_end else "WP %d" % idx)
		var pmat := StandardMaterial3D.new()
		pmat.albedo_color = pin_col; pmat.emission_enabled = true; pmat.emission = pin_col; pmat.emission_energy_multiplier = 2.2
		_add_cyl(preview_root, 0.14, 0.14, 2.35, bpos + Vector3(0.0, 1.20, 0.0), pmat, 12)
		_add_cyl(preview_root, 0.75, 0.75, 0.10, bpos + Vector3(0.0, 0.35, 0.0), pmat, 18)
		var lbl := _add_label(preview_root, tag, bpos + Vector3(0.0, 2.75, 0.0), pin_col.lightened(0.35), 40)
		lbl.visibility_range_begin = 0.0
		lbl.visibility_range_begin_margin = 0.0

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
	ring_mat.albedo_color = Color(col.r, col.g, col.b, 0.22); ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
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

```


## FILE: `scripts/vehicles/vehicle_manager_3d.gd`

```gdscript
class_name VehicleManager3D
extends Node3D

# Next-Gen Photorealistic 3D Vehicle Renderer (Godot 4.3 Forward+ Vulkan / Metal)
# - Baked PBR Micro-Surface Textures: Brushed Aerospace Paneling (veh_metal_*),
#   Riveted Cast Iron (veh_rivet_iron_*), Lit Coach Cabin Interiors (veh_coach_interior_tex),
#   Corrugated ISO Containers (industrial_metal_*), Wispy Billboard Steam (smoke_puff_rgba)
# - Modern PBR Shading: Dual-Layer Automotive Clearcoat (clearcoat = 1.0), Anisotropic
#   Brushed Chrome (anisotropy = 0.78), Optical Mirror Side-Mirrors (roughness = 0.015),
#   Semi-Transparent Reflective Windshields revealing 3D Illuminated Interiors inside!
# - Working Dynamic Lights & Live Mechanical Animation: Direction-Aware Volumetric SpotLight3D
#   Headlight Beams, Ruby LED Taillights, Flickering Steam Firebox OmniLight3D, Pantograph
#   25kV Contact Sparks, Flashing Amber Beacons & Aviation Strobes, Spinning Axles,
#   Reciprocating Steam Piston Rods, and Spinning Turbofan Blades!

var engine: TycoonEngine
var world: WorldBuilder3D

var _route_curves: Dictionary = {}
var _fleet_nodes: Dictionary = {}
var _last_infra_ver: int = -1
var _hidden_route_id: String = ""
var _anim_time: float = 0.0

# Shared Preloaded Vehicle PBR Textures
var _tex_metal_alb: Texture2D
var _tex_metal_nrm: Texture2D
var _tex_metal_rgh: Texture2D
var _tex_rivet_alb: Texture2D
var _tex_rivet_nrm: Texture2D
var _tex_rivet_rgh: Texture2D
var _tex_interior: Texture2D
var _tex_corrug_alb: Texture2D
var _tex_corrug_nrm: Texture2D
var _tex_smoke: Texture2D

func _ready() -> void:
	_tex_metal_alb = load("res://assets/textures/veh_metal_albedo.png")
	_tex_metal_nrm = load("res://assets/textures/veh_metal_normal.png")
	_tex_metal_rgh = load("res://assets/textures/veh_metal_roughness.png")
	_tex_rivet_alb = load("res://assets/textures/veh_rivet_iron_albedo.png")
	_tex_rivet_nrm = load("res://assets/textures/veh_rivet_iron_normal.png")
	_tex_rivet_rgh = load("res://assets/textures/veh_rivet_iron_roughness.png")
	_tex_interior = load("res://assets/textures/veh_coach_interior_tex.png")
	_tex_corrug_alb = load("res://assets/textures/industrial_metal_albedo.png")
	_tex_corrug_nrm = load("res://assets/textures/industrial_metal_normal.png")
	_tex_smoke = load("res://assets/textures/smoke_puff_rgba.png")

func bind(eng: TycoonEngine, wb: WorldBuilder3D) -> void:
	engine = eng
	world = wb
	engine.world_rebuilt.connect(_on_world_reset)
	engine.infra_changed.connect(_rebuild_curves)

func set_hidden_route_vehicles(route_id: String) -> void:
	_hidden_route_id = route_id
	for vid in _fleet_nodes.keys():
		var entry: Dictionary = _fleet_nodes[vid]
		if is_instance_valid(entry["root"]):
			entry["root"].visible = true

func _on_world_reset() -> void:
	_route_curves.clear()
	_last_infra_ver = -1
	for vid in _fleet_nodes.keys():
		if is_instance_valid(_fleet_nodes[vid]["root"]):
			_fleet_nodes[vid]["root"].queue_free()
	_fleet_nodes.clear()

func _rebuild_curves() -> void:
	if engine == null or world == null:
		return
	_route_curves.clear()
	for r in engine.state["routes"]:
		_route_curves[r["id"]] = _build_route_curve(r)
	_last_infra_ver = engine.infra_version

func _build_route_curve(route: Dictionary) -> Curve3D:
	var curve := Curve3D.new()
	var pts: Array = route["path"]
	var mode: String = String(route["mode"])
	var n: int = pts.size()
	if n < 2:
		return curve

	var world_pts: Array[Vector3] = []
	for i in range(n):
		var gp: Vector2 = pts[i]
		var wp: Vector3 = world.grid_to_world(gp.x, gp.y)
		if mode == "air":
			var frac: float = float(i) / float(maxi(1, n - 1))
			var climb: float = sin(frac * PI)
			wp.y = maxf(0.55, wp.y) + 0.35 + pow(climb, 0.72) * 9.8
		elif mode == "sea":
			wp.y = 0.22
		elif mode == "hyperloop":
			wp.y = world.get_track_surface_y(wp.x, wp.z) + 0.45
		else:
			wp.y = world.get_track_surface_y(wp.x, wp.z) + 0.24
		world_pts.append(wp)

	for i in range(n):
		var p: Vector3 = world_pts[i]
		var prev_p: Vector3 = world_pts[maxi(0, i - 1)]
		var next_p: Vector3 = world_pts[mini(n - 1, i + 1)]
		var tangent: Vector3 = (next_p - prev_p) * 0.24
		if i == 0 or i == n - 1:
			tangent = Vector3.ZERO
		curve.add_point(p, -tangent, tangent)
	return curve

func _make_clearcoat_metal(col: Color, riveted: bool = false, metal_amt: float = 0.72, rough: float = 0.24) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.albedo_texture = _tex_rivet_alb if riveted else _tex_metal_alb
	m.normal_enabled = true
	m.normal_texture = _tex_rivet_nrm if riveted else _tex_metal_nrm
	m.normal_scale = 0.85 if riveted else 0.45
	m.roughness_texture = _tex_rivet_rgh if riveted else _tex_metal_rgh
	m.roughness = rough
	m.metallic = metal_amt
	m.clearcoat_enabled = true
	m.clearcoat = 0.94 if not riveted else 0.48
	m.clearcoat_roughness = 0.05 if not riveted else 0.20
	m.rim_enabled = true
	m.rim = 0.28
	m.rim_tint = 0.60
	m.uv1_triplanar = true
	m.uv1_scale = Vector3(1.15, 1.15, 1.15)
	return m

func _ensure_vehicle_node(v: Dictionary) -> Dictionary:
	var vid: String = v["id"]
	if _fleet_nodes.has(vid):
		return _fleet_nodes[vid]

	var spec: Dictionary = GameData.get_vehicle_spec(v["spec_id"])
	var root := Node3D.new()
	root.name = "Veh_%s" % vid
	add_child(root)

	var cars: Array[Node3D] = []
	var axles: Array[Node3D] = []
	var piston_rods: Array[Node3D] = []
	var fans: Array[Node3D] = []
	var strobes: Array[MeshInstance3D] = []
	var sparks: Array[MeshInstance3D] = []
	var firebox_light: OmniLight3D = null
	var head_spot_fwd: SpotLight3D = null
	var head_spot_rev: SpotLight3D = null

	var car_count: int = int(spec.get("cars", 1))
	var spec_id: String = String(v["spec_id"])
	var mode: String = String(v["mode"])
	var is_steam: bool = spec_id.contains("steam")
	var is_hsr: bool = spec_id.contains("hsr") or spec_id.contains("electric") or spec_id.contains("ev")

	# ===== Next-Gen Automotive Clearcoat, Anisotropic Chrome, Mirror & Interior PBR Materials =====
	var body_mat := _make_clearcoat_metal(spec["color"], is_steam or mode == "sea", 0.74 if not is_steam else 0.80, 0.14 if not is_steam else 0.28)
	var roof_mat := _make_clearcoat_metal(spec["color"].darkened(0.16), false, 0.68, 0.24)
	var accent_mat := _make_clearcoat_metal(spec["accent"], false, 0.62, 0.18)

	var dark_mat := StandardMaterial3D.new()
	dark_mat.albedo_texture = _tex_rivet_alb
	dark_mat.albedo_color = Color("#18202c")
	dark_mat.normal_enabled = true; dark_mat.normal_texture = _tex_rivet_nrm; dark_mat.normal_scale = 1.1
	dark_mat.roughness = 0.52; dark_mat.metallic = 0.66
	dark_mat.uv1_triplanar = true; dark_mat.uv1_scale = Vector3(1.5, 1.5, 1.5)

	# Anisotropic Brushed Stainless Chrome (for Pantographs, Piston Rods, Exhausts & Wheel Rims!)
	var chrome_mat := StandardMaterial3D.new()
	chrome_mat.albedo_color = Color("#eaf2fb")
	chrome_mat.roughness = 0.10; chrome_mat.metallic = 0.96
	chrome_mat.anisotropy_enabled = true; chrome_mat.anisotropy = 0.78
	chrome_mat.clearcoat_enabled = true; chrome_mat.clearcoat = 0.85; chrome_mat.clearcoat_roughness = 0.04

	# True Optical Mirror Glass Material (Side-View Mirrors, Hyperloop Mirror Hull & Reflections!)
	var mirror_mat := StandardMaterial3D.new()
	mirror_mat.albedo_color = Color("#f4f9ff")
	mirror_mat.roughness = 0.015; mirror_mat.metallic = 1.0
	mirror_mat.clearcoat_enabled = true; mirror_mat.clearcoat = 1.0; mirror_mat.clearcoat_roughness = 0.01

	# Anisotropic Polished Brass (Steam Boiler Bands, Domes & Orient Express Trim!)
	var brass_mat := StandardMaterial3D.new()
	brass_mat.albedo_color = Color("#e3b544")
	brass_mat.roughness = 0.16; brass_mat.metallic = 0.94
	brass_mat.anisotropy_enabled = true; brass_mat.anisotropy = 0.65
	brass_mat.clearcoat_enabled = true; brass_mat.clearcoat = 0.70; brass_mat.clearcoat_roughness = 0.08

	# Semi-Transparent Mirror-Gloss Tinted Windshield Glass (REVEALS 3D ILLUMINATED INTERIOR BEHIND IT!)
	var cab_glass := StandardMaterial3D.new()
	cab_glass.albedo_color = Color(0.08, 0.17, 0.26, 0.36)
	cab_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cab_glass.roughness = 0.02; cab_glass.metallic = 0.88
	cab_glass.clearcoat_enabled = true; cab_glass.clearcoat = 1.0; cab_glass.clearcoat_roughness = 0.02

	# Clear Glossy Outer Coach Window Pane (overlaying recessed 3D-textured lit interior seats!)
	var outer_win_glass := StandardMaterial3D.new()
	outer_win_glass.albedo_color = Color(0.75, 0.88, 0.98, 0.24)
	outer_win_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	outer_win_glass.roughness = 0.02; outer_win_glass.metallic = 0.90
	outer_win_glass.clearcoat_enabled = true; outer_win_glass.clearcoat = 1.0; outer_win_glass.clearcoat_roughness = 0.015

	# Lit Warm Passenger Coach Interior Backing (velvet seats + white headrests + warm LED cove!)
	var interior_mat := StandardMaterial3D.new()
	interior_mat.albedo_texture = _tex_interior
	interior_mat.emission_enabled = true
	interior_mat.emission_texture = _tex_interior
	interior_mat.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	interior_mat.emission = Color("#ffe7c2") if is_steam else Color("#e2f4ff")
	interior_mat.emission_energy_multiplier = 1.15
	interior_mat.roughness = 0.70

	# Glowing 3D Cockpit Console / Avionics Display Material (visible THROUGH transparent windshield!)
	var dash_glow_mat := StandardMaterial3D.new()
	dash_glow_mat.albedo_color = Color("#38bdf8")
	dash_glow_mat.emission_enabled = true; dash_glow_mat.emission = Color("#38bdf8"); dash_glow_mat.emission_energy_multiplier = 2.6

	var firebox_mat := StandardMaterial3D.new()
	firebox_mat.albedo_color = Color("#ff8a2b")
	firebox_mat.emission_enabled = true; firebox_mat.emission = Color("#ff5a00"); firebox_mat.emission_energy_multiplier = 4.2

	var lamp_mat := StandardMaterial3D.new()
	lamp_mat.albedo_color = Color("#fffbeb")
	lamp_mat.emission_enabled = true; lamp_mat.emission = Color("#fff3c4"); lamp_mat.emission_energy_multiplier = 4.5

	var tail_mat := StandardMaterial3D.new()
	tail_mat.albedo_color = Color("#ef4444")
	tail_mat.emission_enabled = true; tail_mat.emission = Color("#ef4444"); tail_mat.emission_energy_multiplier = 3.4

	var amber_mat := StandardMaterial3D.new()
	amber_mat.albedo_color = Color("#fbbf24")
	amber_mat.emission_enabled = true; amber_mat.emission = Color("#f59e0b"); amber_mat.emission_energy_multiplier = 3.2

	var nav_green_mat := StandardMaterial3D.new()
	nav_green_mat.albedo_color = Color("#22c55e")
	nav_green_mat.emission_enabled = true; nav_green_mat.emission = Color("#22c55e"); nav_green_mat.emission_energy_multiplier = 3.6

	var spark_mat := StandardMaterial3D.new()
	spark_mat.albedo_color = Color("#e0f2fe")
	spark_mat.emission_enabled = true; spark_mat.emission = Color("#38bdf8"); spark_mat.emission_energy_multiplier = 5.5

	var brake_caliper_mat := StandardMaterial3D.new()
	brake_caliper_mat.albedo_color = Color("#dc2626"); brake_caliper_mat.roughness = 0.25; brake_caliper_mat.metallic = 0.55

	var seat_mat := StandardMaterial3D.new()
	seat_mat.albedo_color = Color("#1e3a5f"); seat_mat.roughness = 0.85

	for c_idx in range(car_count):
		var car := Node3D.new()
		root.add_child(car)

		if mode == "rail":
			var is_loco: bool = (c_idx == 0)
			var is_tail: bool = (c_idx == car_count - 1)
			# Precision Bogie Frames, Coil Springs, Red Brake Calipers & Spinning Chrome Axles!
			_box(car, Vector3(0.54, 0.12, 1.46), Vector3(0.0, 0.11, 0.0), dark_mat)
			for wz in [-0.52, -0.34, 0.34, 0.52]:
				var axle_piv := Node3D.new(); axle_piv.position = Vector3(0.0, 0.10, wz); car.add_child(axle_piv)
				var axle := _cyl(axle_piv, 0.105, 0.105, 0.65, Vector3.ZERO, dark_mat, 14)
				axle.rotation.z = PI * 0.5
				var hub_cap := _cyl(axle_piv, 0.056, 0.056, 0.67, Vector3.ZERO, chrome_mat, 12)
				hub_cap.rotation.z = PI * 0.5
				_box(axle_piv, Vector3(0.68, 0.022, 0.11), Vector3.ZERO, dark_mat)
				axles.append(axle_piv)
			for bz in [-0.43, 0.43]:
				_box(car, Vector3(0.60, 0.07, 0.10), Vector3(0.0, 0.14, bz), brake_caliper_mat)
			# Articulated Dark Rubber Inter-Car Gangway Bellows with Ribbed Collars!
			if not is_tail:
				_box(car, Vector3(0.46, 0.44, 0.24), Vector3(0.0, 0.44, -0.82), dark_mat)
				_box(car, Vector3(0.48, 0.46, 0.04), Vector3(0.0, 0.44, -0.82), chrome_mat)

			if is_steam and is_loco:
				# High-Precision Riveted Pacific 4-6-2 Steam Locomotive + Visible Glowing Firebox Cab!
				var boiler := _cyl(car, 0.26, 0.27, 1.18, Vector3(0.0, 0.48, 0.22), body_mat, 20)
				boiler.rotation.x = PI * 0.5
				for bz in [-0.15, 0.22, 0.58]:
					var band := _cyl(car, 0.276, 0.276, 0.042, Vector3(0.0, 0.48, bz), brass_mat, 20)
					band.rotation.x = PI * 0.5
				_cyl(car, 0.095, 0.062, 0.36, Vector3(0.0, 0.80, 0.64), dark_mat, 14) # Flared Smokestack
				_cyl(car, 0.102, 0.102, 0.04, Vector3(0.0, 0.96, 0.64), brass_mat, 14) # Brass Crown Ring
				_cyl(car, 0.11, 0.12, 0.16, Vector3(0.0, 0.78, 0.22), brass_mat, 14) # Brass Steam Dome
				_cyl(car, 0.08, 0.09, 0.13, Vector3(0.0, 0.76, -0.05), brass_mat, 14) # Sand Dome
				# Side Steam Cylinders + ANIMATED Reciprocating Chrome Piston Connecting Rods!
				for sx in [-0.33, 0.33]:
					var sc := _cyl(car, 0.085, 0.085, 0.34, Vector3(sx, 0.22, 0.52), dark_mat, 12)
					sc.rotation.x = PI * 0.5
					var rod := _box(car, Vector3(0.032, 0.042, 0.90), Vector3(sx * 1.05, 0.16, 0.06), chrome_mat)
					piston_rods.append(rod)
				# Open-Window Engineer Cab with VISIBLE 3D Interior + Flickering Molten Firebox!
				_box(car, Vector3(0.64, 0.26, 0.56), Vector3(0.0, 0.32, -0.48), body_mat) # Lower cab walls
				for cx in [-0.30, 0.30]:
					for cz in [-0.74, -0.22]:
						_box(car, Vector3(0.05, 0.36, 0.05), Vector3(cx, 0.62, cz), body_mat) # Corner posts
				_box(car, Vector3(0.70, 0.06, 0.68), Vector3(0.0, 0.81, -0.48), accent_mat) # Cab Roof
				# Real 3D Glowing Molten Firebox & Brass Backhead INSIDE the cab!
				_box(car, Vector3(0.32, 0.22, 0.14), Vector3(0.0, 0.46, -0.26), firebox_mat)
				_cyl(car, 0.04, 0.04, 0.12, Vector3(-0.14, 0.56, -0.32), brass_mat, 10)
				_box(car, Vector3(0.14, 0.20, 0.14), Vector3(0.16, 0.44, -0.56), seat_mat) # Engineer seat
				firebox_light = OmniLight3D.new()
				firebox_light.position = Vector3(0.0, 0.52, -0.44)
				firebox_light.light_color = Color("#ff7b1c")
				firebox_light.light_energy = 2.6; firebox_light.omni_range = 3.2
				car.add_child(firebox_light)
				# Cowcatcher + Polished Brass Headlamp + REAL Volumetric SpotLight3D Beam!
				var plow := _prism(car, Vector3(0.56, 0.26, 0.32), Vector3(0.0, 0.20, 0.88), accent_mat)
				plow.rotation.x = PI * 0.5
				var hl_case := _cyl(car, 0.095, 0.095, 0.10, Vector3(0.0, 0.58, 0.81), brass_mat, 12)
				hl_case.rotation.x = PI * 0.5
				var hl_lens := _cyl(car, 0.075, 0.075, 0.04, Vector3(0.0, 0.58, 0.86), lamp_mat, 12)
				hl_lens.rotation.x = PI * 0.5
				head_spot_fwd = _make_headlight_spot(car, Vector3(0.0, 0.56, 0.92), false, Color("#ffefc2"))
				_attach_steam_plume(car, Vector3(0.0, 0.98, 0.64))

			elif is_steam and c_idx == 1:
				# Riveted Coal Tender with Brass Trim + Rear Steel Ladder
				_box(car, Vector3(0.58, 0.44, 1.28), Vector3(0.0, 0.40, 0.0), body_mat)
				_box(car, Vector3(0.60, 0.06, 1.30), Vector3(0.0, 0.44, 0.0), brass_mat)
				_box(car, Vector3(0.46, 0.18, 0.94), Vector3(0.0, 0.64, 0.0), dark_mat)
				_box(car, Vector3(0.14, 0.46, 0.04), Vector3(0.16, 0.42, -0.66), chrome_mat)

			elif is_hsr:
				# Next-Gen Shinkansen N700 / TGV Bullet Express: Mirror Clearcoat, 3D Visible Interiors & Volumetric Beams!
				var h: float = 0.46
				_box(car, Vector3(0.62, h, 1.48), Vector3(0.0, 0.20 + h * 0.5, 0.0), body_mat)
				var r_crown := _cyl(car, 0.29, 0.29, 1.48, Vector3(0.0, 0.64, 0.0), roof_mat, 16)
				r_crown.rotation.x = PI * 0.5; r_crown.scale = Vector3(1.06, 1.0, 0.42)
				# Rooftop Aerodynamic HVAC Pod & High-Voltage Cable Busbar
				_box(car, Vector3(0.32, 0.08, 0.62), Vector3(0.0, 0.77, 0.0), roof_mat)
				_box(car, Vector3(0.04, 0.03, 1.46), Vector3(-0.20, 0.75, 0.0), chrome_mat)
				# Mirror-Gloss Dual Livery Stripes + Flush Door Frames + Chrome Grab Rails
				_box(car, Vector3(0.635, 0.09, 1.50), Vector3(0.0, 0.35, 0.0), accent_mat)
				_box(car, Vector3(0.632, 0.028, 1.50), Vector3(0.0, 0.42, 0.0), chrome_mat)
				for dx in [-0.315, 0.315]:
					_box(car, Vector3(0.015, 0.38, 0.16), Vector3(dx, 0.41, 0.62), dark_mat)
					_box(car, Vector3(0.022, 0.14, 0.018), Vector3(dx, 0.42, 0.53), chrome_mat)
				# 5 Individual Framed RECESSED Windows with Lit 3D-Textured Passenger Seats BEHIND Glossy Glass!
				for wi in range(5):
					var wz: float = -0.52 + float(wi) * 0.26
					_box(car, Vector3(0.630, 0.148, 0.185), Vector3(0.0, 0.53, wz), dark_mat) # Mullion frame
					_box(car, Vector3(0.636, 0.114, 0.148), Vector3(0.0, 0.53, wz), interior_mat) # Warm lit passenger cabin!
					_box(car, Vector3(0.644, 0.122, 0.156), Vector3(0.0, 0.53, wz), outer_win_glass) # Mirror-gloss outer glass!

				if is_loco:
					# Streamlined Multi-Stage Clearcoat Bullet Nose + TRANSPARENT Windshield showing 3D Cab Console INSIDE!
					var n1 := _cyl(car, 0.24, 0.31, 0.52, Vector3(0.0, 0.42, 0.96), body_mat, 16)
					n1.rotation.x = PI * 0.5; n1.scale = Vector3(1.0, 1.0, 0.82)
					var n2 := _cyl(car, 0.07, 0.24, 0.46, Vector3(0.0, 0.35, 1.38), body_mat, 16)
					n2.rotation.x = PI * 0.5; n2.scale = Vector3(0.95, 1.0, 0.68)
					# 3D Illuminated Cockpit Desk & Engineer Seat INSIDE the Nose!
					_box(car, Vector3(0.36, 0.09, 0.14), Vector3(0.0, 0.52, 0.90), dash_glow_mat)
					_box(car, Vector3(0.14, 0.18, 0.12), Vector3(0.0, 0.54, 0.76), seat_mat)
					# Mirror-Gloss Semi-Transparent Wrap Windshield Over the 3D Interior!
					var ck := _box(car, Vector3(0.47, 0.15, 0.36), Vector3(0.0, 0.56, 0.88), cab_glass)
					ck.rotation.x = 0.26
					# Aerodynamic Chrome Exterior Rear-View Mirrors on Left & Right Cab Cheeks!
					for mx in [-0.35, 0.35]:
						_box(car, Vector3(0.08, 0.025, 0.03), Vector3(mx * 0.94, 0.52, 0.82), dark_mat)
						_box(car, Vector3(0.035, 0.09, 0.06), Vector3(mx, 0.52, 0.84), body_mat)
						_box(car, Vector3(0.038, 0.075, 0.014), Vector3(mx, 0.52, 0.808), mirror_mat) # True optical mirror face!
					# Twin High-Intensity LED Headlights + Volumetric SpotLight3D Beam!
					_box(car, Vector3(0.12, 0.06, 0.06), Vector3(-0.18, 0.33, 1.48), lamp_mat)
					_box(car, Vector3(0.12, 0.06, 0.06), Vector3(0.18, 0.33, 1.48), lamp_mat)
					_box(car, Vector3(0.16, 0.035, 0.03), Vector3(0.0, 0.65, 0.78), amber_mat) # LED route matrix
					head_spot_fwd = _make_headlight_spot(car, Vector3(0.0, 0.42, 1.54), false, Color("#e8f6ff"))

				if c_idx == 1 or c_idx == 3:
					# Diamond Scissor Anisotropic Chrome Pantograph + Live 25kV Electric Contact Spark!
					_box(car, Vector3(0.32, 0.06, 0.24), Vector3(0.0, 0.78, 0.0), dark_mat)
					var arm1 := _box(car, Vector3(0.038, 0.72, 0.038), Vector3(0.0, 1.12, -0.14), chrome_mat)
					arm1.rotation.x = 0.42
					var arm2 := _box(car, Vector3(0.038, 0.72, 0.038), Vector3(0.0, 1.68, -0.14), chrome_mat)
					arm2.rotation.x = -0.42
					_box(car, Vector3(0.48, 0.035, 0.06), Vector3(0.0, 2.00, 0.0), chrome_mat)
					var spk := _box(car, Vector3(0.11, 0.11, 0.11), Vector3(0.0, 2.03, 0.0), spark_mat)
					spk.visible = false
					sparks.append(spk)

				if is_tail:
					var t1 := _cyl(car, 0.31, 0.24, 0.50, Vector3(0.0, 0.42, -0.96), body_mat, 16)
					t1.rotation.x = PI * 0.5; t1.scale = Vector3(1.0, 1.0, 0.82)
					var t2 := _cyl(car, 0.24, 0.07, 0.42, Vector3(0.0, 0.35, -1.36), body_mat, 16)
					t2.rotation.x = PI * 0.5; t2.scale = Vector3(0.95, 1.0, 0.68)
					var ck_t := _box(car, Vector3(0.45, 0.14, 0.34), Vector3(0.0, 0.56, -0.88), cab_glass)
					ck_t.rotation.x = -0.26
					_box(car, Vector3(0.12, 0.06, 0.06), Vector3(-0.18, 0.33, -1.46), tail_mat)
					_box(car, Vector3(0.12, 0.06, 0.06), Vector3(0.18, 0.33, -1.46), tail_mat)
					head_spot_rev = _make_headlight_spot(car, Vector3(0.0, 0.42, -1.52), true, Color("#e8f6ff"))

			else:
				# Classic Luxury European Parlor Coaches / Heavy Freight Diesel Locomotive
				var h: float = 0.52 if is_loco else 0.46
				_box(car, Vector3(0.62, h, 1.48), Vector3(0.0, 0.20 + h * 0.5, 0.0), body_mat if is_loco else accent_mat)
				_box(car, Vector3(0.64, 0.08, 1.50), Vector3(0.0, 0.38, 0.0), brass_mat if is_steam else (accent_mat if is_loco else body_mat))
				var cl_roof := _cyl(car, 0.28, 0.28, 1.48, Vector3(0.0, 0.68 if is_loco else 0.64, 0.0), dark_mat, 14)
				cl_roof.rotation.x = PI * 0.5; cl_roof.scale = Vector3(1.08, 1.0, 0.35)
				for wi in range(5):
					var wz: float = -0.50 + float(wi) * 0.25
					_box(car, Vector3(0.632, 0.15, 0.18), Vector3(0.0, 0.53, wz), dark_mat)
					_box(car, Vector3(0.638, 0.12, 0.15), Vector3(0.0, 0.53, wz), interior_mat)
					_box(car, Vector3(0.644, 0.128, 0.158), Vector3(0.0, 0.53, wz), outer_win_glass)
				if is_loco:
					_box(car, Vector3(0.54, 0.34, 0.42), Vector3(0.0, 0.44, 0.82), body_mat)
					_box(car, Vector3(0.46, 0.14, 0.12), Vector3(0.0, 0.62, 0.62), cab_glass)
					_box(car, Vector3(0.13, 0.09, 0.06), Vector3(-0.18, 0.40, 1.04), lamp_mat)
					_box(car, Vector3(0.13, 0.09, 0.06), Vector3(0.18, 0.40, 1.04), lamp_mat)
					var beacon := _cyl(car, 0.055, 0.055, 0.08, Vector3(0.0, 0.82, 0.50), amber_mat, 10)
					strobes.append(beacon)
					head_spot_fwd = _make_headlight_spot(car, Vector3(0.0, 0.44, 1.10), false, Color("#fff3d4"))
				if is_tail:
					_box(car, Vector3(0.11, 0.07, 0.06), Vector3(-0.18, 0.34, -0.76), tail_mat)
					_box(car, Vector3(0.11, 0.07, 0.06), Vector3(0.18, 0.34, -0.76), tail_mat)

		elif mode == "hyperloop":
			# Mirror-Chrome Aerospace Maglev Capsule + Panoramic Smoked Canopy revealing Interior Pods!
			var cap := _cyl(car, 0.30, 0.30, 1.44, Vector3(0.0, 0.36, 0.0), mirror_mat, 20)
			cap.rotation.x = PI * 0.5
			_box(car, Vector3(0.54, 0.08, 1.38), Vector3(0.0, 0.12, 0.0), dash_glow_mat) # Maglev glow rail
			_box(car, Vector3(0.46, 0.14, 1.02), Vector3(0.0, 0.44, 0.0), interior_mat) # Illuminated pod cabin
			_box(car, Vector3(0.58, 0.12, 1.12), Vector3(0.0, 0.46, 0.0), cab_glass)
			if c_idx == 0:
				head_spot_fwd = _make_headlight_spot(car, Vector3(0.0, 0.38, 0.80), false, Color("#bae6fd"))

		elif mode == "road":
			# Glossy Clearcoat Articulated Highway Semi-Truck + Chrome Side Mirrors + Exhaust Stacks + Lights!
			if c_idx == 0:
				_box(car, Vector3(0.54, 0.44, 0.78), Vector3(0.0, 0.36, 0.0), body_mat)
				_box(car, Vector3(0.48, 0.25, 0.36), Vector3(0.0, 0.28, 0.50), body_mat)
				_box(car, Vector3(0.36, 0.20, 0.04), Vector3(0.0, 0.28, 0.69), chrome_mat) # Chrome radiator grille
				_box(car, Vector3(0.44, 0.08, 0.08), Vector3(0.0, 0.40, 0.30), dash_glow_mat) # Lit interior dash
				_box(car, Vector3(0.50, 0.17, 0.07), Vector3(0.0, 0.46, 0.38), cab_glass) # Reflective windshield
				# Twin Chrome Exterior Side-View Mirrors & Vertical Chrome Exhaust Stacks!
				for mx in [-0.32, 0.32]:
					_box(car, Vector3(0.07, 0.02, 0.02), Vector3(mx * 0.90, 0.46, 0.30), chrome_mat)
					_box(car, Vector3(0.025, 0.13, 0.05), Vector3(mx, 0.46, 0.31), chrome_mat)
					_box(car, Vector3(0.028, 0.11, 0.015), Vector3(mx, 0.46, 0.28), mirror_mat)
					_cyl(car, 0.026, 0.026, 0.54, Vector3(mx * 0.88, 0.58, -0.34), chrome_mat, 10)
				# Roof Clearance Amber Marker Lights + Volumetric Headlight SpotLight3D
				var marker := _box(car, Vector3(0.34, 0.04, 0.05), Vector3(0.0, 0.61, 0.30), amber_mat)
				strobes.append(marker)
				_box(car, Vector3(0.11, 0.08, 0.05), Vector3(-0.17, 0.24, 0.69), lamp_mat)
				_box(car, Vector3(0.11, 0.08, 0.05), Vector3(0.17, 0.24, 0.69), lamp_mat)
				head_spot_fwd = _make_headlight_spot(car, Vector3(0.0, 0.30, 0.74), false, Color("#fff8e0"))
				for wz in [-0.24, 0.44]:
					var t_ax := Node3D.new(); t_ax.position = Vector3(0.0, 0.12, wz); car.add_child(t_ax)
					var w_l := _cyl(t_ax, 0.12, 0.12, 0.58, Vector3.ZERO, dark_mat, 14); w_l.rotation.z = PI * 0.5
					var hub := _cyl(t_ax, 0.06, 0.06, 0.60, Vector3.ZERO, chrome_mat, 10); hub.rotation.z = PI * 0.5
					axles.append(t_ax)
			else:
				var tr_mat := StandardMaterial3D.new()
				tr_mat.albedo_texture = _tex_corrug_alb; tr_mat.albedo_color = spec["accent"].lightened(0.18)
				tr_mat.normal_enabled = true; tr_mat.normal_texture = _tex_corrug_nrm; tr_mat.normal_scale = 1.4
				tr_mat.roughness = 0.44; tr_mat.metallic = 0.48; tr_mat.clearcoat_enabled = true; tr_mat.clearcoat = 0.55
				_box(car, Vector3(0.56, 0.58, 1.40), Vector3(0.0, 0.44, 0.0), tr_mat)
				_box(car, Vector3(0.58, 0.08, 1.42), Vector3(0.0, 0.44, 0.0), body_mat)
				_box(car, Vector3(0.12, 0.06, 0.04), Vector3(-0.20, 0.22, -0.71), tail_mat)
				_box(car, Vector3(0.12, 0.06, 0.04), Vector3(0.20, 0.22, -0.71), tail_mat)

		elif mode == "sea":
			# Riveted Steel Ocean Container Ship + Illuminated Glass Bridge Wheelhouse + Rotating Radar + Nav Lights!
			var hull_red := _make_clearcoat_metal(Color("#991b1b"), true, 0.55, 0.42)
			_box(car, Vector3(1.18, 0.20, 2.85), Vector3(0.0, 0.10, 0.0), hull_red)
			_box(car, Vector3(1.16, 0.28, 2.80), Vector3(0.0, 0.32, 0.0), body_mat)
			var bow := _prism(car, Vector3(1.14, 0.78, 0.46), Vector3(0.0, 0.26, 1.72), body_mat)
			bow.rotation.x = PI * 0.5
			_box(car, Vector3(0.86, 0.74, 0.58), Vector3(0.0, 0.80, -0.92), accent_mat)
			# Illuminated Wheelhouse Interior + Reflective Wrap Glass + Port/Starboard Nav Lights + Rotating Radar!
			_box(car, Vector3(0.76, 0.12, 0.30), Vector3(0.0, 1.02, -0.80), interior_mat)
			_box(car, Vector3(0.92, 0.15, 0.44), Vector3(0.0, 1.02, -0.76), cab_glass)
			_box(car, Vector3(0.09, 0.09, 0.09), Vector3(-0.56, 1.06, -0.76), tail_mat) # Port Red
			_box(car, Vector3(0.09, 0.09, 0.09), Vector3(0.56, 1.06, -0.76), nav_green_mat) # Starboard Green
			var rad := Node3D.new(); rad.position = Vector3(0.0, 1.32, -0.92); car.add_child(rad)
			_cyl(rad, 0.03, 0.04, 0.28, Vector3(0.0, -0.10, 0.0), chrome_mat, 8)
			_box(rad, Vector3(0.46, 0.05, 0.05), Vector3(0.0, 0.06, 0.0), chrome_mat)
			fans.append(rad)
			var cols: Array[Color] = [Color("#b91c1c"), Color("#0369a1"), Color("#d97706"), Color("#047857")]
			for ci in range(4):
				var cm := StandardMaterial3D.new()
				cm.albedo_texture = _tex_corrug_alb; cm.albedo_color = cols[ci]
				cm.normal_enabled = true; cm.normal_texture = _tex_corrug_nrm; cm.normal_scale = 1.4
				cm.roughness = 0.52; cm.metallic = 0.42
				_box(car, Vector3(0.42, 0.34, 0.84), Vector3(-0.24 + float(ci % 2) * 0.48, 0.62 + float(ci / 2) * 0.35, 0.35), cm)

		elif mode == "air":
			# Glossy Mirror-Clearcoat Wide-Body Jetliner + Spinning Turbofans + Illuminated Cockpit + Wingtip Nav Strobes!
			var fuse := _cyl(car, 0.22, 0.22, 2.52, Vector3(0.0, 0.26, 0.0), body_mat, 20)
			fuse.rotation.x = PI * 0.5
			var nose := _cyl(car, 0.05, 0.22, 0.46, Vector3(0.0, 0.24, 1.48), body_mat, 18)
			nose.rotation.x = PI * 0.5
			# Illuminated Flight Deck Avionics behind Reflective Cockpit Glass!
			_box(car, Vector3(0.24, 0.08, 0.14), Vector3(0.0, 0.32, 1.24), dash_glow_mat)
			_box(car, Vector3(0.32, 0.10, 0.24), Vector3(0.0, 0.34, 1.28), cab_glass)
			_box(car, Vector3(0.46, 0.07, 1.68), Vector3(0.0, 0.31, -0.05), interior_mat) # Cabin window strip
			# Swept Wings + Upturned Blended Winglets + Tail Fin
			_box(car, Vector3(2.74, 0.07, 0.66), Vector3(0.0, 0.22, 0.14), accent_mat)
			for wx in [-1.37, 1.37]:
				var wl := _box(car, Vector3(0.06, 0.28, 0.30), Vector3(wx, 0.34, 0.08), accent_mat)
				wl.rotation.z = -0.25 if wx < 0.0 else 0.25
			_box(car, Vector3(0.08, 0.76, 0.54), Vector3(0.0, 0.64, -1.00), accent_mat)
			_box(car, Vector3(0.94, 0.06, 0.32), Vector3(0.0, 0.30, -1.00), accent_mat)
			# Twin High-Bypass Turbofan Nacelles with Chrome Inlet Rings & SPINNING Turbine Blades!
			for ex in [-0.68, 0.68]:
				var eng := _cyl(car, 0.11, 0.10, 0.46, Vector3(ex, 0.12, 0.24), dark_mat, 14)
				eng.rotation.x = PI * 0.5
				var lip := _cyl(car, 0.114, 0.114, 0.06, Vector3(ex, 0.12, 0.46), chrome_mat, 14)
				lip.rotation.x = PI * 0.5
				var fan := Node3D.new(); fan.position = Vector3(ex, 0.12, 0.44); car.add_child(fan)
				_box(fan, Vector3(0.18, 0.025, 0.02), Vector3.ZERO, chrome_mat)
				_box(fan, Vector3(0.025, 0.18, 0.02), Vector3.ZERO, chrome_mat)
				fans.append(fan)
			# Aviation Red Port / Green Starboard Wingtip Lights + Flashing White Tail Strobe!
			_box(car, Vector3(0.11, 0.11, 0.11), Vector3(-1.38, 0.22, 0.14), tail_mat)
			_box(car, Vector3(0.11, 0.11, 0.11), Vector3(1.38, 0.22, 0.14), nav_green_mat)
			var tail_stb := _box(car, Vector3(0.10, 0.10, 0.10), Vector3(0.0, 1.04, -1.16), lamp_mat)
			strobes.append(tail_stb)

		cars.append(car)

	var entry: Dictionary = {
		"root": root,
		"cars": cars,
		"axles": axles,
		"piston_rods": piston_rods,
		"fans": fans,
		"strobes": strobes,
		"sparks": sparks,
		"firebox_light": firebox_light,
		"head_spot_fwd": head_spot_fwd,
		"head_spot_rev": head_spot_rev,
		"s_smooth": 0.0,
		"wheel_phase": 0.0,
		"spec": spec,
		"initialized": false
	}
	_fleet_nodes[vid] = entry
	return entry

func _make_headlight_spot(parent: Node3D, pos: Vector3, is_reverse: bool, col: Color) -> SpotLight3D:
	var sp := SpotLight3D.new()
	sp.position = pos
	# Local +Z is forward on our vehicle car meshes, while Godot SpotLight3D points along -Z!
	sp.rotation_degrees = Vector3(-10.0, 0.0 if is_reverse else 180.0, 0.0)
	sp.light_color = col
	sp.light_energy = 1.6
	sp.light_volumetric_fog_energy = 3.4
	sp.spot_range = 24.0
	sp.spot_angle = 28.0
	sp.spot_attenuation = 1.15
	sp.shadow_enabled = false
	parent.add_child(sp)
	return sp

func _box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = size
	mi.mesh = bm; mi.position = pos; mi.material_override = mat; parent.add_child(mi); return mi

func _prism(parent: Node3D, size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); var pm := PrismMesh.new(); pm.size = size
	mi.mesh = pm; mi.position = pos; mi.material_override = mat; parent.add_child(mi); return mi

func _cyl(parent: Node3D, r_top: float, r_bot: float, h: float, pos: Vector3, mat: Material, segs: int = 12) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); var cm := CylinderMesh.new()
	cm.top_radius = r_top; cm.bottom_radius = r_bot; cm.height = h; cm.radial_segments = segs
	mi.mesh = cm; mi.position = pos; mi.material_override = mat; parent.add_child(mi); return mi

func _attach_steam_plume(parent: Node3D, pos: Vector3) -> void:
	var p := GPUParticles3D.new()
	p.position = pos; p.amount = 26; p.lifetime = 1.85
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0.0, 1.0, -0.45); pm.spread = 18.0
	pm.initial_velocity_min = 0.85; pm.initial_velocity_max = 1.50
	pm.gravity = Vector3(0.0, 0.35, 0.0); pm.scale_min = 0.35; pm.scale_max = 1.05
	var grad := Gradient.new()
	grad.set_color(0, Color(1.0, 1.0, 1.0, 0.0))
	grad.add_point(0.18, Color(0.96, 0.97, 1.0, 0.52))
	grad.add_point(0.65, Color(0.90, 0.92, 0.96, 0.24))
	grad.set_color(1, Color(0.88, 0.90, 0.94, 0.0))
	var gtex := GradientTexture1D.new(); gtex.gradient = grad
	pm.color_ramp = gtex
	p.process_material = pm
	var qm := QuadMesh.new(); qm.size = Vector2(0.72, 0.72)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = _tex_smoke
	mat.albedo_color = Color(0.97, 0.98, 1.0, 0.88)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	qm.material = mat; p.draw_pass_1 = qm; parent.add_child(p)

func _process(delta: float) -> void:
	if engine == null or world == null or engine.state.is_empty():
		return
	_anim_time += delta
	if _route_curves.size() != engine.state["routes"].size() or _last_infra_ver != engine.infra_version:
		_rebuild_curves()

	var night_f: float = world._night_factor
	var alive_ids: Dictionary = {}
	for v in engine.state["vehicles"]:
		var vid: String = v["id"]
		alive_ids[vid] = true
		var route: Dictionary = engine._find_route(v["route_id"])
		if route.is_empty() or not _route_curves.has(route["id"]):
			continue
		var curve: Curve3D = _route_curves[route["id"]]
		var total_len: float = curve.get_baked_length()
		if total_len < 0.2:
			continue

		var entry: Dictionary = _ensure_vehicle_node(v)
		if is_instance_valid(entry["root"]):
			entry["root"].visible = (_hidden_route_id == "" or String(v["route_id"]) != _hidden_route_id)
		var pts: Array = route["path"]
		var max_idx: int = maxi(1, pts.size() - 1)
		var idx: int = int(v["path_index"])
		var dir: int = int(v["direction"])
		var next_idx: int = clampi(idx + dir, 0, max_idx)
		var p_a: Vector2 = pts[clampi(idx, 0, max_idx)]
		var p_b: Vector2 = pts[next_idx]
		var seg_d: float = maxf(0.001, p_a.distance_to(p_b))
		var cur_d: float = p_a.distance_to(Vector2(float(v["x"]), float(v["y"])))
		var frac_seg: float = clampf(cur_d / seg_d, 0.0, 1.0)
		var f_idx: float = float(idx) + float(next_idx - idx) * frac_seg
		var target_s: float = clampf((f_idx / float(max_idx)) * total_len, 0.0, total_len)

		var prev_s: float = float(entry["s_smooth"])
		if not entry["initialized"]:
			entry["s_smooth"] = target_s
			entry["initialized"] = true
		else:
			entry["s_smooth"] = lerpf(prev_s, target_s, clampf(delta * 10.0, 0.0, 1.0))

		var s_lead: float = float(entry["s_smooth"])
		var moved: float = absf(s_lead - prev_s)
		entry["wheel_phase"] = float(entry["wheel_phase"]) + moved * 7.5
		var wphase: float = float(entry["wheel_phase"])

		var cars: Array = entry["cars"]
		var spacing: float = 1.68 if (v["mode"] == "rail" or v["mode"] == "hyperloop") else 1.28

		for ci in range(cars.size()):
			var car: Node3D = cars[ci]
			var s_car: float = clampf(s_lead - float(ci) * spacing * float(dir), 0.05, total_len - 0.05)
			var pos: Vector3 = curve.sample_baked(s_car)
			var ahead_s: float = clampf(s_car + 0.45 * float(dir), 0.0, total_len)
			var behind_s: float = clampf(s_car - 0.45 * float(dir), 0.0, total_len)
			var fwd: Vector3 = (curve.sample_baked(ahead_s) - curve.sample_baked(behind_s)).normalized()
			if fwd.length_squared() < 0.001:
				fwd = Vector3.FORWARD
			if v["mode"] == "sea":
				pos.y += sin(_anim_time * 2.5 + float(ci)) * 0.06
			car.position = pos
			var target_look: Vector3 = pos - fwd
			if pos.distance_squared_to(target_look) > 0.0001:
				car.look_at(target_look, Vector3.UP)

		# ===== Animate Working Mechanical Parts & Dynamic Vehicle Lights! =====
		for ax in entry["axles"]:
			if is_instance_valid(ax):
				ax.rotation.x = wphase
		for pi in range((entry["piston_rods"] as Array).size()):
			var rod: Node3D = entry["piston_rods"][pi]
			if is_instance_valid(rod):
				var ph: float = wphase + (PI * 0.5 if pi % 2 == 1 else 0.0)
				rod.position.y = 0.16 + sin(ph) * 0.045
				rod.position.z = 0.06 + cos(ph) * 0.065
		for fn in entry["fans"]:
			if is_instance_valid(fn):
				if v["mode"] == "sea": fn.rotate_y(delta * 2.6)
				else: fn.rotate_z(delta * 24.0)
		var strobe_on: bool = fmod(_anim_time * 2.4 + float(hash(vid) % 7) * 0.2, 1.0) < 0.25
		for sb in entry["strobes"]:
			if is_instance_valid(sb):
				sb.visible = strobe_on
		var spark_on: bool = moved > 0.02 and fmod(_anim_time * 7.3 + float(hash(vid) % 11) * 0.3, 1.0) < 0.08
		for spk in entry["sparks"]:
			if is_instance_valid(spk):
				spk.visible = spark_on
		if is_instance_valid(entry["firebox_light"]):
			var fl: OmniLight3D = entry["firebox_light"]
			fl.light_energy = 2.2 + sin(_anim_time * 17.0) * 0.65 + cos(_anim_time * 29.0) * 0.40
		# Direction-aware Volumetric Headlight Beams (bright at Sunset & Night!)
		var beam_energy: float = lerpf(1.2, 6.2, night_f)
		if is_instance_valid(entry["head_spot_fwd"]):
			var sf: SpotLight3D = entry["head_spot_fwd"]
			sf.visible = (dir >= 0) or not is_instance_valid(entry["head_spot_rev"])
			sf.light_energy = beam_energy
		if is_instance_valid(entry["head_spot_rev"]):
			var sr: SpotLight3D = entry["head_spot_rev"]
			sr.visible = (dir < 0)
			sr.light_energy = beam_energy

	for vid in _fleet_nodes.keys():
		if not alive_ids.has(vid):
			if is_instance_valid(_fleet_nodes[vid]["root"]):
				_fleet_nodes[vid]["root"].queue_free()
			_fleet_nodes.erase(vid)

func get_route_curve(route_id: String) -> Curve3D:
	if _route_curves.has(route_id):
		return _route_curves[route_id]
	var r: Dictionary = engine._find_route(route_id)
	if not r.is_empty():
		var c: Curve3D = _build_route_curve(r)
		_route_curves[route_id] = c
		return c
	return Curve3D.new()

```
