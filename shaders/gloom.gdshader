shader_type canvas_item;
// Darkness closing in from the screen edges as the handheld's light fades.
uniform float strength : hint_range(0.0, 1.0) = 0.0;
uniform vec4 tint : source_color = vec4(0.04, 0.02, 0.10, 1.0);

void fragment() {
	vec2 p = UV - vec2(0.5);
	p.x *= 1.6;
	float d = length(p);
	float inner = mix(0.95, 0.18, strength);
	float edge = smoothstep(inner, inner + 0.45, d);
	COLOR = vec4(tint.rgb, edge * mix(0.0, 0.92, strength));
}
