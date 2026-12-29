shader_type sky;

// 물리 기반 대기 산란 + 2겹 절차적 구름 + 해/달 + 별/은하수 + 수평선 안개 통합 하늘 셰이더.
// 텍스처 없이 순수 절차적 잡음으로 구름과 별을 생성하며,
// AT_CUBEMAP_PASS 분기로 반사/주변광 큐브맵 갱신 비용을 최소화한다.

uniform vec3 sun_dir = vec3(0.45, 0.65, 0.61);
uniform vec3 moon_dir = vec3(0.70, 0.42, -0.56);

uniform vec3 zenith_color : source_color = vec3(0.08, 0.28, 0.72);
uniform vec3 mid_sky_color : source_color = vec3(0.28, 0.55, 0.89);
uniform vec3 horizon_color : source_color = vec3(0.68, 0.84, 0.96);
uniform vec3 sun_glow_color : source_color = vec3(1.00, 0.92, 0.76);
uniform vec3 anti_solar_color : source_color = vec3(0.28, 0.36, 0.55);
uniform vec3 ground_color : source_color = vec3(0.08, 0.11, 0.14);
uniform vec3 fog_color : source_color = vec3(0.68, 0.82, 0.93);

uniform float fog_horizon_blend : hint_range(0.0, 1.0) = 0.78;
uniform float sun_disk_intensity : hint_range(0.0, 60.0) = 18.0;
uniform float sun_glow_strength : hint_range(0.0, 3.0) = 0.65;
uniform float mie_eccentricity : hint_range(0.4, 0.96) = 0.80;
uniform float anti_solar_strength : hint_range(0.0, 1.0) = 0.0;

uniform float moon_disk_intensity : hint_range(0.0, 12.0) = 2.2;
uniform float moon_glow_strength : hint_range(0.0, 1.5) = 0.18;
uniform vec3 moon_color : source_color = vec3(0.90, 0.93, 1.00);

uniform float star_intensity : hint_range(0.0, 1.0) = 0.0;
uniform float milky_way_intensity : hint_range(0.0, 1.0) = 0.0;

uniform float cloud_coverage : hint_range(0.0, 1.0) = 0.40;
uniform float cloud_density : hint_range(0.0, 2.5) = 0.95;
uniform float cloud_cirrus_amount : hint_range(0.0, 1.0) = 0.34;
uniform vec3 cloud_lit_color : source_color = vec3(1.00, 0.98, 0.95);
uniform vec3 cloud_shadow_color : source_color = vec3(0.46, 0.56, 0.70);
uniform vec3 cloud_rim_color : source_color = vec3(1.00, 0.88, 0.68);
uniform vec2 cloud_wind = vec2(0.014, 0.006);
uniform float cloud_time = 0.0;

uniform float airless = 0.0;            // 1이면 달: 별이 지평선까지 또렷하고 지구가 떠 있다
uniform float sky_energy : hint_range(0.0, 4.0) = 1.0;
uniform float cubemap_energy_scale : hint_range(0.0, 2.0) = 0.85;
uniform int quality_mode = 1; // 0: 웹/가벼움, 1: iPad, 2: PC

// ----- 빠르고 이음매 없는 해시/잡음 함수 -----

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

vec3 hash33(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.xxy + p.yxx) * p.zyx);
}

float hash31(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float noise3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	vec3 u = f * f * (3.0 - 2.0 * f);
	float n000 = hash31(i + vec3(0.0, 0.0, 0.0));
	float n100 = hash31(i + vec3(1.0, 0.0, 0.0));
	float n010 = hash31(i + vec3(0.0, 1.0, 0.0));
	float n110 = hash31(i + vec3(1.0, 1.0, 0.0));
	float n001 = hash31(i + vec3(0.0, 0.0, 1.0));
	float n101 = hash31(i + vec3(1.0, 0.0, 1.0));
	float n011 = hash31(i + vec3(0.0, 1.0, 1.0));
	float n111 = hash31(i + vec3(1.0, 1.0, 1.0));
	float nx00 = mix(n000, n100, u.x);
	float nx10 = mix(n010, n110, u.x);
	float nx01 = mix(n001, n101, u.x);
	float nx11 = mix(n011, n111, u.x);
	return mix(mix(nx00, nx10, u.y), mix(nx01, nx11, u.y), u.z);
}

