extends "res://v20_game.gd"

func _update_light(dt:float) -> void:
	super._update_light(dt)
	if not is_instance_valid(v13_wake) or not is_instance_valid(sun): return
	v13_wake.set_spray_ink(sun.global_basis.z.normalized(),int(day))
