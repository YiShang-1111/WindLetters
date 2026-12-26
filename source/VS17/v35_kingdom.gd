extends RefCounted
## An original travel vignette: a dark, damaged village under an intact,
## lit royal keep. Both scenery and collision use the old batched renderer.
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const CORE:=Vector2(410.,-555.)
const STONE:=1
const TIMBER:=4
const GILT:=8
const SHINGLE:=3
const CLOTH:=9
const COLD:=Color("777985")
const EDGE:=Color("9e9ba3")
const ASH:=Color("676575")
const MORTAR:=Color("8c8892")
const ROOF:=Color("3e485d")
const DUSK:=Color("484251")
const DARK:=Color("31323f")
const OAK:=Color("634637")
const OLD_RUST:=Color("926f64")
const WARM:=Color("ffd58d")
const INK:=Color("513f46")
const GOLD:=Color("bc9658")
var rng:=RandomNumberGenerator.new()

func build(b:Variant)->void:
	rng.seed=249051
	b._begin(CORE)
	_street(b)
	_wall_breach(b)
	for loc:Vector4 in [
		Vector4(-10.2,40,8.0,8.8),Vector4(11.3,37.8,10.3,10.4),
		Vector4(-16.0,25.8,13.4,9.7),Vector4(13.4,20.3,9.8,11.5),
		Vector4(-10.8,9.1,9.8,8.1),Vector4(16.1,3.3,11.9,11.5),
		Vector4(-22.9,-2.3,12.6,11.8),Vector4(24.0,48.3,12.1,10.0),
		Vector4(-22.8,48.0,8.8,12.2)]:
		_ruin(b,loc)
	_well(b)
	for q:Vector3 in [Vector3(-27.8,4.9,29.6),Vector3(28.6,6.24,22.8),Vector3(-24.4,5.7,-7.8),Vector3(24.6,4.6,-13.1)]:
		_dead_tree(b,_at(b,q.x,q.z),q.y)
	_keep(b)
	b._flush("UnpeopledKingdom",610.)

func _at(b:Variant,x:float,z:float)->Vector3:
	return b._ground(x,z)

func _street(b:Variant)->void:
	# Worn fans and a negative space lead past the rubble. Stone joints are
	# geometry at the edges; the deck follows the terrain sampling below.
	for i in 47:
		var z:=68.-i*2.5
		var deep:=z-2.5
		var w:=4.15 if z> -6. else 5.02
		_ground_quad(b,-w,w,deep,z,Color("a29b94").darkened(.041*(i%4)),.035)
		for s:float in [-1.,1.]:
			var xx:=s*(w-.23)
			_ground_quad(b,xx-.18,xx+.18,deep,z,EDGE.darkened(.036*(i%3)),.081)
	for s:float in [-1.,1.]:
		_ground_quad(b,s*6.4-1.6,s*6.4+1.6,29.7,35.2,ASH,.04)
	for i in 33:
		var side:=1. if i%2==0 else -1.
		var q:=_at(b,side*rng.randf_range(5.,24.0),rng.randf_range(-5.,60.))
		var sz:=rng.randf_range(.26,1.26)
		b._box(q+Y*sz*.09,sz,rng.randf_range(.62,.96)*sz,sz*.77,ASH.lightened(float(i%3)*.06),STONE,X.rotated(Y,rng.randf()*PI))
		if sz>.94:b._solid(q,sz*.47,sz*.37,sz*.70)

func _ground_quad(b:Variant,x1:float,x2:float,z1:float,z2:float,tint:Color,h:float)->void:
	var q:=Y*h
	b._q(_at(b,x1,z2)+q,_at(b,x2,z2)+q,_at(b,x2,z1)+q,_at(b,x1,z1)+q,tint,STONE)

