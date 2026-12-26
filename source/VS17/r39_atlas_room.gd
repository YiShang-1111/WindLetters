extends RefCounted
## Ground-floor conversion for B0047 only. Local U = frontage width, V = depth.
## Layout derives from the authoritative plot and keeps the collision/roof above.
const FRONT:=13.25
const REAR:=24.35
const FLOOR:=.22
const CEILING:=3.87
const NOTE_TITLE:="星图工坊 · 测风手记"
const NOTE:="沿东街飞，别只看地上的路。绿灯是给低空飞行的魔法使看的；快到拱桥时，先辨清横风，再从中央主拱穿过。\n\n我在紫穹顶下抄了这份星图。窗外很亮，倒看不见星星。做图的人说，所幸旅人不只在夜里认路。"
const BRASS:=Color("c0a37b")
const GOLD:=Color("e2b775")
const CREAM:=Color("e5d4b4")
const PLASTER:=Color("c6b9ae")
const NAVY:=Color("414c62")
const INDIGO:=Color("556983")
const OAK:=Color("947357")
const WALNUT:=Color("60473d")
const SHADE:=Color("776153")
const PAPER:=Color("dfc69c")
const INK:=Color("405069")
const MOSS:=Color("687e6c")
const RUG:=Color("934f60")
const NOTE_UV:=Vector2(.90,20.98)
const OPEN_UV:=Vector2(0.,13.25)
var m:Node3D
var origin:=Vector3.ZERO
var u:=Vector3.ZERO
var v:=Vector3.ZERO
var yaw:=0.
var width:=8.86
var rear_bound:=29.656
var mount:Node3D

func place(x:float,y:float,z:float)->Vector3:
	return origin+u*x+Vector3.UP*y+v*z

func local(p:Vector3)->Vector3:
	var d:=p-origin
	return Vector3(d.dot(u),d.y,d.dot(v))

func inside(p:Vector3)->bool:
	if not is_instance_valid(mount):return false
	var q:=local(p)
	return q.y>-.40 and q.y<3.47 and absf(q.x)<width*.5+.08 and q.z>12.30 and q.z<REAR+.35

func at_note(p:Vector3)->bool:
	if not inside(p):return false
	var q:=local(p)
	return Vector2(q.x,q.z).distance_to(NOTE_UV)<2.05

func _block(x:float,y:float,z:float,l:float,h:float,d:float,col:Color,solid:=false)->void:
	m.box(place(x,y,z),Vector3(l,h,d),col,yaw,solid)

func _pad(x:float,y:float,z:float,r:float,r2:float,h:float,col:Color,n:=12,solid:=false)->void:
	m.cyl(place(x,y,z),r,r2,h,col,n,solid)

func _quad(a:Vector3,b:Vector3,c:Vector3,d:Vector3,col:Color)->void:
	m.add_tri(a,b,c,col,false)
	m.add_tri(a,c,d,col,false)

func _segment(a:Vector3,b:Vector3,r:float,col:Color)->void:
	var f:Vector3=b-a
	if f.length_squared()<.00001:return
	var s:Vector3=f.normalized().cross(Vector3.UP)
	if s.length_squared()<.001:s=u
	s=s.normalized()*r
	var t:=f.normalized().cross(s)
	_quad(a+s+t,b+s+t,b-s+t,a-s+t,col)
	_quad(a+s-t,a-s-t,b-s-t,b+s-t,col.darkened(.14))
	_quad(a+s-t,b+s-t,b+s+t,a+s+t,col)
	_quad(a-s-t,a-s+t,b-s+t,b-s-t,col.darkened(.06))

func _sheet(x:float,y:float,z:float,w:float,d:float,col:Color)->void:
	_quad(place(x-w*.5,y,z-d*.5),place(x+w*.5,y,z-d*.5),place(x+w*.5,y,z+d*.5),place(x-w*.5,y,z+d*.5),col)

func _line(x:float,y:float,z:float,X:float,Y:float,Z:float,r:float,col:Color)->void:
	_segment(place(x,y,z),place(X,Y,Z),r,col)

