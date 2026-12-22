shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// A ring of light on the ground, in the ground's own pixels.

uniform float radius = 1.0;
uniform float strength = 1.0;

const float PIXELS_PER_METRE = 16.0;
const vec3 RING_COLOR = vec3(1.0, 0.93, 0.62);

varying vec3 place;
varying flat vec3 middle;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	middle = MODEL_MATRIX[3].xyz;
}

void fragment() {
	vec2 at = (floor(place.xz * PIXELS_PER_METRE) + 0.5) / PIXELS_PER_METRE;
	float behind = radius - distance(at, middle.xz);
	if (behind < 0.0 || behind > 1.2) {
		discard;
	}
	ALBEDO = RING_COLOR;
	ALPHA = strength * (behind < 0.25 ? 0.9 : 0.35 * (1.0 - behind / 1.2));
}
