extends RefCounted
## Old-town travel workshop and short street loop. New floor lines follow the
## legacy heightfield. No colliders are placed in the main flying corridor.
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const FRONT:=X
const U:=-Z
const SHOP_X:=-12.01
const SHOP_Z:=-32.55
const FRONT_X:=-6.85
const WOOD:=Color("76523c")
const OAK:=Color("a5754d")
const CREAM:=Color("efe0c1")
const SAND:=Color("d0b79b")
const BLUE:=Color("516d7b")
const BLUE_DARK:=Color("324b60")
const JADE:=Color("57827a")
const INK:=Color("383737")
const COPPER:=Color("9b5747")
const BRASS:=Color("ba975b")
const PARCH:=Color("f1dbac")
const STRAW:=Color("b4945f")
const RUBY:=Color("996457")

func shop(c:Variant)->void:
	var p:Vector3=c._at(SHOP_X,SHOP_Z)
	var front:=p+FRONT*5.16
	var width:=11.34
	var depth:=10.32
	var top:=3.5
	var story:=3.27
	_floor(c,Vector2(-17.19,-38.12),Vector2(-6.78,-26.98),Color("a48264"))
	for k in 15:
		var z:=-37.92+k*.73
		_floor(c,Vector2(-17.03,z),Vector2(-7.03,z+.037),Color("8e735e"))
	for s:float in [-1.,1.]:
		var edge:=p+Z*s*(width*.5-.16)
		_wall(c,edge,X,depth,top,.32,CREAM)
		var window:=front+Z*(s*3.57)
		_wall(c,window+Z*(s*1.88),U,.40,top,.45,SAND)
		_wall(c,window-Z*(s*1.76),U,.41,top,.36,SAND)
		_wall(c,window,U,3.32,.98,.37,CREAM)
		_wall(c,window+Y*2.67,U,3.32,.83,.37,CREAM)
		c._slab(window+Y*.95,U,3.46,.15,.63,SAND,2)
		c._slab(window+Y*1.05-FRONT*.105,U,3.19,1.62,.12,WOOD)
		c._panel(window+Y*1.11-FRONT*.036,U,3.08,1.50,Color("706d63"),16)
		for q in [-.99,0.,.99]:
			c._slab(window+Z*q+Y*1.06,U,.064,1.61,.19,WOOD)
		c._slab(window+Y*1.91,U,3.21,.049,.21,WOOD)
		c._lantern(front+Y*1.8+Z*s*1.81,U)
	_wall(c,front+Y*2.99,U,3.05,.51,.42,CREAM)
	_wall(c,p-FRONT*(depth*.5-.18),U,width,top,.36,CREAM)
	for s:float in [-1.,1.]:
		c._slab(front+Z*s*1.58+FRONT*.16,U,.20,3.09,.38,WOOD)
	c._slab(front+Y*2.93+FRONT*.17,U,3.34,.22,.39,WOOD)
	c._slab(front+Y*.065+FRONT*.05,U,3.12,.021,.64,SAND,6)
	c._awning(front+Y*3.25+Z*3.57,U,3.01,.95,BLUE)
	_sign(c,front+Y*3.41-Z*2.42)
	for storey in 2:
		var q:=p+Y*(top+story*float(storey))
		c._local_solid(q-Y*.11,U,width,story+.11,depth)
		c._box(q-Y*.13,depth+.10,.24,width+.18,WOOD)
		_facade(c,q+FRONT*depth*.5,U,width,story,CREAM)
		_facade(c,q-FRONT*depth*.5,-U,width,story,CREAM.darkened(.05))
		_facade(c,q-Z*width*.5,-X,depth,story,CREAM)
		_facade(c,q+Z*width*.5,X,depth,story,CREAM)
	var roof:=p+Y*(top+2.*story)
	c._roof(roof,U,width+.08,depth+.12,3.72,COPPER,1.89)
	c._local_solid(roof,U,width*.81,3.01,depth*.69)
	c._box(roof+Vector3(-2.58,0.,3.),1.05,3.57,1.19,Color("b48069"),2)
	_interior(c,p)
	c.city_counts.buildings+=1
	c.city_counts.landmarks+=1

func street(c:Variant)->void:
	# Two sideline trail strips and short signs are readable on foot.
	# Center and native ring flight path remain untouched.
	for s:float in [-1.,1.]:
		var lanes:=s*3.53
		for i in 15:
			var z:=-23.5-float(i)*2.21
			_floor(c,Vector2(lanes-.046,z-.35),Vector2(lanes+.046,z+.38),BRASS if i%3==0 else Color("b6a58d"))
	var q:Vector3=c._at(6.65,-56.48)
	c._slab(q,U,.18,2.19,.21,WOOD)
	c._slab(q+Y*1.50+X*.18,U,1.05,.37,.113,BLUE_DARK)
	c._beam(q+Y*1.73-Z*.47,q+Y*1.73+Z*.50,.048,BRASS)
	c._solid(q,.28,2.21,.26)
	for s:float in [-1.,1.]:
		var t:Vector3=c._at(s*6.70,-42.07)
		# A raised tub against the frontage, not across the footway.
		c._round(t,.43,.55,.55,SAND,2,9)
		c._round(t+Y*.52,.49,.49,.09,WOOD,0,9)
		for i in 7:
			var a:=TAU*i/7.
			var leaf:=t+Vector3(cos(a)*.20,.56,sin(a)*.20)
			c._leaf(leaf,.146,.41+float(i%3)*.13,JADE.lightened(.04*i))
		c._solid(t,.9,.60,.9)

