extends "res://v10_game.gd"

const MEADOW_DETAIL := preload("res://v11_foliage.gd")
var meadow_detail:Node3D
var plants_qa := false

func _ready() -> void:
	super._ready()
	meadow_detail = MEADOW_DETAIL.new()
	meadow_detail.name = "Distance-managed meadow flora"
	add_child(meadow_detail)
	plants_qa = "--foliage-smoke" in OS.get_cmdline_user_args()
	if plants_qa:
		_validate_meadow.call_deferred()

func _physics_process(dt:float) -> void:
	super._physics_process(dt)
	if not plants_qa and is_instance_valid(cam):
		# This is the inherited per-frame rider hook (v13/v22/v23), even when
		# no legacy meadow is built. Sample real displacement before v14+ pose.
		_update_meadow(cam.global_position,pos,flying,dt)

func _update_meadow(_eyepoint:Vector3,_boots:Vector3,_mounted:bool,_dt:float) -> void:
	# R3 has its own scenery. Do not construct, query or update the old meadow.
	pass

func _validate_meadow() -> void:
	var at := Vector3(35.,land.height_at(35.,676.),676.)
	for i in 100:
		_update_meadow(at+Vector3(2,2,7),at,false,1./60.)
	var nearby:Dictionary=meadow_detail.stats()
	assert(int(nearby.get("visible_count",-1))>50,"Visible plants must appear on the meadow")
	assert(int(land.v11_ground_cover_stats().enabled_groups)>0,"Legacy ground cover should be enabled")
	var midway:=at+Vector3.UP*18.
	for i in 90:
		_update_meadow(midway+Vector3(3,4,6),midway,true,1./60.)
	var half:Dictionary=meadow_detail.stats()
	assert(float(half.altitude_fade)<.99 and float(half.altitude_fade)>0.,"Climb should fade progressively")
	var far:=at+Vector3.UP*105.
	for i in 130:
		_update_meadow(far+Vector3(3,4,6),far,true,1./60.)
	var high:Dictionary=meadow_detail.stats()
	assert(int(high.get("visible_count",-1))==0,"No new plant instances at high altitude")
	assert(int(land.v11_ground_cover_stats().enabled_groups)==0,"No legacy grass or wildflowers at high altitude")
	var high_before:=int(high.get("generated_tiles",-1))
	for i in 150:
		var to:=far+Vector3(i*2.2,0,i*1.2)
		to.y=float(land.height_at(to.x,to.z))+105.
		_update_meadow(to+Vector3(2,4,7),to,true,1./60.)
	assert(int(meadow_detail.stats().get("generated_tiles",-2))==high_before,"High altitude movement cannot generate tiles")
	var return_at:=at+Vector3(24,0,10)
	return_at.y=float(land.height_at(return_at.x,return_at.z))+3.2
	for i in 120:
		_update_meadow(return_at+Vector3(4,3,6),return_at,true,1./60.)
	var again:Dictionary=meadow_detail.stats()
	assert(int(again.get("visible_count",-1))>50,"Nearby foliage should reappear after descending")
	assert(int(land.v11_ground_cover_stats().enabled_groups)>0,"Legacy detail should reappear after descending")
	print("FOLIAGE_V11_OK: near ",nearby,", climb ",half,", high ",high,", descend ",again)
	get_tree().quit()
