extends Node3D
## West canal, BR17. Independent surface batches; the existing city owns every
## collision volume, the physical landing and its stair, water and both skiffs.
const WEST:=preload("res://r321_west.gdshader")
const BONE:=Color("ebd9b9")
const MIST:=Color("ded5c6")
const SAND:=Color("beaa8e")
const BRICK:=Color("a78f78")
const GREY:=Color("93847a")
const STONE:=Color("cdbba0")
const GREEN:=Color("427569")
const PINE:=Color("315855")
const BRONZE:=Color("a47548")
const GOLD:=Color("e6b761")
const INK:=Color("43393b")
const WALNUT:=Color("694537")
const OAK:=Color("926348")
const COPPER:=Color("b48456")
const IRON:=Color("354550")
const LEAVES:=[Color("396854"),Color("4a8154"),Color("77a24d"),Color("87ae52"),Color("95b966")]
const FLOWERS:=[Color("ed9888"),Color("ef7863"),Color("efbc9d"),Color("ecd49a"),Color("e1dfe1")]
const BRIDGE:=Vector3(-377.701,0,51.969)
var game:Node
var city:Node
var wheel:Node
var mat:ShaderMaterial
var basis_r:=Vector3.RIGHT
var basis_f:=Vector3.BACK
var at:=Vector3.ZERO
var surf:SurfaceTool
var seedling:=RandomNumberGenerator.new()
var count:=0
var decks:=0
var frame:=0
var tri_count:=0
var arch_y:=0.

func _axis(center:Vector3,n:Vector3)->void:
	at=center
	basis_f=n.normalized()
	basis_r=Vector3(basis_f.z,0.,-basis_f.x)
func _p(x:float,y:float,z:float)->Vector3:
	return at+basis_r*x+Vector3.UP*y+basis_f*z
func _mark(col:Color,k:float,fac:float,n:Vector3)->void:
	surf.set_color(col);surf.set_normal(n);surf.set_uv(Vector2(k,fac))
func _q(a:Vector3,b:Vector3,c:Vector3,d:Vector3,col:Color,k:=0.,f:=0.,n:=Vector3.ZERO)->void:
	var normal:=n if n!=Vector3.ZERO else (c-a).cross(b-a).normalized()
	_mark(col,k,f,normal)
	surf.add_vertex(a);surf.add_vertex(b);surf.add_vertex(c)
	surf.add_vertex(a);surf.add_vertex(c);surf.add_vertex(d)
	tri_count+=2
func _t(a:Vector3,b:Vector3,c:Vector3,col:Color,k:=0.,f:=0.)->void:
	_mark(col,k,f,basis_f)
	surf.add_vertex(a);surf.add_vertex(b);surf.add_vertex(c)
	tri_count+=1
func _panel(x:float,y:float,z:float,w:float,h:float,d:float,col:Color,k:=0.,f:=0.)->void:
	var a:=_p(x-w*.5,y-h*.5,z)
	var b:=a+Vector3.UP*h
	var r:=b+basis_r*w
	var s:=a+basis_r*w
	_q(a,b,r,s,col,k,f,basis_f)
	if d<.001:return
	var drop:=basis_f*d
	_q(a,a-drop,b-drop,b,col.darkened(.11),k,f,-basis_r)
	_q(s,r,r-drop,s-drop,col.darkened(.14),k,f,basis_r)
	_q(b,b-drop,r-drop,r,col.lightened(.082),k,f,Vector3.UP)
	_q(a,s,s-drop,a-drop,col.darkened(.23),k,f,Vector3.DOWN)
func _stick(a:Vector3,b:Vector3,r:float,col:Color,k:=0.)->void:
	var dir:=(b-a).normalized()
	if dir.length_squared()<.9:return
	var side:=dir.cross(basis_f)
	if side.length_squared()<.001:side=dir.cross(Vector3.UP)
	side=side.normalized()*r
	var thick:=dir.cross(side)
	_q(a-side-thick,b-side-thick,b+side-thick,a+side-thick,col,k)
	_q(a-side+thick,a+side+thick,b+side+thick,b-side+thick,col.lightened(.1),k)
	_q(a+side-thick,b+side-thick,b+side+thick,a+side+thick,col.darkened(.08),k)
	_q(a-side-thick,a-side+thick,b-side+thick,b-side-thick,col.darkened(.17),k)