func _light(x:float,y:float,z:float,energy:float,range_m:float,color:Color)->void:
	var l:=OmniLight3D.new()
	l.position=place(x,y,z)
	l.light_color=color
	l.light_energy=energy
	l.omni_range=range_m
	l.omni_attenuation=1.32
	l.shadow_enabled=false
	mount.add_child(l)

func _glow_ball(x:float,y:float,z:float,r:float,col:Color)->void:
	var mesh:=SphereMesh.new()
	mesh.radius=r
	mesh.height=2.*r
	mesh.radial_segments=12
	mesh.rings=5
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=col
	mat.emission_enabled=true
	mat.emission=col
	mat.emission_energy_multiplier=.55
	mesh.material=mat
	var mi:=MeshInstance3D.new()
	mi.position=place(x,y,z)
	mi.mesh=mesh
	mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mount.add_child(mi)

func _shell()->void:
	var H:=width*.5
	# Real floor, two side walls, a closed rear store and outer wall shoulders.
	_block(0.,FLOOR-.10,(FRONT+REAR)*.5,width,.20,REAR-FRONT, OAK,true)
	for s in [-1.,1.]:
		_block(s*(H-.175),1.43,(FRONT+REAR)*.5,.35,4.88,REAR-FRONT,PLASTER,true)
		_block(s*(H-.382),.412,(FRONT+REAR)*.5,.105,.39,REAR-FRONT,WALNUT)
		_block(s*(H-.389),1.09,(FRONT+REAR)*.5,.117,.097,REAR-FRONT,OAK)
		_block(s*(H-.365),.740,(FRONT+REAR)*.5,.09,.65,REAR-FRONT,ShadeWood())
		_block(s*(H-.370),3.67,(FRONT+REAR)*.5,.14,.16,REAR-FRONT,OAK)
		var wing:float=(H-.99)
		_block(s*(.99+wing*.5),1.41,FRONT+.205,wing,4.91,.42,PLASTER,true)
		_block(s*1.022,1.32,13.036,.189,2.33,.09,WALNUT)
		_block(s*.930,1.44,13.045,.033,2.24,.081,BRASS)
		# Open leaves visibly hinged into the vestibule; never cross the clear aperture.
		_block(s*1.017,1.341,13.91,.137,2.263,1.32,NAVY,true)
		_block(s*.936,1.41,13.92,.043,.091,.121,GOLD)
		_block(s*.940,1.49,14.03,.034,.048,.211,BRASS)
		for dz in [13.56,14.16]:
			_block(s*.930,1.88,dz,.043,.63,.43,INDIGO)
			_block(s*.903,1.92,dz,.036,.53,.026,CREAM)
	# An accessible threshold: above existing sidewalk art, no teleport or step pop.
	var a:=place(0.,.15,11.90)
	var b:=place(0.,FLOOR,FRONT+.08)
	m.ramp(a,b,1.83,CREAM,true)
	_block(0.,3.265,FRONT+.21,2.04,1.21,.46,PLASTER,true)
	_block(0.,2.653,FRONT-.015,2.05,.094,.146,WALNUT)
	_block(0.,2.704,FRONT-.078,2.04,.020,.031,GOLD)
	_block(0.,1.34,(REAR+rear_bound)*.5,width,4.99,rear_bound-REAR,PLASTER,true)
	_block(0.,.45,REAR-.05,width-.66,.48,.12,WALNUT)
	_block(0.,1.03,REAR-.08,width-.68,.16,.13,OAK)
	_block(0.,CEILING-.027,(FRONT+REAR)*.5,width-.24,.054,REAR-FRONT-.05,Color("a79a94"))
	# Shallow artificial ceiling coffers read in a low follow camera.
	for j in range(6):
		var z:=14.2+j*1.70
		_block(0.,3.633,z,width-.58,.26,.25,WALNUT)
		_block(0.,3.496,z,width-.64,.037,.32,OAK)
		for f in [-1.0,1.0]:
			_block(f*(H-.62),3.45,z,.43,.26,.36,SHADE)
	for j in range(23):
		var z:=FRONT+.15+j*.477
		if z>REAR-.34:break
		_sheet(0.,FLOOR+.008,z,width-.54,.467,OAK.lightened((j%4)*.035))
		for q in range(3):
			var x:=-3.36+q*3.2+(j%3)*.72
			_sheet(x,FLOOR+.010,z,.019,.442,ShadeWood())
	_carpet(0.,17.83,3.25,5.35)
	_carpet(-.16,22.22,4.23,2.38)

