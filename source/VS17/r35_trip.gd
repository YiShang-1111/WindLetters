extends RefCounted

# Coordinates are at a fixed planimetric spacing. Progress is travelled
# horizontal metres, so the controlled vertical speed follows the real grade.
var points:=PackedVector3Array()
var meters:=PackedFloat32Array()
var length:=0.
var high_in:=357.
var high_out:=0.
var view_y:=126.
var active:=false
var aligning:=false
var direction:=1.
var distance:=0.
var speed:=0.
var delay:=0.
var camera_free:=0.
var zero:=0.
var done_count:=0
var trips_start:=0
var result:=""
var far_peak:=0.

func load_route()->bool:
	var d:Variant=JSON.parse_string(FileAccess.get_file_as_string("res://r35_f4_smooth.json"))
	if not d is Dictionary:return false
	var arr:Array=d.rows_sxyz
	if arr.size()<25:return false
	for row in arr:
		meters.append(float(row[0]))
		points.append(Vector3(row[1],row[2],row[3]))
	length=meters[-1]
	high_in=d.high_view_interval[0]
	high_out=d.high_view_interval[1]
	view_y=float(d.deck_y)
	return length>high_out

func sample(s:float)->Vector3:
	var q:=clampf(s,0.,length)
	var a:=0
	var b:=meters.size()-1
	while b-a>1:
		var k:=(a+b)>>1
		if meters[k]<=q:a=k
		else:b=k
	var f:=clampf((q-meters[a])/maxf(.0001,meters[b]-meters[a]),0.,1.)
	return points[a].lerp(points[b],f)

func nearest_gate(at:Vector3)->int:
	if points.size()<2:return -1
	var ea:float=at.distance_squared_to(points[0])
	var we:float=at.distance_squared_to(points[-1])
	if minf(ea,we)>130.:return -1
	return 0 if ea<=we else 1

func launch(game)->bool:
	var k:=nearest_gate(game.pos)
	if k<0 or not bool(game.flying):return false
	direction=1. if k==0 else -1.
	distance=0. if k==0 else length
	var entry:=sample(distance)
	for i in range(1,12):
		var P:Vector3=game.pos.lerp(entry,float(i)/12.)
		if not game._air_space(P,.38) or P.y<float(game.v7_ground(P.x,P.z,P.y-.15))+1.1:return false
	aligning=game.pos.distance_to(entry)>.20
	speed=0.
	delay=.46
	camera_free=0.
	zero=0.
	result=""
	far_peak=game.pos.y
	active=true
	trips_start+=1
	game.planar=Vector3.ZERO
	game.vertical=0.
	game.v13_steering.reset()
	return true

func cancel(game,why:String,toast:String)->void:
	active=false
	aligning=false
	result=why
	game.v13_steering.reset()
	if not toast.is_empty():game._notify(toast)

func tangent(s:float)->Vector3:
	var A:=sample(s-direction*2.3)
	var B:=sample(s+direction*3.6)
	return Vector3(B.x-A.x,0.,B.z-A.z).normalized()

func step(game,dt:float)->void:
	camera_free=maxf(0.,camera_free-dt)
	delay=maxf(0.,delay-dt)
	var old:Vector3=game.pos
	if delay<=0. and (Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_SPACE) or Input.is_physical_key_pressed(KEY_CTRL)):
		cancel(game,"manual","已接回扫帚 · 自由飞行")
		return
	if not game.flying or game.inspection:
		cancel(game,"mount","已退出观景巡航")
		return
	var vis:=tangent(distance)
	var P:=sample(distance)
	var end_gap:=length-distance if direction>0. else distance
	if aligning:
		if old.distance_to(P)>.22:
			var delta:=P-old
			var h:=Vector2(delta.x,delta.z).limit_length(minf(6.8,delta.length()*2.6)*dt)
			game.planar=Vector3(h.x,0.,h.y)/dt
			game.vertical=clampf(delta.y/dt,-5.0,5.0)
		else:
			aligning=false
			game.planar=Vector3.ZERO
			game.vertical=0.
		_visual(game,vis,old,dt)
		game._sweep_flight(dt)
		_clear(game,old,P,dt)
		return
	if end_gap<.036 and old.distance_to(P)<.55:
		done_count+=1
		game.planar=Vector3.ZERO
		game.vertical=0.
		cancel(game,"arrived","观景巡航结束 · 已接回扫帚")
		return
	# Curve radius limits lateral acceleration; the final approach bleeds speed.
	var t1:=tangent(distance-direction*5.)
	var t2:=tangent(distance+direction*7.)
	var curvature:=t1.angle_to(t2)/12.
	var v_turn:=clampf(sqrt(4.35/maxf(.01,curvature)),7.2,17.0)
	var v_stop:=sqrt(maxf(0.,2.*2.75*end_gap))
	var grade:=absf(sample(distance+direction*3.0).y-sample(distance-direction*3.0).y)/6.
	var goal:=minf(minf(v_turn,v_stop),17.0-grade*1.8)
	speed=move_toward(speed,goal,(2.9 if goal>speed else 3.8)*dt)
	var next:=clampf(distance+direction*maxf(.24,speed)*dt,0.,length)
	var to:=sample(next)
	var e:=to-old
	game.planar=Vector3(e.x,0.,e.z).limit_length(19.1*dt)/dt
	game.vertical=clampf(e.y/dt,-8.8,8.8)
	game._sweep_flight(dt)
	# Do not advance a route point through an obstruction or jump the avatar.
	var diff:float=game.pos.distance_to(to)
	if diff<.72:distance=next
	far_peak=maxf(far_peak,float(game.pos.y))
	_visual(game,vis,old,dt)
	_clear(game,old,to,dt)

func _clear(game,old:Vector3,want:Vector3,dt:float)->void:
	if game.pos.distance_to(want)>.72 and game.pos.distance_to(old)<.042:zero+=dt
	else:zero=maxf(0.,zero-2.*dt)
	if zero>1.35:cancel(game,"obstruction","前路受阻 · 已切回自由飞行")

func _visual(game,forward:Vector3,old:Vector3,dt:float)->void:
	if forward.length_squared()<.1:return
	var dir_yaw:=atan2(-forward.x,-forward.z)
	var a:float=game.avatar.rotation.y
	game.avatar.rotation.y=lerp_angle(a,dir_yaw,1.-exp(-dt*6.2))
	game.turning=angle_difference(a,game.avatar.rotation.y)/maxf(dt,.001)
	var bank_target:=clampf(game.turning*.32,-.34,.34)*smoothstep(4.,13.,speed)
	game.bank=lerpf(game.bank,bank_target,1.-exp(-dt*5.0))
	if camera_free>0.:return
	var focus:=Vector3(0.,0.,-312.)-Vector3(game.pos.x,0.,game.pos.z)
	var palace_yaw:=atan2(-focus.x,-focus.z)
	var high_weight:float=smoothstep(maxf(67.,view_y*.54),view_y-6.,game.pos.y)
	var glance:=clampf(angle_difference(dir_yaw,palace_yaw),-1.37,1.37)*high_weight*.94
	game.yaw=lerp_angle(game.yaw,dir_yaw+glance,1.-exp(-dt*1.48))
	game.pitch=lerpf(game.pitch,lerpf(-.05,lerpf(-.27,-.40,smoothstep(126.,169.,view_y)),high_weight),1.-exp(-dt*1.22))
