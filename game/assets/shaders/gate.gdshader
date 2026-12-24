shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Iron bars that slide up into the wall. The left half of the picture has the bars, the right half the shape of
// the opening: what has gone past it can't be seen. Like the walls, it has the distance of the ground below it.

#include "res://assets/shaders/night.gdshaderinc"

uniform sampler2D picture : filter_nearest, repeat_disable;
uniform float risen = 0.0;  // 0 is closed, 1 is open

uniform bool from_floor = false;  // these come up out of the floor instead; the whole picture is bars

const float MOST = 0.85;  // the points of the bars stay in sight

varying vec3 place;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec4 clip = PROJECTION_MATRIX * VIEW_MATRIX * vec4(place, 1.0);
	vec4 low = PROJECTION_MATRIX * VIEW_MATRIX * vec4(place.x, 0.03, place.z, 1.0);
	POSITION = vec4(clip.xy, low.z / low.w * clip.w, clip.w);
}

void fragment() {
	if (from_floor) {
		vec4 bar = texture(picture, vec2(UV.x, UV.y - floor(risen * 32.0) / 32.0));
		if (UV.y < risen || bar.a < 0.5) {
			discard;
		}
		ALBEDO = lit(bar.rgb, place);
	} else {
	float opening = texture(picture, vec2(0.5 + UV.x * 0.5, UV.y)).a;
	float at = UV.y + floor(risen * MOST * 32.0) / 32.0;
	vec4 color = texture(picture, vec2(UV.x * 0.5, at));
	if (opening < 0.5 || at > 1.0 || color.a < 0.5) {
		discard;
	}
	ALBEDO = lit(color.rgb, place);
	}
}
