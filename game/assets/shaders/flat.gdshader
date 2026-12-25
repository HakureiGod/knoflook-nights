shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, blend_mix;
// Flat pictures that lie on the ground, many in one go (MultiMesh): rails, webs, light on the floor.
// INSTANCE_CUSTOM: where the picture is in the sheet, in pixels (x, y, width, height).
// COLOR: how much of its own colour it keeps in the dark (red), and how clearly it's there (alpha).

#include "res://assets/shaders/night.gdshaderinc"

uniform sampler2D sheet : filter_nearest, repeat_disable;

varying vec3 place;
varying flat float shines;
varying flat float strength;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	UV = (INSTANCE_CUSTOM.xy + UV * INSTANCE_CUSTOM.zw) / vec2(textureSize(sheet, 0));
	shines = COLOR.r;
	strength = COLOR.a;
}

void fragment() {
	vec4 color = texture(sheet, UV);
	if (color.a < 0.5) {
		discard;
	}
	ALBEDO = mix(lit(color.rgb, place), color.rgb, shines);
	ALPHA = strength;
}
