shader_type canvas_item;

uniform float progress : hint_range(0.0, 1.0) = 0.0;

void fragment() {
    vec2 uv = UV;
	 float flipped_y = 1.0 - uv.y;
	vec4 tex_color = texture(TEXTURE, uv);
    // Hide pixels *above* progress line, show pixels below progress
    if (flipped_y > progress) {
        // Keep color but set alpha to 50%
        COLOR = vec4(tex_color.rgb, tex_color.a * 0.3);
    } else {
        COLOR = tex_color;
    }
}