shader_type canvas_item;

uniform sampler2D mask_texture;

void fragment() {    
    vec2 uv = UV;    
    float mask_val = texture(mask_texture, uv).r;    
    float alpha = 1.0 - clamp(mask_val, 0.5, 1.0);
    COLOR = vec4(0.0, 0.0, 0.0, alpha);
}

