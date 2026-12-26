extends RefCounted
## A civic clock and public letter room, drawn with the city's native stone,
## roof and window shaders. No new textures, simulation or per-frame lights.
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const IVORY := Color("e9d9bc")
const LIMESTONE := Color("c4b19a")
const WHITE := Color("f5e7ca")
const WOOD := Color("77513a")
const DARK := Color("45404a")
const BLUE := Color("455b71")
const SEA := Color("487778")
const BRASS := Color("bd9555")
const PAPER := Color("efdaaa")
const DOOR_X := -17.13
const TABLE_Z := -93.1

func hall(c:Variant, p:Vector3)->void:
	var door:Vector3=p+Vector3(DOOR_X-p.x,0,6.40)
	var story:=4.14
	var south:=p+Z*6.40
	for s:float in [-1.,1.]:
		_wall(c,p+X*s*9.36,Z,12.80,story+.45,.49,IVORY)
	_wall(c,p-Z*6.15,X,18.55,story+.45,.46,IVORY)
	_wall(c,south-X*6.68,X,5.20,story+.45,.51,IVORY)
	_wall(c,south+X*4.51,X,10.00,story+.45,.51,IVORY)
	c._vault(door,X,1.91,2.48,.57,4.52,17)
	# Recess the door jambs; keep the central portico aisle clear.
	for s:float in [-1.,1.]:
		var jamb:=door+X*s*2.0
		c._slab(jamb+Z*.315,X,.19,2.48,.25,LIMESTONE,2)
		c._slab(jamb+Z*.375-Y*.08,X,.35,.28,.30,WHITE,2)
		c._lantern(jamb+Z*.41+X*s*.31+Y*1.39,X)
	c._paving(-24.1,-11.85,-99.1,-86.6,Color("c0a488"),.085,6)
	for i in 16:
		var zz:=-98.85+i*.76
		c._paving(-23.98,-12.50,zz,zz+.021,Color("a88d77"),.091,0)
	for s:float in [-1.,1.]:
		var xx:=DOOR_X+s*1.71
		c._paving(xx-.033,xx+.033,-92.8,-81.8,BRASS,.10,0)
	# A bright strip of plaster above the portal; upper levels are closed
	# and use shallow panel reveals, roof volumes and collision as before.
	_wall(c,door+Y*4.43,X,3.86,1.05,.50,IVORY)
	_wall(c,south-X*6.68+Y*3.89,X,5.20,.65,.51,IVORY)
	_wall(c,south+X*4.51+Y*3.89,X,10.,.65,.51,IVORY)
	c._slab(p+Y*4.52,X,18.94,.22,12.92,LIMESTONE)
	c._local_solid(p+Y*4.52,X,18.91,.31,12.88)
	_wall(c,p+X*2.1-Z*.38,Z,12.18,4.56,.45,IVORY.darkened(.08))
	for k in 3:
		var q:=p+Y*(4.74+3.76*k)
		c._local_solid(q,X,18.89,3.76,12.79)
		_storey(c,q+Z*6.398,X,18.94,5)
		_storey(c,q-Z*6.398,-X,18.94,5)
		_storey(c,q+X*9.467,-Z,12.79,3)
		_storey(c,q-X*9.467,Z,12.79,3)
	var roof:=p+Y*16.02
	c._roof(roof,X,19.14,12.96,4.62,BLUE,2.85)
	c._local_solid(roof,X,16.2,3.22,9.24)
	_interior(c,p)
	c.city_counts.buildings+=1

func _storey(c:Variant,p:Vector3,u:Vector3,w:float,count:int)->void:
	var n:=u.cross(Y)
	c._slab(p,u,w,3.76,.13,IVORY,1)
	c._slab(p+Y*.11+n*.15,u,w+.18,.15,.27,LIMESTONE,2)
	for i in count:
		var q:=p+u*((float(i)+.5)/count-.5)*w+n*.12+Y*.82
		c._slab(q-Y*.12,u,1.64,.14,.41,WHITE,2)
		c._slab(q,u,1.49,2.16,.24,LIMESTONE,2)
		c._panel(q+Y*.13+n*.147,u,1.13,1.86,Color("4a5966"),4)
		c._slab(q+Y*1.99+n*.01,u,1.51,.14,.27,WHITE,2)
		c._slab(q+Y*.12+n*.17,u,.061,1.90,.105,WOOD)
		c._slab(q+Y*1.23+n*.17,u,1.17,.052,.109,WOOD)
		c.city_counts.windows+=1

