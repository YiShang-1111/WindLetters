extends RefCounted
## Original South Arrivals. Reads existing terrain and writes into the city's
## spatial mesh and AABB batches. The rest of the city keeps its old geometry.
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const STUCCO:=1
const STONE:=2
const WINDOW:=4
const PAVING:=6
const GLOW:=7
const LIGHT:=Color("f0dfc3")
const SAND:=Color("d9c4a6")
const STONE_C:=Color("a48f7b")
const INK:=Color("414953")
const WOOD:=Color("715045")
const BRASS:=Color("b69252")
const BLUE:=Color("496b82")
const COPPER:=Color("a46a58")
const GREEN:=Color("647767")
const WARM:=Color("f1c383")
const DESK:=Vector2(19.65,24.)

func arrival(c:Variant)->void:
	# Keep the middle open at all heights. The tallest shapes frame rather
	# than block the original old-town gate behind them.
	for s:float in [-1.,1.]:
		var x:=s*7.23
		var p:Vector3=c._at(x,39.7)
		c._round(p-Y*.40,1.68,1.51,1.33,STONE_C,STONE,12)
		c._round(p+Y*.93,1.41,1.28,7.52,LIGHT,STONE,12)
		c._round(p+Y*7.81,1.63,1.62,.43,SAND,STONE,12)
		c._round(p+Y*8.25,1.6,1.61,.44,BLUE,0,12)
		c._round(p+Y*8.7,1.91,.17,3.25,BLUE,3,12)
		c._round(p+Y*11.9,.095,.095,.92,BRASS,0,8)
		c._solid(p-Y*.4,3.17,9.05,3.17)
		c._solid(p+Y*8.64,2.43,2.9,2.43)
		for f:float in [-1.,1.]:
			var t:=p+Z*f*1.37
			c._panel(t+Y*5.1,X*f,.55,1.24,INK,WINDOW)
			c._banner(t+Y*2.05,X*f,1.11,2.21,BLUE)
			c._lantern(t+Y*1.46,X*f)
		for j in 3:
			var q:Vector3=c._at(x+s*(2.05+1.3*j),40.37-.19*j)
			c._box(q-Y*.16,1.44,.95,1.12,STONE_C,STONE)
			c._box(q+Y*.78,1.51,.26,1.29,SAND,STONE)
			c._solid(q-Y*.15,1.42,1.11,1.12)
	c.city_counts.landmarks+=1
	_court(c)
	_notice_board(c)

func _court(c:Variant)->void:
	# Flush with the walking surface, laid as paving rather than a sprite.
	var xz:=Vector2(0.,24.)
	for i in 40:
		var t:=TAU*float(i)/40.
		var u:=TAU*float(i+1)/40.
		var a:=Vector2(cos(t),sin(t))
		var b:=Vector2(cos(u),sin(u))
		_strip(c,xz+a*4.86,xz+b*4.86,xz+b*5.02,xz+a*5.02,BLUE)
		_strip(c,xz+a*4.21,xz+b*4.21,xz+b*4.31,xz+a*4.31,BRASS)
	for i in 4:
		var along:=Vector2(cos(i*PI*.5),sin(i*PI*.5))
		var across:=Vector2(-along.y,along.x)
		_strip(c,xz+along*3.58,xz+across*.34+along*.27,xz-along*.30,xz-across*.34+along*.27,BLUE)
	for j in 9:
		var z:=33.9+float(j)*1.62
		_strip(c,Vector2(-.22,z-.25),Vector2(.22,z-.25),Vector2(.22,z+.22),Vector2(-.22,z+.22),BRASS)
	for j in 5:
		var x:=5.45+float(j)*1.22
		_strip(c,Vector2(x-.21,23.76),Vector2(x+.21,23.76),Vector2(x+.21,24.24),Vector2(x-.21,24.24),BRASS)

func _strip(c:Variant,a:Vector2,b:Vector2,d:Vector2,e:Vector2,tint:Color)->void:
	var aa:Vector3=c._at(a.x,a.y)
	var bb:Vector3=c._at(b.x,b.y)
	var dd:Vector3=c._at(d.x,d.y)
	var ee:Vector3=c._at(e.x,e.y)
	c._quad(aa+Y*.079,bb+Y*.079,dd+Y*.079,ee+Y*.079,tint,PAVING)