func _rod(x:float,y:float,z:float,a:float,b:float,r:float,col:Color)->void:
	_stick(_p(x,y,z),_p(a,b,z),r,col)
func _circle(x:float,y:float,z:float,r:float,c:Color,k:=0.,fac:=0.,steps:=16)->void:
	var a:=_p(x,y,z)
	for i in steps:
		var u:=TAU*i/steps
		var v:=u+TAU/steps
		_t(a,_p(x+cos(u)*r,y+sin(u)*r,z),_p(x+cos(v)*r,y+sin(v)*r,z),c,k,fac)
func _gem(x:float,y:float,z:float,w:float,h:float,c:Color,k:=0.,f:=0.)->void:
	_q(_p(x-w,y,z),_p(x,y+h,z),_p(x+w,y,z),_p(x,y-h,z),c,k,f,basis_f)
func _start()->void:
	surf=SurfaceTool.new();surf.begin(Mesh.PRIMITIVE_TRIANGLES)
func _finish(label:String,d:float)->void:
	var part:=MeshInstance3D.new()
	part.name=label
	part.mesh=surf.commit()
	part.material_override=mat
	part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	part.visibility_range_end=d
	part.visibility_range_end_margin=8.
	part.extra_cull_margin=.13
	add_child(part)
	surf=null
func _lamp(x:float,y:float,z:float)->void:
	for k in 6:
		var a:=TAU*k/6.
		var b:=TAU*(k+1)/6.
		var lo:=_p(x+cos(a)*.17,y+.09,z+sin(a)*.17)
		var hi:=_p(x+cos(a)*.24,y+.56,z+sin(a)*.24)
		var m:=_p(x+cos(b)*.17,y+.09,z+sin(b)*.17)
		var n:=_p(x+cos(b)*.24,y+.56,z+sin(b)*.24)
		_q(lo,hi,n,m,Color("fff0ab"),5.,1.)
		_stick(lo,hi,.023,IRON)
		_stick(lo,m,.034,IRON)
		_stick(hi,n,.041,GOLD)
		_t(_p(x,y+.82,z),hi,n,PINE if k%2 else GREEN)
		_t(_p(x,y-.09,z),lo,m,IRON)
	_stick(_p(x,y+.8,z),_p(x,y+.94,z),.028,BRONZE)
func _soffit(t:float)->float:
	return arch_y-.79-5.1*(1.-sqrt(maxf(0.,1.-pow(t/12.98,2.))))
