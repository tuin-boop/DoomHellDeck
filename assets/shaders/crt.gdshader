shader_type canvas_item;
uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear;
void fragment() {
 vec2 uv = SCREEN_UV;
 vec2 fringe = vec2(SCREEN_PIXEL_SIZE.x * 0.6, 0.0);
 vec3 color = vec3(texture(screen_texture, uv + fringe).r, texture(screen_texture, uv).g, texture(screen_texture, uv - fringe).b);
 // Three physical pixels per line prevents the old one-pixel pattern
 // from aliasing into a uniform shade at pixel centres.
 float scanline = 1.0 - 0.14 * (0.5 + 0.5 * cos(FRAGCOORD.y * 2.0943951));
 float phosphor = 1.0 - 0.025 * (0.5 + 0.5 * cos(FRAGCOORD.x * 2.0943951));
 vec2 edge = uv * (1.0 - uv);
 float vignette = mix(0.78, 1.0, pow(clamp(edge.x * edge.y * 16.0, 0.0, 1.0), 0.3));
 float grain = fract(sin(dot(floor(uv / SCREEN_PIXEL_SIZE) + floor(TIME*12.0), vec2(12.9898,78.233))) * 43758.5453) - 0.5;
 COLOR = vec4(color * scanline * phosphor * vignette + grain * 0.009, 1.0);
}
