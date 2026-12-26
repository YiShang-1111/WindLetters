shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;

uniform sampler2D grain : repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 base_color : source_color = vec3(.755,.717,.664);
uniform vec3 court_color : source_color = vec3(.805,.772,.718);
uniform vec3 path_color : source_color = vec3(.841,.813,.756);
uniform vec3 stair_color : source_color = vec3(.839,.803,.746);
varying vec3 city_pos;

void vertex() {
	city_pos = VERTEX;
}

float hash12(vec2 p) {
	vec3 v = fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
	v += dot(v,v.yzx + 33.33);
	return fract((v.x+v.y)*v.z);
}

// Screen-footprint filtered mortar: sub-pixel joints dissolve into the stone
// instead of producing stripes as the camera climbs or glances over the floor.
float joint(float gap, float footprint, float width) {
	float half_pixel=max(footprint*.55,.001);
	float coverage=1.0-smoothstep(width-half_pixel,width+half_pixel,gap);
	return coverage*min(1.0,width/half_pixel)*(1.0-smoothstep(.035,.17,footprint));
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
void fragment() {
	float type=UV.x;
	bool stair=type>2.5;
	vec3 col=type<.5 ? base_color : (type<1.5 ? court_color : (stair ? stair_color : path_color));
	vec2 p=city_pos.xz;
	if(stair){p.y-=city_pos.y;}
	vec2 fw=fwidth(p);
	float cloud=texture(grain,p*vec2(.040,.052)).r-.5;
	float fine=texture(grain,vec2(p.y*.48,-p.x*.43)).r-.5;
	float chalk=texture(grain,p*vec2(2.2,4.5)).r-.5;
	vec2 size=UV2;
	float area14=district14(city_pos.xz)*(stair?0.:1.);
	vec4 grit14=texture(pigment14,p*.32)-.5;
	p+=area14*(.022*grit14.ar+.009*grit14.gb);
	float row=stair ? UV2.y : floor(p.y/size.y);
	float bond=hash12(vec2(row,2.1));
	float w=size.x*(.94+bond*.12);
	float cell=p.x/w+bond*.36+.5*mod(floor(row),2.0);
	float tint=hash12(vec2(floor(cell),row+31.))-.5;
	float distance_x=(.5-abs(fract(cell)-.5))*w;
	float distance_z=(.5-abs(fract(p.y/size.y)-.5))*size.y;
	float width=.008+fine*.004;
	float joint_x=joint(distance_x,fw.x,width);
	float joint_z=stair ? 0. : joint(distance_z,fw.y,width);
	float wear=.134*cloud+.094*fine+.058*chalk;
	float fade=1.-smoothstep(.075,.31,max(fw.x,fw.y));
	float shape=tint*fade*.084-max(joint_x,joint_z)*.184;
	if (!stair){
		vec2 q=city_pos.xz;
		float river=abs(q.x);
		float inset=step(45.,city_pos.y)*step(-290.,q.y)*(1.-step(-242.,q.y));
		float border=joint(abs(river-12.7),fw.x,.077)+joint(abs(river-13.11),fw.x,.022);
		float offset=abs(length(q-vec2(-53.,-190.))-7.52);
		col=mix(col,vec3(.314,.486,.484),inset*min(1.,border)*.73);
		col*=1.-.273*(1.-smoothstep(.0,.84,offset));
		col*=1.-.082*(1.-smoothstep(10.,16.,river))*inset;
	}
	float district=1.-smoothstep(21.,36.,length(p-vec2(clamp(p.x,8.,74.),66.)));
	if(district>0.){
		float outer=length(city_pos.xz-vec2(0.,66.));
		float patina=texture(grain,p*.161).r-.5;
		vec3 glaze=vec3(.926,.938,.984)+vec3(.067,.036,.012)*patina;
		float inlay=joint(abs(outer-51.23),max(fw.x,fw.y),.087);
		float ochre=joint(abs(outer-51.66),max(fw.x,fw.y),.037);
		float spec=joint(abs(outer-51.02),max(fw.x,fw.y),.026);
		vec3 band=mix(col*glaze,vec3(.302,.471,.546),max(inlay,spec));
		band=mix(band,vec3(.763,.552,.318),ochre);
		col=mix(col,band,district);
		shape+=district*(tint*fade*.036-.106*max(joint_x,joint_z));
	}
	ALBEDO=col*(1.+wear+shape)*UV.y;
	float edge14=(1.-smoothstep(.009,.061,min(distance_x,distance_z)))*(1.-max(joint_x,joint_z))*fade;
	ALBEDO=paving14(city_pos.xz,ALBEDO,tint,edge14,area14);
	ROUGHNESS=.953;
	ALBEDO=lit03(city_pos,ALBEDO,TIME);
}

