shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// 바다 셰이더. 화면·깊이 복사 대신 미리 구운 height_map으로 수심을 계산해
// 모바일(타일 GPU)과 웹(gl_compatibility) 양쪽에서 가볍고 동일하게 동작한다.
uniform sampler2D height_map : filter_linear, repeat_disable;
uniform sampler2D normal_map_a : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_map_b : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D foam_map : filter_linear_mipmap, repeat_enable;

uniform vec2 map_size = vec2(136.0);
uniform vec3 shallow_color : source_color = vec3(0.08, 0.54, 0.53);
uniform vec3 bay_color : source_color = vec3(0.025, 0.23, 0.38);
uniform vec3 deep_color : source_color = vec3(0.010, 0.085, 0.210);
uniform vec3 foam_color : source_color = vec3(0.84, 0.90, 0.93);
uniform vec3 sky_horizon_color : source_color = vec3(0.48, 0.70, 0.89);
uniform vec3 sky_zenith_color : source_color = vec3(0.08, 0.25, 0.54);
uniform float wave_speed = 1.0;

varying vec3 v_world_pos;
varying float v_wave_crest;

// 지수 트로코이드 파도 한 줄(날카로운 마루와 넓은 골).
// 반환: x = 높이 기여, yz = 월드 XZ 기울기(dH/dx, dH/dz)
vec3 eval_wave(vec2 p, vec2 dir, float freq, float speed, float amp, float t, inout vec2 warp) {
	float ph = dot(p + warp, dir) * freq + t * speed;
	float s = sin(ph);
	float c = cos(ph);
	float w = exp(s - 1.0);
	// 다음 파도의 위상을 살짝 휘어 격자 반복감을 없앤다
	warp -= dir * (c * w * amp * 1.45);
	float dh = c * w * freq * amp;
	return vec3((w - 0.368) * amp, dir.x * dh, dir.y * dh);
}

// 방향이 다른 6개 파도(원거리 큰 너울 4개 + 근중거리 풍랑 2개)
vec3 sample_ocean_waves(vec2 p, float t, float detail_mid, float detail_near) {
	vec2 warp = vec2(0.0);
	vec3 acc = vec3(0.0);
	// 1. 주 대양 너울 (파장 ~45m)
	acc += eval_wave(p, vec2(0.848, 0.530), 0.140, 1.02, 0.78, t, warp);
	// 2. 교차 너울 (파장 ~30m)
	acc += eval_wave(p, vec2(-0.423, 0.906), 0.210, 1.24, 0.45, t, warp);
	// 3. 대각 중형 너울 (파장 ~19m)
	acc += eval_wave(p, vec2(0.951, -0.309), 0.330, 1.50, 0.25, t, warp);
	// 4. 반대 방향 너울 (파장 ~13.2m)
	acc += eval_wave(p, vec2(-0.788, -0.616), 0.475, 1.80, 0.145, t, warp);
	// 5. 풍랑 (파장 ~8.2m)
	acc += eval_wave(p, vec2(0.242, -0.970), 0.765, 2.25, 0.075 * detail_mid, t, warp);
	// 6. 잔풍랑 (파장 ~5.2m)
	acc += eval_wave(p, vec2(-0.927, 0.375), 1.210, 2.75, 0.040 * detail_near, t, warp);
	return acc;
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
	// 물가에서는 정점 출렁임을 줄여 해변 지형과 겹쳐 깜빡이지 않게 한다
	float shore_damp = smoothstep(0.10, 1.0, v_depth);
	vec2 warp = vec2(0.0);
	float h = 0.0;
	h += eval_wave(wp.xz, vec2(0.848, 0.530), 0.140, 1.02, 0.11, t, warp).x;
	h += eval_wave(wp.xz, vec2(-0.423, 0.906), 0.210, 1.24, 0.075, t, warp).x;
	h += eval_wave(wp.xz, vec2(0.951, -0.309), 0.330, 1.50, 0.045, t, warp).x;
	h += eval_wave(wp.xz, vec2(-0.788, -0.616), 0.475, 1.80, 0.025, t, warp).x;
	VERTEX.y += h * shore_damp;
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_wave_crest = clamp(h * 4.2 + 0.35, 0.0, 1.0) * shore_damp;
}

