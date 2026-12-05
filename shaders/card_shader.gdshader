shader_type canvas_item;

// Shader carte pour Mission 20 — Graphismes & Effets Visuels
// Compatible GL Compatibility

uniform float foil_strength : hint_range(0.0, 1.0) = 0.3;
uniform float idle_pulse : hint_range(0.0, 1.0) = 0.1;
uniform vec2 uv_offset : hint_range(-1.0, 1.0) = vec2(0.0, 0.0);

void fragment() {
    // Base color
    vec4 base_color = texture(TEXTURE, UV);

    // Foil/holographique effect pour les atouts
    if (foil_strength > 0.0) {
        float hue_shift = fract(UV.x * 0.5 + UV.y * 0.3 + TIME * 0.1);
        vec3 foil_color = vec3(
            0.5 + 0.5 * cos(TIME * 2.0 + UV.x * 3.0),
            0.5 + 0.5 * cos(TIME * 2.0 + UV.y * 3.0 + 2.094),
            0.5 + 0.5 * cos(TIME * 2.0 + UV.x * 1.5 + 4.188)
        );
        float foil_mask = pow(max(0.0, dot(normalize(vec2(1.0, 1.0)), UV)), 3.0);
        base_color.rgb = mix(base_color.rgb, foil_color, foil_strength * foil_mask);
    }

    // Idle pulse animation
    if (idle_pulse > 0.0) {
        float pulse = 0.5 + 0.5 * sin(TIME * 3.0) * idle_pulse;
        base_color.rgb *= (1.0 + pulse * 0.05);
    }

    // UV offset pour effets
    if (uv_offset != vec2(0.0)) {
        base_color.rgb *= 0.98; // Darker pour simuler un léger décalage
    }

    COLOR = base_color;
}