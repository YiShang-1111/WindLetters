extends RefCounted
## Purpose-built townhouses and cityworks. Azimuth varies by block; facades,
## cornices, dormers and the terrace edges are volumes rather than decals.
const FRAME:=preload("res://v39_robetta_layout.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const STONE:=1
const PLASTER:=2
const TILE:=3
const WOOD:=4
const LEAF:=5
const GLASS:=6
const GLOW:=8
const TRIM:=Color("55658b")
const LIME:=Color("e5d9b7")
const WALL:=Color("b7b0a4")
const GROUT:=Color("92909a")
const GOLD:=Color("cdab6e")
const DARK:=Color("474457")
const VIOLET:=Color("785681")
const TERRA:=Color("ab5e43")
const ROOFS:=[Color("b27445"),Color("a96049"),Color("617285"),Color("89915a"),Color("78667a"),Color("bc8b57"),Color("a67357")]
const PLASTERS:=[Color("e5cc9b"),Color("e9dfc8"),Color("d8cabb"),Color("d1d0c3"),Color("dfc3ab"),Color("eddbc2"),Color("d6cec8")]
var parcels:=0
var _b:Variant
var _plots:Array[Array]=[]

func build_neighborhoods(b:Variant)->void:
	_b=b
	# Curved rows framing the stepped axis, not uniform straight duplicates.
	# (x span, mean z, amount, angle and depth) are set block by block.
	var rows: Array[Vector4]=[
		Vector4(-112,159,4,24),Vector4(21,159,9,21),
		Vector4(-111,118,5,17),Vector4(22,125,3,17),Vector4(175,141,4,18),
		Vector4(-110,90,5,17),Vector4(29,95,3,14),
		Vector4(-111,63,4,20),Vector4(-105,32,4,18),
		Vector4(-112,4,5,17),Vector4(25,24,3,16),
		Vector4(-110,-21,4,19),Vector4(23,-24,4,16),
		Vector4(-120,-66,5,19),Vector4(24,-66,5,17),Vector4(170,-61,4,17),
		Vector4(-195,-95,5,17),Vector4(-107,-101,5,18),Vector4(25,-99,5,18),Vector4(169,-95,4,17),
		Vector4(-238,-139,6,18),Vector4(145,-135,5,18),
		Vector4(-249,-185,5,20),Vector4(142,-182,5,21),
		Vector4(-246,-225,5,20),Vector4(143,-223,5,20),
		Vector4(-227,-262,4,22),Vector4(146,-261,4,21)]
	for ix in rows.size():
		var row:=rows[ix]
		for j in int(row.z):
			var k:=ix*17+j*37
			var x:=row.x+j*row.w+sin(k*1.7)*1.75
			var z:=row.y+6.5*cos(x*.015+ix*.25)+sin(k*1.21)*2.45
			if (absf(x)<16.) or (x>67. and x<210. and z>=-116. and z<=120.) or (x< -107. and z> -101. and z<151.):continue
			var size:=row.w*(.74+.092*sin(k*.37)+.06*cos(k*1.72))
			var depth:=13.+float(k%8)*.71
			var angle:=cos(x*.031+ix*.49)*.18+(PI if (ix%3==1) else 0.)
			_home(x,z,size,depth,k,angle)
		if ix%6==5 or ix==rows.size()-1:
			b._flush("RobettaNeighborhood%02d"%ix,630.)
	_side_quarters()
	b._flush("RobettaTerraceQuarters",765.)
	# Local visual anchors at the changing intersections.
	for a:Vector3 in [Vector3(-41,109,.8),Vector3(52,45,-.1),Vector3(-70,-58,.28),Vector3(71,-120,.02),Vector3(-42,-130,-.1),Vector3(56,183,.3)]:
		_cupola(b._ground(a.x,a.y),4.2,15.,VIOLET.lightened(a.z*.067))
	b._flush("RobettaCupolas",940.)

func _plot(at:Vector2,axis:Vector3,w:float,d:float)->bool:
	var a:=Vector2(axis.x,axis.z)
	var b:=a.orthogonal()
	var size:=Vector2(w,d)*.50+Vector2.ONE*.33
	for row:Array in _plots:
		var previous:Vector2=row[0]
		var v:=at-previous
		if v.length_squared()>1140.:continue
		var c:Vector2=row[1]
		var e:=c.orthogonal()
		var half:Vector2=row[2]
		var apart:=false
		for f:Vector2 in [a,b,c,e]:
			var own:=size.x*absf(a.dot(f))+size.y*absf(b.dot(f))
			var other:=half.x*absf(c.dot(f))+half.y*absf(e.dot(f))
			if absf(v.dot(f))>own+other:
				apart=true
				break
		if not apart:return false
	_plots.append([at,a,size])
	return true

func _side_quarters()->void:
	# Hand-grouped outer courts behind the main rows bring the older town
	# all the way out to its ramparts, without another rectangular grid.
	var b:Variant=_b
	var groups:Array[Vector4]=[
		Vector4(95,198,7,17),Vector4(20,205,3,17),Vector4(-94,206,4,17),Vector4(-95,177,4,17),
		Vector4(202,130,5,16),Vector4(215,89,4,17),Vector4(225,46,5,16),Vector4(223,2,4,17),
		Vector4(218,-44,4,19),Vector4(213,-109,4,18),Vector4(-232,-145,5,19),
		Vector4(-232,-161,5,20),Vector4(-239,-212,5,20),Vector4(-224,-237,4,20),
		Vector4(143,-161,5,18)]
	for i in groups.size():
		var row:=groups[i]
		for j in int(row.z):
			var turn:=i in [4,5,6,7,8,9]
			var k:=i*31+j*13+17
			var u:=float(j-(int(row.z)-1)*.5)
			var x:=row.x+(7.*sin(u*.78)+((j%2)*13. if i in [6,7] else 0.)) if turn else row.x+j*row.w
			var z:=row.y+u*14.1 if turn else row.y+4.5*cos(j*.62+i*.74)
			if x>246. or (x> -256. and x< -162. and z< -176.) or (absf(x)>214. and z< -116.):continue
			if turn and i in [5,6,7,8] and j%2==1:continue
			if z>225. or z< -270. or (x> -121. and x<15. and z< -145.):continue
			var w:=11.5+sin(k*.092)*3.2
			var d:=11.2+cos(k*.118)*2.3
			var r:=X.rotated(Y,(PI*.46 if turn else 0.)+sin(k*.033)*.24)
			if turn:x=maxf(x,221.5)
			if not _plot(Vector2(x,z),r,w,d):continue
			var q:Vector3=b._ground(x,z)
			var f:=r.cross(Y)
			var yr:=q.y-1.2
			for a:float in [-.53,.53]:
				for c:float in [-.53,.53]:
					var pt:=q+r*w*a+f*d*c
					var gn:Vector3=b._ground(pt.x,pt.z)
					yr=minf(yr,gn.y-.39)
			var base:=Vector3(x,yr,z)
			var h:=7.4+float(k%4)*1.58
			var t:Color=PLASTERS[k%PLASTERS.size()]
			var roof:Color=ROOFS[(k+2)%ROOFS.size()]
			b._box(base+Y*(q.y-base.y)*.50,w+.12,q.y-base.y,d+.15,WALL,STONE,r)
			b._gable(q-Y*.02,r,w,h,d,3.+float(k%3)*.55,t,roof)
			b._solid(base,w*.50,d*.50,h+q.y-yr,false,r)
			b._solid(q+Y*h,w*.40,d*.41,2.95+float(k%3)*.43,false,r)
			for side:float in [-1.,1.]:
				var front:=q+f*side*d*.504
				for l in (3 if h>10.5 else 2):
					for j2 in 3:
						var at:=front+r*(j2-1)*w*.256+Y*(.92+l*2.81)
						b._window(at,r*side,.94,1.51,TRIM.lightened(.12))
				b._box(front+Y*3.41,w+.11,.18,.27,TRIM,0,r)
				b._box(front+Y*.29,w+.05,.28,.28,LIME,STONE,r)
				if side>0. and k%2==1:
					_dormer(front-f*.99+Y*h,r,roof,t)
			parcels+=1

func _home(x:float,z:float,w:float,d:float,k:int,angle:float)->void:
	var b:Variant=_b
	var r:=X.rotated(Y,angle)
	if not _plot(Vector2(x,z),r,w,d):return
	var f:=r.cross(Y)
	var p:Vector3=b._ground(x,z)
	var h:=7.8+float(k%3)*3.57+float(k%5)*.49
	var roof:Color=ROOFS[k%ROOFS.size()]
	var ivy:Color=PLASTERS[(k+int(z+320.))%PLASTERS.size()]
	var form:=k%5
	var base:=p.y-1.05
	for aa:float in [-.5,.5]:
		for bb:float in [-.5,.5]:
			var q:=p+r*aa*w+f*bb*d
			var below:Vector3=b._ground(q.x,q.z)
			base=minf(base,below.y-.48)
	var bottom:=Vector3(x,base,z)
	b._box(bottom+Y*(p.y-base+.46)*.5,w+.24,p.y-base+.46,d+.21,WALL,STONE,r)
	var v:=p+Y*.17
	if form in [0,3]:
		_mansard(v,r,w,h,d,roof,ivy)
	else:
		b._gable(v,r,w,h,d,3.+float(k%4)*.60,ivy,roof)
	b._solid(bottom,w*.5,d*.5,p.y-base+h+.24,false,r)
	b._solid(p+Y*h,w*.45,d*.47,3.2+(k%4)*.51,false,r)
	for side:float in [-1.,1.]:
		var face:=v+f*side*(d*.5+.04)
		var u:=r*side
		var slots:=4 if w>14.1 else 3
		for floor_n in (2+k%3):
			var ty:=.83+floor_n*3.25
			b._box(face+Y*(ty-.24),w+.12,.20,.48,TRIM.lightened(.08*(k%3)),STONE,r)
			for j in slots:
				var q:=face+Y*ty+u*(j-(slots-1)*.5)*w/(slots+.24)
				_window(q,u,1.04+float(k%3)*.185,1.64+float(k%2)*.20,form in [1,3] and floor_n>0,ivy)
		b._box(face+Y*(h-.08),w+.45,.26,.68,LIME,STONE,r)
		if side>0. or k%4==0:
			var door:=face+u*(.06*w if k%2==0 else -.22*w)
			b._box(door+Y*1.03,1.73,2.16,.26,TRIM,STONE,r)
			b._box(door+Y*1.03+f*side*.149,1.43,2.02,.06,DARK,WOOD,r)
			b._box(door+Y*.17+f*side*.39,1.84,.26,.87,LIME,STONE,r)
			for j in 3:
				b._box(door+u*(j-1)*.38+Y*1.03+f*side*.183,.032,1.97,.02,LIME,0,r)
		if k%3==0 or (form==0 and side>0.):
			for j in (2 if w<13.8 else 3):
				var q:=v+Y*(h+.29)+u*(j-(.5 if w<13.8 else 1.))*w*.235+f*side*d*.37
				_dormer(q,u,roof,ivy)
	# Gable-end windows and moldings break up walls when orbiting roofs.
	if k%3!=1:
		for side:float in [-1.,1.]:
			for j in 2:
				var q:=v+r*side*(w*.5+.045)+f*(j-.5)*d*.44+Y*3.65
				_window(q,f*-side,1.24,1.85,k%2==0,ivy)
	var ch:=v+r*w*.35+Y*(h+1.45)+f*(d*.07*sin(k))
	b._box(ch,.98,2.57,1.07,ivy.darkened(.15),STONE,r)
	b._box(ch+Y*1.33,1.28,.21,1.36,TRIM,STONE,r)
	if k%6==0:
		b._box(ch+Y*1.61,.62,.39,.67,TERRA,TILE,r)
	parcels+=1

func _window(p:Vector3,r:Vector3,w:float,h:float,arch:bool,flank:Color)->void:
	var b:Variant=_b
	var f:=r.cross(Y)
	b._box(p+Y*h*.45,w+.25,h*.91,.19,TRIM,STONE,r)
	if arch:
		b._pole(p+Y*(h*.80),p+Y*(h*.80)+f*.10,w*.54,w*.54,TRIM,12,STONE)
		b._pole(p+Y*(h*.82)+f*.11,p+Y*(h*.82)+f*.135,w*.38,w*.38,Color("61768d"),12,0)
	b._panel(p+f*.127+Y*.125,r,w*.82,h*.74,Color("8395aa"),GLASS)
	b._box(p+f*.162+Y*(h*.46),.062,h*.76,.072,LIME,0,r)
	b._box(p+f*.169+Y*(h*.48),w*.81,.055,.071,LIME,0,r)
	b._box(p+f*.09-Y*.036,w+.42,.15,.38,flank.lightened(.10),STONE,r)
	if not arch:
		b._box(p+Y*h,w+.34,.11,.24,LIME,STONE,r)
		for sign_n:float in [-1.,1.]:
			b._box(p+r*sign_n*(w*.66)+Y*(h*.49)+f*.103,w*.29,h*.86,.064,TRIM.lightened(.055),WOOD,r)

func _mansard(p:Vector3,r:Vector3,w:float,h:float,d:float,roof:Color,wall:Color)->void:
	var b:Variant=_b
	var f:=r.cross(Y)
	b._box(p+Y*(h-.18)*.5,w,h+.12,d,wall,PLASTER,r)
	var mid:=p+Y*h
	var low:=[r*(-w*.52)-f*d*.52,r*w*.52-f*d*.52,r*w*.52+f*d*.52,-r*w*.52+f*d*.52]
	var step:=[r*(-w*.37)-f*d*.35,r*w*.37-f*d*.35,r*w*.37+f*d*.35,-r*w*.37+f*d*.35]
	var ridge:=[r*(-w*.28)-f*d*.10,r*w*.28-f*d*.10,r*w*.28+f*d*.10,-r*w*.28+f*d*.10]
	for j in 4:
		var k:=(j+1)%4
		b._q(mid+low[j],mid+low[k],mid+step[k]+Y*2.77,mid+step[j]+Y*2.77,roof,TILE)
		b._q(mid+step[j]+Y*2.77,mid+step[k]+Y*2.77,mid+ridge[k]+Y*3.64,mid+ridge[j]+Y*3.64,roof.lightened(.07),TILE)
	b._q(mid+ridge[0]+Y*3.64,mid+ridge[1]+Y*3.64,mid+ridge[2]+Y*3.64,mid+ridge[3]+Y*3.64,roof,TILE)
	b._bar(mid-r*w*.29+Y*3.65,mid+r*w*.29+Y*3.65,.20,TRIM)

func _dormer(p:Vector3,r:Vector3,tile:Color,ivory:Color)->void:
	var b:Variant=_b
	var f:=r.cross(Y)
	var q:=p-f*.77
	b._gable(q,r,1.91,1.67,1.53,.62,ivory,tile.darkened(.15))
	_window(p,r,.93,1.35,true,ivory)

func _cupola(p:Vector3,r:float,h:float,tone:Color)->void:
	var b:Variant=_b
	b._pole(p-Y*2.2,p+Y*h,r,r*.86,LIME,8,PLASTER)
	b._solid(p-Y*2.25,r*.94,r*.94,h+2.21,true)
	b._pole(p+Y*(h-.43),p+Y*(h+.07),r*.92,r*.96,TRIM,8,STONE)
	for j in 8:
		var a:=TAU*(j+.5)/8.
		var radial:=Vector3(sin(a),0,cos(a))
		_window(p+Y*(h-4.1)+radial*r*.817,radial.cross(Y)*-1.,r*.45,2.92,true,LIME)
	var q:=p+Y*h
	for j in 9:
		var a:=float(j)/9.
		var s:=float(j+1)/9.
		b._pole(q+Y*a*r*1.27,q+Y*s*r*1.27,r*.90*cos(a*PI*.48),r*.90*cos(s*PI*.48),tone,12,TILE,j==8)
	for j in 8:
		var radial:=Vector3(sin(TAU*j/8.),0,cos(TAU*j/8.))
		for i in 7:
			var a:=float(i)/7.
			var c:=float(i+1)/7.
			b._bar(q+Y*a*r*1.27+radial*r*.91*cos(a*PI*.48),q+Y*c*r*1.27+radial*r*.91*cos(c*PI*.48),.10,TRIM)
	b._pole(q+Y*r*1.20,q+Y*r*1.53,.24,.068,GOLD,8,GLOW)
	b._pole(q+Y*r*1.51,q+Y*r*1.60,.14,.095,GOLD,8,GLOW)
