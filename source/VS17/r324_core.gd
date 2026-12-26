extends Node3D
## Static city and close quarters. One material, independent near shadow ranges. City geometry has no physics or player hooks.
const DECOR:=preload("res://r324_core.gdshader")
const GEOMETRY:="res://r324_core.bin"
var _host:Node
var _market13:=ShaderMaterial.new()
var _paint:ShaderMaterial

var _last:=-10.

func build(game:Node)->void:
	_host=game
	name="R324_MarketAndMansards"
	var old:=game.get_node_or_null("R323_SouthWardAndSidestreets")
	if old!=null:
		for b in old.get_children():
			if b is MeshInstance3D:
				b.visibility_range_end=84. if str(b.name).ends_with("fittings") else 142.
				b.visibility_range_end_margin=9.
	var source:=FileAccess.get_file_as_bytes(GEOMETRY)
	if source.size()<8:
		push_error("Missing public streets")
		return
	var raw:=source.slice(4).decompress(source.decode_u32(0),FileAccess.COMPRESSION_ZSTD)
	if raw.size()<8 or raw.decode_u32(0)!=0x43333234:
		push_error("Public streets file damaged")
		return
	var surfaces:=raw.decode_u32(4)
	var at:=8
	var count:=0
	_paint=ShaderMaterial.new()
	_paint.shader=DECOR
	_paint.set_shader_parameter("pigment14",preload("res://pigment14.gd").obtain(game))
	for i in surfaces:
		var bx:=raw.decode_s32(at)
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
		block.name=["CrownAndClock","SouthRoofs","CrownDistantWindows","SouthDistantWindows","MarketRing"][bx] if bx<5 else "R326_Journal_%02d"%bx
		block.mesh=m
		if bx==4:
			_market13.shader=preload("res://market13.gdshader")
			block.material_override=_market13
		else:block.material_override=_paint
		block.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# Match low-frequency window reach to the new clear-day horizon.
		# Roof ornament and market are separately budgeted.
		block.visibility_range_end=2820. if bx==2 or bx==3 else (1510. if bx<2 else 1280.)
		block.visibility_range_end_margin=83.
		if bx>=5:
			# Only near architectural relief casts. The old continuous facade,
			# skyline and roofs remain visible independently in the distance.
			block.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			block.visibility_range_end=175.
			block.visibility_range_end_margin=12.
		add_child(block)
	if at!=raw.size():push_error("Public streets loader lost alignment")
	_host.v7_wonders.stats["r324_core"]={"batches":surfaces,"triangles":count}
func _process(_delta:float)->void:
	if not is_instance_valid(_host) or not is_instance_valid(_paint):return
	var l:=clampf(float(_host.night_mix)+.58*float(_host.dusk_mix),0.,1.)
	if absf(l-_last)>.003 or ((l==1. or l==0.) and l!=_last):
		_last=l
		_paint.set_shader_parameter("lamps",l)
		_market13.set_shader_parameter("lamps",l)
	_market13.set_shader_parameter("stone16",_host.painted_light and _host.started)
	var actor:Vector3=_host.pos
	var range13:=Vector2(actor.x,actor.z-66.).length_squared()
	var active13:bool=_host.started and not _host.inspection and not _host.map_open and actor.y<28. and range13<3600. and range13>324.
	var delta:float=_host.cam.global_position.distance_to(actor)
	if active13 and delta<15.:
		_market13.set_shader_parameter("focus13",Vector4(actor.x,actor.y+1.12,actor.z,1.))
	else:_market13.set_shader_parameter("focus13",Vector4.ZERO)

