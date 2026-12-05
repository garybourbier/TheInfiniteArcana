shader_type canvas_item;

uniform float strength: hint_range(0.0, 1.0) = 1.0;

// Deuteranopia (green-blind) correction matrix
const mat3 DEUTERANOPIA_MATRIX = mat3(
    0.625, 0.375, 0.0,
    0.7,   0.3,   0.0,
    0.0,   0.3,   0.7
);

void fragment() {
    vec4 color = texture(TEXTURE, UV);
    vec3 corrected = DEUTERANOPIA_MATRIX * color.rgb;
    COLOR = vec4(mix(color.rgb, corrected, strength), color.a);
}