func _wall_breach(b:Variant)->void:
	for s:float in [-1.,1.]:
		for i in 11:
			var x:=s*(6.30+i*2.68)
			var q:=_at(b,x,46.60+sin(i*.49)*2.01)
			var h:=maxf(1.3,5.0-i*.38+sin(i*2.38)*.80)
			b._box(q+Y*(h*.5-.80),2.88,h+1.60,2.50,COLD.darkened((i%3)*.06),STONE)
			b._solid(q-Y*.72,1.45,1.28,h+1.38)
			if i%3!=1:b._box(q+Y*h,2.35,.23,2.65,EDGE.darkened(.16),STONE)
		var q:=_at(b,s*5.52,46.6)
		b._box(q+Y*2.59,2.26,6.72,2.92,COLD,STONE)
		b._box(q+Y*6.0,2.66,.39,3.17,EDGE,STONE)
		b._solid(q-Y*.64,1.12,1.49,6.80)
	var r:=_at(b,-6.7,49.7)
	b._bar(r,r+Vector3(-1.5,4.1,1.2),.245,OAK)

func _ruin(b:Variant,loc:Vector4)->void:
	var center:=_at(b,loc.x,loc.y)
	var half:=loc.z*.5
	var dep:=loc.w*.5
	var coat:=COLD.lerp(OLD_RUST,rng.randf_range(.04,.53))
	var left:float=-1. if loc.x>0. else 1.
	for side:float in [-1.,1.]:
		for j in 5:
			var q:=_at(b,loc.x+side*half,loc.y+dep*(float(j)/2.-1.))
			var broken:=rng.randf_range(1.0,4.5)*(1.0 if side==left else .63)
			if j==2 and side==left:continue
			b._box(q+Y*(broken*.5-.37),.47,broken+1.05,loc.w*.24,coat,STONE)
			b._solid(q-Y*.72,.23,loc.w*.12,broken+.91)
		for k in 5:
			var q:=_at(b,loc.x+half*(float(k)/2.-1.),loc.y+side*dep)
			if (k==2 and side>0.) or (k==3 and side<0. and loc.x<0.):continue
			var h:=rng.randf_range(1.0,4.3)
			b._box(q+Y*(h*.5-.34),loc.z*.23,h+1.03,.56,coat.darkened(float(k%3)*.10),STONE)
			b._solid(q-Y*.7,loc.z*.117,.30,h+.91)
			if k%2==0:b._box(q+Y*(h+.22),loc.z*.16,.30,.41,EDGE.darkened(.12),STONE)
	if loc.z>9.:
		var pier:=_at(b,loc.x+left*half*.63,loc.y+dep*.52)
		b._box(pier+Y*2.48,1.16,6.13,1.12,ASH,STONE)
		b._solid(pier-Y*.57,.58,.56,6.18)
		var high:=pier+Y*rng.randf_range(3.13,4.40)
		b._bar(high,center+Vector3(-left*half*.67,.69,-dep*.60),.26,OAK)
		b._bar(high+Z*.92,center+Vector3(-left*half*.54,1.0,-dep*.11),.22,OAK)
	for _i in 6:
		var q:=_at(b,loc.x+rng.randf_range(-half,half),loc.y+rng.randf_range(-dep,dep))
		var sz:=rng.randf_range(.18,.98)
		b._box(q+Y*sz*.16,sz,sz*.65,sz*.77,coat.darkened(.11),STONE,X.rotated(Y,rng.randf()*TAU))

func _dead_tree(b:Variant,a:Vector3,h:float)->void:
	var bark:=Color("666269")
	var b1:=a+Vector3(h*.104,h*.50,-h*.041)
	var b2:=a+Vector3(h*.175,h*.9,-h*.128)
	b._pole(a-Y*.3,b1,h*.064,h*.043,bark,7,TIMBER)
	b._pole(b1,b2,h*.043,h*.024,bark,7,TIMBER)
	for i in 6:
		var w:=X.rotated(Y,TAU*i/6.+.28)
		var p:=b1.lerp(b2,.13+.13*i)
		var q:=p+w*(h*(.33-.023*i))+Y*(h*.19)
		b._pole(p,q,h*.031,h*.014,bark.darkened(.08),6,TIMBER)
		b._pole(q,q+w*h*.12+Y*h*.17,h*.014,.011,bark,5,TIMBER)
		b._pole(q,q+w.rotated(Y,.92)*h*.13+Y*h*.11,h*.012,.010,bark,5,TIMBER)
	b._solid(a,h*.066,h*.066,h*.80,true)

