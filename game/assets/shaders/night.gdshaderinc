// The light of the world, the same for ground, water and sprites. Colours are used exactly as they are
// drawn: the Compatibility renderer shows an unshaded colour unchanged in a low-resolution viewport.

global uniform vec3 world_light;  // white by day, blue at night
global uniform vec3 hero_position;
global uniform float lantern;  // how strong the light round the hero is: 0 by day
global uniform vec4 fire_light;  // the nearest fire: x, z, how far it reaches, how strong
global uniform sampler2D glow_map : hint_default_black, filter_linear, repeat_disable;  // the lamps of a mine
global uniform vec4 glow_area;  // its corner (x, z), its size in metres, and 0 where there are none

const vec3 FIRE_COLOR = vec3(1.35, 0.88, 0.5);
const vec3 FIRE_MOST = vec3(1.2, 0.85, 0.5);
const vec3 LANTERN_COLOR = vec3(1.0, 0.86, 0.62);
const float LANTERN_REACH = 5.5;

vec3 lit(vec3 color, vec3 place) {
	float near = 1.0 - smoothstep(0.8, LANTERN_REACH, distance(place.xz, hero_position.xz));
	vec3 light = mix(world_light, LANTERN_COLOR, near * lantern);
	float by_fire = 1.0 - smoothstep(0.1, 1.0, distance(place.xz, fire_light.xy) / max(fire_light.z, 0.01));
	if (glow_area.w > 0.0) {
		light = max(light, texture(glow_map, (place.xz - glow_area.xy) / glow_area.z).rgb);
	}
	return color * max(light, min(FIRE_COLOR * by_fire * fire_light.w, FIRE_MOST));  // by day you hardly see it
}
