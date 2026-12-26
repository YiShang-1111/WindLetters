extends RefCounted
# Keep the simulation and input orbit independent of the rendered boom.
# No world-space eye interpolation across a fast orbit: interpolate angles
# and distance separately so turning cannot cut through the rider.
var valid:=false
var crowd:=0.
var forward:=0.
var last:=Vector3.ZERO
var az:=0.
var el:=0.
var zoom:=0.
var seat:=0.
var speed:=0.
var ride_y:=0.
var radius:=0.
var lens_bias:=0.
var ray:=PhysicsRayQueryParameters3D.new()

# The controls supply yaw and pitch. Only filter the additional presentation offsets.
var lens11:=0.
var horizon11:=0.
var tilt11:=0.
var close_pass11:=0.
var surge11:=0.
var fog11:=0.
var after11:=0.
var cloud11:=0.
var edge11:=0.
var screen11:=Vector4.ZERO

func publish11(g:Variant,value:Vector4)->void:
	if screen11==value or not is_instance_valid(g.grade_fill):return
	screen11=value
	g.grade_fill.set_shader_parameter("flight11",value)

func reset11(g:Variant)->void:
	lens11=0.
	horizon11=0.
	tilt11=0.
	close_pass11=0.
	surge11=0.
	fog11=0.
	after11=0.
	cloud11=0.
	edge11=0.
	publish11(g,Vector4.ZERO)

func framing11(g:Variant,h:float,actual:float,room:float,spin:float,along:float)->void:
	# A short look ahead samples the roof or street below the flight path.
	# Smooth the clearance so a single dormer cannot yank the camera.
	var drive:=smoothstep(6.,33.,speed)*seat*room
	var gap:=99.
	if drive>.001 and g.pos.y<105.:
		var below:Vector3=g.pos
		var ahead:Vector3=below+g.planar*.13
		gap=below.y-float(g.v7_ground(below.x,below.z,below.y))
		var next_gap:float=below.y-g.v7_ground(ahead.x,ahead.z,below.y)
		if next_gap>=0.:gap=minf(gap,next_gap)
	var view:=smoothstep(.05,.91,along)*(1.-smoothstep(.63,1.18,absf(el)))
	var moving:=drive*view
	var low:=moving*(1.-smoothstep(6.,21.,maxf(0.,gap)))
	close_pass11=lerpf(close_pass11,low,1.-exp(-h*(7.2 if low>close_pass11 else 3.6)))
	# Roll follows actual steering, never a free mouse orbit.
	var yaw_load:=clampf(float(g.v14_roll)/.43,-1.,1.)
	var bank:=yaw_load*deg_to_rad(1.49)*moving*(1.-smoothstep(3.,6.,absf(spin)))
	horizon11=lerpf(horizon11,bank,1.-exp(-h*8.8))
	var rise:=clampf(float(g.vertical)/16.,-1.,1.)
	var tilt:=(.155 if rise>0. else .224)*rise*moving
	if rise<0.:tilt*=smoothstep(2.6,12.,gap)
	tilt11=lerpf(tilt11,tilt,1.-exp(-h*5.35))
	var accel:=smoothstep(1.,14.,actual-speed)*room*seat
	surge11=lerpf(surge11,accel,1.-exp(-h*8.9))

func atmosphere11(g:Variant,h:float,eye:Vector3,tight:float)->void:
	# The camera crosses a cloud later than the broom. A slower response
	# retains condensation until the eye itself has emerged into clear air.
	var density:=0.
	if g.flying and is_instance_valid(g.v16_cloud):
		density=float(g.v16_cloud.density_at(eye))
	var inside:=smoothstep(.025,.32,density)
	cloud11=lerpf(cloud11,inside,1.-exp(-h*13.))
	fog11=lerpf(fog11,cloud11,1.-exp(-h*(6.7 if cloud11>fog11 else 2.7)))
	var sun:float=(1.-g.visual_mix.z)*(1.-g.v16_climate.climate.y*.8)
	after11=maxf(after11*exp(-h*4.1),maxf(fog11-cloud11,0.)*sun)
	edge11=(.45*smoothstep(27.,64.,speed)*seat*forward+.55*close_pass11)*(1.-tight)
	if g.weather.simple:edge11=0.
	var value:=Vector4(edge11,fog11,after11,cloud11)
	if value.length_squared()<.000001:value=Vector4.ZERO
	publish11(g,value)


func before(cam:Camera3D)->void:
	if is_instance_valid(cam) and lens_bias!=0.:cam.fov-=lens_bias
	lens_bias=0.

func _blocked(g:Variant,q:Vector3)->bool:
	return g.v7_wall(q) or g.v7_special_floor(q.x,q.z,q.y+.21)>q.y-.16

