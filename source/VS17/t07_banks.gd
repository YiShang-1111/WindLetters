extends "res://r321_bridge.gd"
# Tangent of the U1 reach, positive z towards the residential bank.
const DEEP:=Color("314958")
const PALE:=Color("f9e7c1")
const OAK:=Color("965e3e")
const BEAM:=Color("674436")
const CORD:=Color("deb876")
const JADE:=Color("33766e")
const GREEN:=Color("4d8255")
const LEAF:=Color("94b955")
const CLAY:=Color("ba573a")
const LILAC:=Color("ac91cb")
const SHALE:=Color("988c7d")
const ROCK:=Color("ccaf88")
const WATERLINE:=Color("707971")
const RUN:=7.92
const RISE:=4.18
const UPPER:=9.74
const DECK:=1.38
const Z:=-9.8
var boat:MeshInstance3D
var hull_paint:ShaderMaterial
var tide:=0.
var volumes:=0

func place(m:Node3D)->void:
	name="T07_MarketReach"
	town=m
	world=m.get_parent()
	mat=ShaderMaterial.new()
	mat.shader=preload("res://t07_stone.gdshader")
	_frame(Vector3(-310.,0.,182.),Vector3(60.,0.,49.))
	_stairs()
	_landing()
	_flush("HerbLanding",290.)
	_gardens()
	_flush("HouseGardens",265.)
	_skiff()
	_flush("MarketSkiff",198.)
	boat=get_node("MarketSkiff")
	hull_paint=mat.duplicate()
	hull_paint.set_shader_parameter("hull",true)
	boat.material_override=hull_paint
	town.stats["t07_banks"]=[44,volumes,triangles,_p(Vector3(24.5,UPPER,Z)),_p(Vector3(47.,DECK,Z))]
	for part in get_children():
		if not part is MeshInstance3D:continue
		# Local depth bias for the sun's long-range shadow map. Share geometry.
		var caster:=MeshInstance3D.new()
		caster.mesh=part.mesh
		caster.position.y=-.095
		caster.visibility_range_end=part.visibility_range_end
		caster.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		part.add_child(caster)

func _physics_process(dt:float)->void:
	if not is_instance_valid(world) or not world.started or not world.is_physics_processing() or not world._can_walk():return
	if world.pos.distance_squared_to(pivot)>129600.:return
	tide+=dt
	var light:=clampf(world.night_mix+world.dusk_mix*.54,0.,1.)
	mat.set_shader_parameter("dusk",light)
	hull_paint.set_shader_parameter("dusk",light)
	boat.position=Vector3.UP*(.043*sin(1.63*tide)+.016*cos(3.1*tide))+zaxis*.033*sin(1.45*tide)

func _block(hub:Vector3,u:Vector3,v:Vector3,t:Vector3,color:Color,k:=0.)->void:
	# The shadow pass requires outward normals for the stair treads.
	super._block(hub,-u if u.cross(v).dot(t)>0. else u,v,t,color,k)

func _poly(x:float,z:float,w:float,d:float)->PackedVector2Array:
	var q:=PackedVector2Array()
	for k:Vector2 in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
		var p:=_p(Vector3(x+w*k.x*.5,0.,z+d*k.y*.5))
		q.append(Vector2(p.x,p.z))
	return q

func _solid(x:float,z:float,w:float,d:float,y:float,base:=-.55)->void:
	town._reg_poly(_poly(x,z,w,d),base,y,true)
	volumes+=1

func _stick(a:Vector3,b:Vector3,w:float,c:Color,k:=0.)->void:
	var u:=(b-a).normalized()
	var v:=u.cross(Vector3.BACK if absf(u.z)<.91 else Vector3.UP).normalized()
	_block((a+b)*.5,(b-a)*.5,v*w*.5,u.cross(v)*w*.5,c,k)

func _cord(a:Vector3,b:Vector3,sag:float,w:=.034,c:=CORD)->void:
	var last:=a
	for i in range(1,11):
		var f:=i*.1
		var p:=a.lerp(b,f)-Vector3.UP*4.*sag*f*(1.-f)
		_stick(last,p,w,c)
		last=p