const mat2 FBM_ROT = mat2(vec2(0.80, -0.60), vec2(0.60, 0.80));

// 속이 비지 않고 봉긋하게 차오르는 적운용 FBM
float fbm_cloud(vec2 p, int octaves) {
	float v = 0.0;
	float a = 0.52;
	float norm = 0.0;
	for (int i = 0; i < 5; i++) {
		if (i >= octaves) {
			break;
		}
		float n = noise2(p);
		// 부드러운 곡선으로 봉긋한 덩어리감을 보강하되 고리 모양이 생기지 않게 한다
		float puffy = mix(n, smoothstep(0.15, 0.88, n), 0.35);
		v += a * puffy;
		norm += a;
		p = FBM_ROT * p * 2.07 + vec2(17.3, 9.7);
		a *= 0.49;
	}
	return v / max(norm, 0.001);
}

float fbm_cirrus(vec2 p, int octaves) {
	float v = 0.0;
	float a = 0.54;
	for (int i = 0; i < 4; i++) {
		if (i >= octaves) {
			break;
		}
		float n = noise2(p);
		v += a * (1.0 - abs(n * 2.0 - 1.0));
		p = FBM_ROT * p * 2.18 + vec2(31.1, 13.4);
		a *= 0.48;
	}
	return v;
}

// Henyey-Greenstein 전방 산란 위상 함수
float hg_phase(float cos_theta, float g) {
	float g2 = g * g;
	float denom = max(0.0001, 1.0 + g2 - 2.0 * g * cos_theta);
	return (1.0 - g2) / (4.0 * PI * pow(denom, 1.5));
}

// 기본 대기 산란 배경(본 패스와 큐브맵 패스가 공유)
vec3 compute_atmosphere(vec3 dir, vec3 sdir, vec3 mdir, bool for_cubemap) {
	float y = dir.y;
	float up = max(y, 0.0);

	// 3단 광학 깊이 곡선: 천정 -> 중층 -> 수평선
	float mid_t = pow(1.0 - up, 2.0);
	float hor_t = pow(1.0 - up, 4.8);
	vec3 sky = mix(zenith_color, mid_sky_color, mid_t);
	sky = mix(sky, horizon_color, hor_t);

	// 해 방향 미(Mie) 산란과 노을/새벽 광배
	float sun_cos = dot(dir, sdir);
	float sun_vis = smoothstep(-0.18, 0.14, sdir.y);
	float horizon_band = exp(-max(y, 0.0) * 5.8) * smoothstep(-0.08, 0.0, y);
	float sun_focus = mix(2.6, 5.5, smoothstep(0.08, -0.10, sdir.y));
	float sun_side = pow(clamp(sun_cos * 0.5 + 0.5, 0.0, 1.0), sun_focus);

	float mie = hg_phase(sun_cos, mie_eccentricity);
	float mie_clamped = min(mie, for_cubemap ? 1.4 : 4.2);
	sky += sun_glow_color * mie_clamped * sun_glow_strength * sun_vis * 0.30;

	float low_sun = smoothstep(0.42, -0.02, sdir.y) * smoothstep(-0.20, -0.05, sdir.y);
	sky += sun_glow_color * horizon_band * sun_side * low_sun * (for_cubemap ? 0.32 : 0.85);

	// 해 반대쪽 지평선(비너스 띠 / 지구 그림자)
	if (anti_solar_strength > 0.001) {
		float anti_side = pow(clamp(-sun_cos * 0.5 + 0.5, 0.0, 1.0), 2.2);
		float belt = smoothstep(0.0, 0.16, up) * exp(-up * 7.0);
		sky = mix(sky, anti_solar_color, belt * anti_side * anti_solar_strength * 0.58);
	}

	// 달 주위 절제된 달무리(밤하늘 전체가 뿌옇게 뜨지 않게 좁게 집중한다)
	float moon_vis = smoothstep(-0.04, 0.14, mdir.y);
	float moon_cos = dot(dir, mdir);
	float moon_halo = pow(clamp(moon_cos, 0.0, 1.0), 36.0) * 0.38 + pow(clamp(moon_cos, 0.0, 1.0), 140.0) * 0.55;
	sky += moon_color * moon_halo * moon_glow_strength * moon_vis * (for_cubemap ? 0.15 : 0.78);

	// 지평선 아래 반구: 원거리 바다 끝(-0.045)까지는 수평선 색을 유지해 검은 띠를 막는다
	if (y < -0.045) {
		float down = smoothstep(-0.045, -0.28, y);
		sky = mix(horizon_color, ground_color, down);
	}

	return max(sky, vec3(0.0));
}

