shader_type canvas_item;

// Halo de carte (mission 0016). Piloté par card.gd : glow_amount passe de 0 à 1
// au survol ou au focus, sans texture supplémentaire.

uniform float glow_amount : hint_range(0.0, 1.0) = 0.0;
uniform vec4 glow_color : source_color = vec4(0.910, 0.788, 0.510, 1.0);

void fragment() {
	float edge = smoothstep(0.28, 0.62, max(abs(UV.x - 0.5), abs(UV.y - 0.5)));
	COLOR = vec4(glow_color.rgb, glow_color.a * glow_amount * edge);
}
