extends RefCounted

var routes:Array=[]
var active:=false
var into_pad:=true
var nearest:Dictionary={}
var active_row:Dictionary={}
var s:=0.
var speed:=0.
var cap:=0.
var aligning:=false
var delay:=0.
var idle:=0.
var camera_free:=0.
var result:=""
var arrivals:=0
var exits:=0

func load_paths()->bool:
	var D:Variant=JSON.parse_string(FileAccess.get_file_as_string("res://r36_landing_routes.json"))
	if not D is Dictionary:return false
	for row in D.landing_routes:
		var m:=PackedFloat32Array()
		var v:=PackedVector3Array()
		for p in row.rows_sxyz:
			m.append(float(p[0]))
			v.append(Vector3(p[1],p[2],p[3]))
		if v.size()<40:return false
		var d:Dictionary=row.duplicate()
		d.ms=m
		d.path=v
		routes.append(d)
	return routes.size()==2

func sample(d:Dictionary,t:float)->Vector3:
	var m:PackedFloat32Array=d.ms
	var p:PackedVector3Array=d.path
	t=clampf(t,0.,m[-1])
	var a:=0
	var b:=m.size()-1
	while b-a>1:
		var k:=(b+a)>>1
		if m[k]>t:b=k
		else:a=k
	return p[a].lerp(p[b],clampf((t-m[a])/maxf(.001,m[b]-m[a]),0.,1.))

func _end(d:Dictionary,into:bool)->Vector3:
	var m:PackedFloat32Array=d.ms
	return sample(d,m[-1] if into else 0.)

func nearby(pos:Vector3,flying:bool)->Dictionary:
	var best:=115.
	var hit:Dictionary={}
	for r in routes:
		for into in [true,false]:
			# True is gate -> roof. False launches at the pad when already mounted.
			var x:=_end(r,not into)
			var ds:=pos.distance_squared_to(x)
			var allowed:bool=flying or (not into and Vector2(pos.x-x.x,pos.z-x.z).length()<4.0 and absf(pos.y-(x.y-2.08))<1.2)
			if ds<best and allowed:
				best=ds
				hit={"row":r,"into":into,"entry":x}
	return hit

func launch(g)->bool:
	if not g.flying:return false
	var c:=nearby(g.pos,true)
	if c.is_empty():return false
	var x:Vector3=c.entry
	if not g._air_space(x,.36):return false
	for j in range(1,14):
		var P:Vector3=g.pos.lerp(x,float(j)/14.)
		if not g._air_space(P,.33):return false
		var ground:float=g.v7_ground(P.x,P.z,P.y-.1)
		if P.y<ground+1.45:return false
	active_row=c.row
	var m:PackedFloat32Array=active_row.ms
	cap=m[-1]
	into_pad=c.into
	s=0. if into_pad else cap
	speed=0.
	idle=0.
	delay=.42
	camera_free=0.
	result=""
	aligning=g.pos.distance_to(x)>.17
	active=true
	g.planar=Vector3.ZERO
	g.vertical=0.
	g.v13_steering.reset()
	return true

func end(g,kind:String,why:String)->void:
	active=false
	aligning=false
	result=kind
	g.v13_steering.reset()
	if not why.is_empty():g._notify(why)

func step(g,dt:float)->void:
	var old:Vector3=g.pos
	var target:=sample(active_row,s)
	delay=maxf(0.,delay-dt)
	camera_free=maxf(0.,camera_free-dt)
	if delay<=0. and (Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_SPACE) or Input.is_physical_key_pressed(KEY_CTRL)):
		end(g,"manual","已接回扫帚 · 自由飞行")
		return
	if not g.flying or g.inspection:
		end(g,"manual","")
		return
	var sign_dir:=1. if into_pad else -1.
	var remaining:=cap-s if into_pad else s
	var destination:=_end(active_row,into_pad)
	var tangent:=sample(active_row,s+7.*sign_dir)-sample(active_row,s-4.*sign_dir)
	if not aligning and remaining<.038 and old.distance_to(destination)<.43:
		g.planar=Vector3.ZERO
		g.vertical=0.
		if into_pad:
			arrivals+=1
			end(g,"roof","%s 已到 · 悬停在平台上，按 F 下扫帚" % active_row.id)
		else:
			exits+=1
			end(g,"departure","%s 已并回 %s · 自由飞行" % [active_row.id,active_row.approach_from])
		return
	var next:=s
	if aligning:
		if old.distance_to(target)<.18:
			aligning=false
			g.planar=Vector3.ZERO
			g.vertical=0.
			return
		var correction:=target-old
		var h:=Vector2(correction.x,correction.z).limit_length(minf(5.4,correction.length()*2.55)*dt)
		g.planar=Vector3(h.x,0.,h.y)/dt
		g.vertical=clampf(correction.y/dt,-4.7,4.7)
	else:
		var grade:=absf(tangent.normalized().y)
		var roof_dist:=cap-s
		var street_dist:=s
		var max_speed:=lerpf(4.15,12.8,smoothstep(3.,30.,minf(roof_dist,street_dist)))
		max_speed=minf(max_speed,5.6/maxf(grade,.05))
		var ahead:=sample(active_row,s+sign_dir*6.)-target
		var behind:=target-sample(active_row,s-sign_dir*6.)
		var curvature:=ahead.angle_to(behind)/12. if minf(ahead.length(),behind.length())>1. else 0.
		max_speed=minf(max_speed,clampf(sqrt(2.2/maxf(.009,curvature)),3.0,13.))
		var desired:=minf(max_speed,sqrt(maxf(0.,remaining*4.2)))
		speed=move_toward(speed,desired,(2.55 if desired>speed else 4.2)*dt)
		next=clampf(s+sign_dir*maxf(.24,speed)*dt,0.,cap)
		target=sample(active_row,next)
		var e:=target-old
		g.planar=Vector3(e.x,0.,e.z).limit_length(14.5*dt)/dt
		g.vertical=clampf(e.y/dt,-6.0,6.0)
	g._sweep_flight(dt)
	var delta:float=g.pos.distance_to(target)
	if not aligning and delta<.46:s=next
	if delta>.46 and g.pos.distance_to(old)<.037:idle+=dt
	else:idle=maxf(0.,idle-2.0*dt)
	if idle>1.25:
		end(g,"obstruction","接驳前方有阻挡 · 已切回自由飞行")
		return
	var flat:=Vector2(tangent.x,tangent.z)
	if flat.length()>.25:
		var yaw:=atan2(-tangent.x,-tangent.z)
		var prev:float=g.avatar.rotation.y
		g.avatar.rotation.y=lerp_angle(prev,yaw,1.-exp(-dt*5.6))
		g.turning=angle_difference(prev,g.avatar.rotation.y)/maxf(dt,.001)
		g.bank=lerpf(g.bank,clampf(g.turning*.30,-.25,.25)*smoothstep(2.5,7.5,speed),1.-exp(-dt*5.2))
		if camera_free<=0.:g.yaw=lerp_angle(g.yaw,yaw,1.-exp(-dt*1.65))
	else:
		g.turning=0.
		g.bank=lerpf(g.bank,0.,1.-exp(-dt*5.))
	if camera_free<=0.:
		# Look down just a little on final approach, without changing the game lens.
		var look:float=lerpf(-.075,-.28,1.-smoothstep(3.,16.,cap-s))
		g.pitch=lerpf(g.pitch,look,1.-exp(-dt*1.15))