func ShadeWood()->Color:return Color("795e54")

func _carpet(x:float,z:float,w:float,d:float)->void:
	_sheet(x,.244,z,w,d,Color("703c50"))
	_sheet(x,.247,z,w-.125,d-.125,RUG)
	for f in [-1.,1.]:
		_sheet(x+f*(w*.5-.156),.250,z,.046,d-.27,GOLD)
		_sheet(x,.250,z+f*(d*.5-.156),w-.27,.046,GOLD)
	for j in maxi(2,floori(d/.7)):
		var c:=z-d*.5+.40+j*.70
		var a:=place(x,.252,c-.20)
		var b:=place(x+.27,.252,c)
		var e:=place(x,.252,c+.20)
		var f:=place(x-.27,.252,c)
		_quad(a,b,e,f,Color("b27b70"))
		_sheet(x,.255,c,.075,.075,CREAM)
	for k in range(floori(w/.09)):
		for z1 in [-1.,1.]:
			_sheet(x-w*.5+.06+k*.09,.245,z+d*.5*z1,.020,.155,PAPER)

func _cabinet(x:float,z:float,seed:int)->void:
	# Solid case at the margin; room's central approach stays clear.
	_block(x,1.66,z,.48,2.86,3.18,WALNUT,true)
	var sign_x:=signf(x)
	var f:=x-sign_x*.266
	for y in [.52,1.15,1.78,2.38,2.91]:
		_block(f,y,z,.64,.078,3.24,OAK)
		_block(f-sign_x*.339,y+.028,z,.025,.036,3.22,BRASS)
	for side in [-1.,1.]:
		_block(f,1.70,z+side*1.535,.67,2.67,.11,OAK)
	for j in range(4):
		var level:=.56+j*.61
		for i in range(15):
			var p:=z-1.365+i*.184
			if (i*3+j+seed)%11 in [0,7]:continue
			var h:=.26+.041*((i*7+j*3+seed)%6)
			var col:Color=[RUG,INDIGO,MOSS,WALNUT,PAPER][(i+j*7+seed)%5]
			_block(f-sign_x*.18,level+h*.50,p,.264,h,.155,col)
			for h2 in [.09,.20]:
				_block(f-sign_x*.315,level+h*h2+.012,p,.020,.025,.12,BRASS)
			if (i+j)%3==0:
				_block(f-sign_x*.316,level+.16,p,.026,.070,.105,PAPER)

func _chart(x:float,y:float,z:float,w:float,h:float,theme:int)->void:
	# Wooden frame, manuscript base, ink rings and hand-set constellations.
	_block(x,y,z,w+.18,h+.18,.14,WALNUT)
	_block(x,y,z-.074,w+.05,h+.05,.018,BRASS)
	_block(x,y,z-.089,w,h,.022,PAPER if theme==0 else NAVY)
	var tone:=INK if theme==0 else GOLD
	var rng:=RandomNumberGenerator.new()
	rng.seed=39109+theme*37
	for radius in [.26,.37,.463]:
		for i in range(40):
			var a:=TAU*i/40.
			var b:=TAU*(i+1)/40.
			_line(x+radius*w*cos(a),y+radius*h*sin(a),z-.112,x+radius*w*cos(b),y+radius*h*sin(b),z-.112,.007 if i%5 else .012,tone)
	for j in range(4):
		var p:=Vector2(rng.randf_range(-.32,.32),rng.randf_range(-.28,.28))
		for i in 6:
			var q:=p+Vector2(rng.randf_range(-.12,.12),rng.randf_range(-.13,.13))
			_line(x+p.x*w,y+p.y*h,z-.122,x+q.x*w,y+q.y*h,z-.122,.009,tone)
			_block(x+q.x*w,y+q.y*h,z-.126,.033+.011*(i%2),.041,.015,tone.lightened(.14))
			p=q
	for i in range(17):
		var phase:=TAU*i/17.
		_block(x+.485*w*cos(phase),y+.486*h*sin(phase),z-.112,.023,.020,.011,tone)