func _round_post(x:float,z:float,y:float,h:float,r:float,c:Color)->void:
	var o:=Vector3(x,y,z)
	for i in 12:
		var a:=o+_ray(i*TAU/12.,true)*r
		var b:=o+_ray((i+1)*TAU/12.,true)*r
		var u:=Vector3.UP*h
		_q(a,a+u,b+u,b,c,2.)
		_tri(o+u,a+u,b+u,c.lightened(.16))

func _fender(x:float,z:float,h:float)->void:
	_round_post(x,z,-.51,h+.51,.159,BEAM)
	for y:float in [h-.24,h-.18,h-.12]:_round_post(x,z,y,.054,.173,CORD)
	_round_post(x,z,h-.055,.088,.181,DEEP)
	_solid(x,z,.302,.302,h+.033)

func _newel(x:float,y:float,z:float)->void:
	_box(x,y+.471,z,.187,.96,.187,DEEP)
	_box(x,y+.906,z,.251,.086,.251,BRASS,5.)
	_box(x,y+.993,z,.21,.097,.21,TEAL)
	_box(x,y+.126,z,.284,.265,.284,CUT,1.)

func _rail_line(a:Vector3,b:Vector3,n:int)->void:
	for i in n+1:
		var p:=a.lerp(b,i/float(n))
		_newel(p.x,p.y,p.z)
		if i==n:break
		var q:=a.lerp(b,(i+1)/float(n))
		_stick(p+Vector3.UP*.842,q+Vector3.UP*.842,.105,OAK,2.)
		_stick(p+Vector3.UP*.235,q+Vector3.UP*.235,.081,DEEP)
		for j in range(1,5):
			var r:=p.lerp(q,j*.2)
			_stick(r+Vector3.UP*.233,r+Vector3.UP*.816,.045,DEEP)
			_box(r.x,r.y+.577,r.z,.086,.083,.086,BRASS)
		_solid((p.x+q.x)*.5,(p.z+q.z)*.5,absf(q.x-p.x)+.11,absf(q.z-p.z)+.11,maxf(p.y,q.y)+.91,minf(p.y,q.y)-.14)

func _archway(x:float,y:float,z:float,r:float)->void:
	# Recessed flood openings between cut-stone voussoirs.
	_box(x,y*.5,z,2.*r,y,.083,DEEP)
	for f:float in [-1.,1.]:
		_box(x+f*(r+.121),y*.5,z+.076,.231,y,.29,CUT,1.)
		_box(x+f*(r+.121),y-.06,z+.11,.331,.19,.352,BONE)
	var o:=Vector3(x,y,z+.051)
	for i in 15:
		var a:=_ray(PI*i/15.,false)
		var b:=_ray(PI*(i+1)/15.,false)
		_tri(o,o+a*r,o+b*r,DEEP)
		var w:=.32 if i==7 else .229
		var c:Color=[BONE,CUT,ROCK][i%3]
		var front:=o+Vector3.BACK*.143
		_q(front+a*r,front+b*r,front+b*(r+w),front+a*(r+w),c)
		_q(o+a*r,o+b*r,front+b*r,front+a*r,SHALE)
	for j in range(-3,4):
		var u:=j*r*.244
		var h:=y+sqrt(r*r-u*u)
		_box(x+u,h*.5,z+.113,.058,h,.046,IRON)
	for v in [.5,1.17]:
		_box(x,y*v,z+.117,r*1.98,.062,.064,IRON)

func _flight(x:float,top:float)->void:
	var a:=_p(Vector3(x,top,Z-1.71))
	var b:=_p(Vector3(x,top,Z+1.71))
	var c:=_p(Vector3(x+RUN,top-RISE,Z+1.71))
	var d:=_p(Vector3(x+RUN,top-RISE,Z-1.71))
	# Smooth ground plane through the centre of each 19 cm step.
	town._reg_slope(a,b,c)
	town._reg_slope(a,c,d)
	var poly:=_poly(x+RUN*.5,Z,RUN,3.42)
	var n:=-xaxis*(RISE/RUN)
	var plane:=Vector3(n.x,top-n.dot(a),n.z)
	town._cells(Vector2(a.x,a.z).min(Vector2(b.x,b.z)).min(Vector2(d.x,d.z)),Vector2(c.x,c.z).max(Vector2(b.x,b.z)).max(Vector2(d.x,d.z)),[2,poly,-.8,top,plane],town._solid)
	for i in 22:
		var height:=top-(i+.5)*.19
		var u:=x+.36*(i+.5)
		_box(u,(height-.66)*.5,Z,.36,height+.34,3.38,ROCK,1.)
		_box(u,height-.082,Z,.364,.161,3.452,BONE if i%2==0 else CUT,1.)
		_box(u+.172,height-.03,Z,.054,.061,3.468,PALE)
	for s:float in [-1.,1.]:
		var z:=Z+s*1.61
		var l:=Vector3(x,top,z)
		var r:=Vector3(x+RUN,top-RISE,z)
		_rail_line(l,r,5)
		_stick(l-Vector3.UP*.247,r-Vector3.UP*.247,.345,CUT,1.)

