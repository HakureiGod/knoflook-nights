shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// The Garlic Trail: soft puffs on the ground where the hero has walked, melted together, and a faint small cloud round
// the hero. In the ground's own pixels. A wet one is a puddle that shines.

#include "res://assets/shaders/night.gdshaderinc"

const int MOST = 32;
const int MOST_RINGS = 6;

uniform float reach = 2.6;
uniform vec3 puff = vec3(0.90, 0.96, 0.72);
uniform float own_light = 0.0;  // how much of its colour stays in the dark
uniform bool is_wet = false;
uniform int puff_count = 0;
uniform vec4 puffs[MOST];  // x, z, radius
uniform int ring_count = 0;
uniform vec4 rings[MOST_RINGS];  // x, z, radius, strength: a puff that bursts

const float PIXELS_PER_METRE = 16.0;
const float TRAIL_LIGHT = 0.3;  // so you see it far from the hero too
const float RING_SECONDS = 1.2;

varying vec3 place;

float thickness(vec2 at) {
	return sin(at.x * 2.1 + TIME * 0.9) * sin(at.y * 2.7 - TIME * 0.7)
		+ 0.5 * sin((at.x + at.y) * 4.3 - TIME * 1.3);
}

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 pixel = floor(place.xz * PIXELS_PER_METRE);
	vec2 at = (pixel + 0.5) / PIXELS_PER_METRE;
	float thick = thickness(at);
	float inside = -1.0;  // metres from the edge of the trail
	for (int i = 0; i < puff_count; i++) {
		inside = max(inside, puffs[i].z - distance(at, puffs[i].xy));
	}
	inside += thick * 0.12;
	float away = distance(at, hero_position.xz);
	float near = reach + thick * 0.12 - away;
	float strength = 0.0;
	if (near > 0.0) {
		strength = near < 0.1 ? 0.3 : 0.12;
		if (abs(away - reach * fract(TIME / RING_SECONDS)) < 0.08) {
			strength = 0.26;
		}
	}
	vec3 color = puff;
	if (inside > 0.0) {
		strength = inside < 0.13 ? 0.85 : thick > 0.35 ? 0.58 : 0.42;
		if (is_wet) {
			strength = inside < 0.13 ? 0.9 : 0.6;
			if (thick > 0.75 && thick < 0.95) {
				color = min(puff * 1.35 + 0.15, vec3(1.0));
				strength = 0.85;
			}
		}
	}
	for (int i = 0; i < ring_count; i++) {
		float far = distance(at, rings[i].xy);
		if (abs(far - rings[i].z) < 0.16) {
			strength = max(strength, rings[i].w > 0.5 ? 0.85 : 0.5);
		}
	}
	if (strength <= 0.0) {
		discard;
	}
	ALBEDO = mix(lit(color, place), color, inside > 0.0 ? max(own_light, TRAIL_LIGHT) : own_light);
	ALPHA = strength;
}
