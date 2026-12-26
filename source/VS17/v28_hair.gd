extends RefCounted
## A second motion layer, evaluated only once on the displayed rig, after
## clothes, the alternate outfit's pose copy and the seated hand IK.
const BONES:=[&"Tresses",&"HairTip",&"LockL",&"LockR",&"Head",&"Chest"]
const WIDTH:=256
const HAIR_VERTEX:="""
uniform sampler2D strand_map : filter_nearest, repeat_disable;
uniform vec3 gust10=vec3(0.);
uniform vec4 strand_flow = vec4(0.);
uniform vec4 strand_lock = vec4(0.);
uniform mat4 strand_head = mat4(1.);
uniform vec4 strand_back = vec4(0.);
void vertex(){
	vec4 hair=texelFetch(strand_map,ivec2(VERTEX_ID % 256,VERTEX_ID / 256),0);
	// Keep the original roots and bangs. This pass is only for the
	// lower hair: the two rear joints already carry the main weight.
	if(hair.y>.00001){
		mat3 head=mat3(strand_head);
		vec3 at=transpose(head)*(VERTEX-strand_head[3].xyz);
		float left_right=smoothstep(-.11,.11,hair.x);
		float length_mask=hair.y;
		float rear=hair.z;
		float flutter=strand_flow.x;
		float arclength=strand_flow.y-3.1*length_mask;
		float ripple=sin(arclength-12.5*hair.x);
		float spread=cos(1.57*arclength+22.*hair.x);
		float curl=length_mask*length_mask;
		// Fan the tips independently on the left and right. Coherent
		// neighbouring waves prevent layers tearing along the UV cuts.
		vec3 ripple_motion=vec3(.010*ripple+.027*hair.x*spread,
			.012*spread+.006*ripple,.013*ripple+.006*spread)*flutter;
		ripple_motion.x+=hair.x*(.096*flutter+.085*strand_flow.z);
		ripple_motion.y+=hair.x*strand_flow.w*.051;
		// The wave follows the length of the rear locks, leaving roots and bangs pinned.
		float lag10=arclength-2.45*length_mask+hair.x*6.8;
		float swell10=sin(lag10)*gust10.z;
		ripple_motion.x+=gust10.x*(.031+.034*hair.x)+.014*swell10;
		ripple_motion.y+=.026*gust10.y+.014*swell10+.094*hair.x*gust10.x;
		ripple_motion.z+=.012*abs(gust10.x)+.009*swell10;
		at+=ripple_motion*curl*rear;
		// Summer side locks are actually weighted to Head, not LockL/R.
		// The two spring channels therefore feed this pair via a local
		// offset, well below the cheek. No head/face vertices are edited.
		vec2 sweep=mix(strand_lock.xy,strand_lock.zw,left_right);
		at.xz+=sweep*hair.w*length_mask;
		at.y+=(.002*ripple*flutter+.08*abs(sweep.x))*hair.w*length_mask;
		// The underside of the hat and the nape are head-relative even
		// when turning. A soft support behind the chest keeps the lower
		// hair out of the back as the rider brakes and the torso rises.
		float under=1.-smoothstep(.16,.29,abs(at.x-strand_back.x));
		float guard=max(0.,strand_back.z+.126-.060*abs(at.y-strand_back.y)-at.z);
		at.z+=min(guard,.074)*under*rear*smoothstep(.03,.45,length_mask);
		float brim=max(0.,at.y+.010)*strand_back.w;
		at.y-=brim*rear*smoothstep(.035,.24,length_mask);
		VERTEX=head*at+strand_head[3].xyz;
	}
"""
# Exact underdamped, constant-force substep. Velocity survives all changes
# of gait and air speed; no interpolation between independent loop clips.
class Link:
	var angle:=Vector3.ZERO
	var rate:=Vector3.ZERO
	func reset(to:Vector3)->void:
		angle=to
		rate=Vector3.ZERO
	func follow(target:Vector3,h:float,w:float,ratio:float)->void:
		var k:=w*ratio
		var b:=w*sqrt(1.-ratio*ratio)
		var c:=cos(h*b)
		var s:=sin(h*b)/b
		var decay:=exp(-k*h)
		var err:=angle-target
		angle=target+decay*(err*c+(rate+k*err)*s)
		rate=decay*(rate*c-(w*w*err+k*rate)*s)

