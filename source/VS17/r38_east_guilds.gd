extends "res://r37_east_art.gd"
## Detail for nine named, individual frontages. No static body, no new floor or
## collision registration. Sign atlas is one texture/mesh for the whole route.
const HERO:=[37,40,47,48,49,54,63,64,75]
const PAINT:=[Color("824e40"),Color("49745e"),Color("57527b"),Color("725267"),Color("4b6b75"),Color("825845"),Color("53718d"),Color("587050"),Color("4c6580")]
const APOTHECARY:=[Color("83b3b5"),Color("bc805f"),Color("af86a9"),Color("9ab982")]
const METAL:=Color("a49062")
const DARKWOOD:=Color("594234")
const CREAMSTONE:=Color("dbcbad")
const BONE:=Color("f0debd")
const JOINT:=Color("978c7b")
var _signs: SurfaceTool
var _windows:=0

func _atlas_sign(x:float,y:float,z:float,w:float,h:float,row:int)->void:
	var a:=_at(x-w*.5,y-h*.5,z)
	var b:=a+_u*w
	var c:=b+Vector3.UP*h
	var d:=a+Vector3.UP*h
	var lo:=(float(row)*160.0+1.0)/1600.
	var hi:=(float(row+1)*160.0-1.0)/1600.
	var uv:=[Vector2(.998,hi),Vector2(.002,hi),Vector2(.002,lo),Vector2(.998,lo)]
	var p:=[a,b,c,d]
	for i in [0,1,2,0,2,3]:
		_signs.set_normal(-_v)
		_signs.set_uv(uv[i])
		_signs.add_vertex(p[i])

func _vial(x:float,y:float,z:float,r:float,h:float,t:Color)->void:
	_m.cyl(_at(x,y+h*.30,z),r*.80,r,h*.60,t.darkened(.11),8,false)
	_m.cyl(_at(x,y+h*.66,z),r,r*.46,h*.16,t.lightened(.09),8,false)
	_m.cyl(_at(x,y+h*.81,z),r*.45,r*.45,h*.14,t.lightened(.03),8,false)
	_m.cyl(_at(x,y+h*.92,z),r*.51,r*.54,h*.12,BRONZE,8,false)
	_panel(x,y+.22*h,z-r*.96,r*1.28,h*.225,PARCHMENT)
	_panel(x,y+.30*h,z-r*.97,r*.83,h*.042,TIMBER)

func _pile(x:float,y:float,z:float,w:float,t:Color)->void:
	_box(x,y+.032,z,w,.064,.35,Color("8a563d"))
	_box(x,y+.080,z,w*.91,.032,.34,BONE)
	_box(x,y+.111,z,w,.038,.36,t)
	_box(x-w*.22,y+.077,z-.182,.020,.10,.026,PALE_GOLD)

