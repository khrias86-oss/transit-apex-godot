shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

// MeshKit 모형 전용 재질. 모든 차량·건물이 이 재질 하나를 함께 쓴다.
// MultiMesh면 INSTANCE_CUSTOM.rgb = 회사 색 1, a = 개체 난수(0~1). 아니면 livery_a를 쓴다.
// 꼭짓점에 적힌 색·거칠기·금속성으로 무엇으로 된 면인지 알아내어 벽돌, 골판, 기와, 나무판, 콘크리트, 강판, 유리의 결을 입힌다.

uniform vec3 livery_a : source_color = vec3(0.42, 0.055, 0.06);
uniform vec3 livery_b : source_color = vec3(0.80, 0.74, 0.60);
uniform bool per_instance = false;
uniform float snow = 0.0;             // 눈 덮인 땅에서 지붕과 윗면에 쌓인 눈
uniform float model_scale = 1.0;      // 모형 1m가 화면에서 몇 단위인지
uniform sampler2D detail_noise : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform float weathering : hint_range(0.0, 1.0) = 0.8;
uniform float relief : hint_range(0.0, 2.0) = 1.0;    // 결의 깊이

global uniform float night_factor;

varying vec3 local_pos;
varying vec3 local_nrm;
varying vec3 body_a;
varying float seed;
varying flat int stuff;               // 0 도장면, 1 벽돌, 2 콘크리트, 3 골판, 4 나무, 5 강판, 6 유리, 7 알갱이·고무
varying vec3 ax;
varying vec3 ay;
varying vec3 az;

int what_is(vec3 c, float tag, float rough, float metal, float glow) {
	if (rough < 0.13 && metal < 0.6) return 6;
	if (glow > 0.0 || (tag < 0.75 && rough < 0.45)) return 0;
	float hi = max(c.r, max(c.g, c.b));
	float lo = min(c.r, min(c.g, c.b));
	float sat = (hi - lo) / max(hi, 0.001);
	if (metal >= 0.5) return 5;
	if (metal >= 0.09 && rough >= 0.40) return 3;
	if (rough < 0.55) return 0;
	if (hi < 0.03) return 7;
	if (c.g > c.r * 1.08 && c.g > c.b * 1.25 && rough > 0.8) return 7;
	bool warm = c.r > c.g && c.g > c.b;
	if (warm && sat > 0.66 && c.r > c.g * 2.3) return 1;
	if (warm && sat > 0.55 && rough < 0.93) return 4;
	return rough > 0.93 ? 7 : 2;
}

// 휴대폰·웹 화면은 유리에 비친 풍경을 셈하지 못해 채워 주고, PC 화면은 이미 비치므로 조금만 더한다
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
const float FILL = 1.0;
#else
const float FILL = 0.22;
#endif

void vertex() {
	local_pos = VERTEX;
	local_nrm = NORMAL;
	body_a = per_instance ? INSTANCE_CUSTOM.rgb : livery_a;
	seed = per_instance ? INSTANCE_CUSTOM.a : 0.37;
	stuff = what_is(COLOR.rgb, COLOR.a, UV.x, UV.y, UV2.x);
	ax = normalize(MODEL_NORMAL_MATRIX * vec3(1.0, 0.0, 0.0));
	ay = normalize(MODEL_NORMAL_MATRIX * vec3(0.0, 1.0, 0.0));
	az = normalize(MODEL_NORMAL_MATRIX * vec3(0.0, 0.0, 1.0));
}

float tri_noise(vec3 p, vec3 n) {
	vec3 w = abs(n);
	w /= (w.x + w.y + w.z);
	return texture(detail_noise, p.zy).r * w.x + texture(detail_noise, p.xz).r * w.y + texture(detail_noise, p.xy).r * w.z;
}

