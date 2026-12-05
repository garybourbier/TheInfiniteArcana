shader_type canvas_item;

// Shader table pour Mission 20 — Fond de table animé
// Utilise un bruit de Perlin simplifié

uniform float table_scale : hint_range(0.5, 5.0) = 1.5;
uniform float noise_speed : hint_range(0.0, 2.0) = 0.3;
uniform vec3 warm_color : hint_color = vec3(0.8, 0.7, 0.6);
uniform vec3 cool_color : hint_color = vec3(0.5, 0.5, 0.6);

// Fonction de bruit simple (pas vraiment de Perlin mais suffisant pour l'effet)
float hash(vec2 p) {
    return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

float noise(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);

    float a = hash(i);
    float b = hash(i + vec2(1.0, 0.0));
    float c = hash(i + vec2(0.0, 1.0));
    float d = hash(i + vec2(1.0, 1.0));

    vec2 u = f * f * (3.0 - 2.0 * f);
    return mix(a, b, u.x) + (c - a) * u.y * (1.0 - u.x) + (d - b) * u.x;
}

void fragment() {
    vec2 uv = SCREEN_UV;

    // Bruit animé pour la texture du vêtement
    float n = noise(uv * table_scale + TIME * noise_speed);
    n = smoothstep(0.3, 0.7, n);

    // Interpolation entre les couleurs
    vec3 table_color = mix(warm_color, cool_color, n);

    // Appliquer une légère texture
    float texture_noise = noise(uv * table_scale * 4.0 + TIME * 0.1);
    table_color *= (0.9 + 0.1 * texture_noise);

    COLOR = vec4(table_color, 1.0);
}