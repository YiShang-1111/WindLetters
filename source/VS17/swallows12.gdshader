shader_type spatial;
render_mode unshaded,cull_disabled;
uniform float clock12;
uniform vec3 light12;
void vertex(){
 float lag=float(INSTANCE_ID)*1.84;
 float beat=sin(clock12*22.7+lag-UV.x*1.44);
 float stroke=smoothstep(-.6,.25,sin(clock12*2.39+lag));
 VERTEX.y+=max(UV.x-.069,0.)*(beat*stroke*.96+.132)+.26*sin(clock12*2.1+lag);
}
void fragment(){
 ALBEDO=mix(vec3(.085,.116,.206),vec3(.23,.16,.237),light12.y);
}
