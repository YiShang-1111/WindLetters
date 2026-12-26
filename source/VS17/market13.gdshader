shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
uniform vec4 focus13=vec4(0.);
uniform bool stone16=false;
uniform float lamps=0.;
varying vec3 pig;
varying vec3 wp;
varying vec2 attr;
float grain(vec2 cell){
 vec3 v=fract(vec3(cell.xyx)*.1031);
 v+=dot(v,v.yxz+19.19);
 return fract((v.x+v.y)*v.z);
}
void vertex(){
 float kind=floor((UV2.y+.1)/100.);
 attr=vec2(kind,UV2.y-100.*kind);
 pig=mod(floor(UV2.x/vec3(65536.,256.,1.)),256.)/255.;
 wp=VERTEX;
 float faraway=smoothstep(112.,183.,distance(CAMERA_POSITION_WORLD,wp));
 if(kind==3.)VERTEX+=NORMAL*(faraway*.302);
 if (kind==1.)VERTEX.y+=faraway*.115;
}
void fragment(){
 // Fade only obstructions lying between the follow camera and the player.
 // Keep all world geometry behind the player, including the distant kiosks.
 if(focus13.w>0.){
  vec3 to_eye=CAMERA_POSITION_WORLD-focus13.xyz;
  float span=length(to_eye);
  vec3 axis=to_eye/max(.001,span);
  vec3 relative=wp-focus13.xyz;
  float depth=dot(relative,axis);
  if(depth>.02 && depth<span+.15){
   float off_axis=length(relative-axis*depth);
   float limit=mix(1.05,.53,depth/max(span,.01));
   float fade13=(1.-smoothstep(limit*.77,limit*1.53,off_axis))*smoothstep(.02,.34,depth);
   fade13=max(fade13,1.-smoothstep(.76,1.43,distance(wp,CAMERA_POSITION_WORLD)));
   if(fade13>0. && fade13>fract(52.982*fract(dot(FRAGCOORD.xy,vec2(.06711056,.00583715)))))discard;
  }
 }


 vec3 c=pig;vec3 glow=vec3(0.);
 float k=floor(attr.x+.5);
 vec2 p=UV;
 vec2 dd=fwidth(p);
 float fade=1.-smoothstep(.023,.182,max(dd.x,dd.y));
 if(k==1.){
  vec2 t=p*vec2(3.06,3.84);
  t.x+=.5*mod(floor(t.y),2.);
  vec2 e=fract(t);
  float crease=smoothstep(.438,.49,max(abs(e.x-.5),abs(e.y-.5)));
  c*=1.+fade*(.104*(grain(floor(t))-.5)-.164*crease+.066*cos(e.x*6.28)+.145*(e.y-.5));
 }else if(k==2.){
  float border=max(abs(p.x-.5),abs(p.y-.5));
  float aperture=(1.-smoothstep(.303,.344,border))*smoothstep(.033,.069,min(abs(p.x-.5),abs(p.y-.555)));
  c=mix(c,vec3(.184,.254,.334)+.16*p.y,aperture);
  glow=lamps*aperture*vec3(.66,.36,.157);
 }else if(k==3.){
  vec2 h=vec2(mod(floor(attr.y+.1),10.),floor((attr.y+.1)*.1));
  vec2 t=p*h;
  vec2 q=fract(t);
  float x=abs(q.x-.5),y=abs(q.y-.53);
  float er=max(x*1.37,y);
  float key=grain(floor(t)+floor(wp.xz*.005));
  float a=clamp(.34*max(h.x*dd.x,h.y*dd.y),.001,.138);
  c*=1.-.12*(1.-smoothstep(.0,.29,q.y));
  c*=1.-.16*(1.-smoothstep(.003,.036+a,abs(q.y-.075)));
  c*=1.-.109*(1.-smoothstep(.002,.033+a,abs(q.x-.142)));
  float rim=1.-smoothstep(.303-a,.31+a,er);
  c=mix(c,vec3(.906,.838,.714),rim*.92);
  float glass=1.-smoothstep(.231-a,.249+a,er);
  vec3 glassC=mix(vec3(.132,.191,.246),vec3(.283,.355,.407),key);
  glassC+=.061*q.y;
  c=mix(c,glassC,glass);
  c=mix(c,vec3(.744,.699,.614),glass*fade*(1.-smoothstep(.007,.024,min(x,y)))*.576);
  glow=lamps*glass*vec3(.653,.335,.137)*key;
 }else if(k==7.){
  // Historical quarter: limestone lintels, arched ground lights, leaded
  // crossbars and hanging shutters. All frequencies use the same footprint.
  vec2 h=vec2(mod(floor(attr.y+.1),10.),floor((attr.y+.1)*.1));
  vec2 t=p*h;
  vec2 q=fract(t);
  float a=clamp(.49*max(h.x*dd.x,h.y*dd.y),.004,.129);
  float x=abs(q.x-.5);
  float y=q.y-.503;
  float arch=1.-step(1.,t.y);
  float cap=mix(y-.289,length(vec2(x*1.175,max(y-.105,0.)))-.215,arch);
  float cut=max(max(x-.186,-.282-y),cap);
  float outline=1.-smoothstep(.037-a,.051+a,cut);
  float glass=1.-smoothstep(-.014-a,.003+a,cut);
  float key=grain(floor(t)+floor(attr.y));
  float f=1.-smoothstep(.057,.148,a);
  vec3 ink=mix(vec3(.25,.32,.38),vec3(.34,.419,.459),key);
  vec3 accent=mix(vec3(.30,.433,.407),vec3(.543,.284,.23),step(.5,fract(attr.y*.37)));
  float frame=1.-smoothstep(.004,.021+a,min(x,abs(y-.086)));
  float cornice=1.-smoothstep(.019,.046+a,abs(q.y-.085));
  float shade=1.-smoothstep(.015,.055+a,abs(x-.294));
  float shutter=shade*(1.-smoothstep(.233,.271+a,abs(y)))*(1.-arch);
  c*=.846+.154*smoothstep(.01,.48,q.y);
  c*=1.-.163*cornice-.128*smoothstep(.946,.999,p.y);
  c=mix(c,accent,shutter*f*smoothstep(91.,142.,distance(CAMERA_POSITION_WORLD,wp)));
  c=mix(c,vec3(.882,.812,.706),outline);
  ink+=.109*q.y+.077*smoothstep(.5,.565,q.y-q.x*.33);
  c=mix(c,ink,glass);
  c=mix(c,vec3(.875,.796,.66),glass*frame*f*.866);
  glow=lamps*glass*(1.-frame*f)*vec3(.643,.361,.164)*(.31+.69*key);
 }else if(k==8.){
  vec2 e=min(p,1.-p);
  float rim=smoothstep(.08,.134,e.x)*smoothstep(.048,.073,e.y);
  float slat=fract(16.*p.y);
  float line=1.-smoothstep(.06,.23,abs(slat-.225));
  c*=.923+.121*p.y+rim*fade*(.13*slat-.207*line);
  float band=1.-smoothstep(.008,.021+min(dd.y,.021),abs(e.y-.117));
  c=mix(c,vec3(.78,.576,.292),band*fade);
 }else if(k==9.){
  vec2 ink=(p-.5)*2.;
  float r=length(ink);
  float sw=1.-smoothstep(.0,.067,abs(max(abs(ink.x),abs(ink.y))-.876));
  float heat=1.-smoothstep(.211,.253,length(ink-vec2(0.,.13)));
  float ray=(1.-smoothstep(.062,.123,abs(sin(atan(ink.y-.13,ink.x)*8.))))*(1.-smoothstep(.31,.49,r));
  float wave=1.-smoothstep(.011,.064,abs(abs(ink.y+.363-.067*sin(ink.x*6.))-.1));
  c=mix(c,vec3(.984,.823,.514),max(sw,max(heat,max(ray,wave*(1.-smoothstep(.382,.674,abs(ink.x)))))));
 }else if(k==4.){
  float strip=fract(attr.y*p.x);
  c=mix(c,vec3(.955,.831,.653),smoothstep(.46,.53,strip));
  float hem=abs(p.y-.154);
  c=mix(c,vec3(.773,.559,.252),1.-smoothstep(.021,.045,hem));
  c*=.967+.047*cos(25.13274*strip);
  c*=.73+.27*smoothstep(.022,.2,p.y);
  c*=1.-.158*smoothstep(.834,1.,p.y);
 }else if(k==5.){
  float tex=grain(floor(wp.xz*3.+wp.y*2.));
  c*=1.+.093*sin(dot(wp,vec3(2.31,1.62,1.28)))+.119*(tex-.5);
 }
 if(k==6.){
  // Ground contact for planters and stalls now follows the paving receiver.
  // Preserve the original separate 16.313 m footmarks.
  if(stone16 && wp.y>16.32 && wp.y<16.35) discard;
  float radius=length((p-.5)*2.);
  c=mix(c,vec3(.86,.793,.728),smoothstep(.54,1.,radius));
  c*=.919+.081*smoothstep(.72,.97,radius);
 }
 // Paired bookshop and apothecary roofs. Mirror about the lane and work in local metres.
 vec2 pos05=vec2(wp.x-65.517,abs(wp.z-66.)-20.416);
 float depth05=dot(pos05,vec2(-.239,.971));
 float along05=dot(pos05,vec2(.971,.239));
 // Limit the recolour to the original slate swatches on these two parcels.
 float local05=step(abs(depth05),5.55)*step(abs(along05),10.48);
 float blue05=step(.106,pig.b-pig.r)*step(.024,pig.g-pig.r);
 if(k==0. && blue05>.5 && wp.z>74. && wp.y>36. && wp.y<39.97 && local05>.5){
  c=mix(c,vec3(.428,.255,.239),.92);
 }
 local05*=blue05*step(32.91,wp.y);
 if(k==1. && local05>.001){
  float north=step(wp.z,66.);
  vec3 tile05=mix(vec3(.635,.354,.237),vec3(.225,.399,.462),north);
  vec2 grid=p*vec2(2.57,3.12);
  float row=floor(grid.y);
  grid.x+=.5*mod(row,2.);
  vec2 q=fract(grid);
  float paint=grain(floor(grid));
  float lap=smoothstep(.82,.987,q.y+.089*cos(6.283*q.x));
  float cut=1.-smoothstep(.006,.066,min(q.x,1.-q.x));
  float variation=.121*(grain(floor(grid*.31))-.5)+.093*(paint-.5);
  float light=.064*sin(6.283*q.x)+.11*(q.y-.5)-.276*lap-.119*cut;
  vec3 wash=tile05*(.99+fade*(variation+light))+.025*vec3(1.,.79,.48)*sin(.72*along05+depth05);
  c=mix(c,wash,local05*.956);
 }
 if(!OUTPUT_IS_SRGB)c=pow(max(c,vec3(0.)),vec3(2.2));
 ALBEDO=c*(k==3.?.761:.836);
 EMISSION=c*vec3(.209,.21,.245)*(1.-.819*lamps)+glow;
 ROUGHNESS=.97;
}
