extends Node3D
# Private full PMX model by 残月孤生, in metres, forward -Z.
const Tailor=preload("res://travelers.gd").Tailor
const GOLD:=Color("ffc879")
const RED:=Color("ad3c3d")
const INK:=Color("24304b")
const IVORY:=Color("fff2cb")
const HIDE:=Color("844637")
var skeleton:=Skeleton3D.new()
var paints:Array[ShaderMaterial]=[]
var broom:MeshInstance3D
var letter:MeshInstance3D
var rest:=PackedVector3Array()
var handle:Vector3
var left:Vector3
var spark:Array[MeshInstance3D]=[]
var receipt:MeshInstance3D

func _vectors(f:FileAccess,count:int,size:int)->Variant:
	var a:=var_to_bytes(PackedVector3Array() if size==3 else PackedVector2Array())
	a.encode_u32(4,count)
	a.append_array(f.get_buffer(count*4*size))
	return bytes_to_var(a)

func load_rider()->void:
	var f:=FileAccess.open("res://t06_rider.bin",FileAccess.READ)
	var bones:=f.get_32()
	var groups:=f.get_32()
	var skin:=Skin.new()
	skeleton.name="Amnesia"
	add_child(skeleton)
	for i in bones:
		var parent:=f.get_32()
		var p:=Vector3(f.get_float(),f.get_float(),f.get_float())
		rest.append(p)
		skeleton.add_bone("joint_"+str(i))
		var origin:=p
		if parent<i:
			skeleton.set_bone_parent(i,parent)
			origin-=rest[parent]
		skeleton.set_bone_rest(i,Transform3D(Basis.IDENTITY,origin))
		skin.add_bind(i,Transform3D(Basis.IDENTITY,-p))
	skeleton.reset_bone_poses()
	var mesh:=ArrayMesh.new()
	var costume:ImageTexture
	for i in groups:
		var slot:=f.get_32()
		var length:=f.get_32()
		var count:=f.get_32()
		var indices:=f.get_32()
		var surface:=costume
		if length>0:
			var img:=Image.new()
			if img.load_png_from_buffer(f.get_buffer(length))!=OK:push_error("T06 texture")
			var limit:=2048 if slot==7 else 1024
			if img.get_width()>limit:img.resize(limit,limit,Image.INTERPOLATE_BILINEAR)
			img.generate_mipmaps()
			surface=ImageTexture.create_from_image(img)
			if slot==7:costume=surface
		var a:=[]
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX]=_vectors(f,count,3)
		a[Mesh.ARRAY_NORMAL]=_vectors(f,count,3)
		a[Mesh.ARRAY_TEX_UV]=_vectors(f,count,2)
		a[Mesh.ARRAY_BONES]=f.get_buffer(count*16).to_int32_array()
		a[Mesh.ARRAY_WEIGHTS]=f.get_buffer(count*16).to_float32_array()
		a[Mesh.ARRAY_INDEX]=f.get_buffer(indices*4).to_int32_array()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
		var paint:=ShaderMaterial.new()
		paint.shader=preload("res://t06_courier.gdshader")
		paint.set_shader_parameter("tex",surface)
		paint.set_shader_parameter("mantle",slot==8)
		paint.set_shader_parameter("soft",slot==0)
		paints.append(paint)
		mesh.surface_set_material(i,paint)
	var model:=MeshInstance3D.new()
	model.name="Courier"
	model.mesh=mesh
	model.skin=skin
	model.skeleton=NodePath("..")
	model.custom_aabb=AABB(Vector3(-1.,-1.1,-1.),Vector3(2.,2.4,2.8))
	skeleton.add_child(model)
	_props()

func _prop(tag:String,t:Tailor,glow:=false)->MeshInstance3D:
	var part:=MeshInstance3D.new()
	part.name=tag
	part.mesh=t.bake()
	var paint:=StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo=true
	paint.vertex_color_is_srgb=true
	paint.cull_mode=BaseMaterial3D.CULL_DISABLED
	paint.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED if glow else BaseMaterial3D.SHADING_MODE_PER_PIXEL
	if not glow:
		paint.emission_enabled=true
		paint.emission=Color("17110e")
	part.material_override=paint
	add_child(part)
	return part

