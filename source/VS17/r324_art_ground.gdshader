shader_type spatial;
render_mode diffuse_lambert_wrap, specular_disabled;
uniform sampler2D t03_understory:repeat_disable,filter_linear_mipmap;
uniform sampler2D grain:repeat_enable, filter_linear_mipmap;
uniform sampler2D strata:repeat_disable, filter_linear_mipmap;
uniform sampler2D v16_sky_field:repeat_enable, filter_linear_mipmap;
uniform vec4 v16_weather=vec4(0.);
uniform vec3 v16_to_sun=vec3(-.58,.69,.44);
uniform float v16_clock=0.;
varying vec3 point;
varying vec3 incline;
void vertex(){
	point=VERTEX;
    incline=NORMAL;
    // Keep the sampler, triangles and walk surface unchanged; reduce
    // high frequency normal flicker on coarse vegetation at a distance.
    float side=smoothstep(1.03,1.21,length(VERTEX.xz/vec2(500.,410.)));
    NORMAL=normalize(mix(NORMAL,vec3(0.,1.,0.),.61*side));
}

// Metric sky visibility. All four street receivers use the same projected footprint.
uniform sampler2D plaza_contact : filter_linear_mipmap, repeat_disable;
uniform vec3 wind12;

uniform sampler2D canopy16:repeat_disable,filter_linear_mipmap;
uniform sampler2D speckle16:repeat_enable,filter_linear_mipmap;
vec2 map16(vec2 p16){return (p16+vec2(72.,6.))/vec2(192.,144.);}
// Trace the light through two crown heights, using a world-locked, wind-deformed leaf pattern.
// x = canopy cover, y = gaps, z = contact with walls, w = contact with planter bases.
vec4 garden16(vec3 p16,vec2 ray16,vec3 motion16){
 vec2 at16=p16.xz;
 vec2 base16=map16(at16);
 vec2 lo16=at16+ray16*max(0.,21.-p16.y);
 vec2 hi16=at16+ray16*max(0.,23.46-p16.y);
 vec2 ground16=texture(canopy16,base16).rg;
 float lower16=texture(canopy16,map16(lo16)).b*(1.-smoothstep(19.8,22.,p16.y));
 float upper16=texture(canopy16,map16(hi16)).a*(1.-smoothstep(22.1,24.6,p16.y));
 float cover16=1.-(1.-lower16)*(1.-upper16);
 float flutter16=sin(motion16.z*1.53+lo16.x*.65+lo16.y*.78);
 vec2 sway16=motion16.xy*(.009+.021*flutter16);
 vec4 cut16=texture(speckle16,(lo16+sway16)*.118);
 vec4 tips16=texture(speckle16,(hi16-sway16)*.217);
 float gaps16=smoothstep(.533,.646,.52*cut16.a+.31*tips16.a+.17*cut16.g);
 return vec4(cover16,gaps16,ground16);
}

uniform vec4 plaza_key = vec4(0.);
uniform vec4 plaza_step = vec4(0.);
uniform vec4 plaza_left = vec4(0.);
uniform vec4 plaza_right = vec4(0.);
uniform vec4 plaza_lift = vec4(1.);
float sole03(vec2 q,vec4 shoe,vec2 lift){
 vec2 axis=shoe.zw-shoe.xy;
 float along=clamp(dot(q-shoe.xy,axis)/max(.00004,dot(axis,axis)),0.,1.);
 vec2 gap=q-shoe.xy-axis*along;
 float d=dot(gap,gap);
 float h=smoothstep(.008,.153,mix(lift.x,lift.y,along));
 float radius=.042+along*.021+h*.043;
 float core=1.-smoothstep(.00015,radius*radius,d);
 float skirt=1.-smoothstep(.0001,radius*radius*4.21,d);
 return (.327*core+.215*skirt)*(1.-h);
}
vec3 lit03(vec3 world,vec3 ink,float tick){
 vec2 p=world.xz;
 vec2 uv=(p-vec2(-16.,26.))/vec2(128.,80.);
 if(plaza_key.w<=.001 || abs(world.y-16.)>1.35 || abs(p.x-24.)>96. || abs(p.y-66.)>72.)return ink;
 vec3 field=texture(plaza_contact,uv).rgb;
 float border16=min(min(uv.x,1.-uv.x),min(uv.y,1.-uv.y));
 field*=smoothstep(.0,.023,border16);
 vec4 garden= garden16(world,plaza_key.xy/5.07,wind12);
 float area16=max(1.-smoothstep(55.,70.,length(p-vec2(0.,66.))),1.-smoothstep(19.,34.,length(p-vec2(clamp(p.x,36.,102.),66.))));
 float wash16=area16*plaza_key.w;
 float foot=0.;
 if(plaza_step.w>.0 && dot(p-plaza_step.xy,p-plaza_step.xy)<1.21 && abs(world.y-plaza_step.z)<.42){
  foot=max(sole03(p,plaza_left,plaza_lift.xy),sole03(p,plaza_right,plaza_lift.zw))*plaza_step.w;
 }
 vec3 shade=vec3(.735,.701,.657)*field.r+vec3(.176,.14,.121)*field.g;
 float sky16=plaza_key.z;
 float edge16=max(.0,garden.z-field.r);
 vec3 contact16=vec3(.212,.176,.13)*edge16+vec3(.404,.359,.305)*garden.w;
 vec3 cool16=vec3(.184,.12,.076)*garden.x;
 vec3 green16=vec3(.244,.213,.153)*garden.y*garden.x;
 ink*=1.+wash16*((green16-cool16)*sky16-contact16*(.59+.41*sky16));
 float distance03=distance(world.xz,vec2(0.,66.));
 float fountain03=1.-smoothstep(9.7,12.3,distance03);
 ink*=1.-vec3(.087,.05,.026)*fountain03*plaza_key.w*plaza_key.z;
 return ink*(1.-plaza_key.w*min(shade,vec3(.67)))*(1.-foot*vec3(.89,.851,.803));
}