func _floor(c:Variant,a:Vector2,b:Vector2,ink:Color)->void:
	var p:Vector3=c._at(a.x,b.y)
	var q:Vector3=c._at(b.x,b.y)
	var r:Vector3=c._at(b.x,a.y)
	var s:Vector3=c._at(a.x,a.y)
	c._quad(p+Y*.098,q+Y*.098,r+Y*.098,s+Y*.098,ink,6)

func _wall(c:Variant,p:Vector3,u:Vector3,w:float,h:float,d:float,tint:Color)->void:
	c._slab(p,u,w,h,d,tint,1)
	c._local_solid(p,u,w,h,d)

func _facade(c:Variant,p:Vector3,u:Vector3,w:float,h:float,tint:Color)->void:
	var n:=u.cross(Y)
	c._slab(p-n*.045,u,w,h,.12,tint,1)
	var sill:=SAND if h>2. else CREAM
	for i in 3:
		var q:=p+u*(i-1)*w*.287+n*.043+Y*.76
		c._slab(q-Y*.16,u,1.58,.14,.42,sill)
		c._slab(q,u,1.43,1.82,.12,WOOD)
		c._panel(q+n*.082+Y*.092,u,1.22,1.63,BLUE,4)
		c._slab(q+Y*.81+n*.10,u,1.22,.046,.18,WOOD)
		c._slab(q+Y*.09+n*.10,u,.059,1.61,.19,WOOD)
		c._slab(q-Y*.08+n*.071-u*.89,u,.27,1.84,.12,JADE,11)
		c._slab(q-Y*.08+n*.071+u*.89,u,.27,1.84,.12,JADE,11)
		c.city_counts.windows+=1
	c._slab(p+n*.02+Y*(h-.11),u,w+.16,.12,.27,CREAM)

func _sign(c:Variant,p:Vector3)->void:
	var q:=p+FRONT*1.11-Y*.97
	c._beam(p,p+FRONT*1.46,.073,INK)
	c._beam(p-Y*.55,p+FRONT*1.34,.049,INK)
	c._beam(q+Y*.81-FRONT*.33,p+FRONT*.77,.033,INK)
	c._beam(q+Y*.81+FRONT*.33,p+FRONT*1.43,.033,INK)
	c._slab(q,X,1.31,.82,.12,BLUE_DARK)
	for z:float in [-1.,1.]:
		var face:=q+Z*z*.072
		c._beam(face-X*.43+Y*.70,face+X*.43+Y*.70,.041,BRASS)
		c._beam(face-X*.40+Y*.12,face+X*.40+Y*.12,.041,BRASS)
		_broom(c,face-X*.46+Y*.22,face+X*.48+Y*.62,.63)

func _broom(c:Variant,a:Vector3,b:Vector3,k:float)->void:
	var d:=a.direction_to(b)
	var o:=a+d*.55*k
	var w:=d.cross(Vector3.FORWARD).normalized()
	if w.length_squared()<.3:w=d.cross(Y).normalized()
	var h:=d.cross(w).normalized()
	c._beam(o,b,.052*k,OAK)
	for i in 7:
		var t:=TAU*i/7.
		var s:=w*cos(t)+h*sin(t)
		c._beam(a+s*.125*k,o+s*.043*k,.054*k,STRAW.lightened(float(i%3)*.065))
	c._beam(o-d*.074*k,o+d*.028*k,.103*k,RUBY)

func _interior(c:Variant,p:Vector3)->void:
	# Workshop table, tool rack, straw bundles and spare brooms. The front
	# aisle remains open; back sections only collidable where there is wood.
	for z:float in [-3.5,-1.19,1.18,3.49]:
		c._box(p+Vector3(0,3.22,z),10.03,.18,.17,WOOD)
	var bench:=p+Vector3(-2.49,0.,0.)
	c._box(bench+Y*1.03,.98,.12,4.24,OAK)
	for z:float in [-1.86,1.86]:
		c._box(bench+Z*z,.61,1.04,.16,WOOD)
	c._solid(bench,.98,1.17,4.20)
	for i in 3:
		var q:=bench+Y*1.16+Z*(float(i)-1.)*.78
		c._box(q,.29,.052,.44,PARCH,0)
	_broom(c,bench+Z*1.09+Y*1.18,bench-Z*1.33+Y*1.25,1.0)
	for z:float in [-4.2,-3.57,-2.95,2.62,3.26,3.93]:
		var b:=p+Vector3(-4.4,.12,z)
		_broom(c,b,b+Vector3(-.50,1.99,.15),.80)
	for z:float in [-2.01,2.01]:
		var lamp:=p+Vector3(-2.05,0.,z)
		c._beam(lamp+Y*3.22,lamp+Y*2.73,.046,INK)
		c._box(lamp+Y*2.44,.22,.25,.22,Color("e9bc7c"),7)
		c._round(lamp+Y*2.67,.24,.06,.17,BLUE_DARK,0,8)
	for i in 3:
		var q:=p+Vector3(-3.94,0.,2.93+i*.70)
		c._round(q,.26,.32,.44,STRAW,0,8)
		c._round(q+Y*.22,.291,.30,.072,RUBY,0,8)
	var light:=OmniLight3D.new()
	light.name="Old town broom-workshop lamp"
	light.position=p+Vector3(-1.48,2.49,0.)
	light.light_color=Color("ffd4a2")
	light.light_energy=.82
	light.omni_range=7.6
	light.omni_attenuation=1.59
	light.distance_fade_enabled=true
	light.distance_fade_begin=12.
	light.distance_fade_length=14.
	c.add_child(light)
