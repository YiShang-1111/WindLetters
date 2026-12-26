extends Node3D
## Static south relief in six shared meshes. Only the woody trunk is solid;
## verges never stop the walker, and a broom may brush the crown.
const LEAF:=preload("res://r326_heath.gdshader")

func build(g:Node3D)->void:
	name="R326_SouthPasture"
	var f:=FileAccess.open("res://r326_hillside.bin",FileAccess.READ)
	if not f:return
	var forms:Array[ArrayMesh]=[]
	for k in 6:
		var n:=f.get_32()
		var indices:=f.get_32()
		var data:=[]
		data.resize(Mesh.ARRAY_MAX)
		data[Mesh.ARRAY_VERTEX]=f.get_buffer(n*12).to_vector3_array()
		data[Mesh.ARRAY_NORMAL]=f.get_buffer(n*12).to_vector3_array()
		data[Mesh.ARRAY_COLOR]=f.get_buffer(n*16).to_color_array()
		data[Mesh.ARRAY_INDEX]=f.get_buffer(indices*4).to_int32_array()
		var shape:=ArrayMesh.new()
		shape.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
		forms.append(shape)
	var mats:Array[ShaderMaterial]=[]
	for distance in [0.,312.,92.]:
		var m:=ShaderMaterial.new()
		m.shader=LEAF
		m.set_shader_parameter("retreat",distance)
		mats.append(m)
	var n_batches:=f.get_32()
	for j in n_batches:
		var k:=f.get_32()
		var n:=f.get_32()
		var a:=f.get_buffer(n*48).to_float32_array()
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=forms[k]
		mm.instance_count=n
		mm.buffer=a
		var node:=MultiMeshInstance3D.new()
		node.name="Lea_%02d_%03d"%[k,j]
		node.multimesh=mm
		node.extra_cull_margin=.25
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.material_override=mats[0 if k<3 else (1 if k==3 else 2)]
		if k>=3:node.visibility_range_end=365. if k==3 else 125.
		add_child(node)
		if k>=3:continue
		for i in range(0,n*12,12):
			var base:=Vector3(a[i+3],a[i+7],a[i+11])
			var h:=a[i+5]
			g.land.add_solid(base,clampf(h*.038,.165,.53),h*.61)
	f.close()
