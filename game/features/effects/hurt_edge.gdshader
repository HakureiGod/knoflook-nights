shader_type canvas_item;
// A red edge round the screen, in the game's own big pixels and a few steps of red.

uniform float strength = 0.0;
uniform vec2 pixels = vec2(216.0, 480.0);
uniform vec3 colour : source_color = vec3(0.85, 0.08, 0.14);
const float WIDE = 44.0;  // pixels
const float STEPS = 5.0;

void fragment() {
	vec2 pixel = floor(UV * pixels);
	vec2 away = min(pixel, pixels - 1.0 - pixel) / WIDE;
	// Round in the corners.
	vec2 near = max(vec2(0.0), 1.0 - away);
	float edge = clamp(length(near), 0.0, 1.0);
	float red = edge * edge * strength;
	float checker = mod(pixel.x + pixel.y, 2.0) * 0.5;
	COLOR = vec4(colour, floor(red * STEPS + checker) / STEPS * 0.75);
}
