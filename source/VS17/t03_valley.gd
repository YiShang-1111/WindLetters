extends Node3D
# Geometry shares the terrain cache's coordinates. Only the two distant
# ridges are outside the playable area. Walking still uses the existing grid.
func _shape(f:FileAccess)->ArrayMesh:
	var nv:=f.get_32()
	var ni:=f.get_32()
	var a:=[]
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=f.get_buffer(nv*12).to_vector3_array()
	a[Mesh.ARRAY_NORMAL]=f.get_buffer(nv*12).to_vector3_array()
	a[Mesh.ARRAY_COLOR]=f.get_buffer(nv*16).to_color_array()
	a[Mesh.ARRAY_INDEX]=f.get_buffer(ni*4).to_int32_array()
	var data:=ArrayMesh.new()
	data.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	return data

func build(game:Node3D,ground:ShaderMaterial,grain:Texture2D)->void:
	name="T03_HighValley"
	var img:=Image.create_from_data(1089,1089,false,Image.FORMAT_R8,FileAccess.get_file_as_bytes("res://t03_roots.bin"))
	img.generate_mipmaps()
	ground.set_shader_parameter("t03_understory",ImageTexture.create_from_image(img))
	var f:=FileAccess.open("res://t03_valley.bin",FileAccess.READ)
	var forms:Array[ArrayMesh]=[]
	for i in 11:forms.append(_shape(f))
	var leaf:=ShaderMaterial.new()
	leaf.shader=preload("res://r326_heath.gdshader")
	for i in 2:
		var mountain:=MeshInstance3D.new()
		mountain.name="SouthRidge%d"%i
		mountain.mesh=_shape(f)
		var mat:=ShaderMaterial.new()
		mat.shader=preload("res://t03_crag.gdshader")
		mat.set_shader_parameter("grain",grain)
		mountain.material_override=mat
		mountain.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mountain)
	var count:=[0,0,0]
	for j in f.get_32():
		var k:=f.get_32()
		var n:=f.get_32()
		var a:=f.get_buffer(48*n).to_float32_array()
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=forms[k]
		mm.instance_count=n
		mm.buffer=a
		var node:=MultiMeshInstance3D.new()
		node.multimesh=mm
		node.name="Wood_%d_%d"%[k,j]
		node.material_override=leaf
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.extra_cull_margin=.22
		add_child(node)
		count[0 if k<5 else (1 if k<8 else 2)]+=n
		for i in range(0,n*12,12):
			var at:=Vector3(a[i+3],a[i+7],a[i+11])
			var h:=a[i+5]
			if k<5:game.land.add_solid(at,clampf(.035*h,.18,.56),h*.58)
			elif k>=8 and h>.62:game.land.add_solid(at,.57*Vector2(a[i],a[i+8]).length(),h*.92)
	assert(f.get_position()==f.get_length())
	f.close()
	game.v7_wonders.stats["t03_valley"]=count

