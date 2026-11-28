shader_type canvas_item;
uniform float progress : hint_range(0.0,1.0) = 0.0;
void fragment() {
 vec4 source = texture(TEXTURE, UV);
 vec2 cell = floor(UV * 65.0);
 float noise = fract(sin(dot(cell,vec2(12.9898,78.233)))*43758.5453);
 float threshold = noise*0.65 + (1.0-UV.y)*0.35;
 float alive = step(progress,threshold);
 float edge = alive*(1.0-smoothstep(progress,progress+0.09,threshold));
 COLOR = vec4(mix(source.rgb,vec3(1.0,0.55,0.08),edge),source.a*alive);
}