func _notice_board(c:Variant)->void:
	var p:Vector3=c._at(-5.85,32.2)
	for s:float in [-1.,1.]:
		c._box(p+X*s*.74,.14,2.08,.17,WOOD)
	c._box(p+Y*1.19,1.78,.82,.18,WOOD)
	c._panel(p+Y*1.26+Z*.103,X,1.46,.62,LIGHT,0)
	for i in 4:
		c._panel(p+Y*(1.37+.105*i)+Z*.106,X,1.09-float(i%2)*.24,.029,INK,0)
	c._roof(p+Y*2.04,X,2.0,.69,.28,BLUE,.49)
	c._solid(p,1.68,2.07,.36)

func inn(c:Variant)->void:
	var o:Vector3=c._at(17.0,24.0)
	var front:=o-X*5.27
	var top:=3.85
	var w:=10.8
	var d:=10.54
	var pitch:=3.12
	var plaster:=Color("ecdbbf")
	# A complete lightweight interior, not a solid backing box. The inn
	# floor is a rendered surface with no collision across the threshold.
	_strip(c,Vector2(11.58,18.57),Vector2(22.43,18.57),Vector2(22.43,29.43),Vector2(11.58,29.43),Color("8b7562"))
	for j in 12:
		var z:=18.9+float(j)*.85
		_strip(c,Vector2(11.98,z),Vector2(22.03,z),Vector2(22.03,z+.035),Vector2(11.98,z+.035),Color("726153"))
	for side:float in [-1.,1.]:
		var edge:=o+Z*side*(w*.5-.14)
		_wall(c,edge,X,d,top,.3,plaster)
		var wing:=front+Z*side*3.46
		# Framed jambs and shop bay sill. No solid in |z−24| < 1.52.
		_wall(c,wing+Z*side*1.77,Z,.38,top,.36,STONE_C)
		_wall(c,wing-Z*side*1.74,Z,.39,top,.38,STONE_C)
		_wall(c,wing,Z,3.12,1.09,.31,plaster)
		_wall(c,wing+Y*2.81,Z,3.12,1.04,.31,plaster)
		c._panel(wing+Y*1.22-X*.19,Z,2.99,1.44,Color("b59263"),WINDOW)
		c._slab(wing+Y*1.09,Z,3.38,.18,.52,SAND)
		for sep:float in [-.98,0.,.98]:
			c._slab(wing+Z*sep+Y*1.18,Z,.069,1.56,.39,WOOD)
		c._slab(wing+Y*2.15,Z,3.09,.054,.43,WOOD)
		c._lantern(front+Z*side*1.98+Y*2.00,Z)
	var back:=o+X*(d*.5-.13)
	_wall(c,back,Z,w,top,.28,plaster)
	_wall(c,front+Y*3.13,Z,3.29,.72,.39,STONE_C)
	c._slab(front+Y*.01,Z,3.17,.055,.57,SAND,PAVING)
	for k:float in [-1.52,1.52]:
		c._slab(front+Z*k-X*.10,Z,.19,3.18,.46,WOOD)
	c._slab(front+Y*3.10-X*.11,Z,3.14,.17,.46,WOOD)
	var storey:=o+Y*top
	c._box(storey-Y*.07,d+.12,.29,w+.18,WOOD)
	c._local_solid(storey-Y*.07,Z,w,1.9,d)
	for i in 2:
		var p:=storey+Y*float(i)*pitch
		_upper(c,p-X*d*.5,Z,w,pitch,plaster)
		_upper(c,p+X*d*.5,-Z,w,pitch,SAND)
		_upper(c,p-Z*w*.5,-X,d,pitch,plaster)
		_upper(c,p+Z*w*.5,X,d,pitch,SAND)
		c._slab(p,Z,w+.32,.15,d+.26,WOOD)
		c._local_solid(p+Y*.15,Z,w,pitch-.15,d)
	var summit:=storey+Y*(2.*pitch)
	c._roof(summit,Z,w+.16,d+.24,3.68,COPPER,1.26)
	c._local_solid(summit,Z,w*.78,2.98,d*.70)
	c._box(summit+X*2.78+Z*3.03,1.04,3.18,1.12,STONE_C,STONE)
	# Working inn sign hung perpendicular to its facade.
	c._beam(front+Y*3.44+Z*2.48,front+Y*3.4+Z*2.48-X*1.48,.089,INK)
	c._beam(front+Y*2.59+Z*2.48,front+Y*3.44+Z*2.48-X*1.34,.052,INK)
	var sign:=front+Y*2.40-X*1.16+Z*2.48
	c._slab(sign,X,1.38,.85,.125,BLUE)
	for side:float in [-1.,1.]:
		var face:=sign+Z*side*.081+Y*.62
		c._beam(face-X*.40-Y*.31,face+X*.39,.056,BRASS)
		c._beam(face-X*.20-Y*.19,face-X*.53-Y*.33,.10,WARM)
	c._slab(front-X*.59+Y*3.10,Z,4.19,.095,1.28,GREEN,0)
	_room(c,o)
	c.city_counts.buildings+=1
	c.city_counts.landmarks+=1

