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

uniform sampler2DArray surf_a : filter_linear_mipmap_anisotropic, repeat_enable;   // 표면의 색(0.5가 그대로)
uniform sampler2DArray surf_n : filter_linear_mipmap_anisotropic, repeat_enable;   // 기울기 xy, 틈의 그늘, 거칠기
uniform sampler2D tile_use : hint_default_black, filter_linear, repeat_disable;    // r: 도시 땅. 밤에 가로등 빛이 닿는 곳
uniform vec2 grid_size = vec2(150.0);

global uniform float night_factor;

varying vec3 local_pos;
varying vec3 local_nrm;
varying vec3 body_a;
varying float seed;
varying flat int stuff;               // 0 도장면, 1 벽돌, 2 콘크리트, 3 골판, 4 나무, 5 강판, 6 유리, 7 알갱이·고무
varying vec3 ax;
varying vec3 ay;
varying vec3 az;
varying vec3 at_world;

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
	// 조각 단계의 NORMAL은 카메라 기준이다. 축도 카메라 기준이어야 요철이 빛을 바로 받는다
	ax = normalize(MODELVIEW_NORMAL_MATRIX * vec3(1.0, 0.0, 0.0));
	ay = normalize(MODELVIEW_NORMAL_MATRIX * vec3(0.0, 1.0, 0.0));
	az = normalize(MODELVIEW_NORMAL_MATRIX * vec3(0.0, 0.0, 1.0));
	at_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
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

// 표면 그림 한 층을 입힌다. size: 그림 한 장이 덮는 크기(m)
void coat(int layer, vec2 at, vec2 size, float k, inout vec3 base, inout vec2 bump, inout float rough, inout float shade) {
	vec3 q = vec3(at / size, float(layer));
	vec4 c = texture(surf_a, q);
	vec4 n = texture(surf_n, q);
	vec3 own = c.rgb * c.rgb;   // 줄눈과 이끼는 바탕색과 상관없이 제 색을 낸다
	base = mix(base, mix(base * c.rgb * 2.0, own, c.a), k);
	bump += (vec2(0.5) - n.xy) * 2.0 * k;
	shade *= mix(1.0, n.z * 1.08, k * 0.8);
	rough = mix(rough, n.w, k * 0.7);
}

// 유리와 칠에 비치는 거리: 길 건너 6칸 남짓 앞에 다른 건물이 줄지어 섰다고 보고 눈길을 따라간다
vec3 mirror(vec3 r, vec3 at) {
	float flat_len = max(length(r.xz), 0.05);
	float gap = 5.5;
	float y = at.y + r.y / flat_len * gap;                     // 건너편 건물에 닿는 높이
	float along = abs(r.x) > abs(r.z) ? at.z + r.z / abs(r.x) * gap : at.x + r.x / abs(r.z) * gap;
	float lot = floor(along / 3.2);
	float tall = 1.8 + 9.0 * hash2(vec2(lot, 3.0)) * hash2(vec2(lot, 8.0));
	float cloud = smoothstep(0.42, 0.72, texture(detail_noise, r.xz / (0.35 + max(r.y, 0.0)) * 0.10 + 0.2).r);
	vec3 sky = mix(vec3(0.60, 0.68, 0.76), vec3(0.27, 0.41, 0.60), clamp(r.y * 1.4, 0.0, 1.0));
	sky = mix(mix(sky, vec3(0.88), cloud * 0.6), vec3(0.030, 0.038, 0.055), night_factor);
	vec2 cell = vec2(along / 0.62, y / 0.80);
	float soft = clamp(fwidth(cell.x) + fwidth(cell.y), 0.0, 1.0);
	float win = mix(step(0.42, fract(cell.x)) * step(0.40, fract(cell.y)), 0.35, smoothstep(0.35, 1.0, soft));
	vec3 paint = mix(vec3(0.40, 0.36, 0.31), vec3(0.34, 0.21, 0.16), step(0.6, hash2(vec2(lot, 5.0)))) * (0.65 + 0.6 * hash2(vec2(lot, 1.0)));
	vec3 town = mix(paint, vec3(0.12, 0.15, 0.18), win);
	town = mix(town, town * 0.10 + vec3(1.0, 0.72, 0.40) * 0.9 * win * step(0.62, hash2(floor(cell))), night_factor);
	vec3 street = mix(vec3(0.27, 0.27, 0.265) * (0.7 + 0.6 * texture(detail_noise, r.xz * 0.6 + at.xz * 0.05).r), vec3(0.16, 0.10, 0.05), night_factor);
	float w = 0.10 + clamp(fwidth(y) * 1.5, 0.0, 1.5);
	vec3 c = mix(town, sky, smoothstep(tall - w, tall + w, y));
	c = mix(street, c, smoothstep(-w, w, y));
	// 색유리는 비친 풍경을 푸르게 물들이고, 위쪽 하늘이 옅게 겹친다
	return mix(c, c * vec3(0.80, 0.96, 1.12) + vec3(0.03, 0.055, 0.085) * (1.0 - night_factor), 0.8);
}

