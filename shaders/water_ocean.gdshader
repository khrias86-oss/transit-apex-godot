shader_type spatial;
// ambient_light_disabled: 밤 환경광(#6f93cf)으로 바다가 땅보다 밝게 빛나는 문제와
// 모바일·웹 간 IBL 편차를 막고, 시간대별 하늘 반사·안개를 light()에서 일관되게 제어한다.
render_mode blend_mix, depth_draw_opaque, cull_back, ambient_light_disabled;

// 바다 셰이더. 화면·깊이 복사 대신 미리 구운 height_map으로 수심을 계산해
// 모바일(타일 GPU)과 웹(gl_compatibility) 양쪽에서 가볍고 동일하게 동작한다.
global uniform float night_factor;
uniform sampler2D height_map : filter_linear, repeat_disable;
uniform sampler2D normal_map_a : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_map_b : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D foam_map : filter_linear_mipmap, repeat_enable;

uniform vec2 map_size = vec2(136.0);
// 순수 물 본체 색상 (하늘 반사는 light()에서 시간대별로 덧입히므로 본체는 깊고 맑게 유지)
uniform vec3 shallow_color : source_color = vec3(0.15, 0.40, 0.38);
uniform vec3 bay_color : source_color = vec3(0.066, 0.300, 0.365);
uniform vec3 deep_color : source_color = vec3(0.036, 0.178, 0.275);
uniform vec3 foam_color : source_color = vec3(0.84, 0.89, 0.92);

// 시간대별 하늘 반사색 & 수평선 안개색 (필요 시 외부에서 uniform으로 직접 연결 가능)
uniform vec3 day_horizon_color : source_color = vec3(0.64, 0.76, 0.86);
uniform vec3 day_zenith_color : source_color = vec3(0.27, 0.42, 0.58);
uniform vec3 day_fog_color : source_color = vec3(0.64, 0.73, 0.81);

uniform vec3 sunset_horizon_color : source_color = vec3(0.86, 0.52, 0.26);
uniform vec3 sunset_zenith_color : source_color = vec3(0.12, 0.22, 0.40);
uniform vec3 sunset_fog_color : source_color = vec3(0.72, 0.50, 0.37);
uniform vec3 sunset_body_color : source_color = vec3(0.08, 0.21, 0.35);
uniform vec3 sunset_path_color : source_color = vec3(1.0, 0.68, 0.26);

uniform vec3 night_horizon_color : source_color = vec3(0.28, 0.32, 0.38);
uniform vec3 night_zenith_color : source_color = vec3(0.14, 0.18, 0.24);
uniform vec3 night_fog_color : source_color = vec3(0.24, 0.27, 0.32);
uniform vec3 night_body_color : source_color = vec3(0.18, 0.22, 0.28);
uniform vec3 moon_glint_color : source_color = vec3(0.86, 0.90, 0.96);

uniform float wave_speed = 1.0;

varying vec3 v_world_pos;
varying float v_wave_crest;
varying float v_horizon_fog;

// 지수 트로코이드 파도 한 줄(날카로운 마루와 넓은 골).
// 반환: x = 높이 기여, yz = 월드 XZ 기울기(dH/dx, dH/dz)
vec3 eval_wave(vec2 p, vec2 dir, float freq, float speed, float amp, float t, inout vec2 warp) {
	float ph = dot(p + warp, dir) * freq + t * speed;
	float s = sin(ph);
	float c = cos(ph);
	float w = exp(s - 1.0);
	warp -= dir * (c * w * amp * 1.35);
	float dh = c * w * freq * amp;
	return vec3((w - 0.368) * amp, dir.x * dh, dir.y * dh);
}

