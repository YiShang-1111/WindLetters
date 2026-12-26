extends "res://v26_game.gd"

var air_field:=preload("res://t13_air.gd").new()
var attention:=preload("res://t14_attention.gd").new()
var hair:=preload("res://v28_hair.gd").new()

func _physics_process(dt:float) -> void:
	attention.restore()
	air_field.restore()
	hair.unpose()
	super._physics_process(dt)
	air_field.update(self,dt)
	attention.update(self,dt)
	hair.update(self,dt)
