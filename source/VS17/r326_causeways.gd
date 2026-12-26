extends RefCounted
## Individual landings are surveyed from the actual 2.5 m hillside mesh.
## Keep parcel frontages on their historical survey, not the altered short
## approach curves. One resolved bridge list drives masonry and decoration.
const CHALK:=Color("d5c3a6")
const EDGE:=Color("c3b396")
const TOE:=Color("a59480")
const WALE:=Color("a2937f")

static func prepare(city:Node3D)->Array:
	var catalog:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://r326_spans.json"))
	var data:Dictionary=city.data
	var resolved:Array=[]
	for b in data.bridges:
		if b.id=="BR11":continue # warehouse road and perimeter road share BR05
		if catalog.crossings.has(b.id):
			b.merge(catalog.crossings[b.id],true)
		resolved.append(b)
	data.bridges=resolved
	var approach:Array=data.roads.duplicate(true)
	for r in approach:
		if catalog.streets.has(r.id):
			r.centerline_xz=catalog.streets[r.id]
	for r in catalog.lanes:approach.append(r)
	return approach

static func _ramp(city:Node3D,foot:Vector2,head:Vector2,n:Vector2,h:float,w:float,bearing:Dictionary)->void:
	# Splay both wings a little at the shore. A bank is not horizontal;
	# each longitudinal strip ties back into the rendered triangle height.
	var span:=foot.distance_to(head)
	var r:=w*.5
	var slab:=PackedVector3Array()
	# Shoulder triangulation is tightened only at two creases and two
	# seams (coplanar ray on the longitudinal centreline in the old grid).
	var crease:bool=bearing.id in ["BR22","BR30"]
	var tight:bool=crease or bearing.id in ["BR14","BR26"]
	var steps:=maxi(3,ceili(span/(.65 if crease else 1.3)))
	var lanes:=15 if crease else (11 if tight else 8)
	var skin:=PackedVector3Array()
	var glaze:bool=bearing.id!="BR18"
	for j in steps+1:
		var t:=float(j)/float(steps)
		var row:=PackedVector3Array()
		for k in lanes+1:
			var f:=float(k)*2./float(lanes)-1.
			var v:Vector2=foot+n*f*(r+.28)
			var pt:=v.lerp(head+n*f*r,t)
			var yy:float=lerpf(city.ground(v.x,v.y)+.105,h,t)
			if j!=0 and j!=steps:yy=maxf(yy,float(city.ground(pt.x,pt.y))+.117)
			var p:=Vector3(pt.x,yy,pt.y)
			row.append(p)
			if j==0 or k==0:continue
			var a:=slab[k-1]
			var b:=slab[k]
			var q:=row[k-1]
			# Reuse the crossing's dressed stone surface, lifted off a plain
			# all-distance underlay. Keep the walk face exactly under the feet.
			var back:bool=(p-a).cross(b-a).y<0.
			var start:int=city._verts.size()
			var chalk:=Color("f3ebdf") if k!=1 and k!=lanes else Color("dad1c4")
			city._quad(a,q if back else b,p,b if back else q,chalk,true)
			if glaze:
				skin.append_array(PackedVector3Array([a,q if back else b,p,b if back else q]))
				for ix in range(start,city._verts.size()):
					var vert:Vector3=city._verts[ix]
					vert.y-=.037
					city._verts[ix]=vert
			city._reg_slope(a,b,p)
			city._reg_slope(a,p,q)
		if j>0:
			for edge in [0,lanes]:
				var a:=slab[edge]
				var b:=row[edge]
				var c:=Vector3(b.x,-.44,b.z)
				var d:=Vector3(a.x,-.44,a.z)
				city._quad(a,b,c,d,WALE,true)
				var inset:=Vector3(n.x,0.,n.y)*(.028 if edge==lanes else -.028)
				city._quad(a+inset-Vector3.UP*.34,b+inset-Vector3.UP*.34,b+inset-Vector3.UP*.54,a+inset-Vector3.UP*.54,TOE,false)
		slab=row
	if glaze:bearing._quay_skin.append(skin)
	# Seal the toe against the grade even at a sideways-sloping bank.
	for k in lanes:
		var a:=foot+n*(float(k)*2./lanes-1.)*(r+.28)
		var b:=foot+n*(float(k+1)*2./lanes-1.)*(r+.28)
		var u:=Vector3(a.x,city.ground(a.x,a.y)+.105,a.y)
		var v:=Vector3(b.x,city.ground(b.x,b.y)+.105,b.y)
		city._quad(u,v,v-Vector3.UP*.43,u-Vector3.UP*.43,EDGE,false)
	# Front of the bank. Its cap stops at the underside of the paving;
	# no hidden 1.06H sill across a walkable deck.
	var p0:=Vector3(head.x,-.44,head.y)
	var off:=Vector3(n.x,0.,n.y)*r
	var riser:=Vector3.UP*(h+.43)
	city._quad(p0-off,p0+off,p0+off+riser,p0-off+riser,TOE,true)

static func body(city:Node3D,b:Dictionary,p:Vector2,f:Vector2,n:Vector2)->void:
	var width:float=b.deck_width
	var radius:float=b.span*.5
	var top:float=b.top
	var y:=top-.107
	if b.id!="BR18":b._quay_skin=[]
	for j in 2:
		var shore:Vector2=city.v2(b.landing[j])
		var dir:=float(j*2-1)
		var abut:=p+f*(radius*dir)
		_ramp(city,shore,abut,n,top,width,b)
		# The toe projects under the arch by 0.88 m. The bearing stops below
		# the cap, not 6% above the deck like the old raised wall.
		var q:=abut-dir*f*.38
		city.box(city.pos(q,(y-1.32)*.5),Vector3(.98,y-.40,width+.215),TOE,-deg_to_rad(b.angle_deg),true)
		city.box(city.pos(q,y-1.07),Vector3(1.12,.34,width+.34),EDGE,-deg_to_rad(b.angle_deg),false)
	# The cap shares its upper surface with the road collision. The
	# patterned finish is carried by the ring, 14 mm above the support.
	var start:int=city._verts.size()
	city.box(city.pos(p,(top+y-.80)*.50),Vector3(radius*2.,top-y+.80,width),CHALK,-deg_to_rad(b.angle_deg),true)
	for i in range(start,city._verts.size()):
		var q:Vector3=city._verts[i]
		if q.y>top-.001:
			q.y-=.014
			city._verts[i]=q