// 방향·파장이 불규칙한 6개 파도(직교 쌍 배제 + 비조화 파장 + 광역 노이즈 왜곡).
// 원거리일수록 진폭을 줄여 격자무늬 반복이 생기지 않게 한다.
vec3 sample_ocean_waves(vec2 p, float t, float far_damp, float mid_damp, float near_damp) {
	vec2 bend = texture(normal_map_a, p * 0.0040 + vec2(0.0012, -0.0008) * t).xy * 2.0 - 1.0;
	vec2 pw = p + bend * 12.5;

	vec2 warp = vec2(0.0);
	vec3 acc = vec3(0.0);
	// 1. 주 대양 너울 (22°, 파장 ~76m)
	acc += eval_wave(pw, vec2(0.927, 0.375), 0.083, 0.88, 0.62 * far_damp, t, warp);
	// 2. 편향 너울 (53°, 파장 ~46m)
	acc += eval_wave(pw, vec2(0.602, 0.799), 0.137, 1.06, 0.40 * far_damp, t, warp);
	// 3. 사선 중형 너울 (-19°, 파장 ~28.7m)
	acc += eval_wave(pw, vec2(0.946, -0.326), 0.219, 1.32, 0.24 * mid_damp, t, warp);
	// 4. 완만한 교차 너울 (108°, 파장 ~18.1m)
	acc += eval_wave(pw, vec2(-0.309, 0.951), 0.347, 1.58, 0.14 * mid_damp, t, warp);
	// 5. 근중거리 풍랑 (-58°, 파장 ~11.2m)
	acc += eval_wave(pw, vec2(0.530, -0.848), 0.563, 1.98, 0.082 * near_damp, t, warp);
	// 6. 단파 잔풍랑 (141°, 파장 ~6.85m)
	acc += eval_wave(pw, vec2(-0.777, 0.629), 0.917, 2.45, 0.046 * near_damp, t, warp);
	return acc;
}

// 높이맵은 성긴 격자라 그대로 읽으면 물가 선이 각진다. 네 번 읽어 부드럽게 잇는다(B-스플라인)
float smooth_height(vec2 uv) {
	vec2 size = vec2(textureSize(height_map, 0));
	vec2 st = uv * size - 0.5;
	vec2 f = fract(st);
	vec2 b = st - f;
	vec2 f2 = f * f;
	vec2 f3 = f2 * f;
	vec2 w0 = (1.0 - f) * (1.0 - f) * (1.0 - f) / 6.0;
	vec2 w1 = (4.0 - 6.0 * f2 + 3.0 * f3) / 6.0;
	vec2 w3 = f3 / 6.0;
	vec2 w2 = 1.0 - w0 - w1 - w3;
	vec2 g0 = w0 + w1;
	vec2 g1 = w2 + w3;
	vec2 p0 = (b + w1 / g0 - 0.5) / size;
	vec2 p1 = (b + w3 / g1 + 1.5) / size;
	return mix(mix(textureLod(height_map, p1, 0.0).r, textureLod(height_map, vec2(p0.x, p1.y), 0.0).r, g0.x),
		mix(textureLod(height_map, vec2(p1.x, p0.y), 0.0).r, textureLod(height_map, p0, 0.0).r, g0.x), g0.y);
}

float sample_depth_lod(vec2 world_xz, float water_y) {
	vec2 uv = world_xz / map_size + 0.5;
	float inside = smoothstep(0.0, 0.035, uv.x) * smoothstep(0.0, 0.035, 1.0 - uv.x)
		* smoothstep(0.0, 0.035, uv.y) * smoothstep(0.0, 0.035, 1.0 - uv.y);
	float terrain_h = textureLod(height_map, clamp(uv, vec2(0.0), vec2(1.0)), 0.0).r;
	return mix(2.2, max(0.0, water_y - terrain_h), inside);
}

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float t = TIME * wave_speed;
	float v_depth = sample_depth_lod(wp.xz, wp.y);
	float cam_d = length(CAMERA_POSITION_WORLD - wp);
	float v_far_damp = 1.0 - 0.68 * smoothstep(75.0, 290.0, cam_d);
	float shore_damp = smoothstep(0.10, 1.0, v_depth);
	vec2 warp = vec2(0.0);
	float h = 0.0;
	h += eval_wave(wp.xz, vec2(0.927, 0.375), 0.083, 0.88, 0.095 * v_far_damp, t, warp).x;
	h += eval_wave(wp.xz, vec2(0.602, 0.799), 0.137, 1.06, 0.065 * v_far_damp, t, warp).x;
	h += eval_wave(wp.xz, vec2(0.946, -0.326), 0.219, 1.32, 0.038 * v_far_damp, t, warp).x;
	h += eval_wave(wp.xz, vec2(-0.309, 0.951), 0.347, 1.58, 0.022 * v_far_damp, t, warp).x;
	VERTEX.y += h * shore_damp;
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_wave_crest = clamp(h * 4.5 + 0.35, 0.0, 1.0) * shore_damp;
	// 섬 주변 바다는 맑게 남기고 원거리 외해(185~375m)부터 서서히 안개 색으로 섞인다
	v_horizon_fog = smoothstep(420.0, 1150.0, cam_d) * (1.0 - smoothstep(0.35, 0.65, (CAMERA_POSITION_WORLD.y - wp.y) / max(1.0, cam_d)));
}

