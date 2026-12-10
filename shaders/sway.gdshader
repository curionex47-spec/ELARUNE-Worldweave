shader_type spatial;

// Stylised wind for foliage. One sine per vertex; amplitude grows with height so
// trunks stay planted while crowns move. Vertex colour carries the leaf hue, so
// the whole valley's foliage is a single material and a single draw call.

uniform float sway_strength = 0.16;
uniform float sway_speed = 0.85;
uniform float sway_height = 2.4;
uniform vec2 sway_axis = vec2(1.0, 0.35);
uniform float wind_gust = 1.0;

varying vec3 leaf_color;

void vertex() {
	leaf_color = COLOR.rgb;
	float h = clamp(VERTEX.y / max(sway_height, 0.001), 0.0, 1.0);
	float phase = TIME * sway_speed + VERTEX.x * 0.55 + VERTEX.z * 0.41;
	float gust = (0.72 + 0.28 * sin(TIME * 0.21)) * wind_gust;
	float amount = sin(phase) * sway_strength * h * h * gust;
	VERTEX.x += sway_axis.x * amount;
	VERTEX.z += sway_axis.y * amount;
}

void fragment() {
	ALBEDO = leaf_color;
	ROUGHNESS = 0.94;
	METALLIC = 0.0;
	SPECULAR = 0.10;
	BACKLIGHT = leaf_color * 0.25;
}
