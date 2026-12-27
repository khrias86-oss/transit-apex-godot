shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Photorealistic 1024px PBR Texture Maps
uniform sampler2D grass_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_roughness : filter_linear_mipmap_anisotropic, repeat_enable;

uniform sampler2D cliff_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cliff_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cliff_roughness : filter_linear_mipmap_anisotropic, repeat_enable;

uniform sampler2D valley_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D valley_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;

uniform float grass_scale = 0.17;
uniform float cliff_scale = 0.16;
uniform float valley_scale = 0.048;
uniform float normal_strength = 1.45;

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

	// Triplanar blend weights (eliminates all UV stretching on vertical cliffs!)
	vec3 tri_w = pow(abs(wn), vec3(4.5));
	tri_w /= max(0.0001, tri_w.x + tri_w.y + tri_w.z);

	// 1. Multi-scale Sunlit Alpine Meadow & Wildflowers
	vec3 g_near = texture(grass_albedo, wp.xz * grass_scale).rgb;
	vec3 g_far = texture(grass_albedo, wp.xz * (grass_scale * 0.34) + vec2(0.41, 0.23)).rgb;
	vec3 grass_col = mix(g_near, g_far, 0.36) * vec3(1.06, 1.16, 0.96);
	vec3 grass_nrm = texture(grass_normal, wp.xz * grass_scale).rgb;
	float grass_rgh = texture(grass_roughness, wp.xz * grass_scale).r;

	// 2. European Patchwork Agricultural Valley Farmlands
	vec2 v_uv = mat2(vec2(0.866, -0.5), vec2(0.5, 0.866)) * (wp.xz * valley_scale);
	vec3 valley_col = texture(valley_albedo, v_uv).rgb * vec3(1.04, 1.08, 0.96);
	vec3 valley_nrm = texture(valley_normal, v_uv).rgb;
	float valley_height = smoothstep(0.36, 0.62, h) * (1.0 - smoothstep(1.25, 2.25, h));
	float patch_mask = smoothstep(0.24, 0.72, 0.5 + 0.5 * sin(wp.x * 0.082 + cos(wp.z * 0.072) * 1.45));
	float valley_w = valley_height * patch_mask * 0.76;

	vec3 base_col = mix(grass_col, valley_col, valley_w);
	vec3 base_nrm = mix(grass_nrm, valley_nrm, valley_w);
	float base_rgh = mix(grass_rgh, 0.86, valley_w);

	// 3. Natural Shoreline Gravel & Damp Beach Transition (no chalky white shoreline halo!)
	float wet_band = 1.0 - smoothstep(0.04, 0.22, h);
	float sand_w = (1.0 - smoothstep(0.18, 0.44, h)) * (1.0 - wet_band * 0.5);
	vec3 sand_col = vec3(0.54, 0.48, 0.36) * (0.90 + 0.14 * sin(wp.x * 2.8 + wp.z * 2.3));
	base_col = mix(base_col, sand_col, sand_w);
	base_col = mix(base_col, vec3(0.24, 0.23, 0.18), wet_band * 0.65);
	float seabed_w = 1.0 - smoothstep(-0.45, 0.02, h);
	base_col = mix(base_col, vec3(0.06, 0.19, 0.24), seabed_w);

	// 4. Deep Craggy Dolomite Limestone Cliff Rock with Geological Strata & Mossy Crevices!
	vec3 cliff_raw = sample_triplanar(cliff_albedo, wp, tri_w, cliff_scale);
	vec3 cliff_nrm = sample_triplanar(cliff_normal, wp, tri_w, cliff_scale);
	float cliff_rgh = sample_triplanar(cliff_roughness, wp, tri_w, cliff_scale).r;

	// Nonlinear contrast curve + sedimentary rock banding prevents washed-out white mountains
	float strata = 0.80 + 0.20 * sin(wp.y * 4.8 + wp.x * 0.32 + wp.z * 0.26);
	vec3 cliff_col = pow(max(cliff_raw, vec3(0.01)), vec3(1.55)) * vec3(0.58, 0.56, 0.52) * strata;
	// Organic alpine moss creeping onto gentler rocky shoulders
	float moss_w = smoothstep(0.58, 0.88, wn.y) * (1.0 - smoothstep(3.6, 5.2, h)) * 0.52;
	cliff_col = mix(cliff_col, grass_col * 0.85, moss_w);

	float slope = 1.0 - clamp(wn.y, 0.0, 1.0);
	float cliff_w = clamp(
		max(smoothstep(0.14, 0.34, slope) * smoothstep(0.32, 0.72, h),
		    smoothstep(3.8, 5.8, h) * 0.82),
		0.0, 1.0
	);

	vec3 final_col = mix(base_col, cliff_col, cliff_w);
	vec3 final_nrm = mix(base_nrm, cliff_nrm, cliff_w);
	float final_rgh = mix(base_rgh, cliff_rgh, cliff_w);

	// 5. Crisp Alpine Snow Dusting strictly on highest jagged Dolomite summits
	float rock_break = clamp(cliff_raw.r * 1.15 - 0.15, 0.0, 1.0);
	float snow_w = smoothstep(6.45, 7.65, h) * smoothstep(0.56, 0.88, wn.y) * smoothstep(0.28, 0.72, rock_break);
	final_col = mix(final_col, vec3(0.92, 0.95, 0.99), snow_w * 0.85);
	final_rgh = mix(final_rgh, 0.38, snow_w);

	// Subtle macro cloud-dappled landscape shading for cinematic depth
	float macro_shade = 0.90 + 0.16 * sin(wp.x * 0.055 + wp.z * 0.042);

	ALBEDO = final_col * macro_shade;
	NORMAL_MAP = final_nrm;
	NORMAL_MAP_DEPTH = normal_strength;
	ROUGHNESS = clamp(final_rgh, 0.30, 0.96);
	METALLIC = 0.02;
}
