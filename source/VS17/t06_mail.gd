extends Node3D
# One continuous round, times in seconds. Y is the broom shaft, not the boots.
const Rider=preload("res://t06_rig.gd")
const PERIOD:=29.
const HOME:=Vector3(154.886,36.74,47.917)
const DROP:=Vector3(133.,22.347,84.166)
const SLOT:=Vector3(133.092,21.722,86.19)
const KEYS:=[
 [0.,HOME,Vector3.ZERO],
 [1.,HOME,Vector3.ZERO],
 [2.9,Vector3(156.3,40.,51.8),Vector3(2.,1.,5.)],
 [5.,Vector3(159.,36.7,64.3),Vector3(-1.3,-3.9,5.5)],
 [7.5,Vector3(149.,27.4,73.1),Vector3(-6.,-2.6,1.1)],
 [9.7,Vector3(136.3,23.5,75.4),Vector3(-4.,-1.,2.68)],
 [11.2,Vector3(132.84,22.69,80.28),Vector3(-.12,-.27,3.64)],
 [13.,DROP,Vector3.ZERO],
 [17.,DROP,Vector3.ZERO],
 [18.6,Vector3(132.04,23.45,80.4),Vector3(-2.1,1.18,-3.65)],
 [20.8,Vector3(123.6,30.7,73.6),Vector3(-2.95,5.1,-3.3)],
 [23.2,Vector3(124.,42.1,63.2),Vector3(4.,2.8,-5.4)],
 [25.4,Vector3(139.,43.3,51.9),Vector3(8.7,-1.6,-4.6)],
 [27.4,Vector3(152.12,38.6,46.54),Vector3(3.8,-2.16,.32)],
 [29.,HOME,Vector3.ZERO]]
var world:Node
var rider:Rider
var clock:=0.
var yielding:=false
var detour:=0.
var phase:=0.
var sent:=0
var loops:=0
var pace:=1.
var active:=false

func setup(game:Node)->void:
	world=game

func _init_rider()->void:
	rider=Rider.new()
	add_child(rider)
	rider.load_rider()
	rider.letter.top_level=true
	for light in rider.spark:light.top_level=true

func track(t:float)->Vector3:
	t=clampf(t,0.,PERIOD)
	var k:=0
	while k<KEYS.size()-2 and KEYS[k+1][0]<t:k+=1
	var a:Array=KEYS[k]
	var b:Array=KEYS[k+1]
	var h:float=b[0]-a[0]
	var u:float=(t-a[0])/h
	var s:=1.-u
	return a[1]*(1.+2.*u)*s*s+a[2]*u*s*s*h+b[1]*(1.+2.*s)*u*u-b[2]*s*u*u*h

func _yaw(t:float)->float:
	if t<1.2 or t>=29.:return -2.78
	var d:=track(t+.108)-track(t-.108)
	var follow:=atan2(-d.x,-d.z)
	if t<2.5:return lerp_angle(-2.78,follow,smoothstep(1.2,2.5,t))
	if t>27.75:return lerp_angle(follow,-2.78,smoothstep(27.75,29.,t))
	if t<10.92 or t>=20.85:return follow
	if t<12.2:return lerp_angle(follow,-3.096,smoothstep(10.92,12.2,t))
	var heading:=lerpf(-3.096,-5.26,smoothstep(16.52,18.99,t))
	return lerp_angle(heading,follow,smoothstep(18.99,20.85,t))

func _physics_process(dt:float)->void:
	if not is_instance_valid(world) or not world.started or not world.is_physics_processing() or not world._can_walk():return
	var player:Vector3=world.pos
	if player.distance_squared_to(DROP)>36100.:
		if active:
			active=false
			hide()
		return
	if not active:
		active=true
		if not rider:_init_rider()
		show()
	step(dt,player+Vector3.UP*.85)