func _bridge()->void:
	var F:=Vector3(cos(deg_to_rad(-5.86)),0.,sin(deg_to_rad(-5.86)))
	var N:=Vector3(-F.z,0.,F.x)
	var A:=BRIDGE-F*15.48
	var B:=BRIDGE+F*15.48
	arch_y=maxf(city.ground(A.x,A.z),city.ground(B.x,B.z))+.35
	_axis(BRIDGE,N)
	# Under-vault follows exactly the 22 faces used by the physical shell;
	# 22 mm reveal bias, no faux downstand in the protected opening.
	for j in 22:
		var x0:=lerpf(-12.98,12.98,j/22.)
		var x1:=lerpf(-12.98,12.98,(j+1.)/22.)
		var y0:=_soffit(x0)-.022
		var y1:=_soffit(x1)-.022
		_q(_p(x0,y0,-5.08),_p(x1,y1,-5.08),_p(x1,y1,5.08),_p(x0,y0,5.08),STONE,2.,0.,Vector3.DOWN)
	# Stone pavers and two marquetry borders on top of the original 10 m deck.
	for j in 12:
		var x0:=-12.98+j*25.96/12.
		var x1:=x0+25.96/12.
		var h:=arch_y+.112
		_q(_p(x0,h,-4.41),_p(x1,h,-4.41),_p(x1,h,4.41),_p(x0,h,4.41),Color("b8a689"),6.,0.,Vector3.UP)
	for side in [-1.,1.]:
		var h:=arch_y+.127
		for j in 3:
			var z:float=side*(3.2+.109*j)
			_q(_p(-12.97,h,z),_p(-12.97,h,z+.108*side),_p(12.97,h,z+.108*side),_p(12.97,h,z),GREEN if j==1 else SAND,0.,0.,Vector3.UP)
	# The radial arch ring and shields are outside the sides of the old stonework.
	for sign_ in [-1.,1.]:
		_axis(BRIDGE,N*float(sign_))
		for j in 22:
			var x0:=lerpf(-12.98,12.98,j/22.)
			var x1:=lerpf(-12.98,12.98,(j+1.)/22.)
			var y0:=_soffit(x0)
			var y1:=_soffit(x1)
			var l:=Vector2(x0,y0);var r:=Vector2(x1,y1)
			var v0:=Vector2(x0*.039,(y0-arch_y+5.9)*.107+.068)
			var v1:=Vector2(x1*.039,(y1-arch_y+5.9)*.107+.068)
			_q(_p(x0,y0,5.066),_p(x0,arch_y-.045,5.066),_p(x1,arch_y-.045,5.066),_p(x1,y1,5.066),STONE,1.)
			var p0:=l.lerp(r,.017);var p1:=r.lerp(l,.017)
			var a:=_p(p0.x,p0.y,5.245);var b:=_p(p1.x,p1.y,5.245)
			var c:=a+basis_r*v0.x+Vector3.UP*v0.y
			var d:=b+basis_r*v1.x+Vector3.UP*v1.y
			_q(a,c,d,b,[BONE,MIST,STONE.lightened(.14)][(j+1)%3],0.,0.,basis_f)
			_q(a,b,b-basis_f*.2,a-basis_f*.2,SAND,0.,0.,Vector3.DOWN)
			_q(c,c-basis_f*.19,d-basis_f*.19,d,BONE,0.,0.,Vector3.UP)
			_q(a,a-basis_f*.18,c-basis_f*.18,c,SAND)
			_q(b,d,d-basis_f*.18,b-basis_f*.18,BRICK)
			_stick(c,d,.042,BRONZE)
		_panel(0,arch_y-.045,5.18,25.99,.207,.187,SAND)
		_panel(0,arch_y+.058,5.244,25.99,.112,.205,BONE)
		_panel(0,arch_y+.233,5.092,25.99,.217,.086,GREEN)
		_panel(0,arch_y+.307,5.121,25.99,.046,.081,GOLD)
		_panel(0,arch_y+.79,5.166,25.99,.172,.198,BONE)
		for j in range(-13,14):
			_gem(j*.867,arch_y+.234,5.11,.079,.066,GOLD)
		# Piers meet the bank without spanning the under-arch corridor.
		for x in [-11.15,11.15]:
			var y:=arch_y
			_panel(x,y+.492,5.29,.813,1.232,.65,SAND)
			_panel(x,y+1.088,5.36,.963,.183,1.01,BONE)
			_panel(x,y+1.221,5.22,.652,.22,.83,STONE)
			_panel(x,y+1.294,5.113,.516,.145,.72,PINE)
			var post:=4.73
			_stick(_p(x,y+1.273,post),_p(x,y+2.241,post),.078,IRON)
			_lamp(x,y+2.242,post)
			for s in [-1.,1.]:
				_stick(_p(x,y+1.687,post),_p(x+s*.324,y+2.451,post),.027,BRONZE)
				_stick(_p(x+s*.324,y+2.451,post),_p(x+s*.167,y+2.531,post),.027,BRONZE)
			_gem(x,y+.51,5.313,.23,.32,BRICK)
			_gem(x,y+.51,5.33,.147,.225,BONE)
		# Sun over the river: enamel roundel, flanked by leaves and scrolls.
		var cy:=arch_y+.012
		_panel(0,cy,5.39,1.11,1.63,.41,SAND)
		_circle(0,cy,5.41,.806,BRONZE,0.,0.,32)
		_circle(0,cy,5.425,.737,GOLD,0.,0.,32)
		_circle(0,cy,5.442,.667,PINE,0.,0.,32)
		_circle(0,cy+.095,5.46,.178,BONE)
		for i in 10:
			var a:=i*TAU/10.
			_rod(.23*cos(a),cy+.095+.23*sin(a),5.471,.424*cos(a),cy+.095+.424*sin(a),.024,GOLD)
		for s in [-1.,1.]:
			for j in 3:
				var x:float=s*(.933+j*.265)
				var y:=cy+.067*j
				_q(_p(x,y,5.319),_p(x+s*.34,y+.195,5.319),_p(x+s*.4,y+.128,5.319),_p(x+s*.115,y-.02,5.319),GOLD)
		for j in 2:
			for k in 10:
				var x:float=k*.09-.45
				var y:=cy-.247-.103*j
				_rod(x,y+.033*sin(x*13.),5.491,x+.09,y+.033*sin((x+.09)*13.),.022,Color("85d8ce"))
