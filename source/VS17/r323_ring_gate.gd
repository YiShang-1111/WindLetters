extends RefCounted
## ONLY for G02 and G03. Both ramps start/end *inside* the old 42 x 12 m
## rectangle, on the original longitudinal axis. Survey uphill at the point
## of contact, not on the distant shore for the whole bridge.
static func apply(city:Node3D, row:Dictionary)->void:
	assert(row.id in ["G02","G03"])
	var p:=Vector2(row.x,row.z)
	var a:=deg_to_rad(float(row.angle_deg))
	var d:=Vector2.from_angle(a)
	var v:=Vector2(-d.y,d.x)
	var half:float=row.span*.50+2.485
	var width:float=row.deck_width
	var near:=p-d*half
	var far:=p+d*half
	var ankle:=p-d*14.2
	var h0:float=city.ground(near.x,near.y)+.092
	var h1:float=city.ground(ankle.x,ankle.y)+.389
	var h2:float=city.ground(far.x,far.y)+.096
	var xyz:=[Vector3(near.x,h0,near.y),Vector3(ankle.x,h1,ankle.y),Vector3(far.x,h2,far.y)]
	var edge:=Vector3(v.x,0.,v.y)*(width*.5)
	var stone:=Color("bda78a")
	var walls:=[]
	var piers:=[]
	for j in 2:
		var start:Vector3=xyz[j]
		var end:Vector3=xyz[j+1]
		var depth:=Vector3.UP*.751
		city.ramp(start,end,width,Color("decaa4"),true)
		city._quad(start-edge-depth,start+edge-depth,end+edge-depth,end-edge-depth,stone,true)
		for side in [-1.,1.]:
			var q:=start+edge*float(side)
			var r:=end+edge*float(side)
			city._quad(q,r,r-depth,q-depth,stone,true)
		# Short registrations under the sloped deck only, never a horizontal
		# lip at the threshold. The walking surface comes from ramp() above.
		var n:=8 if j==0 else 40
		for k in n:
			var u:Vector3=start.lerp(end,float(k)/n)
			var w:Vector3=start.lerp(end,float(k+1)/n)
			var c:=Vector2(u.x,u.z)
			var e:=Vector2(w.x,w.z)
			var off:=v*width*.50
			var poly:=PackedVector2Array([c-off,c+off,e+off,e-off])
			var lo:=c.min(e)-off.abs()-Vector2.ONE*.33
			var hi:=c.max(e)+off.abs()+Vector2.ONE*.33
			city._cells(lo,hi,[0,poly,minf(u.y,w.y)-.751,minf(u.y,w.y)],city._solid)
		if j==0:continue
		# Low cheeks on both banks support the span but stop before the water.
		for f in [.10,.82]:
			var o:=start.lerp(end,f)
			var ground:float=city.ground(o.x,o.z)
			if ground<1.66:continue
			var height:=o.y-.389-ground+1.4
			var top:=o.y-.389
			city.box(Vector3(o.x,top-height*.5,o.z),Vector3(1.81,height,width-.071),stone,-a,true)
			piers.append([o,top,height])
		var shift:=Vector3(v.x,0.,v.y)*(width*.5-.31)
		# Continuous sidewalls; source data retained for the matching coping.
		for k in range(2,26):
			var q:=start.lerp(end,(k+.5)/27.)
			for s in [-1.,1.]:
				var o:=q+shift*float(s)
				city.box(o+Vector3.UP*.276,Vector3(start.distance_to(end)/27.+.037,.885,.584),stone,-a,true)
				walls.append([o,k,s])
	if not city.stats.has("r323_approaches"):city.stats["r323_approaches"]={}
	city.stats["r323_approaches"][row.id]={"path":xyz,"walls":walls,"piers":piers}
