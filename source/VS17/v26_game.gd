extends "res://v26_ground_game.gd"

const SEATED:=preload("res://v26_seated.gd")
var sitting:=SEATED.new()
var r325_contact:=preload("res://r325_contact.gd").new()
var t09:=preload("res://t09_mount.gd").new()

func _toggle_flight()->void:
	if inspection or air_rejoin.running or step_clock>=0. or (just_caught and flying):
		super._toggle_flight()
		return
	var level:=v7_ground(pos.x,pos.z,pos.y)
	if not flying:
		var standing:=gait.grounded and absf(pos.y-level)<.16
		super._toggle_flight()
		if standing and flying:t09.begin(self,true,level)
	elif t09.phase==t09.DOWN:
		t09.begin(self,true,level)
		_notify("继续骑乘")
	elif pos.y-level>4.8 or (float(land.terrain_height(pos.x,pos.z))<-.30 and v7_special_floor(pos.x,pos.z,pos.y)<.33):
		super._toggle_flight()
		if air_rejoin.running:t09.stop()
	elif t09.preflight(self,level):
		t09.begin(self,false,level)
	else:
		_notify("落点被挡住了 · 换个位置再落地")

func _sweep_flight(dt:float)->void:
	if t09.active():
		t09.sweep(self,dt)
	else:
		super._sweep_flight(dt)

func _move(dt:float)->void:
	super._move(dt)
	if t09.landing_requested:
		super._toggle_flight()
		if not flying:t09.settled(self)
		else:t09.stop()

func _start_air_rejoin(level:float)->bool:
	# Never preflight the free broom from the rider's temporary display
	# correction, even if F is pressed in the middle of changing seats.
	var source:=r325_contact._shaft
	if not is_instance_valid(source) or source!=avatar.get("broom"):
		return super._start_air_rejoin(level)
	var shown:=source.transform
	source.transform=r325_contact._native
	var begun:=super._start_air_rejoin(level)
	source.transform=shown
	return begun

func _physics_process(dt:float) -> void:
	r325_contact.clear()
	t09.clear()
	if t09.phase!=t09.OFF and (air_rejoin.running or inspection or t09.active()!=flying or pos.distance_squared_to(t09.last)>1.):
		t09.stop()
	super._physics_process(dt)
	sitting.update(self,dt)
	if _can_walk() and not inspection:t09.pose(self,dt)
	r325_contact.apply(self)