# Existing collision volumes also cover unmeshed buildings. Real geometry
# fills gaps e.g. thin railings, covered walks and bridges over water.
func _limit(g:Variant,origin:Vector3,direction:Vector3,span:float,preview:bool)->float:
	var step:=.48 if preview else .245
	var reach:=span
	var space:PhysicsDirectSpaceState3D=g.get_world_3d().direct_space_state
	ray.from=origin
	ray.to=origin+direction*span
	ray.collision_mask=1
	ray.hit_from_inside=false
	var contact:=space.intersect_ray(ray)
	if not contact.is_empty():
		reach=maxf(.12,origin.distance_to(contact.position)-.17)
	var d:=minf(reach,.27)
	var lo:=0.
	while true:
		if _blocked(g,origin+direction*d):
			if preview:return maxf(.12,lo-.10)
			var hi:=d
			for j in 6:
				var m:=(hi+lo)*.5
				if _blocked(g,origin+direction*m):hi=m
				else:lo=m
			return maxf(.12,lo-.10)
		if d>=reach:break
		lo=d
		d=minf(reach,d+step)
	return reach

func _clear(g:Variant,p:Vector3)->bool:
	return not _blocked(g,p) and g._touch_horizontal(p).distance_squared_to(p)<.00001 and g.land.height_at(p.x,p.z)<p.y-.12

func update(g:Variant,dt:float,snap:bool)->void:
	var cam:Camera3D=g.cam
	if not g.started or g.inspection or g.air_rejoin.running or g.roof_trip.active or g.f4_trip.active or not is_instance_valid(g.v7_wonders):
		valid=false
		reset11(g)
		return
	if not g._can_walk() or g.map_open or (not g.flying and g.v7_wonders.r39_room.inside(g.pos)):
		valid=false
		reset11(g)
		return
	var p:Vector3=g.pos
	var h:=clampf(dt,.0001,.09)
	var reset:=snap or not valid or p.distance_to(last)>2.3+70.*h
	var velocity:=(p-last)/h if not reset else Vector3.ZERO
	last=p
	valid=true
	var air:=1. if g.flying else 0.
	var actual:float=minf(g.planar.length(),64.)*air
	var spin:=0.
	if reset:
		reset11(g)
		az=g.yaw
		el=g.pitch
		zoom=g.orbit
		seat=air
		speed=actual
		ride_y=p.y
	else:
		var old:=az
		az=lerp_angle(az,g.yaw,1.-exp(-h*20.))
		spin=clampf(angle_difference(old,az)/h,-7.,7.)
		el=lerpf(el,g.pitch,1.-exp(-h*19.))
		zoom=lerpf(zoom,g.orbit,1.-exp(-h*14.))
		seat=lerpf(seat,air,1.-exp(-h*(4.8 if g.flying else 5.5)))
		speed=lerpf(speed,actual,1.-exp(-h*(6.1 if actual>speed else 3.95)))
		ride_y=lerpf(ride_y,p.y,1.-exp(-h*13.5))
	var cruise:=smoothstep(0.,18.,speed)
	var boost:=smoothstep(17.,64.,speed)
	var room:=smoothstep(1.75,5.3,zoom)
	var pace:float=(cruise*.54+boost*.46)*seat*room
	var blend:=smoothstep(0.,1.,seat)
	var pivot:=p+Vector3.UP*lerpf(1.18,.96,blend)
	var length:float=zoom+blend*(2.50+room*(.53*cruise+.77*boost))
	var right:=Vector3.RIGHT.rotated(Vector3.UP,az)
	var back:=Vector3.BACK.rotated(Vector3.RIGHT,el).rotated(Vector3.UP,az)
	var arm:=back*length+right*.74
	arm.y+=clampf(ride_y-p.y,-.66,.68)
	# Let the rider sit just below centre. In a side or front view, remove
	# the extra lead without pulling the camera around to face the course.
	var facing:=clampf(-back.dot(g.planar)/maxf(1.,actual),0.,1.)
	var follow:=smoothstep(.05,.91,facing)
	forward=follow if reset else lerpf(forward,follow,1.-exp(-h*8.))
	var lead:=pace*forward
	framing11(g,h,actual,room,spin,facing)
	# Make all offsets before collision and corner prediction.
	arm.y+=.46*lead-.42*close_pass11-length*tilt11*.85
	arm+=shoulder12(g,pivot,arm,h,reset)
	var wanted:=pivot+arm
	var ground:float=g.v7_ground(wanted.x,wanted.z,wanted.y+.2)
	arm.y=maxf(arm.y,minf(p.y+.38,ground)+.37-pivot.y)
	var direction:=arm.normalized()
	var span:=arm.length()
	var limit:=_limit(g,pivot,direction,span,false)
	var goal:=limit
	# Preview the next part of an orbit or strafe. Pull in before a corner,
	# but only ease back out when the full present sightline is clear.
	if not reset and (absf(spin)>.21 or velocity.length_squared()>.6) and p.y<85.:
		for t:float in [.06,.11,.16,.23]:
			var offset:Vector3=velocity.limit_length(24.)*t
			var dir:=direction.rotated(Vector3.UP,spin*t)
			var ahead:=_limit(g,pivot+offset,dir,span,true)
			goal=minf(goal,lerpf(ahead,span,smoothstep(.058,.279,t)))
	if reset:radius=goal
	else:
		var rate:=22. if goal<radius else 5.6
		if limit>=span-.001 and goal>=span-.001 and radius>=span-.25:rate=16.
		radius=minf(limit,lerpf(radius,goal,1.-exp(-h*rate)))
	var eye:=pivot+direction*radius
	# Never put the eye on the other side of a wall to satisfy a minimum
	# radius. In a tight recess use a clear shoulder or the native safe eye.
	if radius<.6 or not _clear(g,eye):
		if radius>=.6:
			var d:=radius-.12
			while d>.56:
				var q:=pivot+direction*d
				if _clear(g,q):
					eye=q
					radius=d
					break
				d-=.18
		if radius<.6 or not _clear(g,eye):
			var found:=false
			for s:float in [1.,-1.]:
				var q:=pivot+direction*minf(limit,.27)+right*(s*.54)
				if _clear(g,q) and not _blocked(g,pivot.lerp(q,.52)):
					eye=q
					found=true
					break
			if not found:return
	var close:=1.-smoothstep(1.,3.8,radius)
	crowd=close if reset else lerpf(crowd,close,1.-exp(-h*10.))
	var tight:=crowd
	var expansion:float=pace*12.6+surge11*1.85+close_pass11*2.22
	var demand:=minf(16.,expansion)
	var lens_step:=(demand-lens11)*(1.-exp(-h*(10. if demand>lens11 else 8.5)))
	lens11=demand if reset else lens11+clampf(lens_step,-28.*h,32.*h)
	var fov:=64.+lens11*(1.-.72*tight)+tight*9.
	var district:float=g.get_meta("east_weight",0.)
	fov-=district*(1.-tight)*(3.5-pace*1.5)
	lens_bias=fov-cam.fov
	cam.fov=fov
	cam.global_position=eye
	var target:=pivot+right*(.26*smoothstep(.6,3.7,radius))
	target.y+=district*(1.-tight)*.22+lead*.113*minf(radius,11.)+.14*tight
	target.y+=(.32*tilt11-.042*close_pass11)*minf(radius,10.)*(1.-tight)
	if Vector2(eye.x-target.x,eye.z-target.z).length()>.005:
		cam.look_at(target,Vector3.UP)
		if absf(horizon11)>.00001:cam.rotate_object_local(Vector3.BACK,horizon11*(1.-tight))
	atmosphere11(g,h,eye,tight)
	cam.near=minf(cam.near,maxf(.05,radius*.28))