// 창 너머의 방: 뒷벽·옆벽·바닥·천장을 눈길이 닿는 데까지 따라가 칠한다. 등이 천장 가운데에 달려 있다
vec3 room_in(vec2 uv, vec3 ray, float pick) {
	vec3 size = vec3(3.3, 2.9, 3.4);
	vec3 p = vec3(fract(uv / size.xy) * size.xy, 0.0);
	vec3 far_wall = vec3(ray.x > 0.0 ? size.x : 0.0, ray.y > 0.0 ? size.y : 0.0, size.z);
	vec3 t = (far_wall - p) / (ray + vec3(1e-4) * sign(ray + vec3(1e-5)));
	float hit = min(t.x, min(t.y, t.z));
	vec3 h = p + ray * hit;
	vec3 paper = mix(vec3(0.80, 0.70, 0.56), mix(vec3(0.62, 0.66, 0.58), vec3(0.74, 0.60, 0.54), step(0.66, pick)), step(0.33, pick));
	vec3 c = paper;
	if (hit == t.y) c = ray.y > 0.0 ? vec3(0.86, 0.83, 0.78) : vec3(0.30, 0.20, 0.13);
	else if (hit == t.z) {
		// 뒷벽: 가구와 액자
		float slot = floor(h.x / 0.83);
		float tall = 0.7 + 1.2 * hash2(vec2(slot, pick * 31.0));
		c = mix(c, vec3(0.24, 0.15, 0.10) * (0.7 + 0.6 * hash2(vec2(slot, 5.0))), step(h.y, tall) * step(0.12, fract(h.x / 0.83)));
		c = mix(c, vec3(0.35, 0.42, 0.45), step(1.55, h.y) * step(h.y, 2.15) * step(0.4, fract(h.x / 1.65)) * step(fract(h.x / 1.65), 0.72) * step(tall, 1.4));
	}
	vec3 lamp = vec3(size.x * 0.5, size.y - 0.45, size.z * 0.5);
	float d = distance(h, lamp);
	c *= 0.22 + 1.5 / (1.0 + d * d * 0.85);
	// 커튼
	float edge = abs(fract(uv.x / 1.65) - 0.5) * 2.0;
	float drape = smoothstep(0.62, 0.66, edge) * step(0.45, hash2(vec2(floor(uv.x / 1.65), pick * 7.0)));
	return mix(c, vec3(0.78, 0.62, 0.46) * (0.55 + 0.25 * sin(uv.x * 46.0)), drape * 0.85);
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
	float shade = 1.0;
	float kt = 1.0 - smoothstep(0.35, 1.6, px);

	int kind = stuff;
	// 높은 건물의 평평한 꼭대기는 무엇으로 적혀 있든 지붕 마감이다
	if (flat_top && local_pos.y > 6.0 && (stuff == 0 || stuff == 5) && min(base.r, min(base.g, base.b)) > 0.25) { kind = 2; rough = 0.9; metal = 0.0; }
	if (kind == 1) {
		// 벽돌: 한 장 24×8cm, 줄마다 반 장씩 어긋난다
		if (wall) {
			coat(0, uv, vec2(2.0, 2.04), 1.0, base, bump, rough, shade);
			// 멀리서도 보이는 층 띠와 얼룩
			base *= 0.86 + 0.28 * texture(detail_noise, uv * vec2(0.05, 0.12)).r;
		} else if (!flat_top) {
			// 붉은 지붕은 기와
			coat(5, uv, vec2(2.6, 2.88), 1.0, base, bump, rough, shade);
		}
	} else if (kind == 2) {
		// 콘크리트·회벽: 거푸집 줄눈, 숨구멍, 빗물 자국. 바닥은 큰 판과 갈라진 금
		if (wall) {
			if (fract(floor(seed * 97.0 + 0.5) * 0.37) > 0.5) coat(2, uv, vec2(4.8), 1.0, base, bump, rough, shade);
			else coat(1, uv, vec2(4.0), 1.0, base, bump, rough, shade);
			base *= 0.92 + 0.14 * broad;
		} else if (!flat_top) {
			coat(4, uv, vec2(3.2), 1.0, base, bump, rough, shade);
		} else if (local_pos.y > 3.0) {
			// 평지붕은 새 종이처럼 희지 않다. 자갈 깐 방수지에 때가 앉는다
			base = mix(base, vec3(dot(base, vec3(0.33))) * vec3(0.62, 0.60, 0.57), 0.72);
			coat(7, uv, vec2(4.0), 1.0, base, bump, rough, shade);
			base *= 0.72 + 0.5 * broad;
		} else {
			coat(1, uv, vec2(4.0), 0.8, base, bump, rough, shade);
			float line = max(groove(uv.x, 4.0, 0.012, fw.x), groove(uv.y, 4.0, 0.012, fw.y)) * (1.0 - smoothstep(0.15, 0.9, px));
			base *= 1.0 - 0.40 * line;
		}
	} else if (kind == 3) {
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
	} else if (kind == 4) {
		// 나무판: 판마다 색이 다르고 결이 길게 흐른다
		vec2 along = wall ? uv : uv.yx;
		vec2 lean = vec2(0.0);
		coat(3, along, vec2(1.9), 1.0, base, lean, rough, shade);
		bump += wall ? lean : lean.yx;
	} else if (kind == 5) {
		// 강판: 판 이음매와 솔질한 결
		float brush = texture(detail_noise, vec2(uv.x * 0.25, uv.y * 4.0)).r;
		rough = clamp(rough + (brush - 0.5) * 0.22 + (broad - 0.5) * 0.16, 0.08, 1.0);
		float k = 1.0 - smoothstep(0.08, 0.5, px);
		base *= 1.0 - 0.28 * max(groove(uv.x, 1.5, 0.006, fw.x), groove(uv.y, 1.5, 0.006, fw.y)) * k;
		base *= 0.90 + 0.18 * mix(brush, broad, 0.5);
		coat(6, uv, vec2(3.0), 0.8 * kt, base, bump, rough, shade);
	} else if (kind == 6) {
		// 유리: 장마다 살짝 다른 기울기로 하늘을 비추고, 안쪽 블라인드와 불 켜진 방이 어렴풋이 보인다
		vec2 pane = vec2(1.35, 1.75);
		vec2 id = floor(uv / pane);
		float each = hash2(id + floor(seed * 17.0));
		bump += (vec2(each, hash2(id + 9.1)) - 0.5) * 0.045;
		float blind = smoothstep(0.55, 0.62, each) * step(1.0 - each * 0.7, fract(uv.y / pane.y));
		base = mix(base * (0.75 + 0.55 * each), vec3(0.30, 0.29, 0.26), blind * 0.55 * step(0.5, UV2.x));
		base = mix(base, vec3(dot(base, vec3(0.30, 0.45, 0.25))), 0.25);
		rough = 0.05 + 0.06 * fine;
		if (wall) base *= 1.0 - 0.6 * max(groove(uv.x, pane.x, 0.03, fw.x), groove(uv.y, pane.y, 0.03, fw.y)) * (1.0 - smoothstep(0.1, 0.6, px)) * step(0.5, UV2.x);
	} else if (kind == 7) {
		base *= 0.70 + 0.60 * mix(fine, grain, 0.6);
		bump += (vec2(grain, fine) - 0.5) * 0.9 * near;
	} else {
		// 도장면: 햇빛에 바랜 얼룩과 아주 얕은 굴곡
		base *= 0.95 + 0.10 * broad;
		rough = clamp(rough + (fine - 0.5) * 0.12, 0.08, 1.0);
		float was = rough;
		coat(6, uv, vec2(3.0), 0.55 * kt, base, bump, rough, shade);
		rough = mix(was, rough, 0.35);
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
	base *= shade;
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
		vec3 tone = mix(vec3(1.0, 0.78, 0.48), COLOR.rgb, 0.35);
		if (stuff == 6 && wall && px < 0.5) {
			vec3 in_view = -VIEW;
			vec3 ray = normalize(vec3(dot(in_view, tu), dot(in_view, tv), max(0.05, -dot(in_view, normalize(NORMAL)))));
			vec3 inside = room_in(uv + vec2(seed * 13.0, 0.0), ray, hash2(floor(uv / vec2(3.3, 2.9)) + floor(seed * 97.0 + 0.5)));
			tone = mix(inside * vec3(1.0, 0.80, 0.55) * 1.15, tone, smoothstep(0.12, 0.5, px));
		}
		EMISSION = tone * (e - 0.5) * 6.0 * night_factor * room;
	}
	else if (e > 0.0) EMISSION = COLOR.rgb * e * 7.0;
	if (stuff == 5 && wall && rough < 0.45) EMISSION += FILL * (base * 0.5 + vec3(0.05, 0.06, 0.07)) * (1.0 - night_factor) * (1.0 - dirt);
	if (stuff == 6 && wall) {
		// 위에서 내려다보면 유리벽은 하늘이 아니라 건너편 거리와 건물을 비춘다. 하늘 그림에는 그것이 없어 까맣게 보이므로 여기서 채운다
		vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		vec3 wv = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
		vec3 r = reflect(-wv, wn);
		float fres = 0.42 + 0.58 * pow(1.0 - clamp(dot(wn, wv), 0.0, 1.0), 3.0);
		EMISSION += FILL * mirror(r, at_world) * fres * (1.0 - dirt) * 0.85 * (e > 0.5 ? 1.0 - 0.6 * night_factor : 1.0);
	}
	else if (stuff == 0 && rough < 0.55) {
		// 칠한 차체: 비스듬히 볼수록 거리와 하늘이 또렷이 비친다
		vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		vec3 wv = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
		float fres = 0.045 + 0.60 * pow(1.0 - clamp(dot(wn, wv), 0.0, 1.0), 4.0);
		EMISSION += (0.35 + 0.65 * FILL) * mirror(reflect(-wv, wn), at_world) * fres * (1.0 - rough) * (1.0 - dirt);
	}
	// 햇빛은 길과 벽에 튀어 그늘에도 든다
	EMISSION += ALBEDO * vec3(0.150, 0.142, 0.128) * (1.0 - night_factor) * FILL * (wall ? 1.0 : 0.3);
	// 밤 도시: 가로등과 가게 불빛이 벽 아래쪽과 차, 나무에 번진다
	float lit = texture(tile_use, at_world.xz / (grid_size * 4.0) + 0.5).r * night_factor;
	if (lit > 0.01) {
		float pools = 0.62 + 0.38 * cos(at_world.x * 1.571) * cos(at_world.z * 1.571);
		EMISSION += ALBEDO * vec3(1.0, 0.66, 0.34) * lit * pools * exp(-max(at_world.y - 1.6, 0.0) * 0.42) * (wall ? 2.4 : 0.8);
	}
}
