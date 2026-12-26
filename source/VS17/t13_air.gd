extends RefCounted
# World-space velocity in m/s. Only the avatar samples shelter and adds
# relative motion. Standards on high walls sample the incident air directly.
var seconds:=0.
var incident:=Vector3.ZERO
var exposed:=1.
var open_target:=1.
var next_sample:=0.
var last_pos:=Vector3.ZERO
var velocity:=Vector3.ZERO
var fresh:=true
var local:=Vector3.ZERO
var relative:=Vector3.ZERO
var ribbon:=Vector3.ZERO
var cloth:=Vector3.ZERO
var edge:=Vector3.ZERO
var curl:=0.
var tip:=Vector3.ZERO
var tip_rate:=Vector3.ZERO
var last_rig:Skeleton3D
var pin:=-1
var native:=Quaternion.IDENTITY
var saved:=false
var wave:=Vector4.ZERO
var textile:=Vector4.ZERO

# All responses use rider axes. A positive vertical response lifts the
# free hem as the rider descends. The two springs keep their own momentum.
class WindSpan:
	var pos:=Vector3.ZERO
	var rate:=Vector3.ZERO
	func step(goal:Vector3,h:float,drag:float,freq:float,snap:bool)->Vector3:
		if snap:
			pos=goal
			rate=Vector3.ZERO
			return pos
		var err:=pos-goal
		var c:=cos(freq*h)
		var s:=sin(freq*h)/freq
		var decay:=exp(-drag*h)
		pos=goal+decay*(err*c+(rate+drag*err)*s)
		rate=decay*(rate*c-((drag*drag+freq*freq)*err+drag*rate)*s)
		return pos
var outer10:=WindSpan.new()
var brim10:=WindSpan.new()
var hem10:=Vector3.ZERO
var hat10:=Vector3.ZERO
var draft10:=Vector3.ZERO
var hover10:=0.
var float10:=Vector3.ZERO
var previous10:=0.
var seat10:Node3D
var base10:=Transform3D.IDENTITY
var modified10:=false
func response10(g:Variant,h:float,body:Vector3,breeze:Vector3,snap:bool)->void:
	var speed:=Vector2(velocity.x,velocity.z).length()
	var riding:bool=g.flying and not g.air_rejoin.running
	var lift:=float(g.avatar.get("_lift")) if riding else 0.
	var surge:=clampf((speed-previous10)/(h*93.),-1.,1.) if riding and not snap else 0.
	previous10=speed
	var speed_load:=smoothstep(2.,47.,speed)*lift
	var wind:=clampf(breeze.length()*.26,0.,1.)
	var bank:=clampf(float(g.v14_roll)*2.32,-1.,1.)
	var sway:=clampf(.098*breeze.x-.052*body.x-.88*bank*lift,-1.,1.)
	var vert:=clampf(-velocity.y*.112,-1.,1.) if riding else 0.
	var gust:=wave.z*.56+.44*sin(seconds*2.68+.75)
	var load:=wind*.32+speed_load*.68
	var side:=sway+gust*load*.24
	# Limit the lateral response softly during a fast roll reversal.
	side=1.15*tanh(side/1.03)
	var rise:=clampf(.77*vert+.25*surge+load*(.36+.35*gust),-.88,1.)
	var drag:=clampf(.49*speed_load+.42*surge+.061*breeze.z,-.6,1.)
	draft10=Vector3(side,rise,drag)
	hat10=brim10.step(draft10,h,10.5,17.,snap).limit_length(1.62)
	hem10=outer10.step(draft10,h,6.35,9.1,snap).limit_length(1.64)
	# Refresh a shared visual transform after the contact solver. Never move
	# the world position, camera target, hand anchors or the shaft separately.
	seat10=g.v14_seat
	var free:bool=riding and not g.t09.active() and g.step_clock<0. and g.v14_manual
	var quiet:float=(1.-smoothstep(.32,8.,speed))*(1.-smoothstep(.24,4.2,absf(velocity.y)))
	var target:=quiet*smoothstep(.83,.998,lift) if free else 0.
	if snap or not riding:hover10=0.
	hover10=lerpf(hover10,target,1.-exp(-h*(4.6 if target>hover10 else 13.)))
	float10=Vector3.ZERO
	if hover10<.0005 or not is_instance_valid(seat10) or not riding:return
	var roll:=hover10*(.021*hem10.x+.012*wind*sin(seconds*1.93))
	var pitch:=hover10*(.015*wind*sin(seconds*2.31-.72)+.014*hat10.z)
	var heave:=hover10*(.019*wind*sin(seconds*2.31)+.014*hem10.y)
	float10=Vector3(pitch,heave,roll)
	base10=seat10.transform
	modified10=true
	seat10.position.y+=heave
	seat10.rotate_object_local(Vector3.RIGHT,pitch)
	seat10.rotate_object_local(Vector3.BACK,roll)


func restore()->void:
	if modified10 and is_instance_valid(seat10):seat10.transform=base10
	modified10=false
	if saved and is_instance_valid(last_rig):
		last_rig.set_bone_pose_rotation(pin,native)
	saved=false

