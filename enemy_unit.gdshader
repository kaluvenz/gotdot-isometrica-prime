shader_type canvas_item;

uniform vec4 tint_color : source_color = vec4(1.0, 0.0, 0.0, 1.0);
uniform float strength = 0.5;

void fragment() {
    vec4 tex_color = texture(TEXTURE, UV);

    // Soft overlay tinting — preserves brightness and avoids over-darkening
    vec3 result = mix(tex_color.rgb, tint_color.rgb, strength * tex_color.a);
    COLOR = vec4(result, tex_color.a);
}