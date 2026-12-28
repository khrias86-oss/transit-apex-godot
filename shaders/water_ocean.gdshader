shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// 바다. 화면·깊이 복사본 대신 미리 구운 지형 높이로 물 깊이를 안다.
// 타일 방식 GPU(iPhone)에서 화면 복사가 가장 비싸고, 웹 렌더러에서는 깊이 계산식도 달랐다.
uniform sampler2D height_map : filter_linear, repeat_disable;
uniform vec2 map_size = vec2(136.0);
uniform vec3 shallow_color : source_color = vec3(0.10, 0.50, 0.55);
uniform vec3 deep_color : source_color = vec3(0.015, 0.13, 0.27);
uniform float wave_speed = 1.1;

varying vec3 v_world_pos;

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float t = TIME * wave_speed;
	VERTEX.y += sin(dot(wp.xz, vec2(0.42, 0.28)) + t * 1.4) * 0.045 + cos(dot(wp.xz, vec2(-0.34, 0.51)) - t * 1.15) * 0.035;
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = v_world_pos.xz;
	float t = TIME * wave_speed;
	float a = sin(dot(p, vec2(0.72, 0.41)) + t * 1.55);
	float b = sin(dot(p, vec2(-0.52, 0.85)) - t * 1.32);
	float c = sin(dot(p, vec2(1.45, -0.92)) + t * 2.15 + a * 0.8);
	float d = sin(dot(p, vec2(-2.35, -1.78)) - t * 2.75 + b * 0.9);
	float e = sin(dot(p, vec2(4.60, 2.85)) + t * 3.60 + c);
	// 멀리서는 잔물결을 줄여 반짝이는 무늬가 반복되지 않게 한다
	float near = 1.0 - smoothstep(35.0, 120.0, length(VERTEX));
	vec3 n = normalize(vec3((a * 0.03 + c * 0.04) + (d * 0.04 + e * 0.035) * near, 1.0, (b * 0.03 - c * 0.035) + (d * 0.04 - e * 0.03) * near));

	vec2 uv = p / map_size + 0.5;
	float inside = step(0.0, uv.x) * step(uv.x, 1.0) * step(0.0, uv.y) * step(uv.y, 1.0);
	float depth = mix(1.96, max(0.0, v_world_pos.y - texture(height_map, uv).r), inside);

	float shallow = exp(-depth * 1.5);
	vec3 col = mix(deep_color, shallow_color, shallow);
	float edge = depth + 0.05 * c + 0.03 * e;
	float foam = smoothstep(0.17, 0.03, edge) * 0.75 + smoothstep(0.05, 0.0, abs(edge - 0.32 - 0.07 * sin(t * 1.3 + a))) * 0.32;
	foam = clamp(foam, 0.0, 0.85);

	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	ALBEDO = mix(mix(col, vec3(0.30, 0.48, 0.62), fres * 0.5), vec3(0.95, 0.98, 1.0), foam);
	ALPHA = clamp(mix(0.97, 0.45, shallow) + foam, 0.0, 1.0);
	ROUGHNESS = mix(0.16, 0.7, foam);
	SPECULAR = 0.6;
}
