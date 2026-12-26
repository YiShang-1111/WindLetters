extends "res://v23_game.gd"

const TRAVELLER:=preload("res://v25_traveller.gd")
var summer_gait:=TRAVELLER.new()

func _physics_process(dt:float) -> void:
	var old:=pos
	super._physics_process(dt)
	var active:=wardrobe.chosen==1 and wardrobe.loaded and not flying and not inspection and not air_rejoin.running and step_clock<0. and _can_walk() and gait.grounded and int(gait.state) in [0,1]
	var steer:=Vector3(float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),
		0.,float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W))).rotated(Vector3.UP,yaw)
	summer_gait.update(wardrobe.model,wardrobe.rig,avatar,pos,pos-old,steer,turning,dt,v7_ground,active)
