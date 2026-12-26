extends Node3D
## Windward ward. Measured native lofts and a culled guild art pass.
## Native loft shapes enter the city during _urban, not from this visual batch.
const SURFACE:=preload("res://r323_east.gdshader")
var host:Node3D
var material:=ShaderMaterial.new()
var _light:float=-1.
var _elapsed:float=0.

func build(game:Node3D)->void:
	name="R323_East"
	host=game
	var file:=FileAccess.open("res://r323_east_mesh.bin",FileAccess.READ)
	if file==null:
		push_error("R323 east mesh missing")
		return
	var raw_size:=file.get_32()
	var raw:=file.get_buffer(file.get_length()-4).decompress(raw_size,FileAccess.COMPRESSION_DEFLATE)
	if raw.size()!=raw_size or raw.decode_u32(0)!=324:
		push_error("R323 east mesh data invalid")
		return
	var im:=Image.new()
	if im.load_png_from_buffer(FileAccess.get_file_as_bytes("res://r323_east_sheet.png"))!=OK:
		push_error("R323 east guild patterns unavailable")
		return
	im.generate_mipmaps()
	material.shader=SURFACE
	material.set_shader_parameter("patterns",ImageTexture.create_from_image(im))
	var craft:=Image.new()
	if craft.load_png_from_buffer(FileAccess.get_file_as_bytes("res://r324_east_craft.png"))!=OK:
		push_error("R324 east relief sheet unavailable")
		return
	craft.generate_mipmaps()
	material.set_shader_parameter("craft",ImageTexture.create_from_image(craft))
	var cell_count:=raw.decode_u32(4)
	var at:=8
	for code in cell_count:
		var cx:=raw.decode_s32(at)
		var cz:=raw.decode_s32(at+4)
		var tier:=raw.decode_s32(at+8)
		var n:=raw.decode_u32(at+12)
		var elements:=raw.decode_u32(at+16)
		at+=20
		var arr:=[]
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX]=raw.slice(at,at+12*n).to_vector3_array()
		at+=12*n
		arr[Mesh.ARRAY_NORMAL]=raw.slice(at,at+12*n).to_vector3_array()
		at+=12*n
		arr[Mesh.ARRAY_TEX_UV]=raw.slice(at,at+8*n).to_vector2_array()
		at+=8*n
		arr[Mesh.ARRAY_TEX_UV2]=raw.slice(at,at+8*n).to_vector2_array()
		at+=8*n
		arr[Mesh.ARRAY_INDEX]=raw.slice(at,at+4*elements).to_int32_array()
		at+=4*elements
		var mesh:=ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
		var group:=MeshInstance3D.new()
		group.name="East_%d_%d_%d"%[cx,cz,tier]
		group.mesh=mesh
		group.material_override=material
		group.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if tier==3 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		group.visibility_range_end=0. if tier==0 or tier==3 else (178. if tier==1 else 83.)
		group.visibility_range_end_margin=12.
		add_child(group)
	if at!=raw.size():push_error("R323 incomplete eastern batch stream")
	_refresh()

func _refresh()->void:
	var v:=clampf(float(host.night_mix)+.55*float(host.dusk_mix),0.,1.)
	if absf(v-_light)>.004:
		material.set_shader_parameter("evening",v)
		_light=v

func _process(delta:float)->void:
	_elapsed+=delta
	if _elapsed<.117 or not is_instance_valid(host):return
	_elapsed=0.
	_refresh()
