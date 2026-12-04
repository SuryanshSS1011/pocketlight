shader_type canvas_item;
// Lantern-lens view: a warm pool of light around Milo with the rest of the room dimmed.

uniform vec2 center = vec2(0.5);
uniform float strength : hint_range(0.0, 1.0) = 0.0;
uniform float radius = 0.26;
uniform float aspect = 1.6;
uniform vec4 tint : source_color = vec4(1.0, 0.84, 0.52, 1.0);
uniform float time_scale = 1.0;

void fragment() {
	vec2 d = SCREEN_UV - center;
	d.x *= aspect;
	float flicker = 1.0 + sin(TIME * 7.0 * time_scale) * 0.012 + sin(TIME * 2.3 * time_scale) * 0.02;
	float dist = length(d) / flicker;
	float light = 1.0 - smoothstep(radius * 0.45, radius * 1.7, dist);
	float shade = (1.0 - light) * 0.58;
	vec3 color = mix(vec3(0.02, 0.04, 0.09), tint.rgb, light);
	COLOR = vec4(color, (shade + light * 0.12) * strength);
}
