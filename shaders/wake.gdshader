shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, specular_disabled, shadows_disabled;

// 배 뒤 물살의 거품
uniform sampler2D noise : hint_default_white, filter_linear_mipmap, repeat_enable;
varying vec4 tint;
varying vec3 wp;

void vertex() { tint = COLOR; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

void fragment() {
	float x = abs(UV.x * 2.0 - 1.0);
	float n = texture(noise, wp.xz * 0.35).r;
	float edge = smoothstep(0.45, 0.85, x) * (1.0 - smoothstep(0.88, 1.0, x));
	float core = (1.0 - smoothstep(0.0, 0.5, x)) * 0.6;
	float along = 1.0 - abs(UV.y * 2.0 - 1.0);
	ALBEDO = vec3(0.86, 0.91, 0.93);
	ALPHA = clamp((edge + core) * smoothstep(0.42, 0.68, n) * tint.a * along * 1.6, 0.0, 1.0);
	ROUGHNESS = 0.8;
}