func _scroll(x:float,y:float,z:float,h:float,d:float,col:Color)->void:
	var a:=place(x-d*.5,y,z)
	var b:=place(x+d*.5,y,z)
	_segment(a,b,h*.5,col)
	_segment(a.lerp(b,.47),a.lerp(b,.55),h*.51,RUG)
	_segment(a,a.lerp(b,.056),h*.46,BONE_TONE())
	_segment(a.lerp(b,.954),b,h*.46,BONE_TONE())
func BONE_TONE()->Color:return Color("eee0b8")

func _desk()->void:
	_block(.9,1.115,22.03,3.23,.146,1.31,OAK,true)
	for x in [-.55,2.35]:
		for z in [21.53,22.52]:
			_block(x,.694,z,.158,.927,.163,WALNUT,true)
			_block(x,.311,z,.234,.158,.222,SHADE)
	_block(.9,.956,21.405,3.14,.20,.128,WALNUT)
	for x in [-.06,.89,1.85]:
		_block(x,.951,21.329,.88,.133,.027,SHADE)
		_block(x,.963,21.301,.18,.045,.048,BRASS)
	_sheet(.68,1.201,21.98,1.12,.747,CREAM)
	_sheet(1.279,1.206,21.94,.46,.63,PAPER)
	for j in range(12):
		_sheet(.62,1.211,21.67+j*.037,.42-(j%3)*.058,.011,INK)
	for j in range(11):
		var a:=TAU*j/11.
		var b:=TAU*(j+1)/11.
		_line(1.26+.14*cos(a),1.215,21.90+.18*sin(a),1.26+.14*cos(b),1.215,21.90+.18*sin(b),.006,INK)
	_scroll(-.26,1.256,22.25,.112,.65,PAPER)
	_scroll(-.19,1.255,22.11,.084,.53,CREAM)
	_pad(1.50,1.284,21.62,.081,.064,.15,INK,8)
	_line(1.493,1.30,21.621,1.671,1.657,21.713,.008,CREAM)
	for j in range(6):
		var t:=j/6.
		_line(1.54+t*.132,1.40+t*.248,21.65+t*.06,1.59+t*.105,1.395+t*.220,21.62+t*.05,.011,CREAM)
	_pad(2.18,1.247,22.3,.22,.20,.129,BRASS,14)
	_pad(2.18,1.347,22.3,.079,.055,.093,WALNUT,10)
	_glow_ball(2.18,1.50,22.3,.137,Color("efb56c"))
	_light(2.10,1.62,22.05,1.62,4.45,Color("ffd5a2"))
	for s in [-1.,1.]:
		_line(2.18+s*.19,1.279,22.3,2.18+s*.17,1.612,22.3,.015,WALNUT)
	_pad(2.18,1.651,22.3,.233,.109,.13,BRASS,14)
	_pad(2.18,1.753,22.3,.058,.019,.099,BRASS,10)

func _orrery()->void:
	# Asymmetric pedestal leaves a direct walking lane on the right side.
	const X:=-2.17
	const Z:=18.96
	_pad(X,.337,Z,.64,.58,.224,WALNUT,10,true)
	_pad(X,.763,Z,.40,.31,.66,INDIGO,10,true)
	_pad(X,1.143,Z,.50,.53,.15,BRASS,12,true)
	_pad(X,1.270,Z,.37,.30,.109,WALNUT,10)
	_pad(X,1.344,Z,.14,.1,.11,BRASS,10)
	# Keep the full orbital sweep above the brass pedestal at every yaw.
	# Y = 2.265 - (.762+.014) = 1.489; the top collar ends at 1.399.
	_pad(X,1.394,Z,.056,.047,.026,GOLD,10)
	var axis:=Node3D.new()
	axis.name="Orrery"
	axis.position=place(X,2.265,Z)
	axis.set_script(preload("res://r39_orrery.gd"))
	mount.add_child(axis)
	for i in 4:
		var radius:=.51+i*.084
		var torus:=TorusMesh.new()
		torus.inner_radius=radius-.013
		torus.outer_radius=radius+.014
		torus.rings=36
		torus.ring_segments=6
		var material:=StandardMaterial3D.new()
		material.albedo_color=GOLD if i%2==0 else BRASS
		material.metallic=.49
		material.roughness=.42
		torus.material=material
		var ring:=MeshInstance3D.new()
		ring.rotation=Vector3(.54+i*.53,i*.91,.4+i*.46)
		ring.mesh=torus
		ring.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		axis.add_child(ring)
	_glow_ball(X,2.265,Z,.218,Color("b1c5d9"))
	_light(X,2.54,Z,1.19,4.6,Color("d0dafa"))

