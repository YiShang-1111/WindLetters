extends RefCounted
## Public realm: fortifications, two viaducts, terrace retaining masonry and
## the fountain axis. Walk/flight floor values share the bridge sections.
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const LIME:=Color("e9dfc6")
const WALL:=Color("b9b09b")
const SHADE:=Color("94949a")
const TERRA:=Color("af674d")
const BLUE:=Color("57658b")
const GOLD:=Color("b99459")
const LEAF:=Color("467559")
const STONE:=1
const TILE:=3
const GLOW:=8

const BRIDGES:=[Vector4(0.,141.,62.,8.0),Vector4(0.,-51.,89.,9.2)]
var _b:Variant
var _foot:=[]
var _road:Rect2

func build(b:Variant)->void:
	_b=b
	_edge([Vector2(-248.,-155.),Vector2(-259.,-95.),Vector2(-263.,-11.),Vector2(-263.,86.),Vector2(-254.,164.),Vector2(-231.,210.),Vector2(-204.,220.),Vector2(-179.,220.)])
	_edge([Vector2(-137.,220.),Vector2(-92.,224.),Vector2(-56.,229.),Vector2(-15.,228.)])
	_edge([Vector2(15.,228.),Vector2(54.,232.),Vector2(105.,225.),Vector2(171.,224.),Vector2(214.,213.),Vector2(242.,192.),Vector2(256.,158.),Vector2(265.,103.),Vector2(265.,14.),Vector2(261.,-76.),Vector2(249.,-156.),Vector2(231.,-204.),Vector2(205.,-246.),Vector2(172.,-266.)])
	_edge([Vector2(-248.,-155.),Vector2(-231.,-210.),Vector2(-200.,-255.),Vector2(-166.,-269.)])
	b._flush("RobettaWardWall",970.)
	for v:Vector4 in BRIDGES:
		_viaduct(v)
		for a:float in [-1.,1.]:
			_terminal(v,a)
		b._flush("RobettaViaduct"+str(int(v.y)),825.)
	_belts()
	_terrace_folds()
	_square()
	_path_accents()
	b._flush("RobettaPublicRealm",850.)

func floor_at(x:float,z:float,y:float)->float:
	var result:=-1.e6
	for v:Vector4 in BRIDGES:
		if absf(x)<104. and absf(z-v.y)<v.w*.475 and y+.65>=v.z:
			result=maxf(result,v.z)
	for a:Vector4 in _foot:
		if absf(x-a.x)<8.88 and absf(z-a.y)<7.28 and y+.65>=a.z:
			result=maxf(result,a.z)
	if absf(x)<11.2 and z> -155.8 and z< -151.5:
		var b:float=_b._ground(x,z).y
		if b+.30<=y+.65:result=maxf(result,b+.30)
	return result

func _edge(pts:Array)->void:
	var b:Variant=_b
	for i in range(1,pts.size()):
		var a:Vector2=pts[i-1]
		var z:Vector2=pts[i]
		var along:=(z-a).normalized()
		var axis:=Vector3(along.x,0.,along.y)
		var span:=z.distance_to(a)
		var segments:=ceili(span/4.86)
		var step:=span/segments
		for j in segments:
			var v:=a.lerp(z,(j+.5)/segments)
			var p:Vector3=b._ground(v.x,v.y)
			var h:=9.8+1.01*sin(v.x*.041+v.y*.028)
			var min_ground:=p.y
			for s:float in [-1.,1.]:
				var q:Vector3=b._ground(v.x+s*along.x*step*.50,v.y+s*along.y*step*.50)
				min_ground=minf(min_ground,q.y)
			var base:=min_ground-3.08
			var ht:=p.y+h-base
			var pl:=Vector3(v.x,base,v.y)
			b._box(pl+Y*(ht*.5),step+.15,ht,3.33,WALL,STONE,axis)
			b._solid(pl,step*.5+.11,1.68,ht+.18,false,axis)
			b._box(p+Y*(h-.21),step+.18,.29,3.89,LIME,STONE,axis)
			b._box(p+Y*(h+.19),step+.13,.36,3.58,WALL,STONE,axis)
			for c in 2:
				b._box(p+Y*(h+.80)+axis*step*(c-.5)*.48,step*.275,1.30,3.25,WALL,STONE,axis)
		if i<pts.size()-1:_round_tower(z,1.0+.18*sin(i))
	for v:Vector2 in [pts[0],pts[-1]]:
		if absf(v.x)>182. and absf(v.y)<216.:_round_tower(v,1.03)