func step(dt:float,player:Vector3)->void:
	phase+=dt
	# Wait outside a busy landing. The unobstructed high street permits a fly-over.
	var busy:=player.distance_to(DROP)<3.33
	var roof:=player.distance_to(HOME)<3.18
	var approach:=clock>=10.2 and clock<12.5 and busy
	var homebound:=clock>=26.25 and clock<28.3 and roof
	pace=move_toward(pace,0. if approach or homebound else 1.,dt*1.45)
	yielding=pace<.001
	var lead:=0.
	for i in 13:
		var s:=clock+i*.12
		var p:=track(s)
		if absf(p.y-player.y)>3.48:continue
		var dist:=Vector2(player.x-p.x,player.z-p.z).length()
		lead=maxf(lead,(1.-smoothstep(2.8,6.2,dist))*(1.-smoothstep(2.27,3.48,absf(p.y-player.y))))
	# More headroom along the broad street than between the guide lamps.
	var sky:float=smoothstep(.96,2.4,clock)*(1.-smoothstep(10.84,12.26,clock))+smoothstep(17.,18.88,clock)*(1.-smoothstep(26.8,28.34,clock))
	detour=move_toward(detour,lead*sky*4.32,dt*(4.3 if lead*sky*4.32>detour else 2.15))
	if not yielding:
		var last:=clock
		clock+=dt*pace
		if last<15.5 and clock>=15.5:sent+=1
		if clock>=PERIOD-.0000001:
			loops+=1
			clock=maxf(0.,clock-PERIOD)
	render_at(clock)

func render_at(t:float)->void:
	var vel:=(track(t+.09)-track(t-.09))/.18
	vel*=pace
	var speed:=clampf(vel.length()/9.,0.,1.)
	var bank:=clampf(angle_difference(_yaw(t-.37),_yaw(t+.37)),-.88,.88)
	var bob:=(.039+.027*speed)*sin(phase*3.08)
	rider.position=track(t)+Vector3.UP*(bob+detour)
	rider.rotation=Vector3(atan2(vel.y,7.7)*.37,_yaw(t),bank*.6*speed)
	var give:=smoothstep(13.36,14.34,t)*(1.-smoothstep(14.91,15.86,t))
	var nod:=smoothstep(13.,13.68,t)*(1.-smoothstep(14.,14.52,t))+.86*smoothstep(15.31,15.72,t)*(1.-smoothstep(15.88,16.44,t))
	rider.act(phase,speed,bank,give,nod,vel.y*.18,clampf(world.night_mix+.58*world.dusk_mix,0.,1.))
	var dir:Vector3=world.sun.global_basis.z.normalized()
	var hour:Vector3=world.visual_mix
	var tint:=Vector4(hour.x,hour.y,hour.z,world.v16_climate.climate.y)
	for m in rider.paints:
		m.set_shader_parameter("t08_sun",Vector4(dir.x,dir.y,dir.z,1. if world.painted_light else 0.))
		m.set_shader_parameter("t08_hour",tint)
	var letter:=rider.letter
	letter.visible=t>13.27 and t<15.5
	var flight:=smoothstep(14.41,15.5,t)
	var palm:=rider.to_global(rider.handle+Vector3(.043,.063,-.092))
	var bag:=rider.to_global(Vector3(.221,-.076,.543))
	var draw:=smoothstep(13.27,14.12,t)
	var from:=bag.lerp(palm,draw)+rider.global_basis.x*sin(PI*draw)*.27
	# Dip below the projecting counter before sliding into the narrow slot.
	var at_slot:=SLOT-Vector3.BACK*.564
	var fall:=smoothstep(.0,.78,flight)
	letter.global_position=from.lerp(at_slot,fall)+Vector3.UP*sin(fall*PI)*.13+Vector3.BACK*.564*smoothstep(.61,1.,flight)
	letter.global_rotation=Vector3(-.14-fall*1.41,.91-fall*.865,.22*(1.-fall))
	letter.scale=Vector3.ONE*maxf(.001,(.68+.44*draw)*(1.-smoothstep(15.37,15.5,t)))
	# The slot is hidden from pedestrians. Repeat its seal briefly over the sign.
	var mark:=rider.receipt
	mark.visible=t>15.49 and t<16.99
	if mark.visible:
		var pulse:=smoothstep(15.49,16.99,t)
		mark.global_position=Vector3(132.914,21.46+.736*pulse,82.20)
		mark.global_rotation=Vector3(-.22,.045,0.)
		mark.scale=Vector3.ONE*maxf(.002,1.93*pow(sin(PI*pulse),.54))
	for i in 7:
		var a:=TAU*i/7.+t*2.
		var light:=rider.spark[i]
		light.visible=t>14.4 and t<15.98
		if light.visible:
			var k:=clampf((t-15.35)/.63,0.,1.)
			var delta:=Vector3(.23*cos(a),.15*sin(a),-.04*i)
			light.global_position=letter.global_position+delta*(.5+k*2.)+Vector3.UP*.29*k
			light.scale=Vector3.ONE*(.68+.34*sin(i*3.+phase*8.))*sin((t-14.4)/1.58*PI)