// 3D 셀 기반 별자리(극점 왜곡·이음매 없음)
vec3 compute_stars(vec3 dir, float t, float gal_band) {
	float hor_fade = max(smoothstep(0.04, 0.25, dir.y), airless);
	if (hor_fade <= 0.001) {
		return vec3(0.0);
	}
	vec3 stars = vec3(0.0);

	// 1겹: 밝은 주성
	vec3 p1 = dir * 150.0;
	vec3 id1 = floor(p1);
	vec3 rnd1 = hash33(id1);
	if (rnd1.x > 0.855) {
		vec3 center1 = id1 + 0.16 + rnd1 * 0.68;
		float d1 = length(p1 - center1);
		float mag1 = pow(clamp((rnd1.x - 0.855) / 0.145, 0.0, 1.0), 2.1);
		float rad1 = mix(0.080, 0.155, mag1);
		float core1 = smoothstep(rad1, 0.0, d1);
		float twinkle1 = 0.84 + 0.16 * sin(t * (1.8 + rnd1.y * 2.6) + rnd1.z * 62.83);
		vec3 scol1 = mix(vec3(0.76, 0.87, 1.0), vec3(1.0, 0.90, 0.74), rnd1.z);
		stars += scol1 * core1 * (0.42 + 1.45 * mag1) * twinkle1;
	}

	// 2겹: 은하수 주변에 더 촘촘하게 깔리는 미세 배경 별
	vec3 p2 = dir * 320.0;
	vec3 id2 = floor(p2);
	vec3 rnd2 = hash33(id2 + 19.7);
	float thresh2 = mix(0.85, 0.68, gal_band * milky_way_intensity);
	if (rnd2.y > thresh2) {
		vec3 center2 = id2 + 0.18 + rnd2 * 0.64;
		float d2 = length(p2 - center2);
		float core2 = smoothstep(0.12, 0.0, d2);
		float mag2 = pow(clamp((rnd2.y - thresh2) / (1.0 - thresh2), 0.0, 1.0), 1.7);
		vec3 scol2 = mix(vec3(0.78, 0.88, 1.0), vec3(1.0, 0.94, 0.84), rnd2.x);
		stars += scol2 * core2 * (0.16 + 0.56 * mag2);
	}

	return stars * hor_fade * star_intensity;
}

// 달에서 본 지구: 바다, 땅, 구름, 해가 비추는 쪽만 밝은 반쪽
vec3 earth_in_sky(vec3 dir, vec3 sdir, inout float cover) {
	vec3 e = normalize(vec3(-0.62, 0.125, -0.77));
	float r = 0.075;
	vec3 x = normalize(cross(vec3(0.0, 1.0, 0.0), e));
	vec3 y = cross(e, x);
	vec2 p = vec2(dot(dir, x), dot(dir, y)) / r;
	float d = length(p);
	if (dot(dir, e) < 0.0 || d > 1.35) return vec3(0.0);
	float halo = exp(-max(d - 1.0, 0.0) * 16.0) * 0.35;
	cover = 1.0 - smoothstep(0.985, 1.01, d);
	if (d >= 1.0) return vec3(0.22, 0.46, 0.95) * halo;
	vec3 n = x * p.x + y * p.y - e * sqrt(1.0 - d * d);
	vec3 q = n * 2.1 + vec3(3.7, 1.2, 5.1);
	float land = smoothstep(0.50, 0.56, noise3(q) * 0.62 + noise3(q * 2.7) * 0.28 + noise3(q * 6.0) * 0.10);
	float swirl = noise3(n * 3.6 + noise3(n * 2.2) * 2.4);
	float cloud = smoothstep(0.52, 0.74, swirl * 0.7 + noise3(n * 9.0) * 0.3);
	float lat = abs(dot(n, normalize(vec3(0.2, 0.95, 0.1))));
	vec3 col = mix(vec3(0.015, 0.075, 0.24), mix(vec3(0.10, 0.17, 0.05), vec3(0.30, 0.22, 0.11), noise3(q * 1.7)), land);
	col = mix(col, vec3(0.80), smoothstep(0.86, 0.93, lat));
	col = mix(col, vec3(0.88), cloud * 0.85);
	float lit = smoothstep(-0.08, 0.35, dot(n, normalize(-e * 0.55 - x * 0.72 + y * 0.42)));
	col *= 0.02 + 1.15 * lit;
	col += vec3(0.16, 0.36, 0.80) * pow(d, 5.0) * 0.55 * lit;
	return col;
}