func _props()->void:
	var t:=Tailor.new()
	var tip:=Vector3(0.,.14,-1.04)
	var stem:=Vector3(0.,-.055,.635)
	t.band(tip,stem,.017,.026,HIDE,12)
	t.oval(tip,Vector3(.028,.027,.042),GOLD)
	for i in 3:
		var p:=tip.lerp(stem,.057+.056*i)
		t.rod(p,p+Vector3.BACK*.047,.0205,GOLD)
	var end:=Vector3(0.,.005,1.23)
	t.band(stem,end,.056,.147,Color("9a5536"),16,.75)
	for i in 26:
		var a:=TAU*i/26.
		var u:=Vector3(cos(a),sin(a)*.788,0.)
		var q:=end+u*(.148+.011*sin(i*1.48))+Vector3.BACK*(.052*sin(i*37.))
		t.band(stem+u*.042,q,.018,.022,[Color("ce8550"),Color("b96a3b"),Color("e7ac62")][i%3],6)
		t.band(q,q+Vector3.BACK*.082+u*.016,.021,.002,Color("d9944c"),6)
	t.band(stem-Vector3.BACK*.039,stem+Vector3.BACK*.173,.076,.114,INK,14,.85)
	for v:float in [0.,.16]:
		var b:=stem+Vector3.BACK*v
		t.band(b,b+Vector3.BACK*.02,.089+v*.203,.09+v*.203,GOLD,16,.86)
	# A saddlebag with a stamped envelope on either outward panel.
	for side:float in [-1.,1.]:
		var p:=Vector3(.173*side,-.211,.551)
		t.rod(Vector3(0.,-.028,.561),p+Vector3.UP*.081,.026,HIDE)
		t.block(p,Vector3(.152,.241,.30),HIDE)
		t.block(p+Vector3.UP*.057,Vector3(.166,.145,.314),RED)
		t.block(p+Vector3.RIGHT*side*.086,Vector3(.014,.115,.193),IVORY)
		for k:float in [-1.,1.]:
			var at:=p+Vector3.RIGHT*side*.096
			t.rod(at+Vector3(0.,.05,.09*k),at-Vector3.UP*.004,.007,HIDE)
		t.oval(p+Vector3.RIGHT*side*.104,Vector3(.009,.019,.019),GOLD)
	broom=_prop("PostBroom",t)
	t=Tailor.new()
	t.block(Vector3.ZERO,Vector3(.287,.187,.013),IVORY)
	for s:float in [-1.,1.]:
		for k:float in [-1.,1.]:
			t.rod(Vector3(.141*k,.092,.009*s),Vector3(0.,-.018,.009*s),.007,Color("c68444"))
			t.rod(Vector3(.141*k,-.092,.009*s),Vector3(.046*k,.007,.009*s),.004,Color("e4b874"))
		t.oval(Vector3(0.,-.016,s*.014),Vector3(.034,.034,.008),RED,12)
	letter=_prop("SealedLetter",t,true)
	for s:float in [-1.,1.]:
		for j in 3:
			var a:=Vector3(.167*s,.048-j*.05,0.)
			var b:=a+Vector3((.212-j*.056)*s,.072,0.)
			t.sheet(a,b,b-Vector3(.046*s,.045,0.),a-Vector3.UP*.029,GOLD)
	receipt=_prop("WingedSeal",t,true)
	receipt.top_level=true
	for j in 7:
		t=Tailor.new()
		for d:Vector3 in [Vector3.UP,Vector3.RIGHT,Vector3.BACK]:
			t.band(-d*.054,Vector3.ZERO,.0,.014,GOLD,5)
			t.band(Vector3.ZERO,d*.054,.014,.0,IVORY,5)
		spark.append(_prop("WaxLight"+str(j),t,true))

func _rot(i:int,x:float,y:=0.,z:=0.)->void:
	skeleton.set_bone_pose_rotation(i,Quaternion.from_euler(Vector3(x,y,z)))

func _point(bone:int,child:int,dir:Vector3)->void:
	var parent:=skeleton.get_bone_global_pose(skeleton.get_bone_parent(bone)).basis
	var q:=Quaternion((rest[child]-rest[bone]).normalized(),(parent.inverse()*dir).normalized())
	skeleton.set_bone_pose_rotation(bone,q)

func _reach(i:int,side:float,target:Vector3)->Vector3:
	var root:=skeleton.get_bone_global_pose(i).origin
	var d:=(target-root).normalized()
	var a:=rest[i+2].distance_to(rest[i])
	var b:=rest[i+4].distance_to(rest[i+2])
	var span:=clampf(root.distance_to(target),.08,a+b-.001)
	var h:=(a*a+span*span-b*b)/(2.*span)
	var elbow:=d*h+Vector3(side*.65,-.5,.72).slide(d).normalized()*sqrt(maxf(a*a-h*h,0.))
	_point(i,i+2,elbow)
	_point(i+2,i+4,d*span-elbow)
	return root+d*span

func act(t:float,speed:float,turn:float,offer:float,nod:float,rise:float,evening:float)->void:
	for m in paints:m.set_shader_parameter("evening",evening)
	var tilt:=-.085-.32*speed+.029*sin(t*3.)-.091*offer
	_rot(24,tilt*.41)
	_rot(25,tilt*.59,-offer*.17)
	_rot(27,-tilt*.48-.19*nod,turn*.56)
	_rot(28,-tilt*.34-.14*nod+rise*.14,turn*.31-.13*offer)
	for i in 2:
		var side:float=-1. if i==0 else 1.
		var b:=11+9*i
		_rot(b,1.12-.098*speed+.044*sin(t*3.+i),0.,side*.186)
		_rot(b-4,1.12-.098*speed+.044*sin(t*3.+i),0.,side*.186)
		_rot(b+1,-1.33-.27*speed+.088*sin(t*4.+i))
		_rot(b+2,.11-.056*sin(t*4.+i))
		var shoulder:=54+i*35
		var target:=Vector3(.035*side,.102,-.251-side*.047)
		if i==1:target=target.lerp(Vector3(.237,.394,-.518),offer)
		var hand:=_reach(shoulder,side,target)
		if i==1:handle=hand
		else:left=hand
		_point(shoulder+4,shoulder+14,Vector3(-side*.032,-.053,-.071).lerp(Vector3(.04,.056,-.078),offer if i==1 else 0.))
		for digit in [64,68,72,76]:
			for q in 3:_rot(digit+q+35*i,.0,.0,-side*.45*(1.-offer*i))
	for i in 7:
		var wing:=absf(i-3.)/3.
		_rot(127+i,-.994-.023*speed-tilt+.36*wing,0.,(3.-i)*.026)
		for j in range(1,8):
			_rot(127+i+7*j,-.045-.013*speed+.029*sin(t*4.-j*.5+i*.6),turn*.034,.013*sin(t*3.-j*.6))
	for i in 17:
		var front:=cos(TAU*i/17.)
		_rot(210+i,.53*front+.19,0.,-sin(TAU*i/17.)*.213)
		_rot(227+i,.26*front-.061*speed)
		_rot(244+i,.14*front+.046*sin(t*3.5+i*.35))
	for i in range(370,398,2):_rot(i,-.07*speed+.038*sin(t*4.+i))
