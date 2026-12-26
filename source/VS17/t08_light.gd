extends RefCounted
# Bind the layer after the existing cloth, hair and alternate outfit shaders are built.
# Keep texture inputs, animation uniforms and the original L profile intact.
const RELIGHT:="""
void light(){
	if (LIGHT_IS_DIRECTIONAL) {
		DIFFUSE_LIGHT += wl_direct * (strength16 * smoothstep(.055,.94,ATTENUATION));
	} else {
		float wrapped09 = smoothstep(-.34,.78,dot(NORMAL,LIGHT));
		DIFFUSE_LIGHT += wl_bounce * min(LIGHT_COLOR*ATTENUATION,vec3(1.)) * (.021+.09*wrapped09+evening_spill*(.084+.136*wrapped09));
	}
}
"""
const INPUTS:="""
// Shared by animated hair, cloth and the courier. Godot supplies shadow visibility per fragment.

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

uniform vec3 wind16;
varying vec3 wl_direct;
varying float strength16;
varying vec3 wl_bounce;
varying float evening_spill;

uniform float shelter07=0.;
uniform float portrait_mix=0.;
uniform float surface07=0.;
uniform mat4 head_inverse07=mat4(1.);
uniform vec4 window_fill=vec4(0.);
uniform float east_weight=0.;
uniform vec4 t08_sun = vec4(-.46,.82,-.34,0.);
uniform vec4 t08_hour = vec4(1.,0.,0.,0.);
"""
const RESPONSE:="""
	vec3 normal08 = normalize(WORLD_NORMAL)*(FRONT_FACING?1.:-1.);
	float key08 = smoothstep(-.14,.21,dot(normal08,t08_sun.xyz));
	float edge08 = pow(max(0.,1.-abs(dot(normalize(NORMAL),normalize(VIEW)))),3.);
	float day08=t08_hour.x;
	float gold08=t08_hour.y;
	float moon08=t08_hour.z;
	float wet08=t08_hour.w;
	vec3 fill08 = vec3(.804,.852,.966)*day08 + vec3(.78,.691,.827)*gold08 + vec3(.514,.589,.804)*moon08;
	vec3 lit08 = vec3(1.046,1.006,.929)*day08 + vec3(1.07,.874,.713)*gold08 + vec3(.68,.776,.982)*moon08;
	vec3 ink08 = mix(fill08,lit08,mix(key08,.55,FACE_SOFT));
	ink08 = mix(ink08,vec3(.781,.844,.94)*(1.-moon08*.30),.59*wet08);
	vec3 trim08 = mix(vec3(1.,.88,.59),vec3(.55,.739,1.),moon08);
	vec3 out08 = BASE_COLOR * ink08 + trim08 * edge08 * (.032+.109*key08) * (1.-.51*wet08);

	// Keep the original palette in sun. Separate cool skylight from the direct key
	// so the penumbra can cross the hat, face and hem independently.
	vec3 sky09 = vec3(.674,.725,.818)*day08 + vec3(.604,.556,.708)*gold08 + vec3(.45,.527,.723)*moon08;
	sky09 = mix(sky09,vec3(.712,.759,.876)*(1.-moon08*.30),.75*wet08);
	float skin09 = smoothstep(.40,.82,BASE_COLOR.r)*smoothstep(.027,.136,BASE_COLOR.r-BASE_COLOR.b);
	sky09 += skin09*(vec3(.105,.054,.021)*day08+vec3(.079,.041,.018)*gold08);
	vec3 ambient09 = BASE_COLOR * sky09 * (.91+.09*key08)
		+ vec3(.042,.061,.087)*edge08*(1.-.33*moon08);
	float glaze=east_weight*(1.-.75*wet08);
	float band=smoothstep(-.045,.085,dot(normal08,t08_sun.xyz));
	vec3 pearly=vec3(.90,.934,1.028);
	float neutral=smoothstep(.35,.84,BASE_COLOR.b)*(1.-skin09);
	float robe=1.-smoothstep(.26,.54,BASE_COLOR.r);
	vec3 balance=mix(vec3(.954,.928,1.017),pearly,neutral);
	balance=mix(balance,vec3(.92,.86,1.09),robe);
	float daylight=glaze*(day08+gold08*.44);
	ambient09=mix(ambient09,ambient09*balance+vec3(.01,.013,.029)*band,daylight);
	out08=mix(out08,out08*balance+vec3(.036,.043,.099)*edge08,daylight);
	// Directional occlusion remains independent of local shop light.
	evening_spill=glaze*(moon08+.43*gold08);
	vec3 skyedge=vec3(.115,.151,.208)*edge08*(.57+.43*max(normal08.y,0.));
	vec3 nightfill=BASE_COLOR*vec3(.119,.095,.107)+skyedge+skin09*vec3(.042,.028,.018);
	float wrap=smoothstep(-.28,.70,dot(normal08,window_fill.xyz));
	vec3 arc_rim02=vec3(.261,.136,.053)*(edge08*.70+wrap*.39+.09);
	vec3 arc_refl02=arc_rim02*(.41+.59*BASE_COLOR)*window_fill.w;
	ambient09+=nightfill*evening_spill+arc_refl02;
	out08+=nightfill*evening_spill+arc_refl02;
	ambient09 = min(ambient09,out08);
	// VS07. The portrait and the moving cloth share the same head-space frame.
	// Leave original uniforms for rain, lamps, alternate profiles and the map outside the slice.
	float local07=portrait_mix*t08_sun.w;
	if(local07>.0001 && surface07>0.){
		vec3 world07=(INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz;
		vec3 hp=(head_inverse07*vec4(world07,1.)).xyz;
		vec3 sun07=mat3(head_inverse07)*t08_sun.xyz;
		float ndl=dot(normal08,t08_sun.xyz);
		float open07=smoothstep(-.34,.21,ndl);
		float rim07=smoothstep(.48,.91,1.-abs(dot(normalize(NORMAL),normalize(VIEW))));
		float front07=smoothstep(-.15,.92,dot(normal08,window_fill.xyz));
		float lamp07=window_fill.w*(.18+.82*front07);
		float day07=day08*(1.-.48*wet08);
		float shade07=shelter07*(day08+.67*gold08)*(1.-.67*wet08);
		float level07=hp.y+.022*hp.x-.029*sun07.x*hp.x;
		float brim07=smoothstep(.059,.091,level07);
		float sky07=smoothstep(-.53,.56,normal08.y);
		vec3 cream07=vec3(1.,.875,.692)*day08+vec3(1.,.633,.321)*gold08+vec3(.46,.69,1.)*moon08;
		vec3 cold07=vec3(.122,.165,.227)*(1.-.29*moon08);
		vec3 arc07=vec3(.187,.112,.061)*lamp07;
		vec3 base07=BASE_COLOR;
		vec3 indirect07=ambient09;
		vec3 sunlit07=out08;
		float facing07=smoothstep(-.22,.47,-sun07.z);
		float shine07=rim07*open07*(1.-.72*wet08);
		if(surface07<2.5){
			// Keep the pupil, brows, lashes and painted mouth in the source texture.
			float skinMask=smoothstep(.46,.81,base07.r)*smoothstep(-.03,.076,base07.r-base07.b);
			float faceMask=1.-step(1.5,surface07);
			float pen07=brim07*faceMask;
			vec3 bounced=day08*vec3(.902,.849,.89)+gold08*vec3(.854,.769,.812)+moon08*vec3(.602,.633,.803);
			bounced=mix(bounced,vec3(.774,.789,.865)*(1.-.27*moon08),.53*wet08);
			bounced*=1.-vec3(.158,.129,.063)*pen07;
			bounced*=mix(.872+.071*sky07,.99,faceMask);
			float warm07=window_fill.w*(.49+.51*front07);
			bounced*=1.-shade07*vec3(.149,.112,.047);
			bounced+=warm07*vec3(.261,.130,.036);
			vec3 skinBase=base07*bounced;
			vec3 rosy=vec3(.026,.009,.006)*faceMask*(1.-pen07)*(.53+.47*day07);
			float blush07=(1.-smoothstep(.012,.039,length(vec2(abs(hp.x)-.058,(hp.y-.037)*1.45))))*faceMask;
			skinBase+=rosy+vec3(.048,-.012,-.009)*blush07;
			indirect07=mix(ambient09,skinBase,skinMask);
			vec3 keySkin=base07*lit08*vec3(1.035,1.007,1.)+rosy;
			keySkin=mix(skinBase,keySkin,mix(open07,.45+.55*facing07,faceMask)*(1.-.91*pen07));
			sunlit07=mix(out08,keySkin,skinMask);
			// Hue-preserving restrained catch light in the iris.
			float iris=faceMask*smoothstep(.11,.38,base07.b-base07.r)*smoothstep(.21,.68,base07.b);
			indirect07+=iris*base07*vec3(.122,.178,.074);
		}else if(surface07<3.5){
			// Silver locks. Divide the hat occlusion above the eyes from the cooler back strands.
			float top=smoothstep(.053,.089,level07);
			float neck=smoothstep(-.23,-.018,hp.y)*(1.-smoothstep(.02,.13,hp.y));
			float deep=mix(.036,.211,top)+.115*neck*smoothstep(.025,.145,hp.z);
			vec3 pearl=vec3(.852,.882,.972)*day08+vec3(.835,.751,.842)*gold08+vec3(.563,.641,.857)*moon08;
			pearl*=1.-vec3(1.,.91,.56)*deep;
			pearl*=1.-shade07*vec3(.103,.088,.04);
			pearl*=.922+.078*sky07;
			float glass=smoothstep(.008,.019,abs(hp.y+.056+.065*hp.x+.181*hp.z));
			pearl+=vec3(.023,.033,.045)*(1.-glass)*sky07;
			indirect07=base07*pearl+rim07*cold07*.37+arc07;
			sunlit07=base07*mix(pearl,lit08,open07*(1.-top*.79))+shine07*mix(cream07,vec3(.81,.87,1.),day07*.93)*.101+arc07;
		}else{
			float crown=smoothstep(.106,.195,hp.y);
			float violet=1.-smoothstep(.38,.68,base07.r);
			float satin=smoothstep(.005,.162,base07.r-base07.b)*smoothstep(.61,.94,base07.r);
			float silhouette=smoothstep(-.10,.155,ndl);
			vec3 folds=mix(vec3(.582,.544,.747),vec3(.818,.775,.931),sky07);
			folds=mix(folds,vec3(.667,.565,.714),gold08);
			folds=mix(folds,vec3(.476,.529,.732),moon08);
			folds*=1.-shade07*vec3(.075,.063,.026);
			vec3 velvet=base07*folds+rim07*cold07*.305;
			vec3 litCoat=base07*mix(folds,lit08*vec3(.832,.807,1.065),silhouette);
			float under=crown*(1.-smoothstep(-.34,.09,normal08.y));
			velvet+=under*vec3(.104,.009,.043)*(1.-.57*moon08);
			indirect07=mix(ambient09,velvet+arc07*.667,violet);
			sunlit07=mix(out08,litCoat+arc07*.667,violet);
			sunlit07+=mix(cream07,vec3(.88,.82,1.),day07*.77)*shine07*(.073+.064*violet+.113*satin);
		}
		// No solar contribution is put into emission. Direct light is still gated by Godot shadows.
		ambient09=mix(ambient09,indirect07,local07);
		out08=mix(out08,max(indirect07,sunlit07),local07);
	}
	float local16=t08_sun.w*east_weight;
	strength16=.32;
	if(local16>.001){
		vec3 pos16=(INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz;
		vec4 leaf16=garden16(pos16,t08_sun.xz/max(.28,t08_sun.y),wind16);
		float weather16=local16*(1.-.8*wet08);
		float daylight16=weather16*day08;
		float cool16=leaf16.x*(1.-.86*leaf16.y);
		float stone16=leaf16.z*(1.-smoothstep(18.,24.,pos16.y));
		vec3 sky16=mix(vec3(.951,.969,.98),vec3(1.014,.979,.964),skin09);
		vec3 fill16=ambient09*sky16;
		fill16*=1.-vec3(.088,.048,.033)*cool16-vec3(.09,.066,.036)*stone16;
		float underside16=1.-smoothstep(-.61,.35,normal08.y);
		fill16+=vec3(.036,.021,.011)*underside16*(.52+.48*skin09);
		fill16+=leaf16.x*vec3(.004,.019,.006);
		ambient09=mix(ambient09,fill16,daylight16);
		vec3 warm16=vec3(.049,.022,.002)*edge08*key08;
		out08+=daylight16*(warm16+BASE_COLOR*vec3(.023,.006,-.018));
		strength16+=weather16*(.17*day08+.129*gold08);
	}
	wl_direct = (out08-ambient09)*t08_sun.w;
	wl_bounce = BASE_COLOR * t08_sun.w;
	EMISSION = mix(ALBEDO,ambient09,t08_sun.w);
	ALBEDO = vec3(1.);
	ROUGHNESS=1.;
	SPECULAR=0.;

"""
var pools:Array[OmniLight3D]=[]
var paints:Array[ShaderMaterial]=[]
var _meshes:Array[MeshInstance3D]=[]
var _surfaces:=PackedInt32Array()
var _mix07:=-1.
var _outfit:=-1
var _fill:=Vector4.ZERO
var _weight:=-1.
var _last:=Vector4(-2.,0.,0.,0.)
var _key:=Vector4.ZERO