func _round_tower(at:Vector2,s:float)->void:
	var b:Variant=_b
	var q:Vector3=b._ground(at.x,at.y)
	var r:=3.95*s
	var h:=13.0*s
	b._pole(q-Y*5.8,q+Y*h,r*1.13,r,WALL,16,STONE)
	b._solid(q-Y*5.8,r*1.08,r*1.08,h+5.8,true)
	for j in 3:
		var v:=q+Y*(h-(3-j)*.41)
		b._pole(v-Y*.14,v+Y*.27,r*(1.01+j*.043),r*(1.03+j*.043),LIME,16,STONE)
	b._pole(q+Y*h,q+Y*(h+6.4*s),r*1.22,.23,TERRA,19,TILE)
	b._solid(q+Y*h,r*.83,r*.83,3.9*s,true)
	b._pole(q+Y*(h+6.40*s),q+Y*(h+7.31*s),.17,.07,GOLD,8,GLOW)
	for k in 7:
		var a:=TAU*k/7.
		var radial:=Vector3(sin(a),0.,cos(a))
		var sills:=q+Y*(h-4.05)+radial*r*1.03
		b._lancet(sills,Y.cross(radial),r*.28,2.27,BLUE)

func _viaduct(v:Vector4)->void:
	var b:Variant=_b
	var z:=v.y
	var deck:=v.z
	var d:=v.w
	var width:=23.10
	var deep:= z>0.
	# Under the tallest bridge a lower row of openings creates a distinct
	# second line of arches on the southern approach. Not a painted arch.
	if deep:
		_arcade_row(z,deck-14.6,d*.82,width,4,11.94,4.22)
	_arcade_row(z,deck-.78,d*.90,width,4,(12.85 if deep else 9.75),2.30)
	b._box(Vector3(0.,deck-.40,z),208.1,.82,d,LIME,STONE)
	b._solid(Vector3(0.,deck-.81,z),104.02,d*.5,.815)
	for s:float in [-1.,1.]:
		var q:=Vector3(0.,deck+.45,z+s*d*.467)
		b._box(q,208.,.97,.34,WALL,STONE)
		b._solid(q-Y*.48,104.,.19,1.07)
		b._box(q+Y*.56,208.,.20,.63,LIME,STONE)
		for j in 35:
			var p:=q+X*(j-17.)*5.96
			b._box(p+Y*.38,.80,1.40,.63,WALL,STONE)
			if j%5==2:_lamp(p+Y*.50,.78)

func _arcade_row(z:float,top:float,d:float,w:float,side:int,rise:float,stem:float)->void:
	var b:Variant=_b
	for j in range(-side,side+1):
		var x:=j*w
		var s:=top-rise
		# True quarter-block voussoirs along a continuous semicircle.
		var a:=Vector3(x-w*.5,s-2.95,z)
		var e:=Vector3(x+w*.5,s-2.95,z)
		var od:=d*.50
		var inner:=w*.5-stem*.52
		var lip:=Vector3(0.,0.,od)
		for k in 18:
			var u0:=PI*k/18.
			var u1:=PI*(k+1)/18.
			var l:=Vector3(x-inner*cos(u0),s+(rise-.76)*sin(u0),z)
			var r:=Vector3(x-inner*cos(u1),s+(rise-.76)*sin(u1),z)
			var l_top:=Vector3(l.x,top,z)
			var r_top:=Vector3(r.x,top,z)
			var col:=WALL.lightened(.083*cos(k*1.92))
			b._q(l+lip,r+lip,r_top+lip,l_top+lip,col,STONE)
			b._q(r-lip,l-lip,l_top-lip,r_top-lip,col,STONE)
			b._q(l-lip,r-lip,r+lip,l+lip,SHADE,STONE)
			var band:=l+Vector3(-.52*cos(u0),.54*sin(u0),0.)
			var band2:=r+Vector3(-.52*cos(u1),.54*sin(u1),0.)
			for f:float in [-1.,1.]:
				b._q(l+lip*1.035*f,r+lip*1.035*f,band2+lip*1.035*f,band+lip*1.035*f,LIME,STONE)
			var bottom:=minf(l.y,r.y)
			var xx:=(l.x+r.x)*.50
			b._solid(Vector3(xx,bottom,z),absf(r.x-l.x)*.50+.025,d*.50,top-bottom)
		if j<side:
			var p:Vector3=b._ground(e.x,z)
			var y:=minf(p.y-3.1,a.y)
			var h:=s-y+.46
			b._box(Vector3(e.x,y+h*.50,z),stem,h,d+1.34,WALL,STONE)
			b._solid(Vector3(e.x,y,z),stem*.50,d*.5+.65,h)
			b._box(Vector3(e.x,s-.24,z),stem+.74,.27,d+1.88,LIME,STONE)

