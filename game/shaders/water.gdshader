shader_type spatial;
render_mode blend_mix, depth_draw_alpha_prepass, diffuse_lambert, specular_schlick_ggx;
uniform vec4 shallow_color : source_color = vec4(0.15, 0.65, 0.7, 0.82);
uniform vec4 deep_color : source_color = vec4(0.02, 0.25, 0.42, 0.94);
uniform vec4 foam_color : source_color = vec4(0.95, 0.99, 1.0, 1.0);
uniform float flow_speed = 0.35;
global uniform vec2 wind_direction;
global uniform float wind_strength;
global uniform float wind_time;
varying vec2 world_uv;
varying float shore;
void vertex() {
	vec4 wp = MODEL_MATRIX * vec4(VERTEX, 1.0);
	world_uv = wp.xz;
	shore = UV.y;
	float wave = sin(wp.x * 1.4 + wind_time * 1.8) * 0.03
		+ sin(wp.z * 2.1 - wind_time * 1.3) * 0.025;
	VERTEX.y += wave * (0.5 + wind_strength);
}
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x),
		mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
void fragment() {
	vec2 flow = world_uv * 0.55 + wind_direction * wind_time * flow_speed;
	float n = noise(flow * 2.0) * 0.6 + noise(flow * 5.0) * 0.4;
	vec3 col = mix(deep_color.rgb, shallow_color.rgb, n);
	float foam_edge = smoothstep(0.82, 0.98, shore + (n - 0.5) * 0.12);
	float foam_flow = smoothstep(0.78, 0.95, noise(flow * 7.0)) * 0.35;
	col = mix(col, foam_color.rgb, clamp(foam_edge + foam_flow, 0.0, 1.0));
	ALBEDO = col;
	ALPHA = mix(deep_color.a, shallow_color.a, n);
	ROUGHNESS = 0.12;
	SPECULAR = 0.9;
	NORMAL_MAP = vec3(noise(flow * 6.0), noise(flow * 6.0 + 31.0), 1.0);
	NORMAL_MAP_DEPTH = 0.35;
}
