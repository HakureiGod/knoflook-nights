shader_type canvas_item;
// The way out of the mine: a tunnel with wooden frames and lamps that rushes by, in game pixels. At its end is a hole
// through which you see what is behind this picture.

uniform sampler2D rock : filter_nearest, repeat_disable;  // assets/art/mine/rock.png
uniform sampler2D ground : filter_nearest, repeat_enable;  // assets/art/mine/floor.png
uniform vec2 pixels = vec2(216.0, 480.0);
uniform float gone = 0.0;  // metres flown
uniform float left = 40.0;  // metres to the end
uniform float shown = 1.0;  // 0: all black
uniform vec3 outside : source_color;  // the light that comes in

const float FOCAL = 0.62;  // in parts of the picture's width
const vec2 HALF = vec2(2.5, 3.0);  // metres from the middle to the walls, and to the floor and the ceiling
const float FRAMES = 5.0;  // metres between two frames
const float FRAME_WIDE = 0.55;
const float POST = 0.45;  // metres that a frame stands out from the wall
const vec3 LAMP = vec3(1.0, 0.74, 0.42);
const vec3 FLAME = vec3(1.0, 0.91, 0.62);
const vec3 DARK = vec3(0.028, 0.02, 0.05);

float stepped(float amount, vec2 at) {
	float checker = mod(at.x + at.y, 2.0) * 0.5;
	return floor(amount * 7.0 + checker) / 7.0;
}

void fragment() {
	vec2 at = floor(UV * pixels);
	vec2 away = (at + 0.5 - pixels * 0.5) / pixels.x / FOCAL;
	vec2 side = abs(away);
	// How far ahead this pixel hits a wall, the floor or the ceiling.
	float far = min(HALF.x / max(side.x, 0.0001), HALF.y / max(side.y, 0.0001));
	bool is_wall = HALF.x / max(side.x, 0.0001) < HALF.y / max(side.y, 0.0001);

	// The frames stand out: the front of the next one can be in the way.
	float next = (floor(gone / FRAMES) + 1.0) * FRAMES - gone;
	bool is_wood = false;
	bool is_front = false;
	bool is_lamp = false;
	float lamp_near = 0.0;
	for (int number = 0; number < 9; number++) {
		float here = next + float(number) * FRAMES;
		if (here > left) {
			break;
		}
		vec2 spot = away * here;
		vec2 inner = HALF - vec2(POST);
		if (here < far && (abs(spot.x) > inner.x || spot.y < -inner.y)) {
			far = here;
			is_wood = true;
			is_front = true;
			break;
		}
		vec2 lamp = abs(vec2(abs(spot.x) - inner.x + 0.22, spot.y + 1.5));
		if (here < far && lamp.x < 0.17 && lamp.y < 0.24) {
			far = here;
			is_lamp = true;
			break;
		}
		vec2 under = away * (here + FRAME_WIDE);  // the inside of its posts and beam
		if (here + FRAME_WIDE < far && (abs(under.x) > inner.x || under.y < -inner.y)) {
			far = here + FRAME_WIDE * 0.5;
			is_wood = true;
			break;
		}
	}
	if (far >= left) {
		discard;
	}
	vec3 place = vec3(away * far, gone + far);
	vec3 color;
	if (is_wood) {
		float grain = fract(sin(floor(place.x * 8.0) * 12.9 + floor(place.y * 8.0) * 4.1) * 43758.5);
		color = grain > 0.75 ? vec3(0.541, 0.353, 0.204) : vec3(0.455, 0.290, 0.165);
		color *= is_front ? 1.0 : 0.6;
	} else if (is_wall) {
		vec2 part = vec2(mod(place.z * 16.0, 48.0), 3.0 + mod((place.y + HALF.y) * 16.0, 26.0));
		color = texelFetch(rock, ivec2(part), 0).rgb;
	} else if (away.y > 0.0) {
		color = textureLod(ground, vec2(place.x, place.z) / 8.0, 0.0).rgb;
	} else {
		vec2 part = vec2(mod(place.z * 16.0, 48.0), 3.0 + mod((place.x + HALF.x) * 16.0, 26.0));
		color = texelFetch(rock, ivec2(part), 0).rgb * 0.7;
	}
	// The light: lamps at every frame, and the day at the end.
	float to_frame = abs(mod(place.z + FRAMES * 0.5, FRAMES) - FRAMES * 0.5);
	vec2 to_lamp = vec2(HALF.x - POST - abs(place.x), place.y + 1.5);
	float lamp_light = 1.0 - smoothstep(0.0, 3.4, length(vec3(to_lamp, to_frame)));
	float day = 1.0 - smoothstep(0.0, 15.0, left - far);
	float near = 1.0 - smoothstep(6.0, 34.0, far);
	vec3 light = vec3(0.20, 0.17, 0.30) * near + LAMP * stepped(lamp_light, at) * (0.35 + 0.65 * near) + outside * stepped(day, at) * 1.3;
	color = is_lamp ? FLAME : max(color * light, DARK);
	COLOR = vec4(color * floor(shown * 6.0 + 0.5) / 6.0, 1.0);
}