func _stairs()->void:
	# Landing in the passage at the rear of the herb market.
	_box(24.52,4.519,-13.18,3.74,10.1,10.2,ROCK,1.)
	_box(24.52,UPPER-.097,-13.18,3.74,.194,10.2,BONE,1.)
	_solid(24.52,-13.18,3.74,10.2,UPPER)
	_rail_line(Vector3(22.83,UPPER,-15.93),Vector3(22.83,UPPER,-8.19),4)
	_rail_line(Vector3(22.83,UPPER,-8.19),Vector3(26.39,UPPER,-8.19),2)
	_rail_line(Vector3(26.27,UPPER,-16.1),Vector3(26.27,UPPER,-11.41),3)
	_lamp(22.91,UPPER,-14.52,2.21)
	_flight(26.39,UPPER)
	_box(35.39,2.43,Z,2.16,5.89,3.42,ROCK,1.)
	_box(35.39,5.469,Z,2.16,.182,3.48,BONE)
	_solid(35.39,Z,2.16,3.42,5.56)
	for side:float in [-1.,1.]:
		_rail_line(Vector3(34.31,5.56,Z+side*1.61),Vector3(36.47,5.56,Z+side*1.61),1)
	_lamp(35.39,5.56,-8.35,1.79)
	_flight(36.47,5.56)
	# Continuous masonry backing along the eroded bank.
	for i in 36:
		var x:=26.64+.50*i
		var h:=UPPER-clampf(x-26.39,0.,RUN)*RISE/RUN-clampf(x-36.47,0.,RUN)*RISE/RUN-.51
		_box(x,(h-.4)*.5,-12.65,.50,h+.4,2.33,SHALE,1.)
	for x:float in [22.81,26.35,30.33,34.22,36.5,40.24,44.26]:
		var h:=UPPER-clampf(x-26.39,0.,RUN)*RISE/RUN-clampf(x-36.47,0.,RUN)*RISE/RUN-.482
		_box(x,(h-.6)*.5,-8.03,.457,h+.6,.512,CUT,1.)
		_box(x,h-.1,-8.02,.575,.28,.67,BONE)
	for row in [[24.56,4.33,1.11],[28.29,3.77,1.19],[32.31,2.76,1.18],[35.4,2.39,.59],[38.36,1.37,1.10]]:
		_archway(row[0],row[1],-8.04,row[2])
	for i in 3:
		_box(33.45,.12+i*.27,-7.98,21.65,.267,.275,WATERLINE if i<2 else SHALE,1.)
	for x:float in [23.01,26.31,30.35,34.21,36.48,40.25,43.7]:
		_fender(x,-7.687,1.545)
	_box(24.54,7.66,-8.01,2.62,.91,.27,JADE)
	for y:float in [7.26,8.06]:_box(24.54,y,-7.855,2.64,.075,.095,BRASS,5.)
	# Herb sprig emblem and flanking gold rules.
	for f:float in [-1.,1.]:
		_box(24.54+f*.883,7.665,-7.834,.62,.044,.043,GOLD,5.)
		for j in 3:
			var p:=Vector3(24.54,7.41+.12*j,-7.811)
			_stick(p,p+Vector3(f*(.373-j*.081),.193,0.),.081,PALE,5.)
	_box(24.54,7.614,-7.81,.048,.55,.051,GOLD,5.)
	for row in [[24.55,6.31,2.51],[28.37,5.71,2.42],[32.21,4.47,1.97]]:
		var x:float=row[0]
		var y:float=row[1]
		var w:float=row[2]
		_box(x,y,-7.881,w,.218,.639,CUT,1.)
		for i in 11:
			var u:=x-w*.44+w*.088*i
			_bloom(Vector3(u,y+.206+.06*sin(i),-7.76),.239,LEAF if i%3==0 else GREEN)
			if i%2==1:_bloom(Vector3(u,y+.356,-7.647),.119,PALE if i%3==0 else LILAC)
		for s:float in [-1.,1.]:_vine(x+s*w*.419,y+.173,-7.56,.76+.35*sin(x+s))

