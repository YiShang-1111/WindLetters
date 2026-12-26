extends RefCounted
## A town of rooftops and an academy. The three visual ring centres are
## also the gameplay plane-crossing targets; no hidden invisible gates.
const CORE:=Vector2(778.,-492.)
const COURSE:=[Vector3(778.,70.5,-449.5),Vector3(778.,70.5,-475.),Vector3(778.,70.5,-496.)]
const RING_RADIUS:=4.10
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const CREAM:=Color("eadac0")
const PALE:=Color("f3e6ce")
const TRIM:=Color("c8b799")
const SKY:=Color("738c95")
const TEAL:=Color("4a777d")
const GREEN:=Color("567d6e")
const RED:=Color("ab715e")
const OAK:=Color("74553e")
const INK:=Color("4c4b56")
const LEAD:=Color("626e82")
const GOLD:=Color("dbb467")
const CYAN:=Color("83c7c9")
const PINE:=Color("698b65")
const DUSK:=Color("6c6783")
const STONE:=1
const TILE:=3
const TIMBER:=4
const FOLIAGE:=5
const GILT:=8
const CLOTH:=9

func build(b:Variant)->void:
	b._begin(CORE)
	_avenue(b)
	for p:Vector4 in [
		Vector4(-16.7,51.6,11.6,12.8),Vector4(14.2,49.8,11.3,10.4),
		Vector4(-29.2,41.1,11.2,14.3),Vector4(27.1,42.5,12.5,10.6),
		Vector4(-17.9,35.7,13.2,11.3),Vector4(17.9,34.1,14.1,11.7),
		Vector4(-31.8,17.2,12.1,16.1),Vector4(32.7,17.4,12.6,15.9),
		Vector4(-19.8,4.8,12.8,11.2),Vector4(18.6,4.4,12.3,12.1),
		Vector4(-35.7,-14.2,16.2,13.4),Vector4(35.5,-14.7,15.2,13.6)]:
		_house(b,p)
	_bridge(b,17.0,22.1)
	_bridge(b,-4.0,22.5)
	for i in COURSE.size():
		_ring(b,COURSE[i]-b._center,i)
	_garden(b)
	_college(b)
	b._flush("RoyalCelestelia",750.)

func _at(b:Variant,x:float,z:float)->Vector3:
	return b._ground(x,z)

func _quad_ground(b:Variant,x1:float,x2:float,z1:float,z2:float,paint:Color,h:float)->void:
	b._q(_at(b,x1,z2)+Y*h,_at(b,x2,z2)+Y*h,_at(b,x2,z1)+Y*h,_at(b,x1,z1)+Y*h,paint,STONE)

func _avenue(b:Variant)->void:
	for i in 30:
		var z:=64.4-i*2.5
		_quad_ground(b,-5.78,5.78,z-2.5,z,TRIM.lerp(PALE,(i%5)*.125),.052)
		for s:float in [-1.,1.]:
			var x:=s*4.84
			_quad_ground(b,x-.16,x+.16,z-2.5,z,SKY if i%5 else GOLD,.086)
			if i%3==1:
				var p:=_at(b,s*5.9,z)
				b._pole(p-Y*.15,p+Y*.41,.25,.21,TRIM,7,STONE)
				b._bar(p,p+Y*3.09,.116,INK)
				b._box(p+Y*2.70,.245,.35,.23,Color("e9cf94"),GILT)
				b._pole(p+Y*3.06,p+Y*3.33,.243,.042,TEAL,7,TILE)
	for s:float in [-1.,1.]:
		for j in 9:
			var x:=s*(6.2+j*3.55)
			_quad_ground(b,x-1.78,x+1.78,23.7,28.2,TRIM,.055)

