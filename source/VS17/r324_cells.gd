extends RefCounted
## Split old whole-city caster batches into spatially coherent render islands.
## No generated triangle is removed here. No runtime passes, script distance
## checks, shadow overrides, readbacks or scene changes while the camera moves.
## Each short contiguous run gets a bin by its first vertex. Culling uses the
## exact AABB of *all* its vertices, so tall spires and long arches stay safe.
static func publish(city:Node3D,label:String,vs:PackedVector3Array,ns:PackedVector3Array,cs:PackedColorArray,material:Material)->MeshInstance3D:
	if vs.size()<67500 or label=="R39_AtlasWorkshop":
		return _part(city,label,vs,ns,cs,material)
	var s:=186.
	if label in ["R315_PiazzaArt","R316_SouthernPassage","R37_EastArt","R310_WestQuay"]:s=91.
	elif label in ["R3_01_Defences","R3_08_Upper_Arcades"]:s=242.
	var cells:={}
	var start:=0
	var prev:=Vector2i.ZERO
	var stride:=18
	for i in range(0,vs.size(),stride):
		var v:=vs[i]
		var key:=Vector2i(floori((v.x+s*.43)/s),floori((v.z+s*.27)/s))
		if i>0 and key!=prev:
			_group(cells,prev,start,i,vs,ns,cs)
			start=i
		prev=key
	_group(cells,prev,start,vs.size(),vs,ns,cs)
	var main:MeshInstance3D
	var index:=0
	for key in cells:
		var c:Array=cells[key]
		if not main:main=_part(city,label,c[0],c[1],c[2],material)
		else:_part(main,"Sightline_%d_%d_%d"%[index,key.x,key.y],c[0],c[1],c[2],material)
		index+=1
	return main

static func _group(cells:Dictionary,key:Vector2i,lo:int,hi:int,vs:PackedVector3Array,ns:PackedVector3Array,cs:PackedColorArray)->void:
	if not cells.has(key):cells[key]=[vs.slice(lo,hi),ns.slice(lo,hi),cs.slice(lo,hi)]
	else:
		var dst:Array=cells[key]
		dst[0].append_array(vs.slice(lo,hi))
		dst[1].append_array(ns.slice(lo,hi))
		dst[2].append_array(cs.slice(lo,hi))

static func _part(parent:Node3D,label:String,vs:PackedVector3Array,ns:PackedVector3Array,cs:PackedColorArray,material:Material)->MeshInstance3D:
	var arrays:=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=vs
	arrays[Mesh.ARRAY_NORMAL]=ns
	arrays[Mesh.ARRAY_COLOR]=cs
	var m:=ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	m.surface_set_material(0,material)
	var item:=MeshInstance3D.new()
	item.name=label
	item.mesh=m
	parent.add_child(item)
	return item
