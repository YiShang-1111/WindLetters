extends "res://r3_north.gd"
## North grounds visual pass. All existing collision, floor and stair queries untouched.
const CHALK:=Color("ede2cb")
const BONE:=Color("f3e7ce")
const WALNUT:=Color("70594d")
const PEWTER:=Color("728297")
const WARM_SLATE:=Color("495f76")
const JADE:=Color("688376")
const INK:=Color("414e65")
const BRONZE:=Color("ab8a56")
const PALE_GOLD:=Color("e1c28c")
const SHADOWSTONE:=Color("a79c8a")
const GRAVEL:=Color("c9baa0")
const ROSE:=Color("ba8595")
const IRIS:=Color("8290b2")
const HEDGE:=[Color("627a58"),Color("719062"),Color("809a6b")]
const BLOOM:=[Color("cc8b9a"),Color("e0b6a7"),Color("ecdbb5"),Color("9298bb"),Color("b6a7c3")]
var rng:=RandomNumberGenerator.new()
var bulbs:=0
var paving:=0
var frontages:=0
var _floor_mesh:SurfaceTool

func _skin_point(p:Vector3,color:Color)->void:
	_floor_mesh.set_normal(Vector3.UP)
	_floor_mesh.set_color(color.srgb_to_linear())
	_floor_mesh.add_vertex(p)

func _skin_tri(a:Vector3,b:Vector3,c:Vector3,color:Color)->void:
	_skin_point(a,color)
	_skin_point(b,color)
	_skin_point(c,color)

func _skin_quad(a:Vector3,b:Vector3,c:Vector3,d:Vector3,color:Color)->void:
	_skin_tri(a,b,c,color)
	_skin_tri(a,c,d,color)

func _commit_skin()->void:
	var mat:=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.roughness=.98
	mat.specular_mode=BaseMaterial3D.SPECULAR_DISABLED
	var node:=MeshInstance3D.new()
	node.name="R313_North_Paving"
	node.mesh=_floor_mesh.commit()
	node.material_override=mat
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.add_child(node)
	_floor_mesh=null

func _segment(a:Vector3,b:Vector3,r:float,col:Color)->void:
	var dt:=b-a
	if dt.length_squared()<.00001:return
	var u:=dt.normalized().cross(Vector3.UP)
	if u.length_squared()<.0002:u=Vector3.RIGHT
	u=u.normalized()*r
	var v:=dt.normalized().cross(u)
	_face(a-u-v,b-u-v,b-u+v,a-u+v,col,false)
	_face(a+u-v,a+u+v,b+u+v,b+u-v,col,false)
	_face(a-u-v,a+u-v,b+u-v,b-u-v,col.darkened(.15),false)
	_face(a-u+v,b-u+v,b+u+v,a+u+v,col.lightened(.095),false)

func _quad_floor(cx:float,cz:float,y:float,w:float,d:float,c:Color)->void:
	var a:=Vector3(cx-w*.5,y,cz-d*.5)
	var b:=Vector3(cx+w*.5,y,cz-d*.5)
	var e:=Vector3(cx+w*.5,y,cz+d*.5)
	var f:=Vector3(cx-w*.5,y,cz+d*.5)
	_skin_quad(a,b,e,f,c)

func _path(x:float,z:float,y:float,w:float,d:float,size:float,_palette:Array)->void:
	# Rectilinear broken-bond apron on flat, previously walkable plaza. No marker colliders.
	var rows:=maxi(2,roundi(d/(size*.72)))
	var cols:=maxi(2,roundi(w/size))
	var pw:=w/cols
	var pd:=d/rows
	stone.path(x,z,y,w,d,pw,pd)
	# Retain the two R313 random draws per paver so all other props stay exactly in place.
	for j in rows:
		for k in range(cols+1):
			var a:=clampf((k-(j%2)*.5)*pw,0.,w)
			var b:=clampf((k+1.-(j%2)*.5)*pw,0.,w)
			if b-a<.051:continue
			rng.randf_range(.006,.087)
			rng.randf_range(0.,.002)
			paving+=1