func _crate(x:float,y:float,z:float,w:float)->void:
	_box(x,y+w*.5,z,w,w,w,HONEY,2.)
	for s:float in [-1.,1.]:
		var f:=z+s*w*.51
		for t:float in [-1.,1.]:
			_box(x+t*w*.449,y+w*.5,f,w*.094,w,.062,OAK)
			_box(x,y+w*.5+t*w*.45,f,w,.095*w,.065,OAK)
			_box(x+s*w*.51,y+w*.5+t*w*.45,z,.062,.095*w,w,OAK)
		_stick(Vector3(x-w*.413,y+.09*w,f),Vector3(x+w*.414,y+w*.916,f),.071,OAK)
		_box(x+w*.285*s,y+w+.008,z,.067,.018,w,BEAM)
	_solid(x,z,w,w,y+w,y)

func _barrel(x:float,z:float,y:float)->void:
	for i in 14:
		var d:=_ray(i*TAU/14.,true)
		var e:=_ray((i+1)*TAU/14.,true)
		var p:=Vector3(x,y,z)
		var c:Color=[OAK,HONEY,WOOD][i%3]
		for j in 6:
			var l:=p+Vector3.UP*(.159*j)
			var r:=l+Vector3.UP*.159
			var a:=.301+.064*sin(j*PI/6.)
			var b:=.301+.064*sin((j+1)*PI/6.)
			_q(l+d*a,l+e*a,r+e*b,r+d*b,c,2.)
		_tri(p+Vector3.UP*.945,p+Vector3.UP*.945+d*.31,p+Vector3.UP*.945+e*.31,HONEY)
	for h:float in [.067,.354,.606,.849]:_round_post(x,z,y+h,.047,.316+.064*sin(h*PI),DEEP)
	_solid(x,z,.627,.621,y+.96,y)

