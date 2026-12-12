shader_type spatial;
render_mode blend_mix, depth_draw_opaque, diffuse_burley, specular_schlick_ggx;

// Animated ocean with shoreline foam and depth tint. The terrain
// height function is ported from tools/build_assets.py /
// gen_island.py (keep them in sync), so the shader knows where the
// seabed is: shallow turquoise + animated foam near the beach,
// deep blue further out. Sparkle comes from two scrolling noise
// layers perturbing the normal.

uniform vec4 shallow_color : source_color = vec4(0.10, 0.55, 0.62, 0.70);
uniform vec4 deep_color : source_color = vec4(0.015, 0.16, 0.42, 0.92);
uniform vec3 foam_color : source_color = vec3(0.95, 0.99, 1.0);
uniform float wave_height = 0.10;
uniform float wave_speed = 0.8;

varying vec3 world_pos;

float sstep(float a, float b, float t) {
	float x = clamp((t - a) / (b - a), 0.0, 1.0);
	return x * x * (3.0 - 2.0 * x);
}

// Must match terrain_height() in tools/build_assets.py.
float terrain_height(vec2 p) {
	float h = 0.5;
	h += 3.0 * sstep(10.0, -40.0, p.y);
	h += 3.0 * sstep(0.0, 40.0, p.x) * sstep(0.0, -40.0, p.y);
	float r = length(p);
	h += 6.0 * (1.0 - sstep(15.0, 45.0, r));
	h += 0.3 * sin(p.x * 0.15) * cos(p.y * 0.13);
	h += 0.2 * sin(p.x * 0.05 + 1.7) * sin(p.y * 0.07);
	return h;
}

float hash21(vec2 p) {
	p = fract(p * vec2(234.34, 435.345));
	p += dot(p, p + 34.23);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float w = sin(world_pos.x * 0.22 + TIME * wave_speed)
		* cos(world_pos.z * 0.19 + TIME * wave_speed * 0.8);
	VERTEX.y += w * wave_height;
}

void fragment() {
	float th = terrain_height(world_pos.xz);
	// Ocean plane sits at y = 0.15 (see gen_island.py).
	float depth = clamp((0.15 - th) / 2.2, 0.0, 1.0);
	vec3 col = mix(shallow_color.rgb, deep_color.rgb, depth);
	float alpha = mix(shallow_color.a, deep_color.a, depth);

	// Animated shore foam where the seabed is near the surface.
	float foam_zone = 1.0 - smoothstep(0.05, 0.55, abs(th - 0.15));
	float stripes = sin(th * 22.0 - TIME * 1.6 + vnoise(world_pos.xz * 0.8) * 4.0);
	float foam = foam_zone * smoothstep(0.25, 0.9, stripes);
	foam += foam_zone * 0.35
		* smoothstep(0.6, 0.95, vnoise(world_pos.xz * 2.2 + TIME * 0.25));
	foam = clamp(foam, 0.0, 1.0);
	col = mix(col, foam_color, foam);
	alpha = max(alpha, foam);

	// Sparkle normals from two scrolling noise layers.
	float e = 0.35;
	vec2 p1 = world_pos.xz * 0.55 + TIME * vec2(0.06, 0.045);
	vec2 p2 = world_pos.xz * 1.35 - TIME * vec2(0.05, 0.07);
	float h0 = vnoise(p1) + vnoise(p2) * 0.6;
	float hx = vnoise(p1 + vec2(e, 0.0)) + vnoise(p2 + vec2(e, 0.0)) * 0.6;
	float hz = vnoise(p1 + vec2(0.0, e)) + vnoise(p2 + vec2(0.0, e)) * 0.6;
	vec3 n = normalize(vec3((h0 - hx) * 0.55, 1.0, (h0 - hz) * 0.55));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);

	ALBEDO = col;
	ALPHA = alpha;
	ROUGHNESS = 0.12;
	SPECULAR = 0.65;
	METALLIC = 0.0;
}
