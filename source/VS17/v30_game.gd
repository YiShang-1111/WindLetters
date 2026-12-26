extends "res://v29_game.gd"
## Local cues for the South Arrivals. Do not mutate progression or saves.
var arrival_tip:=0
var arrival_desk_visits:=0

func _unhandled_input(event:InputEvent)->void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode==KEY_E and _can_walk() and not flying and not inspection:
		if pos.x>=15.75 and pos.x<19.3 and absf(pos.z-24.)<1.85 and absf(pos.y-v7_ground(pos.x,pos.z,pos.y))<.22:
			arrival_desk_visits+=1
			_notify("南风旅店 · 远道来的旅人，先歇一歇吧。")
			get_viewport().set_input_as_handled()
			return
	super._unhandled_input(event)

func _physics_process(dt:float)->void:
	super._physics_process(dt)
	if not started or not _can_walk() or inspection:return
	var next:=0
	if absf(pos.x)<8. and pos.z>19. and pos.z<37. and flying:
		if pos.y-v7_ground(pos.x,pos.z,pos.y)<16.:next=1
	elif not flying:
		if absf(pos.x)<7. and absf(pos.z-24.)<6.:next=2
		elif pos.x>15.7 and pos.x<19.45 and absf(pos.z-24.)<1.8:next=3
	if next!=arrival_tip:
		arrival_tip=next
		match next:
			1: _notify("南风降落场 · Ctrl 降低，贴近地面后按 F")
			2: _notify("南风降落场 · 往东，挂扫帚牌的是旅店")
			3: _notify("南风旅店 · E 和柜台打招呼")