func _flowers(x:float,y:float,z:float,width:float,count_:int,hang:=false)->void:
	for i in count_:
		var X:=x+width*((i+.5)/count_-.5)
		var a:=_p(X,y,z)
		var fall:=seedling.randf_range(.33,2.14) if hang else 0.
		var n:=9 if hang else 5
		for j in n:
			var t:=float(j)/n
			var center:=a+basis_f*(.055+sin(t*4.)*.046)+basis_r*seedling.randf_range(-.11,.11)-Vector3.UP*fall*t
			for k in 3:
				var u:=TAU*k/3.+t*7.+i*.27
				var v:=(basis_r*cos(u)+Vector3.UP*sin(u))*seedling.randf_range(.115,.356)*(1.-t*.6)
				var side:=(Vector3.UP*cos(u)-basis_r*sin(u))*v.length()*.414
				var end:=center+v+basis_f*seedling.randf_range(.082,.174)
				var color:Color=LEAVES[(i+j+k)%5]
				_t(center,center+v*.41+side,end,color,4.,t)
				_t(end,center+v*.48-side,center,color.lightened(.08),4.,t)
			if j in [0,3] and i%3:
				var c:Color=FLOWERS[(i+j*2)%5]
				var bud:=center+basis_f*.238+Vector3.UP*.091
				_q(bud-basis_r*.109,bud+Vector3.UP*.095,bud+basis_r*.073,bud-Vector3.UP*.11,c,4.,t,basis_f)
				_q(bud-basis_r*.064-Vector3.UP*.066,bud-basis_r*.085+Vector3.UP*.084,bud+basis_r*.062+Vector3.UP*.088,bud+basis_r*.086-Vector3.UP*.065,c.lightened(.099),4.,t,basis_f)
func _shore(z:float,height:float,s:float)->Vector3:
	var center:=-395.+(z-8.)*24./61.
	var lo:=7.3
	var hi:=23.
	for _i in 9:
		var d:float=(lo+hi)*.5
		if city.ground(center+s*d,z)>=height:hi=d
		else:lo=d
	var skin:=.69 if s<0. and z>44. else .565
	if z>=59.:skin=.90
	if s<0. and z>=29. and z<=35. and height<1.1:skin=.403
	if s>0. and z<20.:skin=.403
	return Vector3(center+s*(lo-skin),height,z)
