shader_type canvas_item;

uniform float strength: hint_range(0.0, 1.0) = 1.0;

// Tritanopia (blue-blind) correction matrix
const mat3 TRITANOPIA_MATRIX = mat3(
    0.95,  0.05,  0.0,
    0.0,   0.433, 0.567,
    0.0,   0.475, 0.525
);

void fragment() {
    vec4 color = texture(TEXTURE, UV);
    vec3 corrected = TRITANOPIA_MATRIX * color.rgb;
    COLOR = vec4(mix(color.rgb, corrected, strength), color.a);
}