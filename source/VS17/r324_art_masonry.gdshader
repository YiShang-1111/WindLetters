shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform bool promenade=false;
uniform sampler2D brush: repeat_enable,filter_linear_mipmap;
varying vec3 pos;
varying vec3 wall_paint;
varying vec3 major;
void vertex(){
    pos=VERTEX;
    vec3 srgb=OUTPUT_IS_SRGB?COLOR.rgb:pow(max(COLOR.rgb,vec3(.001)),vec3(.45455));
    float light=dot(srgb,vec3(.245,.61,.145));
    float stone=smoothstep(.44,.615,srgb.g)*(1.-smoothstep(.16,.24,srgb.r-srgb.g));
    vec3 limestone=light*vec3(1.002,.99,.967);
    if(promenade){
        // Uniform old slabs varied by 10% every 2.5m. Let the natural
        // grain read through a continuous, less regular pedestrian surface.
        wall_paint=mix(vec3(.661,.647,.599),limestone,.146);
    }else{
        wall_paint=mix(srgb,limestone,.86*stone);
    }
    major=abs(NORMAL);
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

uniform sampler2D pigment14:repeat_enable,filter_linear_mipmap_anisotropic;
float district14(vec2 pos14){
 float plaza=1.-smoothstep(67.,87.,length(pos14-vec2(0.,66.)));
 float street=1.-smoothstep(24.,36.,length(pos14-vec2(clamp(pos14.x,48.,108.),66.)));
 return max(plaza,street);
}
vec3 paving14(vec2 loc,vec3 color14,float key14,float edge14,float amount14){
 vec4 wash14=texture(pigment14,loc*.094)-.5;
 vec4 dry14=texture(pigment14,vec2(loc.x+.22*loc.y,loc.y-.07*loc.x)*vec2(.34,.45))-.5;
 float mineral14=wash14.r+.46*wash14.g+.42*key14;
 float flakes14=smoothstep(.122,.274,dry14.g+.47*dry14.b+.23*wash14.g);
 vec3 tint14=vec3(1.006,.998,.976)+vec3(.086,.035,-.056)*mineral14;
 tint14+=vec3(.085*wash14.g+.066*dry14.g+.046*dry14.b+.038*(flakes14-.26));
 tint14+=edge14*vec3(.102,.099,.087)*smoothstep(-.15,.24,dry14.a+.58*wash14.g);
 return color14*mix(vec3(1.),tint14,amount14);
}
void fragment(){
    vec2 st=(major.y>.59 || promenade)?pos.xz:vec2(major.x>major.z?pos.z:pos.x,pos.y);
    float grain=texture(brush,st*.047).r-.5;
    float tint=texture(brush,st*.009).r-.5;
    vec3 rock=wall_paint*(1.+.119*grain+.135*tint);
    vec2 cell=st/(promenade?vec2(.68,.48):vec2(1.72,.84));
    vec2 edge=max(fwidth(cell),vec2(.002));
    float area14=district14(st)*(promenade?1.:0.);
    vec4 grit14=texture(pigment14,st*.36)-.5;
    cell+=area14*(.054*grit14.ar+.021*grit14.gb);
    cell.x+=.5*mod(floor(cell.y),2.);
    vec2 gap=.5-abs(fract(cell)-.5);
    vec2 line=(1.-smoothstep(.012-.5*edge,.012+.5*edge,gap))*min(vec2(1.),.025/edge);
    float relief=(1.-smoothstep(.21,.91,max(edge.x,edge.y)));
    rock*=1.-.26*max(line.x,line.y)*relief;
    if(promenade){
        float zone=1.-smoothstep(16.,27.,length(st-vec2(clamp(st.x,53.,88.),66.)));
        float offset=abs(st.y-66.);
        vec2 local=vec2(floor(cell.x),floor(cell.y));
        float mineral=texture(brush,local*.147).r;
        float shade=1.-smoothstep(8.,15.,offset);
        rock*=mix(vec3(1.),mix(vec3(.756,.811,.859),vec3(1.023,.966,.921),shade)*(.94+.12*mineral),zone);
    }
    if(!promenade)rock*=mix(.86,1.,smoothstep(2.,18.,pos.y));
    if(promenade){
        float lip14=(1.-smoothstep(.022,.084,min(gap.x,gap.y)))*relief;
        rock=paving14(st,rock,texture(brush,floor(cell)*.137).r-.5,lip14,area14);
    }
    ALBEDO=OUTPUT_IS_SRGB?rock:pow(max(rock,vec3(.001)),vec3(2.2));
    ROUGHNESS=.98;
	ALBEDO=lit03(pos,ALBEDO,TIME);
}

