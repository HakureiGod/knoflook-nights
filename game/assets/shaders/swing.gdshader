shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// The trail of a swing: a bright fan on the ground, strongest just behind the weapon.

#include "res://assets/shaders/night.gdshaderinc"

uniform float reach = 2.4;
uniform float width = 2.0; // radians
uniform float direction = 0.0; // radians
uniform float part = 1.0; // how far the swing is, 0 to 1
uniform float way = 1.0; // 1 or -1: which way round it goes
uniform float strength = 1.0;
uniform bool both_sides = false;
uniform vec3 warm = vec3(1.0, 0.78, 0.42);
uniform vec3 bright = vec3(1.0, 0.96, 0.82);

const float PIXELS_PER_METRE = 16.0;
const float INSIDE = 0.35; // the part of the reach that stays empty round the hero

varying vec3 place;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 at = (floor(place.xz * PIXELS_PER_METRE) + 0.5) / PIXELS_PER_METRE - hero_position.xz;
	float away = length(at) / reach;
	float turned = atan(at.y, at.x) - direction;
	turned = mod(turned + PI, TAU) - PI;
	if (both_sides && abs(turned) > PI * 0.5) {
		turned = mod(turned + TAU, TAU) - PI;
	}
	// 0 where the swing began, 1 where it ends.
	float along = turned * way / width + 0.5;
	if (away > 1.0 || away < INSIDE || along < 0.0 || along > part) {
		discard;
	}
	float fresh = 1.0 - (part - along);
	ALBEDO = away > 0.88 ? bright : warm;
	ALPHA = strength * fresh * (away > 0.88 ? 1.0 : 0.7 * away);
}