func _well(b:Variant)->void:
	var q:=_at(b,6.62,31.0)
	b._pole(q-Y*.42,q+Y*.89,1.18,1.13,COLD,12,STONE,false)
	b._pole(q+Y*.82,q+Y*.99,1.23,1.20,EDGE,12,STONE,false)
	b._pole(q+Y*.15,q+Y*.17,1.05,1.05,DARK,12,0)
	b._solid(q-Y*.34,1.15,1.15,1.32,true)
	b._bar(q-X*.86+Y*.94,q-X*.86+Y*2.13,.121,OAK)
	b._bar(q+X*.86+Y*.94,q+X*.86+Y*1.52,.121,OAK)
	b._bar(q-X*.86+Y*2.12,q+X*.59+Y*1.48,.135,OAK)
	var r:=_at(b,5.43,32.73)
	b._box(r+Y*.21,.86,.57,.45,OAK,TIMBER)
	b._box(r+Y*.525,.48,.035,.34,Color("ded0b6"),0)

func _keep(b:Variant)->void:
	var foot:=_at(b,0.,-20.)
	var yy:=foot.y
	# Walkable lower hall with real exterior walls. Upper wings and spires
	# are visible blocks, not entries promised by painted doors.
	var front:=Vector3(0.,yy,-19.)
	var back:=Vector3(0.,yy,-45.3)
	for s:float in [-1.,1.]:
		_shell(b,front+X*s*8.61,10.77,7.0,1.62,EDGE)
		_shell(b,Vector3(s*13.56,yy-.82,-31.87),1.48,8.55,26.9,COLD)
	_shell(b,back-Y*1.75,27.35,9.63,1.55,COLD)
	b._arch(front-X*3.6,front+X*3.6,6.80,1.62,EDGE,22)
	b._box(front+Y*6.97,27.85,.40,2.24,ASH,STONE)
	for i in 16:
		var x:=float(i-7.5)*.405
		var arc:=3.02+2.84*sqrt(maxf(0.,1.-pow((absf(x)+.202)/3.22,2.)))
		b._solid(front+Vector3(x,arc,0.),.207,.89,7.25-arc)
	for s:float in [-1.,1.]:
		b._box(front+X*s*3.23+Y*1.56, .42,4.01,2.16,COLD,STONE)
		b._solid(front+X*s*3.23-Y*.45,.21,1.07,4.17)
		var p:=front+X*s*6.23+Z*.89
		b._lancet(p+Y*1.61,X,1.87,3.89,Color("b39071"))
		b._lancet(p+Y*1.61+Z*.12,X,1.34,3.45,WARM*.83)
		b._bar(p+Y*1.64+Z*.188,p+Y*4.67+Z*.188,.081,INK)
		b._box(p+Y*1.54,2.3,.17,.61,EDGE,STONE)
		b._box(p+Y*2.88+Z*.22,1.72,.115,.15,INK)
		var porch:=front+X*s*2.34+Y*1.97+Z*1.11
		_lamp(b,porch)
	_tower(b,-12.35,-20.48,4.82,27.08,17.6)
	_tower(b,12.35,-20.48,4.82,24.65,15.8)
	_tower(b,-12.39,-43.4,3.97,22.04,13.26)
	_tower(b,12.24,-43.4,4.16,22.93,14.07)
	# Tall nave with a gable facing town, raised stone splines and dark slate.
	var top:=Vector3(0.,yy+7.36,-32.1)
	b._gable(top,X,25.9,10.18,25.60,11.45,COLD,ROOF)
	b._solid(top,12.93,12.80,10.36)
	b._solid(top+Y*10.0,8.12,10.75,6.64)
	for s:float in [-1.,1.]:
		var g:=top+X*s*12.83
		for k in 5:
			var zz:=Z*(k-2)*4.69
			var f:=g+zz+X*s*.14
			b._lancet(f+Y*3.65,Z*s,1.37,4.36,Color("606270"))
			b._box(f+Y*4.32,.50,8.57,.36,MORTAR,STONE,Z*s)
		var support:=front+X*s*10.84+Z*2.09
		b._box(support+Y*3.29,.93,6.94,2.45,MORTAR,STONE)
		b._solid(support-Y*.82,.49,1.20,7.54)
	for k in 3:
		var p:=Vector3((k-1)*5.82,yy+9.1,-19.23)
		b._lancet(p+Z*.07,X,1.76,6.2,Color("645964") if k!=1 else Color("d9ac72"))
	b._rosette(Vector3(0.,yy+20.86,-19.25),X,2.8)
	b._box(Vector3(0.,yy+16.94,-18.96),24.44,.43,.78,ASH,STONE)
	b._bar(Vector3(0.,yy+29.09,-18.78),Vector3(0.,yy+33.72,-18.78),.16,GOLD)
	b._bar(Vector3(-.8,yy+32.10,-18.78),Vector3(.8,yy+32.10,-18.78),.114,GOLD)
	for zz in range(-43,-20,3):
		b._bar(Vector3(-12.87,yy+7.24,zz),Vector3(12.87,yy+7.24,zz),.31,OAK)
	for k in 13:
		var z:=-42.5+k*1.65
		_ground_quad(b,-8.36,8.36,z,z+1.65,Color("9a8181").darkened(float(k%3)*.035),.111)
		for s:float in [-1.,1.]:
			_ground_quad(b,s*2.31-.08,s*2.31+.08,z,z+1.65,GOLD.darkened(.34),.133)
	_hall(b)

