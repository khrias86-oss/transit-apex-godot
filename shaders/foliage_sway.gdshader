shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic;
uniform vec3 tint_color : source_color = vec3(1.0, 1.0, 1.0);
uniform float wind_strength = 0.14;
uniform float wind_speed = 1.9;
uniform float alpha_scissor = 0.36;

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// Sway top of grass blades & outer tree branches naturally in wind field
	float weight = clamp(1.0 - UV.y, 0.0, 1.0);
	float wave = sin(TIME * wind_speed + wp.x * 0.45 + wp.z * 0.38) * wind_strength * weight;
	float gust = cos(TIME * (wind_speed * 0.68) - wp.z * 0.32) * (wind_strength * 0.55) * weight;
	VERTEX.x += wave;
	VERTEX.z += gust;
}

void fragment() {
	vec4 tex = texture(albedo_tex, UV);
	ALBEDO = tex.rgb * tint_color * COLOR.rgb * vec3(1.22, 1.28, 1.06);
	ALPHA = tex.a;
	ALPHA_SCISSOR_THRESHOLD = alpha_scissor;
	ROUGHNESS = 0.72;
	METALLIC = 0.0;
	// Subsurface sunlit leaf translucency for photorealistic backlit foliage!
	BACKLIGHT = tex.rgb * vec3(0.48, 0.68, 0.22);
}