func add_lamp(game:Variant,at:Vector3,radius:float,power:float)->void:
	var lamp:=OmniLight3D.new()
	lamp.name="Amber spill"
	lamp.light_color=Color("ffb361")
	lamp.omni_range=radius
	lamp.omni_attenuation=1.34
	lamp.shadow_enabled=false
	lamp.visible=false
	lamp.light_energy=0.
	lamp.set_meta("power",power)
	game.add_child(lamp)
	lamp.global_position=at
	pools.append(lamp)

func setup(game:Variant)->void:
	var along:=Vector3(44.,0.,-2.).normalized()
	var deep:=Vector3(-along.z,0.,along.x)
	# Align with projecting lamps and the recessed display at the post office.
	for shop in [Vector3(125.,16.5,75.),Vector3(140.136,16.844,74.312)]:
		for side:float in [-3.55,3.55]:
			add_lamp(game,shop+along*side+deep*11.31+Vector3.UP*2.54,4.5,1.16)
	add_lamp(game,Vector3(132.568,16.672,74.656)+deep*11.68+Vector3.UP*1.97,4.22,.86)
	along=Vector3(60.,0.,49.).normalized()
	deep=Vector3(-along.z,0.,along.x)
	for mark in [Vector3(22.91,11.81,-14.34),Vector3(35.39,7.24,-8.11),Vector3(45.12,3.17,-6.86)]:
		add_lamp(game,Vector3(-310,mark.y,182)+along*mark.x+deep*mark.z,5.25,1.43)

