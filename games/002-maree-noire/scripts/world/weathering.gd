class_name Weathering
extends RefCounted
## Weathered concrete for the station's 1960s buildings (playtest 17: the
## courtyard's central block "fait trop parfait"). One shader, in world
## space so every face of a box gets the same story:
## - board-formed concrete poured in courses (Poly Haven concrete_wall_007),
##   its tiling broken by large patches of a stained concrete
##   (dirty_concrete) and a slow change of shade;
## - rain streaks running down from the top of each course;
## - splashes and grime along the foot, green algae on the shaded base
##   (concrete_moss), as on any wall by the sea;
## - streaks and the foot read wetter (less rough).
## All three textures are CC0 (assets/CREDITS.md).

const SHADER := """shader_type spatial;
uniform sampler2D base_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D base_rough : hint_roughness_g, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D base_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dirt_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dirt_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D moss_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform float scale = 0.3;
uniform vec3 tint : source_color = vec3(0.9, 0.9, 0.88);
uniform float ground_y = 0.0;
uniform float moss_amount = 0.75;
varying vec3 wpos;
varying vec3 wnorm;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnorm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

vec3 weights() {
	vec3 w = pow(abs(wnorm), vec3(6.0));
	return w / (w.x + w.y + w.z);
}

// One copy per kind of sampler: Godot will not pass textures with other
// hints or filters through the same function argument.
vec4 tri(sampler2D t, vec3 p, vec3 w) {
	return texture(t, p.zy) * w.x + texture(t, p.xz) * w.y + texture(t, p.xy) * w.z;
}
vec4 tri_r(sampler2D t, vec3 p, vec3 w) {
	return texture(t, p.zy) * w.x + texture(t, p.xz) * w.y + texture(t, p.xy) * w.z;
}
vec4 tri_n(sampler2D t, vec3 p, vec3 w) {
	return texture(t, p.zy) * w.x + texture(t, p.xz) * w.y + texture(t, p.xy) * w.z;
}
vec4 tri_x(sampler2D t, vec3 p, vec3 w) {
	return texture(t, p.zy) * w.x + texture(t, p.xz) * w.y + texture(t, p.xy) * w.z;
}

void fragment() {
	vec3 w = weights();
	vec3 p = wpos * scale;
	// A second, offset sampling of the base at another scale hides the repeat.
	vec3 base = mix(tri(base_albedo, p, w).rgb, tri(base_albedo, p * 0.37 + vec3(0.31, 0.17, 0.53), w).rgb, 0.35);
	float rough = tri_r(base_rough, p, w).g;
	vec3 nmap = tri_n(base_normal, p, w).rgb;
	// Large patches of stained concrete and a slow change of shade.
	float big = tri_x(noise, wpos * 0.045, w).r;
	float mid = tri_x(noise, wpos * 0.16 + vec3(5.0), w).r;
	float patch = smoothstep(0.45, 0.72, big * 0.7 + mid * 0.45);
	vec3 dirt = tri(dirt_albedo, p * 0.8, w).rgb;
	vec3 col = mix(base, dirt * vec3(0.85, 0.84, 0.8), patch * 0.75);
	nmap = mix(nmap, tri_n(dirt_normal, p * 0.8, w).rgb, patch * 0.6);
	col *= mix(0.82, 1.08, big);
	// Rain streaks: noise stretched downwards, stronger under the top of
	// each 1.2 m pour course, only on walls.
	float wall = 1.0 - w.y;
	vec2 sp = vec2((wpos.x + wpos.z) * 2.3, wpos.y * 0.09);
	float streak = smoothstep(0.52, 0.8, texture(noise, sp).r);
	float course = fract((wpos.y - ground_y) / 1.2);
	streak *= wall * mix(0.45, 1.0, 1.0 - course) * smoothstep(0.35, 0.65, mid + 0.2);
	col *= 1.0 - 0.32 * streak;
	rough -= 0.18 * streak;
	// The foot: splashes, grime, algae on the base where it stays damp.
	float h = wpos.y - ground_y;
	float foot = 1.0 - smoothstep(0.0, 0.55 + 0.5 * mid, h);
	col = mix(col, col * vec3(0.5, 0.5, 0.46), foot * 0.75 * wall);
	float algae = foot * smoothstep(0.4, 0.7, tri_x(noise, wpos * 0.6, w).r + 0.15) * moss_amount * wall;
	col = mix(col, tri(moss_albedo, p * 1.4, w).rgb * 0.7, algae);
	rough -= 0.15 * foot;
	ALBEDO = col * tint;
	ROUGHNESS = clamp(rough, 0.35, 1.0);
	NORMAL_MAP = nmap;
	NORMAL_MAP_DEPTH = 1.2;
}
"""

const TEXTURES := "res://assets/polyhaven/textures/"


static func concrete(scale: float = 0.3, tint: Color = Color(0.9, 0.9, 0.88)) -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = SHADER
	var m := ShaderMaterial.new()
	m.shader = shader
	m.set_shader_parameter("base_albedo", load(TEXTURES + "concrete_wall_007/albedo.jpg"))
	m.set_shader_parameter("base_rough", load(TEXTURES + "concrete_wall_007/rough.jpg"))
	m.set_shader_parameter("base_normal", load(TEXTURES + "concrete_wall_007/normal.jpg"))
	m.set_shader_parameter("dirt_albedo", load(TEXTURES + "dirty_concrete/albedo.jpg"))
	m.set_shader_parameter("dirt_normal", load(TEXTURES + "dirty_concrete/normal.jpg"))
	m.set_shader_parameter("moss_albedo", load(TEXTURES + "concrete_moss/albedo.jpg"))
	var noise := FastNoiseLite.new()
	noise.frequency = 0.02
	noise.fractal_octaves = 4
	var texture := NoiseTexture2D.new()
	texture.noise = noise
	texture.seamless = true
	texture.generate_mipmaps = true
	texture.width = 512
	texture.height = 512
	m.set_shader_parameter("noise", texture)
	m.set_shader_parameter("scale", scale)
	m.set_shader_parameter("tint", tint)
	return m
