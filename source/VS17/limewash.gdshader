shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform sampler2D tree_bounce:filter_linear_mipmap,repeat_disable;
uniform sampler2D paper : repeat_enable, filter_linear_mipmap;
uniform vec3 hours = vec3(1.,0.,0.);
uniform float paint_mix=1.;
varying vec3 pig;
varying vec3 wp;
void vertex(){
 wp=VERTEX;
 pig=OUTPUT_IS_SRGB?mix(COLOR.rgb*12.92,1.055*pow(max(COLOR.rgb,vec3(.000001)),vec3(1./2.4))-.055,step(vec3(.0031308),COLOR.rgb)):COLOR.rgb;
}
float hash(vec2 p){
 vec3 v=fract(p.xyx*vec3(.1031,.11369,.13787));
 v+=dot(v,v.yzx+19.19);
 return fract((v.x+v.y)*v.z);
}
uniform sampler2D pigment14:repeat_enable,filter_linear_mipmap_anisotropic;
float district14(vec2 pos14){
 float plaza=1.-smoothstep(67.,87.,length(pos14-vec2(0.,66.)));
 float street=1.-smoothstep(24.,36.,length(pos14-vec2(clamp(pos14.x,48.,108.),66.)));
 return max(plaza,street);
}
void fragment(){
 // UV = metres along the actual facade, UV2 = wall width and eave height.
 vec2 p=UV;
 float side=min(p.x,UV2.x-p.x);
 float eave=UV2.y-p.y;
 float u=p.x+wp.z*.03;
 float broad=texture(paper,vec2(u,p.y)*vec2(.081,.059)).r-.5;
 float dry=texture(paper,vec2(u+.34*p.y,p.y)*vec2(.57,1.36)).r-.5;
 float tooth=texture(paper,vec2(u,p.y-.1*u)*vec2(3.52,6.3)).r-.5;
 float foot=1.-smoothstep(.27,1.57,p.y+dry*.30+broad*.64);
 float fade=1.-smoothstep(40.,113.,distance(wp,CAMERA_POSITION_WORLD));
 float corner=1.-smoothstep(.24,.34,side);
 // Lime, exposed stone and dry strokes, in facade coordinates.
 float zone14=district14(wp.xz);
 vec2 coord14=p+UV2*1.13;
 vec4 ground14=texture(pigment14,coord14*.092)-.5;
 vec4 chalk14=texture(pigment14,vec2(coord14.x,coord14.y+.057*p.x)*vec2(.245,.29))-.5;
 float loss14=ground14.r+.39*ground14.g+.24*chalk14.a;
 float scuff14=smoothstep(.062,.247,loss14+.11*foot);
 vec2 g=(p+zone14*(ground14.ag*.029+chalk14.ba*.014))/vec2(.87,.39);
 vec2 fw=max(fwidth(g),vec2(.0002));
 g.x+=mod(floor(g.y),2.)*.5;
 vec2 cell=floor(g);
 vec2 r=.5-abs(fract(g)-.5);
 float joint=max(1.-smoothstep(.002,.028+fw.x*.54,r.x),1.-smoothstep(.004,.041+fw.y*.54,r.y));
 joint*=1.-smoothstep(.04,.28,max(fw.x,fw.y));
 float pick=hash(cell+floor(UV2.y)*11.3);
 float brick=max(corner,max(foot,smoothstep(.013,.33,broad+dry*.34)*smoothstep(.45,.84,pick)));
 brick=mix(brick,max(max(corner,foot),scuff14*(.41+.59*pick)),zone14);
 float mineral=(.187*broad+.071*dry+.053*tooth)*fade;
 vec3 terra=mix(vec3(.849,.72,.621),vec3(1.,.992,.948),pick);
 vec3 hue=mix(pig,vec3(.878,.807,.708),.18);
 hue*=mix(vec3(1.),terra,brick*.69);
 float vein=texture(paper,vec2(u*.36,p.y*.089)).r-.5;
 hue+=vec3(mineral-.153*joint*brick)+vec3(.047,.018,-.027)*vein;
 float salt14=chalk14.g+.46*chalk14.b;
 float dab14=smoothstep(.095,.212,salt14+.41*ground14.g)-.25;
 float tint14=hash(floor(UV2*5.+.5))-.5;
 vec3 glaze14=vec3(1.023,.998,.962)+vec3(.087,.032,-.073)*tint14;
 glaze14+=vec3(.108,.098,.086)*ground14.g+vec3(.031,.064,.11)*ground14.r;
 glaze14+=vec3(.066*salt14+.034*dab14-.038*scuff14);
 hue*=mix(vec3(1.),glaze14,zone14);
 float apron=1.-smoothstep(.1,1.16,p.y);
 hue*=1.-.125*apron;
 // Worn pigment lies under the eaves, with a narrow highlight on the border.
 float belt=1.-smoothstep(.061,.105,abs(p.y-4.725));
 hue=mix(hue,vec3(.57,.513,.439),belt*.49*fade);
 // Upper storey reflected sky and soft contact under cornices.
 float shelter=.31*(1.-smoothstep(.28,1.37,eave))+.216*(1.-smoothstep(.0,.97,4.45-p.y))*step(p.y,4.45);
 hue*=mix(vec3(.72,.752,.84),vec3(1.),smoothstep(.0,2.73,p.y))*(1.-shelter);
 float jade=1.-smoothstep(.067,.09,abs(eave-1.07));
 float gold=1.-smoothstep(.017,.035,abs(eave-1.164));
 float cornice=(1.-smoothstep(.0,.33,4.3-p.y))*step(p.y,4.3);
 hue*=vec3(1.)-vec3(.133,.108,.076)*cornice;
 hue=mix(hue,vec3(.361,.46,.52),jade*fade);
 hue=mix(hue,vec3(.98,.788,.488),gold*fade);
 vec2 near03=(wp.xz-vec2(-16.,26.))/vec2(128.,80.);
 float canopy03=texture(tree_bounce,near03).g*(1.-smoothstep(3.,8.,p.y));
 float shade03=canopy03*(.58+.42*smoothstep(-.11,.11,broad+.27*dry));
 hue*=1.-shade03*vec3(.23,.138,.124)*(.53+.47*hours.x);
 // Reconstruct the bay pitch in wall metres. Only the dressed street faces get reveals.
 float height=UV2.y;
 float span=UV2.x;
 float bays=max(2.,floor(span/3.59+.5));
 float stride=span/bays;
 float levels=max(1.,floor((height-4.37)/3.07));
 float storey=(height-4.37)/levels;
 float row=(p.y-4.37)/storey;
 float dx=abs(fract(p.x/stride)-.5)*stride;
 float dy=(fract(row)-.488)*storey;
 float front=1.-smoothstep(55.,55.45,wp.x);
 float gable=1.-smoothstep(.25,.46,abs(abs(wp.z-66.)-(16.45+.2465*(wp.x-66.75))));
 float active05=max(front,gable)*step(4.38,p.y)*fade;
 float recess=(1.-smoothstep(.64,.934,dx))*(1.-smoothstep(.971,1.292,abs(dy)));
 float below=(1.-smoothstep(.642,1.018,dx))*(1.-smoothstep(.03,.563,-dy-1.01))*step(dy,-1.01);
 float streak=(1.-smoothstep(.018,.17,abs(dx-.64+.077*broad)))*smoothstep(.067,.32,-dy-1.08);
 float flank=1.-smoothstep(.14,.51,side);
 hue*=1.-vec3(1.,.889,.724)*active05*(.196*recess+.268*below+.102*streak+.091*flank);
 hue=mix(hue,hue*vec3(1.051,.981,.937),smoothstep(73.,78.,wp.z)*.69);
 float dirt14=zone14*active05*(below+.58*streak)*(.71+.54*loss14+.42*chalk14.g);
 hue*=1.-vec3(.16,.094,.029)*dirt14;
 hue+=zone14*vec3(-.041,-.007,.082)*(shelter+apron*.37);
 ALBEDO=mix(pig,hue,paint_mix);
 EMISSION=hue*vec3(.024,.033,.054)*paint_mix*(1.-hours.z*.81);
 ROUGHNESS=.97;
}