func _shore_panel(a:float,b:float,s:float,top:float)->void:
	var slices:=ceili((b-a)/.454)
	var levels:=[-.28,.47,1.04,1.94,2.66,3.5,4.15,5.,5.71,6.37,7.5,top]
	var before:=[]
	for i in slices+1:
		var edge:=[]
		var z:=lerpf(a,b,float(i)/slices)
		for j in levels.size():
			var p:=_shore(z,float(levels[j]),s)
			edge.append(p)
			if i==0 or j==0:continue
			var n:=Vector3(-s,.17,0.).normalized()
			_q(before[j-1],before[j],p,edge[j-1],STONE if s<0 else SAND,1.,0.,n)
			if j==levels.size()-1:
				var q:Vector3=before[j]
				var back:=Vector3(s*.84,.017,0.)
				var ux:=Vector3(-s*.234,.03,0.)
				_q(q+ux,p+ux,p+back,q+back,BONE,0.,0.,Vector3.UP)
				_q(q+ux,p+ux,p+ux-Vector3.UP*.202,q+ux-Vector3.UP*.202,SAND,0.,0.,n)
				_q(q+ux-Vector3.UP*.202,p+ux-Vector3.UP*.202,p+back-Vector3.UP*.32,q+back-Vector3.UP*.32,BRICK,0.,0.,Vector3.DOWN)
		before=edge
func _aprons()->void:
	# Decorative skirts follow the bank behind the existing physical stair.
	var pts:=[Vector3(-369.52,1.73,32.94),Vector3(-368.98,3.48,36.91),Vector3(-370.16,4.135,39.76),Vector3(-369.46,5.15,42.04),Vector3(-369.12,6.2,44.93),Vector3(-367.73,6.52,46.13)]
	for j in range(pts.size()-1):
		var a:Vector3=pts[j]
		var b:Vector3=pts[j+1]
		var top_a:=_shore(a.z,a.y,1.)
		var top_b:=_shore(b.z,b.y,1.)
		var low_a:=_shore(a.z,-.31,1.)
		var low_b:=_shore(b.z,-.31,1.)
		_q(low_a,top_a,top_b,low_b,SAND,1.,0.,Vector3.LEFT)
		_stick(top_a,top_b,.088,BRICK)
	# Veneer of the east footing, already occupied by a square structural pier.
	var F:=Vector3(cos(deg_to_rad(-5.86)),0.,sin(deg_to_rad(-5.86)))
	var N:=Vector3(-F.z,0.,F.x)
	var probe:=BRIDGE+F*12.20
	if city.ground(probe.x,probe.z)>1.6:
		_axis(BRIDGE+F*11.55,-F)
		_panel(0,3.33,.022,10.275,7.14,.063,SAND,1.)
		for s in [-1.,1.]:
			_axis(BRIDGE+F*12.2+N*5.125*s,N*s)
			_panel(0,4.53,.043,1.397,9.77,.098,STONE,1.)
			_panel(0,1.50,.136,1.55,.236,.259,SAND)
			_panel(0,5.74,.136,1.51,.21,.26,BONE)
			_panel(0,6.01,.184,1.61,.34,.26,SAND)