func _opening(game:Variant,p:Vector3,dir:Vector3)->float:
	# Sample the torso height across three upwind paths. v7_wall has
	# a body-height interval. Stagger samples so low parapets leak air.
	var free:=0.
	for i:float in [-1.,0.,1.]:
		var heading:=dir.rotated(Vector3.UP,.24*i)
		var lane:=1.
		for d:float in [.75,1.65,2.8,4.1,5.55,7.3,9.6,12.]:
			var test:=p-heading*d+Vector3.UP*(.32+.05*d)
			if game.v7_wall(test):
				lane=.10+.90*smoothstep(2.8,13.,d)
				break
		free+=lane*(.5 if i==0. else .25)
	# Covered passages lose the overhead gust. Leave a channel for
	# air aligned with a doorway. The directional samples handle the sides.
	for up:float in [2.1,3.5,4.9,6.3,7.7,9.1,10.5,11.9,13.3]:
		if game.v7_wall(p+Vector3.UP*up):
			return free*(.32+.18*free)
	return free

func update(game:Variant,dt:float)->void:
	if not game.started or game.inspection or not game._can_walk() or game.map_open:
		fresh=true
		return
	var h:=clampf(dt,.0001,.09)
	seconds+=h
	var t:=seconds
	var sky:Vector3=game.v16_climate.climate
	var direction:=.16+.53*sin(t*.133)+.23*sin(t*.317-.43)+.36*sky.y
	var gust:=.5+.31*sin(t*1.71-.54)+.19*sin(t*2.81+.87)
	var pressure:=(1.47+2.32*gust)*(.90+.36*sky.x+.39*sky.y)
	incident=Vector3(cos(direction),0.,sin(direction))*pressure
	wave=Vector4(incident.x,incident.z,sin(4.3*t),cos(4.3*t))
	var p:Vector3=game.pos
	var delta:=p-last_pos
	last_pos=p
	var snap:=fresh or delta.length()>.84+70.*h
	fresh=false
	next_sample-=h
	if snap or next_sample<=0.:
		open_target=_opening(game,p,incident.normalized())
		next_sample=.085
	exposed=open_target if snap else lerpf(exposed,open_target,1.-exp(-h*6.8))
	var travel:=(delta/h).limit_length(68.) if not snap else Vector3.ZERO
	velocity=velocity.lerp(travel,1.-exp(-h*19.)) if not snap else Vector3.ZERO
	var basis:Basis=game.avatar.global_basis.orthonormalized().transposed()
	var breeze:=basis*(incident*exposed)
	var body:=basis*velocity
	relative=breeze-body
	response10(game,h,body,breeze,snap)
	# Running and seated poses already contain the forward drag at speed.
	# Supply the crosswind, a limited headwind correction, and braking lag.
	var rush:=smoothstep(6.,49.,velocity.length())
	local=Vector3(clampf(relative.x,-5.,5.),0.,clampf(breeze.z-.32*body.z,-4.,5.))*(1.-.76*rush)
	var trail:=Vector3(local.x,0.,maxf(-.68,local.z))
	if snap:
		ribbon=trail
		cloth=trail
		edge=trail
		tip=trail
		tip_rate=Vector3.ZERO
	ribbon=ribbon.lerp(trail,1.-exp(-h*14.))
	cloth=cloth.lerp(trail,1.-exp(-h*8.))
	edge=edge.lerp(cloth,1.-exp(-h*5.6))
	# Damped pendulum. Exact step preserves the same timing at low fps.
	var e:=tip-trail
	var f:=sin(12.*h)/12.
	var c:=cos(12.*h)
	var decay:=exp(-7.*h)
	tip=trail+decay*(e*c+(tip_rate+7.*e)*f)
	tip_rate=decay*(tip_rate*c-(193.*e+7.*tip_rate)*f)
	curl=clampf(edge.length()*.25,0.,1.)*(wave.z+.35*sin(t*7.1))
	textile=Vector4(edge.x,edge.z,curl,clampf(edge.length()*.25,0.,1.))
	var outfit:Variant=game.v14_cloth._active
	if outfit:
		for mat:ShaderMaterial in outfit.cloth:
			mat.set_shader_parameter("air_hem",textile)
			mat.set_shader_parameter("trailing10",hem10)
			mat.set_shader_parameter("elastic10",hat10)
			mat.set_shader_parameter("air_hat",Vector3(ribbon.x,ribbon.z,curl))
	if game.wardrobe.chosen!=0:return
	var sk:Skeleton3D=game.avatar.get("skeleton")
	if not is_instance_valid(sk):return
	if sk!=last_rig:
		last_rig=sk
		pin=sk.find_bone("Pendant")
	if pin<0:return
	native=sk.get_bone_pose_rotation(pin)
	saved=true
	var swing:=Vector3(-tip.z*.054,0.,tip.x*.061).limit_length(.32)
	sk.set_bone_pose_rotation(pin,Quaternion.from_euler(swing)*native)
