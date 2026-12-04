shader_type canvas_item;

// Effet de survol d'une carte : éclaircit et teinte légèrement la texture.
// Placeholder simple, sans texture additionnelle.
uniform float hover_amount : hint_range(0.0, 1.0) = 0.0;
uniform vec4 hover_tint : source_color = vec4(1.0, 0.95, 0.65, 1.0);

void fragment() {
	vec4 base = texture(TEXTURE, UV);
	vec3 lit = mix(base.rgb, base.rgb * hover_tint.rgb, hover_amount);
	COLOR = vec4(lit, base.a);
}
