shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

// 자갈 도상. 가까이서는 돌 하나하나, 멀리서는 고른 회갈색으로 보인다.
uniform sampler2D noise : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec3 stone_a : source_color = vec3(0.47, 0.44, 0.40);
uniform vec3 stone_b : source_color = vec3(0.30, 0.275, 0.25);
uniform float rust = 1.0;             // 공기가 없으면 녹도 없다

varying vec3 wp;
varying vec3 wn;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = NORMAL;
}

vec3 cell(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float best = 8.0;
	vec2 id = vec2(0.0);
	vec2 to = vec2(0.0);
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec2 g = vec2(float(x), float(y));
		vec2 h = fract(sin(vec2(dot(i + g, vec2(127.1, 311.7)), dot(i + g, vec2(269.5, 183.3)))) * 43758.5);
		vec2 d = g + h - f;
		float l = dot(d, d);
		if (l < best) { best = l; id = i + g; to = d; }
	}
	return vec3(to, fract(sin(dot(id, vec2(41.3, 289.1))) * 13758.5));
}

void fragment() {
	if (!FRONT_FACING) NORMAL = -NORMAL;
	float px = length(fwidth(wp));
	float near = 1.0 - smoothstep(0.008, 0.032, px);
	float broad = texture(noise, wp.xz * 0.09).r;
	vec3 col = mix(stone_b, stone_a, 0.35 + 0.5 * broad);
	if (near > 0.01) {
		vec2 q = abs(wn.y) > 0.5 ? wp.xz : (abs(wn.x) > abs(wn.z) ? wp.zy : wp.xy);
		// 주먹만 한 깬 돌(약 11cm): 돌마다 색과 기운 면이 다르고 틈은 어둡다
		vec3 c = cell(q * 34.0);
		float edge = 1.0 - smoothstep(0.10, 0.42, dot(c.xy, c.xy));
		float other = fract(c.z * 57.3);
		vec3 stone = mix(stone_b * 0.92, stone_a * 0.98, c.z) * mix(vec3(1.06, 1.0, 0.92), vec3(0.95, 0.99, 1.05), other) * (0.30 + 0.78 * edge);
		col = mix(col, stone, near);
		NORMAL_MAP = vec3(0.5 + ((vec2(c.z, other) - 0.5) * 0.75 - c.xy * 0.30) * near, 1.0);
		NORMAL_MAP_DEPTH = near;
	}
	float rough = 0.95;
	if (COLOR.g > 0.5) {
		// 고속선로의 콘크리트 판: 5m마다 이음매
		vec2 m = wp.xz * 4.0;
		vec2 g = abs(fract(m / 5.0 + 0.5) - 0.5) * 5.0;
		float line = 1.0 - smoothstep(0.03, 0.03 + max(px * 4.0, 0.02), min(g.x, g.y));
		col = vec3(0.46, 0.46, 0.44) * (0.84 + 0.24 * broad) * (1.0 - 0.35 * line * (1.0 - smoothstep(0.1, 0.4, px)));
		NORMAL_MAP = vec3(0.5, 0.5, 1.0);
		rough = 0.85;
	}
	// 레일에서 떨어진 녹
	col = mix(col, vec3(0.26, 0.17, 0.11), COLOR.r * rust * (0.35 + 0.3 * broad));
	ALBEDO = col;
	ROUGHNESS = rough;
	SPECULAR = 0.2;
}
