extends Node3D
## T1–T3 • architectural shell dressing and academy quarters.
## Offline geometry, local visibility ranges, one material. No game-world collision registration.
const SURFACE=preload("res://r323_north.gdshader")
var host:Node3D
var palace:=ShaderMaterial.new()
var mat:ShaderMaterial
var phase:=0.0

func build(game:Node3D)->void:
	host=game
	name="R323_North"
	mat=ShaderMaterial.new()
	mat.shader=SURFACE
	palace.shader=preload("res://r324_north.gdshader")
	var stream:=FileAccess.open("res://r323_north.bin",FileAccess.READ)
	if not stream or stream.get_buffer(4).get_string_from_ascii()!="N24A":
		push_error("North mesh library missing")
		return
	var count:=stream.get_32()
	var tris:=0
	for i in count:
		var label:=stream.get_buffer(32).get_string_from_ascii()
		var limit:=stream.get_32()
		var raw_size:=stream.get_32()
		var compressed:=stream.get_32()
		var raw:=stream.get_buffer(compressed).decompress(raw_size,FileAccess.COMPRESSION_DEFLATE)
		if raw.size()!=raw_size:
			push_error("North mesh integrity failure "+label)
			return
		var arrays:=[]
		arrays.resize(Mesh.ARRAY_MAX)
		var offset:=0
		for slot in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_COLOR,Mesh.ARRAY_TEX_UV,Mesh.ARRAY_TEX_UV2,Mesh.ARRAY_INDEX]:
			# No classes or objects permitted in this numeric vertex format.
			arrays[slot]=raw.decode_var(offset,false)
			offset+=raw.decode_var_size(offset,false)
		tris+=int(arrays[Mesh.ARRAY_INDEX].size()/3.)
		var surface:=ArrayMesh.new()
		surface.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		var node:=MeshInstance3D.new()
		node.name=label
		node.mesh=surface
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.material_override=palace if label.begins_with("S24_") else mat
		node.visibility_range_end=float(limit)
		node.visibility_range_end_margin=12.
		add_child(node)
	host.v7_wonders.stats["r323_north"]={"batches":count,"triangles":tris,"parcels":["B0788","B0844","B0909","B0927"]}

func _physics_process(dt:float)->void:
	if not is_instance_valid(host) or not host.is_physics_processing() or not host.get("started"):return
	var q:Vector3=host.pos
	palace.set_shader_parameter("dusk",clampf(host.night_mix+.354*host.dusk_mix,0.,1.))
	if q.z>265. or absf(q.x)>532.:return
	if host.call("_can_walk"):
		phase=fposmod(phase+dt,TAU*40.)
		mat.set_shader_parameter("phase",phase)
	mat.set_shader_parameter("dusk",clampf(host.night_mix+.42*host.dusk_mix,0.,1.))
