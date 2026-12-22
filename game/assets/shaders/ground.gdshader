shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// The ground, banks and bridges: one picture, no shading, only the light of the hour.

#include "res://assets/shaders/night.gdshaderinc"

uniform sampler2D picture : filter_nearest, repeat_disable;

varying vec3 place;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	ALBEDO = lit(texture(picture, UV).rgb, place);
}
