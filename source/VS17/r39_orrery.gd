extends Node3D

func _process(dt:float)->void:
	# No simulation or proximity work while outside the workshop.
	var cam:=get_viewport().get_camera_3d()
	if cam==null or cam.global_position.distance_squared_to(global_position)>560.:return
	rotate_y(dt*.28)
	var child:=get_child(2) as Node3D
	if child!=null:child.rotate_x(dt*.13)