func _landing()->void:
	# The middle is kept clear for delivery and dismounting.
	_solid(47.95,-8.99,7.12,4.72,DECK)
	for i in 27:
		_box(44.39+(i+.5)*7.12/27.,1.267,-8.99,.256,.226,4.72,[OAK,HONEY,ROSE,HONEY][i%4],2.)
	for z:float in [-10.83,-8.3,-6.71]:
		_box(47.95,1.03,z,7.19,.291,.21,BEAM,2.)
	for j in 4:
		var x:=44.59+j*2.24
		_fender(x,-6.63,1.94)
		_fender(x,-11.326,1.98)
		_box(x,.89,-8.99,.207,.204,4.69,OAK)
		if j!=1 and j<3:_cord(Vector3(x,1.78,-6.63),Vector3(x+2.24,1.78,-6.63),.155,.043)
	# Small goods hoist with head pulley, wound drum and slung cargo.
	var foot:=Vector3(50.21,DECK,-7.35)
	var head:=foot+Vector3.UP*4.51
	_stick(foot,head,.232,BEAM,2.)
	_solid(foot.x,foot.z,.34,.34,head.y,DECK)
	var end:=head+Vector3(-.191,-.352,2.04)
	_stick(head-Vector3.UP*.47,end,.184,OAK,2.)
	_stick(foot+Vector3.UP*1.54,end-Vector3.BACK*.38,.15,BEAM,2.)
	_stick(foot+Vector3.UP*.17,foot+Vector3(-.802,0.,-.852),.161,BEAM)
	for h:float in [.25,1.59,3.96,4.43]:_box(foot.x,DECK+h,foot.z,.251,.114,.273,BRASS)
	_stick(end-Vector3.RIGHT*.162,end+Vector3.RIGHT*.162,.233,BRASS)
	_stick(foot+Vector3(-.43,1.311,0.),foot+Vector3(.43,1.311,0.),.214,DEEP)
	for j in 6:_box(50.21-.176+j*.067,2.691,-7.35,.054,.284,.277,CORD)
	var hook:=end-Vector3.UP*2.63
	_stick(head,end+Vector3.UP*.131,.044,CORD)
	_stick(end,hook,.033,CORD)
	for s:float in [-1.,1.]:
		for k:float in [-1.,1.]:
			_stick(hook,hook+Vector3(.36*s,-.72,.36*k),.036,CORD)
	_crate(hook.x,hook.y-1.46,hook.z,.74)
	_solid(50.12,-6.35,.386,2.397,5.664,4.55)
	# Ochre striped canvas identifies the work side from the opposite street.
	for x:float in [46.99,51.13]:
		_box(x,3.993,-10.98,.152,.148,1.879,BEAM)
		for z:float in [-11.18,-9.98]:
			_box(x,2.703,z,.139,2.646,.139,BEAM)
			_solid(x,z,.139,.139,4.026,DECK)
		_box(x,4.403,-11.31,.151,1.351,.151,OAK)
		_stick(Vector3(x,3.762,-12.37),Vector3(x,4.732,-11.31),.101,BEAM)
		_stick(Vector3(x,4.732,-11.31),Vector3(x,3.742,-9.759),.101,BEAM)
	for i in 13:
		var a:=Vector3(46.72+i*.36,4.761,-11.31)
		var b:=a+Vector3.RIGHT*.36
		var c:=CLAY if i%2==0 else PALE
		for d:Vector3 in [Vector3(0.,-.89,-1.09),Vector3(0.,-.94,1.617)]:
			_q(a,b,b+d,a+d,c,3.)
			_q(a+d,b+d,b+d-Vector3.UP*.18,a+d-Vector3.UP*.18,c)
			_tri(a+d-Vector3.UP*.177,b+d-Vector3.UP*.177,(a+b)*.5+d-Vector3.UP*.363,c)
	_solid(49.06,-11.01,4.67,2.704,4.75,3.53)
	for v in [[47.66,-10.49,.81],[48.53,-10.47,.85],[50.28,-10.36,.96]]:
		_crate(v[0],DECK,v[1],v[2])
	_crate(50.28,2.34,-10.37,.71)
	_crate(48.06,2.23,-10.46,.682)
	_barrel(49.43,-10.29,DECK)
	_barrel(49.22,-7.29,DECK)
	_barrel(48.45,-7.27,DECK)
	_lamp(45.12,DECK,-7.04,1.93)
	_solid(45.12,-7.04,.189,.189,4.01,DECK)
	# A hanging ladder on the open boarding side.
	for j in [-.43,.43]:_box(47.89+j,.665,-6.49,.099,1.68,.117,BEAM)
	for j in 5:_box(47.89,.061+j*.28,-6.45,.933,.077,.091,HONEY)
	for j in 4:
		for i in 18:
			var p:=Vector3(46.31,1.413+.016*j,-7.537)
			_stick(p+_ray(i*TAU/18.,true)*(.22+j*.046),p+_ray((i+1)*TAU/18.,true)*(.22+j*.046),.041,CORD)
	_cord(Vector3(44.59,1.77,-6.63),Vector3(43.44,.59,-5.68),.164,.048)
	_cord(Vector3(36.48,1.41,-7.687),Vector3(37.54,.52,-5.68),.266,.044)

