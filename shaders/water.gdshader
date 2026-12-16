shader_type spatial;

// Storybook water: two sliding tones, a bright rim at grazing angles, drifting
// sparkle, an optional second-moon band, and soft foam at the banks.
// Deliberately no depth texture and no refraction — mobile-safe.

render_mode blend_mix, depth_draw_never, cull_disabled, diffuse_lambert;

uniform vec4 shallow_color : source_color = vec4(0.42, 0.66, 0.62, 1.0);
uniform vec4 deep_color : source_color = vec4(0.14, 0.33, 0.42, 1.0);
uniform vec4 foam_color : source_color = vec4(0.93, 0.96, 0.93, 1.0);
uniform vec4 moon_color : source_color = vec4(0.98, 0.92, 0.78, 1.0);
uniform float flow_speed = 0.16;
uniform float flow_scale = 3.2;
uniform float wave_strength = 0.055;
uniform float opacity = 0.82;
uniform float foam_width = 0.10;
uniform float moon_strength = 0.0;
uniform float moon_u = 0.62;

varying vec3 world_pos;
varying vec2 base_uv;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void vertex() {
	base_uv = UV;
	float t = TIME * flow_speed;
	VERTEX.y += sin(UV.x * 12.0 + t * 9.0) * wave_strength;
	VERTEX.y += sin(UV.y * 7.0 - t * 6.0) * wave_strength * 0.7;
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float t = TIME * flow_speed;
	vec2 uv = base_uv;
	// Two sliding current bands.
	float band_a = sin((uv.y * flow_scale + t * 3.0) * 6.28318 + uv.x * 4.0);
	float band_b = sin((uv.y * flow_scale * 1.7 - t * 2.1) * 6.28318 + uv.x * 9.0);
	float current = 0.5 + 0.25 * band_a + 0.25 * band_b;

	vec3 col = mix(deep_color.rgb, shallow_color.rgb, clamp(current * 0.55 + 0.35, 0.0, 1.0));

	// Foam where the water meets the bank.
	float edge = min(min(uv.x, 1.0 - uv.x), 0.5) * 2.0;
	float foam = 1.0 - smoothstep(0.0, foam_width, edge);
	foam *= 0.65 + 0.35 * sin(uv.y * 40.0 - TIME * 1.6);

	// Shallows: without a depth texture the bank is the only depth cue, so the
	// water lightens and clears toward the shore instead of staying uniformly deep.
	float bank = smoothstep(0.0, 0.40, edge);
	col = mix(mix(shallow_color.rgb, foam_color.rgb, 0.18), col, bank);

	// Fresnel sheen.
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float fres = pow(1.0 - facing, 3.0);
	col = mix(col, vec3(0.80, 0.88, 0.95), fres * 0.55);

	// Drifting sparkle.
	vec2 cell = floor(uv * 90.0 + vec2(t * 6.0, -t * 4.0));
	float spark = step(0.985, hash12(cell));
	col += vec3(spark) * 0.55 * (0.4 + 0.6 * current);

	// Second moon: a soft elongated band, only when the story allows it.
	float moon_band = exp(-pow((uv.x - moon_u) * 9.0, 2.0)) * moon_strength;
	col = mix(col, moon_color.rgb, clamp(moon_band, 0.0, 0.85));

	col = mix(col, foam_color.rgb, clamp(foam, 0.0, 0.9));

	ALBEDO = col;
	ALPHA = clamp(opacity + foam * 0.18 - (1.0 - bank) * 0.06, 0.0, 1.0);
	ROUGHNESS = mix(0.10, 0.26, 1.0 - bank);
	METALLIC = 0.0;
	SPECULAR = 0.65;
}
