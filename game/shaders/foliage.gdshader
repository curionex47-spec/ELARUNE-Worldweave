shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_schlick_ggx;
uniform vec4 albedo : source_color = vec4(0.25, 0.5, 0.22, 1.0);
uniform vec4 albedo_tip : source_color = vec4(0.55, 0.75, 0.3, 1.0);
uniform float sway_amount = 0.12;
global uniform vec2 wind_direction;
global uniform float wind_strength;
global uniform float wind_gust;
global uniform float wind_time;
varying float height_factor;
void vertex() {
	height_factor = clamp(VERTEX.y, 0.0, 1.0);
	float phase = MODEL_MATRIX[3].x * 0.35 + MODEL_MATRIX[3].z * 0.41;
	float sway = sin(wind_time * 1.6 + phase) * 0.5 + sin(wind_time * 3.1 + phase * 1.7) * 0.5;
	float bend = (wind_strength * 0.6 + wind_gust) * sway_amount * height_factor * height_factor;
	VERTEX.xz += wind_direction * bend * (0.6 + 0.4 * sway);
	VERTEX.y -= bend * 0.25;
}
void fragment() {
	vec3 col = mix(albedo.rgb, albedo_tip.rgb, height_factor);
	ALBEDO = col;
	ROUGHNESS = 0.85;
	SPECULAR = 0.25;
}
