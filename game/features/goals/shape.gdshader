shader_type canvas_item;
// A character you don't have yet: only its shape. light: 0 dark, 1 its own colours.

uniform float light = 0.0;
uniform vec3 dark : source_color = vec3(0.1, 0.13, 0.2);

void fragment() {
	COLOR.rgb = mix(dark, COLOR.rgb, light);
}