void fragment() {
	vec2 p = v_world_pos.xz;
	float t = TIME * wave_speed;
	float cam_dist = length(CAMERA_POSITION_WORLD - v_world_pos);

	// 거리에 따른 진폭 감쇠: 가까울수록 잔물결 또렷, 멀수록 진폭을 줄여 격자 반복·노이즈 제거
	float far_damp = 1.0 - 0.64 * smoothstep(75.0, 290.0, cam_dist);
	float mid_damp = 1.0 - 0.82 * smoothstep(55.0, 215.0, cam_dist);
	float near_damp = 1.0 - smoothstep(22.0, 118.0, cam_dist);
	float close_crisp = 1.0 - smoothstep(14.0, 72.0, cam_dist);

	// 1. 지형 높이맵 기반 수심 계산
	vec2 h_uv = p / map_size + 0.5;
	float inside = smoothstep(0.0, 0.04, h_uv.x) * smoothstep(0.0, 0.04, 1.0 - h_uv.x)
		* smoothstep(0.0, 0.04, h_uv.y) * smoothstep(0.0, 0.04, 1.0 - h_uv.y);
	float terrain_h = smooth_height(clamp(h_uv, vec2(0.0), vec2(1.0)));
	float depth = mix(2.2, max(0.0, v_world_pos.y - terrain_h), inside);

	// 2. 방향·파장이 불규칙한 6개 파도 기울기 계산
	vec3 wave = sample_ocean_waves(p, t, far_damp, mid_damp, near_damp);
	float wave_h = wave.x;
	vec2 swell_grad = wave.yz;

	// 3. 잔물결 법선 두 겹 (능선형 512px 밉맵 법선 + 바람 방향 이방성 신장으로 또렷한 앞뒤 물결면 구현)
	mat2 rot_a = mat2(vec2(0.906, -0.423), vec2(0.423, 0.906));   // 25°
	mat2 rot_b = mat2(vec2(0.799, 0.602), vec2(-0.602, 0.799));   // -37°
	vec2 stretch_a = vec2(1.0, 1.60);
	vec2 stretch_b = vec2(1.0, 1.45);
	vec2 uv_a = (rot_a * (p * 0.068)) * stretch_a + vec2(0.022, 0.015) * t;
	vec3 na = texture(normal_map_a, uv_a).xyz * 2.0 - 1.0;
	vec2 uv_b = (rot_b * (p * 0.165)) * stretch_b + vec2(-0.030, 0.022) * t + na.xy * 0.020;
	vec3 nb = texture(normal_map_b, uv_b).xyz * 2.0 - 1.0;

	vec2 grad_a = transpose(rot_a) * ((na.xy * stretch_a) / max(na.z, 0.40));
	vec2 grad_b = transpose(rot_b) * ((nb.xy * stretch_b) / max(nb.z, 0.40));

	float calm_shore = smoothstep(0.02, 0.25, depth);
	vec2 total_grad = swell_grad * mix(0.28, 1.0, calm_shore)
		+ grad_a * (0.30 * mid_damp + 0.12 * close_crisp + 0.04 * far_damp) * mix(0.45, 1.0, calm_shore)
		+ grad_b * (0.24 * near_damp + 0.14 * close_crisp) * calm_shore;
	vec3 world_n = normalize(vec3(-total_grad.x, 1.0, -total_grad.y));

	// 4. 수심에 따른 순수 물 본체 색상 (얕은 옥색 → 연안 청록 → 깊은 남색)
	float shallow_w = 1.0 - smoothstep(0.06, 0.90, depth);
	float deep_w = smoothstep(1.30, 2.05, depth);
	vec3 water_col = mix(bay_color, deep_color, deep_w);
	water_col = mix(water_col, shallow_color, shallow_w * shallow_w * 0.86 + shallow_w * 0.14);

	float crest_factor = clamp(wave_h * 1.05 + 0.5, 0.0, 1.0);
	water_col *= mix(0.90, 1.14, crest_factor);

	// 5. 흰 테두리 대신 물가로 밀려오는 얇고 끊어진 거품 (서프 리본 + 레이스 포말)
	float fn_macro = texture(foam_map, p * 0.025 + vec2(0.007, -0.005) * t).r;
	float fn_a = texture(foam_map, p * 0.13 + vec2(0.016, 0.011) * t).r;
	float fn_b = texture(foam_map, p * 0.28 - vec2(0.013, 0.020) * t).r;
	float foam_lace = fn_a * 0.60 + fn_b * 0.40;

	float d_warp = depth + (fn_a - 0.5) * 0.55 + (fn_macro - 0.5) * 0.9 + wave_h * 0.08;
	float surf_zone = smoothstep(0.03, 0.12, depth) * (1.0 - smoothstep(0.28, 0.66, depth));
	float phase_1 = fract(d_warp * 2.2 + t * 0.34 + fn_macro * 0.65);
	float ribbon_1 = smoothstep(0.02, 0.10, phase_1) * (1.0 - smoothstep(0.10, 0.25, phase_1));
	float phase_2 = fract(d_warp * 2.2 + t * 0.34 + 0.50 + fn_macro * 0.65);
	float ribbon_2 = smoothstep(0.02, 0.08, phase_2) * (1.0 - smoothstep(0.08, 0.20, phase_2)) * 0.55;

	float coast_var = smoothstep(0.18, 0.78, fn_macro);
	float rolling_foam = max(ribbon_1, ribbon_2) * surf_zone;
	rolling_foam *= smoothstep(0.46, 0.80, foam_lace + rolling_foam * 0.16) * mix(0.05, 1.0, coast_var);

	float lip_band = smoothstep(0.02, 0.06, depth) * (1.0 - smoothstep(0.07, 0.14, depth));
	float lip_foam = lip_band * smoothstep(0.55, 0.82, foam_lace) * mix(0.15, 0.75, coast_var) * 0.48;

	float whitecap = smoothstep(0.82, 0.97, crest_factor)
		* smoothstep(0.66, 0.88, foam_lace)
		* smoothstep(1.30, 1.90, depth) * far_damp * 0.16;

	float foam = clamp(rolling_foam * 0.62 + lip_foam + whitecap, 0.0, 0.74);

	NORMAL = normalize((VIEW_MATRIX * vec4(world_n, 0.0)).xyz);
	ALBEDO = mix(water_col, foam_color, foam);

	// 물가는 모래와 자연스럽게 섞이고, 외해 수평선(215~392m)은 실제 하늘로 서서히 녹아 칼같은 띠 제거
	float base_alpha = smoothstep(0.0, 0.11, depth) * mix(0.42, 1.0, smoothstep(0.08, 0.90, depth));
	float alpha_body = clamp(base_alpha + foam * 0.62, 0.0, 1.0);
	float open_ocean_mask = 1.0 - inside;
	float horizon_fade = 1.0 - smoothstep(900.0, 1280.0, cam_dist) * open_ocean_mask;
	// 지도 둘레에는 바다 밑바닥이 없다. 그대로 비치면 먼 바다에 네모난 경계가 보인다
	vec2 past = abs(p) - map_size * 0.5;
	ALPHA = mix(alpha_body, 1.0, smoothstep(0.0, 26.0, max(past.x, past.y))) * mix(horizon_fade, 1.0, smoothstep(0.35, 0.65, (CAMERA_POSITION_WORLD.y - v_world_pos.y) / max(1.0, cam_dist)));

	ROUGHNESS = mix(0.10, 0.82, foam);
	SPECULAR = 0.0;
	METALLIC = 0.0;
}