var rig:Skeleton3D
var ids:=PackedInt32Array()
var native:Array[Quaternion]=[]
var rear:=Link.new()
var tips:=Link.new()
var left:=Link.new()
var right:=Link.new()
var summer:=false
var surface:ShaderMaterial
var active_surface:={}
var last:=-1.
var last_head:=Vector3.ZERO
var last_pos:=Vector3.ZERO
var last_velocity:=Vector3.ZERO
var last_speed:=0.
var last_lift:=0.
var velocity:=Vector3.ZERO
var shift:=0.
var turn:=0.
var breeze:=0.
var flight:=0.
var launch:=0.
var flutter:=0.
var phase:=0.
var raised:=0.
var side_force:=0.

# Restore before another driver reads the pose, particularly when the
# same frame is evaluated twice, an inspection opens or the outfit changes.
func unpose()->void:
	if native.size()==4 and is_instance_valid(rig):
		for i in 4: rig.set_bone_pose_rotation(ids[i],native[i])
	native.clear()

func _material()->ShaderMaterial:
	var body:=rig.get_node_or_null("Swimwear" if summer else "Traveller") as MeshInstance3D
	if not body or not body.mesh: return null
	for i in body.mesh.get_surface_count():
		var src:=body.mesh.surface_get_material(i)
		if not src or src.resource_name not in ["Silver","Hair"]: continue
		var mat:=body.get_surface_override_material(i) as ShaderMaterial
		if not mat or not mat.shader or not mat.shader.code.contains("void vertex(){"): return null
		var hair:=mat.duplicate() as ShaderMaterial
		var shader:=Shader.new()
		shader.code=mat.shader.code.replace("void vertex(){",HAIR_VERTEX)
		hair.shader=shader
		var params:=[&"color_map",&"cutouts",&"face"] if summer else [&"painted",&"lined",&"flatness"]
		for p in params: hair.set_shader_parameter(p,mat.get_shader_parameter(p))
		var points:PackedVector3Array=body.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]
		var rows:=ceili(points.size()/float(WIDTH))
		var data:=PackedFloat32Array()
		data.resize(WIDTH*rows*4)
		for j in points.size():
			var p:=points[j]
			if p.y>=1.355: continue
			var k:=4*j
			data[k]=p.x
			data[k+1]=smoothstep(.0,.301 if summer else .367,1.355-p.y)
			data[k+2]=smoothstep(.053,.103,p.z)
			if summer:
				data[k+3]=(1.-smoothstep(-.077,-.024,p.z))*smoothstep(.016,.060,absf(p.x))
		var map:=Image.create_from_data(WIDTH,rows,false,Image.FORMAT_RGBAF,data.to_byte_array())
		hair.set_shader_parameter("strand_map",ImageTexture.create_from_image(map))
		body.set_surface_override_material(i,hair)
		return hair
	return null

func _select(sk:Skeleton3D)->void:
	rig=sk
	ids.clear()
	for n in BONES: ids.append(rig.find_bone(n))
	var id:=rig.get_instance_id()
	if not active_surface.has(id): active_surface[id]=_material()
	surface=active_surface[id]
	last=-1.

func _write()->void:
	for i in 4: native.append(rig.get_bone_pose_rotation(ids[i]))
	rig.set_bone_pose_rotation(ids[0],Quaternion.from_euler(rear.angle))
	rig.set_bone_pose_rotation(ids[1],Quaternion.from_euler(tips.angle))
	rig.set_bone_pose_rotation(ids[2],Quaternion.from_euler(left.angle))
	rig.set_bone_pose_rotation(ids[3],Quaternion.from_euler(right.angle))
	if not surface: return
	var head:=rig.get_bone_global_pose(ids[4])
	var back:=head.affine_inverse()*rig.get_bone_global_pose(ids[5]).origin
	var locks:=Vector4(left.angle.z*.264,-left.angle.x*.153,right.angle.z*.217,-right.angle.x*.129)
	surface.set_shader_parameter("strand_flow",Vector4(flutter,phase,raised,side_force))
	surface.set_shader_parameter("strand_lock",locks)
	surface.set_shader_parameter("strand_head",head)
	surface.set_shader_parameter("strand_back",Vector4(back.x,back.y,back.z,0. if summer else 1.))

