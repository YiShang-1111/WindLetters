extends RefCounted
## Fitted sloping roofs, shared native triangle and traversal data. The visual
## skin is fed by the same bake, not by a second copy of the old gabled shell.
static var shell:=FileAccess.get_file_as_bytes("res://r324_east_hulls.bin")
static func owns(idx:int)->bool:
	return idx>=0 and idx<1024 and shell.size()>=4096 and shell.decode_u32(idx*4)>0
static func apply_roof(city,idx:int)->void:
	var offset:=shell.decode_u32(idx*4)
	var n:=shell.decode_u32(offset)
	var m:=shell.decode_u32(offset+4)
	var boxes:=shell.decode_u32(offset+8)
	offset+=12
	var tri:=shell.slice(offset,offset+n*12).to_vector3_array()
	city._tris.append_array(tri)
	offset+=n*12
	var slopes:=shell.slice(offset,offset+m*4).to_int32_array()
	for j in slopes:
		city._reg_slope(tri[j*3],tri[j*3+1],tri[j*3+2])
	offset+=m*4
	for j in boxes:
		var poly:=shell.slice(offset,offset+32).to_vector2_array()
		city._reg_poly(poly,shell.decode_float(offset+32),shell.decode_float(offset+36),true)
		offset+=40
