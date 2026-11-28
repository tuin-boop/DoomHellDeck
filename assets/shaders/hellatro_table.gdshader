shader_type canvas_item;
// Pixel-stepped, slowly advected paint bands, implemented for Godot.
uniform vec4 deep_color : source_color = vec4(0.055,0.23,0.20,1.0);
uniform vec4 paint_color : source_color = vec4(0.15,0.43,0.32,1.0);
uniform vec4 light_color : source_color = vec4(0.28,0.52,0.37,1.0);
void fragment() {
 vec2 uv = floor(UV*vec2(720.0,470.0))/vec2(720.0,470.0);
 vec2 p = (uv-vec2(0.57,0.48))*vec2(1.53,1.0);
 float radius = length(p);
 float angle = atan(p.y,p.x)+radius*4.0-TIME*0.045;
 vec2 flow = vec2(cos(angle),sin(angle))*radius*8.0;
 for (int i=0;i<4;i++) {
  float f=float(i);
  flow += 0.33*vec2(sin(flow.y*1.2+TIME*0.06+f*1.7),cos(flow.x*1.1-TIME*0.05+f));
 }
 float ribbon=sin(flow.x*2.0+sin(flow.y*1.7))*0.5+0.5;
 float band=smoothstep(0.25,0.75,ribbon);
 vec3 color=mix(deep_color.rgb,paint_color.rgb,band);
 color=mix(color,light_color.rgb,smoothstep(0.82,1.0,ribbon)*0.4);
 float edge=1.0-smoothstep(0.35,0.95,radius)*0.28;
 COLOR=vec4(color*edge,1.0);
}