func _house(b:Variant,loc:Vector4)->void:
	var p:=_at(b,loc.x,loc.y)
	var style:=floori(absf(loc.x)*2.+loc.y)%5
	var front:=Z
	var h:=6.42+1.96*float(style%3)
	var roof:Color=[TEAL,RED,GREEN,LEAD,RED][style]
	var mortar:Color=[CREAM,PALE,Color("d8c4af"),Color("dfd3be"),Color("e9cdb6")][style]
	var down:=p.y-.66
	for sx:float in [-.49,0.,.49]:
		for sz:float in [-.49,0.,.49]:
			down=minf(down,_at(b,loc.x+sx*loc.z,loc.y+sz*loc.w).y-.41)
	if p.y-down>.81:
		b._box(Vector3(p.x,(down+p.y-.22)*.5,p.z),loc.z+.13,p.y-down-.22,loc.w+.13,TRIM,STONE)
	b._gable(p-Y*.63,X,loc.z,h+1.0,loc.w,3.02+(style%3)*.73,mortar,roof)
	b._solid(p-Y*.83,loc.z*.51,loc.w*.50,h+1.33)
	b._solid(p+Y*h,loc.z*.37,loc.w*.46,3.1+(style%3)*.52)
	for s:float in [-1.,1.]:
		var facade:=p+Z*(loc.w*.5+.044)*s
		for f in (2+style%2):
			var el:=1.4+f*2.63
			for j in 3:
				var q:=facade+X*(j-1)*loc.z*.275+Y*el
				b._window(q,X*s,1.19,1.61,SKY.lightened(f*.040))
				b._box(q-Y*.094+Z*s*.073,1.52,.16,.37,PALE,STONE)
			b._box(facade+Y*(el-.47)+front*.028*s,loc.z,.20,.29,TRIM,STONE)
		for j in 2:
			var r:=facade+X*(j-.5)*loc.z*.58+Y*.16
			b._box(r,.23,h-.32,.27,TRIM,STONE)
		var e:=p+X*s*(loc.z*.5+.027)
		for j in 3:
			var q:=e+Z*(j-1)*loc.w*.267+Y*(h*.34)
			b._window(q,-Z*s,1.06,1.71,DUSK.lightened(.14))
	if style==1 or style==3:
		var q:=p+Z*(loc.w*.5+.25)+X*1.0+Y*2.39
		for j in 7:
			var k:=q+X*(j-3)*.45
			b._q(k-X*.225,k+X*.225,k+X*.225+Z*.93-Y*.32,k-X*.225+Z*.93-Y*.32,TEAL if j%2==0 else PALE,0)
		b._bar(q-X*1.50+Z*.94-Y*.32,q+X*1.50+Z*.94-Y*.32,.068,TRIM)
		b._box(p+X*loc.z*.24+Y*(h+2.14),.67,2.84,.83,RED,STONE)

func _bridge(b:Variant,z:float,high:float)->void:
	var middle:=_at(b,0.,z)
	for s:float in [-1.,1.]:
		var q:=_at(b,s*8.16,z)
		var p:=Vector3(q.x,minf(q.y,middle.y)-1.1,q.z)
		var h:=middle.y+high+.2-p.y
		b._box(p+Y*(h*.5),2.37,h,3.36,CREAM,STONE)
		b._solid(p,1.25,1.71,h)
		for y:float in [2.7,10.6,16.3]:
			b._box(q+Y*y,2.60,.25,3.58,TRIM,STONE)
		b._lancet(q+Vector3(0,high-6.0,1.72),X,1.06,3.2,SKY)
		b._pole(q+Y*high,q+Y*(high+1.29),.53,.15,TEAL,7,TILE)
	var frame:=middle
	b._arch(frame-X*7.51,frame+X*7.51,high,2.64,TRIM,22)
	for i in 32:
		var x:=(float(i)-15.5)*.458
		var lo:=high-6.58+6.15*sqrt(maxf(0.,1.-pow((absf(x)+.229)/7.15,2.)))
		b._solid(frame+Vector3(x,lo,0.),.231,1.36,high+.96-lo)
	b._box(frame+Y*(high+.20),19.07,.55,3.79,PALE,STONE)
	for s:float in [-1.,1.]:
		b._box(frame+Y*(high+1.36)+Z*s*1.58,19.02,.17,.19,TEAL)
		for j in 19:
			b._box(frame+Y*(high+.86)+Z*s*1.58+X*(j-9)*.99,.107,.9,.107,TRIM)
	for j in 9:
		var p:=frame+X*(j-4)*1.63+Y*(high+.24)+Z*1.95
		b._box(p,.48,.12,.36,GOLD if j%2==0 else TEAL)

