extends RefCounted
## A modest seaward town. No combat or blanket input restrictions:
## the difference is revealed by two local note-writers and their streets.
const CORE:=Vector2(935.,-276.)
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const STONE:=1
const TILE:=3
const TIMBER:=4
const LEAF:=5
const POOL:=7
const GILT:=8
const PAPER:=Color("e9dbb8")
const IVORY:=Color("e2d9c0")
const CHALK:=Color("c2c0ae")
const GREY:=Color("a4aaa3")
const TEAL:=Color("526f6a")
const SLATE:=Color("596773")
const MOSS:=Color("647e68")
const DARK:=Color("3d4347")
const WOOD:=Color("71584c")
const RUST:=Color("9a675e")
const BRASS:=Color("bd9d6a")

func build(b:Variant)->void:
	b._begin(CORE)
	_gate(b)
	for p:Vector4 in [
		Vector4(-10.1,17.1,9.6,11.2),Vector4(11.8,16.8,12.7,11.7),
		Vector4(-24.1,17.7,14.2,11.8),Vector4(25.4,17.6,12.8,10.9),
		Vector4(-26.3,3.9,12.1,11.9),Vector4(25.6,3.7,12.4,10.2),
		Vector4(-20.0,-10.8,11.9,10.2),Vector4(21.6,-10.2,11.7,11.4),
		Vector4(-29.3,-19.5,10.8,12.6),Vector4(31.0,-20.3,10.5,12.8)]:
		_house(b,p)
	_market(b)
	_court(b)
	_seawall(b)
	for s:float in [-1.,1.]:
		for v:Vector2 in [Vector2(4.81,35.5),Vector2(4.86,20.22),Vector2(5.29,9.85),Vector2(5.37,-8.4),Vector2(5.66,-18.64)]:
			_lamp(b,b._ground(s*v.x,v.y))
	b._flush("TruthfulCountry",670.)

func _boxfoot(b:Variant,p:Vector3,w:float,h:float,d:float,t:Color)->void:
	b._box(p+Y*h*.5,w,h,d,t,STONE)
	b._solid(p,w*.50,d*.50,h)

func _gate(b:Variant)->void:
	var z:=29.0
	var p:Vector3=b._ground(0.,z)
	for s:float in [-1.,1.]:
		var q:Vector3=b._ground(s*7.44,z)
		_boxfoot(b,q-Y*1.16,4.46,13.0,5.22,GREY)
		b._box(q+Y*9.82,4.81,.36,5.52,IVORY,STONE)
		b._gable(q+Y*10.09,X,4.80,1.49,5.46,4.57,CHALK,SLATE)
		b._solid(q+Y*9.72,2.43,2.79,3.60)
		b._lancet(q+Y*5.46+Z*2.65,X,1.29,3.27,SLATE)
		for j in 7:
			var at:Vector3=b._ground(s*(10.96+j*4.39),z+sin(j*.45)*1.14)
			_boxfoot(b,at-Y*1.3,4.57,6.18+float(j%2)*.23,1.77,CHALK)
			b._box(at+Y*4.94,4.61,.30,2.22,IVORY,STONE)
			b._box(at+Y*5.25+X*.87,1.44,.68,1.76,GREY,STONE)
			b._box(at+Y*5.25-X*.87,1.27,.68,1.76,GREY,STONE)
	b._arch(p-X*5.42,p+X*5.42,9.09,2.31,CHALK,22)
	b._box(p+Y*9.34,11.40,.43,2.72,IVORY,STONE)
	b._box(p+Y*9.64,11.42,.32,2.91,SLATE)
	for j in 22:
		var xx:=(float(j)-10.5)*.477
		var edge:=8.60-4.26+4.18*sqrt(maxf(0.,1.-pow((absf(xx)+.24)/5.01,2.)))
		b._solid(p+Vector3(xx,edge,0.),.24,1.16,9.80-edge)
	var sign:Vector3=b._ground(-6.0,25.0)
	_board(b,sign,Vector3.RIGHT,TEAL)
	_citizen(b,sign+Vector3(-.42,0.,-1.02),SLATE,Color("b7a497"))

