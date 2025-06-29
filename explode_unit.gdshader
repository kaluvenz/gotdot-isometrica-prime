shader_type canvas_item;

uniform vec2 frame_uv_min = vec2(0.0, 0.0);
uniform vec2 frame_uv_max = vec2(1.0, 1.0);
uniform vec2 grid_size = vec2(4.0, 4.0);
uniform float time = 0.0; // explosion progress from 0 to 1
uniform float explode_strength = 64.0;

void fragment() {
    // Remap global UV to 0..1 inside the current frame rectangle
    vec2 uv_in_frame = (UV - frame_uv_min) / (frame_uv_max - frame_uv_min);

    vec2 cell = 1.0 / grid_size;
    vec2 cell_id = floor(uv_in_frame / cell);
    vec2 cell_uv = fract(uv_in_frame / cell);

    vec2 cell_center = (cell_id + 0.5) * cell;
    vec2 dir = normalize(cell_center - vec2(0.5));
    if(length(dir) < 0.001) {
        dir = vec2(0.0, 1.0); // push center cell upward to move it
    }

    // Convert explode_strength in pixels to UV space relative to the full texture
    vec2 tex_size = vec2(textureSize(TEXTURE, 0));
    // Since we're sampling only a frame, scale explode_strength to frame size in pixels
    vec2 frame_pixel_size = (frame_uv_max - frame_uv_min) * tex_size;
    vec2 offset_uv = dir * time * explode_strength / frame_pixel_size;

    // Calculate the sample position inside the frame, after offset
    vec2 sample_pos = cell_uv * cell - offset_uv;

    // Clamp sampling inside the chunk (0..cell)
    if(sample_pos.x < 0.0 || sample_pos.x > cell.x || sample_pos.y < 0.0 || sample_pos.y > cell.y) {
        COLOR = vec4(0.0); // transparent outside chunk
    } else {
        // Map sample_pos back to global UV within frame
        vec2 sample_uv_in_frame = cell_id * cell + sample_pos;
        vec2 sample_uv = frame_uv_min + sample_uv_in_frame * (frame_uv_max - frame_uv_min);

        COLOR = texture(TEXTURE, sample_uv);
        COLOR.a *= 1.0 - time;
    }
}