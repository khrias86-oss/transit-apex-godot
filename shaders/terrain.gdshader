shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// 지형. 칸마다 하나인 높이 값을 GPU가 부드럽게 이어 세운다. 세계의 sample_height()와 같은 식이어야 한다.
global uniform float night_factor;
uniform sampler2D tile_height : filter_nearest, repeat_disable;   // r: 높이, g: 고른 땅(길·역·도시 1)
uniform sampler2D crag : filter_linear, repeat_enable;            // 바위 결. 한 장이 64단위
uniform vec2 grid_size = vec2(150.0);
uniform float tile = 4.0;
uniform float sink = -1.9;

uniform sampler2D ground_albedo : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D ground_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D cliff_albedo : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D field_albedo : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D tile_use : filter_linear, repeat_disable;       // r: 도시, g: 밭, b: 숲
uniform vec3 ground_tint = vec3(0.98, 1.02, 0.86);
uniform vec3 sand_color : source_color = vec3(0.70, 0.62, 0.46);
uniform vec3 rock_tint = vec3(0.56, 0.52, 0.47);
uniform float snow_line = 8.2;
uniform float dryness : hint_range(0.0, 1.0) = 0.25;
uniform float airless = 0.0;                                       // 달·화성: 물가와 풀을 없앤다
uniform float snow_cover = 0.0;                                    // 얼음 땅: 평지까지 눈
uniform float grid_amount = 0.0;
//CUT uniform sampler2D cut_map : filter_nearest, repeat_disable;

varying vec3 wpos;
varying vec3 wnrm;

vec2 node_h(ivec2 i) {
	return texelFetch(tile_height, clamp(i, ivec2(0), ivec2(grid_size) - 1), 0).rg;
}

vec2 height_flat(vec2 w) {
	vec2 f = w / tile + grid_size * 0.5 - 0.5;
	vec2 c = clamp(f, vec2(0.0), grid_size - 1.0);
	ivec2 i = ivec2(floor(c));
	vec2 t = c - vec2(i);
	t = clamp((t - 0.1) / 0.8, 0.0, 1.0);   // 칸 가운데는 평평하게: 길 가장자리로 흙이 올라오지 않는다
	t = t * t * (3.0 - 2.0 * t);
	return mix(mix(node_h(i), node_h(i + ivec2(1, 0)), t.x), mix(node_h(i + ivec2(0, 1)), node_h(i + ivec2(1, 1)), t.x), t.y);
}

float height(vec2 w) {
	vec2 base = height_flat(w);
	float h = base.x;
	// 물가는 칸 모양이 드러나지 않게 자리를 비틀어 구불구불하게 만든다. terrain_view.gd의 sample()과 같아야 한다
	float even = 1.0 - smoothstep(0.0, 0.7, base.y);   // 길과 건물 터는 손대지 않는다
	float shore = (1.0 - smoothstep(0.42, 0.64, h)) * even;
	if (shore > 0.0 && airless < 0.5) {
		vec2 off = vec2(sin(w.y * 0.71 + sin(w.x * 0.37) * 1.7), sin(w.x * 0.63 + sin(w.y * 0.41) * 1.9)) * 1.05;
		h = min(mix(h, height_flat(w + off).x, shore), 0.64);
	}
	float n = textureLod(crag, w / 64.0, 0.0).r * 2.0 - 1.0;
	h += n * clamp((h - 1.35) * 0.30, 0.0, 1.5) * even;
	vec2 o = max(abs(w) - grid_size * 0.5 * tile, vec2(0.0));
	if (o.x + o.y > 0.0) h = mix(h, sink, smoothstep(0.0, 8.0, length(o) + n * 1.5));
	return h;
}