// 기울어진 은하수 띠 + 중앙 암흑 성운(Great Rift)
vec3 compute_milky_way(vec3 dir, out float out_band) {
	out_band = 0.0;
	if (milky_way_intensity <= 0.001 || dir.y <= 0.02) {
		return vec3(0.0);
	}
	float hor_fade = smoothstep(0.06, 0.30, dir.y);
	// 밤하늘을 사선으로 가로지르며 달과 겹치지 않는 각도로 배치한다
	vec3 gal_n = normalize(vec3(-0.46, 0.50, -0.73));
	vec3 gal_u = normalize(cross(vec3(0.0, 1.0, 0.0), gal_n));
	vec3 gal_v = cross(gal_n, gal_u);

	float lat = dot(dir, gal_n);
	float lon = atan(dot(dir, gal_v), dot(dir, gal_u));
	float band = exp(-lat * lat * 16.0);
	out_band = band * hor_fade;
	if (band < 0.01) {
		return vec3(0.0);
	}

	vec3 gp = vec3(lon * 2.8, lat * 6.5, dir.y * 2.2);
	float n1 = noise3(gp * 1.6);
	float n2 = noise3(gp * 3.6 + vec3(5.2, 1.7, 8.3));
	float cloud = smoothstep(0.24, 0.82, n1 * 0.60 + n2 * 0.40);

	// 중앙 먼지 띠
	float rift = exp(-lat * lat * 90.0) * smoothstep(0.26, 0.68, noise3(gp * 2.8 + vec3(11.0, 3.0, 4.0)));
	float density = band * cloud * (1.0 - rift * 0.68);

	vec3 mw_col = mix(vec3(0.28, 0.38, 0.66), vec3(0.76, 0.72, 0.64), band * n2 * 0.50);
	return mw_col * density * 0.14 * milky_way_intensity * hor_fade;
}

