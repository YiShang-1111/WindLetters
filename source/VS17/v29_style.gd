extends RefCounted
## Watercolor modifier for the real game's V9 colour pass, V16 cloud attenuation
## and V7 distance fog. Applies on top of the pristine frame, before the regions.
## Keep the existing sky, lighting shader and time-of-day interpolation intact.

var _ready := false
var _ink := false
var _lightweight := false
var _sky_contribution := 1.0
var _blur := 1.0
var _adjust := false
var _saturation := 1.0
var _glow := false
var _glow_intensity := 0.3
var _bloom := 0.0
var _threshold := 1.0

func configure(game: Variant) -> void:
	if _ready: return
	var light: DirectionalLight3D = game.sun
	var e: Environment = game.env
	_sky_contribution = e.ambient_light_sky_contribution
	_blur = light.shadow_blur
	_adjust = e.adjustment_enabled
	_saturation = e.adjustment_saturation
	_glow = e.glow_enabled
	_glow_intensity = e.glow_intensity
	_bloom = e.glow_bloom
	_threshold = e.glow_hdr_threshold
	_ready = true
	_switch_ink(light, e, game.painted_light, bool(game.weather.simple))


func _switch_ink(light: DirectionalLight3D, e: Environment, enabled: bool, cheap: bool) -> void:
	if enabled == _ink and (not enabled or cheap == _lightweight): return
	_ink = enabled
	_lightweight = cheap
	# Keep the native Linear mapper plus its existing highlight rolloff and FXAA.
	# AgX muted clouds and silver hair on this shader stack; ACES clipped walls.
	if e.ambient_light_source == Environment.AMBIENT_SOURCE_COLOR:
		e.ambient_light_sky_contribution = 0.0 if enabled else _sky_contribution
	light.shadow_blur = 1.55 if enabled else _blur
	e.adjustment_enabled = true if enabled else _adjust
	e.adjustment_saturation = 1.081 if enabled else _saturation
	# Compatibility uses Screen. No extra scene copy; skip bloom on the light preset.
	e.glow_enabled = not cheap if enabled else _glow
	e.glow_intensity = 0.245 if enabled else _glow_intensity
	e.glow_bloom = 0.032 if enabled else _bloom
	e.glow_hdr_threshold = 0.965 if enabled else _threshold


func apply(game: Variant, _dt: float) -> void:
	if not _ready: return
	var light: DirectionalLight3D = game.sun
	var e: Environment = game.env
	_switch_ink(light, e, game.painted_light, bool(game.weather.simple))
	if not _ink: return
	var hours: Vector3 = game.visual_mix
	var noon := hours.x
	var gold := hours.y
	var night := hours.z
	var rain := 0.0
	if is_instance_valid(game.v16_climate):
		rain = clampf(float(game.v16_climate.climate.y), 0.0, 1.0)
	var clear := 1.0 - rain * 0.8
	# All changes are relative to the current native weather frame.
	light.light_color = light.light_color.lerp(Color("ffe3bf"), .74*noon*clear)
	light.light_color = light.light_color.lerp(Color("ffad77"), .58*gold*clear)
	light.light_color = light.light_color.lerp(Color("93baff"), .53*night)
	light.light_energy *= 1. + (.032*noon-.055*gold-.155*night)*clear
	var bounce := Color("9abdf4")*noon+Color("a8a6e0")*gold+Color("728ed2")*night
	e.ambient_light_color = e.ambient_light_color.lerp(bounce,.79*clear)
	e.ambient_light_energy *= 1. + .22*noon+.19*gold+.07*night
	e.tonemap_exposure *= 1. + .013*noon*clear+.008*gold
	var air := Color("afd3f4")*noon+Color("efb6a2")*gold+Color("718dc6")*night
	e.fog_light_color=e.fog_light_color.lerp(air,.74*clear)
	var open := clear*(1.-smoothstep(.045,.49,float(game.local_veil)))
	if e.fog_mode==Environment.FOG_MODE_DEPTH:
		e.fog_depth_begin *= 1.-.51*open
		e.fog_depth_end *= 1.-(.34*noon+.37*gold+.27*night)*open
		e.fog_depth_curve *= 1.-(.22*noon+.26*gold+.19*night)*open
	e.fog_aerial_perspective = (.46*noon+.24*gold+.17*night)*clear