func bind_paints(game:Variant)->void:
	_outfit=game.wardrobe.chosen
	_mix07=-1.
	paints.clear()
	_meshes.clear()
	_surfaces.clear()
	for body in game.avatar.find_children("*","MeshInstance3D",true,false):
		if not body.mesh:continue
		for i in body.mesh.get_surface_count():
			var m:=body.get_active_material(i) as ShaderMaterial
			if not m or not m.shader or m in paints:continue
			var src:=m.shader.code
			var coat:=src.contains("ALBEDO = ink*shade;")
			var alt:=src.contains("ALBEDO=color.rgb*tint;")
			if not coat and not alt:continue
			if not src.contains("uniform vec4 t08_sun"):
				var code:=RESPONSE.replace("WORLD_NORMAL","sky_normal" if coat else "world_n").replace("BASE_COLOR","ink" if coat else "color.rgb").replace("FACE_SOFT","clamp(flatness,.0,.84)" if coat else "(face?.82:.0)")
				var iend:=src.rfind("}")
				m.shader.code=src.left(iend).replace("unshaded","ambient_light_disabled").replace("void fragment(){",INPUTS+"void fragment(){")+code+src.substr(iend)+RELIGHT
			var layer07:=0.
			if coat and body.mesh is ArrayMesh:
				var label07:String=body.mesh.surface_get_name(i)
				layer07=float({"Portrait":1.,"Skin":2.,"Silver":3.,"Silk":4.,"Mantle":4.}.get(label07,0.))
			m.set_shader_parameter("surface07",layer07)
			paints.append(m)
			_meshes.append(body)
			_surfaces.append(i)
	_last.x=-2.