func _house(b:Variant,loc:Vector4)->void:
	var q:Vector3=b._ground(loc.x,loc.y)
	var key:=absi(floori(loc.x*2.+loc.y*1.4))%6
	var h:=6.42+float(key%3)*1.87
	var roof:Color=[TEAL,SLATE,RUST,SLATE,TEAL,RUST][key]
	var tint:Color=[IVORY,CHALK,Color("dad0bd"),IVORY,Color("c9bdb1"),Color("d0c7b3")][key]
	var base:=q.y-.79
	for a:float in [-.49,.49]:
		for d:float in [-.49,.49]:
			var p:Vector3=b._ground(loc.x+a*loc.z,loc.y+d*loc.w)
			base=minf(base,p.y-.52)
	if base<q.y-.82:
		_boxfoot(b,Vector3(q.x,base,q.z),loc.z+.23,q.y-base-.24,loc.w+.25,CHALK)
	b._gable(q-Y*.71,X,loc.z,h+.7,loc.w,3.11+float(key%3)*.72,tint,roof)
	b._solid(q-Y*.93,loc.z*.5,loc.w*.50,h+1.13)
	b._solid(q+Y*h,loc.z*.40,loc.w*.43,2.54+float(key%3)*.58)
	for s:float in [-1.,1.]:
		var f:=q+Z*s*(loc.w*.5+.052)
		for y:float in [1.81,4.49]:
			for j in 3:
				var p:=f+X*(j-1)*loc.z*.268+Y*y
				b._window(p,X*s,1.35,1.65,SLATE.lightened(float(j%2)*.09))
				b._box(p+Z*s*.10-Y*.04,1.61,.18,.40,IVORY,STONE)
				for u:float in [-1.,1.]:
					b._box(p+X*u*.88+Z*s*.123+Y*.81,.31,1.79,.094,roof,TIMBER)
		b._box(f+Y*4.18,loc.z,.18,.29,CHALK,STONE)
		b._box(f+Y*.30,loc.z,.16,.22,GREY,STONE)
	if key%2==0:
		var o:=q+Z*(loc.w*.5+.07)+Y*3.89
		for k in 7:
			var t:=o+X*(float(k)-3.)*.63
			b._q(t-X*.317,t+X*.317,t+X*.317+Z*1.27-Y*.36,t-X*.317+Z*1.27-Y*.36,roof if k%2==0 else IVORY,0)

func _market(b:Variant)->void:
	for loc:Vector3 in [Vector3(7.66,4.24,0),Vector3(-7.58,5.08,1),Vector3(14.78,4.22,2),Vector3(-13.35,5.26,3),Vector3(12.74,-3.89,4)]:
		var p:Vector3=b._ground(loc.x,loc.y)
		var roof:Color=[TEAL,SLATE,RUST,CHALK,MOSS][int(loc.z)]
		b._box(p+Y*.86,2.65,.24,1.37,WOOD,TIMBER)
		b._solid(p,1.31,.67,1.15)
		for s:float in [-1.,1.]:
			for v:float in [-1.,1.]:
				var at:=p+X*s*1.23+Z*v*.60
				b._bar(at-Y*.22,at+Y*(2.56-v*.125),.12,WOOD)
		for j in 9:
			var q:=p+X*(j-4)*.322+Y*2.55
			b._q(q-X*.163-Z*.92+Y*.14,q+X*.163-Z*.92+Y*.14,q+X*.163+Z*.92-Y*.19,q-X*.163+Z*.92-Y*.19,roof if j%2==0 else IVORY,0)
			b._panel(q+Z*.92-Y*.43,X,.326,.23,roof if j%2==0 else IVORY,0)
		for j in 4:
			var at:=p+Vector3((j-1.5)*.54,1.105,cos(j*2.1)*.24)
			b._box(at,.36,.027,.38,PAPER,0)
			if j%2==0:b._pole(at+Y*.025,at+Y*.23,.081,.083,DARK,7,0)
	var buyer:Vector3=b._ground(8.55,2.80)
	_citizen(b,buyer,TEAL,Color("a88b76"))
	var slate:Vector3=b._ground(6.16,4.24)
	_board(b,slate,X,TEAL)
	for v:Vector2 in [Vector2(-13.8,-5.68),Vector2(13.63,-6.67)]:
		var p:Vector3=b._ground(v.x,v.y)
		b._box(p+Y*.55,2.36,.15,.74,WOOD,TIMBER)
		b._solid(p,1.19,.36,.64)

