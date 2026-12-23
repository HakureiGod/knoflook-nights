shader_type canvas_item;
// A picture with flowing fog on the screen, for the entrance of the Nightmare.

#include "res://assets/shaders/fog.gdshaderinc"

uniform float pixel = 2.0;

void fragment() {
	vec2 size = 1.0 / TEXTURE_PIXEL_SIZE;
	vec4 face = texture(TEXTURE, UV);
	COLOR = is_face(face) ? vec4(face.rgb, 1.0) : fog(UV * size, size, pixel, TIME, 0.0);
}