// 2겹 절차적 구름: 상층 새털구름 + 중하층 적운/층적운(꽉 찬 뭉게구름 + 자체 음영 + 은빛 가장자리)
void compute_clouds(vec3 dir, vec3 sdir, vec3 mdir, float t, out vec3 out_col, out float out_alpha) {
	out_col = vec3(0.0);
	out_alpha = 0.0;
	if (dir.y <= 0.008 || (cloud_coverage <= 0.01 && cloud_cirrus_amount <= 0.01)) {
		return;
	}

	float hor_fade = smoothstep(0.015, 0.16, dir.y);
	vec3 light_dir = sdir.y > -0.06 ? sdir : mdir;
	float cos_l = dot(dir, light_dir);

	int cum_oct = quality_mode == 0 ? 4 : 5;
	int cir_oct = quality_mode == 0 ? 2 : 3;

	// --- 2겹째: 상층 새털구름(Cirrus) ---
	float cirrus_a = 0.0;
	vec3 cirrus_col = vec3(0.0);
	if (cloud_cirrus_amount > 0.01) {
		float h_dist = 1.0 / (dir.y + 0.105);
		vec2 c_uv = dir.xz * h_dist * 0.72 + cloud_wind * t * 1.45;
		vec2 stretch_uv = vec2(c_uv.x * 1.85 + c_uv.y * 0.58, c_uv.y * 0.68 - c_uv.x * 0.22);
		float cn = fbm_cirrus(stretch_uv, cir_oct);
		cirrus_a = smoothstep(0.57, 0.88, cn) * cloud_cirrus_amount * 0.40 * hor_fade;
		float silver_c = pow(clamp(cos_l * 0.5 + 0.5, 0.0, 1.0), 4.0);
		cirrus_col = mix(cloud_lit_color, cloud_rim_color, silver_c * 0.55);
	}

	// --- 1겹째: 중하층 적운/층적운(Cumulus / Stratus) ---
	float cum_a = 0.0;
	vec3 cum_col = vec3(0.0);
	if (cloud_coverage > 0.01) {
		float c_dist = 1.0 / (dir.y + 0.19);
		vec2 uv = dir.xz * c_dist * 1.18 + cloud_wind * t;

		vec2 warp = vec2(noise2(uv * 0.80 + vec2(3.1, 7.4)), noise2(uv * 0.80 + vec2(9.2, 2.8))) - 0.5;
		vec2 wuv = uv + warp * 0.34;

		// 속이 꽉 찬 적운 본체(macro + detail) + 고주파 가장자리 침식
		float macro = fbm_cloud(wuv * 0.62, 3);
		float detail = fbm_cloud(wuv * 1.65 + vec2(4.2, -2.7), cum_oct);
		float erode = noise2(wuv * 4.1 - cloud_wind * t * 1.5);

		float base_shape = macro * 0.64 + detail * 0.36;
		float thresh = mix(0.66, 0.22, cloud_coverage);
		float soft = mix(0.18, 0.26, cloud_coverage);
		float raw = smoothstep(thresh, thresh + soft, base_shape);
		float carved = clamp(raw - (1.0 - erode) * 0.20 * (1.0 - raw * 0.72), 0.0, 1.0);
		cum_a = clamp(carved * (0.95 + cloud_density * 0.42), 0.0, 1.0) * hor_fade;

		if (cum_a > 0.002) {
			vec2 l_step = light_dir.xz / max(abs(light_dir.y) + 0.42, 0.42);
			l_step = normalize(l_step + vec2(0.0001)) * 0.22;
			vec2 luv = wuv + l_step;
			float n_lit1 = fbm_cloud(luv * 0.62, 3) * 0.64 + fbm_cloud(luv * 1.65 + vec2(4.2, -2.7), 3) * 0.36;
			float occ = smoothstep(thresh - 0.05, thresh + soft + 0.08, n_lit1);
			if (quality_mode >= 2) {
				vec2 luv2 = wuv + l_step * 2.2;
				float n_lit2 = fbm_cloud(luv2 * 0.62, 2) * 0.65 + fbm_cloud(luv2 * 1.65 + vec2(4.2, -2.7), 3) * 0.35;
				occ = occ * 0.62 + smoothstep(thresh - 0.05, thresh + soft + 0.10, n_lit2) * 0.38;
			}

			// Beer-Lambert 투과 + 상단 입체 하이라이트 + 은빛 가장자리
			float density_shade = mix(occ, max(occ, carved * 0.70), 0.38);
			float lit_amount = clamp(exp(-density_shade * (1.10 + cloud_density * 0.48)) * 1.18, 0.0, 1.0);
			float top_highlight = smoothstep(0.40, 0.88, detail) * 0.20 * (1.0 - occ * 0.55);
			lit_amount = clamp(lit_amount + top_highlight, 0.0, 1.0);

			float horizon_lift = smoothstep(0.30, 0.0, max(sdir.y, -0.08)) * smoothstep(-0.16, -0.02, sdir.y);
			float hg = hg_phase(cos_l, 0.66);
			float rim = min(hg, 1.9) * (1.0 - cum_a * 0.55) * (0.38 + 0.62 * lit_amount);

			cum_col = mix(cloud_shadow_color, cloud_lit_color, lit_amount);
			cum_col += cloud_rim_color * rim * 0.40;
			cum_col = mix(cum_col, cloud_rim_color * 0.95, horizon_lift * pow(clamp(cos_l * 0.5 + 0.5, 0.0, 1.0), 3.2) * 0.46);
		}
	}

	float total_a = cum_a + cirrus_a * (1.0 - cum_a);
	if (total_a > 0.001) {
		out_col = (cum_col * cum_a + cirrus_col * cirrus_a * (1.0 - cum_a)) / total_a;
	}
	out_alpha = clamp(total_a, 0.0, 1.0);
}

