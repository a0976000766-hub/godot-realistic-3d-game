shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// Terrain splat shader: blends three photoscanned PBR albedos
// (Poly Haven, CC0) by height, slope and hash noise, so the
// sand/grass/rock boundary is a natural gradient instead of the
// old per-polygon zigzag. Works in the Compatibility renderer.
// Textures are sampled in world XZ, so no UV stretching on slopes.
//
// NOTE (2026-12-12): world position / world normal MUST be computed
// in vertex() and passed via varyings. The first version read
// MODEL_MATRIX directly in fragment(); it rendered fine on desktop
// OpenGL but the terrain came out flat white on WebGL, so the
// fragment-stage MODEL_MATRIX use is not portable. Varyings are the
// safe pattern on every backend.
uniform sampler2D albedo_sand : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D albedo_grass : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D albedo_rock : source_color, filter_linear_mipmap, repeat_enable;
uniform float tex_scale = 0.08; // 1 texture tile per 12.5 m
uniform float sand_top = 1.8; // below this (plus noise) is beach
uniform float grass_top = 6.0; // above this is rock highland
uniform float blend = 0.8; // width of the height bands, in metres
uniform float slope_rock = 0.72; // world NORMAL.y below this -> rock
uniform float roughness_sand = 0.95;
uniform float roughness_grass = 0.9;
uniform float roughness_rock = 0.85;

varying vec3 world_pos;
varying vec3 world_normal;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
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
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 wp = world_pos;
	vec3 wn = normalize(world_normal);
	vec2 tuv = wp.xz * tex_scale;
	// Two-octave noise breaks up the height bands into irregular patches.
	float n = vnoise(tuv * 3.0) * 0.6 + vnoise(tuv * 7.0) * 0.4;
	float h = wp.y + (n - 0.5) * 2.0 * blend;
	float w_sand = 1.0 - smoothstep(sand_top - blend, sand_top + blend, h);
	float w_rock_h = smoothstep(grass_top - blend, grass_top + blend, h);
	float w_grass = clamp(1.0 - w_sand - w_rock_h, 0.0, 1.0);
	// Steep slopes are rock regardless of height.
	float slope = 1.0 - smoothstep(slope_rock - 0.08, slope_rock + 0.08, wn.y);
	float w_rock = clamp(w_rock_h + slope * 0.9, 0.0, 1.0);
	w_grass *= (1.0 - w_rock);
	float w_sum = w_sand + w_grass + w_rock;
	w_sand /= w_sum;
	w_grass /= w_sum;
	w_rock /= w_sum;
	vec3 sand = texture(albedo_sand, tuv).rgb;
	vec3 grass = texture(albedo_grass, tuv).rgb;
	vec3 rock = texture(albedo_rock, tuv).rgb;
	ALBEDO = sand * w_sand + grass * w_grass + rock * w_rock;
	ROUGHNESS = roughness_sand * w_sand + roughness_grass * w_grass + roughness_rock * w_rock;
	SPECULAR = 0.25;
}