void vertex() {
	vec2 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	float h = height(w);
	float e = 0.6;
	vec3 n = normalize(vec3(height(w - vec2(e, 0.0)) - height(w + vec2(e, 0.0)), 2.0 * e, height(w - vec2(0.0, e)) - height(w + vec2(0.0, e))));
	VERTEX.y = h - UV2.x * 2.5;     // UV2.x = 1은 구역 가장자리 치마(이음매 가리기)
	NORMAL = n;
	wpos = vec3(w.x, h, w.y);
	wnrm = n;
	TANGENT = normalize(vec3(1.0, 0.0, 0.0) - n * n.x);
	BINORMAL = cross(n, TANGENT);
}

// 운석 구덩이: 칸마다 하나씩, 크기와 자리가 제각각. 돌려주는 값 xy는 기울기, z는 밝기
vec3 craters(vec2 p, float cell) {
	vec3 sum = vec3(0.0);
	vec2 base = floor(p / cell);
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec2 id = base + vec2(float(x), float(y));
		vec2 r = fract(sin(vec2(dot(id, vec2(127.1, 311.7)), dot(id, vec2(269.5, 183.3)))) * 43758.5);
		float size = cell * (0.10 + 0.34 * r.x * r.x * r.y);
		vec2 d = p - (id + 0.2 + r.yx * 0.6) * cell;
		float l = length(d) / size;
		if (l > 1.7) continue;
		float wall = smoothstep(0.35, 0.9, l) * (1.0 - smoothstep(0.92, 1.0, l));     // 안쪽 벽
		float lip = smoothstep(0.96, 1.05, l) * (1.0 - smoothstep(1.05, 1.6, l));      // 바깥 둔덕
		sum.xy += normalize(d + 0.0001) * (wall * 0.95 - lip * 0.40);
		sum.z += lip * 0.16 - (1.0 - smoothstep(0.0, 0.85, l)) * 0.14;
	}
	return sum;
}

