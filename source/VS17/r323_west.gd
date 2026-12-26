extends Node3D
## The west quarter, surveyed on the actual terrain cache. All billows are visual:
## the R3 houses, roof ramps, gameplay, floor and collision streams stay authoritative.
const MODELLING:=preload("res://r323_west.scn")
const COLOR_WASH:=preload("res://r323_west.gdshader")
var leafy:=ShaderMaterial.new()
var close_mat:=ShaderMaterial.new()
var game:Node3D
var fabric:=ShaderMaterial.new()
var phase:=0.
var last_dusk:=-1.

func build(g:Node3D)->void:
	name="R323_WesternCanals"
	game=g
	var district:=MODELLING.instantiate()
	fabric.shader=COLOR_WASH
	var raw:=FileAccess.get_file_as_bytes("res://r324_west_pigment.bin").decompress(1024*1024*4,FileAccess.COMPRESSION_DEFLATE)
	var atlas:=Image.create_from_data(1024,1024,false,Image.FORMAT_RGBA8,raw)
	atlas.generate_mipmaps()
	var tincture:=ImageTexture.create_from_image(atlas)
	fabric.set_shader_parameter("pigment",tincture)
	leafy.shader=preload("res://r324_west_tree.gdshader")
	leafy.set_shader_parameter("pigment",tincture)
	var trim:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://t04_trim.json"))
	var retired:=0
	for patch in district.get_children():
		# Only the three indexed batches carrying the previous roof
		# skins are re-indexed. Preserve the packed scene and its atlas.
		var key:=String(patch.name)
		if trim.has(key):
			var surf:Array=patch.mesh.surface_get_arrays(0)
			var original:PackedInt32Array=surf[Mesh.ARRAY_INDEX]
			var record:Array=trim[key]
			if original.size()!=int(record[0]):
				push_error("Unexpected western batch "+key)
				continue
			var kept:=PackedInt32Array()
			var begin:=0
			for k in record[1]:
				var stop:=int(k)*3
				if stop>begin:kept.append_array(original.slice(begin,stop))
				begin=stop+3
				retired+=1
			kept.append_array(original.slice(begin))
			surf[Mesh.ARRAY_INDEX]=kept
			var revised:=ArrayMesh.new()
			revised.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,surf)
			patch.mesh=revised
		patch.material_override=leafy if String(patch.name).ends_with("_3") else fabric
	game.v7_wonders.stats["t04_removed"]=retired
	add_child(district)
	_fitted_joinery(g.v7_wonders)
	game.v7_wonders.stats["r323_west"]={"parcels":266,"previous":22,"patches":district.get_child_count()}
	_update(0.)

func _update(dt:float)->void:
	phase=fmod(phase+dt,TAU*100.)
	var dusk:=clampf(float(game.night_mix)+.56*float(game.dusk_mix),0.,1.)
	if absf(dusk-last_dusk)>.002:
		last_dusk=dusk
		fabric.set_shader_parameter("evening",dusk)
		leafy.set_shader_parameter("evening",dusk)
		close_mat.set_shader_parameter("evening",dusk)
	fabric.set_shader_parameter("breeze",phase)
	leafy.set_shader_parameter("breeze",phase)

func _physics_process(dt:float)->void:
	if not is_instance_valid(game) or not game.is_physics_processing() or not game.started:return
	_update(dt)

func _fitted_joinery(city:Node3D)->void:
	var near_district:=preload("res://r326_west_relief.scn").instantiate()
	close_mat.shader=preload("res://r326_west_relief.gdshader")
	for piece in near_district.get_children():piece.material_override=close_mat
	add_child(near_district)
	var stream:=FileAccess.open("res://r326_west_bounds.bin",FileAccess.READ)
	var measured:=0
	while stream.get_position()+40<=stream.get_length():
		var poly:=stream.get_buffer(32).to_vector2_array()
		var bottom:=stream.get_float()
		var head:=stream.get_float()
		# The thin jamb sections supplement the existing shell. They do not
		# introduce any flat floors above exterior walls or on the landing pads.
		var lo:=poly[0].min(poly[1]).min(poly[2]).min(poly[3])
		var hi:=poly[0].max(poly[1]).max(poly[2]).max(poly[3])
		city._cells(lo-Vector2.ONE*.33,hi+Vector2.ONE*.33,[0,poly,bottom,head],city._solid)
		measured+=1
	stream.close()
	city.stats["r326_west_joinery"]={"surfaces":near_district.get_child_count(),"fitted_edges":measured}
