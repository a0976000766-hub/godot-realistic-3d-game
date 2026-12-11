shader_type spatial;
render_mode blend_mix, depth_draw_opaque, diffuse_burley, specular_schlick_ggx;

// Simple animated ocean: two sine waves displace the plane's
// vertices and a scrolling ripple mixes two water colours.
// The plane needs subdivisions (set in island.tscn) for the
// vertex waves to show.
uniform vec4 shallow_color : source_color = vec4(0.15, 0.5, 0.6, 0.7);
uniform vec4 deep_color : source_color = vec4(0.05, 0.25, 0.45, 0.85);
uniform float wave_height = 0.12;
uniform float wave_speed = 0.8;
uniform float wave_scale = 0.15;

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float w = sin(wp.x * wave_scale + TIME * wave_speed) * cos(wp.z * wave_scale * 0.8 + TIME * wave_speed * 0.7);
	VERTEX.y += w * wave_height;
}

void fragment() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float ripple = sin(wp.x * 0.6 + TIME * 1.3) * sin(wp.z * 0.5 - TIME * 1.1);
	vec3 col = mix(deep_color.rgb, shallow_color.rgb, 0.5 + 0.5 * ripple);
	ALBEDO = col;
	ALPHA = mix(deep_color.a, shallow_color.a, 0.5 + 0.5 * ripple);
	ROUGHNESS = 0.15;
	SPECULAR = 0.6;
	METALLIC = 0.0;
}
