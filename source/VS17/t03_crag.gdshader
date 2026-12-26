shader_type spatial;
render_mode cull_disabled,diffuse_lambert_wrap,specular_disabled;
uniform sampler2D grain: repeat_enable,filter_linear_mipmap;
varying vec3 place;
void vertex(){place=VERTEX;}
void fragment(){
 vec2 q=place.xz+vec2(.21,-.93)*place.y;
 float g=texture(grain,q*.006).r-.5;
 float s=texture(grain,q*.021+g*.24).r-.5;
 vec3 c=COLOR.rgb*(1.+g*.19+s*.13);
 float foot=1.-smoothstep(15.,211.,place.y+33.*g);
 c=mix(c,vec3(.53,.69,.76),.32*foot+.15*smoothstep(520.,1720.,distance(place,CAMERA_POSITION_WORLD)));
 if(!OUTPUT_IS_SRGB)c=pow(c,vec3(2.2));
 ALBEDO=c*.85;
 EMISSION=c*.21;
 ROUGHNESS=1.;
}