func _skiff()->void:
	# Low open workboat with ribs, thwarts, oars and a blue gunwale.
	var o:=Vector3(40.47,.092,-5.68)
	var strips:=[]
	for i in 17:
		var t:float=(i-8)/8.
		var w:=.83*(1.-.958*pow(absf(t),2.4))
		var x:=3.*t
		var y:=.544+.244*pow(absf(t),3.)
		var ribbon:=[]
		for v in [[w,y],[w*.87,.23],[w*.58,-.126],[-w*.58,-.126],[-w*.87,.23],[-w,y]]:
			ribbon.append(o+Vector3(x,v[1],v[0]))
		strips.append(ribbon)
		if i==0:continue
		var prev:Array=strips[i-1]
		for k in 5:
			_q(prev[k],ribbon[k],ribbon[k+1],prev[k+1],JADE if k in [0,4] else OAK,2.)
		for k in [0,5]:
			_stick(prev[k],ribbon[k],.092,HONEY,2.)
			_stick(prev[k]-Vector3.UP*.103,ribbon[k]-Vector3.UP*.103,.03,PALE)
		_q(prev[1],ribbon[1],ribbon[4],prev[4],BEAM,2.)
		if i%2==0 and i<16:
			_stick(ribbon[1],ribbon[4],.069,WOOD)
			_stick(ribbon[1],ribbon[0],.05,WOOD)
			_stick(ribbon[4],ribbon[5],.05,WOOD)
	for x:float in [-1.62,0.,1.57]:
		_box(o.x+x,o.y+.479,o.z,.338,.08,1.45-.224*absf(x),ROSE,2.)
	for s:float in [-1.,1.]:
		_stick(o+Vector3(-1.55,.552,s*.36),o+Vector3(1.57,.584,s*.26),.053,HONEY)
		_box(o.x-1.739,o.y+.556,o.z+s*.358,.591,.06,.155,ROCK,2.)
	_solid(o.x,o.z,4.38,1.42,.61,-.31)
	for s:float in [-1.,1.]:_solid(o.x+s*2.56,o.z,.84,.653,.758,-.26)

func _bloom(p:Vector3,r:float,c:Color)->void:
	var height:=Vector3.UP*r*.75
	for i in 6:
		var a:=p+_ray(i*PI/3.,true)*r
		var b:=p+_ray((i+1)*PI/3.,true)*r
		_tri(a,b,p+height,c,3.)
		_tri(a,b,p-height,c.darkened(.09),3.)

func _vine(x:float,y:float,z:float,d:float)->void:
	var p:=Vector3(x,y,z)
	for j in int(6.*d):
		var q:=p+Vector3(.097*sin(1.55*j+x),-.166,-.01)
		_stick(p,q,.039,GREEN)
		var size:=.162+.062*sin(x+j)
		for s:float in [-1.,1.]:
			var u:=Vector3(size*s,-.082,-.123)
			_q(p,p+u*.4+Vector3.UP*.09,p+u,p+u*.56-Vector3.UP*.089,LEAF if sin(x*1.4+j+s)>.12 else GREEN,3.)
		if j%4==1:_bloom(p+Vector3(.083,-.024,-.11),.093,LILAC)
		p=q

func _flowers(x:float,y:float,z:float,w:float)->void:
	_box(x,y,z,w,.39,.584,CLAY,1.)
	_box(x,y+.168,z,w+.05,.088,.624,ROCK)
	_solid(x,z,w,.58,y+.416,y-.192)
	for i in int(w/.251):
		var p:=Vector3(x-w*.5+.14+i*.251,y+.33+.083*sin(i*4.2),z)
		_bloom(p,.297+.075*sin(3.8*x+i),GREEN if i%3 else LEAF)
		for j in 3:
			var v:=p+Vector3(.137*cos(i+j*2.2),.172+.108*sin(j*3.4+i),-.18+.081*sin(i+j))
			_bloom(v,.126,[LILAC,PALE,Color("e38789"),Color("eda0aa"),GOLD][(i+j)%5])

func _seat(x:float,y:float,z:float)->void:
	for j in 4:
		_box(x,y+.5,z+.17*j,2.98,.077,.142,HONEY,2.)
		if j<3:_box(x,y+.747+j*.155,z+.55,2.99,.133,.071,OAK,2.)
	for t:float in [-1.,1.]:
		_box(x+t*1.227,y+.267,z+.031,.121,.542,.122,TEAL)
		_box(x+t*1.227,y+.567,z+.59,.137,1.134,.124,TEAL)
	_solid(x,z+.289,2.95,.65,y+1.092,y)

