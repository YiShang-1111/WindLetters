extends RefCounted
const SHORE:=preload("res://v40_coast.gd")
const PALACE:=preload("res://v39_robetta_palace.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const STONE:=1
const PLASTER:=2
const TILE:=3
const WOOD:=4
const LEAF:=5
const GOLD:=8
const CREAM:=Color("e1d3b5")
const WALL:=Color("b1a998")
const GRAY:=Color("82858e")
const BLUE:=Color("5b6a85")
const RUST:=Color("a2674f")
const JADE:=Color("73aa66")
const LEAVES:=Color("527a5a")
const SLATE:=Color("4e5e78")
const WHITE:=Color("ebe4d1")
const GOLDEN:=Color("c3a06c")
const ROOFS:=[Color("b6724d"),Color("a85848"),Color("53677f"),Color("87925e"),Color("726381"),Color("bf8d61")]
const FACADES:=[Color("e9d8aa"),Color("e5ddc5"),Color("dcbcaf"),Color("e2d6c1"),Color("c8cdc0"),Color("d4c2ac")]
const GATES:=[0.,-.93,.93,-2.14,2.14]
var bridge_floors:Array[Vector4]=[]
var bridge_axes:Array[Vector2]=[]
var upper_platforms:Array[Array]=[]
var _city:Variant
var buildings:=0

func build(b:Variant)->void:
	_city=b
	b._begin(Vector2.ZERO)
	b._center.y=0.
	_walls()
	b._flush("RobettaNew_Fortifications",1350.)
	_canal()
	b._flush("RobettaNew_Canal",1260.)
	_arrange()
	_public()
	_terrace_retainers()
	b._flush("RobettaNew_Plaza",1060.)
	# The palace building meshes are reused but sit in a wholly new region;
	# no V39 roads, town blocks or terrain are imported here.
	b._begin(Vector2(0.,SHORE.PALACE_SHIFT))
	b._center.y=0.
	PALACE.new().build(b)
	b._flush("RobettaNew_Crown",1560.)
	b._begin(Vector2.ZERO)
	b._center.y=0.
	_backdrop()
	b._flush("RobettaNew_Trees",1250.)

func floor_at(x:float,z:float,y:float)->float:
	var out:=-1.e6
	for i in bridge_floors.size():
		var a:=bridge_floors[i]
		var axis:=bridge_axes[i]
		var v:=Vector2(x-a.x,z-a.y)
		var d:=absf(v.dot(axis))
		var lateral:=absf(v.cross(axis))
		if d<=a.w and lateral<3.7:
			var p:=Vector2(a.x,a.y)+axis*(a.w*signf(v.dot(axis)))
			var low:float=_city._land.height_at(p.x,p.y)
			var h:=lerpf(a.z,low+.23,smoothstep(4.,a.w,d))
			if h<=y+.65:out=maxf(out,h)
	for row:Array in upper_platforms:
		var pos:Vector3=row[0]
		var axis:Vector2=row[1]
		var offset:=Vector2(x-pos.x,z-pos.z)
		if y+.65>=pos.y and absf(offset.dot(axis))<float(row[2]) and absf(offset.cross(axis))<1.02:
			out=maxf(out,pos.y)
	var yr:=PALACE.floor_at(x,z-SHORE.PALACE_SHIFT,float(_city._land.height_at(0.,-211.+SHORE.PALACE_SHIFT)))
	if yr<=y+.65:out=maxf(out,yr)
	return out

func _ground(a:Vector2)->Vector3:
	var p:Vector3=_city._ground(a.x,a.y)
	return p

func _walls()->void:
	var b:Variant=_city
	const COUNT:=160
	for i in COUNT:
		var t:=(i+.5)*TAU/COUNT-PI
		var open:=false
		for a:float in GATES:
			if absf(angle_difference(a,t))<.046:
				open=true
				break
		if open:continue
		var pa:=SHORE.ring(SHORE.WALL,t-PI/COUNT)
		var pb:=SHORE.ring(SHORE.WALL,t+PI/COUNT)
		var d:=pa.distance_to(pb)
		var xz:=(pb-pa).normalized()
		var axis:=Vector3(xz.x,0.,xz.y)
		var p:=_ground((pa+pb)*.50)
		var y:=minf(_ground(pa).y,_ground(pb).y)-2.25
		var h:=p.y-y+9.45
		var q:=Vector3(p.x,y,p.z)
		b._box(q+Y*h*.5,d+.34,h,3.31,WALL.lightened(.035*cos(i*.98)),STONE,axis)
		b._solid(q,d*.51,1.66,h,false,axis)
		b._box(q+Y*h,d+.4,.36,3.74,CREAM,STONE,axis)
		for j in 3:
			b._box(q+Y*(h+.51)+axis*(j-1.)*d*.32,d*.192,1.10,3.40,WALL,STONE,axis)
		if i%9==1 and absf(t)>.09:
			_tower(p,3.38,12.4,5.4,t)
	for t:float in GATES:
		var at:=SHORE.ring(SHORE.WALL,t)
		var axis2:=(SHORE.ring(SHORE.WALL,t+.002)-at).normalized()
		var axis:=Vector3(axis2.x,0.,axis2.y)
		var pt:=_ground(at)
		for s:float in [-1.,1.]:
			_tower(_ground(at+axis2*s*9.64),4.46,14.5,6.89,t)
		b._arch(pt-axis*10.0,pt+axis*10.0,13.1,4.0,CREAM,24)
		b._box(pt+Y*13.23,20.8,.52,4.38,CREAM,STONE,axis)
		b._solid(pt+Y*11.44,10.47,2.07,2.13,false,axis)
		for j in 10:
			b._box(pt+Y*14.0+axis*(j-4.5)*1.95,.99,1.20,4.1,WALL,STONE,axis)
		for s:float in [-1.,1.]:
			b._solid(pt+axis*s*8.8,1.04,2.03,12.5,false,axis)

func _tower(p:Vector3,r:float,h:float,rise:float,a:float)->void:
	var b:Variant=_city
	b._pole(p-Y*2.,p+Y*h,r*1.12,r,WALL,18,STONE)
	b._solid(p-Y*2.4,r*.99,r*.99,h+2.58,true)
	b._pole(p+Y*(h-.55),p+Y*(h+.05),r*1.09,r*1.16,CREAM,18,STONE)
	b._pole(p+Y*h,p+Y*(h+rise),r*1.20,.18,RUST,20,TILE)
	b._solid(p+Y*h,r*.86,r*.86,rise*.65,true)
	b._pole(p+Y*(h+rise-.12),p+Y*(h+rise+.91),.15,.04,GOLDEN,8,GOLD)
	for i in 6:
		var t:=a+i*TAU/6.
		var n:=Vector3(sin(t),0.,cos(t))
		b._lancet(p+Y*(h-3.16)+n*r*.994,Y.cross(n),r*.27,2.06,SLATE)

func _canal()->void:
	var b:Variant=_city
	# Annular urban waterway and stone embankments. All stones are solid.
	for i in range(-61,62):
		var t:=i*.038
		for r:float in [177.80,196.89]:
			var a:=SHORE.ring(r,t-.019)
			var c:=SHORE.ring(r,t+.019)
			if a.y< -156. or c.y< -156.:continue
			var center:=(a+c)*.5
			var axis:=(c-a).normalized()
			var p:=_ground(center)
			var lead:=Vector3(axis.x,0.,axis.y)
			var h:=maxf(p.y+3.3,5.2)
			b._box(Vector3(p.x,h*.5-2.3,p.z),a.distance_to(c)+.11,h,1.15,WALL,STONE,lead)
			b._box(Vector3(p.x,h-2.18,p.z),a.distance_to(c)+.17,.38,1.77,CREAM,STONE,lead)
	for a:float in [0.,-.83,.83,-1.61,1.61,-2.14,2.14]:
		_bridge(a)
	for a:float in [.29,-.43,.67,-1.18,1.30,-1.85]:
		var center:=SHORE.ring(SHORE.CANAL,a)
		var side:=(SHORE.ring(SHORE.CANAL,a+.01)-center).normalized()
		_boat(Vector3(center.x,1.08,center.y)+Vector3(cos(a),0.,sin(a))*1.26,Vector3(side.x,0,side.y))

func _bridge(theta:float)->void:
	var b:Variant=_city
	var center:=SHORE.ring(SHORE.CANAL,theta)
	var left:=SHORE.ring(SHORE.CANAL-19.3,theta)
	var right:=SHORE.ring(SHORE.CANAL+19.3,theta)
	var turn:=(right-left).normalized()
	var axis:=Vector3(turn.x,0.,turn.y)
	var f:=axis.cross(Y)
	var run:=left.distance_to(right)*.5
	var samples:=32
	var high:=maxf(_ground(left).y,_ground(right).y)+2.15
	var c:=Vector3(center.x,high,center.y)
	bridge_floors.append(Vector4(c.x,c.z,c.y,run))
	bridge_axes.append(turn)
	for i in samples:
		var d0:=(i*2./samples-1.)*run
		var d1:=((i+1)*2./samples-1.)*run
		var mid:=(d0+d1)*.50
		var p0:=_ground(center+turn*(run*signf(d0)))
		var p1:=_ground(center+turn*(run*signf(d1)))
		var h0:=lerpf(high,p0.y+.23,smoothstep(4.,run,absf(d0)))
		var h1:=lerpf(high,p1.y+.23,smoothstep(4.,run,absf(d1)))
		var q0:=Vector3(c.x,h0,c.z)+axis*d0
		var q1:=Vector3(c.x,h1,c.z)+axis*d1
		b._q(q0-f*3.85,q1-f*3.85,q1+f*3.85,q0+f*3.85,CREAM,STONE)
		var arch:=4.55*sqrt(maxf(0.,1.-pow(mid/10.7,2.)))+1.1
		var base:=arch if absf(mid)<10.7 else -2.3
		var l0:=Vector3(q0.x,base,q0.z)
		var l1:=Vector3(q1.x,base,q1.z)
		for s:float in [-1.,1.]:
			b._q(l0+f*s*3.84,l1+f*s*3.84,q1+f*s*3.84,q0+f*s*3.84,WALL,STONE)
			b._bar(q0+f*s*3.76+Y*.75,q1+f*s*3.76+Y*.75,.29,CREAM,STONE)
			b._bar(q0+f*s*3.78+Y*.22,q1+f*s*3.78+Y*.22,.31,WALL,STONE)
			if i%3==1:b._box(q0+f*s*3.78+Y*.45,.31,.94,.38,CREAM,STONE,axis)
		b._q(l0-f*3.82,l1-f*3.82,l1+f*3.82,l0+f*3.82,GRAY,STONE)
		if minf(h0,h1)>.30:
			b._solid(Vector3((q0.x+q1.x)*.5,base,(q0.z+q1.z)*.5),run/samples,3.82,minf(h0,h1)-base-.53,false,axis)

func _boat(p:Vector3,axis:Vector3)->void:
	var b:Variant=_city
	var f:=axis.cross(Y)
	var port:=p+f*.92
	var star:=p-f*.92
	for s:float in [-1.,1.]:
		var tip:=p+axis*s*3.01+Y*.47
		b._t(port+Y*.12,star+Y*.12,tip,Color("826447"),WOOD)
		b._q(port-Y*.36,port+Y*.16,tip,tip-Y*.31,Color("856548"),WOOD)
		b._q(star-Y*.36,star+Y*.16,tip,tip-Y*.31,Color("765f55"),WOOD)
	for s:float in [-1.,1.]:
		b._box(p+axis*s*.85+Y*.26,1.42,.13,.30,CREAM,WOOD,f)

func _arrange()->void:
	var b:Variant=_city
	# The central fountain is surrounded by true curved blocks, pierced by
	# roads at irregular angles. North remains open to the palace ridge.
	var row:=0
	for rad:float in SHORE.INNER:
		var n:=int(rad*.40+14.)
		for i in n:
			var t:float=(i+.24*float(row%2))*TAU/n-PI
			var offset:=3.15*sin(t*2.0+row*.62)+2.05*sin(t*4.0-row*.78)
			var use_radius:=rad+offset*(.38 if rad>=167. else 1.)
			var p:=SHORE.ring(use_radius,t)
			if p.y< -114. and absf(p.x)<145.:continue
			if absf(p.x)<10.25:continue
			if absf(p.x)<21. and p.y>19.:continue
			if absf(p.x)<31. and p.y< -54.:continue
			var cut:=false
			for angle:float in GATES:
				var gap:=.054+6.0/rad
				if absf(angle_difference(angle,t))<gap:cut=true
			if cut:continue
			var seed:=i*111+row*17
			var tangent:=(SHORE.ring(rad,t+.008)-p).normalized()
			var axis:=Vector3(tangent.x,0,tangent.y)
			var width:=rad*TAU/n*.81
			if rad==207.: width*=.92
			_home(p,axis,width,10.2+float(seed%6)*.91,seed,rad==207.)
		b._flush("RobettaNew_CurvedWard"+str(row),900.)
		row+=1

func _home(at:Vector2,axis:Vector3,w:float,d:float,k:int,waterfront:bool)->void:
	var b:Variant=_city
	var p:=_ground(at)
	var f:=axis.cross(Y)
	var base:=p.y-.72
	for s:float in [-.5,.5]:
		for q:float in [-.5,.5]:
			var u:=p+axis*s*w+f*q*d
			base=minf(base,_ground(Vector2(u.x,u.z)).y-.35)
	var wall:Color=FACADES[k%FACADES.size()]
	var roof:Color=ROOFS[(int(k/8.)+int(absf(p.x)*.062)) % ROOFS.size()]
	var h:=7.83+float(int(k/7.) % 3)*3.02+.33*sin(k)
	var rise:=2.52+float(k%5)*.385
	var low:=Vector3(p.x,base,p.z)
	b._box(low+Y*(p.y-base)*.5,w+.15,p.y-base,d+.15,WALL,STONE,axis)
	b._gable(p-Y*.06,axis,w,h,d,rise,wall,roof)
	b._solid(low,w*.50,d*.50,h+p.y-base,false,axis)
	b._solid(p+Y*h,w*.43,d*.46,rise*.78,false,axis)
	var is_east:=p.x>42. and p.y> -112. and p.y<68. and not waterfront
	var n:=3 if w<14.0 else 4
	for s:float in [-1.,1.]:
		var face:=p+f*s*(d*.5+.05)
		for floor_n in (2 if h<10.1 else 3):
			var ty:=.81+floor_n*2.97
			b._box(face+Y*maxf(ty-.23,0.),w+.13,.15,.275,BLUE.lightened(.08),STONE,axis)
			for j in n:
				var q:=face+axis*(j-(n-1)*.50)*w/(float(n)+.28)+Y*ty
				if floor_n==0 and is_east and s>0.:
					b._lancet(q,axis,1.54,2.22,SLATE.lightened(.08))
				else:
					b._window(q,axis*s,.91+float(k%3)*.12,1.59,SLATE.lightened(.09))
				b._box(q+f*s*.073-Y*.067,1.29,.13,.28,CREAM,STONE,axis)
		b._box(face+Y*(h-.29),w+.13,.25,.40,CREAM,STONE,axis)
		if waterfront and (k%2==0 or s>0.):
			b._bar(face-axis*w*.45+Y*3.50,face+axis*w*.45+Y*3.50,.18,Color("685346"),WOOD)
			for x:float in [-.35,0.,.35]:
				b._bar(face+axis*x*w,face+axis*x*w+Y*6.0,.16,Color("685346"),WOOD)
				b._bar(face+axis*x*w+Y*3.62,face+axis*(x+.16)*w+Y*4.93,.15,Color("685346"),WOOD)
		if s>0. and is_east and k%4!=0:
			_jettee(face,axis,w,h)
		if s>0. or k%3==0:
			for j in (2 if w<14.2 else 3):
				var q:=p+axis*(j-(.5 if w<14.2 else 1.))*w*.26+f*s*d*.36+Y*(h+.55)
				b._gable(q-f*s*.50,axis*s,1.82,1.24,1.40,.62,wall,roof)
				b._lancet(q+f*s*.27,axis*s,.88,1.12,BLUE)
	b._box(p+axis*w*.31+Y*(h+rise*.32),.85,2.04,.82,wall.darkened(.10),STONE,axis)
	if k%6==0 and not waterfront:_cap(p+axis*w*.28+Y*(h-.2),axis)
	buildings+=1

func _jettee(p:Vector3,axis:Vector3,w:float,h:float)->void:
	var b:Variant=_city
	var f:=axis.cross(Y)
	var q:=p+Y*3.52+f*.94
	b._box(q,w*.75,.38,2.04,CREAM,STONE,axis)
	b._solid(q-Y*.19,w*.375,1.02,.37,false,axis)
	upper_platforms.append([q+Y*.19,Vector2(axis.x,axis.z),w*.375])
	for j in 4:
		var x:=(j-1.5)*w*.205
		b._bar(q+axis*x-Y*.16+f*.90,p+axis*x+Y*2.00,.19,WALL,STONE)
	for j in 7:
		b._box(q+axis*(j-3)*w*.117+f*.97+Y*.51,.12,.94,.14,GRAY,STONE,axis)
	b._box(q+f*.97+Y*.96,w*.77,.14,.26,CREAM,STONE,axis)
	var s:=p+Y*2.91+axis*w*.35
	b._bar(s,s+f*.91,.072,GOLDEN)
	b._panel(s+f*.83-Y*.61,axis,.62,.54,Color("507c56"),GOLD)

func _cap(p:Vector3,r:Vector3)->void:
	var b:Variant=_city
	b._pole(p-Y*.45,p+Y*3.4,1.76,1.68,WHITE,8,PLASTER)
	for i in 8:
		var t:=float(i)/8.
		var e:=float(i+1)/8.
		b._pole(p+Y*(3.4+t*2.5),p+Y*(3.4+e*2.5),1.82*cos(t*1.53),1.82*cos(e*1.53),Color("76587b"),12,TILE)
	b._pole(p+Y*5.91,p+Y*6.55,.15,.045,GOLDEN,8,GOLD)
	b._lancet(p+Y*1.37+r*1.57,Y.cross(r),.57,1.43,BLUE)

func _public()->void:
	var b:Variant=_city
	var p:=_ground(Vector2(0.,-12.))
	b._pole(p+Y*.02,p+Y*.51,8.8,8.79,CREAM,44,STONE)
	b._pole(p+Y*.52,p+Y*.58,8.04,8.04,Color("64aab6"),44,7)
	b._solid(p,8.73,8.73,.66,true)
	b._pole(p+Y*.54,p+Y*2.58,1.16,.80,WHITE,14,STONE)
	b._pole(p+Y*2.58,p+Y*3.01,.81,2.64,CREAM,24,STONE)
	b._pole(p+Y*3.01,p+Y*3.06,2.14,2.14,Color("8cc5cd"),24,7)
	b._pole(p+Y*2.85,p+Y*5.19,.45,.20,WHITE,12,STONE)
	b._pole(p+Y*5.14,p+Y*5.64,.38,.19,GOLDEN,10,GOLD)
	for j in 22:
		var theta:=TAU*j/22.
		var v:=SHORE.ring(44.,theta)
		_lamp(_ground(v))
	for t:float in [-1.47,-.61,.61,1.47]:
		for r:float in [77.,106.,134.,161.]:
			var q:=_ground(SHORE.ring(r,t))
			_lamp(q)
	for t:float in [-1.19,1.19]:
		for r:float in [62.,94.,128.]:
			var q:=_ground(SHORE.ring(r,t))
			_tree(q,2.7)
	# Lower aqueduct wings echo the curved entrance roads without an
	# uninterrupted cross-city wall. Palace facade stays the main focus.
	for t:float in [-1.,1.]:
		for j in 6:
			var x:=t*(50.+j*10.7)
			var a:=_ground(Vector2(x,-101.))
			var c:=Vector3(x+t*10.7,a.y,-101.+j*1.15)
			b._arch(a,c,6.84,2.37,CREAM,14)
			b._box(a+Y*3.2,1.14,7.4,2.40,WALL,STONE)
			b._box((a+c)*.5+Y*7.02,11.15,.28,3.06,CREAM,STONE,(c-a).normalized())

func _terrace_retainers()->void:
	var b:Variant=_city
	for ring_n in 2:
		var z0:float=[-70.,-108.][ring_n]
		for sign_n:float in [-1.,1.]:
			for j in 22:
				var x:=18.7+(j+.5)*4.35
				var z:=z0+sin(x*.027)*12.+(x/115.)*6.53
				var dx:=.027*12.*cos(x*.027)+.057
				var axis:=Vector3(sign_n,0.,dx).normalized()
				var p:=_ground(Vector2(sign_n*x,z))
				var face:=axis.cross(Y)*sign_n
				# Masonry and cornice under the raised promenades.
				b._box(p-Y*1.58,4.48,4.51,1.54,CREAM,STONE,axis)
				b._box(p+Y*.74,4.53,.29,2.04,WHITE,STONE,axis)
				b._solid(p-Y*1.07,2.17,.82,1.74,false,axis)
				if j%3==0:
					b._box(p+face*.76-Y*.53,1.03,2.88,.73,WALL,STONE,axis)
				if j%5==1:
					_tree(p-Z*2.65,2.05)
				if j%3==1 and x>29.:
					for a in 3:
						var q:=p+axis*(a-.95)*1.11-Z*1.74+Y*.45
						b._clump(q,Vector3(.81,.67,.73),LEAVES.lightened(.02*a),LEAF,8)
	for s:float in [-1.,1.]:
		var post:=_ground(Vector2(s*42.7,-41.2))
		_tower(post,2.67,10.21,4.83,.2*s)
		var out:=_ground(Vector2(s*29.6,-77.))
		_lamp(out)

func _lamp(p:Vector3)->void:
	var b:Variant=_city
	var steel:=Color("525958")
	b._pole(p-Y*.10,p+Y*.35,.24,.23,CREAM,9,STONE)
	b._pole(p+Y*.30,p+Y*2.63,.085,.06,steel,8,0)
	b._pole(p+Y*2.58,p+Y*2.78,.10,.26,steel,9,0)
	b._clump(p+Y*2.96,Vector3(.22,.24,.22),JADE,GOLD,10)
	b._pole(p+Y*3.14,p+Y*3.34,.19,.041,steel,8,0)

func _tree(p:Vector3,r:float)->void:
	var b:Variant=_city
	b._pole(p-Y*.22,p+Y*r*1.24,.19,.07,Color("786452"),7,WOOD)
	for k in 7:
		var a:=TAU*k/7.
		var c:=p+Vector3(sin(a)*r*.50,r*(1.41+.24*cos(k*2.43)),cos(a)*r*.50)
		b._clump(c,Vector3(r*.56,r*.69,r*.61),LEAVES.lightened(.05+.047*sin(k)),LEAF,8)

func _backdrop()->void:
	for i in 212:
		var a:=i*2.399963
		var r:=274.+float(i%54)*8.94
		var v:=Vector2(sin(a)*r*1.24,cos(a)*r*.94)
		if (absf(v.x)<51. and v.y>155.) or _ground(v).y<4.5:continue
		_tree(_ground(v),2.8+float(i%7)*.57)
