shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, diffuse_lambert_wrap, specular_disabled, shadows_disabled;

// 연기 한 덩이. 늘 카메라를 보고, 가장자리가 잡음으로 흩어진다.
uniform sampler2D noise : hint_default_white, filter_linear_mipmap, repeat_enable;
varying vec4 tint;
varying float seed;

void vertex() {
	tint = COLOR;
	seed = fract(MODEL_MATRIX[3].x * 0.13 + MODEL_MATRIX[3].z * 0.17);
	float size = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * size, INV_VIEW_MATRIX[1] * size, INV_VIEW_MATRIX[2] * size, MODEL_MATRIX[3]);
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float n = texture(noise, UV * 0.55 + vec2(seed, seed * 3.1)).r;
	float body = smoothstep(1.0, 0.25, r + (n - 0.5) * 0.9);
	NORMAL = normalize(vec3(p.x, -p.y, sqrt(max(0.05, 1.0 - r * r))) + vec3(n - 0.5));
	ALBEDO = tint.rgb;
	BACKLIGHT = vec3(0.25);
	ALPHA = clamp(tint.a * body, 0.0, 1.0);
}