func _shell(b:Variant,p:Vector3,w:float,h:float,d:float,paint:Color)->void:
	b._box(p+Y*(h*.5-.68),w,h+1.36,d,paint,STONE)
	b._solid(p-Y*1.37,w*.50,d*.50,h+1.37)

func _lamp(b:Variant,p:Vector3)->void:
	b._box(p,.29,.43,.25,WARM,GILT)
	b._pole(p+Y*.21,p+Y*.43,.23,.054,INK,7,0)
	b._bar(p-Y*.13,p+Vector3(0.,-.37,-.26),.074,DARK)

func _tower(b:Variant,x:float,z:float,r:float,h:float,spire:float)->void:
	var p:=_at(b,x,z)
	b._pole(p-Y*1.51,p+Y*h,r*.97,r,COLD,12,STONE)
	b._solid(p-Y*1.51,r*.96,r*.96,h+1.57,true)
	for y:float in [1.47,7.1,h*.56,h-5.36,h-.24]:
		b._pole(p+Y*y,p+Y*(y+.35),r*1.047,r*1.047,EDGE.darkened(.145),12,STONE)
	for i in 6:
		var u:=X.rotated(Y,i*TAU/6.)
		var n:=u.cross(Y)
		var q:=p+n*(r*.96)
		b._lancet(q+Y*(h-4.66),u,r*.30,3.86,Color("636472"))
		b._lancet(q+Y*(h*.43),u,r*.32,2.68,ASH.darkened(.25))
		var mark:=p+Y*(h+.16)+n*r*.917
		b._box(mark,r*.53,.65,.56,EDGE,STONE,u)
	var base:=p+Y*h
	b._pole(base,base+Y*1.46,r*1.17,r*.98,ROOF,12,SHINGLE,false)
	b._pole(base+Y*1.46,base+Y*(spire*.53),r*.98,r*.52,ROOF,12,SHINGLE,false)
	b._pole(base+Y*(spire*.53),base+Y*spire,r*.52,.105,ROOF.darkened(.055),12,SHINGLE,false)
	b._solid(base,r*.86,r*.86,spire*.57,true)
	b._solid(base+Y*(spire*.56),r*.37,r*.37,spire*.48,true)
	b._bar(base+Y*(spire-.06),base+Y*(spire+1.82),.135,GOLD)
	b._pole(base+Y*(spire+.85),base+Y*(spire+1.17),.20,.17,GOLD,8,GILT)