func _display_hero(x:float,y:float,w:float,h:float,theme:int,instance:int,paint:Color)->void:
	var z:=13.06
	_panel(x,y,z+.15,w,h,Color("403e3e").lerp(paint,.36))
	_panel(x,y+h*.67,z+.14,w-.10,h*.29,paint.darkened(.16))
	_panel(x,y+.02,z-.27,w+.10,.081,BONE)
	var n:=maxi(2,floori(w/.47))
	var stride:=w/float(n)
	for i in n:
		var u:=x+(i+.5)*stride-w*.50
		if i>0:_panel(u-stride*.5,y,z-.29,.038,h,paint.lightened(.25))
		var col:Color=APOTHECARY[(i+theme+instance)%APOTHECARY.size()]
		match theme:
			0: # bread loaves, pies and shelf labels
				for j in 2:
					var yy:=y+.115+j*.60
					_m.cyl(_at(u,yy-.014,z-.055),.16,.15,.04,METAL,8,false)
					_box(u,yy+.045,z-.011,.26,.12,.25,Color("c58b58"))
					for t in 3:
						_stroke(_at(u-.075+t*.07,yy+.111,z-.10),_at(u-.05+t*.07,yy+.11,z+.06),.010,Color("f0c797"))
			1: # terra-cotta pots and individually painted flowers
				var yy:=y+.083
				_m.cyl(_at(u,yy+.08,z-.04),.10,.147,.16,Color("a36a56"),8,false)
				_m.cyl(_at(u,yy+.17,z-.04),.153,.153,.032,Color("cb9474"),8,false)
				for j in 5:
					var aim:=_at(u+(j-2.)*.035,yy+.39+(j%3)*.075,z-.08+(j%2)*.11)
					_stroke(_at(u,yy+.16,z-.04),aim,.014,Color("678e5a"))
					_m.cyl(aim,.048,.062,.040,col.lightened(.22),6,false)
					_m.cyl(aim+Vector3.UP*.018,.026,.021,.019,PALE_GOLD,6,false)
			2,8: # engraved star charts and clock medallions
				var yy:=y+.57+(i%2)*.17
				_coin(u,yy,z-.12,.155,.213,BRONZE)
				_coin(u,yy,z-.14,.137,.187,BONE)
				for j in 12:
					var th:=TAU*j/12.
					_stroke(_at(u+.112*cos(th),yy+.141*sin(th),z-.155),_at(u+.124*cos(th),yy+.161*sin(th),z-.155),.007,SLATE)
				if theme==8:
					_stroke(_at(u,yy,z-.164),_at(u-.042,yy+.104,z-.164),.010,INK)
					_stroke(_at(u,yy,z-.165),_at(u+.062,yy+.009,z-.165),.010,INK)
				else:
					_emblem(u,yy,z-.167,2,.097,SLATE)
				_box(u,yy-.26,z,.061,.17,.13,TIMBER)
			3: # leather-bound books, some laid flat on brass holders
				for j in 3:
					var xx:=u+(j-1)*.082
					var height:=.28+.065*((i+j+instance)%4)
					_box(xx,y+.075+height*.5,z-.013,.072,height,.20,col.darkened(j*.10))
					for k in [.16,.29]:
						_box(xx,y+.085+height*k,z-.122,.049,.018,.021,PALE_GOLD)
				for j in 3:_pile(u+.015*j,y+.76+j*.118,z-.05,.29-.02*j,col)
			4: # ceramic tea tins and cups
				_m.cyl(_at(u,y+.222,z-.01),.113,.132,.26,col,10,false)
				_m.cyl(_at(u,y+.358,z-.01),.140,.102,.045,METAL,10,false)
				_panel(u,y+.16,z-.149,.120,.113,PARCHMENT)
				_m.cyl(_at(u,y+.80,z-.06),.118,.124,.021,PARCHMENT,8,false)
				_m.cyl(_at(u,y+.85,z-.06),.061,.094,.084,col.lightened(.20),8,false)
			5: # tied bundles with paper address labels
				for j in 2:
					_pile(u,y+.10+j*.19,z-.03,.25,col.darkened(.11*j))
				_box(u+.018,y+.91,z-.031,.27,.19,.26,Color("bf9e72"))
				_box(u+.018,y+.912,z-.174,.038,.187,.025,Color("8a5a54"))
				_panel(u+.080,y+.89,z-.18,.081,.073,PARCHMENT)
			6: # real 3D tinted bottle shapes, necks, stoppers and labels
				_vial(u,y+.08,z-.005,.079+(i%2)*.024,.37+(i%3)*.063,col)
				_vial(u,y+.765,z-.015,.063+(i%2)*.011,.28+(i%3)*.059,col.lightened(.17))
			7: # brooms, bristles, binding and an angled handle
				var top:=_at(u+.14,y+h-.13,z-.045)
				var bot:=_at(u-.112,y+.29,z-.06)
				_stroke(bot,top,.022,DARKWOOD.lightened(.19))
				for j in 6:
					var toe:=_at(u-.18+j*.021,y+.123,z-.063+(j%2)*.054)
					_stroke(toe,bot,.012,Color("b29c72").lightened((j%3)*.10))
				_bead(u-.11,y+.277,z-.071,.053,BRONZE)
	for f in [.065,.71]:
		if theme not in [2,7,8] or f<.10:
			_box(x,y+f,z-.035,w,.067,.36,paint.darkened(.22))
			_panel(x,y+f-.017,z-.223,w,.032,PALE_GOLD)
	_panel(x,y+h,z-.277,w+.10,.10,paint.lightened(.27))
	for i in n:
		var t:=x+(i+.52)*stride-w*.5
		_stroke(_at(t-.085,y+h*.76,z-.329),_at(t+.033,y+h*.90,z-.329),.014,Color("a2babb"))

func _shop_window(x:float,y:float,w:float,h:float,id:int,paint:Color)->void:
	var k:=HERO.find(id)
	if k<0:
		super(x,y,w,h,id,paint)
		return
	_display_hero(x,y,w,h,k,_windows,paint)
	_windows+=1

func _sign(x:float,width:float,id:int,paint:Color)->void:
	if id not in HERO:super(x,width,id,paint)