func clock(c:Variant)->void:
	# Pale four-sided dials, a tapered slate/verdigris roof and a wind rose:
	# readable across both the avenue and the flight lanes without moving them.
	var p:Vector3=c._at(-8.45,-90.53)
	c._box(p-Y*.7,7.15,30.65,7.15,IVORY,2)
	c._solid(p-Y*.7,7.24,31.0,7.24)
	for h:float in [1.24,11.65,18.96,25.51,29.52]:
		c._box(p+Y*h,7.58,.31,7.58,WHITE,2)
		c._box(p+Y*(h-.09),7.43,.10,7.43,LIMESTONE)
	for j in 4:
		var u:=X.rotated(Y,j*PI*.5)
		var n:=u.cross(Y)
		var q:=p+n*3.59
		for s:float in [-1.,1.]:
			c._slab(q+u*s*3.04-Y*.42,u,.38,29.7,.39,LIMESTONE,2)
			c._slab(q+u*s*1.97+Y*26.07,u,1.32,2.68,.30,WHITE)
			c._panel(q+u*s*1.97+Y*26.26+n*.174,u,1.,2.28,DARK,4)
			for k in 5:
				c._slab(q+u*(s*1.97+float(k-2)*.18)+Y*26.26+n*.19,u,.053,2.28,.061,BLUE)
		for h:float in [5.12,9.02,13.72,17.02]:
			c._panel(q+Y*h+n*.019,u,.72,1.54,BLUE,4)
		_dial(c,q+Y*22.43,u)
	c._box(p+Y*29.85,8.10,.47,8.10,LIMESTONE,2)
	var foot:=p+Y*30.30
	# Angular ribs catch sunlight differently than the roof panels.
	c._round(foot,5.10,4.26,1.54,BLUE,3,8,false)
	c._round(foot+Y*1.54,4.26,1.96,5.48,SEA,3,8,false)
	c._round(foot+Y*7.02,1.96,.62,7.22,SEA.darkened(.09),3,8,false)
	c._round(foot+Y*14.24,.62,.16,3.88,BLUE,3,8,false)
	for i in 8:
		var a:=float(i)*TAU/8.
		var v:=Vector3(sin(a),0,cos(a))
		c._beam(foot+v*5.11,foot+Y*1.54+v*4.27,.093,BRASS)
		c._beam(foot+Y*1.54+v*4.28,foot+Y*7.02+v*1.98,.087,BRASS)
		c._beam(foot+Y*7.02+v*1.98,foot+Y*14.24+v*.65,.072,BRASS)
	c._solid(foot,7.20,7.02,7.20)
	c._solid(foot+Y*7.02,3.44,7.3,3.44)
	c._solid(foot+Y*14.32,1.06,6.17,1.06)
	c._round(foot+Y*18.05,.38,.075,.54,BRASS,0,10)
	c._beam(foot+Y*18.25,foot+Y*20.42,.12,BRASS)
	for k in 4:
		var u:=X.rotated(Y,k*PI*.5)
		c._beam(foot+Y*19.6,foot+Y*19.6+u*1.45,.09,BRASS)
		c._round(foot+Y*19.49+u*1.44,.11,.03,.26,BRASS,0,6)
	c.city_counts.towers+=1
	c.city_counts.landmarks+=1

func _dial(c:Variant,p:Vector3,u:Vector3)->void:
	var n:=u.cross(Y)
	var face:=p+n*.22
	for i in 32:
		var a:=TAU*i/32.
		var b:=TAU*(i+1)/32.
		var v:=u*cos(a)+Y*sin(a)
		var w:=u*cos(b)+Y*sin(b)
		c._quad(face+1.61*v,face+1.61*w,face,face,PAPER.lightened(.14))
		c._quad(face+v*1.61,face+w*1.61,face+w*1.84-n*.16,face+v*1.84-n*.16,BRASS)
	for k in 12:
		var a:=TAU*float(k)/12.
		var d:=u*cos(a)+Y*sin(a)
		c._beam(face+n*.041+d*(1.22 if k%3==0 else 1.39),face+n*.041+d*1.52,.115 if k%3==0 else .065,BLUE)
	for k in 2:
		var d:Vector3=[u*.71+Y*.45,-u*.54+Y*.21][k]
		var q:=face+n*.083
		c._beam(q-d*.18,q+d*1.49,.115 if k==0 else .143,DARK)

func plaza(c:Variant)->void:
	# Flat compass motif sits to the west of the unchanged fountain. The
	# central road and the market's east-west lane stay unobstructed.
	var x:=-7.5
	var z:=-72.9
	for k in 32:
		var a:=TAU*float(k)/32.
		var b:=TAU*float(k+1)/32.
		var u:=Vector2(cos(a),sin(a))
		var v:=Vector2(cos(b),sin(b))
		var q:=Vector2(x,z)
		_inlay(c,q+u*3.87,q+v*3.87,q+v*3.62,q+u*3.62,LIMESTONE,.092)
		_inlay(c,q+u*3.20,q+v*3.20,q+v*3.12,q+u*3.12,BRASS,.093)
	for i in 8:
		var q:=Vector2(x,z)
		var arm:=Vector2.RIGHT.rotated(TAU*i/8.)
		var root:=q+arm*.13
		var tip:=q+arm*(3.03 if i%2==0 else 2.51)
		var side:=arm.orthogonal()*(.55 if i%2==0 else .37)
		var inset:=q+arm*.77
		_inlay(c,root,inset+side,tip,tip,BLUE if i%2==0 else SEA,.097)
		_inlay(c,root,tip,inset-side,inset-side,BRASS,.098)
	
	for i in 8:
		var zz:=-74.4-i*1.00
		var xx:=lerpf(-10.32,DOOR_X,float(i)/7.)
		c._paving(xx-.18,xx+.18,zz-.32,zz+.32,BRASS if i%2==0 else LIMESTONE,.108,0)

