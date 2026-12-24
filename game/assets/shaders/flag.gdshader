shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// A banner that hangs from a rod on a wall and moves in the wind. Like the walls, it has the distance of the
// ground below it.

#include "res://assets/shaders/night.gdshaderinc"

uniform sampler2D picture : filter_nearest, repeat_disable;
uniform float rod = 0.16;  // the part of the picture at the top that is wood and stays still

uniform float wind = 1.0;  // 0 is none

const float BLOWN = 0.2;  // metres from the wall, at its lowest point
const float WAVE = 0.17;
const float SWAY = 0.1;

varying vec3 place;
varying float fold;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float down = clamp((UV.y - rod) / (1.0 - rod), 0.0, 1.0);
	float own = place.x * 0.35;  // no two hang the same
	float gust = wind * (0.65 + 0.35 * sin(TIME * 0.8 + own) * sin(TIME * 0.37 + 1.0));
	float wave = TIME * 3.2 - down * 4.2 + UV.x * 1.8 + own;
	place.z += down * (BLOWN + WAVE * sin(wave)) * gust;
	place.x += down * down * SWAY * (0.35 + 0.65 * sin(TIME * 1.3 + own * 0.3)) * gust;
	place.y += down * down * 0.12 * gust;  // the wind lifts it a little
	fold = down * cos(wave) * gust;
	vec4 clip = PROJECTION_MATRIX * VIEW_MATRIX * vec4(place, 1.0);
	vec4 low = PROJECTION_MATRIX * VIEW_MATRIX * vec4(place.x, 0.03, place.z, 1.0);
	POSITION = vec4(clip.xy, low.z / low.w * clip.w, clip.w);
}

void fragment() {
	vec4 color = texture(picture, UV);
	if (color.a < 0.5) {
		discard;
	}
	float light = 1.0 + floor(fold * 3.0 + 0.5) / 3.0 * 0.3;  // a few clear steps, like drawn shadows
	ALBEDO = lit(min(color.rgb * light, vec3(1.0)), place);
}
