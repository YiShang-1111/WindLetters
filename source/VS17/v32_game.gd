extends "res://v31_game.gd"
## The local letter is a visit, never a new quest or a save migration.
var hall_reads:=0
var square_hint:=0

func _near_letters()->bool:
	return pos.x> -19.4 and pos.x< -14.86 and pos.z> -92.28 and pos.z< -89.49 and absf(pos.y-v7_ground(pos.x,pos.z,pos.y))<.24

func _unhandled_input(event:InputEvent)->void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode==KEY_E and _can_walk() and not flying and not inspection:
		if _near_letters():
			hall_reads+=1
			_notify("钟厅便笺：钟响第三声前，给南风旅店的信放左边。还没想好寄给谁，就带它去下一座城吧。")
			get_viewport().set_input_as_handled()
			return
	super._unhandled_input(event)

func _physics_process(dt:float)->void:
	super._physics_process(dt)
	if not started or not _can_walk() or inspection or flying:return
	var mark:=0
	if _near_letters():mark=3
	elif pos.x> -19.18 and pos.x< -15.08 and pos.z< -82.15 and pos.z> -89.8:mark=2
	elif pos.x> -11. and pos.x< -.8 and pos.z< -70.3 and pos.z> -78.6:mark=1
	if mark==square_hint:return
	square_hint=mark
	match mark:
		1: _notify("璃钟广场 · 钟塔西侧的柱廊通往阅信室")
		2: _notify("钟厅 · 穿过拱门，阅信桌就在前面")
		3: _notify("阅信桌 · E 阅读便笺")
