extends "res://v33_game.gd"
var ruin_hint:=0
var ruin_well_reads:=0
var ruin_hall_reads:=0

func _near_well()->bool:
	return pos.x>412.3 and pos.x<415.65 and pos.z> -527.1 and pos.z< -520.5

func _near_ember_table()->bool:
	return absf(pos.x-410.)<2.84 and pos.z> -586.0 and pos.z< -582.9

func _unhandled_input(event:InputEvent)->void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode==KEY_E and _can_walk() and not flying and not inspection and absf(pos.y-v7_ground(pos.x,pos.z,pos.y))<.26:
		if _near_well():
			ruin_well_reads+=1
			_notify("巡夜便笺：今夜，井边不再点灯。要是还有旅人，就往北走，王城的门没有锁。")
			get_viewport().set_input_as_handled()
			return
		if _near_ember_table():
			ruin_hall_reads+=1
			_notify("炉边的信：如果你来时街上没有人，请自己生火。桌上的另一套餐具，不必收起来。")
			get_viewport().set_input_as_handled()
			return
	super._unhandled_input(event)

func _physics_process(dt:float)->void:
	super._physics_process(dt)
	if not started or flying or inspection or not _can_walk():return
	var mark:=0
	if _near_ember_table():mark=4
	elif absf(pos.x-410.)<5.4 and pos.z< -569. and pos.z> -582.8:mark=3
	elif _near_well():mark=2
	elif absf(pos.x-410.)<4.2 and pos.z< -505. and pos.z> -517.:mark=1
	if mark==ruin_hint:return
	ruin_hint=mark
	match mark:
		1: _notify("废墟之国 · 沿无人街道向北，王城仍在")
		2: _notify("废井 · E 查看巡夜便笺")
		3: _notify("王城 · 门开着，里面有烛光")
		4: _notify("长桌 · E 阅读炉边的信")