func _plinth(x:float,y:float,p:Color)->void:
	var z:=12.47
	_box(x,y+.10,z,.48,.17,.39,STONE.darkened(.08))
	_m.cyl(_at(x,y+.295,z),.138,.219,.36,Color("a47252"),10,false)
	_m.cyl(_at(x,y+.475,z),.236,.236,.059,Color("c0926d"),10,false)
	_m.cyl(_at(x,y+.504,z),.211,.204,.026,DARKWOOD,8,false)
	for j in 9:
		var a:=TAU*j/9.
		var tip:=_at(x+cos(a)*(.16+(j%2)*.026),y+.68+float(j%3)*.065,z+sin(a)*.16)
		_stroke(_at(x,y+.501,z),tip,.019,Color("6a875b"))
		_m.cyl(tip,.035,.051,.06,p.lightened((j%4)*.085),6,false)

func _balcony_cast(x:float,y:float)->void:
	# Ornament on top of the existing side rails, never across the launch lip.
	var z:=10.03
	for iz in range(3):
		var zz:=8.86+iz*1.124
		# The previous crosses were hidden INSIDE the solid side wall.
		# Brass lancet finials are now seated on the coping instead.
		_m.cyl(_at(x,y+.957,zz),.093,.052,.11,PALE_GOLD,8,false)
	for s in [-1.0,1.0]:
		_box(x,y-.43,z+s*.93,.27,.22,.46,STONE)
		_box(x,y-.58,z+s*.93,.20,.13,.36,BRONZE)

func _awning(x:float,w:float,id:int,paint:Color)->void:
	if id not in HERO:
		super(x,w,id,paint)
		return
	var z:=11.68
	var n:=maxi(5,roundi(w/.30))
	for a in range(n):
		var l:=x-w*.5+w*float(a)/n
		var r:=l+w/n
		var c:=paint if a%3 else PARCHMENT
		for j in 4:
			var t0:=float(j)/4.
			var t1:=float(j+1)/4.
			var s0:=lerpf(12.69,z,t0)
			var s1:=lerpf(12.69,z,t1)
			var y0:=2.99-.39*t0+sin(PI*t0)*.094
			var y1:=2.99-.39*t1+sin(PI*t1)*.094
			_q(_at(l,y0,s0),_at(r,y0,s0),_at(r,y1,s1),_at(l,y1,s1),c.lightened((1.-t0)*.08))
		var yd:=2.60
		var tip:=_at((l+r)*.5,yd-.146,z-.013)
		_m.add_tri(_at(l,yd,z),_at(r,yd,z),tip,c.darkened(.10),false)
		_stroke(_at(l,yd,z-.012),tip,.011,BRONZE)
		_stroke(tip,_at(r,yd,z-.012),.011,BRONZE)
	_stroke(_at(x-w*.5,2.59,z-.017),_at(x+w*.5,2.59,z-.017),.021,IRON)

func _facade(width:float,h:float,id:int,paint:Color)->void:
	var k:=HERO.find(id)
	if k<0:
		super(width,h,id,paint)
		return
	var p:Color=PAINT[k]
	_windows=0
	super(width,h,id,p)
	var w:=minf(width*.68,4.03 if id in DECKS and id%2==0 else 4.95)
	_box(0.,3.739,11.642,w+.14,.538,.131,BRONZE)
	_atlas_sign(0.,3.741,11.573,w,.46,k)
	for x in [-.5*w,.5*w]:
		_bead(x,3.74,11.56,.056,PALE_GOLD)
	var bay_width:float=(width-.85-2.16)*.5
	var entry:=1 if id%5<3 else (0 if id%5==3 else 2)
	var edge:float=-(width-.85)*.5
	for j in range(3):
		var bay:=2.16 if j==entry else bay_width
		if j==entry and id!=47:
			_box(edge+bay*.5,1.087,13.005,1.43,.050,.12,METAL)
			for f in [-1.0,1.0]:
				var zz:float=edge+bay*.5+f*.87
				_box(zz,1.08,12.992,.167,.028,.14,STONE)
				_bead(zz,1.25,13.017,.059,PALE_GOLD)
		elif k in [0,1,4] and (j+(id%2))%3!=1:
			_plinth(edge+.26,.20,p)
		edge+=bay
	if id in DECKS and id not in [56,57]:
		for u in [-2.77,2.77]:_balcony_cast(u,4.6 if id%2==0 else 8.1)
	# Slender pilaster panels integrate the new storefronts into the stone frame.
	for s in [-1.,1.]:
		var u:float=s*(width*.5-.226)
		_panel(u,1.05,11.941,.17,2.01,STONE.darkened(.085))
		for y in [1.04,2.95]:_box(u,y,11.929,.25,.076,.137,IVORY)