void fragment(){
	vec2 p=point.xz;
	vec2 uv=(p*.4+vec2(544.5))/1089.;
	vec3 paint=texture(strata,uv).rgb;
	float ink=texture(grain,p*.013).r-.5;
	float wash=texture(grain,p*.047+vec2(.091*ink)).r-.5;
	float bite=texture(grain,vec2(p.x+point.y*.52,p.y-point.y*.68)*.22).r-.5;
	float bias=1.+.168*ink+.16*wash+.145*bite;
	paint*=bias;
    float land=smoothstep(1.0,1.117,length(p/vec2(500.,410.)));
    float ridge=smoothstep(14.,130.,point.y);
    vec3 meadows=paint*mix(vec3(.882,.92,.919),vec3(.754,.839,.95),ridge);
    paint=mix(paint,meadows,land);
    // The same centerlines are used for navigation and for this pigment.
    // No extra ground planes or alpha-sorted strips.
    if(p.y>449. && UV.x>.004){
        float grit=.182*wash+.168*bite+.171*ink;
        float way=smoothstep(.134,.732,UV.x+grit);
        float shoulder=smoothstep(.038,.32,UV.x+grit)*(1.-way);
        vec3 earth=vec3(.673,.548,.372)*(.99+.159*ink+.173*wash+.181*bite);
        earth*=.92+.08*smoothstep(.35,.81,UV.x);
        // The three trails taper into the upland sod, rather than ending in
        // a painted cap at the last waypoint. Small islands of grass show
        // through near their less-used rims.
        float cap=min(distance(p,vec2(139.,1091.)),min(distance(p,vec2(-128.,907.)),distance(p,vec2(382.,875.))));
        float thin=smoothstep(4.,72.,cap+grit*34.);
        float sprig=smoothstep(.013,.332,.70*wash-.26*ink+.58*bite);
        float track=mix(.65,.91,smoothstep(.72,.94,UV.x+grit));
        track*=1.-sprig*mix(.58,.175,smoothstep(.28,.89,UV.x));
        paint=mix(paint,earth,(track*way+.25*shoulder)*smoothstep(450.,454.,p.y)*thin);
    }
    // Coursed limestone on the existing steep bank faces, with wet granite
    // at the waterline. Courtyards and gentle pasture retain their ground.
    if (land<.1 && point.y<16. && incline.y<.88){
        vec2 axis=vec2(abs(incline.x)>abs(incline.z)?p.y:p.x,point.y);
        vec2 cell=axis/vec2(1.63,.72);
        vec2 reach=max(fwidth(cell),vec2(.001));
        cell.x+=.5*mod(floor(cell.y),2.);
        vec2 margin=.5-abs(fract(cell)-.5);
        vec2 seam=(1.-smoothstep(.022-.6*reach,.022+.6*reach,margin))*min(vec2(1.),.04/reach);
        float line=max(seam.x,seam.y)*(1.-smoothstep(.35,.97,max(reach.x,reach.y)));
        float wet=smoothstep(.05,2.95,point.y+.57*wash);
        vec3 sill=mix(vec3(.296,.328,.327),vec3(.629,.604,.553),wet);
        sill*=.94+.069*ink+.121*wash+.095*bite-.284*line;
        float code=(1.-smoothstep(.46,.86,incline.y))*(1.-smoothstep(11.,16.,point.y));
        paint=mix(paint,sill,code);
    }
	float outer=smoothstep(1.008,1.026,length(p/vec2(500.,410.)))*smoothstep(182.,289.,p.y);
    if (outer>.001){
        float shade=texture(t03_understory,uv).r;
        float verge=1.-smoothstep(.01,.64,UV.x);
        float rock=1.-smoothstep(.56,.87,incline.y+.19*wash+.14*ink);
        float low=1.-smoothstep(1.7,6.,point.y+.65*wash);
        vec3 stone=mix(vec3(.29,.34,.34),vec3(.56,.55,.48),smoothstep(.16,3.,point.y));
        vec3 leaf=mix(vec3(.64,.72,.49),vec3(.24,.49,.32),clamp(.36+.95*ink+.47*wash,0.,1.));
        vec3 sod=mix(paint,leaf,.32);
        float glade=smoothstep(.03,.36,ink+.65*wash+.21*bite);
        sod+=vec3(.096,.064,-.012)*glade;
        sod=mix(sod,stone*(1.+.17*bite+.23*wash+.22*ink),max(.76*rock,low*.78));
        sod*=1.-shade*vec3(.45,.33,.32);
        sod=mix(sod,vec3(.39,.55,.63),.39*smoothstep(410.,1350.,distance(point,CAMERA_POSITION_WORLD)));
        paint=mix(paint,sod,outer*verge);
    }
    float cloud=smoothstep(.58,.78,texture(v16_sky_field,(p+v16_to_sun.xz*180.)*.0017+vec2(-.0034,.0012)*v16_clock).r);
	paint*=mix(vec3(1.),vec3(.69,.76,.89),cloud*v16_weather.x*.43);
	ALBEDO=OUTPUT_IS_SRGB?paint:pow(max(paint,vec3(.001)),vec3(2.2));
	ROUGHNESS=.94;
	ALBEDO=lit03(point,ALBEDO,TIME);
}

