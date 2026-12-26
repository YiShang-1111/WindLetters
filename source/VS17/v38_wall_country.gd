extends RefCounted
## A divided mountain pass inspired by episode seven. Local coordinates:
## north is -Z, two independent roads meet at the fallen central section.
const CORE:=Vector2(957.,-509.)
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const STONE:=1
const TILE:=3
const TIMBER:=4
const LEAF:=5
const CREAM:=Color("e3d1ac")
const COOL:=Color("c5cbc5")
const MORTAR:=Color("8a8982")
const SAND:=Color("bdb49e")
const OLIVE:=Color("6e8358")
const BLUE:=Color("637984")
const OCHRE:=Color("a46b4c")
const WOOD:=Color("665043")
const DARK:=Color("4c4e50")

func build(b:Variant)->void:
	b._begin(CORE)
	for s:float in [-1.,1.]:
		for i in 18:
			var z:=s*(6.9+i*4.76)
			var p:Vector3=b._ground(_bend(z),z)
			var r:=_bend(z+s*4.76)-p.x
			var u:=Vector3(r,0,s*4.76).normalized()
			var h:=5.4+2.8*smoothstep(7.,49.,absf(z))+.36*cos(i*.43)
			var run:=Vector2(r,4.76).length()
			b._box(p+Y*(h*.5-1.22),run+.34,h+2.44,2.65,MORTAR,STONE,u)
			for level in 6:
				var band:=h/6.
				for j in 3:
					var at:=p+u*(j-1.)*(run/3.)+Y*((level+.5)*band-.11)
					var d:=2.73+.15*sin(i*2.1+j*6.2+level)
					b._box(at,run/3.-.026,band-.044,d,SAND.lightened(.065*cos(i*4.7+j+level)),STONE,u)
			b._box(p+Y*(h+.13),run+.23,.32,3.07,CREAM,STONE,u)
			b._box(p+Y*(h+.43),run+.21,.26,2.92,MORTAR,STONE,u)
			b._solid(p-Y*2.44,run*.5+.23,1.53,h+3.06,false,u)
			if i%4==3:_tower(b,p,h,s)
		for j in 6:
			var z:=float(j)*11.-15.
			var x:=s*(17.+(j%2)*12.+j*.85)
			_house(b,s,x,z,j)
		_house(b,s,s*27.,-33.,8)
		_house(b,s,s*17.,-33.,9)
		_lookout(b,s)
		_milestone(b,s)
	_record(b)
	for j in 17:
		var z:=sin(j*3.6)*5.2
		var p:Vector3=b._ground(cos(j*2.3)*4.9,z)
		if absf(z)<2.25:continue
		b._clump(p-Y*.10,Vector3(.57+(j%4)*.18,.26+(j%2)*.16,.65),SAND.darkened(.13),STONE,7)
	b._flush("WallOfTravellers",950.)

func _bend(z:float)->float:
	return 4.6*sin(z*.042)*smoothstep(11.,52.,absf(z))+3.4*sin(z*.099)*smoothstep(12.,75.,absf(z))

func _tower(b:Variant,p:Vector3,h:float,s:float)->void:
	var top:=p+Y*(h+2.3)
	b._pole(p-Y*2.74,top,2.74,2.47,SAND,12,STONE)
	b._solid(p-Y*2.75,2.73,2.73,h+5.1,true)
	b._pole(top-Y*.23,top+Y*.40,2.57,2.67,CREAM,12,STONE)
	for j in 11:
		var a:=TAU*j/11.
		var radial:=Vector3(sin(a),0,cos(a))
		b._box(top+radial*2.31+Y*.75,.73,.84,.52,MORTAR,STONE,radial.cross(Y))
	b._bar(top,top+Y*2.41,.086,WOOD)
	_banner(b,top+Y*2.33,X,BLUE if s<0. else OCHRE)