func _rim(a:Vector2,b:Vector2,y:float,w:float,c:Color)->void:
	var d:=b-a
	var n:=Vector2(-d.y,d.x).normalized()*w*.5
	_skin_quad(Vector3(a.x-n.x,y,a.y-n.y),Vector3(b.x-n.x,y,b.y-n.y),Vector3(b.x+n.x,y,b.y+n.y),Vector3(a.x+n.x,y,a.y+n.y),c)

func _rosette(cx:float,cz:float,y:float,r:float,petals:int,s0:Color,s1:Color)->void:
	var o:=Vector3(cx,y,cz)
	for j in petals:
		var a:=TAU*j/float(petals)
		var n:=Vector3(sin(a),0.,cos(a))
		var v:=Vector3(n.z,0.,-n.x)
		var tip:=o+n*r
		var p:=o+n*r*.43+v*r*.15
		var q:=o+n*r*.43-v*r*.15
		_skin_tri(o,tip,p,s0)
		_skin_tri(o,q,tip,s1)
	for j in 64:
		var a:=TAU*j/64.
		var b:=TAU*(j+1)/64.
		var p:=Vector2(cx,cz)+Vector2(sin(a),cos(a))*r*1.08
		var q:=Vector2(cx,cz)+Vector2(sin(b),cos(b))*r*1.08
		_rim(p,q,y+.005,.11,BRONZE)
	_cyl(cx,y-.003,cz,r*.095,r*.095,.012,PALE_GOLD,20,false)

func _petal(x:float,y:float,z:float,r:float,col:Color)->void:
	var t:=rng.randf_range(0.,TAU)
	var n:=Vector3(cos(t),0.,sin(t))
	var v:=Vector3(-n.z,0.,n.x)
	var p:=Vector3(x,y,z)
	var a:=p+n*r+Vector3.UP*r*.17
	var b:=p+v*r+Vector3.UP*r*.17
	var c:=p-n*r+Vector3.UP*r*.17
	var d:=p-v*r+Vector3.UP*r*.17
	m.add_tri(p,a,b,col,false)
	m.add_tri(p,b,c,col.lightened(.09),false)
	m.add_tri(p,c,d,col,false)
	m.add_tri(p,d,a,col.lightened(.15),false)
	bulbs+=1

func _flower_patch(x:float,y:float,z:float,n:int,r:float,style:int,tall:=.26)->void:
	for j in n:
		var a:=TAU*j*.61803398875
		var rr:=r*sqrt(float(j+.50)/n)
		var xx:=x+cos(a)*rr+rng.randf_range(-.16,.16)
		var zz:=z+sin(a)*rr+rng.randf_range(-.16,.16)
		var h:=rng.randf_range(.105,tall+.11)
		var p:=Vector3(xx,y,zz)
		var lean:=Vector3(cos(a)*.055,h,sin(a)*.055)
		m.add_tri(p+Vector3(-.07,0.,0.),p+lean,p+Vector3(.077,0.,0.),HEDGE[j%3],false)
		_petal(xx+lean.x,y+h,zz+lean.z,.076+rng.randf()*.058,BLOOM[(style+j%3)%BLOOM.size()])

func _tuft(x:float,y:float,z:float,h:float,style:int)->void:
	var p:=Vector3(x,y,z)
	for i in 7:
		var angle:=TAU*i/7.
		var U:=Vector3(cos(angle),0.,sin(angle))
		var V:=Vector3(U.z,0.,-U.x)
		var span:=h*(.45+.28*rng.randf())
		var mid:=p+U*span*.63+Vector3.UP*h*.62
		var e:=p+U*span+Vector3.UP*h*.76
		_face(p,mid+V*.114,e,mid-V*.109,HEDGE[(i+style)%3],false)