func _ring(b:Variant,p:Vector3,ix:int)->void:
	var wide:=RING_RADIUS
	for k in 44:
		var a:=TAU*k/44.
		var d:=TAU*(k+1)/44.
		var u:=X*cos(a)+Y*sin(a)
		var v:=X*cos(d)+Y*sin(d)
		b._bar(p+u*wide,p+v*wide,.118,GOLD,GILT)
		b._bar(p+u*(wide-.33),p+v*(wide-.33),.091,CYAN,GILT)
	for k in 4:
		var a:=TAU*k/4.
		var q:=p+(X*cos(a)+Y*sin(a))*(wide+.14)
		b._clump(q,Vector3(.23,.36,.19),CYAN,GILT,6)
	if ix==0:
		for s:float in [-1.,1.]:
			var v:=_at(b,s*7.42,p.z)
			var t:=Vector3(s*7.42,p.y+2.74,p.z)
			b._pole(v-Y*.32,t,.43,.23,SEA_BLUE(),11,STONE)
			b._solid(v-Y*.38,.48,.48,t.y-v.y+.55,true)
			b._pole(t,t+Y*1.44,.41,.047,TEAL,9,TILE)
			b._bar(t,p+X*s*wide,.072,TRIM)
			b._panel(t+Vector3(0,-4.91,.40),X,1.26,3.94,TEAL,CLOTH)

func SEA_BLUE()->Color:
	return Color("80969c")

func _garden(b:Variant)->void:
	# The native terrain shader draws the mosaic and courtyard paving.
	# Nothing is suspended over the uneven edges of a terrain triangle.
	for s:float in [-1.,1.]:
		for z:float in [-16.6,-30.2,-36.0]:
			var p:=_at(b,s*15.1,z)
			b._pole(p-Y*.27,p+Y*.68,1.53,1.65,TRIM,12,STONE)
			b._pole(p+Y*.63,p+Y*.85,1.47,1.41,GREEN.darkened(.26),12,0)
			b._solid(p-Y*.25,1.55,1.55,.97,true)
			for j in 11:
				var a:=j*TAU/11.
				var v:=Vector3(cos(a),0.,sin(a))
				var at:=p+v*(.78+.12*(j%3))+Y*(.91+.12*(j%2))
				b._clump(at,Vector3(.49,.36,.49),PINE.lightened((j%3)*.046),FOLIAGE,7)
				if j%3!=1:b._clump(at+Y*.32,Vector3(.19,.123,.19),Color("d991ad") if j%2==0 else Color("e4bc83"),FOLIAGE,6)
	for s:float in [-1.,1.]:
		var p:=_at(b,s*10.79,-35.28)
		b._box(p+Y*.54,2.86,.15,.67,OAK,TIMBER)
		b._box(p+Y*.79-Z*.26,2.86,.35,.125,TEAL)
		b._solid(p,1.42,.38,1.07)