func _terminal(v:Vector4,s:float)->void:
	var b:Variant=_b
	var q:Vector3=b._ground(s*111.7,v.y)
	var base:=minf(q.y-2.87,v.z-6.)
	var stem:=v.z-base-.69
	b._box(Vector3(q.x,base+stem*.50,q.z),19.0,stem,15.1,WALL,STONE)
	b._solid(Vector3(q.x,base,q.z),9.51,7.56,stem+.29)
	b._box(Vector3(q.x,v.z-.35,q.z),19.48,.72,15.35,LIME,STONE)
	for end:float in [-1.,1.]:
		var front:=Vector3(q.x,v.z,q.z+end*7.58)
		for j in 3:
			b._box(front-X*(j-1.)*6.2-Y*minf(8.4,stem*.48),.92,minf(16.4,stem*.95),.57,LIME,STONE)
		for j in 2:
			if stem>7.1:
				var slit:=front+X*(j-.5)*6.21-Y*5.75
				b._lancet(slit,X*end,1.45,3.25,BLUE)
		b._box(front-Y*2.55,19.28,.31,.81,LIME,STONE)
	_foot.append(Vector4(q.x,q.z,v.z,0.))
	for t:float in [-1.,1.]:
		b._box(Vector3(q.x,v.z+.44,q.z+t*7.3),19.6,.88,.44,WALL,STONE)
		b._solid(Vector3(q.x,v.z,q.z+t*7.3),9.76,.24,.91)
		b._box(Vector3(q.x+s*9.45,v.z+.44,q.z),.58,.88,14.6,WALL,STONE)
		_lamp(Vector3(q.x+s*7.26,v.z,q.z+t*5.9),1.05)

func _belts()->void:
	var b:Variant=_b
	# The ground remains a true graded street; flanks carry exposed masonry.
	for phase in 3:
		var z:float=[128.,-41.,-127.][phase]
		for sp:float in [-1.,1.]:
			var base:float=[-89.,-85.,-129.][phase]
			var end:float=[95.,104.,131.][phase]
			var n:=17
			for i in n:
				var x:=sp*(13.9+i*5.28)
				if x<base or x>end:continue
				var zz:=z+cos(x*.063+phase)*1.68
				var p:Vector3=b._ground(x,zz)
				for k in 3:
					var q:=p+Y*(k*.54-.40)
					b._box(q,5.42,.56,1.45,WALL.lightened(.049*cos(i*2.12+k)),STONE)
				b._box(p+Y*1.02,5.46,.22,1.88,LIME,STONE)
				if i%3==1:
					var a:=p+Z*1.13
					b._box(a+Y*.05,1.04,1.95,.87,WALL,STONE)

func _terrace_folds()->void:
	var b:Variant=_b
	for v:Vector3 in [Vector3(-198.,-137.,2.),Vector3(-180.,-162.,1.),Vector3(-182.,-190.,3.),Vector3(-175.,-225.,3.)]:
		for j in 11:
			var x:=v.x+(j-5)*6.55
			var z:=v.y+cos(j*.48)*2.15
			var p:Vector3=b._ground(x,z)
			var y:=p.y-v.z*.70
			b._box(Vector3(x,y,z),6.63,v.z*1.4,1.39,WALL,STONE)
			b._box(p+Y*.065,6.70,.27,1.74,LIME,STONE)
			if j%3==0:
				b._box(p-Z*.90-Y*.51,1.36,(v.z+1.)*.65,1.04,WALL,STONE)
			if j%4==1:
				for k in 4:
					var q:=p+Vector3(k*.71-1.04,.65+float(k%2)*.16,-1.39)
					b._clump(q,Vector3(.68,.73,.63),LEAF.lightened(float(j%3)*.065),5,8)

