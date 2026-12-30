shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

// 도로. UV.x: 도로를 가로지르는 거리(m, 가운데 0), UV.y: 따라가는 거리(m). COLOR.r: 0 아스팔트, 1 보도. COLOR.g: 차선을 그릴지. COLOR.b: 횡단보도
uniform sampler2D noise : hint_default_white, filter_linear_mipmap, repeat_enable;
global uniform float night_factor;
varying vec3 wp;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// 칸 모서리에서 풀밭이 길 위로 비치지 않게 깊이만 살짝 앞으로 당긴다
	vec4 v = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	POSITION = PROJECTION_MATRIX * v;
	vec4 n = PROJECTION_MATRIX * (v - vec4(normalize(v.xyz) * 0.16, 0.0));
	POSITION.z = n.z / n.w * POSITION.w;
}

void fragment() {
	if (!FRONT_FACING) NORMAL = -NORMAL;
	float px = length(fwidth(UV));
	float broad = texture(noise, wp.xz * 0.045).r;
	float grit = texture(noise, wp.xz * 1.1).r;
	vec3 asphalt = mix(vec3(0.135, 0.138, 0.143), vec3(0.215, 0.213, 0.206), broad * 0.7 + grit * 0.3);
	// 바퀴가 다닌 자리는 매끈하고 가운데는 기름때
	float lane = abs(abs(UV.x) - 2.3);
	asphalt *= 1.0 - 0.18 * smoothstep(0.5, 0.0, abs(lane - 0.8));
	// 땜질한 자국과 금
	float crack = smoothstep(0.035, 0.0, abs(texture(noise, wp.xz * 0.21 + 0.37).r - 0.5));
	asphalt *= 1.0 - 0.35 * crack * (1.0 - smoothstep(0.02, 0.2, px));
	vec3 col = asphalt;
	float rough = mix(0.92, 0.72, broad);
	float mark = 0.0;
	if (COLOR.g > 0.5) {
		float a = max(px, 0.02);
		float dash = smoothstep(0.0, 0.1, fract(UV.y / 6.0) - 0.05) * (1.0 - smoothstep(0.45, 0.55, fract(UV.y / 6.0)));
		mark = (1.0 - smoothstep(0.07, 0.07 + a, abs(UV.x))) * dash;
		mark = max(mark, 1.0 - smoothstep(0.06, 0.06 + a, abs(abs(UV.x) - COLOR.a * 10.0 + 0.45)));
	}
	bool motor = COLOR.b > 0.25 && COLOR.b < 0.75;
	if (motor && COLOR.g > 0.5) {
		// 왕복 4차로: 가운데 분리대, 차로 사이 끊긴 선, 갓길 실선
		float a = max(px, 0.02);
		float x = abs(UV.x);
		float dash = step(fract(UV.y / 16.0), 0.5);
		mark = (1.0 - smoothstep(0.07, 0.07 + a, abs(x - 3.75))) * dash;
		mark = max(mark, 1.0 - smoothstep(0.08, 0.08 + a, abs(x - 0.75)));
		mark = max(mark, 1.0 - smoothstep(0.08, 0.08 + a, abs(x - 6.35)));
		col = mix(col, vec3(0.24, 0.24, 0.235), 0.35);
	}
	if (COLOR.b > 0.75) mark = max(mark, step(0.5, fract(UV.x * 1.0)) * 0.95);
	col = mix(col, vec3(0.74, 0.73, 0.69), clamp(mark, 0.0, 1.0) * (0.62 + 0.38 * grit));
	if (COLOR.r > 0.5) {
		vec2 t = wp.xz * 4.0 / 0.6;
		vec2 f = abs(fract(t) - 0.5);
		float joint = smoothstep(0.46, 0.49, max(f.x, f.y)) * (1.0 - smoothstep(0.05, 0.25, px));
		float id = fract(sin(dot(floor(t), vec2(12.9, 78.2))) * 43758.5);
		col = mix(vec3(0.44, 0.43, 0.41) * (0.86 + 0.16 * id + 0.12 * broad), vec3(0.20), joint * 0.7);
		rough = 0.9;
	}
	ALBEDO = col;
	// 가로등 아래 고인 불빛. 도시 길의 칸 가운데마다 등이 있다
	if (!motor && (COLOR.a > 0.45 || COLOR.r > 0.5)) {
		vec2 q = mod(wp.xz + 0.0, 4.0) - 2.0;
		EMISSION = col * vec3(1.0, 0.74, 0.42) * exp(-dot(q, q) * 0.75) * 2.6 * night_factor;
	}
	if (night_factor > 0.01) {
		// 닳아 매끈한 길바닥에 길게 비치는 가로등
		vec3 v = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
		vec3 r = vec3(-v.x, max(v.y, 0.04), -v.z);
		vec2 up = mod(wp.xz + r.xz * (1.5 / r.y) + (vec2(grit, broad) - 0.5) * 0.5, 4.0) - 2.0;
		if (!motor && COLOR.r < 0.5 && COLOR.a > 0.45) EMISSION += vec3(1.0, 0.72, 0.42) * exp(-dot(up, up) * 2.2) * (0.05 + 0.5 * pow(1.0 - v.y, 3.0)) * night_factor;
	}
	// 고층 건물 그늘에서도 길이 까맣게 묻히지 않게 하늘빛을 조금 더한다
	EMISSION += col * vec3(0.13, 0.15, 0.18) * (1.0 - night_factor);
	ROUGHNESS = rough;
	SPECULAR = 0.35;
}