# Wind cloth and hair create their own surface overrides after the lighting pass.
# Compare live materials even when the clock has not moved.
func sync_after_pose(game:Variant)->void:
	var refresh:bool=_outfit!=game.wardrobe.chosen
	if not refresh:
		for i in paints.size():
			var body:=_meshes[i]
			if not is_instance_valid(body) or body.get_active_material(_surfaces[i])!=paints[i]:
				refresh=true
				break
	if refresh:
		bind_paints(game)
		apply(game,clampf(float(game.v16_climate.climate.y),0.,1.))

	pose07(game)

# Probe the city's existing collision polygons only for reflected skylight.
# The renderer still handles direct visibility at full shadow-map resolution.
var _probe07:=Vector3.INF
var _dir07:=Vector3.ZERO
var _cover07:=0.
var _target07:=0.

func bounce07(game:Variant,weight:float)->float:
	if weight<.0001 or game.visual_mix.z>.98 or not is_instance_valid(game.v7_wonders):
		_probe07=Vector3.INF
		_cover07=0.
		return 0.
	var anchor:Vector3=game.pos+Vector3.UP*1.47
	var direction:Vector3=game.sun.global_basis.z.normalized()
	var moved:=anchor.distance_squared_to(_probe07)
	if moved>.0225 or _dir07.distance_squared_to(direction)>.0001:
		_probe07=anchor
		_dir07=direction
		_target07=0.
		var side:=direction.cross(Vector3.UP).normalized()
		for offset:float in [-.69,0.,.69]:
			var probe:=anchor+side*offset
			for i in range(1,14):
				var hit:=probe+direction*float(i)*1.48
				if game.v7_wonders.blocked(hit.x,hit.z,hit.y):
					_target07+=.4 if offset==0. else .3
					break
	if moved>16.:
		_cover07=_target07
	else:
		_cover07=lerpf(_cover07,_target07,1.-exp(-12.*game.get_physics_process_delta_time()))
	return _cover07

