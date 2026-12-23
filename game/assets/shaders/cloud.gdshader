shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// The Garlic Cloud: soft puffs on the ground round the hero, in the ground's own pixels. A faint
// ring keeps drifting outwards.

#include "res://assets/shaders/night.gdshaderinc"

uniform float reach = 2.6;
uniform vec3 puff = vec3(0.90, 0.96, 0.72);
uniform float own_light = 0.0;  // how much of its colour stays in the dark

const float PIXELS_PER_METRE = 16.0;
const float RING_SECONDS = 1.2;

varying vec3 place;

float puffs(vec2 at) {
	return sin(at.x * 2.1 + TIME * 0.9) * sin(at.y * 2.7 - TIME * 0.7)
		+ 0.5 * sin((at.x + at.y) * 4.3 - TIME * 1.3);
}

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 pixel = floor(place.xz * PIXELS_PER_METRE);
	vec2 at = (pixel + 0.5) / PIXELS_PER_METRE;
	float thick = puffs(at);
	float away = distance(at, hero_position.xz);
	float edge = reach + thick * 0.12;
	if (away > edge) {
		discard;
	}
	float strength = thick > 0.35 ? 0.34 : 0.2;
	if (away > edge - 0.13) {
		strength = 0.6;
	}
	float ring = fract(TIME / RING_SECONDS);
	if (abs(away - reach * ring) < 0.1) {
		strength = 0.45;
	}
	ALBEDO = mix(lit(puff, place), puff, own_light);
	ALPHA = strength;
}