func update(game:Variant,dt:float)->void:
	var avatar:=game.avatar as Node3D
	if not is_instance_valid(avatar) or not avatar.get("using_external"): return
	summer=game.wardrobe.chosen==1 and game.wardrobe.loaded
	var sk:Skeleton3D=game.wardrobe.rig if summer else avatar.get("skeleton")
	if not is_instance_valid(sk): return
	if sk!=rig: _select(sk)
	if ids.has(-1): return
	var age:=float(avatar.get("_age"))
	if last==age:
		_write()
		return
	var h:=clampf(dt,.0001,.05)
	var pos:Vector3=game.pos
	var lift:=float(avatar.get("_lift"))
	var head:=avatar.global_transform.affine_inverse()*sk.global_transform*sk.get_bone_global_pose(ids[4])
	var root:=sk.get_bone_pose_rotation(ids[0]).get_euler()
	var tip:=sk.get_bone_pose_rotation(ids[1]).get_euler()
	var l:=sk.get_bone_pose_rotation(ids[2]).get_euler()
	var r:=sk.get_bone_pose_rotation(ids[3]).get_euler()
	var mounted:bool=game.flying
	var actual:Vector3=game.v13_velocity
	var speed:=Vector2(actual.x,actual.z).length() if mounted else float(game.contact_speed)
	var climb:=clampf(float(game.vertical),-22.,18.)
	var fresh:=last<0. or age<last or pos.distance_squared_to(last_pos)>10.
	if fresh:
		last_head=head.origin
		last_lift=lift
		last_speed=speed
		velocity=Vector3.ZERO
		last_velocity=Vector3.ZERO
		shift=0.
		turn=0.
		launch=0.
		breeze=0.
		flight=0.
		flutter=0.
		rear.reset(root)
		tips.reset(tip)
		left.reset(l)
		right.reset(r)
	var move:=((head.origin-last_head)/h).limit_length(2.5)
	velocity=velocity.lerp(move,1.-exp(-h*22.))
	var inertia:=((velocity-last_velocity)/h).limit_length(20.)
	last_velocity=velocity
	last_head=head.origin
	last_pos=pos
	last=age
	var stride:Variant=game.summer_gait if summer else game.coat_gait
	var planted:bool=not mounted and stride.previous_active
	var cadence:=float(stride.phase)*TAU
	var run:=float(stride.run) if planted else 0.
	var gait:=float(stride.drive) if planted else 0.
	var rush:=smoothstep(.12,2.03,speed)*.46+.54*run if planted else 0.
	var target:=.49*smoothstep(.0,17.5,speed)+.51*smoothstep(17.5,64.,speed) if mounted else 0.
	var slip:=clampf(float(game.glide_air)/29.,0.,1.) if mounted else 0.
	target+=.66*slip*(1.-target)
	var yaw:=clampf(float(game.turning)/5.3,-1.,1.)
	var steer:=clampf(yaw+.43*float(game.bank),-1.,1.)
	var strength:=clampf((speed-last_speed)/(h*(93. if mounted else 14.)),-1.,1.)
	var rising:=clampf((lift-last_lift)/(h*2.5),0.,1.)
	last_speed=speed
	last_lift=lift
	shift=lerpf(shift,strength,1.-exp(-h*16.))
	turn=lerpf(turn,steer,1.-exp(-h*19.))
	breeze=lerpf(breeze,rush,1.-exp(-h*12.))
	flight=lerpf(flight,target,1.-exp(-h*10.))
	launch=lerpf(launch,rising,1.-exp(-h*18.))
	var up:=clampf(climb/(11. if mounted else 6.),-1.,1.)
	var rise:=launch*sin(PI*lift)
	var kick:=gait*sin(2.*cadence-.54)
	var pace:=gait*sin(cadence-.23)
	var force:=maxf(breeze,maxf(flight,.65*rise+.26*absf(up)))
	var air:Vector3=game.air_field.local
	var fast10:Vector3=game.air_field.hat10
	var slow10:Vector3=game.air_field.hem10
	if surface:surface.set_shader_parameter("gust10",Vector3(slow10.x,slow10.y,flutter))
	var pulse:float=game.air_field.curl
	force=maxf(force,minf(.58,air.length()*.14))
	flutter=lerpf(flutter,force,1.-exp(-h*11.))
	phase=fposmod(phase+h*(3.7+4.3*breeze+9.4*flight),200.*PI)
	var eddy:=sin(phase)+.37*cos(1.51*phase+.73)
	var gust:=cos(phase*.79+.46)+.36*sin(phase*1.83+.51)
	# Signed forces in head space: forward acceleration trails the ends,
	# yaw deflects opposite the turn, a falling body meets rising air.
	# The mount starts with a downward lag, then rolls over the shoulders.
	var wake:=-.049*breeze-.078*flight-.125*shift+.083*up-.179*rise
	wake-=.18*slip
	wake-=.041*maxf(-.65,air.z)+.012*pulse
	wake+=clampf(inertia.z*.007+inertia.y*.003,-.078,.078)
	wake+=(.034+.072*run)*kick+.053*flight*eddy
	var cross:=-.218*turn+(.060+.050*run)*pace-.012*inertia.x+.098*flight*gust
	cross+=.047*air.x+.012*pulse+.071*fast10.x
	wake-=.086*fast10.y+.054*fast10.z
	cross=clampf(cross,-.339,.339)
	# A change of gaze displaces the roots even on a straight path.
	# Let the tips catch up after the head and shoulders settle.
	var lag:float=game.sitting.hair_lag if mounted else 0.
	var aim:=root+Vector3(wake,-.128*turn+.032*flutter*gust-.19*lag,cross-.065*lag)
	# As the rider folds down the back approaches horizontal.
	# Lift the rear span with the relative wind to clear the cape.
	var pitch_wind:=0.
	if mounted:
		var pose:Vector2=avatar.get("_style_mix")
		pitch_wind=game.sitting.dive*(1.-.5*pose.x-.75*pose.y)*smoothstep(16.,55.,speed)
	aim.x-=.46*pitch_wind
	var limit:=(1.04 if summer else .99)+.40*pitch_wind
	aim.x=clampf(aim.x,-limit,.02-.054*lift)
	aim.y=clampf(aim.y,-.24,.26)
	aim.z=clampf(aim.z,-.327,.333)
	rear.follow(aim,h,19.8+4.3*run+3.*flight,.65)
	rear.angle.x=clampf(rear.angle.x,-limit,.025)
	# A second, softer span accepts the moving root as its support.
	# A quarter beat of follow-through survives even after a dead stop.
	var deflect:=rear.angle-root
	var wave:=Vector3(-.029*shift+.031*up-.052*rise+.036*flight*gust,
		-.036*turn+.021*flutter*eddy,.040*pace-.072*turn+.071*flight*eddy)
	var tip_aim:=tip+deflect*.53+wave-rear.rate*.018
	tip_aim.x-=.075*slip+.021*maxf(-.6,air.z)
	tip_aim.z+=.021*air.x+.014*pulse+.068*slow10.x
	tip_aim.x-=.099*slow10.y+.055*slow10.z
	tip_aim.y-=.11*lag
	tip_aim.x=clampf(tip_aim.x,-.55,.148)
	tip_aim.y=clampf(tip_aim.y,-.21,.21)
	tip_aim.z=clampf(tip_aim.z,-.276,.276)
	tips.follow(tip_aim,h,13.6+4.6*run+4.*flight,.54)
	tips.angle.x=clampf(tips.angle.x,maxf(-.61,(-1.50 if summer else -1.31)-.36*pitch_wind-rear.angle.x),.163)
	var lock_sway:=clampf(.43*cross+.013*flutter*eddy,-.103,.103)
	var lock_pull:=clampf(-.040*shift+.036*up+.021*kick,-.056,.060)
	var ease:=1.-.70*lift*smoothstep(.11,.90,(avatar.get("_style_mix") as Vector2).y)
	left.follow(l+Vector3(lock_pull,.015*pace,lock_sway-.025*flutter)*ease,h,21.,.68)
	right.follow(r+Vector3(lock_pull*.78,-.01*pace,lock_sway+.022*flutter),h,24.5,.63)
	raised=clampf(-rear.angle.x,0.,1.)
	side_force=clampf(rear.rate.z*.38,-1.,1.)
	_write()
