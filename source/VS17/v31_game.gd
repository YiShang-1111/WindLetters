extends "res://v30_game.gd"
## Read local travel notes without changing progression or the equipped broom.
var workshop_reads:=0
var old_town_hint:=0

func _unhandled_input(event:InputEvent)->void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode==KEY_E and _can_walk() and not flying and not inspection:
		if pos.x< -10.05 and pos.x> -13.8 and absf(pos.z+32.55)<1.81 and absf(pos.y-v7_ground(pos.x,pos.z,pos.y))<.23:
			workshop_reads+=1
			_notify("台上的留言：扫帚可寄放。赶路的魔女，记得把绑绳系牢。")
			get_viewport().set_input_as_handled()
			return
	super._unhandled_input(event)

func _physics_process(dt:float)->void:
	super._physics_process(dt)
	if not started or not _can_walk() or inspection or flying:return
	var picked:=0
	if absf(pos.x)<4.6 and pos.z< -22. and pos.z> -30.:picked=1
	elif pos.x< -10. and pos.x> -13.8 and absf(pos.z+32.55)<1.82:picked=2
	elif absf(pos.x)<4.5 and pos.z< -55. and pos.z> -62.:picked=3
	if picked==old_town_hint:return
	old_town_hint=picked
	match picked:
		1: _notify("老城 · 西侧蓝底扫帚牌是工坊，沿主街直走去市集")
		2: _notify("扫帚工坊 · E 查看台上的留言")
		3: _notify("中央街口 · 两侧是市集，直走到中央广场")