func _court(b:Variant)->void:
	var p:Vector3=b._ground(0.,-20.1)
	# The low screen, unlike the front gate, has a single rhythm of arches.
	for i in 8:
		var x:=(i-3.5)*5.0
		var q:Vector3=b._ground(x,-20.1)
		b._pole(q-Y*.56,q+Y*3.61,.41,.36,IVORY,10,STONE)
		b._pole(q+Y*3.58,q+Y*3.93,.54,.57,CHALK,10,STONE)
		b._solid(q-Y*.55,.41,.41,4.44,true)
		if i<7:
			b._arch(q,q+X*5.,6.18,1.17,GREY,14)
			b._solid(q+X*2.5+Y*4.86,2.16,.64,1.43)
	b._box(p+Y*6.43,36.62,.41,1.75,IVORY,STONE)
	b._box(p+Y*6.75,36.79,.27,2.08,TEAL)
	for s:float in [-1.,1.]:
		var q:Vector3=b._ground(s*13.6,-32.4)
		b._pole(q-Y*.37,q+Y*.75,2.46,2.38,CHALK,16,STONE,true)
		b._solid(q-Y*.37,2.40,2.40,1.14,true)
		for k in 12:
			var a:=TAU*k/12.
			b._clump(q+Vector3(cos(a)*1.53,1.10,sin(a)*1.53),Vector3(.71,.39,.57),MOSS.lightened((k%3)*.06),LEAF,8)
		var P:Vector3=b._ground(s*9.20,-37.9)
		b._box(P+Y*.49,3.32,.18,.79,WOOD,TIMBER)
		b._box(P+Y*.78-Z*.32,3.37,.38,.108,TEAL)
		b._solid(P,1.64,.37,1.08)
	var f:Vector3=b._ground(-9.22,-31.44)
	b._pole(f-Y*.22,f+Y*.52,3.44,3.26,GREY,28,STONE,false)
	b._pole(f+Y*.495,f+Y*.525,3.16,3.16,Color("6f969d"),28,POOL,true)
	b._pole(f+Y*.51,f+Y*.68,3.45,3.43,CHALK,28,STONE,false)
	b._pole(f+Y*.55,f+Y*1.86,.79,.31,CHALK,12,STONE)
	b._pole(f+Y*1.84,f+Y*2.24,.44,1.35,CHALK,18,STONE,true)
	b._pole(f+Y*2.24,f+Y*2.267,1.22,1.22,Color("7aadb1"),18,POOL,true)
	b._solid(f-Y*.23,3.32,3.32,.91,true)
	var q:Vector3=b._ground(7.8,-30.)
	_board(b,q,X,SLATE)
	_citizen(b,q+Vector3(1.15,0.,-.99),RUST,Color("ad917d"))
	var a:Vector3=b._ground(4.58,-43.)
	b._gable(a-Y*.73,X,22.53,9.2,10.88,5.6,IVORY,SLATE)
	b._solid(a-Y*.78,11.34,5.46,10.15)
	for j in 5:
		var t:=a+Vector3((j-2)*3.74,2.48,5.59)
		b._lancet(t,X,1.59,4.12,SLATE.lightened(.06))
	b._rosette(a+Vector3(0,12.41,5.58),X,1.99)

func _seawall(b:Variant)->void:
	for j in 18:
		var z:=30.-j*3.70
		var q:Vector3=b._ground(38.1,z)
		var d:=2.76+(j%4)*.64
		_boxfoot(b,q-Y*d,1.65,d+1.09,3.89,GREY)
		b._box(q+Y*1.06,2.07,.19,3.98,IVORY,STONE)
		if j%3==1:
			var v:=q+X*1.28
			b._box(v-Y*1.33,1.52,4.98,1.24,CHALK,STONE)

func _board(b:Variant,p:Vector3,u:Vector3,t:Color)->void:
	for s:float in [-1.,1.]:
		var a:=p+u*s*.69
		b._bar(a-Y*.17,a+Y*1.77,.119,WOOD)
	b._box(p+Y*1.42,1.81,.92,.146,WOOD,TIMBER,u)
	var v:=u.cross(Y)
	b._box(p+Y*1.42+v*.083,1.66,.78,.062,t,0,u)
	for k in 5:
		b._box(p+Y*(1.65-k*.114)+v*.126-u*.12,1.12-float(k%3)*.13,.019,.015,PAPER,0,u)
	b._box(p+Y*.869,1.82,.13,.33,WOOD,TIMBER,u)

func _citizen(b:Variant,p:Vector3,coat:Color,skin:Color)->void:
	# Simple faceless townsfolk with a readable book-holding stance.
	for s:float in [-1.,1.]:
		b._box(p+X*s*.115+Y*.083+Z*.056,.144,.21,.31,DARK)
		b._pole(p+X*s*.12+Y*.12,p+X*s*.103+Y*.75,.077,.09,SLATE.darkened(.24),7,0)
	b._pole(p+Y*.64,p+Y*1.29,.32,.201,coat,11,TIMBER)
	b._pole(p+Y*1.22,p+Y*1.58,.146,.126,skin,9,0)
	b._pole(p+Y*1.568,p+Y*1.632,.161,.141,DARK,9,0)
	b._bar(p+Vector3(-.211,1.21,.00),p+Vector3(-.085,1.105,.37),.119,coat)
	b._bar(p+Vector3(.211,1.21,.00),p+Vector3(.095,1.125,.37),.119,coat)
	b._box(p+Vector3(0.,1.119,.419),.38,.051,.32,PAPER,0)

func _lamp(b:Variant,p:Vector3)->void:
	b._pole(p-Y*.24,p+Y*.36,.28,.23,CHALK,8,STONE)
	b._pole(p+Y*.36,p+Y*2.68,.073,.051,DARK,8,0)
	b._box(p+Y*2.58,.23,.38,.21,Color("d9c193"),GILT)
	b._pole(p+Y*2.77,p+Y*3.07,.22,.064,TEAL,8,TILE)
