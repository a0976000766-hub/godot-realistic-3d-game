shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// Triplanar texture projection for procedural props (pillars, stone
// walls, temple gate, rocks, palm trunks, shipwreck wood). The
// Blender-generated meshes may not have usable UVs, so the texture
// is projected from world space on the three axes and blended by
// the surface normal. Applied at runtime by island_materials.gd.

uniform sampler2D albedo_tex : source_color, filter_linear, repeat_enable;
uniform float tex_scale = 0.5; // texture tiles per metre
uniform vec3 tint : source_color = vec3(1.0);
uniform float roughness = 0.9;

varying vec3 world_pos;
varying vec3 world_normal;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 n = abs(normalize(world_normal));
	n = pow(n, vec3(4.0));
	n /= (n.x + n.y + n.z);
	vec3 cx = texture(albedo_tex, world_pos.zy * tex_scale).rgb;
	vec3 cy = texture(albedo_tex, world_pos.xz * tex_scale).rgb;
	vec3 cz = texture(albedo_tex, world_pos.xy * tex_scale).rgb;
	vec3 albedo = cx * n.x + cy * n.y + cz * n.z;
	float luma = dot(albedo, vec3(0.299, 0.587, 0.114));
	ALBEDO = mix(vec3(luma), albedo, 1.15) * tint;
	ROUGHNESS = roughness;
}
