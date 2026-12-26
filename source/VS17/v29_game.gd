extends "res://v28_game.gd"
## Preserve native weather and day/night as the sole baseline. The brush and
## the region layer decorate the resulting view, never feed into next tick.
const BRUSH:=preload("res://v29_style.gd")
const REGIONS:=preload("res://v29_regions.gd")
var t08:=preload("res://t08_light.gd").new()
var watercolor:=BRUSH.new()
var atmosphere:=REGIONS.new()
var watercolor_ready:=false
var _written:=false
var _native_sun_color:=Color.WHITE
var _native_sun_energy:=1.
var _native_sun_rotation:=Vector3.ZERO
var _native_ambient_color:=Color.WHITE
var _native_ambient_energy:=1.
var _native_fog_color:=Color.WHITE
var _native_fog_start:=0.
var _native_fog_end:=100.
var _native_fog_curve:=1.
var _native_aerial:=0.
var _native_exposure:=1.

func _ready() -> void:
	super._ready()
	watercolor.configure(self)
	atmosphere.setup(self)
	t08.setup(self)
	watercolor_ready=true

func _physics_process(dt:float)->void:
	super._physics_process(dt)
	if watercolor_ready:t08.sync_after_pose(self)

func _update_light(dt:float) -> void:
	if _written:
		sun.light_color=_native_sun_color
		sun.light_energy=_native_sun_energy
		sun.rotation=_native_sun_rotation
		env.ambient_light_color=_native_ambient_color
		env.ambient_light_energy=_native_ambient_energy
		env.fog_light_color=_native_fog_color
		env.fog_depth_begin=_native_fog_start
		env.fog_depth_end=_native_fog_end
		env.fog_depth_curve=_native_fog_curve
		env.fog_aerial_perspective=_native_aerial
		env.tonemap_exposure=_native_exposure
		_written=false
	super._update_light(dt)
	if not watercolor_ready: return
	_native_sun_color=sun.light_color
	_native_sun_energy=sun.light_energy
	_native_sun_rotation=sun.rotation
	_native_ambient_color=env.ambient_light_color
	_native_ambient_energy=env.ambient_light_energy
	_native_fog_color=env.fog_light_color
	_native_fog_start=env.fog_depth_begin
	_native_fog_end=env.fog_depth_end
	_native_fog_curve=env.fog_depth_curve
	_native_aerial=env.fog_aerial_perspective
	_native_exposure=env.tonemap_exposure
	_written=true
	watercolor.apply(self,dt)
	atmosphere.apply(self,dt)
	t08.apply(self,clampf(float(v16_climate.climate.y),0.,1.))