void fragment() {
	//CUT if (texture(cut_map, wpos.xz / (grid_size * tile) + 0.5).r > 0.5) discard;
	vec3 wn = normalize(wnrm);
	float h = wpos.y;
	vec3 dx = dFdx(wpos);
	vec3 dy = dFdy(wpos);
	vec3 use = texture(tile_use, wpos.xz / (grid_size * tile) + 0.5).rgb;
	float patchy = texture(crag, wpos.xz / 150.0).r;
	float fine = texture(crag, wpos.xz / 17.0 + 0.3).r;

	vec3 near_col = texture(ground_albedo, wpos.xz * 0.23).rgb;
	vec3 far_col = texture(ground_albedo, wpos.xz * 0.047 + vec2(0.41, 0.23)).rgb;
	vec3 col = mix(near_col, far_col, 0.5);
	// 풀이 없는 땅은 밝기만 빌려 먼지로 쓴다
	col = mix(col, vec3(0.30 + 0.9 * (dot(col, vec3(0.33)) - 0.15)) * (0.72 + 0.45 * patchy), airless);
	col *= ground_tint;
	// 바짝 마른 땅: 풀빛을 걷어 내고 모래색으로
	col = mix(col, dot(col, vec3(0.35, 0.50, 0.15)) * vec3(1.30, 1.02, 0.70), smoothstep(0.8, 1.0, dryness) * (1.0 - airless) * 0.82);
	// 마른 풀과 짙은 풀이 넓게 섞인다
	col = mix(col, vec3(dot(col, vec3(0.45, 0.45, 0.1))) * vec3(1.42, 1.18, 0.62), smoothstep(0.45, 0.78, patchy) * (0.30 + dryness) * (1.0 - airless));
	col = mix(col, col * vec3(0.62, 0.74, 0.55), use.b * 0.55);

	// 밭: 크기와 모양이 제각각인 땅 조각. 큰 조각을 엇갈려 놓고, 조각마다 다르게 나눈다
	float field = smoothstep(0.45, 0.62, use.g);
	float furrow = 0.0;       // 이랑의 옆 기울기
	bool furrow_x = false;
	if (field > 0.01) {
		vec2 bend = vec2(sin(wpos.z * 0.034 + sin(wpos.x * 0.019) * 1.4), sin(wpos.x * 0.029 + sin(wpos.z * 0.023) * 1.2));
		vec2 p = mat2(vec2(0.978, 0.208), vec2(-0.208, 0.978)) * wpos.xz + bend * 2.6;
		vec2 big = vec2(27.0, 19.0);
		float line = floor(p.y / big.y);
		p.x += fract(sin(line * 41.7) * 951.3) * big.x;
		vec2 id = vec2(floor(p.x / big.x), line);
		float r0 = fract(sin(dot(id, vec2(12.98, 78.23))) * 43758.5);
		float r1 = fract(sin(dot(id, vec2(39.35, 11.13))) * 24634.6);
		vec2 at = fract(p / big) * big;
		vec2 lo = vec2(0.0);
		vec2 hi = big;
		float cut = mix(0.34, 0.66, r1);
		if (r0 < 0.42) { if (at.x < cut * big.x) hi.x = cut * big.x; else lo.x = cut * big.x; }
		if (r0 > 0.30 && r0 < 0.72) { if (at.y < cut * big.y) hi.y = cut * big.y; else lo.y = cut * big.y; }
		vec2 sub = id * 7.0 + lo * 0.37;
		float r = fract(sin(dot(sub, vec2(17.31, 53.17))) * 31415.9);
		float turn = fract(r * 57.0);
		vec2 q = turn > 0.5 ? p.xy : p.yx;
		vec3 crop = vec3(0.43, 0.36, 0.17);                       // 익은 밀
		if (r > 0.20) crop = vec3(0.155, 0.225, 0.075);           // 어린 싹
		if (r > 0.38) crop = vec3(0.235, 0.265, 0.105);           // 풀밭
		if (r > 0.56) crop = vec3(0.335, 0.315, 0.165);           // 베어 낸 자리
		if (r > 0.70) crop = vec3(0.225, 0.170, 0.115);           // 갈아 놓은 흙
		if (r > 0.84) crop = vec3(0.115, 0.190, 0.070);           // 짙은 채소
		if (r > 0.955) crop = vec3(0.52, 0.45, 0.075);            // 유채
		float near_w = 1.0 - smoothstep(0.02, 0.14, length(dx.xz));
		float row = sin(q.x * 11.0 + fine * 0.8) * 0.5 + 0.5;
		crop *= mix(1.0, 0.74 + 0.40 * row, near_w * (r > 0.38 && r < 0.56 ? 0.15 : 1.0));
		// 가까이서는 굵은 이랑 사이에 가는 줄과 포기가 보인다
		float close = 1.0 - smoothstep(0.012, 0.05, length(dx.xz));
		if (close > 0.0) {
			float clump = mix(texture(crag, vec2(q.x * 0.62, q.y * 0.29) + fine * 0.1).r, clamp(texture(ground_albedo, vec2(q.x * 1.9, q.y * 0.85)).g * 2.6, 0.0, 1.1), 0.6);
			float grain = texture(ground_albedo, wpos.xz * 0.71).g;
			float thin = smoothstep(-0.35, 0.55, sin(q.x * 44.0 + clump * 2.2));
			bool grass = r > 0.38 && r < 0.56;
			float dig = (grass ? 0.35 : 1.0) * (0.55 * thin + 0.75 * clump);
			crop *= mix(1.0, 0.42 + dig * 0.62 + grain * (r > 0.70 && r < 0.84 ? 1.9 : 1.15), close);
			furrow = cos(q.x * 11.0 + fine * 0.8) * close * (grass ? 0.06 : 0.22) * field;
			furrow_x = turn > 0.5;
		}
		// 트랙터가 지나간 두 줄
		float lane = abs(fract(q.x / 3.4) - 0.5) * 3.4;
		float wheel = smoothstep(0.075, 0.03, abs(lane - 0.24)) * (1.0 - smoothstep(0.06, 0.30, length(dx.xz)));
		crop = mix(crop, vec3(0.24, 0.20, 0.135), wheel * 0.55);
		crop *= 0.74 + 0.30 * fine + 0.26 * patchy;
		// 가장자리: 좁은 풀길과 군데군데 끊긴 생울타리
		vec2 rim2 = min(at - lo, hi - at);
		float rim = min(rim2.x, rim2.y) + (fine - 0.5) * 0.5;
		float verge = 1.0 - smoothstep(0.32, 0.55, rim);
		float hedge = (1.0 - smoothstep(0.14, 0.30, rim)) * smoothstep(0.40, 0.52, texture(crag, wpos.xz / 41.0 + 0.7).r);
		crop = mix(crop, vec3(0.215, 0.245, 0.10) * (0.8 + 0.4 * fine), verge);
		crop = mix(crop, vec3(0.085, 0.130, 0.048), hedge);
		col = mix(col, crop, field * 0.94);
	}
	// 도시 땅: 다져진 흙과 포장
	col = mix(col, vec3(0.34, 0.335, 0.32) * (0.82 + 0.3 * fine), smoothstep(0.35, 0.75, use.r) * 0.9);

	// 물가: 풀이 모래로 들쭉날쭉 파고들고, 모래에는 잔자갈과 물결 자국이 있다
	float pebble = texture(ground_albedo, wpos.xz * 0.93).g;
	float shore = h + (fine - 0.5) * 0.30 + (texture(crag, wpos.xz / 4.6).r - 0.5) * 0.24;
	float wet = (1.0 - smoothstep(0.02, 0.20, shore)) * (1.0 - airless);
	float sand = (1.0 - smoothstep(0.24, 0.40, shore)) * (1.0 - airless);
	col = mix(col, sand_color * mix(vec3(0.62, 0.60, 0.56), vec3(0.80, 0.77, 0.71), fine) * (0.72 + 1.5 * pebble), sand);
	col = mix(col, sand_color * 0.42, wet * 0.8);

	float slope = 1.0 - clamp(wn.y, 0.0, 1.0);
	float rock_w = clamp(max(smoothstep(0.10, 0.30, slope + (fine - 0.5) * 0.10) * smoothstep(0.5, 1.0, h), smoothstep(3.6, 5.6, h + patchy) * 0.9), 0.0, 1.0);
	float rough = mix(0.94, 0.5, wet);
	if (rock_w > 0.01) {
		vec3 w = pow(abs(wn), vec3(4.0));
		w /= w.x + w.y + w.z;
		vec3 rock = vec3(0.0);
		for (int k = 0; k < 2; k++) {
			float s = k == 0 ? 0.21 : 0.052;
			rock += (textureGrad(cliff_albedo, wpos.zy * s, dx.zy * s, dy.zy * s).rgb * w.x
				+ textureGrad(cliff_albedo, wpos.xz * s, dx.xz * s, dy.xz * s).rgb * w.y
				+ textureGrad(cliff_albedo, wpos.xy * s, dx.xy * s, dy.xy * s).rgb * w.z) * 0.5;
		}
		rock = mix(rock, vec3(dot(rock, vec3(0.33))), smoothstep(0.85, 1.0, airless));
		rock *= rock_tint * (0.84 + 0.3 * patchy);
		float moss = smoothstep(0.72, 0.92, wn.y) * (1.0 - smoothstep(3.6, 5.2, h)) * 0.7 * (1.0 - airless);
		rock = mix(rock, col * 0.8, moss);
		float snow = smoothstep(snow_line, snow_line + 1.2, h + (patchy - 0.5) * 2.4) * smoothstep(0.55, 0.82, wn.y + (fine - 0.5) * 0.2);
		rock = mix(rock, vec3(0.90, 0.93, 0.97), snow);
		col = mix(col, rock, rock_w);
		rough = mix(rough, mix(0.86, 0.55, snow), rock_w);
	}
	if (snow_cover > 0.0) {
		float sn = snow_cover * smoothstep(0.42, 0.75, wn.y) * smoothstep(0.30, 0.62, h + (patchy - 0.4) * 0.5) * (1.0 - 0.75 * use.r);
		// 바람이 쓸고 간 결: 넓은 둔덕과 가는 물결. 너무 희면 햇빛에 날아가 굴곡이 안 보인다
		vec2 wq = mat2(vec2(0.88, 0.47), vec2(-0.47, 0.88)) * wpos.xz;
		float dune = texture(crag, vec2(wq.x / 37.0, wq.y / 110.0)).r;
		float ripple = texture(crag, vec2(wq.x / 5.3, wq.y / 21.0) + dune * 0.3).r;
		float near_s = 1.0 - smoothstep(0.03, 0.16, length(dx.xz));
		float lit = 0.42 + 0.62 * smoothstep(0.28, 0.66, dune) + (ripple - 0.5) * 0.75 * near_s + 0.08 * (fine - 0.5);
		col = mix(col, mix(vec3(0.17, 0.235, 0.36), vec3(0.47, 0.505, 0.56), clamp(lit, 0.0, 1.0)) * (0.90 + 0.14 * patchy), sn * (0.90 + 0.10 * fine));
		rough = mix(rough, 0.72, sn);
	}
	if (grid_amount > 0.001) {
		vec2 g = wpos.xz / tile + grid_size * 0.5;
		vec2 fw = max(abs(dx.xz) + abs(dy.xz), vec2(0.0001)) / tile;
		vec2 d = abs(fract(g - 0.5) - 0.5) / fw;
		float thick = clamp(min(d.x, d.y) - 0.4, 0.0, 1.0);
		col = mix(col, vec3(1.0), (1.0 - thick) * 0.30 * grid_amount * (1.0 - smoothstep(0.25, 0.5, max(fw.x, fw.y))));
	}
	vec3 dent = vec3(0.0);
	if (airless > 0.5) {
		float open = 1.0 - smoothstep(0.35, 0.75, use.r);
		float px = length(dx.xz) + length(dy.xz);
		if (px < 7.0) dent = craters(wpos.xz, 46.0) * (1.0 - smoothstep(2.0, 7.0, px));
		if (px < 2.2) dent += craters(wpos.xz + 17.0, 17.0) * 0.8 * (1.0 - smoothstep(0.7, 2.2, px));
		if (px < 0.5) dent += craters(wpos.xz + 5.0, 5.5) * 0.6 * (1.0 - smoothstep(0.2, 0.5, px));
		dent *= open;
		col *= 1.0 + dent.z;
		vec3 wv = normalize(vec3(wn.x - dent.x, wn.y, wn.z - dent.y));
		NORMAL = normalize((VIEW_MATRIX * vec4(wv, 0.0)).xyz);
	}
	if (furrow != 0.0) {
		vec3 lean = furrow_x ? vec3(0.978, 0.0, -0.208) : vec3(0.208, 0.0, 0.978);
		NORMAL = normalize((VIEW_MATRIX * vec4(normalize(wn - lean * furrow * (1.0 - rock_w)), 0.0)).xyz);
	}
	ALBEDO = col;
	// 밤 도시의 땅에 번진 가로등 빛
	EMISSION = col * vec3(1.0, 0.68, 0.36) * smoothstep(0.3, 1.0, use.r) * night_factor * (0.40 + 0.30 * cos(wpos.x * 1.571) * cos(wpos.z * 1.571));
	NORMAL_MAP = texture(ground_normal, wpos.xz * 0.23).rgb;
	NORMAL_MAP_DEPTH = 0.9 * (1.0 - 0.5 * airless) * (1.0 - smoothstep(0.05, 0.6, length(dx)));
	ROUGHNESS = rough;
	SPECULAR = mix(0.22, 0.5, wet);
}