func _college(b:Variant)->void:
	# The academy terminates the avenue, but its open loggia and eastern
	# records arcade can be visited even without flying the course.
	var p:=_at(b,0.,-50.8)
	b._gable(p-Y*.67,X,37.4,13.78,13.5,6.92,CREAM,TEAL)
	b._solid(p-Y*.77,18.70,6.75,14.01)
	b._solid(p+Y*13.02,15.50,5.92,5.53)
	for j in 7:
		var at:=p+X*(j-3)*4.52+Z*6.81
		for y:float in [3.02,7.29]:
			b._lancet(at+Y*y,X,1.57,3.31,SKY)
			b._box(at+Y*(y-.13),1.92,.19,.43,PALE,STONE)
	for j in 7:
		var v:=_at(b,(j-3)*4.13,-40.25)
		b._pole(v-Y*.45,v+Y*4.01,.44,.33,PALE,9,STONE)
		b._pole(v+Y*3.86,v+Y*4.33,.46,.61,TRIM,9,STONE)
		b._solid(v-Y*.45,.45,.45,4.83,true)
		if j<6:
			b._arch(v,v+X*4.13,6.65,1.31,CREAM,13)
	var log:=_at(b,0.,-41.24)
	b._box(log+Y*6.74,26.01,.42,2.42,PALE,STONE)
	b._solid(log+Y*6.34,13.1,1.19,1.05)
	for s:float in [-1.,1.]:
		var q:=_at(b,s*16.27,-46.3)
		b._pole(q-Y*.76,q+Y*18.98,3.63,3.49,CREAM,12,STONE)
		b._solid(q-Y*.76,3.62,3.62,19.76,true)
		b._pole(q+Y*18.98,q+Y*20.57,4.01,3.15,TEAL,10,TILE,false)
		b._pole(q+Y*20.57,q+Y*(27.06+s*.88),3.15,.098,TEAL,10,TILE,false)
		b._solid(q+Y*19.0,2.63,2.63,6.77,true)
		for i in 6:
			var d:=X.rotated(Y,TAU*i/6.)
			b._lancet(q+Y*13.95+d.cross(Y)*3.44,d,1.21,3.43,SKY)
		b._bar(q+Y*(27.+s*.88),q+Y*(29.06+s*.88),.135,GOLD)
	var varnish:=p+Vector3(0,14.84,6.89)
	b._rosette(varnish,X,2.46)
	_records(b)

func _records(b:Variant)->void:
	var q:=_at(b,10.95,-22.65)
	# Open south: four freestanding arcade piers plus a sheltered worktable.
	for s:float in [-1.,1.]:
		for z:float in [-3.3,2.87]:
			var p:=_at(b,10.95+s*2.69,-22.65+z)
			b._pole(p-Y*.48,p+Y*3.83,.32,.286,PALE,8,STONE)
			b._pole(p+Y*3.80,p+Y*4.21,.38,.52,TRIM,8,STONE)
			b._solid(p-Y*.46,.327,.327,4.60,true)
	b._box(q+Y*4.24,6.76,.23,7.53,TRIM,STONE)
	b._solid(q+Y*4.20,3.39,3.81,.47)
	for s:float in [-1.,1.]:
		b._q(q+Vector3(s*3.64,4.39,-3.99),q+Vector3(s*3.64,4.39,3.99),
			q+Vector3(0.,5.45,3.99),q+Vector3(0.,5.45,-3.99),TEAL,TILE)
	var desk:=q+Z*.11
	b._box(desk+Y*.96,2.39,.14,1.36,OAK,TIMBER)
	b._solid(desk,1.20,.70,1.10)
	for s:float in [-1.,1.]:
		b._box(desk+X*s*.89+Y*.47,.151,1.0,.91,INK,TIMBER)
	for i in 4:
		b._box(desk+Vector3((i-1.5)*.40,1.112,sin(i*2.17)*.20),.29,.032,.399,Color("e6cf9e").lightened(i*.025),0)
	for j in 2:
		var a:=q+Vector3((j-.5)*3.41,2.18,-2.83)
		b._bar(a,a+Y*1.9,.046,INK)
		b._box(a,.27,.32,.27,Color("f4cd8f"),GILT)
		b._pole(a+Y*.15,a+Y*.41,.22,.085,TEAL,7,0)