void fragment() {
	vec2 p = v_world_pos.xz;
	float t = TIME * wave_speed;
	float cam_dist = length(CAMERA_POSITION_WORLD - v_world_pos);

	// 거리에 따른 디테일 가중치: 멀리서는 큰 너울 흐름 유지, 가까울수록 잔물결 선명
	float near_w = 1.0 - smoothstep(26.0, 125.0, cam_dist);
	float mid_w = 1.0 - smoothstep(75.0, 270.0, cam_dist);

	// 1. 지형 높이맵 기반 수심 계산 (가장자리를 부드럽게 처리해 지도 경계선 제거)
	vec2 h_uv = p / map_size + 0.5;
	float inside = smoothstep(0.0, 0.04, h_uv.x) * smoothstep(0.0, 0.04, 1.0 - h_uv.x)
		* smoothstep(0.0, 0.04, h_uv.y) * smoothstep(0.0, 0.04, 1.0 - h_uv.y);
	float terrain_h = texture(height_map, clamp(h_uv, vec2(0.0), vec2(1.0))).r;
	float depth = mix(2.2, max(0.0, v_world_pos.y - terrain_h), inside);

	// 2. 방향이 다른 6개 파도(너울 + 풍랑) 기울기와 마루 계산
	vec3 wave = sample_ocean_waves(p, t, mid_w, near_w);
	float wave_h = wave.x;
	vec2 swell_grad = wave.yz;

	// 3. 잔물결 법선 두 겹 (부드러운 액체 물결, 서로 다른 회전·축척·방향으로 교차 스크롤)
	mat2 rot_a = mat2(vec2(0.883, -0.469), vec2(0.469, 0.883));   // 28도 회전
	mat2 rot_b = mat2(vec2(0.731, 0.682), vec2(-0.682, 0.731));   // -43도 회전
	vec2 uv_a = rot_a * (p * 0.046) + vec2(0.020, 0.013) * t;
	vec3 na = texture(normal_map_a, uv_a).xyz * 2.0 - 1.0;
	// 첫째 잔물결의 변위로 둘째 잔물결 UV를 살짝 왜곡해 유기적인 물결 곡면을 만든다
	vec2 uv_b = rot_b * (p * 0.098) + vec2(-0.026, 0.019) * t + na.xy * 0.028;
	vec3 nb = texture(normal_map_b, uv_b).xyz * 2.0 - 1.0;

	// 회전된 UV 기울기를 다시 월드 XZ 좌표로 역회전해 조명 방향을 정확히 맞춘다
	vec2 grad_a = transpose(rot_a) * (na.xy / max(na.z, 0.45));
	vec2 grad_b = transpose(rot_b) * (nb.xy / max(nb.z, 0.45));

	float calm_shore = smoothstep(0.02, 0.28, depth);
	vec2 total_grad = swell_grad * mix(0.32, 1.0, calm_shore)
		+ grad_a * (0.32 * mid_w + 0.06) * mix(0.45, 1.0, calm_shore)
		+ grad_b * (0.28 * near_w) * calm_shore;
	vec3 world_n = normalize(vec3(-total_grad.x, 1.0, -total_grad.y));

	// 4. 지형 수심 범위(물가 0m → 연안 0.6m → 내해 만 1.46m → 외해 심해 2.0m+)에 맞춘 3단계 색상 흡수
	float shallow_w = 1.0 - smoothstep(0.06, 0.88, depth);
	float deep_w = smoothstep(1.32, 2.05, depth);
	float macro_flow = 0.5 + 0.5 * sin(p.x * 0.024 + p.y * 0.017 + t * 0.08) * cos(p.y * 0.020 - p.x * 0.014);
	vec3 water_col = mix(bay_color, deep_color, clamp(deep_w + (macro_flow - 0.5) * 0.10, 0.0, 1.0));
	water_col = mix(water_col, shallow_color, shallow_w * shallow_w * 0.88 + shallow_w * 0.14);

	// 너울 마루의 자연스러운 청록 산란빛 (내해에 어두운 얼룩이 지지 않도록 명암폭은 절제)
	float crest_factor = clamp(wave_h * 0.95 + 0.5, 0.0, 1.0);
	float open_sea = smoothstep(0.75, 1.75, depth);
	water_col *= mix(1.0, mix(0.91, 1.12, crest_factor), open_sea);
	water_col += vec3(0.012, 0.056, 0.064) * smoothstep(0.55, 0.96, crest_factor) * (1.0 - shallow_w * 0.55);

	// 5. 흰 테두리 대신 물가로 밀려오는 얇고 끊어진 거품 (서프 리본 + 레이스 포말)
	float fn_macro = texture(foam_map, p * 0.025 + vec2(0.007, -0.005) * t).r;
	float fn_a = texture(foam_map, p * 0.125 + vec2(0.016, 0.011) * t).r;
	float fn_b = texture(foam_map, p * 0.27 - vec2(0.013, 0.020) * t).r;
	float foam_lace = fn_a * 0.60 + fn_b * 0.40;

	// 수심에 파도와 노이즈를 섞어 해안선을 따라 불규칙하게 밀려 들어오는 얇은 거품띠를 만든다
	float d_warp = depth + (fn_a - 0.5) * 0.30 + wave_h * 0.09;
	float surf_zone = smoothstep(0.03, 0.12, depth) * (1.0 - smoothstep(0.28, 0.68, depth));
	// 위상에 +t를 더해 시간이 지날수록 수심이 얕아지는 방향(물가 쪽)으로 거품띠가 밀려온다
	float phase_1 = fract(d_warp * 2.2 + t * 0.34 + fn_macro * 0.65);
	float ribbon_1 = smoothstep(0.02, 0.10, phase_1) * (1.0 - smoothstep(0.10, 0.25, phase_1));
	float phase_2 = fract(d_warp * 2.2 + t * 0.34 + 0.50 + fn_macro * 0.65);
	float ribbon_2 = smoothstep(0.02, 0.08, phase_2) * (1.0 - smoothstep(0.08, 0.20, phase_2)) * 0.58;

	// 해안 구간별 노출도를 다르게 해 균일한 테두리 느낌을 완전히 없앤다
	float coast_var = smoothstep(0.18, 0.78, fn_macro);
	float rolling_foam = max(ribbon_1, ribbon_2) * surf_zone;
	rolling_foam *= smoothstep(0.38, 0.72, foam_lace + rolling_foam * 0.22) * mix(0.22, 1.0, coast_var);

	// 모래에 닿는 끝단의 아주 얇고 드문드문 끊어진 잔거품
	float lip_band = smoothstep(0.02, 0.06, depth) * (1.0 - smoothstep(0.07, 0.15, depth));
	float lip_foam = lip_band * smoothstep(0.54, 0.82, foam_lace) * mix(0.15, 0.78, coast_var) * 0.52;

	// 먼 바다 높은 너울 마루의 미세한 백파
	float whitecap = smoothstep(0.78, 0.96, crest_factor)
		* smoothstep(0.64, 0.86, foam_lace)
		* smoothstep(1.30, 1.90, depth) * 0.20;

	float foam = clamp(rolling_foam * 0.80 + lip_foam + whitecap, 0.0, 0.76);

	// 6. 뷰 공간 법선과 에너지 보존 프레넬 하늘 반사 (낮은 각도 과노출 방지 + 파도면 대비 강화)
	NORMAL = normalize((VIEW_MATRIX * vec4(world_n, 0.0)).xyz);
	float ndotv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float fres_grazing = 0.02 + 0.98 * pow(1.0 - ndotv, 4.2);
	float fres_tilt = pow(1.0 - ndotv, 2.0) * 0.34;
	float sky_refl_w = clamp(fres_grazing * 0.50 + fres_tilt, 0.0, 0.56) * (1.0 - foam);

	vec3 world_view = normalize(CAMERA_POSITION_WORLD - v_world_pos);
	vec3 refl_dir = reflect(-world_view, world_n);
	// refl_dir.y 구배를 선명하게 잡아 파도 앞뒤 경사면의 하늘 반사 대비가 모바일·웹 모두에서 살아나게 한다
	float sky_grad = pow(clamp(refl_dir.y, 0.0, 1.0), 0.85);
	vec3 sky_refl = mix(sky_horizon_color, sky_zenith_color, sky_grad);

	vec3 surface_col = mix(water_col, sky_refl, sky_refl_w);
	ALBEDO = mix(surface_col, foam_color, foam);

	// 수심 0에서는 젖은 모래와 부드럽게 이어지고, 수심 0.90m 이상에서는 완전 불투명해
	// 지형 메쉬의 사각 외곽선이 바다에 드러나지 않는다
	float base_alpha = smoothstep(0.0, 0.11, depth) * mix(0.42, 1.0, smoothstep(0.08, 0.90, depth));
	ALPHA = clamp(base_alpha + foam * 0.65, 0.0, 1.0);

	// 기본 IBL 반사가 픽셀 노이즈나 낮은 각도 과노출을 만들지 않게 거칠기·반사도를 조절
	ROUGHNESS = mix(0.14, 0.82, foam);
	SPECULAR = mix(0.42, 0.10, foam);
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

	// 거품 정도는 ROUGHNESS(물 0.14 ~ 거품 0.82)에서 읽어 일관되게 적용한다
	float foam_w = smoothstep(0.22, 0.74, ROUGHNESS);
	float water_w = 1.0 - foam_w;

	// 에너지 보존: 낮은 시야각(프레넬 강함)에서는 확산 반사를 줄여 운전석 시점 과노출을 막는다
	float fres = clamp(0.03 + 0.97 * pow(1.0 - ndotv, 3.4), 0.0, 0.76);
	float diffuse_energy = mix(1.0, 0.48, fres * water_w);

	// 1. 기본 확산광 (다리·산 그림자 ATTENUATION 반영)
	DIFFUSE_LIGHT += ALBEDO * LIGHT_COLOR * ATTENUATION * (ndotl * 0.86 + 0.14 * water_w) * diffuse_energy / PI;

	// 2. 파도 마루 역광 산란(Subsurface Scattering): 햇빛을 등진 너울 마루가 옥색으로 투과
	float back_scatter = pow(clamp(dot(v, -l + n * 0.45), 0.0, 1.0), 2.8);
	vec3 sss_col = vec3(0.05, 0.36, 0.38) * (0.35 + 0.65 * v_wave_crest);
	DIFFUSE_LIGHT += sss_col * LIGHT_COLOR * ATTENUATION * back_scatter * 0.34 * water_w;

	// 3. 각도에 따른 하늘색 반사 (태양·달 방향광 색과 세기에 자동 연동해 낮·노을·밤 대응)
	if (LIGHT_IS_DIRECTIONAL) {
		vec3 world_n = normalize((INV_VIEW_MATRIX * vec4(n, 0.0)).xyz);
		vec3 world_v = normalize((INV_VIEW_MATRIX * vec4(v, 0.0)).xyz);
		vec3 refl = reflect(-world_v, world_n);
		float sky_t = pow(clamp(refl.y, 0.0, 1.0), 0.85);
		float light_luma = max(dot(LIGHT_COLOR, vec3(0.299, 0.587, 0.114)), 0.001);
		vec3 tint = LIGHT_COLOR / light_luma;
		vec3 dyn_horizon = mix(sky_horizon_color, sky_horizon_color * tint, 0.65);
		vec3 dyn_zenith = mix(sky_zenith_color, sky_zenith_color * tint, 0.45);
		vec3 sky_spec = mix(dyn_horizon, dyn_zenith, sky_t);
		SPECULAR_LIGHT += sky_spec * fres * clamp(light_luma * 0.15, 0.0, 0.28) * water_w * (0.45 + 0.55 * ATTENUATION);
	}

	// 4. 삼중 GGX 햇빛 반짝임 (넓은 수면 윤기 + 윤슬 + 날카로운 햇빛 반짝임)
	float f_spec = 0.04 + 0.96 * pow(1.0 - vdoth, 5.0);

	// 완만한 수면 입체 윤기 (웹 렌더러에서도 내해 잔물결의 굴곡이 또렷이 읽히게 한다)
	float a_sheen = mix(0.32, 0.68, foam_w);
	float a2_s = a_sheen * a_sheen;
	float d_s = ndoth * ndoth * (a2_s - 1.0) + 1.0;
	float ggx_sheen = a2_s / (PI * d_s * d_s + 0.0001);

	// 넓은 햇빛 길(윤슬)
	float a_broad = mix(0.14, 0.58, foam_w);
	float a2_b = a_broad * a_broad;
	float d_b = ndoth * ndoth * (a2_b - 1.0) + 1.0;
	float ggx_broad = a2_b / (PI * d_b * d_b + 0.0001);

	// 날카로운 햇빛 반짝임 (잔물결 각면에서 반짝이는 햇빛 스파클)
	float a_glint = 0.032;
	float a2_g = a_glint * a_glint;
	float d_g = ndoth * ndoth * (a2_g - 1.0) + 1.0;
	float ggx_glint = a2_g / (PI * d_g * d_g + 0.0001);
	// 블룸 과번짐을 막으면서도 또렷하게 반짝이는 세기로 제한한다
	float glint_term = min(ggx_glint * 0.13, 4.4) * water_w;

	float spec_energy = (ggx_sheen * 0.11 * water_w + ggx_broad * 0.22 * mix(1.0, 0.18, foam_w) + glint_term) * f_spec * ndotl;
	SPECULAR_LIGHT += LIGHT_COLOR * ATTENUATION * spec_energy;
}