func _landing_gallery()->void:
	super()
	# Same frame and existing openings as the guild platform.
	var center:=Vector3(237.5,_m.ground(237.5,35.0),35.0)
	_frame(center,Vector3(-85.,0.,40.).normalized())
	_box(0.,8.49,10.729,5.23,.536,.116,BRONZE)
	_atlas_sign(0.,8.49,10.664,5.10,.466,9)
	for s in [-1.,1.]:
		_globe(s*4.47,7.82,11.54)
		_balcony_cast(s*6.29,4.6)

func _bridge_dress()->void:
	super()
	var p:=Vector3(327.5,_m.ground(327.5,-13.5),-13.5)
	_frame(p,Vector3(95.,0.,-57.).normalized())
	# Exact segmentation as the original arch so the new skin matches it.
	# Mortar is a 6mm visual decal; no collision or change to supporting piers.
	var z_samples:Array[float]=[]
	for j in 25:z_samples.append(-cos(float(j)*PI/24.)*9.)
	z_samples.append_array([-7.,7.])
	z_samples.sort()
	for j in range(z_samples.size()-1):
		var za:float=z_samples[j]
		var zb:float=z_samples[j+1]
		var ya:=4.6+sqrt(maxf(0.,81.-za*za))-.006
		var yb:=4.6+sqrt(maxf(0.,81.-zb*zb))-.006
		var n:=8
		for i in n:
			var a:float=-2.80+5.60*i/n+.012
			var b:float=-2.80+5.60*(i+1)/n-.012
			var t:=.03 if (i+j)%2==0 else .055
			var tint:=Color("9c9381").lightened(t+((j*7+i)%5)*.018)
			_q(_at(a,lerpf(ya,yb,.019),lerpf(za,zb,.019)),_at(b,lerpf(ya,yb,.019),lerpf(za,zb,.019)),_at(b,lerpf(ya,yb,.981),lerpf(za,zb,.981)),_at(a,lerpf(ya,yb,.981),lerpf(za,zb,.981)),tint)
		for f in [-1.0,1.0]:
			var x:float=2.817*f
			for k in range(2):
				var h0:=4.6+sqrt(maxf(0.,81.-za*za))
				var h1:=4.6+sqrt(maxf(0.,81.-zb*zb))
				var y0:=maxf(h0+.69,11.82+k*1.08)
				var y1:=maxf(h1+.69,11.82+k*1.08)
				var cap:=12.83+k*1.03
				if (j+k)%2==0 and maxf(y0,y1)<cap:
					var c:Color=CREAMSTONE.lightened(.015+float(j%4)*.038)
					_q(_at(x,y0,lerpf(za,zb,.04)),_at(x,y1,lerpf(za,zb,.96)),_at(x,cap,lerpf(za,zb,.96)),_at(x,cap,lerpf(za,zb,.04)),c)
	for f in [-1.0,1.0]:
		var x:float=f*2.939
		# Central carved civic cartouche above the front of the arch.
		_m.cyl(_at(x,14.62,0.),.24,.24,.185,BRONZE,8,false)
		_box(x,13.98,0.,.175,.74,.85,CREAMSTONE)
		var w:=.30
		var a:=_at(x+f*.105,14.245,-w)
		var b:=_at(x+f*.105,14.245,w)
		var c:=_at(x+f*.105,13.985,w)
		var d:=_at(x+f*.105,13.985,-w)
		var tip:=_at(x+f*.105,13.737,0.)
		_q(a,b,c,d,Color("65748a"))
		_m.add_tri(d,c,tip,Color("65748a"),false)
		_stroke(_at(x+f*.118,13.882,0.),_at(x+f*.118,14.155,0.),.025,PALE_GOLD)
		_stroke(_at(x+f*.118,14.035,-.134),_at(x+f*.118,14.035,.134),.025,PALE_GOLD)

func build(m,data:Dictionary)->void:
	_signs=SurfaceTool.new()
	_signs.begin(Mesh.PRIMITIVE_TRIANGLES)
	super(m,data)
	var im:=Image.new()
	if im.load_png_from_buffer(FileAccess.get_file_as_bytes("res://r38_signs.png"))!=OK:
		push_error("R38 signage atlas missing")
		return
	im.generate_mipmaps()
	var mat:=StandardMaterial3D.new()
	mat.albedo_texture=ImageTexture.create_from_image(im)
	mat.emission_enabled=true
	mat.emission=Color.WHITE
	mat.emission_texture=mat.albedo_texture
	mat.emission_energy_multiplier=.12
	mat.roughness=.96
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var mesh:=MeshInstance3D.new()
	mesh.name="R38_Named_Shops"
	mesh.mesh=_signs.commit()
	mesh.material_override=mat
	mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.add_child(mesh)
	m.stats["r38_named_frontages"]=HERO.size()
	_signs=null