func _inlay(c:Variant,a:Vector2,b:Vector2,d:Vector2,e:Vector2,paint:Color,h:float)->void:
	var aa:Vector3=c._at(a.x,a.y)+Y*h
	var bb:Vector3=c._at(b.x,b.y)+Y*h
	var dd:Vector3=c._at(d.x,d.y)+Y*h
	var ee:Vector3=c._at(e.x,e.y)+Y*h
	if (bb-aa).cross(dd-aa).y<0.:c._quad(aa,ee,dd,bb,paint,0)
	else:c._quad(aa,bb,dd,ee,paint,0)

func _interior(c:Variant,p:Vector3)->void:
	var desk:Vector3=p+Vector3(DOOR_X-p.x,0,TABLE_Z-p.z)
	c._box(desk+Y*.91,3.26,.17,1.21,WOOD)
	c._solid(desk,3.26,1.08,1.21)
	for s:float in [-1.,1.]:
		c._box(desk+X*s*1.34, .19,.96,1.04,DARK)
	for i in 6:
		var q:=desk+Vector3(-1.23+.42*i,1.08,sin(i*1.4)*.24)
		c._box(q,.29,.027,.35,PAPER.lightened((i%3)*.045))
	c._box(desk+Vector3(.91,1.11,-.31),.18,.11,.19,BLUE)
	c._round(desk+Vector3(-1.16,1.08,-.27),.18,.16,.11,BRASS,0,8)
	c._round(desk+Vector3(-1.16,1.19,-.27),.095,.07,.25,Color("ffe3aa"),7,8)
	for i in 3:
		var shelf:=p+Vector3(-8.48,0.,-3.44+i*2.66)
		c._slab(shelf,-Z,1.96,2.55,.57,WOOD)
		c._solid(shelf,.66,2.55,1.97)
		for j in 3:
			var q:=shelf+X*.34+Y*(.37+j*.70)
			c._slab(q,-Z,1.88,.087,.51,WOOD)
			for k in 7:
				var inks:=[SEA,Color("a36956"),PAPER,BLUE]
				c._slab(q+Z*(float(k)-3.)*.237+Y*.084,-Z,.185,.34+(k%3)*.064,.19,inks[(k+j+i)%4])
	# Letter sorting cubbies fill the back wall behind the writing desk.
	var rack:=p+Vector3(-4.45,.08,-5.61)
	c._box(rack,6.03,2.64,.29,WOOD)
	c._solid(rack,6.03,2.64,.86)
	c._box(rack+Y*2.63+Z*.08,6.20,.15,.78,LIMESTONE,2)
	for j in 4:
		c._box(rack+Y*(.23+j*.58)+Z*.269,5.93,.072,.62,WOOD)
		for k in 8:
			var q:=rack+Vector3((float(k)-3.5)*.745,.302+j*.58,.27)
			c._box(q-X*.367,.059,.53,.59,WOOD)
			if (k+j)%3!=0:
				var ink:Color=SEA if (k+j)%4==0 else PAPER
				c._box(q+Vector3(.04,.028,.10),.39,.107+(k%3)*.048,.33,ink)
	for i in 3:
		c._beam(p+Vector3(-9.18,4.29,-4.05+i*3.58),p+Vector3(1.93,4.29,-4.05+i*3.58),.198,WOOD)
	var lantern:=OmniLight3D.new()
	lantern.name="Clock Hall | Reading Lamp"
	lantern.position=desk+Vector3(0.53,2.76,1.93)
	lantern.light_color=Color("ffdbb0")
	lantern.light_energy=1.12
	lantern.omni_range=9.30
	lantern.omni_attenuation=1.34
	lantern.distance_fade_enabled=true
	lantern.distance_fade_begin=13.0
	lantern.distance_fade_length=12.0
	c.add_child(lantern)
	for k in 2:
		var q:=desk+Vector3(-1.44+float(k)*3.05,2.9,2.83)
		c._beam(q,q+Y*1.65,.043,DARK)
		c._box(q,.29,.34,.29,Color("ffdba5"),7)
		c._round(q+Y*.34,.25,.12,.23,BLUE,0,8)

func _wall(c:Variant,p:Vector3,u:Vector3,w:float,h:float,d:float,tint:Color)->void:
	c._slab(p,u,w,h,d,tint,1)
	c._local_solid(p,u,w,h,d)