func _low_form(x:float,y:float,z:float,len:float,w:float,height:float)->void:
	# Base rim + rounded clipping silhouette. Mesh is a decorative low hedge only.
	_box(x,y-.02,z,len+.37,.19,w+.28,SHADOWSTONE,false)
	_box(x,y+.13,z,len,.25,w,HEDGE[0],false)
	var end:=len*.5-.13
	var pieces:=maxi(3,floori(len/.57))
	for j in pieces:
		var t:=x-end+(j+.5)*len/pieces
		m.cyl(Vector3(t,y+height*.41,z),w*.48,w*.50,height*.37,HEDGE[j%3],8,false)
		m.cyl(Vector3(t,y+height*.67,z),w*.51,w*.39,height*.32,HEDGE[(j+1)%3],8,false)

func _boxbed(x:float,z:float,y:float,w:float,d:float,style:int)->void:
	_quad_floor(x,z,y+.111,w,d,Color("877557"))
	for s in [-1.0,1.0]:
		_box(x+s*(w*.5+.08),y+.086,z,.26,.29,d+.50,CHALK,false)
		_low_form(x,y+.135,z+s*d*.5,w,.72,.90)
	for s in [-1.0,1.0]:
		for k in range(3):
			var xx:=x+(k-1)*w*.28
			_flower_patch(xx,y+.124,z+s*d*.22,103,minf(2.42,d*.22),style+k,.33)
	_rosette(x,z,y+.122,minf(d*.20,w*.24),8,ROSE,PEWTER)
	for s in [-1.0,1.0]:
		_tuft(x+s*(w*.50-.7),y+.221,z,1.15,style)

func _n25_round(x:float,z:float,y:float,r:float,h:float,steps:=8)->void:
	var p:=PackedVector2Array()
	for j in steps:
		var a:=TAU*j/steps
		p.append(Vector2(x+r*cos(a),z+r*sin(a)))
	m._reg_poly(p,y,y+h,true)

func _bench(x:float,z:float,y:float,rotation_y:float,col:Color)->void:
	var q:=Vector3(cos(rotation_y),0.,sin(rotation_y))
	var n:=Vector3(-q.z,0.,q.x)
	var o:=Vector3(x,y,z)
	var v:=Vector2(q.x,q.z)*1.274
	var w:=Vector2(n.x,n.z)*.306
	var p0:=Vector2(x,z)
	m._reg_poly(PackedVector2Array([p0-v-w,p0+v-w,p0+v+w,p0-v+w]),y,y+.942,true)
	for s in [-1.0,1.0]:
		var p:Vector3=o+q*s*.96
		_segment(p+Vector3.UP*.05+n*.25,p+Vector3.UP*.456+n*.20,.056,INK)
		_segment(p+Vector3.UP*.022-n*.26,p+Vector3.UP*.58-n*.23,.055,INK)
		_segment(p+Vector3.UP*.43+n*.23,p+Vector3.UP*.59-n*.28,.049,BRONZE)
		_segment(p+Vector3.UP*.58-n*.29,p+Vector3.UP*.997-n*.27,.049,INK)
	for j in 5:
		var d:=n*((j-2)*.101)
		_segment(o-q*1.29+Vector3.UP*.452+d,o+q*1.29+Vector3.UP*.452+d,.042,col.lightened((j%2)*.09))
	for j in 3:
		var d:=Vector3.UP*(.682+j*.101)-n*.277
		_segment(o-q*1.27+d,o+q*1.27+d,.043,col)

func _pot(x:float,z:float,y:float,r:float,style:int)->void:
	_n25_round(x,z,y,r+.18,.79)
	_cyl(x,y,z,r*.92,r*.84,.16,SHADOWSTONE,10,false)
	_cyl(x,y+.148,z,r*.50,r,.49,CHALK,10,false)
	_cyl(x,y+.61,z,r*.99,r*1.12,.14,BONE,10,false)
	_cyl(x,y+.748,z,r*.96,r*.91,.06,WALNUT,10,false)
	_flower_patch(x,y+.811,z,40,r*.92,style,.29)
	_tuft(x,y+.81,z,.58,style)

