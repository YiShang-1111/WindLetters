extends "res://r311_canal_scene.gd"
## South U1 harbour. Use the live terrain bank, not the planning water polygon.
const CENTER:=Vector3(74.239,0.,332.946)
const GRADE:=[-.35,.29,.86,1.58,2.22,2.95,3.62,4.35,5.06,5.71,6.39,7.,7.62,8.12]
func _bed(x:float)->float:
	return 340.-16.*(x-35.)/89.

func _south_bank(x:float,h:float,side:float)->Vector3:
	var base:=_bed(x)
	var lo:=5.40
	var hi:=15.97
	var high:=minf(h,m.ground(x,base+side*hi)-.025)
	var walk_edge:=x>86. and side>0.
	for iteration in (10 if walk_edge else 7):
		var span:float=(lo+hi)*.5
		if m.ground(x,base+side*span)>=high:hi=span
		else:lo=span
	var shift:=lerpf(.335,.029,smoothstep(3.62,5.71,h)) if walk_edge else .335
	return Vector3(x,high,base+side*(lo-shift))

# The old painted upper stones projected nearly half a metre across a steep
# sloping foot path. Fit them to the same terrain triangles used for movement.
func _shoe(p:Vector3,offset:float)->Vector3:
	return Vector3(p.x,m.ground(p.x,p.z)+offset,p.z)

func _brick(a:Vector3,b:Vector3,c:Vector3,d:Vector3,depth:float,tint:Color)->void:
	var start:=_shoe(a,depth)
	var top:=_shoe(d,depth)
	for k in 4:
		var t:=(k+1)*.25
		var hi:=_shoe(d.lerp(c,t),depth)
		var lo:=_shoe(a.lerp(b,t),depth)
		_q(start,lo,hi,top,tint)
		start=lo
		top=hi

func _bank_strip(x0:float,x1:float,side:float)->void:
	var pieces:=ceili((x1-x0)/2.)
	for j in GRADE.size()-1:
		var y0:float=GRADE[j]
		var y1:float=GRADE[j+1]
		for i in pieces+1:
			var a:=clampf((i-.5*(j%2))/pieces,0.,1.)
			var b:=clampf((i+1.-.5*(j%2))/pieces,0.,1.)
			if b-a<.001:continue
			var x:=lerpf(x0,x1,a)
			var q:=lerpf(x0,x1,b)
			var A:=_south_bank(x,y0,side)
			var B:=_south_bank(q,y0,side)
			var C:=_south_bank(q,y1,side)
			var D:=_south_bank(x,y1,side)
			if D.y-A.y<.025 and C.y-B.y<.025:continue
			var walk_edge:=x0>86. and side>0. and y0>=5.71
			var push:=Vector3(0.,0.,-side*(.006 if walk_edge else .092))
			var tint:Color=LIMESTONE[(i+3*j)%LIMESTONE.size()].lerp(MOSS,.64*(1.-smoothstep(0.,2.23,y0)))
			var sa:=A.lerp(D,.046)+push+Vector3.RIGHT*.024
			var sb:=B.lerp(C,.046)+push-Vector3.RIGHT*.024
			var sc:=C.lerp(B,.055)+push-Vector3.RIGHT*.024
			var sd:=D.lerp(A,.055)+push+Vector3.RIGHT*.024
			if walk_edge:
				_brick(A,B,C,D,.019,SHADOW)
				_brick(sa,sb,sc,sd,.044,tint)
				continue
			_q(A,B,C,D,SHADOW)
			_q(sa,sb,sc,sd,tint)
			_q(A,B,sb,sa,tint.darkened(.16))
			_q(sd,sc,C,D,tint.lightened(.10))
	var n:=ceili((x1-x0)/1.234)
	for j in n:
		var a:=_south_bank(lerpf(x0,x1,(j+.019)/n),8.5,side)
		var b:=_south_bank(lerpf(x0,x1,(j+.981)/n),8.5,side)
		var t:=Vector3(0.,.12,side*.86)
		if x0>86. and side>0.:
			_brick(a,b,b+t,a+t,.085,IVORY.darkened((j%3)*.065))
		else:_q(a,b,b+t,a+t,IVORY.darkened((j%3)*.065))
		_q(a-Vector3.UP*.42,b-Vector3.UP*.42,b,a,HONEY)
		if j%4==0:
			var post:=_south_bank(a.x,.0,side)-Vector3.BACK*.43*side
			m.cyl(post+Vector3.UP*.526,.174,.156,1.48,SHADEWOOD,9,false)
			m.cyl(post+Vector3.UP*1.115,.181,.185,.169,HONEY,9,false)
			_reeds(post+Vector3.RIGHT*.55,.87)

func add_south(world:Node3D)->void:
	m=world
	rng.seed=316
	for side in [-1.,1.]:
		_bank_strip(39.,64.75+side*3.18,side)
		_bank_strip(83.73+side*3.18,117.39,side)
	skiffs=preload("res://r325_west_tether.gd").new()
	skiffs.name="R316_MailSkiffs"
	
	m.add_child(skiffs)
	const RIPPLE:=preload("res://r316_mooring.gdshader")
	var wake:=ShaderMaterial.new()
	wake.shader=RIPPLE
	for sample in [[54.2,-6.8,true],[96.54,6.65,false]]:
		var p:=Vector3(sample[0],.042,_bed(sample[0])+sample[1])
		var post:=p+Vector3(3.45,.571,-.81) if sample[2] else p+Vector3(3.48,.571,.139)
		m.cyl(post-Vector3.UP*.421,.119,.095,1.2,TIMBER,8,false)
		m.cyl(post+Vector3.UP*.078,.122,.128,.103,GOLD,8,false)
		skiffs.moor(p,-1.393,sample[2],post)
		var surface:=PlaneMesh.new()
		surface.size=Vector2(4.82,8.15)
		surface.material=wake
		var ripple:=MeshInstance3D.new()
		ripple.mesh=surface
		ripple.position=p+Vector3.UP*.029
		ripple.rotation.y=-1.393
		ripple.visibility_range_end=148.
		ripple.visibility_range_end_margin=9.
		ripple.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.add_child(ripple)
	m=null
