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
