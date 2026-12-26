extends "res://v32_game.gd"
const BLOOM := preload("res://v33_bloom.gd")
var meadow:Node3D
var flower_hint:=0
var basket_reads:=0
var sign_reads:=0

func _ready()->void:
	super._ready()
	meadow=BLOOM.new()
	meadow.land=land
	add_child(meadow)

func _near_basket()->bool:
	return Vector2(pos.x,pos.z).distance_to(Vector2(569.,-263.8))<4.5

func _near_notice()->bool:
	return pos.x>629.1 and pos.x<636.3 and absf(pos.z+261.)<4.8

func _unhandled_input(event:InputEvent)->void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode==KEY_E and _can_walk() and not flying and not inspection and absf(pos.y-v7_ground(pos.x,pos.z,pos.y))<.26:
		if _near_basket():
			basket_reads+=1
			_notify("花篮里有一束扎好的花。泥地上的脚印一路走进花丛，却没有折回来。")
			get_viewport().set_input_as_handled()
			return
		if _near_notice():
			sign_reads+=1
			_notify("边境告示：花束留在门外。若在原野见到有人招手，不必绕去折花。")
			get_viewport().set_input_as_handled()
			return
	super._unhandled_input(event)

func _physics_process(dt:float)->void:
	super._physics_process(dt)
	if not started or not is_instance_valid(meadow):return
	if Vector2(pos.x-565.,pos.z+261.).length_squared()<462.*462.:
		meadow.advance()
	if flying or not _can_walk() or inspection:return
	var label:=0
	if _near_basket():label=1
	elif _near_notice():label=3
	elif pos.x>598. and pos.x<626. and absf(pos.z+261.)<6.5:label=2
	if label==flower_hint:return
	flower_hint=label
	match label:
		1: _notify("路旁的花篮 · E 细看")
		2: _notify("风还吹过衣袖，路边的花却不再动了。")
		3: _notify("边境石门 · E 阅读告示")
