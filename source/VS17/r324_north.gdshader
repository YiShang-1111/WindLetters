shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
uniform float dusk = 0.;
varying vec3 p;
void vertex(){p=VERTEX;}
float hash(vec2 q){vec3 z=fract(q.xyx*vec3(.1031,.103,.0973));z+=dot(z,z.yzx+33.33);return fract((z.x+z.y)*z.z);}
float line(float x,float r,float a){ return 1.-smoothstep(max(.001,r-a),r+a,abs(x)); }
void fragment(){
 vec3 c=COLOR.rgb;
 vec3 chalk=vec3(.894,.86,.797),frame=vec3(.969,.942,.862),inner=vec3(.308,.317,.393),em=vec3(0.);
 float k=floor(UV2.x+.5);
 float wear=.022*sin(.7*p.x+2.1*p.y+sin(p.z))+.014*cos(3.21*p.z+1.19*p.x+2.94*p.y);
 if(k==1.){
  float groups=floor(UV2.y+.02);float rows=round(fract(UV2.y)*10.);
  vec2 pl=UV*vec2(groups,rows);
  vec2 uv=fract(pl);float dist=max(fwidth(pl.x),fwidth(pl.y));float aa=min(.58,dist*.81); float haze=smoothstep(.078,.54,dist);
  float fade=1.-smoothstep(.014,.145,dist);
  vec2 q=vec2(2.*uv.x-1.,max(0.,uv.y-.691)*3.94);
  float r=length(q);
  float fg=smoothstep(.77-aa,.81+aa,r);
  vec3 gl=inner*(.742+.438*uv.y+.12*hash(floor(pl)+floor(p.xz*.02)));
  float y=abs(uv.y-.362);
  float sub=min(.071,dist*.33);float sash=max(line(q.x,.041,sub),max(line(y,.022,sub),line(uv.y-.674,.013,sub)));
  float fan=line(sin(atan(q.y+.00001,q.x)*5.),.112,sub)*smoothstep(.682,.739,uv.y);
  gl+=vec3(.116,.127,.164)*smoothstep(.287,.91,uv.x*.36+.71*uv.y);
  float horizon=uv.y*.83-uv.x*.335;
  float wash=smoothstep(.24,.31,horizon)-smoothstep(.41,.487,horizon);
  gl+=(1.-dusk)*fade*vec3(.094,.151,.171)*(.56*wash+.35*smoothstep(.196,.709,horizon));
  gl*=1.-fade*.31*smoothstep(.57,.786,r);
  float bright=max(sash,fan)*fade;
  gl=mix(gl,frame,bright*.94);
  gl=mix(gl,vec3(.569,.562,.556),haze*(.47-dusk*.43));vec3 ring=mix(chalk,frame,smoothstep(.87,.907,r));
  ring*=1.-.417*line(r-.856,.032,sub)*fade;
  c=mix(gl,ring,fg);
  c=mix(c,frame,line(uv.y,.058,sub));c=mix(c,vec3(.715,.698,.66),.84*smoothstep(.46,1.16,dist));
  em=dusk*(1.-fg)*(1.-bright)*vec3(.937,.528,.197)*(.128+.755*hash(floor(pl)+floor(p.xz*.02)));
 } else if(k==2.||k==0.){
  vec2 grid=k==2.?UV*vec2(2.183,2.731):vec2((p.x+p.z)*.837,p.y*1.471);
  float fade=1.-smoothstep(.153,.78,max(fwidth(grid.x),fwidth(grid.y)));
  grid.x+=mod(floor(grid.y),2.)*.5;
  float d=max(abs(fract(grid.x)-.5),abs(fract(grid.y)-.5));
  c*=1.+fade*((hash(floor(grid))-.5)*.134-smoothstep(.471,.499,d)*.167);
  if(k==2.)c*=1.+fade*.141*(fract(grid.y)-.5);
 }else if(k==3.){
  float x=abs(UV.x-.5);
  c=mix(chalk,c,.907*smoothstep(.256,.327,x));
  c*=1.-.167*line(x-.384,.029,.021);
 }else if(k==4.){
  vec2 q=abs(fract(UV*vec2(2.,3.))-.5);
  c=mix(c,vec3(.834,.657,.419),line(max(q.x,q.y)-.405,.026,.009));
 }else if(k==6.){
  // Cut into the existing solid riser: blind arches backed by shadowed masonry.
  float px=min(.087,max(fwidth(UV.x),fwidth(UV.y)));
  float t=length(vec2((UV.x-.5)*2.,max(0.,UV.y-.557)*1.964));
  float inset=(1.-smoothstep(.665-px,.699+px,t))*smoothstep(.043,.083,UV.y);
  float cut_line=line(t-.702,.023,px)+line(t-.817,.013,px);
  c*=1.-.314*cut_line;
  c=mix(c,c*vec3(.56,.591,.669)*(.732+UV.y*.315),inset);
  vec2 grid=UV*vec2(12.,14.);
  grid.x+=mod(floor(grid.y),2.)*.5;
  float fade=1.-smoothstep(.231,.912,max(fwidth(grid.x),fwidth(grid.y)));
  c*=1.+fade*((hash(floor(grid))-.5)*.116-smoothstep(.473,.499,max(abs(fract(grid.x)-.5),abs(fract(grid.y)-.5)))*.128);
  float a=atan(max(.001,UV.y-.557)*1.964,UV.x*2.-1.);
  float mortar=line(sin(a*14.0),.064,.013)*smoothstep(.557,.574,UV.y);
  c*=1.-mortar*.21*line(t-.759,.065,px)*fade;
  float base=1.-smoothstep(.126,.176,UV.y);
  c*=.89+.107*UV.y-base*.133*inset;
  c=mix(c,vec3(.61,.52,.367),line(t-.761,.016,px)*fade*.383);
 }else if(k==5.){
  c*=1.+sin(p.x*5.16+p.z*3.61+p.y*.772)*.114+wear*2.;
 }
 if(!OUTPUT_IS_SRGB)c=pow(max(c,vec3(.0)),vec3(2.2));
 ALBEDO=c*(.752+wear); EMISSION=c*vec3(.175,.191,.227)*(1.-dusk*.668)+em;
 ROUGHNESS=.932;
}
