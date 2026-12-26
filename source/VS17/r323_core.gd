extends Node3D
## Public faces and quays in the gaps between the earlier shopping streets.
## Metric positions projected on the 3.21 terrain and original plot envelopes.
## The original game retains all simulation, physics and roof-pad ownership.
const DECOR:=preload("res://r323_core.gdshader")
const GEOMETRY:="res://r323_core.bin"
var _host:Node
var _paint:ShaderMaterial
var _air:=0.
var _last:=-10.

func build(game:Node)->void:
	_host=game
	name="R323_SouthWardAndSidestreets"
	var source:=FileAccess.get_file_as_bytes(GEOMETRY)
	if source.size()<8:
		push_error("Missing public streets")
		return
	var raw:=source.slice(4).decompress(source.decode_u32(0),FileAccess.COMPRESSION_ZSTD)
	if raw.size()<8 or raw.decode_u32(0)!=0x43333233:
		push_error("Public streets file damaged")
		return
	var surfaces:=raw.decode_u32(4)
	var at:=8
	var count:=0
	_paint=ShaderMaterial.new()
	_paint.shader=DECOR
	for i in surfaces:
		var bx:=raw.decode_s32(at)
		var bz:=raw.decode_s32(at+4)
		var near_only:=raw.decode_u32(at+8)>0
		var vc:=raw.decode_u32(at+12)
		var ic:=raw.decode_u32(at+16)
		at+=20
		var data:Array=[]
		data.resize(Mesh.ARRAY_MAX)
		data[Mesh.ARRAY_VERTEX]=raw.slice(at,at+vc*12).to_vector3_array()
		at+=vc*12
		data[Mesh.ARRAY_NORMAL]=raw.slice(at,at+vc*12).to_vector3_array()
		at+=vc*12
		data[Mesh.ARRAY_TEX_UV]=raw.slice(at,at+vc*8).to_vector2_array()
		at+=vc*8
		data[Mesh.ARRAY_TEX_UV2]=raw.slice(at,at+vc*8).to_vector2_array()
		at+=vc*8
		data[Mesh.ARRAY_INDEX]=raw.slice(at,at+ic*4).to_int32_array()
		at+=ic*4
		var m:=ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
		count+=ic/3
		var block:=MeshInstance3D.new()
		block.name="Court_%d_%d_%s"%[bx,bz,"fittings" if near_only else "plaster"]
		block.mesh=m
		block.material_override=_paint
		block.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		block.visibility_range_end=121. if near_only else 232.
		block.visibility_range_end_margin=12.
		add_child(block)
	if at!=raw.size():push_error("Public streets loader lost alignment")
	_host.v7_wonders.stats["r323_core"]={"parcels":261,"fronts_and_returns":799,"incl_gables":298,"triangles":count,"batches":surfaces}
func _process(dt:float)->void:
	if not is_instance_valid(_paint) or not is_instance_valid(_host) or not _host.started:return
	if not _host.is_physics_processing() or not _host.call("_can_walk"):return
	var p:Vector3=_host.pos
	if p.z < -369. or p.z>685. or absf(p.x)>475.:return
	_air=fposmod(_air+dt,1024.)
	_paint.set_shader_parameter("breeze",_air)
	var light:=clampf(float(_host.night_mix)+.55*float(_host.dusk_mix),0.,1.)
	if absf(light-_last)>.001 or light!=_last and (light==1. or light==0.):
		_last=light
		_paint.set_shader_parameter("evening",light)
