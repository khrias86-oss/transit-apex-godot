shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic;
uniform vec3 tint_color : source_color = vec3(1.0, 1.0, 1.0);
uniform float wind_strength = 0.11;
uniform float wind_speed = 1.85;
uniform float alpha_scissor = 0.34;
uniform float root_ao = 0.52;
uniform float backlight_strength = 0.42;

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float weight = clamp(1.0 - UV.y, 0.0, 1.0);
	float wave = sin(TIME * wind_speed + wp.x * 0.48 + wp.z * 0.38) * wind_strength * weight;
	float gust = cos(TIME * (wind_speed * 0.68) - wp.z * 0.32) * (wind_strength * 0.52) * weight;
	VERTEX.x += wave;
	VERTEX.z += gust;
}

void fragment() {
	vec4 tex = texture(albedo_tex, UV);
	// Realistic ground-root ambient occlusion darkening -> sunlit foliage tips!
	float tip_factor = clamp(1.0 - UV.y, 0.0, 1.0);
	float ao_grad = mix(root_ao, 1.06, pow(tip_factor, 0.78));
	ALBEDO = tex.rgb * tint_color * COLOR.rgb * ao_grad;
	ALPHA = tex.a;
	ALPHA_SCISSOR_THRESHOLD = alpha_scissor;
	ROUGHNESS = mix(0.86, 0.68, tip_factor);
	METALLIC = 0.0;
	BACKLIGHT = tex.rgb * tint_color * vec3(0.75, 1.0, 0.40) * backlight_strength * (0.40 + 0.60 * tip_factor);
}