func _lamp(x:float,z:float,y:float)->void:
	_n25_round(x,z,y,.345,2.456)
	_cyl(x,y,z,.37,.30,.15,SHADOWSTONE,10,false)
	_cyl(x,y+.14,z,.208,.17,.35,PEWTER,10,false)
	_cyl(x,y+.44,z,.079,.057,1.51,INK,8,false)
	_cyl(x,y+1.916,z,.21,.20,.146,BRONZE,8,false)
	_cyl(x,y+2.051,z,.14,.222,.21,Color("8eb4a1"),8,false)
	_cyl(x,y+2.263,z,.245,.062,.199,BRONZE,8,false)
	_cyl(x,y+2.456,z,.045,.016,.115,PALE_GOLD,8,false)
	for j in 4:
		var u:=sin(j*PI*.5)
		var v:=cos(j*PI*.5)
		_segment(Vector3(x+u*.14,y+2.03,z+v*.14),Vector3(x+u*.216,y+2.29,z+v*.216),.018,INK)

func _arch_trim(x:float,y:float,z:float,hw:float,h:float,rise:float,front:float,col:Color)->void:
	# True arch face + returns, laid just ahead of the older façade. No new collision.
	var bottom:=y+h-rise
	var C:=Color("44627b")
	var root:=Vector3(x,bottom,z+.030)
	for j in 16:
		var a:=PI*j/16.
		var b:=PI*(j+1)/16.
		var A:=Vector3(x+hw*cos(a),bottom+rise*sin(a),z+.032)
		var B:=Vector3(x+hw*cos(b),bottom+rise*sin(b),z+.032)
		m.add_tri(root,A,B,C,false)
		var a1:=A+Vector3(0.,0.,front)
		var b1:=B+Vector3(0.,0.,front)
		var skirt:=.22 if j%8!=7 else .276
		var aa:=a1+Vector3(skirt*cos(a),skirt*sin(a),.022)
		var bb:=b1+Vector3(skirt*cos(b),skirt*sin(b),.022)
		_face(a1,b1,bb,aa,col.lightened((j%4)*.040),false)
		_face(A,B,b1,a1,SHADOWSTONE,false)
	_box(x,y,z+.061,hw*2.-.005,h-rise,.036,C,false)
	for s in [-1.,1.]:
		var t:float=x+s*(hw+.105)
		_box(t,y,z+front*.55,.215,h-rise,front+.177,col,false)
		_box(t,y,z+front*.59,.38,.37,front+.27,BONE,false)
		_box(t,bottom-.126,z+front*.79,.36,.245,front+.24,BONE,false)
	_box(x,y-.123,z+front*.51,hw*2.+.54,.127,front+.383,CHALK,false)
	_box(x,y+.049,z+.092,.104,h-.085,.043,PALE_GOLD,false)
	_box(x,bottom-.049,z+.104,hw*2.,.103,.048,BONE,false)
	for i in [-1.,1.]:
		_box(x+i*hw*.49,y+.062,z+.113,.035,h-rise-.112,.035,CHALK,false)
		var a:=Vector3(x+i*.015,bottom+.055,z+.081)
		var b:=Vector3(x+i*hw*.69,bottom+rise*.73,z+.083)
		_segment(a,b,.031,PALE_GOLD)

func _label3(text:String,x:float,y:float,z:float,scale_px:float,col:Color)->void:
	var label:=Label3D.new()
	label.name="R313_Waymark_"+str(x)+"_"+str(z)
	label.text=text
	label.font=load("res://assets/TypeSans.otf")
	label.font_size=72
	label.pixel_size=scale_px
	label.modulate=col
	label.outline_size=7
	label.outline_modulate=INK
	label.position=Vector3(x,y,z)
	m.add_child(label)

