extends Node3D
var vessels:Array[Node3D]=[]
var bases:Array[Vector3]=[]
var tilt:Array[float]=[]
var elapsed:=0.

func _process(dt:float)->void:
	var cam:=get_viewport().get_camera_3d()
	if cam==null or cam.global_position.distance_squared_to(global_position)>56500.:return
	elapsed+=dt
	for i in vessels.size():
		var n:=vessels[i]
		var f:=elapsed*(.86+.19*i)+2.1*i
		n.position=bases[i]+Vector3(.045*sin(f*.91),.052*sin(f),.040*cos(f*.84))
		n.rotation=Vector3(.023*sin(f*.89),tilt[i]+.013*sin(f*.83),.046*cos(f*.92))
