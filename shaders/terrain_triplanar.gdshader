shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Photorealistic 1024px PBR Texture Maps (baked from studio photogrammetry-style assets)
uniform sampler2D grass_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_roughness : filter_linear_mipmap_anisotropic, repeat_enable;

uniform sampler2D cliff_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cliff_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cliff_roughness : filter_linear_mipmap_anisotropic, repeat_enable;

uniform sampler2D valley_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D valley_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;

uniform float grass_scale = 0.16;
uniform float cliff_scale = 0.15;
uniform float valley_scale = 0.045;
uniform float normal_strength = 1.25;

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

	// Triplanar blend weights (eliminates stretched cliff textures completely!)
	vec3 tri_w = pow(abs(wn), vec3(4.0));
	tri_w /= max(0.0001, tri_w.x + tri_w.y + tri_w.z);

	// 1. Multi-scale Alpine Grass & Wildflowers (macro + micro breaks any visible tiling!)
	vec3 g_near = texture(grass_albedo, wp.xz * grass_scale).rgb;
	vec3 g_far = texture(grass_albedo, wp.xz * (grass_scale * 0.37) + vec2(0.41, 0.23)).rgb;
	vec3 grass_col = mix(g_near, g_far, 0.38);
	vec3 grass_nrm = texture(grass_normal, wp.xz * grass_scale).rgb;
	float grass_rgh = texture(grass_roughness, wp.xz * grass_scale).r;

	// 2. European Patchwork Agricultural Valley Farmlands
	vec2 v_uv = mat2(vec2(0.866, -0.5), vec2(0.5, 0.866)) * (wp.xz * valley_scale);
	vec3 valley_col = texture(valley_albedo, v_uv).rgb;
	vec3 valley_nrm = texture(valley_normal, v_uv).rgb;
	float valley_height = smoothstep(0.32, 0.55, h) * (1.0 - smoothstep(0.95, 1.85, h));
	float patch_mask = smoothstep(0.28, 0.72, 0.5 + 0.5 * sin(wp.x * 0.085 + cos(wp.z * 0.075) * 1.5));
	float valley_w = valley_height * patch_mask * 0.78;

	vec3 base_col = mix(grass_col, valley_col, valley_w);
	vec3 base_nrm = mix(grass_nrm, valley_nrm, valley_w);
	float base_rgh = mix(grass_rgh, 0.88, valley_w);

	// 3. Coastal Warm Beach Sand & Underwater Seabed
	float sand_w = 1.0 - smoothstep(0.18, 0.45, h);
	vec3 sand_col = vec3(0.72, 0.64, 0.47) * (0.9 + 0.15 * sin(wp.x * 2.5 + wp.z * 2.1));
	base_col = mix(base_col, sand_col, sand_w);
	float seabed_w = 1.0 - smoothstep(-0.4, 0.04, h);
	base_col = mix(base_col, vec3(0.08, 0.20, 0.26), seabed_w);

	// 4. Triplanar Craggy Fractured Limestone Cliff Rock on steep slopes & high peaks
	vec3 cliff_col = sample_triplanar(cliff_albedo, wp, tri_w, cliff_scale);
	vec3 cliff_nrm = sample_triplanar(cliff_normal, wp, tri_w, cliff_scale);
	float cliff_rgh = sample_triplanar(cliff_roughness, wp, tri_w, cliff_scale).r;

	float slope = 1.0 - clamp(wn.y, 0.0, 1.0);
	float cliff_w = clamp(
		max(smoothstep(0.11, 0.32, slope) * smoothstep(0.22, 0.55, h),
		    smoothstep(2.6, 4.1, h) * 0.82),
		0.0, 1.0
	);

	vec3 final_col = mix(base_col, cliff_col, cliff_w);
	vec3 final_nrm = mix(base_nrm, cliff_nrm, cliff_w);
	float final_rgh = mix(base_rgh, cliff_rgh, cliff_w);

	// 5. Sunlit Alpine Snow Caps on highest peaks
	float snow_w = smoothstep(4.2, 5.4, h) * smoothstep(0.45, 0.80, wn.y);
	final_col = mix(final_col, vec3(0.94, 0.96, 0.99), snow_w);
	final_rgh = mix(final_rgh, 0.35, snow_w);

	// Subtle macro cloud-dappled landscape shading for cinematic depth
	float macro_shade = 0.88 + 0.20 * sin(wp.x * 0.06 + wp.z * 0.045);

	ALBEDO = final_col * macro_shade;
	NORMAL_MAP = final_nrm;
	NORMAL_MAP_DEPTH = normal_strength;
	ROUGHNESS = clamp(final_rgh, 0.25, 0.96);
	METALLIC = 0.02;
}
