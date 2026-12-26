shader_type spatial;
render_mode cull_disabled,diffuse_lambert,specular_disabled;
uniform bool warm08=false;
uniform float evening=0.;
void fragment() {
 float k=round(UV.x);
 vec2 p=UV2;
 float detail=1.-smoothstep(.02,.13,length(fwidth(p)));
 vec3 c=COLOR.rgb;
 c*=1.+detail*.036*sin(p.y*16.+sin(p.x*5.))*cos(p.x*2.2);
 vec3 glow=c*.24*(1.-.78*evening);
 if(k==1.) glow+=c*.29; // gilt
 if(k==2.) glow+=c*(.64+.91*evening); // lantern
 if(k==3.) {
  float glass=.5+.5*sin(4.*p.x+2.*p.y);
  c+=vec3(.08,.14,.2)*glass;
  glow+=mix(c*.16,(warm08?vec3(1.,.624,.236)*(.91+.16*glass):vec3(.97,.54,.22)*(.81+.11*glass)),evening);
 }
 if(k==4.) glow+=c*(.23+.52*evening)*vec3(1.,.89,.74)+c*vec3(.13,.023,-.043)*(warm08?evening:0.);
 ALBEDO=OUTPUT_IS_SRGB?c*.91:pow(c*.91,vec3(2.2));
 EMISSION=OUTPUT_IS_SRGB?glow:pow(glow,vec3(2.2));
 ROUGHNESS=.87;
}
