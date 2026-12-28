shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// 지형. 절벽 질감은 절벽인 화소에서만 읽어 휴대폰 GPU의 부담을 줄인다.
uniform sampler2D grass_albedo : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D grass_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D cliff_albedo : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D valley_albedo : source_color, filter_linear_mipmap, repeat_enable;
uniform float grid_amount = 0.0;
uniform vec2 grid_offset = vec2(0.0);

varying vec3 v_world_pos;
varying vec3 v_world_normal;

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_normal = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

vec3 cliff_side(vec3 wp, vec3 w, float s, vec3 dx, vec3 dy) {
	return textureGrad(cliff_albedo, wp.zy * s, dx.zy * s, dy.zy * s).rgb * w.x
		+ textureGrad(cliff_albedo, wp.xz * s, dx.xz * s, dy.xz * s).rgb * w.y
		+ textureGrad(cliff_albedo, wp.xy * s, dx.xy * s, dy.xy * s).rgb * w.z;
}

void fragment() {
	vec3 wp = v_world_pos;
	vec3 wn = normalize(v_world_normal);
	float h = wp.y;
	vec3 dx = dFdx(wp);
	vec3 dy = dFdy(wp);

	vec3 near_col = texture(grass_albedo, wp.xz * 0.21).rgb;
	vec3 far_col = texture(grass_albedo, wp.xz * 0.067 + vec2(0.41, 0.23)).rgb;
	vec3 base_col = mix(near_col, far_col, 0.42) * vec3(1.06, 1.16, 0.92);

	// 완만한 땅에 깔리는 밭
	vec2 v_uv = mat2(vec2(0.866, -0.5), vec2(0.5, 0.866)) * (wp.xz * 0.052);
	float field = smoothstep(0.36, 0.64, h) * (1.0 - smoothstep(1.30, 2.25, h));
	field *= smoothstep(0.22, 0.70, 0.5 + 0.5 * sin(wp.x * 0.082 + cos(wp.z * 0.072) * 1.45)) * 0.80;
	base_col = mix(base_col, texture(valley_albedo, v_uv).rgb * vec3(1.02, 1.08, 0.94), field);

	// 물가의 모래와 젖은 띠
	float shore = h + 0.08 * sin(wp.x * 1.9 + wp.z * 1.6) + 0.05 * cos(wp.x * 4.3 - wp.z * 3.7);
	float wet = 1.0 - smoothstep(0.02, 0.20, shore);
	float sand = (1.0 - smoothstep(0.16, 0.42, shore)) * (1.0 - wet * 0.45);
	base_col = mix(base_col, mix(vec3(0.60, 0.53, 0.38), near_col, 0.22), sand);
	base_col = mix(base_col, vec3(0.27, 0.27, 0.21), wet * 0.6);

	float slope = 1.0 - clamp(wn.y, 0.0, 1.0);
	float cliff_w = clamp(max(smoothstep(0.13, 0.32, slope) * smoothstep(0.32, 0.72, h), smoothstep(4.2, 6.2, h) * 0.84), 0.0, 1.0);
	float rough = 0.9;
	if (cliff_w > 0.01) {
		vec3 w = pow(abs(wn), vec3(5.0));
		w /= max(0.0001, w.x + w.y + w.z);
		vec3 rock = cliff_side(wp, w, 0.22, dx, dy);
		vec3 col = pow(max(rock, vec3(0.01)), vec3(1.35)) * vec3(0.78, 0.74, 0.68) * (0.80 + 0.20 * sin(h * 5.6 + wp.x * 0.38 + wp.z * 0.31));
		float moss = smoothstep(0.62, 0.90, wn.y) * (1.0 - smoothstep(3.8, 5.4, h)) * 0.56;
		col = mix(col, base_col * 0.82, moss);
		float snow = smoothstep(6.2, 7.4, h) * smoothstep(0.50, 0.85, wn.y) * smoothstep(0.20, 0.55, rock.r);
		col = mix(col, vec3(0.93, 0.96, 1.0), snow * 0.9);
		base_col = mix(base_col, col, cliff_w);
		rough = mix(rough, 0.8, cliff_w);
	}

	if (grid_amount > 0.001) {
		// 건설 중에만 보이는 칸 눈금
		vec2 g = (wp.xz + grid_offset) / 4.0;
		vec2 fw = max(abs(dx.xz) + abs(dy.xz), vec2(0.0001)) / 4.0;
		vec2 d = abs(fract(g - 0.5) - 0.5) / fw;
		base_col = mix(base_col, vec3(1.0), (1.0 - clamp(min(d.x, d.y) - 0.4, 0.0, 1.0)) * 0.34 * grid_amount);
	}

	ALBEDO = base_col * (0.92 + 0.13 * sin(wp.x * 0.055 + wp.z * 0.042) * cos(wp.z * 0.038));
	NORMAL_MAP = texture(grass_normal, wp.xz * 0.21).rgb;
	NORMAL_MAP_DEPTH = 1.1;
	ROUGHNESS = rough;
	SPECULAR = 0.25;
}