float hash2(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

// 폭이 w인 줄눈: 1이면 줄눈 안. px는 한 화소가 덮는 길이(m)
float groove(float x, float period, float w, float px) {
	float d = abs(fract(x / period + 0.5) - 0.5) * period;
	return (1.0 - smoothstep(w, w + px, d)) * clamp(2.0 * w / max(px, 0.0001), 0.0, 1.0);
}

void fragment() {
	vec3 base = COLOR.rgb;
	if (COLOR.a < 0.25) base *= livery_b;
	else if (COLOR.a < 0.75) base *= body_a;
	float rough = UV.x;
	float metal = UV.y;
	float grime = UV2.y * weathering;
	vec3 n = normalize(local_nrm);
	vec3 an = abs(n);
	bool wall = an.y < 0.55;
	bool flat_top = n.y > 0.97;

	// 면 위의 좌표(m): u 가로, v 세로. tu·tv는 그 방향의 축
	vec2 uv;
	vec3 tu;
	vec3 tv;
	if (wall) {
		if (an.x > an.z) { uv = vec2(local_pos.z, local_pos.y); tu = az; } else { uv = vec2(local_pos.x, local_pos.y); tu = ax; }
		tv = ay;
	} else if (an.x > an.z) { uv = vec2(local_pos.z, local_pos.x); tu = az; tv = ax; }
	else { uv = vec2(local_pos.x, local_pos.z); tu = ax; tv = az; }
	vec2 fw = max(fwidth(uv), vec2(0.0005));
	float px = max(fw.x, fw.y);

	vec3 p = local_pos + vec3(seed * 7.0);
	float broad = tri_noise(p * 0.11, local_nrm);
	float fine = tri_noise(p * 0.63, local_nrm);
	float grain = tri_noise(p * 2.9, local_nrm);
	float near = 1.0 - smoothstep(0.03, 0.22, px);
	vec2 bump = vec2(0.0);

	if (stuff == 1) {
		// 벽돌: 한 장 24×8cm, 줄마다 반 장씩 어긋난다
		if (wall) {
			float row = floor(uv.y / 0.085);
			vec2 b = vec2(uv.x + mod(row, 2.0) * 0.125, uv.y);
			float gx = groove(b.x, 0.25, 0.006, fw.x);
			float gy = groove(b.y, 0.085, 0.006, fw.y);
			float line = max(gx, gy) * near;
			float each = hash2(vec2(floor(b.x / 0.25 + 0.5), row));
			base *= mix(1.0, 0.78 + 0.44 * each, near);
			base = mix(base, vec3(0.42, 0.39, 0.35), line * 0.75);
			// 멀리서도 보이는 층 띠와 얼룩
			base *= 0.90 + 0.22 * texture(detail_noise, uv * vec2(0.05, 0.22)).r;
			bump += vec2(gx, gy) * 0.5 * near * sign(fract(b / vec2(0.25, 0.085) + 0.5) - 0.5);
			rough = 0.9;
		} else if (!flat_top) {
			// 붉은 지붕은 기와
			float r = uv.y / 0.36;
			float t = fract(r);
			float each = hash2(vec2(floor(uv.x / 0.26), floor(r)));
			float k = 1.0 - smoothstep(0.10, 0.5, px);
			base *= mix(1.0, (0.74 + 0.36 * t) * (0.84 + 0.30 * each), k);
			bump += vec2(cos(uv.x / 0.26 * 6.2832) * 0.35 * near, 0.25 * k);
		}
	} else if (stuff == 2) {
		// 콘크리트·회벽: 거푸집 줄눈, 숨구멍, 빗물 자국. 바닥은 큰 판과 갈라진 금
		vec2 cell = wall ? vec2(3.6, 2.7) : vec2(4.0, 4.0);
		float k = 1.0 - smoothstep(0.15, 0.9, px);
		float line = max(groove(uv.x, cell.x, 0.012, fw.x), groove(uv.y, cell.y, 0.012, fw.y)) * k;
		float each = hash2(floor(uv / cell + 0.5));
		base *= 1.0 - 0.42 * line;
		base *= 0.95 + 0.09 * each;
		base *= 0.92 + 0.16 * mix(broad, grain, 0.45);
		if (!wall && !flat_top) {
			// 비탈진 지붕은 널지붕
			float r = uv.y / 0.30;
			float kk = 1.0 - smoothstep(0.08, 0.4, px);
			base *= mix(1.0, (0.80 + 0.28 * fract(r)) * (0.88 + 0.22 * hash2(vec2(floor(uv.x / 0.33 + 0.5 * mod(floor(r), 2.0)), floor(r)))), kk);
			bump.y += 0.22 * kk;
		} else if (flat_top) {
			float crack = smoothstep(0.03, 0.0, abs(texture(detail_noise, uv * 0.07 + 0.31).r - 0.5));
			base *= 1.0 - 0.30 * crack * near;
			base *= 1.0 - 0.20 * smoothstep(0.62, 0.8, texture(detail_noise, uv * 0.045 + 0.6).r);
		}
		bump += (vec2(grain, fine) - 0.5) * 0.30 * near;
	} else if (stuff == 3) {
		// 골판 철판: 세로 골과 이음매, 아래로 번진 녹
		float period = wall ? 0.34 : 0.42;
		float c = wall ? uv.x : uv.x;
		float k = 1.0 - smoothstep(0.10, 0.30, fw.x);
		float w = sin(c / period * 6.2832);
		bump.x += cos(c / period * 6.2832) * 0.62 * k;
		base *= 1.0 + 0.09 * w * k;
		float seam = groove(uv.y, wall ? 3.0 : 5.0, 0.014, fw.y) * (1.0 - smoothstep(0.15, 0.8, px));
		base *= 1.0 - 0.32 * seam;
		base *= 0.94 + 0.10 * hash2(floor(vec2(c / 4.1, uv.y / 3.0) + 0.5));
		float rust = smoothstep(0.60, 0.86, texture(detail_noise, vec2(c * 0.42, uv.y * 0.06)).r) * grime;
		base = mix(base, vec3(0.20, 0.085, 0.04), rust * 0.55);
		rough = mix(rough, 0.88, rust);
	} else if (stuff == 4) {
		// 나무판: 판마다 색이 다르고 결이 길게 흐른다
		float r = wall ? uv.y : uv.x;
		float l = wall ? uv.x : uv.y;
		float per = 0.19;
		float line = groove(r, per, 0.007, wall ? fw.y : fw.x) * near;
		float each = hash2(vec2(floor(r / per + 0.5), floor(l / 3.2)));
		float vein = texture(detail_noise, vec2(l * 0.16, r * 2.6) + each).r;
		base *= mix(1.0, 0.76 + 0.40 * each, 1.0 - smoothstep(0.05, 0.4, px));
		base *= 0.82 + 0.34 * vein;
		base *= 1.0 - 0.55 * line;
		bump += (wall ? vec2(0.0, 1.0) : vec2(1.0, 0.0)) * line * 0.6 * sign(fract(r / per + 0.5) - 0.5);
	} else if (stuff == 5) {
		// 강판: 판 이음매와 솔질한 결
		float brush = texture(detail_noise, vec2(uv.x * 0.25, uv.y * 4.0)).r;
		rough = clamp(rough + (brush - 0.5) * 0.22 + (broad - 0.5) * 0.16, 0.08, 1.0);
		float k = 1.0 - smoothstep(0.08, 0.5, px);
		base *= 1.0 - 0.28 * max(groove(uv.x, 1.5, 0.006, fw.x), groove(uv.y, 1.5, 0.006, fw.y)) * k;
		base *= 0.90 + 0.18 * mix(brush, broad, 0.5);
	} else if (stuff == 6) {
		// 유리: 장마다 살짝 다른 기울기로 하늘을 비추고, 안쪽 블라인드와 불 켜진 방이 어렴풋이 보인다
		vec2 pane = vec2(1.35, 1.75);
		vec2 id = floor(uv / pane);
		float each = hash2(id + floor(seed * 17.0));
		bump += (vec2(each, hash2(id + 9.1)) - 0.5) * 0.10;
		float blind = smoothstep(0.55, 0.62, each) * step(1.0 - each * 0.7, fract(uv.y / pane.y));
		base = mix(base * (0.75 + 0.55 * each), vec3(0.30, 0.29, 0.26), blind * 0.55 * step(0.5, UV2.x));
		rough = 0.05 + 0.06 * fine;
		if (wall) base *= 1.0 - 0.6 * max(groove(uv.x, pane.x, 0.03, fw.x), groove(uv.y, pane.y, 0.03, fw.y)) * (1.0 - smoothstep(0.1, 0.6, px)) * step(0.5, UV2.x);
	} else if (stuff == 7) {
		base *= 0.70 + 0.60 * mix(fine, grain, 0.6);
		bump += (vec2(grain, fine) - 0.5) * 0.9 * near;
	} else {
		// 도장면: 햇빛에 바랜 얼룩과 아주 얕은 굴곡
		base *= 0.95 + 0.10 * broad;
		rough = clamp(rough + (fine - 0.5) * 0.12, 0.08, 1.0);
	}

	// 비가 흘러내린 자국: 세로로 길게 늘인 무늬
	float streak = texture(detail_noise, vec2((p.x + p.z) * 0.9, p.y * 0.05)).r;
	float low = clamp(1.0 - local_pos.y * 0.45, 0.0, 1.0);        // 아래쪽일수록 흙먼지
	float dirt = clamp(grime * (0.35 * broad + 0.45 * streak * step(an.y, 0.6) + 0.75 * low * fine), 0.0, 0.85);
	base = mix(base, vec3(0.115, 0.092, 0.070), dirt);
	base *= mix(1.0, 0.86 + 0.28 * fine, 0.45);
	// 땅과 맞닿은 곳의 그늘
	if (wall && stuff != 6) base *= mix(0.68, 1.0, smoothstep(0.0, 1.4, local_pos.y));

	vec3 nv = NORMAL + (tu * -bump.x + tv * -bump.y) * 0.5 * relief;
	NORMAL = normalize(nv);
	// 새하얀 지붕이 한낮에 하얗게 타지 않게 아주 밝은 면만 눌러 준다
	base *= 1.0 - (flat_top ? 0.42 : 0.30) * smoothstep(0.45, 0.95, max(base.r, max(base.g, base.b)));
	// 발밑의 콘크리트 바닥은 흙먼지가 앉아 건물 벽보다 어둡다
	if (flat_top && stuff == 2 && local_pos.y < 1.0) base *= vec3(0.70, 0.69, 0.66);
	ALBEDO = base;
	float cap = 0.0;
	if (snow > 0.0) {
		cap = snow * smoothstep(0.45, 0.80, local_nrm.y + (tri_noise(local_pos * 0.21, abs(local_nrm) + 0.001) - 0.5) * 0.7);
		ALBEDO = mix(ALBEDO, vec3(0.46, 0.50, 0.565), cap);
	}
	ROUGHNESS = clamp(mix(rough, 0.93, max(dirt, cap)), 0.04, 1.0);
	METALLIC = (stuff == 6 ? min(metal, 0.15) : metal) * (1.0 - dirt * 0.85);
	SPECULAR = 0.5;
	float e = UV2.x;
	if (e > 0.5) {
		float room = stuff == 6 ? 0.35 + 1.1 * hash2(floor(uv / vec2(1.35, 1.75)) + 3.7 + floor(seed * 17.0)) : 1.0;
		EMISSION = mix(vec3(1.0, 0.78, 0.48), COLOR.rgb, 0.35) * (e - 0.5) * 7.0 * night_factor * room;
	}
	else if (e > 0.0) EMISSION = COLOR.rgb * e * 7.0;
	if (stuff == 5 && wall && rough < 0.45) EMISSION += FILL * (base * 0.5 + vec3(0.05, 0.06, 0.07)) * (1.0 - night_factor) * (1.0 - dirt);
	if (stuff == 6 && wall) {
		// 위에서 내려다보면 유리벽은 하늘이 아니라 건너편 거리와 건물을 비춘다. 하늘 그림에는 그것이 없어 까맣게 보이므로 여기서 채운다
		vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		vec3 wv = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
		vec3 r = reflect(-wv, wn);
		float up = smoothstep(-0.75, 0.35, r.y);
		float fres = 0.55 + 0.45 * pow(1.0 - clamp(dot(wn, wv), 0.0, 1.0), 3.0);
		float block = 0.72 + 0.56 * texture(detail_noise, vec2(r.x + r.z, r.y * 1.7) * 0.35 + uv * vec2(0.012, 0.006)).r;
		vec3 town = mix(vec3(0.27, 0.33, 0.38), vec3(0.46, 0.62, 0.78), up) * block;
		EMISSION += FILL * town * fres * (1.0 - night_factor) * (1.0 - dirt) * mix(1.7, 0.95, smoothstep(0.03, 0.14, max(base.r, max(base.g, base.b))));
	}
}