var offset12:=Vector3.ZERO
func shoulder12(g:Variant,pivot:Vector3,arm:Vector3,h:float,reset:bool)->Vector3:
	# The centre ray can pass below a landing while its underside fills the upper frame.
	var shift:=Vector3.ZERO
	var strongest:=.0
	if g.flying and pivot.y<32. and pivot.x>56. and pivot.x<192.:
		var eye:=pivot+arm
		for data in g.v7_wonders.get_meta("eaves12",[]):
			var normal:Vector3=data[1]
			var tangent:=normal.cross(Vector3.UP)
			var relative:Vector3=eye-data[0]
			var from_pivot:Vector3=pivot-data[0]
			var near:=relative.dot(normal)
			var clearance:float=-relative.y
			var travel:Vector3=g.planar.limit_length(32.)*.105
			var ahead:float=travel.dot(tangent)
			var across:=absf(relative.dot(tangent)+ahead)
			var along:=absf(arm.normalized().dot(tangent))
			var weight:float=(1.-smoothstep(5.6,11.,across))*(1.-smoothstep(2.1,4.9,near))
			weight*=smoothstep(-1.4,.63,clearance)*(1.-smoothstep(2.8,5.2,clearance))
			weight*=smoothstep(-3.4,-1.1,from_pivot.dot(normal))*(1.-smoothstep(5.,11.,absf(from_pivot.dot(tangent)+ahead)))
			weight*=smoothstep(.38,.88,along)*(1.-.73*smoothstep(12.,33.,g.planar.length()))
			if weight>strongest:
				strongest=weight
				shift=normal*minf(2.18,maxf(0.,4.35-near))*weight
	offset12=shift if reset else offset12.lerp(shift,1.-exp(-h*(6.75 if shift.length_squared()>offset12.length_squared() else 6.)))
	var factor:=clampf(offset12.length()/2.18,0.,1.)
	# Taper the presentation offset during a rapid orbit. Never let it cancel the boom.
	var side:=1.-smoothstep(.45,.83,absf(arm.normalized().dot(offset12.normalized())))
	return (offset12-arm*.707*factor)*smoothstep(2.,5.7,arm.length())*side
