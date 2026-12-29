shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

// MeshKit 모형 전용 재질. 모든 차량·건물이 이 재질 하나를 함께 쓴다.
// MultiMesh면 INSTANCE_CUSTOM.rgb = 회사 색 1, a = 개체 난수(0~1). 아니면 livery_a를 쓴다.

uniform vec3 livery_a : source_color = vec3(0.72, 0.11, 0.09);
uniform vec3 livery_b : source_color = vec3(0.93, 0.90, 0.82);
uniform bool per_instance = false;
uniform float model_scale = 1.0;      // 모형 1m가 화면에서 몇 단위인지
uniform sampler2D detail_noise : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform float weathering : hint_range(0.0, 1.0) = 0.55;

global uniform float night_factor;

varying vec3 local_pos;
varying vec3 local_nrm;
varying vec3 body_a;
varying float seed;

void vertex() {
	local_pos = VERTEX;
	local_nrm = NORMAL;
	body_a = per_instance ? INSTANCE_CUSTOM.rgb : livery_a;
	seed = per_instance ? INSTANCE_CUSTOM.a : 0.37;
}

float tri_noise(vec3 p, vec3 n) {
	vec3 w = abs(n);
	w /= (w.x + w.y + w.z);
	return texture(detail_noise, p.zy).r * w.x + texture(detail_noise, p.xz).r * w.y + texture(detail_noise, p.xy).r * w.z;
}

void fragment() {
	vec3 base = COLOR.rgb;
	if (COLOR.a < 0.25) base *= livery_b;
	else if (COLOR.a < 0.75) base *= body_a;
	float rough = UV.x;
	float metal = UV.y;
	float grime = UV2.y * weathering;

	vec3 p = local_pos + vec3(seed * 7.0);
	float broad = tri_noise(p * 0.11, local_nrm);
	float fine = tri_noise(p * 0.63, local_nrm);
	// 비가 흘러내린 자국: 세로로 길게 늘인 무늬
	float streak = texture(detail_noise, vec2((p.x + p.z) * 0.9, p.y * 0.05)).r;
	float low = clamp(1.0 - local_pos.y * 0.45, 0.0, 1.0);        // 아래쪽일수록 흙먼지
	float dirt = clamp(grime * (0.35 * broad + 0.45 * streak * step(abs(local_nrm.y), 0.6) + 0.75 * low * fine), 0.0, 0.85);
	base = mix(base, vec3(0.115, 0.092, 0.070), dirt);
	base *= mix(1.0, 0.86 + 0.28 * fine, 0.55);
	ALBEDO = base;
	ROUGHNESS = clamp(mix(rough, 0.93, dirt) + (fine - 0.5) * 0.10, 0.04, 1.0);
	METALLIC = metal * (1.0 - dirt * 0.85);
	SPECULAR = 0.5;
	float e = UV2.x;
	if (e > 0.5) EMISSION = mix(vec3(1.0, 0.78, 0.48), COLOR.rgb, 0.35) * (e - 0.5) * 7.0 * night_factor;
	else if (e > 0.0) EMISSION = COLOR.rgb * e * 7.0;
}
