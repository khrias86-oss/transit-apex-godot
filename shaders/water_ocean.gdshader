shader_type spatial;
render_mode blend_mix, depth_draw_always, cull_back, diffuse_burley, specular_schlick_ggx;

// Godot 4 Native Depth-Texture & Screen-Space Refraction Ocean Shader
uniform sampler2D DEPTH_TEXTURE : hint_depth_texture, filter_linear_mipmap;
uniform sampler2D SCREEN_TEXTURE : hint_screen_texture, filter_linear_mipmap;

uniform vec3 shallow_color : source_color = vec3(0.08, 0.62, 0.72);
uniform vec3 deep_color : source_color = vec3(0.02, 0.14, 0.28);
uniform vec3 foam_color : source_color = vec3(0.95, 0.98, 1.0);
uniform float wave_speed = 1.25;
uniform float foam_distance = 1.35;
uniform float beers_law = 0.72;

varying vec3 v_world_pos;

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float t = TIME * wave_speed;
	float w1 = sin(dot(wp.xz, vec2(0.42, 0.28)) + t * 1.4) * 0.065;
	float w2 = cos(dot(wp.xz, vec2(-0.34, 0.51)) - t * 1.15) * 0.05;
	float w3 = sin(dot(wp.xz, vec2(0.75, -0.48)) + t * 1.8) * 0.028;
	VERTEX.y += w1 + w2 + w3;
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = v_world_pos.xz;
	float t = TIME * wave_speed;

	// 4-direction non-orthogonal organic wave normal perturbation (zero grid repetition!)
	float wA = sin(dot(p, vec2(0.68, 0.39)) + t * 1.55);
	float wB = sin(dot(p, vec2(-0.49, 0.82)) - t * 1.32);
	float wC = sin(dot(p, vec2(0.98, -0.64)) + t * 2.05 + wA * 0.5);
	float wD = sin(dot(p, vec2(-1.45, -1.12)) - t * 2.45 + wB * 0.5);

	vec3 wave_n = normalize(vec3(
		wA * 0.065 + wC * 0.048 + wD * 0.03,
		1.0,
		wB * 0.065 - wC * 0.042 + wD * 0.032
	));

	// Reconstruct true linear scene depth behind the water surface
	float depth_raw = texture(DEPTH_TEXTURE, SCREEN_UV).r;
	vec3 ndc = vec3(SCREEN_UV * 2.0 - 1.0, depth_raw);
	vec4 view_pos = INV_PROJECTION_MATRIX * vec4(ndc, 1.0);
	view_pos.xyz /= view_pos.w;
	float water_depth = max(0.0, VERTEX.z - view_pos.z);

	// Refracted underwater seabed view
	vec2 refr_uv = clamp(SCREEN_UV + wave_n.xz * 0.018 * clamp(water_depth * 0.4, 0.0, 1.0), vec2(0.002), vec2(0.998));
	vec3 screen_col = texture(SCREEN_TEXTURE, refr_uv).rgb;

	// Beer-Lambert optical absorption (crystal turquoise shallows -> deep royal ocean)
	float absorb = exp(-water_depth * beers_law);
	vec3 water_tint = mix(deep_color, shallow_color, clamp(absorb * 1.15, 0.0, 1.0));
	vec3 refracted = mix(water_tint, screen_col * shallow_color * 1.4, clamp(absorb * 0.72, 0.0, 0.75));

	// Fresnel reflection factor
	float fresnel = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 4.0);

	// Animated breaking shoreline foam waves hugging beaches & riverbanks!
	float shore_ripple = sin(water_depth * 9.5 - t * 3.2 + (wA + wB) * 1.4);
	float foam_band = smoothstep(foam_distance, 0.0, water_depth) * smoothstep(0.25, 0.85, shore_ripple);
	float edge_foam = smoothstep(0.28, 0.0, water_depth);
	float foam_mask = clamp(foam_band * 0.65 + edge_foam * 0.92, 0.0, 1.0);

	ALBEDO = mix(refracted, foam_color, foam_mask);
	NORMAL_MAP = wave_n * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = 0.85;
	ROUGHNESS = mix(0.04, 0.62, foam_mask);
	METALLIC = mix(0.18 + fresnel * 0.45, 0.0, foam_mask);
	SPECULAR = 0.85;
}
