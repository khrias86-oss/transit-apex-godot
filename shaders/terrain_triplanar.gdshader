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
