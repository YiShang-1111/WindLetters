shader_type spatial;
render_mode cull_disabled;
uniform vec4 base_rock: source_color = vec4(.70,.66,.60,1.0);
uniform vec4 pale_rock: source_color = vec4(.77,.73,.66,1.0);
uniform vec4 mortar: source_color = vec4(.54,.51,.48,1.0);
float h(vec2 p) {
	vec3 q=fract(vec3(p.xyx)*.1031);
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
varying vec3 wp;
void vertex(){wp=VERTEX;}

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
void fragment() {
	float band=abs(UV.y);
	float margin=smoothstep(8.8,9.5,band);
	float scales=mix(.86,.65,margin);
	vec2 g=vec2(UV.x/scales,UV.y/mix(.54,.52,margin));
	vec2 footprint=fwidth(g);
	float area14=district14(wp.xz);
	vec4 grit14=texture(pigment14,wp.xz*vec2(.32,.48))-.5;
	g+=area14*(.054*grit14.ar+.021*grit14.gb);

	g.x+=.5*mod(floor(g.y),2.);
	vec2 id=floor(g);
	vec2 r=fract(g)-.5;
	float n=h(id);
	r+=vec2(.11,.09)*(n-.5)*(1.-.84*area14);
	float d=length(max(abs(r)-vec2(.40,.37),vec2(0.)));
	float blur=.028+max(footprint.x,footprint.y)*.42;
	float stone=1.-smoothstep(.028-blur,.04+blur,d);
	float fade=1.-smoothstep(.10,.58,length(footprint));
	vec3 tile=mix(base_rock.rgb,pale_rock.rgb,smoothstep(.15,.95,n));
	float wash=.973+.043*sin(UV.x*1.27+UV.y*.91)*cos(UV.y*1.96-UV.x*.56);
	tile*=wash*(.97+.04*(h(id+17.)-.5));
	tile*=1.+fade*.064*(1.-smoothstep(-.38,-.27,r.y));
	vec3 surface=mix(tile,mortar.rgb,(1.-stone)*.60);
	ALBEDO=mix(base_rock.rgb*.993,surface,fade);
	ALBEDO=mix(ALBEDO,ALBEDO*.91,margin*.38);
	float zone=1.-smoothstep(86.,109.,wp.x);
	vec2 creases=abs(r);
	float edge=max(creases.x,creases.y);
	float bevel=smoothstep(.392,.458,edge)-smoothstep(.455,.507,edge);
	float relief=bevel*dot(r,vec2(.074,-.125));
	float chipped=h(floor(UV*vec2(23.,32.)))*.029-.014;
	vec3 glaze=mix(vec3(.926,.942,.992),vec3(1.002,.982,.946),n);
	float lane=smoothstep(.0,.093,abs(band-8.9));
	vec3 stone2=mix(tile*glaze+relief+chipped,mortar.rgb*.91,smoothstep(.436,.507,edge));
	stone2=mix(stone2,vec3(.32,.441,.497),1.-lane);
	ALBEDO=mix(ALBEDO,stone2,zone*fade*.68);
	ALBEDO=paving14(wp.xz,ALBEDO,n-.5,bevel*fade,area14*lane);
	ROUGHNESS=.99;
	SPECULAR=.10;
	ALBEDO=lit03(wp,ALBEDO,TIME);
}