void light() {
	vec3 n = normalize(NORMAL);
	vec3 v = normalize(VIEW);
	vec3 l = normalize(LIGHT);
	vec3 h = normalize(l + v);

	float ndotl = max(dot(n, l), 0.0);
	float ndotv = max(dot(n, v), 0.001);
	float ndoth = max(dot(n, h), 0.0);
	float vdoth = max(dot(v, h), 0.0);

	float foam_w = smoothstep(0.18, 0.72, ROUGHNESS);
	float water_w = 1.0 - foam_w;

	// 물리 프레넬(물 굴절률 1.333, F0 = 0.02):
	// 앞면(카메라 쪽 잔물결 면)은 어두운 물 본체, 뒷면(기울어진 면)은 하늘 반사가 또렷이 대비된다
	float fres = 0.02 + 0.98 * pow(1.0 - ndotv, 4.6);

	if (LIGHT_IS_DIRECTIONAL) {
		// 모바일(선형)과 웹(sRGB) 양쪽에서 낮·노을·밤을 동일하게 판별하는 임계값
		float rb_sum = max(LIGHT_COLOR.r + LIGHT_COLOR.b, 0.001);
		float night_w = max(night_factor, smoothstep(0.06, 0.24, (LIGHT_COLOR.b - LIGHT_COLOR.r) / rb_sum));
		float sunset_w = smoothstep(0.18, 0.42, (LIGHT_COLOR.r - LIGHT_COLOR.b) / rb_sum);
		float day_w = clamp(1.0 - night_w - sunset_w, 0.0, 1.0);

		vec3 world_n = normalize((INV_VIEW_MATRIX * vec4(n, 0.0)).xyz);
		vec3 world_v = normalize((INV_VIEW_MATRIX * vec4(v, 0.0)).xyz);
		vec3 world_l = normalize((INV_VIEW_MATRIX * vec4(l, 0.0)).xyz);
		vec3 refl = reflect(-world_v, world_n);

		// gl_compatibility(sRGB 파이프라인)과 mobile(선형 HDR 파이프라인)의 밝기 곡선 차이를 보정
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
		float night_body_mul = 0.45;
		float night_refl_mul = 0.24;
		float sunset_refl_mul = 0.30;
		float day_refl_mul = 0.62;
		float day_body_mul = 1.75;
		float fog_gain = 0.0;
		float fog_luma_scale = 0.65;
#else
		float night_body_mul = 1.15;
		float night_refl_mul = 0.58;
		float sunset_refl_mul = 0.56;
		float day_refl_mul = 0.78;
		float day_body_mul = 1.15;
		float fog_gain = 0.68;
		float fog_luma_scale = 0.96;
#endif

		// 1. 시간대별 하늘 반사색
		vec3 hor_col = day_horizon_color * day_w + sunset_horizon_color * sunset_w + night_horizon_color * night_w;
		vec3 zen_col = day_zenith_color * day_w + sunset_zenith_color * sunset_w + night_zenith_color * night_w;

		vec2 refl_xz = normalize(refl.xz + vec2(0.0001));
		vec2 sun_xz = normalize(world_l.xz + vec2(0.0001));
		float sun_az = max(dot(refl_xz, sun_xz), 0.0);

		// 노을은 수평선 부근에만 주황빛을 집중시키고 위쪽 반사는 짙은 황혼 남색으로 떨어뜨린다
		float sky_pow = mix(0.62, 0.44, sunset_w);
		float sky_t = pow(clamp(refl.y, 0.0, 1.0), sky_pow);
		vec3 sky_refl = mix(hor_col, zen_col, sky_t);
		sky_refl += sunset_path_color * pow(sun_az, 4.0) * (1.0 - sky_t) * 0.22 * sunset_w;

		// 2. 물 본체 색상 및 조명 (시간대별 물의 어두운 고유색 보존)
		float body_trans = mix(1.0, 1.0 - fres * 0.80, water_w);
		float wave_shade = mix(0.42, 1.06, ndotl * ATTENUATION);

		// 낮 물 본체
		vec3 day_body = ALBEDO * (LIGHT_COLOR * (0.42 + 0.58 * ndotl * ATTENUATION) / PI + day_horizon_color * 0.24) * body_trans * mix(1.0, day_body_mul, water_w);

		// 노을 물 본체: 어두운 황혼 남청색(sunset_body_color)을 유지해 갈색/우유빛을 막는다
		vec3 sunset_water = mix(sunset_body_color, ALBEDO * 0.40, 0.28);
		vec3 sunset_base = mix(sunset_water, foam_color * sunset_horizon_color * 0.78, foam_w);
		vec3 sunset_body = sunset_base * (0.50 + 0.50 * wave_shade) * body_trans;

		// 밤 물 본체: 땅보다 어둡고 채도가 낮은 짙은 먹슬레이트 (검정 공백이 되지 않게 결을 살림)
		vec3 night_water = night_body_color * mix(0.70, 1.18, clamp(world_n.y, 0.0, 1.0));
		vec3 night_base = mix(night_water, foam_color * 0.24, foam_w);
		vec3 night_body = night_base * (0.62 + 0.38 * ndotl * ATTENUATION) * night_body_mul * body_trans;

		vec3 diffuse_term = day_body * day_w + sunset_body * sunset_w + night_body * night_w;

		// 낮 파도 마루 역광 산란(청록)
		float back_scatter = pow(clamp(dot(v, -l + n * 0.45), 0.0, 1.0), 3.0);
		diffuse_term += shallow_color * LIGHT_COLOR * ATTENUATION * back_scatter * (0.35 + 0.65 * v_wave_crest) * 0.24 * water_w * day_w;

		// 3. 각도에 따른 하늘색 반사 (프레넬)
		float refl_strength = (day_w * day_refl_mul + sunset_w * sunset_refl_mul + night_w * night_refl_mul) * water_w;
		float refl_fres = clamp(fres * 0.90 + pow(1.0 - ndotv, 2.6) * 0.14 * day_w, 0.0, 0.86);
		vec3 sky_term = sky_refl * refl_fres * refl_strength * (0.55 + 0.45 * ATTENUATION);

		// 4. 햇빛 반짝임, 노을 긴 빛길, 밤 달빛 방향의 좁은 반짝임
		float f_spec = 0.04 + 0.96 * pow(1.0 - vdoth, 5.0);
		float refl_l = max(dot(refl, world_l), 0.0);

		// 날카로운 반짝임 스파클
		float a_glint = day_w * 0.034 + sunset_w * 0.042 + night_w * 0.048;
		float a2_g = a_glint * a_glint;
		float d_g = ndoth * ndoth * (a2_g - 1.0) + 1.0;
		float ggx_glint = a2_g / (PI * d_g * d_g + 0.0001);
		float light_elev_comp = mix(ndotl, max(ndotl, 0.45), sunset_w);
		float glint_cap = day_w * 3.2 + sunset_w * 4.5 + night_w * 2.4;
		float glint_gain = day_w * 0.11 + sunset_w * 0.24 + night_w * 0.22;
		float glint_val = min(ggx_glint * glint_gain, glint_cap) * f_spec * light_elev_comp * water_w;

		// 넓은 윤슬 (낮·노을만 사용, 밤에는 꺼서 달빛 방향의 좁은 반짝임만 남긴다)
		float a_broad = mix(0.14, 0.55, foam_w);
		float a2_b = a_broad * a_broad;
		float d_b = ndoth * ndoth * (a2_b - 1.0) + 1.0;
		float ggx_broad = a2_b / (PI * d_b * d_b + 0.0001);
		float broad_val = ggx_broad * (day_w * 0.14 + sunset_w * 0.26) * f_spec * light_elev_comp * mix(1.0, 0.10, foam_w);

		// 노을: 해 방향(sun_az)으로 길게 뻗는 황금빛 길 + 잔물결 마루 반짝임
		float wave_facet = smoothstep(0.08, 0.52, fres);
		float sun_band = pow(sun_az, 7.0) * smoothstep(0.0, 0.72, 1.0 - refl.y) * wave_facet;
		float sun_core = pow(sun_az, 28.0) * smoothstep(0.0, 0.55, 1.0 - refl.y) * smoothstep(0.20, 0.70, fres);
		float sun_streak = (pow(refl_l, 22.0) * 0.65 + pow(refl_l, 120.0) * 2.2 + sun_band * 0.55 + sun_core * 1.15) * sunset_w * water_w;

		// 밤: 달빛 방향의 좁은 은백색 반짝임만 밝게 (잔물결 마루에서 반짝이는 달빛 + 정면 달빛 길)
		float moon_glint = pow(ndoth, 42.0) * smoothstep(0.50, 0.90, ndotl) * 1.45;
		float moon_streak = (pow(refl_l, 70.0) * 0.95 + pow(refl_l, 210.0) * 2.2 + moon_glint) * night_w * water_w;

		vec3 spec_col = LIGHT_COLOR * day_w + sunset_path_color * sunset_w + moon_glint_color * night_w;
		vec3 spec_term = (spec_col * (broad_val + glint_val) + sunset_path_color * sun_streak + moon_glint_color * moon_streak) * ATTENUATION;

		// 5. 수평선 안개 혼합: 먼 물이 시간대별 안개 색으로 서서히 섞여 칼같은 띠 경계를 없앤다
		vec3 fog_target = (day_fog_color * day_w + sunset_fog_color * sunset_w + night_fog_color * night_w) * fog_luma_scale;
		float fog_w = v_horizon_fog * fog_gain;
		DIFFUSE_LIGHT += mix(diffuse_term, fog_target, fog_w);
		SPECULAR_LIGHT += mix(sky_term + spec_term, vec3(0.0), fog_w * 0.85);
	} else {
		// 국소 광원(야간 조명 등)
		DIFFUSE_LIGHT += ALBEDO * LIGHT_COLOR * ATTENUATION * ndotl * 0.45 / PI;
		float a2 = 0.04;
		float d = ndoth * ndoth * (a2 - 1.0) + 1.0;
		float ggx = a2 / (PI * d * d + 0.0001);
		SPECULAR_LIGHT += LIGHT_COLOR * ATTENUATION * ggx * 0.12 * ndotl * water_w;
	}
}