func pose07(game:Variant)->void:
	var rig07:Skeleton3D=game.avatar.get("skeleton") as Skeleton3D
	var k:int=rig07.find_bone("Head") if is_instance_valid(rig07) else -1
	var zone07:float=float(game.get_meta("light16",0.)) if k>=0 and game.painted_light and not (game.wardrobe.loaded and game.wardrobe.chosen==1) else 0.
	var cover07:=bounce07(game,zone07)
	if float(game.get_meta("light16",0.))>.0001 and game.has_meta("canopy16"):
		var motion16:Vector3=game.get_meta("sway16",Vector3.ZERO)
		for material16 in paints:
			if material16.get_shader_parameter("canopy16")==null:
				material16.set_shader_parameter("canopy16",game.get_meta("canopy16"))
				material16.set_shader_parameter("speckle16",game.get_meta("speckle16"))
			material16.set_shader_parameter("wind16",motion16)
	var change:=not is_equal_approx(_mix07,zone07)
	if not change and zone07<=.0001:return
	var inverse07:=Transform3D.IDENTITY
	if zone07>.0001:
		inverse07=(rig07.global_transform*rig07.get_bone_global_pose(k)).affine_inverse()
	for m in paints:
		m.set_shader_parameter("shelter07",cover07)
		if change:m.set_shader_parameter("portrait_mix",zone07)
		if zone07>.0001:m.set_shader_parameter("head_inverse07",inverse07)
	_mix07=zone07

func apply(game:Variant,rain:float)->void:
	var times:Vector3=game.visual_mix
	var enabled:bool=game.painted_light
	var strength:=.71*times.y+times.z if enabled and not game.weather.simple else 0.
	for lamp in pools:
		var dist:=lamp.global_position.distance_squared_to(game.cam.global_position)
		var w:=strength*(1.-smoothstep(24.*24.,46.*46.,dist))
		lamp.visible=w>.001
		lamp.light_energy=w*float(lamp.get_meta("power"))
	if _outfit!=game.wardrobe.chosen:bind_paints(game)
	var tint:=Vector4(times.x,times.y,times.z,rain)
	var dir:Vector3=game.sun.global_basis.z.normalized()
	var key:=Vector4(dir.x,dir.y,dir.z,1. if enabled else 0.)
	var zone:float=game.get_meta("light16",0.)
	var bounce:Vector4=game.get_meta("arcade_bounce",Vector4.ZERO) if enabled else Vector4.ZERO
	if _fill.is_equal_approx(bounce) and tint.is_equal_approx(_last) and key.is_equal_approx(_key) and is_equal_approx(zone,_weight):return
	_fill=bounce
	_weight=zone
	_last=tint
	_key=key
	for m in paints:
		m.set_shader_parameter("t08_sun",key)
		m.set_shader_parameter("t08_hour",tint)
		m.set_shader_parameter("east_weight",zone)
		m.set_shader_parameter("window_fill",bounce)

