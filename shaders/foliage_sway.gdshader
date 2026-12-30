shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_burley, specular_disabled;

// 잎·풀 카드용 셰이더. ALPHA_SCISSOR_THRESHOLD는 Godot 4.6 이후 Mobile 렌더러(iPhone)에서
// 조명이 0이 되어 나무가 검게 나온다. 그래서 알파 테스트를 discard로 직접 한다.
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 tint_color : source_color = vec3(1.0, 1.0, 1.0);
uniform float wind_strength = 0.11;
uniform float wind_speed = 1.85;
uniform float leaf_cutoff = 0.34;
uniform float root_ao = 0.52;
uniform float backlight_strength = 0.42;
uniform float snow = 0.0;           // 눈 덮인 땅에서 윗면에 앉은 눈
uniform float dry = 0.0;            // 메마른 땅의 바랜 잎

#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
const float LEAF_GLOW = 1.0;
#else
const float LEAF_GLOW = 1.7;
#endif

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
	if (tex.a < leaf_cutoff) {
		discard;
	}
	float tip_factor = clamp(1.0 - UV.y, 0.0, 1.0);
	float ao_grad = mix(root_ao, 1.06, pow(tip_factor, 0.78));
	ALBEDO = tex.rgb * tint_color * COLOR.rgb * ao_grad;
	// 살아 있는 잎은 물감 초록이 아니다. 누런 기와 잿빛이 섞인다
	ALBEDO = mix(vec3(dot(ALBEDO, vec3(0.30, 0.55, 0.15))) * vec3(1.10, 1.0, 0.62), ALBEDO, 0.62);
	ALBEDO = mix(ALBEDO, vec3(dot(ALBEDO, vec3(0.4, 0.5, 0.1))) * vec3(1.32, 1.14, 0.72), dry);
#if CURRENT_RENDERER != RENDERER_COMPATIBILITY
	// PC와 iPad에서는 잎이 웹보다 훨씬 어둡게 나온다. 같은 초록으로 맞춘다
	ALBEDO *= vec3(1.45, 1.55, 1.30);
#endif
	ROUGHNESS = mix(0.86, 0.68, tip_factor);
	METALLIC = 0.0;
	// 양면 그림은 뒤에서 보면 엔진이 법선을 뒤집는다. 덩이의 둥근 법선을 그대로 쓰도록 되돌린다
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	float up = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y;
	float cap = snow * smoothstep(0.10, 0.62, up + (tex.g - 0.4) * 0.5);
	ALBEDO = mix(ALBEDO, vec3(0.60, 0.65, 0.72), cap);
	BACKLIGHT = (1.0 - cap) * tex.rgb * tint_color * vec3(0.82, 0.92, 0.38) * backlight_strength * LEAF_GLOW * (0.40 + 0.60 * tip_factor);
}
