shader_type canvas_item;

// Shader pour particules d'effets carte (Mission 20)
// Effet scintilllement gold / foil

uniform float flicker_intensity : hint_range(0.0, 1.0) = 0.3;
uniform vec3 gold_color : hint_color = vec3(1.0, 0.84, 0.2);

void fragment() {
    vec4 tex = texture(TEXTURE, UV);

    // Scintillement
    float flicker = sin(TIME * 50.0 + UV.x * 10.0) * 0.5 + 0.5;
    flicker = pow(flicker, 2.0) * flicker_intensity;

    // Couleur or animate
    vec3 gold = gold_color * (1.0 + flicker * 0.5);

    // Alpha avec texture
    float alpha = tex.a * (0.7 + 0.3 * flicker);

    COLOR = vec4(gold, alpha);
}