func _west_garden()->void:
	# The little boat-house door is shut. Four flooded stone nosings are
	# shore trim; the public route remains the existing east-side stair.
	_axis(Vector3(-394.40,0.,40.93),Vector3(.946,0.,-.324))
	_panel(0,3.39,.319,5.75,7.58,4.54,STONE,1.)
	_panel(0,7.16,.56,6.07,.32,4.77,BONE)
	_panel(0,6.924,.401,5.92,.194,.68,SAND)
	_panel(0,6.761,.475,5.942,.097,.77,BRICK)
	_panel(0,1.63,.38,2.521,2.53,.22,INK)
	_circle(0,2.89,.383,1.265,INK,0.,0.,26)
	_circle(0,2.89,.415,1.127,Color("587983"),3.,.61,26)
	for i in range(12):
		var a:=PI*i/12.
		var b:=PI*(i+.985)/12.
		var p:=_p(cos(a)*1.263,2.89+sin(a)*1.263,.57)
		var q:=_p(cos(b)*1.263,2.89+sin(b)*1.263,.57)
		var u:=_p(cos(a)*1.674,2.89+sin(a)*1.674,.57)
		var v:=_p(cos(b)*1.674,2.89+sin(b)*1.674,.57)
		_q(p,u,v,q,BONE if i%3 else MIST,0.,0.,basis_f)
		_q(p,q,q-basis_f*.244,p-basis_f*.244,BRICK)
		_q(u,u-basis_f*.313,v-basis_f*.313,v,SAND)
		if i%2==1:_rod(0,2.89,.445,1.11*cos(a),2.89+1.11*sin(a),.035,GOLD)
	_panel(0,1.818,.462,2.30,2.121,.113,PINE)
	for i in range(10):_panel((i-4.5)*.224,1.833,.49,.206,2.055,.052,GREEN if i%4 else GREEN.darkened(.136))
	for side in [-1.,1.]:
		for i in 5:
			_panel(side*1.476,1.029+i*.417,.573,.414,.398,.314,BONE if i%2 else MIST)
		for y in [1.123,2.48]:
			_panel(side*.773,y,.55,.633,.095,.085,IRON)
			_circle(side*.537,y,.56,.024,GOLD)
		_panel(side*1.47,2.836,.69,.606,.167,.59,BONE)
		_circle(side*.182,1.813,.573,.101,BRONZE)
		_circle(side*.182,1.813,.59,.056,GOLD)
		_panel(side*2.236,3.507,.594,.279,.445,.352,IRON)
		_stick(_p(side*2.236,3.709,.485),_p(side*2.236,3.709,1.017),.061,IRON)
		_lamp(side*2.236,2.855,1.004)
	_panel(0,2.896,.582,2.54,.138,.149,SAND)
	_gem(0,4.379,.634,.304,.421,STONE)
	_gem(0,4.379,.659,.154,.257,BRONZE)
	for i in 5:
		_panel(0,.776-i*.215,.861+i*.302,3.583+.081*i,.231,1.71,SAND if i%2 else STONE)
	for i in range(-3,4):
		_panel(i*.803,7.366,.612,.782,.204,.977,SAND)
	for s in [-1.,1.]:
		_flowers(s*1.527,7.564,.713,2.986,10,true)
		_panel(s*2.49,5.885,.528,.151,1.789,.226,BRICK)
		_panel(s*2.364,5.951,.566,.127,1.543,.246,BONE)
	# Additional trailing plants at the west mooring. Use stepped shelves
	# instead of crossing the flight path with cross-channel wire or laundry.
	for a in [[-398.82,6.77,35.5,2.65],[-400.77,7.05,30.29,2.27],[-391.04,6.65,60.62,2.3],[-391.43,7.35,65.52,3.1]]:
		_axis(Vector3(a[0],a[1],a[2]),Vector3(1.,0.,-.31))
		_panel(0,-.136,.942,a[3],.392,3.5,PINE)
		_panel(0,.072,1.008,a[3]+.21,.152,3.5,SAND)
		_flowers(0,.167,1.04,a[3],ceili(a[3]*3.),true)
func _sill(x:float,y:float,z:float,w:float,c:Color)->void:
	_panel(x,y,z,w,.27,.43,c)
	_panel(x,y+.102,z+.041,w+.134,.106,.477,c.lightened(.17))
	_flowers(x,y+.24,z-.062,w,7)
func _window(x:float,y:float,z:float,wide:bool,c:Color,seed_:int)->void:
	var w:=1.665 if wide else 1.294
	_panel(x,y,z,w+.304,2.108,.218,WALNUT)
	_panel(x,y,z+.078,w+.126,1.953,.112,BONE)
	_panel(x,y,z+.097,w,1.779,.046,Color("537585"),3.,.593 if seed_%4 else .21)
	_panel(x,y+.558,z+.121,w,.533,.021,Color("839c9d"),3.,.662)
	for j in [-1.,1.]:
		_panel(x+j*(w*.5+.257),y,z+.138,.343,1.968,.218,c)
		for i in 6:_panel(x+j*(w*.5+.257),y-.76+i*.299,z+.187,.288,.074,.071,c.lightened(.154))
		_panel(x+j*w*.291,y,z+.143,.05,1.82,.046,BONE)
	_panel(x,y,z+.164,.087,1.943,.071,BONE)
	_panel(x,y+.264,z+.172,w+.018,.092,.073,BONE)
	_panel(x,y-1.072,z+.295,w+.697,.184,.31,STONE)
	if seed_%5 in [0,1]:_sill(x,y-1.042,z+.564,w+.41,c)