void sky() {
	vec3 dir = normalize(EYEDIR);
	vec3 sdir = normalize(sun_dir);
	vec3 mdir = normalize(moon_dir);

	// 반사/주변광 큐브맵 패스: 구름 잡음·별을 생략해 빠르고 깜빡임 없는 반사광을 제공한다
	if (AT_CUBEMAP_PASS) {
		vec3 env_col = compute_atmosphere(dir, sdir, mdir, true);
		if (dir.y > 0.0) {
			float overcast = smoothstep(0.35, 0.95, cloud_coverage) * smoothstep(0.0, 0.25, dir.y);
			vec3 avg_cloud = mix(cloud_shadow_color, cloud_lit_color, 0.48);
			env_col = mix(env_col, avg_cloud, overcast * 0.65);
		}
		float h_fog = exp(-max(dir.y, 0.0) * 9.0) * smoothstep(-0.22, -0.04, dir.y) * fog_horizon_blend;
		env_col = mix(env_col, fog_color, h_fog);
		COLOR = env_col * sky_energy * cubemap_energy_scale;
	} else {
		float t = TIME + cloud_time;
		vec3 col = compute_atmosphere(dir, sdir, mdir, false);

		// 별과 은하수(밤·황혼·새벽 직전)
		if (star_intensity > 0.001 && dir.y > 0.0) {
			float gal_band;
			col += compute_milky_way(dir, gal_band);
			col += compute_stars(dir, t, gal_band);
		}
		if (airless > 0.5) {
			float cover = 0.0;
			vec3 globe = earth_in_sky(dir, sdir, cover);
			col = col * (1.0 - cover) + globe;
		}

		// 해 원반(주변부 감광 포함)
		float sun_above = smoothstep(-0.025, 0.035, sdir.y);
		if (sun_above > 0.001 && sun_disk_intensity > 0.001 && dir.y > -0.02) {
			float sun_cos = dot(dir, sdir);
			float sun_r = 0.023;
			float sun_edge = cos(sun_r);
			if (sun_cos > sun_edge - 0.008) {
				float u = clamp((sun_cos - sun_edge) / (1.0 - sun_edge), 0.0, 1.0);
				float limb = sqrt(u);
				float disk = smoothstep(sun_edge - 0.0008, sun_edge + 0.0005, sun_cos);
				col += sun_glow_color * disk * (0.45 + 0.55 * limb) * sun_disk_intensity * sun_above;
			}
		}

		// 달 원반(표면 바다 무늬 + 가산 상한 합성으로 과도한 번짐 없이 선명하게 표현)
		float moon_above = smoothstep(-0.01, 0.06, mdir.y);
		if (moon_above > 0.001 && moon_disk_intensity > 0.001 && dir.y > 0.0) {
			float moon_cos = dot(dir, mdir);
			float moon_r = 0.0175;
			float moon_edge = cos(moon_r);
			if (moon_cos > moon_edge - 0.003) {
				float disk = smoothstep(moon_edge - 0.0005, moon_edge + 0.0004, moon_cos);
				float u = clamp((moon_cos - moon_edge) / (1.0 - moon_edge), 0.0, 1.0);
				float maria = noise3(dir * 115.0) * 0.65 + noise3(dir * 240.0) * 0.35;
				float surface = mix(0.62, 1.06, smoothstep(0.28, 0.72, maria));
				float limb = 0.70 + 0.30 * sqrt(u);
				vec3 moon_val = moon_color * surface * limb * moon_disk_intensity * moon_above;
				col = mix(col, max(col, moon_val), disk);
			}
		}

		// 두 겹 구름 합성
		vec3 cloud_col;
		float cloud_a;
		compute_clouds(dir, sdir, mdir, t, cloud_col, cloud_a);
		col = mix(col, cloud_col, cloud_a);

		// 수평선 안개 띠: 원거리 바다 끝(-0.04)부터 하늘 하단까지 연속적으로 안개 색과 이어진다
		float h_above = max(dir.y, 0.0);
		float fog_band = exp(-h_above * mix(10.5, 4.8, fog_horizon_blend)) * smoothstep(-0.24, -0.04, dir.y);
		float sun_haze = pow(clamp(dot(dir, sdir) * 0.5 + 0.5, 0.0, 1.0), 3.5) * smoothstep(-0.15, 0.25, sdir.y);
		vec3 h_fog_col = mix(fog_color, sun_glow_color * 0.88, sun_haze * 0.20 * (1.0 - cloud_coverage * 0.65));
		col = mix(col, h_fog_col, fog_band * fog_horizon_blend);

		COLOR = col * sky_energy;
	}
}
