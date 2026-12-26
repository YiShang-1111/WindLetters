shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
// Surface kinds: 0 plain, 1 ashlar, 2 walkway, 3 timber, 4 amber pane,
// 5 brass, 6 swallow-tail, 7 roof shingles, 8 cobbles, 9 lamp.
uniform float sunset=0.;
uniform float wind=0.;
varying vec3 ws;
float hash(vec2 q){
 vec3 a=fract(q.xyx*vec3(.1031,.1030,.0973));
 a+=dot(a,a.yzx+33.33);
 return fract((a.x+a.y)*a.z);
}
uniform vec4 street_air=vec4(0.);
void vertex(){
	vec3 flow=transpose(mat3(MODEL_MATRIX))*vec3(street_air.x,0.,street_air.y);

 ws=VERTEX;
 if (abs(UV.x-6.)<.4){
   // Slide along the facade and lift away from masonry.
   vec2 n=normalize(NORMAL.xz+vec2(.00001));
   vec2 lateral=flow.xz-n*dot(flow.xz,n);
   VERTEX.xz+=lateral*(.079+.014*street_air.z)*UV.y;
 }
}
void fragment(){
 float k=floor(UV.x+.5);
 vec3 c=COLOR.rgb;
 vec2 st=UV2;
 vec2 fw=max(vec2(.001),fwidth(st));
 float lightFringe=pow(1.-abs(dot(VIEW,NORMAL)),2.);
 float patina=.022*sin(st.x*3.91+sin(st.y*2.34)+st.y*1.20)+.014*sin(st.y*6.27-cos(st.x*3.37));
 // The 42 m curtain is many times the size of a stair or a bridge pier.
 // Keep the joints legible up close and remove the heat-map effect as
 // soon as the shorter side of a stone occupies fewer than six pixels.
 bool curtain=(k==1. && UV.y>.92);
 float footprint=max(fw.x,fw.y);
 if (curtain) {
   float broad=.008*sin(st.x*.74+sin(st.y*.57))+.006*cos(st.y*.97+sin(st.x*.67));
   patina=patina*(.42*(1.-smoothstep(.047,.178,footprint)))+broad*(1.-smoothstep(.39,1.33,footprint));
 }
 c*=1.+patina;
 if (k==1.||k==2.||k==7.||k==8.) {
  vec2 size=k==1. ? vec2(1.03,.49) : (k==2. ? vec2(.883,.63): (k==7. ? vec2(.34,.205):vec2(.50,.347)));
  if(curtain) size=vec2(1.46,.663);
  vec2 cells=st/size;
  float row=floor(cells.y);
  cells.x+=.5*mod(row,2.)+.133*hash(vec2(row,0.));
  vec2 f=fract(cells);
  vec2 gap=min(f,1.-f)*size;
  float paint=hash(floor(cells))-.5;
  float w=k==8.?.012:.009;
  vec2 aa=fw*.64;
  vec2 cov=(1.-smoothstep(vec2(w)-aa,vec2(w)+aa,gap))*min(vec2(1.),vec2(w)/aa);
  float fade=1.-smoothstep(.069,.31,max(fw.x,fw.y));
  float mortar=max(cov.x,cov.y);
  if(curtain) {
   float px=max(fw.x/size.x,fw.y/size.y);
   float depth=1.-smoothstep(.040,.216,px);
   c*=1.+depth*(paint*.093-mortar*.236);
  } else {
   c*=1.+fade*(paint*.133-mortar*.342);
  }
  if (k==7.) c*=1.-fade*.15*(1.-f.y)*(1.-f.y);
 }
 if(k==3.) c*=1.+.068*sin(st.x*17.+sin(st.y*2.9)+sin(8.*st.x))*(1.-smoothstep(.08,.26,fw.x));
 if(k==6.) c*=1.+.074*sin(ws.x*3.94+ws.y*.50+wind*.57);
 if (k==1.||k==2.||k==8.){
  float lum=dot(c,vec3(.26,.63,.11));
  float pale=smoothstep(.47,.65,c.g)*(1.-smoothstep(.135,.225,c.r-c.g));
  c=mix(c,lum*vec3(.972,.968,.945),pale*.835);
 }
 if(k==1. && UV.y>1.5){
   float h=st.y-(UV.y-2.);
   float wear=.5+.22*sin(ws.x*1.22+ws.z*.79)+.12*sin(st.x*3.03+st.y*2.);
   c*=mix(vec3(.67,.71,.74),vec3(1.),smoothstep(-.65,2.65,h+wear*.68));
   c*=1.-.19*smoothstep(39.3,40.95,ws.y);
 }
 if(k==1. && UV.y>1.5){
   float cloud=sin(dot(ws.xz,vec2(.26,-.19))+sin(ws.y*.41))*.013;
   float h=ws.y-UV.y+2.;
   c*=vec3(1.03,1.003,.953)*(1.+cloud);
   c*=.90+.10*smoothstep(2.2,12.,h);
 }
 if(!OUTPUT_IS_SRGB) c=pow(max(vec3(0.),c),vec3(2.2));
 ALBEDO=c;
 EMISSION=c*(k==6.?.215:(k==2.||k==8.?.084:.115));
 if(k==4.) EMISSION+=vec3(1.,.55,.19)*UV.y*sunset+vec3(.16,.23,.27)*lightFringe*(1.-sunset);
 if(k==9.) EMISSION+=vec3(1.,.70,.29)*(.41+.81*sunset);
 if(k==5.) EMISSION+=c*(.16+.185*lightFringe);
 if(k==10.) EMISSION+=vec3(.06,.39,.44)*(.39+.83*sunset);
 ROUGHNESS=k==5.?.41:.94;
}