func _plaque(title:String,x:float,y:float,z:float,w:float,c:Color)->void:
	_box(x,y-.294,z,w+.16,.59,.139,BRONZE,false)
	_box(x,y-.236,z+.076,w,.472,.036,c,false)
	for s in [-1.,1.]:
		_box(x+s*(w*.5-.19),y-.042,z+.112,.073,.087,.039,PALE_GOLD,false)
	_label3(title,x,y,z+.108,.0057,BONE)

func _academy_door(title:String,x:float,z:float,w:float,_rows:int,style:int)->void:
	var y:=24.
	var board:Color=[JADE,WARM_SLATE,Color("927271")][style]
	for f in [-1.,1.]:
		_box(x+f*(w*.50-.44),y,z+.30,.77,8.91,.74,CHALK,false)
		_box(x+f*(w*.50-.44),y+.28,z+.39,1.04,.75,.89,BONE,false)
		_box(x+f*(w*.50-.44),y+8.52,z+.45,1.19,.44,.96,BONE,false)
	_arch_trim(x,y+.14,z+.56,1.83,4.45,.79,.22,CHALK)
	_box(x,y+.18,z+.677,3.46,2.95,.197,board,false)
	for s in [-1.,1.]:
		_box(x+s*.82,y+.423,z+.79,1.19,.745,.06,board.darkened(.23),false)
		_box(x+s*.82,y+1.31,z+.80,1.18,1.37,.061,GLASS.darkened(.10),false)
		_box(x+s*.82,y+1.33,z+.851,.056,1.295,.054,CHALK,false)
		_box(x+s*.088,y+1.07,z+.882,.085,.18,.08,PALE_GOLD,false)
	_box(x,y+.085,z+.79,4.26,.12,.43,CHALK,false)
	_plaque(title,x,y+4.84,z+.79,minf(5.48,w*.48),board)
	for s in [-1.,1.]:
		_pot(x+s*3.09,z+1.12,y,.46,style)
	frontages+=1

func _academy_grounds()->void:
	# T1: a warm cobble walk and small library and lecture frontages.
	_path(0.,-125.,24.118,15.2,24.0,1.45,[GRAVEL,CHALK,BONE])
	for s in [-1.,1.]:
		_rim(Vector2(s*6.95,-113.2),Vector2(s*6.95,-137.),24.125,.112,BRONZE)
		_lamp(s*12.3,-134.9,24.)
	_path(-54.,-125.0,24.115,86.,5.15,1.45,[GRAVEL,CHALK,BONE])
	_path(52.5,-121.76,24.116,82.,4.75,1.45,[GRAVEL,CHALK,BONE])
	_path(-116.,-112.6,24.107,29.8,5.6,1.61,[GRAVEL,CHALK])
	_path(116.,-121.54,24.112,29.5,5.6,1.48,[GRAVEL,CHALK])
	_academy_door("北庭图书馆",-118.,-116.,46.,3,0)
	_academy_door("学院讲堂",116.,-125.,40.,3,1)
	_academy_door("学务楼",-56.,-102.5,26.,2,2)
	for v in [[-109.,-110.2],[-126.,-110.4],[105.1,-119.8],[124.7,-121.1],[-48.,-100.10]]:
		_bench(v[0],v[1],24.,.0,WALNUT)
	for i in [-1.,1.]:
		_pot(i*12.8,-116.45,24.,.73,1)
		_pot(i*12.85,-128.7,24.,.71,2)

