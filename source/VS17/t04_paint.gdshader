shader_type spatial;
render_mode cull_disabled,diffuse_lambert,specular_disabled;
uniform float evening=0.;
float hash(vec2 q){
 vec3 a=fract(q.xyx*vec3(.1031,.1030,.0973));
 a+=dot(a,a.yzx+33.33);
 return fract((a.x+a.y)*a.z);
}
void fragment(){
 vec2 t=UV2;
 float k=round(UV.x);
 vec3 c=COLOR.rgb;
 vec2 fw=fwidth(t);
 float fade=1.-smoothstep(.042,.27,max(fw.x,fw.y));
 float wash=sin(t.x*3.11+sin(t.y*1.71))*cos(t.y*2.57);
 c*=1.+.044*wash*fade;
 if(k==2.){
  vec2 p=t/vec2(.308,.264);
  float row=floor(p.y);
  p.x+=mod(row,2.)*.5;
  vec2 f=fract(p);
  float tile=hash(floor(p))-.5;
  float y=f.y-.21*pow(abs(f.x*2.-1.),2.);
  float shade=smoothstep(.06,.28,f.x)*(1.-smoothstep(.37,.99,f.x));
  float seam=1.-smoothstep(.006,.104,min(abs(y),min(f.x,1.-f.x)));
  c*=1.+fade*(.153*tile+.144*shade-.055-.28*seam+.14*(1.-smoothstep(.04,.17,abs(y-.11))));
 }
 if(k==1.)c*=1.+.031*fade*sin(17.*t.x+4.*sin(14.*t.y));
 if(k==3.)c+=vec3(.11,.17,.24)*(.58+.29*sin(t.x+t.y));
 vec3 al=c*.896;
 vec3 lit=c*vec3(.127,.14,.165)*(1.-.8*evening);
 if(k==3.)lit+=vec3(1.,.58,.21)*evening;
 if(k==4.)lit+=.21*c;
 ALBEDO=OUTPUT_IS_SRGB?al:pow(max(al,vec3(.001)),vec3(2.2));
 EMISSION=OUTPUT_IS_SRGB?lit:pow(max(lit,vec3(.001)),vec3(2.2));
 ROUGHNESS=.89;
}
