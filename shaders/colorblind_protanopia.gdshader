shader_type canvas_item;

uniform float strength: hint_range(0.0, 1.0) = 1.0;

// Protanopia (red-blind) correction matrix
const mat3 PROTANOPIA_MATRIX = mat3(
    0.567, 0.433, 0.0,
    0.558, 0.442, 0.0,
    0.0,   0.242, 0.758
);

void fragment() {
    vec4 color = texture(TEXTURE, UV);
    vec3 corrected = PROTANOPIA_MATRIX * color.rgb;
    COLOR = vec4(mix(color.rgb, corrected, strength), color.a);
}