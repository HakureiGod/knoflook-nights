shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Walls and floors of a building. Every point has the distance of the ground below it, just like the sprites:
// so whoever stands in front of a wall is drawn whole, and whoever stands behind it is hidden by it.

#include "res://assets/shaders/night.gdshaderinc"

uniform sampler2D picture : filter_nearest, repeat_disable;
uniform vec3 tint : source_color = vec3(1.0);
uniform float tint_part = 0.0;

varying vec3 place;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec4 clip = PROJECTION_MATRIX * VIEW_MATRIX * vec4(place, 1.0);
	vec4 low = PROJECTION_MATRIX * VIEW_MATRIX * vec4(place.x, min(place.y, 0.03), place.z, 1.0);
	POSITION = vec4(clip.xy, low.z / low.w * clip.w, clip.w);
}

void fragment() {
	vec3 color = texture(picture, UV).rgb;
	if (color.r < color.b + 0.05) {  // only the stone, not the carpet
		float light = dot(color, vec3(0.3, 0.55, 0.15));
		color = mix(color, tint * light * 1.25, tint_part);
	}
	ALBEDO = lit(color * COLOR.rgb, place);
}
