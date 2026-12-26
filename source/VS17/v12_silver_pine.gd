extends RefCounted
## Silver Valley conifers, generated once and shared by spatial batches.
## Detail indices augment the same main boughs, so distant outlines stay stable.

var vertices := PackedVector3Array()
var normals := PackedVector3Array()
var paint := PackedColorArray()
var triangles := PackedInt32Array()
var outline := PackedInt32Array()
var skyline := PackedInt32Array()
var far_only := false
var share_far := false
var rng := RandomNumberGenerator.new()
const BARK := Color("745e49")
const DARK := Color("365c51")
const SUN := Color("729167")
const SNOW := Color("c2d6dd")

func _tri(a:Vector3,b:Vector3,c:Vector3,na:Vector3,nb:Vector3,nc:Vector3,ca:Color,cb:Color,cc:Color,detail:bool) -> void:
	# Clockwise front faces and independently smoothed vertex normals.
	if (c-a).cross(b-a).dot(na+nb+nc)<0.:
		var swap := b; b=c; c=swap
		swap=nb; nb=nc; nc=swap
		var dye := cb; cb=cc; cc=dye
	var first := vertices.size()
	vertices.append(a); vertices.append(b); vertices.append(c)
	normals.append(na); normals.append(nb); normals.append(nc)
	paint.append(ca); paint.append(cb); paint.append(cc)
	for i in 3:
		if not far_only:
			triangles.append(first+i)
			if not detail: outline.append(first+i)
		if far_only or share_far: skyline.append(first+i)

func _skin(centres:Array[Vector3], widths:Array[Vector2], right:Vector3, up:Vector3, dye:Color, sides:int, detail:bool, wood:bool, frosted:bool) -> void:
	var pos := PackedVector3Array()
	var norm := PackedVector3Array()
	var col := PackedColorArray()
	var phase := rng.randf_range(0.,TAU)
	for j in centres.size():
		for k in sides:
			var a := TAU*float(k)/sides+phase
			var side := right*cos(a)
			var high := up*sin(a)
			var irregular := (1.+rng.randf_range(-.21,.21)) if not wood else (1.+rng.randf_range(-.09,.09))
			pos.append(centres[j]+(side*widths[j].x+high*widths[j].y)*irregular)
			var n := (side*.60+high).normalized() if not wood else (side+high).normalized()
			norm.append(n)
			var lit := clampf(.40+.36*n.y+.17*n.x+.17*float(j)/maxi(1,centres.size()-1)+rng.randf_range(-.07,.07),0.,1.)
			var tone := dye.lerp(dye.lightened(.18),lit) if wood else dye.darkened(.22).lerp(dye.lightened(.19),lit)
			if frosted:
				tone=tone.lerp(SNOW, smoothstep(.31,.82,n.y)*(.70 if detail else .87))
			col.append(tone)
	for j in range(1,centres.size()):
		for k in sides:
			var a := (j-1)*sides+k
			var b := (j-1)*sides+(k+1)%sides
			var c := j*sides+k
			var d := j*sides+(k+1)%sides
			_tri(pos[a],pos[b],pos[c],norm[a],norm[b],norm[c],col[a],col[b],col[c],detail)
			_tri(pos[c],pos[b],pos[d],norm[c],norm[b],norm[d],col[c],col[b],col[d],detail)