func _garden(x:float,w:float,y:float,front:float)->void:
	var left:=x-w*.5
	var right:=x+w*.5
	var end:=16.96
	var depth:=end-front
	_box(x,y-.307,front+depth*.5,w,.428,depth,CUT,1.)
	_box(x,y-.062,front+depth*.5,w+.078,.124,depth+.056,BONE,1.)
	_box(x,y-.44,front-.042,w+.085,.072,.092,TEAL)
	_solid(x,front+depth*.5,w,depth,y,y-.55)
	_rail_line(Vector3(left+.12,y,front+.171),Vector3(right-.12,y,front+.171),roundi(w/1.74))
	for u:float in [left+.127,right-.127]:
		_rail_line(Vector3(u,y,front+.17),Vector3(u,y,15.17),2)
		_lamp(u,y,front+.16,1.85)
	var n:=roundi(w/3.32)
	for i in n+1:
		var u:=left+.325+(w-.65)*i/n
		_box(u,y-1.042,front+1.91,.591,1.09,3.76,ROCK,1.)
		_box(u,y-1.68,front+2.214,.477,.944,3.12,CUT,1.)
		_stick(Vector3(u,y-.94,front+.101),Vector3(u,y-4.34,front+2.81),.391,BONE,1.)
		_box(u,y-.717,front+.811,.761,.311,1.72,BONE)
		_solid(u,front+1.755,.58,3.28,y-.484,y-2.22)
		var v:=left+.381+(w-.764)*i/n
		if i<n:
			_flowers(v+1.38,y+.214,front+.571,2.21)
			for k in 4:_vine(v+.719+.388*k,y+.256,front-.105,1.28+1.81*absf(sin(k*2.4+i*1.741)))
	_seat(x,y,15.13)

func _gardens()->void:
	_garden(19.82,13.65,8.18,10.67)
	_garden(38.43,12.41,8.53,11.33)
	# Lightweight timber pergola with flowering climbers and an open bench.
	for x:float in [16.01,23.71]:
		for z:float in [12.56,15.75]:
			_box(x,9.68,z,.175,3.066,.175,TEAL)
			_box(x,8.472,z,.326,.551,.322,BONE)
			_solid(x,z,.196,.196,11.31,8.18)
			_stick(Vector3(x,10.57,z),Vector3(x+(.71 if x<20. else -.71),11.16,z),.132,TEAL)
	for z:float in [12.56,15.75]:
		_box(19.86,11.25,z,8.527,.23,.194,TEAL)
		_box(19.86,11.182,z-.099,8.508,.049,.041,BRASS)
	for i in 15:
		var x:=15.817+i*.58
		_box(x,11.391,14.18,.143,.172,4.361,WOOD)
		for j in 5:
			_bloom(Vector3(x,11.52+.068*sin(i+2.*j),12.331+.798*j),.526+.187*sin(i*2.138+j),GREEN if (i+j)%3 else LEAF)
		if i%4!=1:_vine(x,11.44,11.936,.721+.54*sin(i*1.3))
		for k in 4:
			_bloom(Vector3(x,11.33-.119*k+.144*cos(i*1.91),11.934),.211-k*.034,LILAC if k<3 else Color("d4c2ee"))
	_solid(19.86,14.12,8.491,4.173,11.966,11.12)
	# Uneven household linen, pegged high above the pedestrian side.
	for x:float in [34.12,42.836]:
		_box(x,9.906,15.964,.107,2.93,.107,OAK)
		_solid(x,15.964,.105,.104,11.4,8.53)
	_cord(Vector3(34.12,11.344,15.964),Vector3(42.836,11.344,15.964),.31,.022,BEAM)
	for j in 7:
		var u:=34.94+1.181*j
		var t:float=(u-34.12)/8.716
		var y:=11.344-1.24*t*(1.-t)
		var c:Color=[PALE,Color("a2c7cf"),Color("edaf8c"),BONE,Color("91a7bf"),PALE,Color("e7c276")][j]
		for k in 7:
			var a:=Vector3(u-.44+k*.124,y,15.964)
			var b:=a+Vector3.RIGHT*.124
			var h:=.733+.154*cos(j*2.294)
			var l:=a-Vector3(0.,h,.172+.076*sin(k*1.741+j))
			var r:=b-Vector3(0.,h,.172+.076*sin((k+1)*1.741+j))
			_q(a,b,r,l,c,3.)
			_q(l,r,r-Vector3.UP*.062,l-Vector3.UP*.062,TEAL)
		for sign_x:float in [-1.,1.]:_box(u+.333*sign_x,y,15.964,.043,.15,.061,WOOD)