func _basin()->void:
	# Raise only the visual water plane above the old basin; no new wet zone.
	_n25_round(-53.,-190.,35.,7.65,.761,48)
	_n25_round(-53.,-190.,35.,1.391,3.526,16)
	var C:=Vector3(-53.,35.659,-190.)
	var ring:=CylinderMesh.new()
	ring.top_radius=6.685
	ring.bottom_radius=6.685
	ring.height=.014
	ring.radial_segments=64
	ring.rings=1
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://r313_fountain.gdshader")
	var mi:=MeshInstance3D.new()
	mi.name="R313_T2_CourtyardWater"
	mi.mesh=ring
	mi.material_override=mat
	mi.position=C
	mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.add_child(mi)
	_cyl(C.x,36.695,C.z,.94,1.18,.184,STONE,16,false)
	_cyl(C.x,37.618,C.z,1.18,1.24,.17,IVORY,16,false)
	_cyl(C.x,37.773,C.z,1.09,1.09,.033,Color("a2c3c2"),16,false)
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 10:
		var ang:=TAU*j/10.0+.14
		var n:=Vector3(cos(ang),0.,sin(ang))
		var v:=Vector3(-n.z,0.,n.x)
		for k in 19:
			var t:=k/19.
			var s:=(k+1.)/19.
			var A:=C+n*(.72+3.49*t)+Vector3.UP*(2.07*(1.-t)+1.55*sin(PI*t))
			var B:=C+n*(.72+3.49*s)+Vector3.UP*(2.07*(1.-s)+1.55*sin(PI*s))
			var w:=.055+.061*t
			for P in [[A-v*w,Vector2(0.,t)],[A+v*w,Vector2(1.,t)],[B+v*w,Vector2(1.,s)],[A-v*w,Vector2(0.,t)],[B+v*w,Vector2(1.,s)],[B-v*w,Vector2(0.,s)]]:
				st.set_normal(Vector3.UP)
				st.set_uv(P[1])
				st.add_vertex(P[0])
		var p:=Vector2(C.x,C.z)+Vector2(n.x,n.z)*4.21
		for i in 12:
			var a:=TAU*i/12.
			var b:=TAU*(i+1.)/12.
			_rim(p+Vector2(cos(a),sin(a))*.245,p+Vector2(cos(b),sin(b))*.245,35.688,.031,Color("a4c8c5"))
	var jets:=MeshInstance3D.new()
	jets.name="R313_T2_FountainJets"
	jets.mesh=st.commit()
	var J:=ShaderMaterial.new()
	J.shader=preload("res://r313_fountain_jets.gdshader")
	jets.material_override=J
	jets.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.add_child(jets)

func _gardens_grounds()->void:
	# T2: different west and east layouts, leaving their original open strolling space.
	_path(0.,-187.,35.082,14.8,33.6,1.50,[BONE,CHALK,GRAVEL])
	_path(-29.4,-189.25,35.088,42.0,8.10,1.35,[GRAVEL,CHALK,BONE])
	_path(28.4,-193.93,35.088,40.2,6.50,1.35,[GRAVEL,CHALK])
	_rosette(0.,-187.6,35.097,3.82,12,PEWTER,Color("b8937e"))
	for v in [[-14.,-174.],[-14.,-199.],[14.,-174.],[14.,-199.]]:
		_lamp(v[0],v[1],35.)
	_boxbed(-122.,-217.6,35.,18.,13.,0)
	_boxbed(-93.,-217.6,35.,18.,13.,1)
	_boxbed(-121.2,-197.2,35.,14.,10.6,2)
	_boxbed(-93.,-196.9,35.,18.,12.4,3)
	_boxbed(67.5,-202.2,35.,29.4,8.75,1)
	for j in 3:
		var x:=56.+9.91*j
		_flower_patch(x,35.13,-187.,127,3.55,(j+2)%BLOOM.size(),.40)
		_bench(x,-180.95,35.,.0,WALNUT)
	for v in [[-64.2,-197.],[-42.2,-197.],[-64.,-182.],[-44.2,-181.5],[58.,-195.],[78.8,-194.],[98.,-214.],[107.2,-215.]]:
		_pot(v[0],v[1],35.,.63,1)
	_bench(-65.3,-190.,35.,-PI*.5,WALNUT)
	_bench(-40.6,-189.,35.,PI*.5,WALNUT)
	_bench(-53.1,-180.38,35.,PI,WALNUT)
	_basin()

