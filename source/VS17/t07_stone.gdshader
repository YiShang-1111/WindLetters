shader_type spatial;
render_mode cull_disabled,diffuse_lambert,specular_disabled;
uniform float dusk=0.;
uniform bool hull=false;
varying vec3 scene;
void vertex(){scene=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
float speck(vec2 p){return fract(sin(dot(p,vec2(43.31,77.73)))*3279.74);}
void fragment(){
 vec3 c=COLOR.rgb;
 float k=round(UV.x);
 vec2 uv=UV2;
 float detail=1.-smoothstep(.042,.25,length(fwidth(uv)));
 float wave=.04*sin(3.6*scene.x+scene.z*8.3)+.019*cos(19.*scene.z);
 if(k==1.){
  vec2 g=uv/vec2(.776,.389);
  g.x+=mod(floor(g.y),2.)*.5;
  vec2 seam=abs(fract(g)-.5);
  float joint=smoothstep(.454,.496,max(seam.x,seam.y));
  c*=1.+detail*((speck(floor(g))-.5)*.138-.216*joint+.048*cos(g.y*6.28+.83));
 }
 if(k==2.)c*=1.+detail*(.052*sin(uv.x*47.+sin(9.*uv.y))+.024*sin(uv.y*92.+sin(4.*uv.x)));
 if(k==3.)c*=1.+detail*.074*sin(uv.x*3.+uv.y*5.);
 if(scene.y<1.65){
  float h=scene.y*(hull?3.:1.)+wave;
  c=mix(c,vec3(.132,.306,.284),.66*(1.-smoothstep(.38,1.07,h)));
  c*=.7+.3*smoothstep(.36,.48,h);
  c+=vec3(.115,.145,.128)*(1.-smoothstep(.016,.064,abs(h-.49)));
  c+=vec3(.06,.142,.128)*pow(.5+.5*sin(9.*uv.x+15.*scene.y+1.3*sin(6.*uv.x+TIME)+TIME*1.2),6.)*(1.-smoothstep(.1,1.6,h));
 }
 vec3 extra=c*(.156-.106*dusk);
 if(k==9.)extra+=vec3(.67,.401,.176)*(.65+dusk);
 if(k==5.)extra+=.19*c;
 ALBEDO=OUTPUT_IS_SRGB?c*.92:pow(c*.92,vec3(2.2));
 EMISSION=OUTPUT_IS_SRGB?extra:pow(extra,vec3(2.2));
 ROUGHNESS=.91;
}