func _luminaires()->void:
	for j in 2:
		var x:float=-1.78+3.56*j
		var z:float=15.02+5.72*j
		_pad(x,3.717,z,.11,.11,.128,BRASS,10)
		_pad(x,3.43,z,.018,.018,.48,WALNUT,8)
		_pad(x,3.18,z,.291,.185,.146,OAK,10)
		_glow_ball(x,3.06,z,.197,Color("f1ce92"))
		_pad(x,2.899,z,.125,.219,.08,BRASS,10)
		_light(x,2.87,z,1.36,5.5,Color("ffd4aa"))

func build(world:Node3D,data:Dictionary)->void:
	m=world
	var d:Dictionary={}
	for row in data.parcels:
		if row.id=="B0047":
			d=row
			break
	if d.is_empty():return
	var a:=preload("res://r31_facades.gd")._axis(d,preload("res://r31_facades.gd")._line(data))
	origin=a[0]
	origin.y=m.ground(origin.x,origin.z)
	u=a[1]
	v=Vector3(-u.z,0.,u.x)
	yaw=-atan2(u.z,u.x)
	width=m.v2(d.polygon[0]).distance_to(m.v2(d.polygon[1]))
	rear_bound=(m.pos(d.polygon[0])-Vector3(origin.x,0.,origin.z)).dot(v)
	mount=Node3D.new()
	mount.name="R39_AtlasWorkshop_Lights"
	m.add_child(mount)
	_shell()
	# Hinges, a gilded navigator's lintel and an engraved compass in
	# the threshold. Everything is within the original opaque leaves.
	_block(0.,2.819,13.151,1.925,.205,.046,NAVY)
	for j in range(-4,5):
		var x:=j*.204
		var diamond_a:=place(x-.062,2.811,13.121)
		var b:=place(x,2.882,13.121)
		var c:=place(x+.062,2.811,13.121)
		var e:=place(x,2.738,13.121)
		_quad(diamond_a,b,c,e,GOLD if j%2==0 else BRASS)
	for s in [-1.,1.]:
		_block(s*1.029,1.421,12.971,.161,2.323,.034,NAVY)
		_block(s*1.031,1.593,12.944,.019,1.798,.021,BRASS)
		for h in [.354,.729,2.315,2.49]:
			_block(s*1.029,h,12.938,.166,.041,.023,GOLD)
		_block(s*.926,1.491,14.534,.042,1.726,.049,BRASS)
		for h in [.46,.596,2.303]:
			_block(s*.924,h,13.935,.043,.044,1.196,GOLD)
	for j in 8:
		var ang_a:=j*TAU/8.
		var b:=(j+1)*TAU/8.
		_line(.298*cos(ang_a),.236,14.434+.298*sin(ang_a),.298*cos(b),.236,14.434+.298*sin(b),.012,BRASS)
		var r:=.26 if j%2==0 else .167
		_line(0.,.237,14.434,r*cos(ang_a),.237,14.434+r*sin(ang_a),.022,CREAM if j%2==0 else BRASS)
	_cabinet(3.70,17.08,3)
	_cabinet(-3.70,21.70,7)
	_chart(-1.97,2.14,REAR-.10,2.62,1.80,1)
	_chart(1.57,2.21,REAR-.10,2.94,1.71,0)
	_desk()
	_orrery()
	_luminaires()
	m.stats["r39_room"]={"width":width,"depth":REAR-FRONT,"entrance":place(0.,FLOOR,FRONT),"desk":place(.90,FLOOR,20.98)}
