extends Node3D
## Keep one transform per hull and one per line; no per-frame mesh generation.
const BUILDER:=preload("res://r325_west_skiff.gd")
var vessels:Array[Node3D]=[]
var bases:Array[Vector3]=[]
var tilt:Array[float]=[]
var ties:Array[Node3D]=[]
var pins:Array[Vector3]=[]
var elapsed:=0.
var vertex_mat:=StandardMaterial3D.new()
var hawser:ArrayMesh
func _init()->void:
	vertex_mat.vertex_color_use_as_albedo=true
	vertex_mat.vertex_color_is_srgb=true
	vertex_mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	vertex_mat.roughness=.89
	hawser=BUILDER.new().line_mesh()
func _part(label:String,shape:Mesh)->MeshInstance3D:
	var piece:=MeshInstance3D.new()
	piece.name=label
	piece.mesh=shape
	piece.material_override=vertex_mat
	piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	piece.visibility_range_end=156.
	piece.visibility_range_end_margin=9.
	add_child(piece)
	return piece
func moor(at:Vector3,turn:float,red:bool,pin:Vector3)->void:
	var label:="Ochre" if red else "Verdigris"
	vessels.append(_part(label,BUILDER.new().hull_mesh(red)))
	ties.append(_part(label+"Line",hawser))
	bases.append(at)
	tilt.append(turn)
	pins.append(pin)
	_float_at(vessels.size()-1)
func _float_at(i:int)->void:
	var n:=vessels[i]
	var f:=elapsed*(.86+.19*i)+2.1*i
	n.position=bases[i]+Vector3(.031*sin(f*.91),.035*sin(f),.028*cos(f*.84))
	n.rotation=Vector3(.019*sin(f*.89),tilt[i]+.012*sin(f*.83),.032*cos(f*.92))
	var bow:Vector3=n.transform*BUILDER.BOW
	var line:=pins[i]-bow
	ties[i].transform=Transform3D(Basis(Vector3(line.z,0.,-line.x).normalized(),Vector3.UP,line),bow)
func _process(dt:float)->void:
	var cam:=get_viewport().get_camera_3d()
	# The container is at city origin, not at the pier!
	if cam==null or bases.is_empty() or cam.global_position.distance_squared_to(global_transform*bases[0])>34225.:return
	var host:=get_parent().get_parent()
	if host and host.has_method("_can_walk"):
		if not host.is_physics_processing() or not host.get("started") or not host.call("_can_walk"):return
	elapsed+=dt
	for i in vessels.size():_float_at(i)