func _house(b:Variant,s:float,x:float,z:float,k:int)->void:
	var p:Vector3=b._ground(x,z)
	var w:=6.1+float(k%3)*1.17
	var d:=7.2+float(k%4)*1.03
	var eave:=4.60+float(k%3)*.99
	var roof:=BLUE if s>0. else OCHRE
	roof=roof.lightened(float(k%3)*.073)
	var wall:=COOL if s>0. else CREAM
	var dir:=Z if s>0. else X
	var toward:=dir.cross(Y)
	# Foundation follows the lowest corner so every house meets the
	# mountain instead of hovering when seen from the bay.
	var base:=p.y-1.20
	for a:float in [-.51,.51]:
		for z_side:float in [-.51,.51]:
			var q:=p+dir*a*w+toward*z_side*d
			var below:Vector3=b._ground(q.x,q.z)
			base=minf(base,below.y-.42)
	var bottom:=Vector3(p.x,base,p.z)
	var footing:=p.y-base+.32
	b._box(bottom+Y*footing*.5,w+.18,footing,d+.18,MORTAR,STONE,dir)
	b._gable(p-Y*.03,dir,w,eave+.08,d,2.5+(k%3)*.5,wall,roof)
	b._solid(bottom,w*.5+.09,d*.5+.09,p.y-base+eave+.15,false,dir)
	b._solid(p+Y*eave,w*.42,d*.45,2.5+(k%3)*.5,false,dir)
	for side:float in [-1.,1.]:
		for j in 3:
			var at:=p+dir*(j-1.)*w*.29+toward*side*(d*.5+.058)+Y*1.73
			b._window(at,dir*side,.88,1.21,roof.darkened(.28))
			b._box(at+toward*side*.07-Y*.04,1.11,.16,.31,wall.darkened(.13),STONE,dir)
			if eave>5.:
				b._window(at+Y*2.31,dir*side,.71,1.07,roof.darkened(.22))
		b._box(p+toward*side*(d*.5+.09)+Y*.15,w,.21,.29,MORTAR,STONE,dir)
	b._box(p+dir*w*.34+Y*(eave+1.10),.87,2.13,.84,MORTAR,STONE,dir)
	b._box(p+dir*w*.34+Y*(eave+2.21),1.09,.21,1.02,wall,STONE,dir)

func _lookout(b:Variant,s:float)->void:
	var p:Vector3=b._ground(s*16.72,54.)
	var n:=BLUE if s>0. else OCHRE
	for side:float in [-1.,1.]:
		for j in 3:
			var q:Vector3=b._ground(p.x+side*2.7,p.z+float(j-1)*1.8)
			b._box(q+Y*1.40,.26,3.2,.29,WOOD,TIMBER)
		b._box(p+X*side*2.72+Y*2.86,.28,.29,4.86,WOOD,TIMBER)
	b._gable(p+Y*2.58,X,6.29,.36,5.01,1.36,CREAM,n)
	b._solid(p+Y*2.69,3.2,2.57,1.61)
	for i in 3:
		var q:Vector3=b._ground(p.x+s*3.92,p.z+(i-1)*4.18)
		b._pole(q-Y*.3,q+Y*2.85,.27,.11,WOOD,6,TIMBER)
		b._clump(q+Y*3.7,Vector3(1.8,2.41,1.76),OLIVE.lightened(i*.047),LEAF,9)

func _banner(b:Variant,p:Vector3,u:Vector3,c:Color)->void:
	var v:=u.cross(Y)
	for i in 7:
		var a:=i/7.
		var d:=(i+1)/7.
		var q:=p+u*(a*1.93)+v*(sin(a*6.)*.21)
		var r:=p+u*(d*1.93)+v*(sin(d*6.)*.21)
		b._q(q,r,r-Y*(.71-d*.23),q-Y*(.71-a*.23),c.lightened(.045*sin(a*6.)),0)

func _milestone(b:Variant,s:float)->void:
	var p:Vector3=b._ground(s*1.79,18.)
	var face:=Z*s
	var t:=BLUE if s>0. else OCHRE
	b._box(p+Y*.87,.77,1.68,2.62,MORTAR,STONE)
	b._box(p+X*s*.40+Y*.91,.081,1.53,2.49,CREAM if s<0. else COOL,STONE)
	b._panel(p+X*s*.452+Y*.34,face,2.18,1.10,SAND,0)
	for j in 5:
		for i in (10-j%3):
			var q:=p+X*s*.456+Y*(1.28-j*.183)+face*((i-4.45)*.193+.05*(j%2))
			b._bar(q,q+Y*.071+face*(.039+.027*cos(j*5+i)),.016,DARK)
			b._bar(q+Y*.037,q+Y*.041+face*.089,.015,DARK)
	b._box(p+Y*1.83,.88,.23,2.79,t,STONE)
	var v:Vector3=b._ground(s*3.45,21.)
	b._bar(v,v+Y*3.64,.083,WOOD)
	_banner(b,v+Y*3.52,Z,t)

func _record(b:Variant)->void:
	var p:Vector3=b._ground(0.,-3.35)
	b._box(p+Y*.46,2.15,.95,.85,SAND,STONE)
	b._solid(p,1.07,.43,1.0)
	b._box(p+Y*.963,1.38,.083,.62,CREAM,0)
	for j in 6:
		b._box(p+Y*1.009+Z*(j-2.5)*.075,.84-(j%2)*.18,.007,.017,DARK)
