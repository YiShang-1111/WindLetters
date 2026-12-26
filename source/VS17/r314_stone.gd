extends RefCounted
## Only the sun-facing horizontal kits are receivers. Keep solid walls, landings'
## supporting structure, rails and buildings in the city's regular caster batch.
## All vertices use the original city-local coordinates (one unit = one metre).
const LIMESTONE := preload("res://r314_limestone.gdshader")
var surface := SurfaceTool.new()
static var material : ShaderMaterial

func _init()->void:
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)

func _vertex(p:Vector3,n:Vector3,kind:float,ao:float,spacing:Vector2)->void:
	surface.set_normal(n)
	surface.set_uv(Vector2(kind,ao))
	surface.set_uv2(spacing)
	surface.add_vertex(p)

func _quad(a:Vector3,b:Vector3,c:Vector3,d:Vector3,n:Vector3,kind:float,spacing:Vector2,near_light:=1.0,far_light:=1.0)->void:
	_vertex(a,n,kind,near_light,spacing)
	_vertex(b,n,kind,far_light,spacing)
	_vertex(c,n,kind,far_light,spacing)
	_vertex(a,n,kind,near_light,spacing)
	_vertex(c,n,kind,far_light,spacing)
	_vertex(d,n,kind,near_light,spacing)

func _trim(m,head:int)->void:
	m._verts.resize(head)
	m._norms.resize(head)
	m._colors.resize(head)

func floor_faces(m,head:int,veneer:=false)->void:
	# Capture tops after native geometry registration. Compact only visual buffers;
	# do not modify the collider triangles, floor lookup or stair queries.
	var write:=head
	for i in range(head,m._verts.size(),3):
		var n:Vector3=m._norms[i]
		if n.y>.99 or veneer:
			if n.y>-.99:
				for p in range(i,i+3):
					_vertex(m._verts[p],n,1.0 if veneer else 0.0,1.0,Vector2(1.22,.76) if veneer else Vector2(1.13,.68))
		else:
			for p in range(i,i+3):
				m._verts[write]=m._verts[p]
				m._norms[write]=m._norms[p]
				m._colors[write]=m._colors[p]
				write+=1
	_trim(m,write)

func incline(m,head:int)->void:
	# The hidden incline is still the original continuous physics surface.
	# It must not project a second shadow through the stonework.
	_trim(m,head)

func step(w:float,y:float,h:float,z:float,back:float,i:int)->void:
	var x:=w*.5
	var edge:=.016
	var s:=Vector2(1.82,float(i)+.5)
	var a:=Vector3(-x,y-h,z)
	var b:=Vector3(-x,y-edge,z)
	var c:=Vector3(-x,y,z-edge)
	var d:=Vector3(-x,y,back)
	var across:=Vector3(w,0.,0.)
	_quad(a,b,b+across,a+across,Vector3.BACK,3.,s,.83,.997)
	_quad(b,c,c+across,b+across,Vector3(0.,1.,1.).normalized(),3.,s,1.015,1.023)
	_quad(c,d,d+across,c+across,Vector3.UP,3.,s,1.01,.92)

func path(x:float,z:float,y:float,w:float,d:float,pw:float,pd:float)->void:
	var a:=Vector3(x-w*.5,y,z+d*.5)
	var b:=Vector3(x-w*.5,y,z-d*.5)
	var across:=Vector3(w,0.,0.)
	_quad(a,b,b+across,a+across,Vector3.UP,2.,Vector2(pw,pd))

func finish(m,label:String)->void:
	if material==null:
		var grain:=FastNoiseLite.new()
		grain.seed=3141215
		grain.frequency=.039
		grain.fractal_octaves=4
		var image:=grain.get_seamless_image(256,256,false,false,.18)
		image.generate_mipmaps()
		material=ShaderMaterial.new()
		material.shader=LIMESTONE
		material.set_shader_parameter("grain",ImageTexture.create_from_image(image))
	var mesh_node:=MeshInstance3D.new()
	mesh_node.name=label
	mesh_node.mesh=surface.commit()
	mesh_node.material_override=material
	mesh_node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.add_child(mesh_node)
