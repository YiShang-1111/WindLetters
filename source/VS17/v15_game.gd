extends "res://v14_game.gd"

var v15_check:=false
var v15_tick:=0
var v15_walk:=0.
var v15_run:=0.
var v15_stop_start:=0.
var v15_stop_end:=0.
var v15_phase_distance:=0.
var v15_before:=0.
var v15_start:=Vector3.ZERO

func _ready() -> void:
	super._ready()
	v15_check="--footfall-smoke" in OS.get_cmdline_user_args()
	if v15_check:
		_begin()
		v7_start_valley()
		yaw=0.
		pitch=-.07
		v15_start=pos

func _physics_process(dt:float) -> void:
	if v15_check:
		_v15_keys()
	super._physics_process(dt)
	# Step from actual displacement/stance, never from held keys.
	var planted:=not flying and _can_walk() and not inspection and gait.grounded
	v14_cloth.footfall(contact_speed,float(gait.phase),float(gait.turn_follow),planted,dt)
	if v15_check:
		_v15_measure()

func _v15_keys() -> void:
	v15_tick+=1
	match v15_tick:
		8: qa_key(KEY_W,true)
		81: qa_key(KEY_SHIFT,true)
		151:
			qa_key(KEY_W,false)
			qa_key(KEY_SHIFT,false)
		215:
			qa_key(KEY_F,true)
		217:
			qa_key(KEY_F,false)
		224:
			qa_key(KEY_W,true)
			qa_key(KEY_SPACE,true)
		263:
			qa_key(KEY_SPACE,false)
		306: qa_key(KEY_W,false)

func _v15_measure() -> void:
	var material:Dictionary=v14_cloth.stats()
	match v15_tick:
		48: v15_before=float(material.stride_phase)
		72:
			v15_walk=float(material.stride_strength)
			v15_phase_distance=absf(angle_difference(v15_before,float(material.stride_phase)))
			assert(pos.distance_to(v15_start)>1.4 and v15_walk>.40 and v15_walk<.68 and v15_phase_distance>.8,"Walking contact drives a moderate sway in gait phase")
			assert(material.strength==0.,"Ground does not play flight wind")
		142:
			v15_run=float(material.stride_strength)
			assert(v15_run>v15_walk+.28 and float(material.stride_run)>.78,"Sprint must read livelier than a walk")
			assert(material.bound_surfaces==2 and int(material.brim_vertices)>0 and int(material.cape_vertices)>0,"Only source textile surfaces")
		163:
			v15_stop_start=float(material.stride_strength)
			assert(v15_stop_start>.15 and v15_stop_start<v15_run-.09,"Momentum eases out")
		197:
			v15_stop_end=float(material.stride_strength)
			assert(v15_stop_end<.02,"Stopping restores the shape")
		296:
			assert(flying and float(material.stride_strength)==0. and float(material.strength)>.24,"Flight effect retained apart from footsteps")
		315:
			print("FOOTFALL_V15_OK: walk %.3f run %.3f; stop %.3f → %.3f; phase delta %.2f; flight %.3f" % [v15_walk,v15_run,v15_stop_start,v15_stop_end,v15_phase_distance,material.strength])
			get_tree().quit()