func _limb(centre:Vector3, yaw:float, reach:float, lift:float, tone:Color, frost:bool, detail:bool) -> void:
	var dir := Vector3(cos(yaw),0.,sin(yaw))
	var side := Vector3(-dir.z,0.,dir.x)
	var end := centre+dir*reach+Vector3.UP*lift
	if not detail:
		_skin([centre-dir*.015,centre+dir*reach*.45-Vector3.UP*.029,end-Vector3.UP*.013],
			[Vector2.ONE*reach*.059,Vector2.ONE*reach*.034,Vector2.ONE*.0018],side,Vector3.UP,BARK,4,false,true,false)
	_skin([centre+dir*reach*.23,centre+dir*reach*.54-Vector3.UP*reach*.11,centre+dir*reach*.80+Vector3.UP*lift*.36,end],
		[Vector2(.17,.102)*reach,Vector2(.36,.247)*reach,Vector2(.24,.175)*reach,Vector2(.014,.022)*reach],side,Vector3.UP,tone,5 if not detail else 4,detail,false,frost)
	if detail: return
	# Side sprays break the silhouette like needles rather than giving
	# each whorl a single unbroken triangular edge.
	for j in 2:
		var t := .45+.25*j+rng.randf_range(-.035,.035)
		var twig := centre+dir*t*reach+Vector3.UP*lerpf(-.030,lift,.47*t)
		_limb(twig,yaw+(-1. if j==0 else 1.)*rng.randf_range(.61,1.03),reach*rng.randf_range(.34,.54),reach*rng.randf_range(-.08,.13),tone.lightened(.042),frost,true)

func make(variant:int, frost:bool, material:Material) -> ArrayMesh:
	vertices.clear(); normals.clear(); paint.clear(); triangles.clear(); outline.clear(); skyline.clear()
	rng.seed=109651+variant*17417
	var drift := Vector3(rng.randf_range(-.085,.085),0.,rng.randf_range(-.09,.09))
	var heart: Array[Vector3] = []
	var stem_widths: Array[Vector2] = []
	for pair: Vector2 in [Vector2(-.065,.053),Vector2(.05,.045),Vector2(.27,.037),Vector2(.56,.029),Vector2(.85,.018),Vector2(1.14,.0016)]:
		heart.append(Vector3.UP*pair.x+drift*pair.x*pair.x)
		stem_widths.append(Vector2.ONE*pair.y)
	share_far=true
	_skin(heart,stem_widths,Vector3.RIGHT,Vector3.BACK,BARK,6,false,true,false)
	share_far=false
	var rotation := rng.randf_range(0.,TAU)
	for level in 6:
		var t := float(level)/5.
		var tall := .29+.74*t+rng.randf_range(-.023,.034)
		var reach := lerpf(.392,.133,t)*(1.+.08*sin(level*3.1+variant))
		var arms := 4 if level in [1,2] else 3
		if level==5: arms=2
		for a in arms:
			var yaw := rotation+TAU*a/arms+rng.randf_range(-.26,.26)
			var y := tall+rng.randf_range(-.047,.046)*(1.-.56*t)
			var at := drift*y*y+Vector3.UP*y
			var leaf := DARK.lerp(SUN,clampf(.27+.47*t+rng.randf_range(-.20,.28),.05,.92))
			var length := reach*rng.randf_range(.77,1.13)
			var rise := rng.randf_range(.015,.071)+.032*t
			_limb(at,yaw,length,rise,leaf,frost,false)
			var state := rng.state
			var dir := Vector3(cos(yaw),0.,sin(yaw))
			var side := Vector3(-dir.z,0.,dir.x)
			far_only=true
			_skin([at+dir*length*.16,at+dir*length*.59-Vector3.UP*length*.068,at+dir*length+Vector3.UP*rise],
				[Vector2(.18,.132)*length,Vector2(.37,.255)*length,Vector2(.012,.018)*length],
				side,Vector3.UP,leaf,4,false,false,frost)
			far_only=false
			rng.state=state
		rotation+=rng.randf_range(.57,1.51)
	# The final upright sprig gives the slightly crooked growing tip.
	share_far=true
	_skin([drift*.92+Vector3.UP*.96,drift*1.16+Vector3.UP*1.072,drift*1.4+Vector3.UP*1.148],
		[Vector2(.087,.072),Vector2(.057,.047),Vector2(.004,.005)],Vector3.RIGHT,Vector3.BACK,SUN,6,false,false,frost)
	share_far=false
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=vertices
	data[Mesh.ARRAY_NORMAL]=normals
	data[Mesh.ARRAY_COLOR]=paint
	data[Mesh.ARRAY_INDEX]=triangles
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data,[],{.020:outline,.075:skyline})
	mesh.surface_set_material(0,material)
	return mesh
