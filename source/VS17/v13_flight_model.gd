extends RefCounted
## Rates are per second; position and collision are owned by the game.
## Keep independent forward impulse and heading: momentum makes a turn
## draw an arc without the automatic speed loss of a vector lerp.

var release_age := 9.
var previous_target := 0.
var turn_step := 0.
var braking := false
var _following:=false
var _view:=0.
var _remaining:=0.
var _yaw_rate:=0.
var nose_lead:=0.

func reset() -> void:
	release_age=9.
	previous_target=0.
	turn_step=0.
	braking=false
	_following=false
	_view=0.
	_remaining=0.
	_yaw_rate=0.
	nose_lead=0.

func advance(actual:Vector3, input_dir:Vector3, target:float, dt:float, forward:=false, view_yaw:=0.) -> Vector3:
	turn_step=0.
	braking=false
	nose_lead=0.
	var speed := actual.length()
	var follow:bool=forward and input_dir.length_squared()>=.01
	var continuous:bool=follow and _following and speed>.13
	var change:=view_yaw-_view
	_view=view_yaw
	_following=follow
	if not continuous:_remaining=0.
	if input_dir.length_squared()<.01:
		previous_target=target
		release_age=9.
		_yaw_rate=0.
		# A released travel key should stabilize, unlike releasing boost.
		if speed<.06: return Vector3.ZERO
		var stop_rate := lerpf(5.25,6.25,smoothstep(18.,63.,speed))
		return actual*exp(-dt*stop_rate)

	if previous_target>target+.5 and speed>target+1.:
		release_age=0.
	previous_target=target
	release_age+=dt
	var heading := actual/speed if speed>.13 else input_dir
	var gap := heading.signed_angle_to(input_dir,Vector3.UP)
	var alignment := heading.dot(input_dir)
	if continuous:
		# At the antipode signed_angle_to loses the sweep direction. Choose
		# the equivalent angle nearest the unfollowed part of this sweep.
		# Accumulate only a single arc; a spinning camera cannot queue laps.
		if absf(change)>1.5*PI:change=wrapf(change,-PI,PI)
		var expected:=_remaining+change
		gap+=TAU*roundf((expected-gap)/TAU)
		if absf(gap)>=TAU:gap=fmod(gap,TAU)
	elif alignment<-.75 and not follow:
		# Holding the opposite direction is an intentional air brake;
		# wait to reverse rather than sweeping through a broad U-turn.
		_yaw_rate=0.
		if speed>5.8:
			braking=true
			return heading*maxf(0.,speed-(12.+2.6*speed)*dt)
		heading=input_dir
		gap=0.
		speed=0.

	var fast := smoothstep(18.,64.,speed)
	var max_turn := lerpf(3.95,1.90,fast)
	turn_step=clampf(gap*(1.-exp(-dt*lerpf(10.,7.1,fast))),-max_turn*dt,max_turn*dt)
	# Only sustained forward boost has yaw inertia. Keep cruise, release,
	# strafing and the explicit opposite-key brake on their original paths.
	var load_turn:=smoothstep(22.,64.,speed) if follow else 0.
	if load_turn>0. and dt>.00001:
		var desired:=turn_step/dt
		var ramp:=.122*load_turn
		# Unload faster on countersteer so a slalom does not feel sticky.
		var unwind:=1.85 if desired*_yaw_rate<0. else 1.
		var accel:=unwind*max_turn/ramp
		var duration:=minf(dt,absf(desired-_yaw_rate)/accel)
		var next:=move_toward(_yaw_rate,desired,accel*dt)
		# Integrate the ramp and any constant-rate remainder separately.
		turn_step=clampf(next*dt+.5*(_yaw_rate-next)*duration,-max_turn*dt,max_turn*dt)
		_yaw_rate=next
		if turn_step*gap>=0. and absf(turn_step)>=absf(gap):
			turn_step=gap
			_yaw_rate=0.
		# The broom leads the tangent; fade the offset on small corrections.
		# This is visual only and never feeds back into the collision sweep.
		var intent:=smoothstep(.12,.82,absf(next)/max_turn)
		var lead:=clampf(next*.195,-.39,.39)*load_turn*intent
		nose_lead=signf(lead)*minf(absf(lead),absf(gap-turn_step))
	else:
		_yaw_rate=0.
	if follow:_remaining=gap-turn_step
	heading=heading.rotated(Vector3.UP,turn_step).normalized()
	var accelerate := lerpf(6.7,3.75,smoothstep(17.5,64.,target))
	var rate := accelerate
	if speed>target:
		# Coast first; the slip stream eases back toward cruising speed
		# quickly enough for a clean recovery by the next manoeuvre.
		rate=lerpf(2.05,7.35,smoothstep(.07,.43,release_age))
	speed=lerpf(speed,target,1.-exp(-rate*dt))
	return heading*speed