func _crest(x:float,y:float,z:float,r:float)->void:
	for j in range(36):
		var a:=TAU*j/36.
		var b:=TAU*(j+1)/36.
		var A:=Vector3(x+cos(a)*r,y+sin(a)*r,z)
		var B:=Vector3(x+cos(b)*r,y+sin(b)*r,z)
		var q:=Vector3(x,y,z)
		m.add_tri(q,A,B,INK,false)
		_segment(A,B,r*.041,PALE_GOLD)
	for j in range(8):
		var a:=TAU*j/8.
		var p:=Vector3(x,y,z+.058)
		var u:=Vector3(cos(a),sin(a),0.)
		var v:=Vector3(-u.y,u.x,0.)
		m.add_tri(p+u*r*.82,p+u*r*.26+v*r*.18,p+u*r*.07,PALE_GOLD,false)
		m.add_tri(p+u*r*.07,p+u*r*.26-v*r*.18,p+u*r*.82,BRONZE,false)

func _palace_front()->void:
	# Add an articulated entrance and long-window architraves, not new palace massing.
	var z:=-291.716
	_arch_trim(0.,46.15,z+.286,4.56,11.54,2.13,.39,IVORY)
	for s in [-1.,1.]:
		var x:float=s*1.71
		_box(x,46.19,z+.725,3.31,7.12,.132,WARM_SLATE,false)
		for j in range(3):
			_box(x,46.60+j*2.07,z+.818,2.63,1.44,.107,BRONZE,false)
			_box(x,46.71+j*2.07,z+.891,2.41,1.24,.073,INK,false)
		_box(s*.235,49.07,z+.932,.119,.443,.13,PALE_GOLD,false)
	_box(0.,58.347,z+.72,10.8,.30,.585,CHALK,false)
	_plaque("北庭王宫",0.,58.81,z+1.04,5.22,WARM_SLATE)
	for s in [-1.,1.]:
		var x:float=s*8.06
		_pot(x,-289.0,46.,.63,3)
		_lamp(x,-286.9,46.)
func _palace_grounds()->void:
	_path(0.,-265.8,46.104,30.0,47.9,1.78,[BONE,CHALK,GRAVEL])
	for s in [-1.,1.]:
		_rim(Vector2(s*14.2,-242.01),Vector2(s*14.2,-289.6),46.116,.16,BRONZE)
	_rosette(0.,-264.7,46.121,8.79,16,PEWTER,Color("a68d89"))
	for s in [-1.,1.]:
		for j in range(3):
			var x:float=s*18.71
			var z:float=-247.4-j*14.31
			_lamp(x,z,46.)
			_pot(x+s*3.18,z-.53,46.,.58,j)
	_bench(-103.,-268.,46.,PI*.96,WALNUT)
	_bench(-115.5,-266.15,46.,PI*.96,WALNUT)
	_bench(115.9,-263.4,46.,PI*.92,WALNUT)
	_bench(124.1,-268.8,46.,PI*.92,WALNUT)
	for v in [[-124.,-263.],[-102.2,-263.9],[111.5,-257.1],[129.7,-258.3]]:
		_pot(v[0],v[1],46.,.74,1)
	_palace_front()

func dress(world:Node3D)->void:
	m=world
	rng.seed=3131215
	_floor_mesh=SurfaceTool.new()
	_floor_mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	_academy_grounds()
	_gardens_grounds()
	_palace_grounds()
	_commit_skin()
	stone.finish(m,"R314_North_Walks")
	m.stats["r313_north"]={"tiers":3,"flower_faces":bulbs,"paving_pieces":paving,"academy_fronts":frontages,"path":[Vector3(0.,16.,-81.),Vector3(0.,24.,-112.),Vector3(0.,24.,-138.),Vector3(0.,35.,-169.),Vector3(0.,35.,-205.),Vector3(0.,46.,-241.),Vector3(0.,46.,-285.)]}
	m=null