func _square()->void:
	var b:Variant=_b
	var p:Vector3=b._ground(0.,56.)
	b._pole(p-Y*.06,p+Y*.30,6.9,6.83,LIME,48,STONE)
	b._pole(p+Y*.31,p+Y*.43,6.26,6.26,Color("69a7ab"),48,7)
	for i in 36:
		var a:=TAU*i/36.
		var e:=TAU*(i+1)/36.
		var d:=Vector3(sin(a),0.,cos(a))
		var z:=Vector3(sin(e),0.,cos(e))
		b._q(p+d*6.33+Y*.41,p+d*6.89+Y*.41,p+z*6.89+Y*.41,p+z*6.33+Y*.41,LIME,STONE)
		b._q(p+d*6.33+Y*.38,p+z*6.33+Y*.38,p+z*6.33+Y*.61,p+d*6.33+Y*.61,WALL,STONE)
		b._q(p+d*6.89+Y*.37,p+z*6.89+Y*.37,p+z*6.89+Y*.61,p+d*6.89+Y*.61,WALL,STONE)
		b._q(p+d*6.33+Y*.616,p+z*6.33+Y*.616,p+z*6.89+Y*.616,p+d*6.89+Y*.616,LIME,STONE)
	b._solid(p,6.8,6.8,.63,true)
	b._pole(p+Y*.40,p+Y*2.69,.81,.62,WALL,16,STONE)
	b._pole(p+Y*2.64,p+Y*3.12,.71,1.88,LIME,28,STONE)
	b._pole(p+Y*3.09,p+Y*3.16,1.73,1.73,Color("89b9c1"),28,7)
	b._pole(p+Y*3.11,p+Y*4.96,.44,.19,LIME,14,STONE)
	b._pole(p+Y*4.92,p+Y*5.39,.33,.14,GOLD,11,GLOW)
	for j in 8:
		var u:=TAU*j/8.
		var q:=p+Vector3(sin(u)*13.8,0,cos(u)*13.8)
		_lamp(q,1.)

func _path_accents()->void:
	var b:Variant=_b
	for z:float in [205.,182.,160.,112.,89.,16.,-18.,-70.,-90.,-148.]:
		for sp:float in [-1.,1.]:
			var q:Vector3=b._ground(sp*(11.05+cos(z*.19)),z)
			_lamp(q,1.0)
	for a:Vector2 in [Vector2(-33,54),Vector2(33,54),Vector2(-27,-72),Vector2(32,-76),Vector2(-48,35),Vector2(25,119),Vector2(11,206),Vector2(245,72),Vector2(235,106),Vector2(248,141),Vector2(-237,119),Vector2(-227,-29),Vector2(-115,-147),Vector2(119,-147),Vector2(-241,-169),Vector2(218,-176)]:
		var p:Vector3=b._ground(a.x,a.y)
		b._pole(p-Y*.12,p+Y*3.01,.31,.12,Color("74644b"),9,4)
		for j in 11:
			var alpha:=TAU*j/11.
			var size:=Vector3(1.55+sin(j*5.)*.37,1.59+sin(j*3.3)*.46,1.45)
			b._clump(p+Vector3(cos(alpha)*1.34,3.89+sin(j*3.6)*1.49,sin(alpha)*1.38),size,LEAF.lightened(.09+.038*sin(j)),5,9)
		b._pole(p-Y*.11,p+Y*.38,1.37,1.34,LIME,14,STONE)

func _lamp(p:Vector3,s:float)->void:
	var b:Variant=_b
	var rod:=Color("4a584e")
	b._pole(p-Y*.16,p+Y*.27,.23*s,.21*s,LIME,10,STONE)
	b._pole(p+Y*.25,p+Y*2.78*s,.10*s,.054*s,rod,9,0)
	b._pole(p+Y*2.71*s,p+Y*2.97*s,.17*s,.30*s,rod,10,0)
	b._clump(p+Y*3.10*s,Vector3(.239,.287,.239)*s,Color("a1d37b"),GLOW,12)
	b._pole(p+Y*3.35*s,p+Y*3.53*s,.177*s,.040*s,rod,10,0)
