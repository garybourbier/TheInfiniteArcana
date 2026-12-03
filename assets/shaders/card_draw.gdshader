shader_type canvas_item;

// Animation de pioche : la carte se révèle du bas vers le haut,
// avec un liseré doré sur la zone encore masquée.
// progress : 0 = carte invisible, 1 = entièrement révélée.
uniform float progress : hint_range(0.0, 1.0) = 1.0;
uniform vec4 glow_color : source_color = vec4(0.85, 0.7, 0.3, 1.0);

void fragment() {
	vec4 base = texture(TEXTURE, UV);
	float edge = (1.0 - UV.y) * 0.9;
	float reveal = smoothstep(0.0, 0.12, progress - edge);
	float glow = (1.0 - reveal) * 0.35;
	base.rgb = mix(base.rgb, glow_color.rgb, glow);
	base.a *= reveal;
	COLOR = base;
}
