shader_type spatial;
render_mode cull_disabled,specular_disabled;
uniform vec3 hour=vec3(1.,0.,0.);
uniform sampler2D sprigs15:repeat_disable,filter_linear_mipmap;
uniform float breeze=1.;
uniform vec3 wind12;
uniform vec4 focus15;
uniform sampler2D paper: repeat_enable, filter_linear_mipmap;
varying vec3 point;
varying vec3 paint;
void vertex(){
 point=VERTEX;
 float phase=wind12.z;
 vec2 air=wind12.xy*.35;
 if(UV.x>5.9){
  float cloth=UV.y;
  float ripple=sin(phase*4.18+VERTEX.x*2.9+VERTEX.z*.85-2.9*cloth);
  VERTEX.xz+=(air*(.179+.088*ripple)+vec2(.014,.065)*ripple)*cloth;
  VERTEX.y+=cloth*cloth*(.048+.046*ripple);
 }else if(abs(UV.x-2.)<.1 || UV.x>3.8){
  float a=sin(phase*1.53+VERTEX.x*.65+VERTEX.z*.78);
  float gust=sin(phase*2.51+VERTEX.z*2.2+VERTEX.y*1.67);
  float twig=1.-step(4.5,UV.x);
  float edge15=step(4.08,UV.x)*twig;
  twig*=1.+edge15*(UV.y*.88-.66);
  float short_stem=1.-step(3.,UV.x);
  VERTEX.xz+=(air*(.027+.069*a)*(1.-short_stem*.63)+twig*air*.041*gust)*breeze;
  VERTEX.y+=twig*.024*gust*breeze;
  VERTEX.y+=short_stem*.008*sin(phase*2.1+VERTEX.x*2.+VERTEX.z)*breeze;
 }
 paint=pow(max(COLOR.rgb,vec3(.001)),vec3(.515));
}
void fragment(){
 if(focus15.w>.5 && UV.x>1.9 && UV.x<5.9 && abs(UV.x-3.)>.11){
  vec3 ray=CAMERA_POSITION_WORLD-focus15.xyz;
  float span=max(length(ray),.001);
  vec3 dir=ray/span;
  vec3 v=point-focus15.xyz;
  float along=dot(v,dir);
  if(along>0. && along<span+.18){
   float d=length(v-dir*along);
   float gate=mix(.85,.55,along/span);
   if(d<gate || distance(CAMERA_POSITION_WORLD,point)<.83)discard;
  }
 }
 vec3 ink=paint;
 float evening=hour.y*.74+hour.z;
 float window=1.-step(.1,abs(UV.x-1.));
 float glow=1.-step(.1,abs(UV.x-3.));
 float grain=texture(paper,(point.xy+point.zy*.61)*.88).r-.5;
 ink*=1.+.117*grain;
 if(UV.x>5.9){
  ink*=1.+.066*sin(point.x*17.+point.z*7.3+wind12.z*1.6);
  EMISSION=ink*mix(vec3(.268,.254,.244),vec3(.128,.086,.082),hour.z);
 }else
 if(window>.5){
  float stripe=smoothstep(.26,.95,sin(dot(point,vec3(1.43,2.2,1.21))+.4*grain));
  float sky=pow(1.-abs(dot(NORMAL,VIEW)),1.5);
  float on=UV.y;
  float bounce=.68+.32*smoothstep(.0,.76,abs(sin(point.y*1.33)));
  bounce*=.976+.024*sin(wind12.z*.866+floor(point.x)*2.);
  bounce*=1.-.21*smoothstep(1.96,2.32,point.y-16.)*(1.-smoothstep(2.4,3.6,point.y-16.));
  vec3 amber=vec3(1.,.712,.363)*bounce;
  ink=mix(ink*.74+vec3(.115,.174,.209)*(stripe*.58+sky),amber,on*evening*.88);
  EMISSION=ink*(.252+.681*evening*on);
 }else if(glow>.5){
  float fres=1.-max(dot(NORMAL,VIEW),0.);
  ink=vec3(.17,.46,.78);
  EMISSION=mix(vec3(.79,.98,1.),vec3(.21,.56,.99),smoothstep(.1,.84,fres))*(.69+evening*.32);
 }else{
  float leaf=step(1.9,UV.x);
  float fleck=texture(paper,point.xy*.54+point.zy*.36+vec2(.018*TIME,0.)).r;
  vec3 green=mix(vec3(.76,.9,.97),vec3(1.06,1.04,.95),smoothstep(.38,.63,fleck));
  ink*=mix(vec3(1.),green,leaf);
  if(UV.x>3.9){
   float edge=1.-step(4.5,UV.x);
   ink*=mix(vec3(.944,.954,.99),vec3(1.12,1.085,1.012),edge);
   ink=mix(ink,paint,.43);
   float crown=smoothstep(19.2,22.6,point.y+.43*grain);
   ink=mix(ink,vec3(.68,.824,.326),(.09+.14*edge)*crown);
   ink*=mix(vec3(.91,1.,1.047),vec3(1.035,1.018,1.02),crown);
  }
  ink+=leaf*vec3(.06,.042,.032)*smoothstep(.56,.71,fleck);
  EMISSION=ink*mix(vec3(.08,.088,.12),vec3(.23,.34,.33),leaf)*(1.-hour.z*.77);
 }
 float eave=smoothstep(17.45,19.62,point.y)*(1.-smoothstep(19.62,20.35,point.y));
 if(UV.x<1.5)ink*=mix(vec3(1.),vec3(.69,.742,.84),eave);
 if(UV.x>4.07 && UV.x<4.46){
  float alt=step(4.26,UV.x);
  vec2 uv15=vec2((UV.x-4.12-.16*alt)/.12,UV.y);
  vec4 stamp=texture(sprigs15,uv15);
  float cov=mix(stamp.b,stamp.a,alt);
  if(cov<.41)discard;
  float shade=mix(stamp.r,stamp.g,alt)/max(.41,cov)-.58;
  ink*=vec3(1.039,.984,.99)+vec3(.84,.63,.56)*shade;
  EMISSION=ink*vec3(.216,.303,.309)*(1.-hour.z*.78);
 }else if(abs(UV.x-2.)<.12){
  ink=mix(ink,paint,.53);
  EMISSION=ink*vec3(.241,.246,.28)*(1.-hour.z*.71);
 }
 ALBEDO=ink;
 ROUGHNESS=1.;
}
void light(){
 float key=dot(NORMAL,LIGHT);
 if(UV.x>3.9 && UV.x<5.9)key=.49*key+.28;
 if(abs(UV.x-2.)<.1)key=.61*abs(key)+.14;
 float tone=.22*max(0.,key)+.46*smoothstep(-.16,.18,key)+.28*smoothstep(.5,.78,key);
 DIFFUSE_LIGHT+=ALBEDO*(LIGHT_COLOR/PI)*tone*ATTENUATION;
}