func _wall(c:Variant,p:Vector3,u:Vector3,w:float,h:float,d:float,col:Color)->void:
	c._slab(p,u,w,h,d,col,STUCCO)
	c._local_solid(p,u,w,h,d)

func _upper(c:Variant,p:Vector3,u:Vector3,w:float,h:float,col:Color)->void:
	var n:=u.cross(Y)
	c._slab(p-n*.08,u,w,h,.18,col,STUCCO)
	c._slab(p+Y*(h-.14)+n*.07,u,w+.07,.16,.13,WOOD)
	for j in 3:
		var cell:=p+u*w*(float(j)-1.)*.285+n*.033+Y*.65
		c._slab(cell-Y*.17,u,1.62,.15,.39,SAND)
		c._slab(cell,u,1.38,1.77,.13,WOOD)
		c._panel(cell+Y*.095+n*.084,u,1.17,1.54,Color("536575"),WINDOW)
		c._slab(cell+Y*.09,u,.073,1.55,.20,WOOD)
		c._slab(cell+Y*.90,u,1.28,.070,.21,WOOD)
		c.city_counts.windows+=1

func _room(c:Variant,o:Vector3)->void:
	# Counter, open shelving and two boots-and-brooms benches leave a
	# 3.1 m cross-aisle through the centre of the small lobby.
	var desk:=o+X*2.65
	c._box(desk,.88,1.12,3.52,WOOD)
	c._box(desk+Y*1.11,1.14,.13,3.73,BRASS)
	c._solid(desk,.88,1.21,3.52)
	c._box(desk+Y*1.25+Z*.74,.42,.09,.55,LIGHT)
	for i in 4:
		var book:=o+Vector3(4.33,1.48,-2.7+.26*i)
		c._box(book,.33,.31,.19,[COPPER,BLUE,GREEN,SAND][i])
	for y:float in [.99,1.44,1.97]:
		c._box(o+Vector3(4.5,y,-1.61),.69,.084,2.74,WOOD)
	for side:float in [-1.,1.]:
		var p:=o+Vector3(-2.05,0.,side*3.74)
		c._box(p+Y*.41,2.20,.19,.61,WOOD)
		for s:float in [-1.,1.]:
			c._box(p+X*.83*s,.14,.44,.41,WOOD)
		c._solid(p,2.21,.63,.65)
		c._lantern(o+Vector3(2.,2.06,side*4.93),-X*side)
	c._slab(o+Vector3(.42,.076,0),Z,1.93,.011,5.2,Color("83636d"),0)
	# Small ceiling beams and two warm, shadow-free glass lamps leave
	# the back room legible without paying for distant local lights.
	for z:float in [-3.94,-1.35,1.35,3.94]:
		c._box(o+Vector3(0.,3.55,z),10.16,.20,.18,WOOD)
	for slot:float in [-2.12,2.12]:
		var base:=o+Vector3(2.74,0.,slot)
		c._beam(base+Y*3.65,base+Y*2.75,.061,INK)
		c._box(base+Y*2.55,.24,.22,.24,BRASS)
		c._box(base+Y*2.31,.29,.28,.29,WARM,GLOW)
		c._round(base+Y*2.25,.18,.22,.075,INK,0,8)
	var glow:=OmniLight3D.new()
	glow.name="South inn amber lamp"
	glow.position=o+Vector3(1.37,2.78,0.)
	glow.light_color=Color("ffc879")
	glow.light_energy=.73
	glow.omni_range=7.8
	glow.omni_attenuation=1.70
	glow.distance_fade_enabled=true
	glow.distance_fade_begin=13.0
	glow.distance_fade_length=13.0
	glow.shadow_enabled=false
	c.add_child(glow)