func _hall(b:Variant)->void:
	var table:=_at(b,0.,-32.45)
	b._box(table+Y*.93,3.33,.14,2.82,OAK,TIMBER)
	b._solid(table,1.66,1.40,1.09)
	for s:float in [-1.,1.]:
		for z:float in [-1.1,1.1]:
			b._box(table+X*s*1.41+Z*z+Y*.48,.169,.96,.191,DARK,TIMBER)
		var lamp:=table+X*s*1.15+Z*.57+Y*1.10
		b._pole(lamp,lamp+Y*.21,.14,.105,GOLD,9,GILT)
		b._pole(lamp+Y*.21,lamp+Y*.43,.081,.059,WARM,7,GILT)
	var rug:=Color("774c58")
	for k in 11:
		var z:=-41.3+float(k)*1.50
		_ground_quad(b,-1.87,1.87,z,z+1.5,rug,.149)
		for s:float in [-1.,1.]:_ground_quad(b,s*1.75-.069,s*1.75+.069,z,z+1.5,GOLD.darkened(.18),.168)
	# Left a folded letter and a fire still lit.
	b._box(table+Vector3(0.08,1.086,.43),.54,.037,.38,Color("e3ca9d"),0,X.rotated(Y,.26))
	b._box(table+Vector3(-.62,1.08,-.47),.48,.042,.38,Color("9e6066"),TIMBER)
	var p:=_at(b,0.,-43.82)
	b._box(p+Y*1.17,5.15,2.36,1.77,ASH,STONE)
	b._box(p+Z*.91+Y*1.09,3.11,1.64,.088,DARK)
	b._box(p+Y*2.39,5.52,.30,2.02,EDGE,STONE)
	b._solid(p,2.57,1.0,2.56)
	for i in 9:
		var q:=p+Vector3((i-4)*.192,.28+sin(i*2.32)*.17,.99+(i%3)*.10)
		b._clump(q,Vector3(.19,.43+(.11*(i%3)),.12),WARM.lerp(Color("cf7441"),(i%3)*.28),GILT,6)
	for s:float in [-1.,1.]:
		var q:=_at(b,s*5.46,-39.56)
		for z:float in [-36.25,-33.61,-30.95]:
			var niche:=_at(b,s*10.26,z)
			b._box(niche+Y*1.08,1.13,2.42,1.49,OAK,TIMBER)
			b._solid(niche,.58,.75,2.45)
			for k in 3:
				var v:=niche-X*s*.59+Y*(.43+float(k)*.65)
				b._box(v,.21,.078,1.42,OAK,TIMBER)
				for m in 5:
					b._box(v+Z*(float(m)-2.)*.25+Y*(.20+.025*(m%3)),.17,.32,.16,Color("686473").lerp(Color("bd9971"),(m%4)*.23),0)
		b._box(q+Y*.53,1.70,.18,.62,OAK,TIMBER)
		b._solid(q,.85,.31,.64)
		b._panel(q+Vector3(0.,1.54,-.39),X,1.39,3.7,Color("725262"),CLOTH)
		b._bar(q-X*.86+Vector3(0.,5.21,-.39),q+X*.86+Vector3(0.,5.21,-.39),.077,GOLD)
	var origin:Vector3=b._center
	_omni(b,origin+table+Vector3(0.0,2.07,1.72),Color("ffcb91"),1.45,10.2)
	_omni(b,origin+p+Vector3(0.0,1.90,1.76),Color("ffb780"),1.05,8.75)
	
func _omni(b:Variant,p:Vector3,paint:Color,strength:float,reach:float)->void:
	var light:=OmniLight3D.new()
	light.name="Kingdom · warm interior lamp"
	light.position=p
	light.light_color=paint
	light.light_energy=strength
	light.omni_range=reach
	light.omni_attenuation=1.28
	light.distance_fade_enabled=true
	light.distance_fade_begin=18.0
	light.distance_fade_length=16.0
	b.add_child(light)