func _drying(x:float,y:float,z:float,c:Color)->void:
	_panel(x,y+.318,z+.082,3.059,3.157,.33,WALNUT)
	_panel(x,y+.233,z+.138,2.655,2.597,.112,INK)
	for j in range(-3,4):
		_panel(x+j*.341,y+.112,z+.226,.312,2.357,.15,OAK if j%3 else COPPER)
	for j in [-1.,1.]:
		_panel(x+j*.676,y+.091,z+.267,.091,2.55,.128,WALNUT)
		_rod(x+j*.059,y-.857,z+.28,x+j*1.14,y+1.138,.064,WALNUT)
		_stick(_p(x+j*1.651,y+.931,z+.16),_p(x+j*1.651,y+1.,z+1.075),.084,WALNUT)
		_stick(_p(x+j*1.651,y+.241,z+.16),_p(x+j*1.651,y+1.,z+.95),.071,OAK)
	_panel(x,y-1.096,z+.48,3.219,.213,.714,OAK)
	_panel(x,y+1.482,z+.37,3.428,.22,.59,c)
	_panel(x,y+1.67,z+.444,3.751,.158,.721,PINE)
	_stick(_p(x-1.878,y+.923,z+1.031),_p(x+1.878,y+.923,z+1.031),.056,BRONZE)
	for i in range(6):
		var cx:=x+(i-2.5)*.543
		var length:=.687+.274*absf(sin(float(i)*4.889))
		var start:=_p(cx,y+.781,z+1.03)
		_stick(start+Vector3.UP*.17,start,.024,GOLD)
		for k in 11:
			var ang:=k*2.4
			var end:=start+Vector3.DOWN*length*seedling.randf_range(.634,1.191)+basis_r*cos(ang)*.191+basis_f*sin(ang)*.19
			var tint:Color=LEAVES[(k+i)%5] if i%2 else [Color("8c7da6"),Color("a089c0"),Color("c7a8d4")][k%3]
			_t(start,end-basis_r*.083,end+basis_r*.066,tint,4.,.68)
		_panel(cx,y+.663,z+1.106,.206,.066,.16,GOLD)
	decks+=1
