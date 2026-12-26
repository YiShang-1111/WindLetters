extends "res://v35_game.gd"
const SCHOOL_ROUTE := preload("res://v36_academy.gd")
var school_next:=0
var school_finishes:=0
var school_pages:=0
var school_hint:=0

func _academy_desk()->bool:
	return pos.x>786.55 and pos.x<793.32 and pos.z> -514.0 and pos.z< -510.85

func _unhandled_input(event:InputEvent)->void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode==KEY_E and _can_walk() and not flying and not inspection and absf(pos.y-v7_ground(pos.x,pos.z,pos.y))<.26:
		if _academy_desk():
			school_pages+=1
			_notify("练习记录：下一次从南面的风环开始。别只盯着环，看看屋顶上的风从哪边吹。")
			get_viewport().set_input_as_handled()
			return
	super._unhandled_input(event)

func _physics_process(dt:float)->void:
	var before:Vector3=pos
	super._physics_process(dt)
	if not started or not _can_walk() or inspection:return
	var district:=absf(pos.x-778.)<79. and pos.z< -394. and pos.z> -566.
	if not district:
		school_next=0
		school_hint=0
		return
	if flying:
		_cross_course(before,pos)
		return
	school_next=0
	var mark:=0
	if _academy_desk():mark=2
	elif absf(pos.x-778.)<6.7 and absf(pos.z+516.4)<6.2:mark=1
	if mark==school_hint:return
	school_hint=mark
	match mark:
		1: _notify("魔法学校 · 东侧廊厅可查看练习记录")
		2: _notify("廊厅长桌 · E 查看练习记录")

func _cross_course(a:Vector3,b:Vector3)->void:
	# Test the swept segment, so a fast frame cannot skip a hoop. Only
	# northbound crossings count, and completing the route is optional.
	if b.z>=a.z:return
	for i in SCHOOL_ROUTE.COURSE.size():
		var gate:Vector3=SCHOOL_ROUTE.COURSE[i]
		if a.z<gate.z or b.z>=gate.z:continue
		var p:=a.lerp(b,(gate.z-a.z)/(b.z-a.z))
		if Vector2(p.x-gate.x,p.y-gate.y).length()>SCHOOL_ROUTE.RING_RADIUS-.72:
			if i==school_next:school_next=0
			continue
		if i==0:school_next=0
		if i!=school_next:continue
		school_next+=1
		if school_next==SCHOOL_ROUTE.COURSE.size():
			school_finishes+=1
			school_next=0
			_notify("屋顶练习线 · 3/3 通过。前方蓝色菱形是庭院降落点。")
		else:
			_notify("屋顶练习线 · %d/3"%school_next)
