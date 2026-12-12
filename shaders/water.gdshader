shader_type spatial;
render_mode blend_mix, depth_draw_opaque, diffuse_burley, specular_schlick_ggx;

// Simple animated ocean: two sine waves displace the plane's
// vertices and a scrolling ripple mixes two water colours.
// The plane needs subdivisions (set in island.tscn) for the
// vertex waves to show.
//
// NOTE (2026-12-12): world position is computed in vertex() and
// passed via a varying. The first version read MODEL_MATRIX in
// fragment(); that rendered fine on desktop OpenGL but is not
// portable to WebGL, so the varying pattern is used instead.
uniform vec4 shallow_color : source_color = vec4(0.04, 0.38, 0.58, 0.78);
uniform vec4 deep_color : source_color = vec4(0.015, 0.16, 0.42, 0.92);
uniform float wave_height = 0.12;
uniform float wave_speed = 0.8;
uniform float wave_scale = 0.15;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float w = sin(world_pos.x * wave_scale + TIME * wave_speed) * cos(world_pos.z * wave_scale * 0.8 + TIME * wave_speed * 0.7);
	VERTEX.y += w * wave_height;
}

void fragment() {
	vec3 wp = world_pos;
	float ripple = sin(wp.x * 0.6 + TIME * 1.3) * sin(wp.z * 0.5 - TIME * 1.1);
	vec3 col = mix(deep_color.rgb, shallow_color.rgb, 0.5 + 0.5 * ripple);
	ALBEDO = col;
	ALPHA = mix(deep_color.a, shallow_color.a, 0.5 + 0.5 * ripple);
	ROUGHNESS = 0.15;
	SPECULAR = 0.6;
	METALLIC = 0.0;
}