func _facade(row:Dictionary,edge:int,mill:bool)->void:
	var A:Vector3=city.pos(row.polygon[edge])
	var B:Vector3=city.pos(row.polygon[(edge+1)%4])
	var c:=A.lerp(B,.5)
	var normal:=(B-A).normalized().cross(Vector3.UP)
	if normal.dot(city.pos(row.centre)-c)>0.:normal=-normal
	var y:float=city.ground(row.centre[0],row.centre[1])
	var h:float=row.h
	var w:=A.distance_to(B)
	var index:=int(String(row.id).substr(1))
	_axis(c+Vector3.UP*y,normal)
	var beam:=WALNUT if mill else PINE
	var shutter:Color=[Color("886159"),Color("567b6d"),Color("466572"),Color("64835b")][index%4]
	var depth:=.319 if edge%2==0 else .047
	var courses:=clampi(floori(h/3.17),2,4)
	var cols:=clampi(floori(w/3.61),2,5)
	var bay:=w/cols
	var story:=h/courses
	var main:=floori(cols*.5)
	var render:Color=[Color("d8b88e"),Color("d6c69f"),Color("dbcbad"),Color("c7bfa7"),Color("decaaf")][index%5]
	_panel(0,(h-.394)*.5,depth,w-.058,h+.329,depth+.041,render if mill else MIST)
	_panel(0,.302,depth+.109,w+.063,.736,.188,SAND if mill else GREY)
	for j in courses:
		var y0:=j*story
		_panel(0,y0+.171,depth+.111,w+.082,.245,.198,beam)
		_panel(0,y0+.316,depth+.141,w+.09,.067,.19,OAK if mill else BONE)
		for i in cols:
			var x:=bay*(i+.5)-w*.5
			if mill and j==0 and i==main:
				_drying(x,y0+1.507,depth+.117,shutter)
			else:
				_window(x,y0+story*.545,depth+.113,bay>3.659,shutter,index+i*4+j)
				frame+=1
			for sign_ in [-1.,1.]:
				var x0:float=x+sign_*(bay*.5-.068)
				_rod(x0,y0+story-.08,depth+.118,x0-sign_*.68,y0+story-.721,.063,beam)
	for i in cols+1:
		_panel(i*bay-w*.5,h*.5,depth+.127,.146,h,.167,beam)
	_panel(0,h-.052,depth+.344,w+.51,.267,depth+.423,beam)
	_panel(0,h+.067,depth+.427,w+.58,.096,depth+.52,OAK if mill else Color("608487"))
	if edge%2:
		var rise:=2.70+(index%6)*.26
		_t(_p(-w*.5,h,depth+.008),_p(0,h+rise,depth+.008),_p(w*.5,h,depth+.008),BONE)
		for side in [-1.,1.]:
			_rod(side*w*.5,h+.052,depth+.151,0,h+rise+.09,.133,beam)
			_rod(side*w*.5,h+.208,depth+.169,0,h+rise+.255,.075,shutter)
			for j in 3:
				var X:float=side*w*(j+1.)*.111
				_panel(X,h+rise*(.5-(j+1)*.111),depth+.083,.13,rise*(1.-(j+1)*.222),.16,beam)
		_circle(0,h+rise*.435,depth+.111,.793,beam)
		_circle(0,h+rise*.435,depth+.128,.664,Color("598799"),3.,.78)
		_rod(0,h+rise*.435-.657,depth+.151,0,h+rise*.435+.657,.047,BONE)
		_rod(-.654,h+rise*.435,depth+.151,.654,h+rise*.435,.047,BONE)
	count+=1
func build(g:Node)->void:
	game=g
	city=game.v7_wonders
	name="R321_West_Riverstreet"
	wheel=city.get_node("R310_RunningWaterwheel")
	seedling.seed=321027
	mat=ShaderMaterial.new()
	mat.shader=WEST
	_start()
	_bridge()
	_shore_panel(7.50,18.5,-1.,8.18)
	_shore_panel(18.5,70.18,-1.,8.18)
	_shore_panel(44.62,70.08,1.,9.196)
	_shore_panel(13.25,19.4,1.,8.92)
	_aprons()
	_finish("BR17_and_quays",264.)
	_start()
	_west_garden()
	_finish("Garden_ferry_steps",150.)
	_start()
	for row in city.data.parcels:
		match row.id:
			"B0344":_facade(row,1,false)
			"B0345","B0347":_facade(row,3,true)
			"B0446":_facade(row,0,false)
			"B0790":
				_facade(row,3,true)
				_facade(row,2,true)
	_finish("Houses_and_herb_dryers",220.)
	city.stats["r321_west"]={"bridge":"BR17","deck_y":arch_y,"faces":count,"windows":frame,"drying_racks":decks,"triangles":tri_count}
func _process(_dt:float)->void:
	if not is_instance_valid(wheel):return
	var cam:=get_viewport().get_camera_3d()
	if cam==null or cam.global_position.distance_squared_to(BRIDGE)>97600.:return
	var turn:float=wheel.clock_angle
	var night:=clampf(float(game.night_mix)+.47*float(game.dusk_mix),0.,1.)
	mat.set_shader_parameter("phase",Vector2(turn,night))

