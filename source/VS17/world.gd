extends Node3D
const R312_NAMES := preload("res://r312_names.gd")
## Cartography and scenery, built from a deterministic height field.
## All positions use +X east / -Z north. The triangle sampler exactly follows
## the diagonal of the visible surface, even at the shore and steep edges.

const SITES := [
	{"name":R312_NAMES.GATE, "x":2.0, "z":234.0, "note":"从这座新城重新出发。沿着运河桥去喷泉，站在那里就能看见山顶的钟楼。"},
	{"name":"中央喷泉广场","x":12.0,"z":-12.0,"note":"扫帚的影子在喷泉里一晃，就顺着屋檐向北去了。"},
	{"name":"王宫庭园","x":5.5,"z":-129.0,"note":"俯瞰时，围墙、运河与屋顶在海湾边围成了一个圆。" }
]

const CENTERS := [Vector2(0,-62),Vector2(-260,-90),Vector2(-105,-305),Vector2(240,-198),Vector2(260,145),Vector2(-132,242)]
const LEVELS := [17.0,15.5,56.0,23.0,6.5,14.0]
const W := 1088
const N := W + 1
const EXT := 1360.0
const STEP := 2.5
const MARBLE := Color("ebe2ca")
const PINE := Color("335e63")
const SLATE := Color("3b5064")
const WOOD := Color("754632")
const COPPER := Color("ce6947")
const GOLD := Color("f2b557")
const IVORY := Color("fff0cf")
const NIGHT := Color("293e59")
const STONE := Color("919394")

var _rng := RandomNumberGenerator.new()
var _low := FastNoiseLite.new()
var _fine := FastNoiseLite.new()
var _elev := PackedFloat32Array()
var _roads := PackedFloat32Array()
var _road_grade := PackedFloat32Array()
var _grade_mix := PackedFloat32Array()
var travel_roads: Array = []
var traveler_y := 0.
const RESTORED_WAYS := [Vector2(-271,156),Vector2(-207,-226),Vector2(309,18)]
const EAST_ROADS := [
	[Vector3(648,51,376),Vector3(704,45,349),Vector3(765,39,316),Vector3(827,32,282),Vector3(888,28,269),Vector3(937,22,248),Vector3(983,14,220),Vector3(1024,7.5,218),Vector3(1040,7.5,218),Vector3(1080,7.5,218),Vector3(1160,7.5,218),Vector3(1160,7.5,188)],
	[Vector3(240,23,-198),Vector3(316,32,-215),Vector3(418,35,-272),Vector3(526,39,-321),Vector3(633,47,-392),Vector3(725,55,-480),Vector3(799,51,-567),Vector3(850,44,-647),Vector3(895,35,-713),Vector3(923,33,-726),Vector3(972,33,-748)],
	[Vector3(1040,7.5,218),Vector3(1018,11.0,172),Vector3(1014,16.,103),Vector3(993,21.,23),Vector3(1014,26.,-85),Vector3(1000,31.,-190),Vector3(969,31.,-322),Vector3(996,36.,-422),Vector3(1001,42.,-524),Vector3(1023,39.,-626),Vector3(1035,33.,-720),Vector3(972,33.,-748)]
]
const OUTER_WAYS := [
	[Vector3(0,15,39),Vector3(4,17,103),Vector3(-16,16,163),Vector3(-39,16,227),Vector3(0,14.9,285),Vector3(-15,17.5,338),Vector3(20,18.5,394),Vector3(40,23,458),Vector3(16,21,520),Vector3(14,23,555),Vector3(-9,26,601),Vector3(0,27,635),Vector3(20,27,667),Vector3(12,32,716),Vector3(30,42,772),Vector3(11,51,815)],
	[Vector3(-132,14,242),Vector3(-190,19,270),Vector3(-248,23,291),Vector3(-320,26,324),Vector3(-376,28,340),Vector3(-440,29,376),Vector3(-503,35,387),Vector3(-542,38,394),Vector3(-575,39,360)],
	[Vector3(-260,15.5,-90),Vector3(-300,22,-111),Vector3(-362,29,-139),Vector3(-415,29,-168),Vector3(-426,39,-226),Vector3(-405,56,-280),Vector3(-408,76,-332),Vector3(-430,86,-370),Vector3(-450,94,-402),Vector3(-460,96,-425)],
	[Vector3(241,14,80),Vector3(264,10,102),Vector3(295,16,122),Vector3(320,25,163),Vector3(361,42,176),Vector3(386,59,194),Vector3(370,66,230),Vector3(399,78,275),Vector3(459,72,327),Vector3(512,58,355),Vector3(582,54,354),Vector3(648,51,376)],
	[Vector3(-371,28,340),Vector3(-334,28,405),Vector3(-303,36,469),Vector3(-237,38,503),Vector3(-169,34,521),Vector3(-91,24,514),Vector3(-33,22,518),Vector3(16,21,520)]
]
const SILVER_PINE := preload("res://v12_silver_pine.gd")
var _silver_village_firs := false
var _shapes: Dictionary = {}
var _batches: Dictionary = {}
var _solids: Dictionary = {}
var _rotors: Array[Node3D] = []
var _closed := false
var _robetta_terrain_paint:ShaderMaterial
var _massif_dye: ShaderMaterial
var _v11_legacy_nodes: Array[MultiMeshInstance3D] = []
var _v11_low_grass: ShaderMaterial
var _v11_low_petals: ShaderMaterial
var _v11_legacy_weight := 1.
var _v11_legacy_visible := true
var _v11_sent_weight := -1.
var scene_counts := {"trees":0, "flowers":0, "instances":0, "batches":0}

const ROBETTA := preload("res://v39_robetta_layout.gd")
const WAKE:=preload("res://v27_terrain.gd")
var sheet_pixels:=PackedByteArray()
var sheet_relief:=PackedFloat32Array()
func _ready()->void:
	_terrain()
	_water()
	_closed=true

func region_at(x:float,z:float)->String:
	if Vector2(x/500.,z/410.).length()<1.035:return R312_NAMES.COUNTRY
	if terrain_height(x,z)<-.3:return R312_NAMES.COUNTRY + " · 海湾"
	return "无名海岸"

func _region(x: float, z: float) -> int:
	if in_city(x,z): return 0
	var p := Vector2(x + sin(z*0.029)*13.0, z + cos(x*0.026)*14.0)
	var index := 0
	var nearest := INF
	for j in 6:
		var dis := p.distance_squared_to(CENTERS[j])
		if dis < nearest:
			nearest = dis
			index = j
	return index

func _d2(x: float, z: float, cx: float, cz: float, rx: float, rz: float) -> float:
	var u := (x-cx)/rx
	var v := (z-cz)/rz
	return u*u + v*v

func _field(x: float,z: float, n: float, d: float) -> float:
	if x< -1040. or z>1040. or (z< -1040. and x<538.): return -24.+2.8*d
	var h := 15.0 + 18.0*n + 3.6*d + sin(x*0.033+z*0.02)*2.9
	# Snow range: offset ridges frame the valley rather than forming a wall.
	if z < -110.0:
		var m := smoothstep(100.0,230.0,-z)*smoothstep(200.0,70.0,x)
		var a := 1.0 - sqrt(_d2(x,z,5,-312,123,128))
		var b := 1.0 - sqrt(_d2(x,z,-190,-295,133,145))
		var c := 1.0 - sqrt(_d2(x,z,-90,-368,136,114))
		var e := 1.0 - sqrt(_d2(x,z,82,-232,73,100))
		h += m * (14.0 + 17.0*absf(n) + 9.0*d + maxf(0.0,maxf(maxf(a*90.0,b*77.0),maxf(c*60.0,e*58.0))))
	# Sandstone mesas partly terraced by erosion.
	if x > 82 and z < -26:
		var f := smoothstep(82.0,199.0,x)*smoothstep(26.0,149.0,-z)
		h += f * (5.0 + smoothstep(0.09,0.29,n+0.14*d)*18.0 + smoothstep(0.38,0.51,n)*7.0)
	# Separate peninsula, the bell lake and a winding tidal inlet.
	h -= 35.0*(1.0-smoothstep(0.30,1.23,_d2(x,z,-243,54,100,65)+d*0.2))
	h -= 36.0*(1.0-smoothstep(0.48,1.32,_d2(x,z,316,245,140,95)+d*0.12))
	h -= 36.0*(1.0-smoothstep(0.27,1.25,_d2(x,z,-325,-221,59,44)+d*0.17))
	var river := 147.0 + sin(z*0.028)*24.0 - maxf(z-145.0,0.0)*0.44
	h -= smoothstep(16.0,127.0,z)*38.0*(1.0-smoothstep(9.0,38.0,absf(x-river)+3.0*d))
	h -= 35.0 * smoothstep(351.0,433.0, sqrt(x*x+z*z) + sin(x*0.027+z*0.022)*12.0 + 37.0*n + d*12.0)
	# Clear, gently sloping village platforms; the nearest terrain is inviting.
	var p := Vector2(x,z)
	for i in 6:
		var center: Vector2 = CENTERS[i]
		if absf(center.x-x)>85.0 or absf(center.y-z)>85.0: continue
		var fade := smoothstep(37.0 if i != 0 else 48.0,65.0 if i != 0 else 82.0,p.distance_to(center))
		h = lerpf(float(LEVELS[i]) + 0.23*sin(0.064*x+0.056*z), h, fade)
	if absf(x)<60.0 and z<65.0 and z> -52.0:
		h = lerpf(17.1 + smoothstep(-30.0,2.0,z)*3.0, h, smoothstep(19.0,50.0,sqrt(x*x + z*z)))
	var outer_mix := maxf(smoothstep(315.,477.,Vector2(x,z).length()),smoothstep(313.,377.,x)*smoothstep(155.,208.,z))
	if outer_mix > .001:
		h = lerpf(h,_outer(x,z,n,d),outer_mix)
	h = _plateau(h,x,z,0.,635.,43.,25.,27.)
	h = _plateau(h,x,z,-575.,360.,49.,32.,39.)
	h = _plateau(h,x,z,-460.,-425.,17.,26.,96.)
	if x < -387. and x > -579. and z < -414. and z > -541.:
		var cliff := Vector2(x+460.,z+425.)
		var tangent := Vector2(-.493,-.870)
		var ahead := cliff.dot(tangent)
		var width := absf(cliff.cross(tangent))
		h -= 57.*smoothstep(7.8,17.5,ahead)*(1.-smoothstep(28.,68.,width))*(1.-smoothstep(66.,115.,ahead))
	h = _plateau(h,x,z,370.,230.,20.,38.,66.)
	if x>581. and z> -1145. and z<655.:
		h = _east_country(h,x,z,n,d)
	var blend := smoothstep(-121.0,-98.0,x)*smoothstep(211.0,183.0,x)*smoothstep(-186.0,-155.0,z)*smoothstep(82.0,54.0,z)
	return lerpf(h, 17.0-(z+62.0)*0.020, blend)

func _plateau(h: float,x: float,z: float,cx: float,cz: float,r: float,fade: float,y: float) -> float:
	if absf(x-cx)>r+fade or absf(z-cz)>r+fade: return h
	return lerpf(y,h,smoothstep(r,r+fade,Vector2(x-cx,z-cz).length()))

func _ridge(x:float,z:float,cx:float,cz:float,rx:float,rz:float,peak:float,detail:float) -> float:
	var d := sqrt(_d2(x,z,cx,cz,rx,rz))
	var f := clampf(1.-d+detail*(.13*minf(d,1.)),0.,1.)
	return peak*pow(f,1.09)

func alpine_river_x(z: float) -> float:
	return -103.0+sin(z*.015)*24.0-.132*(z-640.0)

func _outer(x:float,z:float,n:float,d:float) -> float:
	var span := pow(pow(absf(x)/868.,3.0)+pow(absf(z)/961.,3.0),0.333333)
	var h := 23.+29.*n+7.*d+sin((x+z)*.014+d)*5.5
	var wx := x+12.*d
	var wz := z+20.*n
	if z>350. and absf(x)<575.:
		var a := _ridge(wx,wz,-270.,722.,205.,248.,144.,d)
		var b := _ridge(wx,wz,-353.,813.,174.,207.,154.,d)
		var c := _ridge(wx,wz,257.,723.,184.,231.,139.,d)
		var e := _ridge(wx,wz,344.,613.,211.,188.,116.,d)
		var f := _ridge(wx,wz,86.,853.,181.,95.,92.,d)
		h += maxf(maxf(a,b),maxf(maxf(c,e),f))+maxf(0.,minf(a,b)+minf(c,e))*.117
		var cr := absf(x-alpine_river_x(z))
		var river_strength := smoothstep(447.,488.,z)*smoothstep(851.,806.,z)
		h -= (1.-smoothstep(2.7,10.0,cr))*(3.9+1.7*n)*river_strength
	if x > 265. and z > 125.:
		h += 63.*smoothstep(0.,.95,1.22-sqrt(_d2(x,z,442.,269.,262.,170.)))
		h += 27.*smoothstep(.1,.36,n+d*.24)*smoothstep(319.,470.,x)
	if x < -380. and z > 110.:
		h += 18.*smoothstep(0.,1.,1.23-sqrt(_d2(x,z,-584.,322.,238.,227.)))
		var shelf := _ridge(wx,wz,-747.,369.,202.,151.,46.,d)
		h += shelf
	if x < -290. and z < -282.:
		var cliff_line := -510.0+.20*(x+450.)+13.*sin(x*.022)+n*16.
		var on_land := smoothstep(-17.,16.,z-cliff_line)
		var west_rim := smoothstep(-740.,-554.,x)*smoothstep(-325.,-445.,x)
		h += on_land*west_rim*74.*smoothstep(-295.,-415.,z)
		h -= (1.-on_land)*west_rim*78.
		var ridge := maxf(_ridge(wx,wz,-335.,-698.,244.,188.,117.,d),_ridge(wx,wz,-158.,-727.,170.,174.,138.,d))
		h += ridge
	if z < -430. and x > -325.:
		h += maxf(_ridge(wx,wz,198.,-747.,245.,173.,111.,d),_ridge(wx,wz,413.,-705.,197.,168.,82.,d))
	h -= 62.*smoothstep(.85,1.16,span+0.036*n+0.014*d)
	return h

func _east_country(old:float,x:float,z:float,n:float,d:float) -> float:
	# A long chalk promontory around a sheltered, traded waterway.
	# All heights are sampled by the same grid as the western region.
	var head := 1028.+94.*exp(-pow((z+746.)/194.,2.))+160.*exp(-pow((z-142.)/190.,2.))
	head += 36.*sin((z+96.)*.008+1.1*n)+12.*d
	var edge := smoothstep(head-54.,head+57.,x)
	var coast := 24.+23.*n+5.2*d+4.9*sin(z*.011+x*.014)
	var low_terrace := 9.*smoothstep(0.40,0.76,1.15-_d2(x,z,924.,-489.,286.,538.))
	var high := maxf(_ridge(x+16.*d,z+11.*n,741.,-644.,190.,278.,77.,d),_ridge(x+13.*d,z+13.*n,734.,-297.,178.,247.,58.,d))
	var north := _ridge(x+13.*d,z+12.*n,932.,-958.,192.,158.,40.,d)
	var south := _ridge(x+20.*d,z+12.*n,848.,378.,180.,167.,30.,d)
	var inlet := 49.*(1.-smoothstep(0.23,1.18,_d2(x,z,1144.,-248.,128.,207.)+.20*n))
	var scallop := 17.*(1.-smoothstep(.18,1.0,_d2(x,z,1103.,461.,153.,105.)+d*.14))
	var remote_water := 74.*maxf(smoothstep(516.,652.,z),smoothstep(1030.,1151.,-z))
	var east := coast+low_terrace+high+north+south-inlet-scallop-edge*65.-remote_water
	var wine := smoothstep(874.,917.,x)*smoothstep(1067.,1025.,x)*smoothstep(-856.,-795.,z)*smoothstep(-656.,-699.,z)
	east = lerpf(east,33.0,wine)
	var city := smoothstep(977.,1024.,x)*smoothstep(1313.,1294.,x)*smoothstep(42.,67.,z)*smoothstep(270.,242.,z)
	east = lerpf(east,7.50,city)
	var wide := absf(z-155.)
	var banks := smoothstep(7.9,12.0,wide)
	var trench := smoothstep(1028.,1035.,x)*smoothstep(1323.,1304.,x)*(1.-banks)
	east = lerpf(east,-3.6,trench)
	var weight := smoothstep(581.,787.,x)*(1.-remote_water/85.)
	return lerpf(old,east,clampf(weight,0.,1.))

func _restored_pad(x:float,z:float) -> bool:
	for at:Vector2 in RESTORED_WAYS:
		if Vector2(x,z).distance_squared_to(at)<152.: return true
	return false

func terrain_height(x: float, z: float) -> float:
	# The sloping jetty is part of the walkable ground; callers use negative
	# elevation to decide whether the traveller has reached open water.

	if _elev.is_empty(): return _field(x,z,_low.get_noise_2d(x,z),_fine.get_noise_2d(x,z))
	var u := clampf((x+EXT)/STEP, 0.0, W-0.001)
	var v := clampf((z+EXT)/STEP, 0.0, W-0.001)
	var i := int(u)+int(v)*N
	u -= floorf(u)
	v -= floorf(v)
	if u+v <= 1.0:
		return _elev[i]*(1.0-u-v)+_elev[i+1]*u+_elev[i+N]*v
	return _elev[i+N+1]*(u+v-1.0)+_elev[i+1]*(1.0-v)+_elev[i+N]*(1.0-u)

func height_at(x: float, z: float) -> float:
	return maxf(0.04,terrain_height(x,z))

func _ground(x: float, z: float) -> Vector3:
	return Vector3(x,height_at(x,z),z)

func _road(pts: Array, width: float = 3.4) -> void:
	for j in range(1,pts.size()):
		var a: Vector2 = pts[j-1]
		var b: Vector2 = pts[j]
		var count := ceili(a.distance_to(b)*0.67)
		for k in range(count+1):
			var pos := a.lerp(b,float(k)/count)
			var x0 := roundi((pos.x+EXT)/STEP)
			var z0 := roundi((pos.y+EXT)/STEP)
			var rad := ceili(width/STEP)+1
			for iz in range(z0-rad,z0+rad+1):
				for ix in range(x0-rad,x0+rad+1):
					if ix < 0 or iz < 0 or ix > W or iz > W: continue
					var index := iz*N + ix
					var dist := pos.distance_to(Vector2(ix*STEP-EXT,iz*STEP-EXT))
					_roads[index] = maxf(_roads[index], 1.0-smoothstep(width*0.54,width+1.9,dist))

func _lay_roads() -> void:
	_roads.resize(N*N)
	_road_grade.resize(N*N)
	_grade_mix.resize(N*N)
	_road([Vector2(-132,242),Vector2(-108,213),Vector2(-89,202),Vector2(-55,157),Vector2(-66,128),Vector2(-23,95),Vector2(0,44),Vector2(0,-62)],3.15)
	_road([Vector2(-260,-90),Vector2(-211,-78),Vector2(-177,-41),Vector2(-146,-48),Vector2(-123,-74),Vector2(-78,-75),Vector2(-49,-54),Vector2(-22,-59),Vector2(0,-62),Vector2(42,-73),Vector2(86,-75),Vector2(117,-119),Vector2(167,-132),Vector2(196,-176),Vector2(240,-198)])
	_road([Vector2(0,-62),Vector2(-24,-98),Vector2(-47,-129),Vector2(-51,-161),Vector2(-87,-176),Vector2(-88,-204),Vector2(-64,-236),Vector2(-64,-260),Vector2(-105,-305)],2.9)
	_road([Vector2(-260,-90),Vector2(-259,-149),Vector2(-227,-165),Vector2(-237,-214),Vector2(-196,-224),Vector2(-143,-249),Vector2(-118,-286),Vector2(-105,-305)],2.5)
	_road([Vector2(260,145),Vector2(236,123),Vector2(241,80),Vector2(202,42),Vector2(198,7),Vector2(218,-24),Vector2(195,-65),Vector2(232,-112),Vector2(240,-198)])
	_road([Vector2(0,-11),Vector2(42,10),Vector2(74,12),Vector2(119,39),Vector2(169,36),Vector2(202,42)],2.7)
	_road([Vector2(-260,-90),Vector2(-226,-33),Vector2(-173,-14),Vector2(-138,48),Vector2(-145,107),Vector2(-114,147),Vector2(-132,242)],2.7)
	_road([Vector2(-48,-54),Vector2(-43,-82),Vector2(-24,-98),Vector2(12,-103),Vector2(42,-73),Vector2(38,-37),Vector2(0,-24)],2.1)

	for way: Array in OUTER_WAYS: _grade_way(way)
	for way: Array in EAST_ROADS: _grade_way(way)

func _grade_way(way: Array) -> void:
	var road: Array = []
	for point: Vector3 in way: road.append(Vector2(point.x,point.z))
	travel_roads.append(road)
	_road(road,4.8)
	for j in range(1,way.size()):
		var a: Vector3 = way[j-1]
		var b: Vector3 = way[j]
		var ab := Vector2(b.x-a.x,b.z-a.z)
		var sq := ab.length_squared()
		var minx := maxi(0,floori((minf(a.x,b.x)+EXT-23.)/STEP))
		var minz := maxi(0,floori((minf(a.z,b.z)+EXT-23.)/STEP))
		var maxx := mini(W,ceili((maxf(a.x,b.x)+EXT+23.)/STEP))
		var maxz := mini(W,ceili((maxf(a.z,b.z)+EXT+23.)/STEP))
		for iz in range(minz,maxz+1):
			var z := iz*STEP-EXT
			for ix in range(minx,maxx+1):
				var x := ix*STEP-EXT
				var dir := Vector2(x-a.x,z-a.z)
				var t := clampf(dir.dot(ab)/sq,0.,1.)
				var dd := (dir-ab*t).length()
				var weight := (1.-smoothstep(5.5,23.0,dd))*maxf(smoothstep(282.,338.,Vector2(x,z).length()),smoothstep(292.,357.,x)*smoothstep(125.,182.,z))
				var i := iz*N+ix
				if weight > _grade_mix[i]:
					_grade_mix[i] = weight
					_road_grade[i] = lerpf(a.y,b.y,t)

func _road_at(x: float,z: float) -> float:
	var ix := roundi((x+EXT)/STEP)
	var iz := roundi((z+EXT)/STEP)
	return _roads[clampi(iz,0,W)*N +clampi(ix,0,W)]

func _biome_tint(x: float,z: float,h: float,noise: float, detail: float) -> Color:
	var g := Color("789a56").lerp(Color("b1bd70"),clampf(0.50+0.9*noise,0,1))
	var c := Color("428e70").lerp(Color("6caa70"),noise+0.5)
	g = g.lerp(c, smoothstep(0.0,0.75,1.28-_d2(x,z,-272,-82,206,217)+0.34*noise))
	c = Color("e1a360").lerp(Color("c27650"),0.5+noise*0.8)
	g = g.lerp(c,smoothstep(94,225,x+noise*32.0)*smoothstep(9,156,-z+noise*24.0))
	c = Color("c5cb7f").lerp(Color("e0ab89"),noise+0.38)
	g = g.lerp(c,smoothstep(82.0,205.0,z+noise*38.0)*smoothstep(-95.0,22.0,-x))
	g = g.lerp(Color("72bda1"), smoothstep(98.0,288.0,x+noise*22.0)*smoothstep(-68.0,110.0,z+noise*33.0))
	var snow := smoothstep(30.0,52.0,h + detail*5.0 - maxf(x-133.0,0.0)*0.65)*smoothstep(100.0,218.0,-z)
	g = g.lerp(Color("759399"),snow*0.91)
	g = g.lerp(Color("9aabaf"),smoothstep(40.0,57.0,h+detail*8.0)*snow)
	g = g.lerp(Color("ebcf95"),1.0-smoothstep(1.0,5.0,h+detail*2.0))
	if z > 395. and absf(x)<550.:
		var alpine := smoothstep(395.,520.,z)
		var high := smoothstep(64.,119.,h+7.*detail)
		g = g.lerp(Color("537b51").lerp(Color("a5bc63"),clampf(.48+1.31*noise+.35*detail,0.,1.)),alpine)
		g = g.lerp(Color("828f9a").lerp(Color("edf6fd"),smoothstep(101.,138.,h+9.*detail)),alpine*high)
	if x>314. and z>153.:
		g = g.lerp(Color("9f763b").lerp(Color("edb557"),noise+.51),smoothstep(314.,375.,x)*smoothstep(153.,218.,z)*.86)
	if x < -345. and z < -350.:
		g = g.lerp(Color("748e91").lerp(Color("adbcab"),detail+.4),smoothstep(345.,492.,-x)*smoothstep(350.,440.,-z)*.77)
	if z< -470.:
		g = g.lerp(Color("a1b1be"),smoothstep(74.,129.,h+9.*detail))
	if x>666. and z> -1090. and z<575.:
		var east_mix := smoothstep(680.,891.,x)
		var shingle := Color("74938b").lerp(Color("b0b28a"),clampf(.46+noise,0.,1.))
		var loam := Color("777d59").lerp(Color("b6ad70"),clampf(.56+noise*1.2+detail*.15,0.,1.))
		var vine := smoothstep(510.,725.,-z)*smoothstep(754.,930.,x)
		g = g.lerp(shingle.lerp(loam,vine),east_mix*.87)
		g = g.lerp(Color("c8b184"),east_mix*(1.-smoothstep(0.8,6.1,h))*.78)
	return g*(1.0+detail*0.137)

func _terrain() -> void:
	var result:Variant=WAKE.take()
	_elev=result.data
	_roads=result._roads
	travel_roads=result.travel_roads
	sheet_pixels=result.result_map
	sheet_relief=result.result_heights
	var sm := ShaderMaterial.new()
	sm.shader = Shader.new()
	sm.shader.code = """
shader_type spatial;
render_mode diffuse_lambert_wrap, specular_disabled;
uniform bool beyond=false;
uniform sampler2D grain: repeat_enable,filter_linear_mipmap;
uniform sampler2D v16_sky_field: repeat_enable,filter_linear_mipmap;
uniform vec4 v16_weather=vec4(0.);
uniform vec3 v16_to_sun=vec3(-.58,.69,.44);
uniform float v16_clock=0.;
varying vec3 point;
varying vec3 slope;
void vertex(){point=VERTEX;slope=NORMAL;}
void fragment(){
	vec2 p=point.xz;
	vec2 f=vec2(p.x/1.22,(p.y+12.)/.97);
	float rr=length(f);
	float ink=texture(grain,p*.0061).r-.5;
	float wash=texture(grain,p*.022+ink*.09).r-.5;
	float bite=texture(grain,vec2(p.x+point.y*.54,p.y-point.y*.72)*.24).r-.5;
	float crag=1.-smoothstep(.36,.83,normalize(slope).y+.22*wash);
	vec3 green=mix(vec3(.354,.51,.389),vec3(.665,.723,.472),.54+ink*.64+wash*.34);
	green*=.92+.29*ink+.19*bite;
	vec3 cliff=mix(vec3(.41,.47,.43),vec3(.66,.65,.53),.57+wash*.42+bite*.24);
	vec3 terrain=mix(green,cliff,crag*.64);
	terrain=mix(vec3(.767,.696,.517),terrain,smoothstep(.9,10.,point.y+2.*ink));
	float town=0.0;
	float plaza=1.-smoothstep(50.,58.,rr);
	float a=atan(f.x,f.y);
	float bending=2.2*sin(a*2.+rr*.013)+1.05*sin(a*4.-rr*.027);
	float lane=1.-smoothstep(2.6,5.6,abs(sin((rr-78.+bending)*.114))*9.);
	float cross=(1.-smoothstep(8.,12.,abs(p.x)))*smoothstep(-237.,-201.,p.y);
	float fan=abs(sin(atan(f.x,f.y)*3.65))*rr;
	float radial=1.-smoothstep(2.65,5.7,fan);
	float quay=1.-smoothstep(10.3,19.6,abs(rr-187.));
	float palace=smoothstep(-107.,-143.,p.y)*(1.-smoothstep(109.,133.,abs(p.x)));
	float base_stones=(1.-smoothstep(169.,177.,rr))*.61;
	base_stones*=smoothstep(-115.,-69.,p.y);
	float paver=max(base_stones,max(max(max(lane,plaza),max(cross,radial)),max(quay,palace)));
	vec2 freq=vec2(p.x+.51*floor(p.y*1.23),p.y)*vec2(.87,1.23);
	vec2 e=abs(fract(freq)-.5);
	vec2 aa=fwidth(freq);
	float mortar=clamp(max(smoothstep(.472-aa.x,.498+aa.x,e.x),smoothstep(.467-aa.y,.497+aa.y,e.y)),0.,1.);
	float near_view=1.-smoothstep(30.,190.,distance(CAMERA_POSITION_WORLD,point));
	vec3 stone=vec3(.755,.716,.633)+vec3(.13,.12,.11)*(ink*.31+wash*.67+bite*.45)-.125*mortar*near_view;
	terrain=mix(terrain,mix(green,stone,paver),town*smoothstep(1.,4.7,point.y));
	float cloud=smoothstep(.58,.78,texture(v16_sky_field,(p+v16_to_sun.xz*180.)*.0017+vec2(-.0034,.0012)*v16_clock).r);
	terrain*=mix(vec3(1.),vec3(.69,.76,.89),cloud*v16_weather.x*.43);
	ALBEDO=OUTPUT_IS_SRGB?terrain:pow(max(terrain,vec3(.001)),vec3(2.2));
	ROUGHNESS=.95;
}
"""
	# Use FastNoiseLite's native generator once; the runtime needs no
	# external terrain textures. Mipmaps keep the brushwork stable in flight.
	var pigment := FastNoiseLite.new()
	pigment.seed = 849112
	pigment.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	pigment.frequency = .023
	pigment.fractal_type = FastNoiseLite.FRACTAL_FBM
	pigment.fractal_octaves = 4
	pigment.fractal_gain = .51
	var tile := pigment.get_seamless_image(512,512,false,false,.15)
	tile.generate_mipmaps()
	sm.set_shader_parameter("grain",ImageTexture.create_from_image(tile))
	_robetta_terrain_paint=sm
	_massif_dye=sm.duplicate()
	_massif_dye.set_shader_parameter("beyond",true)

	for slot in result.chunks.size():
		var part:Array=result.chunks[slot]
		if part.is_empty(): continue
		_terrain_chunk((slot%17)*64,floori(slot/17.)*64,part,result.tessellation,sm)

func _terrain_chunk(x0:int,z0:int,part:Array,indices:PackedInt32Array,mat:Material)->void:
	var arrays:=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=part[0]
	arrays[Mesh.ARRAY_NORMAL]=part[1]
	arrays[Mesh.ARRAY_COLOR]=part[2]
	arrays[Mesh.ARRAY_TEX_UV]=part[3]
	arrays[Mesh.ARRAY_INDEX]=indices
	var surface := ArrayMesh.new()
	surface.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var mi := MeshInstance3D.new()
	mi.name = "Landscape_%d_%d" % [x0,z0]
	mi.mesh = surface
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

func v39_set_urban_shade(im:Image)->void:
	if is_instance_valid(_robetta_terrain_paint):
		_robetta_terrain_paint.set_shader_parameter("robetta_occlusion",ImageTexture.create_from_image(im))

func _water() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(7600,7600)
	var mi := MeshInstance3D.new()
	mi.name = "Tide · wavelets"
	var sm := ShaderMaterial.new()
	sm.shader = preload("res://v11_water.gdshader")
	sm.render_priority = -24 # ahead of mist, the airborne cloud banks and flight FX
	# Generate a small, seamless scalar field once. Both bodies share it;
	# its mip chain softens tiny ripples in flight with no extra viewports.
	var swell := FastNoiseLite.new()
	swell.seed = 21871
	swell.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	swell.frequency = .035
	swell.fractal_type = FastNoiseLite.FRACTAL_FBM
	swell.fractal_octaves = 3
	swell.fractal_gain = .445
	var swatch := swell.get_seamless_image(384,384,false,false,.16)
	swatch.generate_mipmaps()
	sm.set_shader_parameter("current",ImageTexture.create_from_image(swatch))
	mi.mesh = plane
	mi.material_override = sm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

# A compact XZ hash keeps contact checks local even in the dense woods.
func _kingdom_layout_pad(x:float,z:float)->bool:
	# Keep the authored bridges, streets and interior clear. _put suppression
	# occurs after scatter draws its random values, not before them.
	return (ROBETTA.rect(x-ROBETTA.CORE.x,z-ROBETTA.CORE.y)<1.008) or (absf(x-957.)<42. and absf(z+509.)<92.) or (absf(x-935.)<38.8 and z> -326.0 and z< -229.) or (absf(x-410.)<34.4 and z> -607.8 and z< -496.) or (absf(x-778.)<49.3 and z> -551.0 and z< -428.5)

func add_solid(at: Vector3, radius: float, height: float) -> void:
	if _restored_pad(at.x,at.z) or _kingdom_layout_pad(at.x,at.z): return
	var c := Vector4(at.x,at.z,at.y+height,radius+0.34)
	var r := radius+0.5
	for iz in range(floori((at.z-r)/16.0),floori((at.z+r)/16.0)+1):
		for ix in range(floori((at.x-r)/16.0),floori((at.x+r)/16.0)+1):
			var key := Vector2i(ix,iz)
			if not _solids.has(key): _solids[key] = []
			_solids[key].append(c)

func resolve_solids(p: Vector3) -> Vector3:
	var k := Vector2i(floori(p.x/16.0),floori(p.z/16.0))
	if not _solids.has(k): return p
	for shape: Vector4 in _solids[k]:
		if p.y>shape.z: continue
		var v := Vector2(p.x-shape.x,p.z-shape.y)
		if v.length_squared()<shape.w*shape.w:
			v = (v.normalized() if v.length_squared()>0.00001 else Vector2.RIGHT)*shape.w
			p.x = shape.x + v.x
			p.z = shape.y + v.y
	return p

func _process(delta: float) -> void:
	for n in _rotors:
		n.rotation.z += delta * 0.46

# Shared primitives are unit diameter / unit height. Four reusable visual
# families and custom per-instance tints keep the scene node count low.
func _shapes_init() -> void:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 0.94
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	var box := BoxMesh.new()
	box.material = m
	_shapes["box"] = box
	var sphere := SphereMesh.new()
	sphere.radius = 0.5
	sphere.height = 1.0
	sphere.radial_segments = 12
	sphere.rings = 7
	sphere.material = m
	_shapes["orb"] = sphere
	for spec in [["pole",8,0.5],["cone",8,0.0],["drum",16,0.5],["tier",12,0.34],["tower",12,0.405],["roof",4,0.17],["pine",7,0.0],["block",6,0.39]]:
		var cylinder := CylinderMesh.new()
		cylinder.height = 1.0
		cylinder.bottom_radius = 0.5
		cylinder.radial_segments = int(spec[1])
		cylinder.top_radius = float(spec[2])
		cylinder.rings = 0
		cylinder.material = m
		_shapes[spec[0]] = cylinder
	var carved_material := StandardMaterial3D.new()
	carved_material.vertex_color_use_as_albedo = true
	carved_material.vertex_color_is_srgb = true
	carved_material.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
	carved_material.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	carved_material.roughness = 1.
	var carving := SILVER_PINE.new()
	for i in 4:
		_shapes["silver_pine_"+str(i)]=carving.make(i,false,carved_material)
		_shapes["silver_snow_"+str(i)]=carving.make(i,true,carved_material)
	var ring := TorusMesh.new()
	ring.outer_radius = 0.5
	ring.inner_radius = 0.458
	ring.rings = 28
	ring.ring_segments = 6
	ring.material = m
	_shapes["ring"] = ring
	# One deliberately faceted low-poly icosahedron for crown clusters and stones.
	var phi := 1.61803399
	var points := [Vector3(-1,phi,0),Vector3(1,phi,0),Vector3(-1,-phi,0),Vector3(1,-phi,0),Vector3(0,-1,phi),Vector3(0,1,phi),Vector3(0,-1,-phi),Vector3(0,1,-phi),Vector3(phi,0,-1),Vector3(phi,0,1),Vector3(-phi,0,-1),Vector3(-phi,0,1)]
	var facets := [0,11,5,0,5,1,0,1,7,0,7,10,0,10,11,1,5,9,5,11,4,11,10,2,10,7,6,7,1,8,3,9,4,3,4,2,3,2,6,3,6,8,3,8,9,4,9,5,2,4,11,6,2,10,8,6,7,9,8,1]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(m)
	for f in range(0,facets.size(),3):
		var a: Vector3 = points[facets[f]].normalized()
		var b: Vector3 = points[facets[f+1]].normalized()
		var c: Vector3 = points[facets[f+2]].normalized()
		var face := (a+b+c).normalized()
		for v: Vector3 in [a,c,b]:
			st.set_normal((face*0.77+v*0.23).normalized())
			st.add_vertex(v*0.58)
	_shapes["clump"] = st.commit()
	_shapes["old_blossoms"] = _shapes["clump"]
	_v11_low_grass = ShaderMaterial.new()
	_v11_low_grass.shader = preload("res://v11_low_cover.gdshader")
	_v11_low_petals = ShaderMaterial.new()
	_v11_low_petals.shader = _v11_low_grass.shader
	_v11_low_petals.set_shader_parameter("petals",true)
	var mat_grass := _v11_low_grass
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(mat_grass)
	for a in 5:
		var direction := Vector3.RIGHT.rotated(Vector3.UP,a*2.4)
		var stem := direction*0.46
		var side := direction.cross(Vector3.UP)*0.09
		for v: Vector3 in [stem-side,stem+side,stem*1.62+Vector3.UP*(1.0-0.075*a)]:
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(0,v.y))
			st.add_vertex(v)
	_shapes["grass"] = st.commit()

func _r(a: float,b: float) -> float:
	return _rng.randf_range(a,b)

func _put(kind:String, p:Vector3, s:Vector3, tint:Color, spin:Vector3 = Vector3.ZERO) -> void:
	if _kingdom_layout_pad(p.x,p.z): return
	if kind in ["grass","old_blossoms","clump","pine","pole"] and _restored_pad(p.x,p.z): return
	var key := kind
	if kind.begins_with("silver_"):
		if _restored_pad(p.x,p.z): return
		if _silver_village_firs: key += ":village"
		key += ":%d:%d" % [floori(p.x/86.),floori(p.z/86.)]
	elif kind in ["grass","old_blossoms","clump","pine","pole"]:
		var spacing := 64.0 if kind in ["grass","old_blossoms"] else 192.0
		key += ":%d:%d" % [floori(p.x/spacing),floori(p.z/spacing)]
	if not _batches.has(key): _batches[key] = [kind,[],[]]
	var batch: Array = _batches[key]
	var b := Basis.from_euler(spin).scaled_local(s)
	batch[1].append(Transform3D(b,p))
	batch[2].append(tint)
	scene_counts.instances += 1

func _flush() -> void:
	for key: String in _batches:
		var batch: Array = _batches[key]
		var kind: String = batch[0]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = _shapes[kind]
		mm.instance_count = batch[1].size()
		for i in mm.instance_count:
			mm.set_instance_transform(i,batch[1][i])
			mm.set_instance_color(i,batch[2][i])
		var mi := MultiMeshInstance3D.new()
		mi.name = key.replace(":","_")
		mi.multimesh = mm
		if kind in ["grass","old_blossoms"]:
			mi.visibility_range_end = 121.0
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.material_override = _v11_low_grass if kind=="grass" else _v11_low_petals
			mi.extra_cull_margin=1.6
			_v11_legacy_nodes.append(mi)
		elif kind.begins_with("silver_"):
			mi.visibility_range_end = 828.
			mi.visibility_range_end_margin = 65.
			mi.lod_bias = .72
		elif kind in ["clump","pole","pine"]:
			mi.visibility_range_end = 790.0
			mi.visibility_range_end_margin = 58.0
		add_child(mi)
		scene_counts.batches += 1
	_batches.clear()

func _block(p: Vector3, s: Vector3, paint: Color, yaw: float = 0.0) -> void:
	_put("box",p,s,paint,Vector3(0,yaw,0))

func _shaft(p: Vector3, diameter: float, h: float, paint: Color, kind: String = "drum") -> void:
	_put(kind,p+Vector3.UP*h*0.5,Vector3(diameter,h,diameter),paint)

func _beam(a: Vector3,b: Vector3,r: float,paint: Color,kind: String = "pole") -> void:
	var delta := b-a
	var axis := Quaternion(Vector3.UP,delta.normalized()).get_euler()
	_put(kind,(a+b)*0.5,Vector3(r,delta.length(),r),paint,axis)

func _light(at: Vector3, r: float, color: Color = GOLD) -> void:
	_put("orb",at,Vector3.ONE*r,color)

func _spoke(node: Node3D, at: Vector3, size: Vector3, color: Color, rot: float = 0.0) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.9
	mesh.material = m
	var inst := MeshInstance3D.new()
	inst.mesh = mesh
	inst.position = at
	inst.rotation.z = rot
	node.add_child(inst)

func _mill(x: float,z: float,scale_by: float) -> void:
	var p := _ground(x,z)
	var s := scale_by
	add_solid(p,3.7*s,20.0*s)
	_shaft(p-Vector3.UP*1.1,8.5*s,2.5*s,STONE)
	_shaft(p+Vector3.UP*1.1*s,7.7*s,12.8*s,MARBLE,"tower")
	_shaft(p+Vector3.UP*6.5*s,7.3*s,0.55*s,WOOD)
	_shaft(p+Vector3.UP*12.4*s,7.0*s,1.25*s,WOOD)
	_shaft(p+Vector3.UP*13.55*s,9.15*s,6.0*s,COPPER,"cone")
	_shaft(p+Vector3.UP*17.05*s,4.1*s,2.83*s,Color("ad493c"),"cone")
	_shaft(p+Vector3.UP*19.4*s,0.26*s,2.25*s,GOLD,"pole")
	_light(p+Vector3.UP*21.7*s,0.75*s)
	_block(p+Vector3(0,1.85,3.74)*s,Vector3(1.49,3.7,0.28)*s,WOOD)
	for j in 8:
		var a := float(j)*PI/4
		var radius := Vector3(sin(a),0,cos(a))
		_block(p+(radius*3.37+Vector3.UP*8.6)*s,Vector3(0.87,1.85,0.43)*s,SLATE,a)
		_block(p+(radius*3.59+Vector3.UP*8.55)*s,Vector3(0.5,1.28,0.04)*s,GOLD,a)
		_block(p+(radius*3.08+Vector3.UP*12.0)*s,Vector3(0.28,4.0,0.48)*s,WOOD,a)
	var axle := p+Vector3(0,12.3,4.7)*s
	_beam(axle-Vector3.BACK*3.8*s,axle+Vector3.BACK*0.55*s,0.67*s,WOOD)
	_light(axle+Vector3.BACK*0.48*s,1.45*s,GOLD)
	var rot := Node3D.new()
	rot.name = "Sails"
	rot.position = axle
	rot.scale = Vector3.ONE*s
	rot.rotation.z = 0.49
	add_child(rot)
	_rotors.append(rot)
	for j in 4:
		var angle := j*PI*0.5
		var arm := Vector3.UP.rotated(Vector3.BACK,angle)
		var edge := Vector3.RIGHT.rotated(Vector3.BACK,angle)
		_spoke(rot,arm*4.76,Vector3(0.32,9.55,0.28),WOOD,angle)
		_spoke(rot,arm*6.0+edge*0.87,Vector3(1.66,6.9,0.16),IVORY,angle)
		_spoke(rot,arm*8.6+edge*0.87+Vector3.BACK*0.11,Vector3(1.66,0.54,0.13),COPPER,angle)
		for i in 4:
			_spoke(rot,arm*(2.7+2.24*i)+edge*0.87+Vector3.BACK*0.11,Vector3(1.91,0.13,0.13),WOOD,angle)

func _windplain() -> void:
	_mill(-22.0,-49.0,1.08)
	_mill(77.0,-9.0,0.68)
	var p := _ground(15,-91)
	add_solid(p,4.9,39)
	_shaft(p-Vector3.UP,12.0,3.5,STONE)
	_shaft(p+Vector3.UP*2,9.6,19.0,MARBLE,"tower")
	for h in [4.0,15.0,20.0,27.5]:
		_shaft(p+Vector3.UP*h,10.1 if h<16.0 else 9.4,0.65,SLATE)
	for i in 8:
		var a := i*PI*0.25
		var v := Vector3(sin(a),0,cos(a))
		_shaft(p+v*3.7+Vector3.UP*20,0.71,7.7,MARBLE,"pole")
		_block(p+v*4.38+Vector3.UP*11.2,Vector3(0.94,4.5,0.54),NIGHT,a)
		_block(p+v*4.69+Vector3.UP*11.2,Vector3(0.4,3.86,0.04),GOLD,a)
		_block(p+v*4.88+Vector3.UP*17.5,Vector3(1.5,3.6,0.22),Color("29838b"),a)
	_shaft(p+Vector3.UP*22.0,4.1,4.4,GOLD,"tier")
	_shaft(p+Vector3.UP*27.7,11.0,12.5,Color("317784"),"cone")
	_shaft(p+Vector3.UP*38.1,2.1,4.7,GOLD,"cone")
	_light(p+Vector3.UP*42.4,1.34)
	# Woven fence at spawn follows the rise down to the first village.
	for sign_x: float in [-1.0,1.0]:
		var last := Vector3.ZERO
		for k in 9:
			var pt := _ground(sign_x*(5.9+sin(k*0.5)*0.55),3.0-k*3.6)
			_shaft(pt-Vector3.UP*0.17,0.22,1.56,WOOD,"pole")
			if k>0 and k!=5:
				for y in [0.48,1.04]:
					_beam(last+Vector3.UP*y,pt+Vector3.UP*y,0.13,Color("ad7850"),"box")
			last = pt
	for j in 2:
		var sign_x := -1.0 if j==0 else 1.0
		var foot := _ground(5.7*sign_x,-9.8)
		_shaft(foot,0.17,5.15,WOOD,"pole")
		_light(foot+Vector3.UP*5.2,0.36)
		_block(foot+Vector3(0,4.78,0),Vector3(2.3,0.10,0.14),GOLD)
		_block(foot+Vector3(0,3.44,0),Vector3(1.57,2.44,0.08),Color("197f86"))
		_put("box",foot+Vector3(0,3.6,0.05),Vector3(0.65,0.65,0.07),GOLD,Vector3(0,0,PI*0.25))
		_put("box",foot+Vector3(0,3.6,0.09),Vector3(0.31,0.31,0.07),IVORY,Vector3(0,0,PI*0.25))

func _forest() -> void:
	var p := _ground(-279,-108)
	add_solid(p,4.8,23)
	_shaft(p-Vector3.UP,10.7,21.0,WOOD,"block")
	for i in 11:
		var a := i*TAU/11
		var v := Vector3(cos(a),0,sin(a))
		var end := p+v*_r(8,14)+Vector3.UP*_r(19,30)
		_beam(p+Vector3.UP*_r(8,15),end,2.6,WOOD)
		_beam(p+Vector3.UP*3.6,p+v*9.0-Vector3.UP*0.6,2.4,WOOD,"block")
		_put("clump",end,Vector3(14,11,14),Color("438567").lerp(Color("8dc96a"),_r(0,1)))
		_put("clump",end+v*4.5,Vector3(9,8,11),Color("75a546"))
		if i%2==0:
			_beam(end,end-Vector3.UP*10,0.11,GOLD)
			_shaft(end-Vector3.UP*12.0,1.8,2.2,GOLD,"tier")
			_light(end-Vector3.UP*12.4,0.8)
	_put("clump",p+Vector3.UP*31,Vector3(24,19,24),Color("7fb85c"))
	for i in 3:
		var gate := _ground(-260,-107-i*8)
		var h := 11.5-i*1.6
		for side: float in [-1,1]:
			var col := gate+Vector3.RIGHT*4.9*side
			add_solid(col,1.12,h)
			_shaft(col-Vector3.UP,2.33,h+1,Color("819783"),"block")
			_shaft(col+Vector3.UP*(h-1.8),2.27,0.36,GOLD,"pole")
			_light(col+Vector3.UP*(h+1.0),1.6,Color("8fc373"))
		_block(gate+Vector3.UP*h,Vector3(13,1.35,2.0),Color("517a67"))
		_put("ring",gate+Vector3.UP*(h-1.45),Vector3.ONE*2.1,GOLD,Vector3(PI/2,0,0))

func _summit() -> void:
	var p := _ground(-119,-326)
	add_solid(p,10.2,26)
	_shaft(p-Vector3.UP*2,23.0,4.2,SLATE)
	_shaft(p,20,10.1,Color("dce1de"))
	for h in [2,8,10]:
		_shaft(p+Vector3.UP*h,20.8,0.7,Color("6387a1"))
	for j in 16:
		var a := j*PI/8
		var v := Vector3(sin(a),0,cos(a))
		_block(p+Vector3.UP*5.15+v*9.87,Vector3(1.36,4.7,0.78),SLATE,a)
		_block(p+Vector3.UP*5.2+v*10.35,Vector3(0.484,4.0,0.14),GOLD,a)
	_put("orb",p+Vector3.UP*11.0,Vector3(19.8,20,19.8),Color("416683"))
	var c := p+Vector3.UP*22.5
	_shaft(p+Vector3.UP*17,3.9,5.3,GOLD)
	_light(c,4.0,GOLD)
	for angle in [0.0,1.1,2.2]:
		_put("ring",c,Vector3.ONE*(22.0+angle),GOLD,Vector3(1.17,angle,0.07))
		_light(c+Vector3(0,10.04,4.25).rotated(Vector3.UP,angle),1.4,IVORY)
	_beam(c-Vector3(4,4,2),c+Vector3(11,11,5.5),2.1,NIGHT)
	_beam(c+Vector3(10,10,5),c+Vector3(13,13,6.5),3.0,GOLD)
	for i in 10:
		var q := _ground(-155+_r(-27,24),-254+_r(-21,21))
		var h := _r(4,13)
		_put("cone",q+Vector3.UP*h*0.39,Vector3(3.8,h,3.8),Color("a7e4f6"),Vector3(0,_r(0,PI),_r(-0.35,0.35)))

func _canyon() -> void:
	var p := _ground(246,-225)
	# Natural stone arch with an open centre, cut at flight height.
	for j in 17:
		var a := PI*j/16.0
		var c := p+Vector3(cos(a)*16.7,sin(a)*16.7+5.0,0.0)
		_put("box",c,Vector3(6.2+sin(a*3)*0.89,3.73,_r(6.0,8.2)),Color("a55537").lerp(Color("df8c4c"),_r(0.22,0.89)),Vector3(0,0,a))
		if j%4==0: _light(c+Vector3.BACK*3.81,0.96,GOLD)
	for side: float in [-1.0,1.0]:
		var base := p+Vector3.RIGHT*16.7*side
		_shaft(base-Vector3.UP*2,11.6,9.1,Color("c57948"),"block")
		add_solid(base,4.3,15.0)
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var strata := [0.0,.10,.17,.31,.46,.54,.64,.74,.86,.94,1.0]
	var faces := 17
	var palette := [Color("#b28a70"),Color("#b0917e"),Color("#a58170"),Color("#bc997e"),Color("#a8836a"),Color("#b5957c"),Color("#ac8b79"),Color("#926f62"),Color("#ad8b78"),Color("#ab8671"),Color("#b79a83")]
	for i in 34:
		var a := (float(i)*2.399963)+0.67
		var q := _ground(240.0+cos(a)*_r(54,125),-198.0+sin(a)*_r(54,127))
		if q.y<2.0 or _road_at(q.x,q.z)>0.035: continue
		var size := _r(10,24)
		var h := _r(14,48)
		var offset := vertices.size()
		var lean := Vector2(_r(-3.7,3.7),_r(-3.2,3.2))
		var seed_r := _r(0.0,TAU)
		var narrow := _r(0.42,0.77)
		var overburden := _r(0.0,1.0)
		for row in strata.size():
			var y: float = strata[row]
			var taper := lerpf(0.75,narrow,smoothstep(0.10,0.88,y)) if row>0 else .86
			if row==1: taper *= 0.89
			if row==5: taper *= 1.10
			if row==8: taper *= 0.91
			if row==10: taper *= 0.77
			var base_height := y*(h+2.3)-2.8
			for seg in faces:
				var theta := float(seg)*TAU/float(faces)
				var flute := .87+.075*sin(theta*3.0+seed_r)+.085*cos(theta*5.0+seed_r*.9)+.059*sin(theta*7.0+y*4.0)
				var r := size*taper*flute
				var contour := Vector3(cos(theta)*r+lean.x*y*y,base_height+sin(theta*3.0+seed_r)*.86+cos(theta*4.0+row*.57)*.62,sin(theta)*r*.75+lean.y*y*y)
				vertices.append(q+contour)
				normals.append(Vector3(cos(theta),.06+.30*(1.0-y)+.04*sin(theta*5.0+seed_r),sin(theta)/.75).normalized())
				var c: Color = palette[row]
				colors.append(c.lerp(Color("#685955"),(1.0-flute)*.57+overburden*.19))
		for row in range(strata.size()-1):
			for seg in faces:
				var aa := offset+row*faces+seg
				var bb := offset+row*faces+(seg+1)%faces
				var cc := aa+faces
				var dd := bb+faces
				indices.append_array(PackedInt32Array([aa,bb,cc,bb,dd,cc]))
		var cap := vertices.size()
		vertices.append(q+Vector3(lean.x,h-0.35,lean.y))
		normals.append(Vector3.UP)
		colors.append(Color("#ab8f7c"))
		var rim := offset+(strata.size()-1)*faces
		for seg in faces:
			indices.append_array(PackedInt32Array([rim+seg,rim+(seg+1)%faces,cap]))
		add_solid(q,size*0.45,h+0.8)
	if not vertices.is_empty():
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = vertices
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_COLOR] = colors
		arrays[Mesh.ARRAY_INDEX] = indices
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		var rock := MeshInstance3D.new()
		rock.name = "Amber canyon — eroded pinnacles"
		rock.mesh = mesh
		var material := ShaderMaterial.new()
		material.shader = preload("res://strata.gdshader")
		rock.material_override = material
		add_child(rock)

func _harbor() -> void:
	var p := _ground(284,149)
	add_solid(p,4.7,30)
	_shaft(p-Vector3.UP*2.0,12.0,4.0,SLATE)
	for j in 5:
		_shaft(p+Vector3.UP*(2.0+j*4.2),9.6-j*0.82,4.2,IVORY if j%2==0 else Color("c84c38"),"tower")
	_shaft(p+Vector3.UP*23,9.45,1.3,NIGHT)
	_shaft(p+Vector3.UP*24.2,4.7,4.4,Color("ffda86"))
	for j in 12:
		var a := TAU*j/12
		var v := Vector3(sin(a),0,cos(a))
		_shaft(p+v*4.36+Vector3.UP*24.15,0.16,1.48,SLATE,"pole")
		_shaft(p+v*2.65+Vector3.UP*24.15,0.23,4.45,NIGHT,"pole")
	_put("ring",p+Vector3.UP*25.60,Vector3(9.1,3.9,9.1),NIGHT)
	_shaft(p+Vector3.UP*28.60,7.2,4.2,SLATE,"cone")
	_shaft(p+Vector3.UP*32.5,0.3,3.6,WOOD,"pole")
	_light(p+Vector3.UP*36.0,0.95,GOLD)
	# A jetty drops from the dry harbour to the waterline.
	for j in 35:
		var z := 175.0+j*1.46
		var y := maxf(0.95,6.62-0.23*maxf(0.0,float(j-1)))
		_block(Vector3(270,y,z),Vector3(5.1,0.45,1.38),Color("a1704b").lerp(Color("ce9863"),_r(0,0.5)))
		if j%3==0:
			for side: float in [-1.0,1.0]:
				var at := Vector3(270+side*2.7,0.0,z)
				_shaft(at-Vector3.UP,0.5,y+2.0,WOOD,"pole")
				_shaft(at+Vector3.UP*(y+0.63),0.55,0.24,GOLD,"pole")
	for v: Vector2 in [Vector2(248,223),Vector2(293,239),Vector2(338,206),Vector2(213,249),Vector2(313,276)]:
		if terrain_height(v.x,v.y)>0.0: continue
		var q := Vector3(v.x,0,v.y)
		_put("clump",q,Vector3(9.0,3.0,4.2),WOOD)
		_block(q+Vector3.UP*1.25,Vector3(5.9,0.22,2.5),Color("d59461"))
		_shaft(q,0.26,11.6,WOOD,"pole")
		for i in 10:
			var w := 4.6-0.41*i
			_block(q+Vector3(w*0.5,2.2+i*0.82,sin(i*PI/10)*1.23),Vector3(w,0.9,0.15),COPPER if i==2 else IVORY)
		_block(q+Vector3(0.91,11,0),Vector3(1.82,0.91,0.13),Color("cd5140"))

func _garden() -> void:
	var p := _ground(-147,262)
	add_solid(p,7.4,35)
	_block(p,Vector3(17,2.0,17),Color("939490"))
	_block(p+Vector3.UP*1.1,Vector3(14.4,1.5,14.4),MARBLE)
	for j in 5:
		var y := 1.6+j*5.15
		var w := 11.3-1.38*j
		var q := p+Vector3.UP*y
		_block(q+Vector3.UP*1.75,Vector3(w,3.7,w),Color("e7b577"))
		for side: float in [-1.0,1.0]:
			for other: float in [-1.0,-0.33,0.33,1.0]:
				_block(q+Vector3(w*0.5*side,1.8,w*0.50*other),Vector3(0.42,4.4,0.53),Color("913c38"))
				_block(q+Vector3(w*0.5*other,1.8,w*0.50*side),Vector3(0.53,4.4,0.42),Color("913c38"))
			for other: float in [-1.0,1.0]:
				var edge := Vector3(side,0,other)*(w+4)*0.5
				_beam(q+edge*0.68+Vector3.UP*3.65,q+edge+Vector3.UP*4.1,0.34,GOLD,"box")
				_light(q+edge+Vector3.UP*4.12,0.62,GOLD)
		_block(q+Vector3.UP*3.12,Vector3(w+4.3,0.44,w+4.3),Color("84383b"))
		_put("roof",q+Vector3.UP*4.81,Vector3((w+4.5)*1.414,3.1,(w+4.5)*1.414),Color("344b63"),Vector3(0,PI/4,0))
	_shaft(p+Vector3.UP*27.85,2.7,7.8,GOLD,"cone")
	for j in 3:
		_light(p+Vector3.UP*(29.0+1.66*j),2.38-0.42*j)
	for i in 11:
		var x := -130+sin(float(i)*0.3)*3.0
		for sign_x: float in [-1.0,1.0]:
			var q := _ground(x+sign_x*5.4,239-i*4.85)
			_shaft(q,0.55,1.5,STONE,"pole")
			_block(q+Vector3.UP*1.68,Vector3(0.95,0.91,0.95),Color("ffcc80"))
			_put("roof",q+Vector3.UP*2.47,Vector3(2,0.77,2),SLATE,Vector3(0,PI/4,0))
			_light(q+Vector3.UP*2.94,0.4)
	for loc: Vector2 in [Vector2(-149,242),Vector2(-108,246),Vector2(-155,246),Vector2(-164,248),Vector2(-112,270),Vector2(-127,274),Vector2(-145,227)]:
		_tree(_ground(loc.x,loc.y),5,_r(6.5,10.8))

func in_city(x: float,z: float) -> bool:
	return x >= -101.0 and x <= 183.0 and z >= -156.0 and z <= 53.0

func _trails() -> void:
	# Ruined shrines on side routes. A sightline can imply a detour without UI.
	for site: Vector2 in [Vector2(-135,-23),Vector2(-271,156),Vector2(10,277),Vector2(147,-110),Vector2(309,18),Vector2(-207,-226),Vector2(57,-162),Vector2(-59,69),Vector2(202,97)]:
		if in_city(site.x,site.y): continue
		var p := _ground(site.x,site.y)
		if p.y<0.2: continue
		if site in RESTORED_WAYS:
			for j in 6: _r(2.,7.)
			continue
		for j in 8:
			var a := j*PI/4.0
			if j==3 or j==7: continue
			var q := _ground(p.x+cos(a)*8,p.z+sin(a)*8)
			var h := _r(2,7)
			_shaft(q-Vector3.UP*1.25,1.76,h+1.3,STONE,"block")
			_shaft(q+Vector3.UP*h,2.3,0.54,MARBLE,"block")
			add_solid(q,0.79,h)
		_shaft(p-Vector3.UP,4.7,2.2,SLATE,"tier")
		_put("ring",p+Vector3.UP*3.4,Vector3.ONE*4.9,GOLD,Vector3(PI/2,0,0))
		_light(p+Vector3.UP*3.4,1.0,Color("7fe0cf"))
	# Loose signposts along the long stretches of trail.
	for v: Vector2 in [Vector2(-72,-70),Vector2(-154,-41),Vector2(-65,128),Vector2(-51,-153),Vector2(42,5),Vector2(163,-140),Vector2(227,81),Vector2(192,-51),Vector2(80,-81),Vector2(-87,199),Vector2(-120,154),Vector2(-226,-39),Vector2(-130,102),Vector2(-63,-252)]:
		if in_city(v.x,v.y): continue
		var q := _ground(v.x,v.y)
		if q.y<0.3: continue
		_shaft(q-Vector3.UP*0.25,0.22,3.7,WOOD,"pole")
		_block(q+Vector3(-0.49,2.8,0),Vector3(2.2,0.50,0.18),Color("a5653b"))
		_block(q+Vector3(0.49,2.04,0),Vector3(1.9,0.50,0.18),Color("bd894c"))
		_light(q+Vector3.UP*3.53,0.38)
		_put("box",q+Vector3(-1.55,2.8,0),Vector3(0.35,0.35,0.19),GOLD,Vector3(0,0,PI/4))
		_put("box",q+Vector3(1.4,2.04,0),Vector3(0.35,0.35,0.19),GOLD,Vector3(0,0,PI/4))

func _v12_pine(p:Vector3,s:float,v:float) -> void:
	var selector := clampi(int(v*4.),0,3)
	var kind := ("silver_snow_" if p.y>79. else "silver_pine_")+str(selector)
	var colour := Color("d2e3d9").lerp(Color("fff2d4"),v)
	_put(kind,p,Vector3(s*lerpf(.88,1.09,v),s,s*lerpf(.88,1.09,v)),colour,Vector3(0.,v*TAU,0.))

func v12_authored_firs(samples:Array[Vector4]) -> void:
	# Existing ornamental ring by the abbey. Same footing and height,
	# with no new solids on the walks or beside doors.
	_silver_village_firs = true
	for row in samples:
		var p := Vector3(row.x,row.y,row.z)
		var shade := float(absi(hash(Vector2i(roundi(p.x*128.),roundi(p.z*128.))))%997)/997.
		_v12_pine(p,row.w*.86,shade)
	_flush()
	_silver_village_firs = false

func _tree(p: Vector3, zone: int, size: float) -> void:
	var s := size
	var v := _r(0,1)
	# Keep the original random sequence and existing collision exactly.
	if zone==2 and p.z>438. and absf(p.x)<430.:
		for k in 3: _r(0,3)
		if s>4.8: add_solid(p,0.042*s,s*0.62)
		scene_counts.trees += 1
		_v12_pine(p,s,v)
		return
	var trunk_color := WOOD.lerp(Color("483f3b"),v*0.7)
	_shaft(p-Vector3.UP*(s*0.10),s*0.087,s*0.80,trunk_color,"pole")
	if s>4.8: add_solid(p,0.042*s,s*0.62)
	scene_counts.trees += 1
	if zone==2 or (zone==1 and v<0.44):
		var tint := Color("236557").lerp(Color("568661"),v)
		for k in 3:
			var rad := s*(0.56-k*0.093)
			var q := p+Vector3.UP*s*(0.40+k*0.203)
			_put("pine",q,Vector3(rad,0.59*s,rad),tint.lightened(0.054*k),Vector3(0,_r(0,3),0))
			if zone==2 and p.y>39:
				_put("pine",q+Vector3.UP*s*0.065,Vector3(rad*0.85,0.49*s,rad*0.85),Color("dceef6"))
		return
	var leaf := Color("62834d").lerp(Color("96ad57"),v)
	if zone==1: leaf = Color("347755").lerp(Color("74b45a"),v)
	if zone==5: leaf = Color("e37890").lerp(Color("ffc7c4"),v)
	if zone==4: leaf = Color("408963").lerp(Color("85b667"),v)
	if zone==3: leaf = Color("b55730").lerp(Color("eeb34b"),v)
	var a := _r(0,TAU)
	_put("clump",p+Vector3.UP*0.77*s,Vector3(0.78,0.62,0.72)*s,leaf,Vector3(0,a,0))
	for j in 2:
		var side := Vector3(cos(a+PI*j),0,sin(a+PI*j))
		var q := p+(side*0.25+Vector3.UP*_r(0.53,0.71))*s
		_put("clump",q,Vector3(0.5,0.47,0.5)*s,leaf.darkened(0.09*j),Vector3(0,a*j,0))
		if s>8: _beam(p+Vector3.UP*s*0.29,q,s*0.044,trunk_color)

func _scatter() -> void:
	# Seeded blue-noise-like groves leave gaps for vistas, houses, and flight.
	for n in 11200:
		var x := _r(-436,436)
		var z := _r(-436,436)
		var h := terrain_height(x,z)
		if h < 0.65 or h>85 or _road_at(x,z)>0.01: continue
		if in_city(x,z) or (absf(x)<56 and z> -119 and z<18): continue
		var region := _region(x,z)
		var p := Vector3(x,h,z)
		if Vector2(x,z).distance_squared_to(CENTERS[region]) < 43.0*43.0: continue
		var n0 := _low.get_noise_2d(x*2.1,z*2.1)
		var chance: float = [0.38,0.90,0.38,0.049,0.27,0.51][region]
		if _r(0,1) > chance*(0.78+n0*1.1): continue
		var s := _r(3.9,8.7)*(1.26 if region==1 else 1.0)
		if x>58.0 and x<137 and z>-75 and z<74: s = minf(s,5.55)
		_tree(p,3 if x>335. and z>175. else region,s)
	for v: Vector2 in [Vector2(-15,4),Vector2(16,2),Vector2(21,-13),Vector2(-11,-25),Vector2(-31,-15),Vector2(-28,-61),Vector2(34,-23),Vector2(42,-51),Vector2(-43,-94),Vector2(32,-79),Vector2(-16,-114),Vector2(49,-95)]:
		if not in_city(v.x,v.y): _tree(_ground(v.x,v.y),0,_r(5.0,7.8))
	for i in 3400:
		var x := _r(-436,436)
		var z := _r(-436,436)
		var h := terrain_height(x,z)
		if h < -0.68 or _road_at(x,z)>0.02 or in_city(x,z): continue
		var zone := _region(x,z)
		if Vector2(x,z).distance_squared_to(CENTERS[zone]) < 41.0*41.0: continue
		var s := _r(0.36,2.57) * (1.6 if h>40 else 1.0)
		var col := Color("767e7c").lerp(Color("b1aa95"),_r(0.0,1.0))
		if zone==3: col = Color("b87452")
		if h>44 and zone==2: col = Color("c5dce2")
		_put("clump",Vector3(x,h,z),Vector3(1.35,0.86,1.08)*s,col,Vector3(_r(-0.13,0.13),_r(0,3),_r(-0.26,0.26)))
	# Higher detail around the initial meadow, with broad painterly flower banks.
	for i in 24900:
		var close := i<6400
		var x := _r(-57,74) if close else _r(-400,400)
		var z := _r(-117,52) if close else _r(-400,400)
		var h := terrain_height(x,z)
		if h<0.4 or h>49.0 or _road_at(x,z)>0.47 or in_city(x,z): continue
		var zone := _region(x,z)
		if zone==3 and _r(0,1)>0.17: continue
		var s := _r(0.28,0.73) if close else _r(0.56,1.44)
		var p := Vector3(x,h-0.08,z)
		var tint := Color("6b8b52").lerp(Color("b5bc77"),_r(0.08,0.95))
		if zone==1: tint = Color("569a63")
		if zone==5: tint = Color("b9b358")
		_put("grass",p,Vector3(1.05,0.84,1.05)*s,tint,Vector3(0,_r(0,3),0))
		var n := _fine.get_noise_2d(x*2.6,z*2.6)
		if n>0.24 and i%2==0:
			var c := Color("fff1d3") if n<0.45 else Color("f6b235")
			if zone==5: c = Color("ff919c")
			if zone==1: c = Color("a1b2f9")
			_put("old_blossoms",p+Vector3.UP*s*0.71,Vector3(0.35,0.26,0.35)*s,c)
			scene_counts.flowers += 1

func _wildlands() -> void:
	# Exclusion pads keep the curated silhouettes readable and roads open.
	var clearings := [Vector3(0,65,635),Vector3(-575,65,360),Vector3(-460,34,-425),Vector3(370,35,230)]
	_rng.seed = 78793691
	for i in 16900:
		var x := _r(-896.,899.)
		var z := _r(-901.,920.)
		if maxf(absf(x),absf(z))<421.: continue
		var h := terrain_height(x,z)
		if h < 1.1 or h > 124. or _road_at(x,z)>.04: continue
		var reject := false
		for pad: Vector3 in clearings:
			if _d2(x,z,pad.x,pad.z,pad.y,pad.y)<1.0: reject = true; break
		if reject: continue
		var grad := absf(terrain_height(x+2.5,z)-h)+absf(terrain_height(x,z+2.5)-h)
		if grad > 3.3: continue
		var p := Vector3(x,h,z)
		var groves := smoothstep(-.22,.36,_low.get_noise_2d(x*1.33,z*1.33))
		var in_south := z>410. and absf(x)<520.
		var riparian := in_south and z<840. and absf(x-alpine_river_x(z))<15.
		var zone := 1
		if in_south or z < -509.0: zone = 2
		if x>374. and z>194.: zone = 3
		if _r(0.,1.) < (.075+groves*.50)*(1.05 if zone==2 else .65) and not riparian:
			var size := _r(4.3,12.5) if zone==2 else _r(3.8,9.)
			_tree(p,zone,size)
		elif _r(0.,1.) < .26:
			var s := _r(.45,3.4)
			_put("clump",p,Vector3(1.5,.74,1.12)*s, Color("909b97").lerp(Color("bbc1b0"),_r(0.,1.)),Vector3(0,_r(0.,TAU),.2))
	for i in 15500:
		var x := _r(-840.,896.)
		var z := _r(-840.,892.)
		if maxf(absf(x),absf(z))<392. and not (x>313. and z>178.): continue
		var h := terrain_height(x,z)
		if h<3. or h>93. or _road_at(x,z)>.40: continue
		if _d2(x,z,-575,360,48,48)<1.0 or _d2(x,z,0,635,44,44)<1.0: continue
		var p := Vector3(x,h-.07,z)
		var tint := Color("829e64").lerp(Color("b5be77"),_r(0.,1.))
		if x>332. and z>169.: tint = Color("b39353").lerp(Color("d2b672"),_r(0.,1.))
		var size := _r(.55,1.42)
		_put("grass",p,Vector3.ONE*size,tint,Vector3(0,_r(0.,TAU),0))
		if i%9==0 and _fine.get_noise_2d(x*1.4,z*1.4)>.02:
			_put("old_blossoms",p+Vector3.UP*size*.60,Vector3(.33,.23,.32)*size,Color("f9d996") if x>333. else Color("e9edef").lerp(Color("cab2f3"),_r(0.,1.)))
			scene_counts.flowers += 1
	# Denser conifer copses frame the open meadow, rather than filling it evenly.
	for grove: Vector2 in [Vector2(-92,592),Vector2(90,645),Vector2(63,566),Vector2(-61,706),Vector2(87,747),Vector2(-63,772),Vector2(161,683),Vector2(-147,704)]:
		for j in 72:
			var theta := _r(0.,TAU)
			var at := grove+Vector2(cos(theta),sin(theta))*sqrt(_r(0.,1.))*25.
			var h := terrain_height(at.x,at.y)
			if h<10. or h>116. or _road_at(at.x,at.y)>.045 or absf(at.x-alpine_river_x(at.y))<10.: continue
			if absf(terrain_height(at.x+2.5,at.y)-h)+absf(terrain_height(at.x,at.y+2.5)-h)>3.65: continue
			if at.distance_squared_to(Vector2(0,635))<44.*44.: continue
			_tree(Vector3(at.x,h,at.y),2,_r(3.8,9.2))
	# Roadside cairns, old lamp posts and short fences arranged by route.
	for route: Array in travel_roads:
		for i in range(1,route.size(),2):
			var a: Vector2 = route[i-1]
			var b: Vector2 = route[i]
			var side := (b-a).normalized().rotated(PI*.5)
			var at := (a+b)*.5+side*7.1
			var q := _ground(at.x,at.y)
			if q.y<1.0: continue
			_shaft(q,.47,2.55,WOOD,"pole")
			_put("box",q+Vector3.UP*2.35,Vector3(1.68,.43,.17),Color("b6683d"))
			_put("box",q+Vector3.UP*2.90,Vector3(.40,.27,.36),Color("f3c875"))
			for j in 3:
				var r := q + Vector3(side.x,0,side.y)*(2.6+j*.44)+Vector3.UP*.17
				_put("clump",r,Vector3(.61,.41,.43),Color("818d82"))
	for v: Vector2 in [Vector2(-32,570),Vector2(26,621),Vector2(31,671),Vector2(-564,418),Vector2(383,234),Vector2(-455,-387)]:
		var p := _ground(v.x,v.y)
		for j in 3:
			var q := _ground(p.x+j*2.7,p.z-.3*j)
			_shaft(q,.15,1.08,WOOD,"pole")
			if j>0:
				var old := _ground(p.x+(j-1)*2.7,p.z-.3*(j-1))
				_beam(old+Vector3.UP*.72,q+Vector3.UP*.72,.14,WOOD)

func _river_ribbon() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var prior_l := Vector3.ZERO
	var prior_r := Vector3.ZERO
	var steps := 134
	for i in range(steps+1):
		var z := lerpf(464.,826.,float(i)/steps)
		var x := alpine_river_x(z)
		var low := terrain_height(x,z)
		var d := minf(terrain_height(x-5.5,z),terrain_height(x+5.5,z))-low
		var w := lerpf(2.9,4.8,(sin(z*.065)+1.)*.5)*smoothstep(0.,7.,float(i))*smoothstep(float(steps),float(steps-8),float(i))
		var y := low+maxf(.33,d*.66)
		var l := Vector3(x-w,y,z)
		var r := Vector3(x+w,y,z)
		if i>0:
			for v: Vector3 in [prior_l,prior_r,l,prior_r,r,l]:
				st.set_normal(Vector3.UP)
				st.set_uv(Vector2(v.x,v.z))
				st.add_vertex(v)
		prior_l=l
		prior_r=r
	var mi := MeshInstance3D.new()
	mi.name = "Silver Creek · south snowmelt"
	mi.mesh = st.commit()
	# The river retains its mesh, UVs and exact profile. Sharing this material
	# keeps its dusk, moon and classic presets in lockstep with the main sea.
	var sea := find_child("Tide · wavelets",false,false) as MeshInstance3D
	var mat := sea.material_override as ShaderMaterial
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

func _skyline() -> void:
	# Sculpted low-resolution ridges beyond the play boundary for distant horizons only.
	var groups := [Vector2(-1400,-1300),Vector2(-580,-1620),Vector2(520,-1570),Vector2(1766,-900),Vector2(-1450,680),Vector2(-510,1470),Vector2(390,1570)]
	for i in groups.size():
		var mid: Vector2 = groups[i]
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var spacing := 28.
		var grid := 28
		for z in grid+1:
			for x in grid+1:
				var local := Vector2(x-grid*.5,z-grid*.5)*spacing
				var p := mid+local
				var n := _low.get_noise_2d(p.x*.78,p.y*.78)
				var d := _fine.get_noise_2d(p.x*.54,p.y*.54)
				var ring := local.length()/374.
				var a := _ridge(p.x,p.y,mid.x-97.,mid.y+72.,258.,240.,111.+i*11.,d)
				var b := _ridge(p.x,p.y,mid.x+122.,mid.y-92.,260.,238.,155.+i*4.,d)
				var c := _ridge(p.x,p.y,mid.x+21.,mid.y+72.,284.,236.,99.+i*7.,d)
				var y := maxf(maxf(a,b),c)+n*28.*(1.-smoothstep(.48,.98,ring))-26.*smoothstep(.60,1.16,ring)
				var color := Color("668696").lerp(Color("d7ebf7"),smoothstep(57.,108.,y+d*11.))
				st.set_color(color)
				st.add_vertex(Vector3(p.x,y,p.y))
		for z in grid:
			for x in grid:
				var k := z*(grid+1)+x
				for j: int in [k,k+1,k+grid+1,k+1,k+grid+2,k+grid+1]: st.add_index(j)
		st.generate_normals()
		var mi := MeshInstance3D.new()
		mi.name = "Distant massifs %d" % i
		mi.mesh = st.commit()
		mi.material_override=_massif_dye
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)

func _east_wilds() -> void:
	_rng.seed=7249509
	for k in 5700:
		var x := _r(750.,1260.)
		var z := _r(-1044.,567.)
		if x>1006. and z>48. and z<263.: continue
		if x>878. and x<1064. and z> -839. and z< -678.: continue
		var h := terrain_height(x,z)
		if h<1.1 or h>113. or _road_at(x,z)>.10: continue
		var p := Vector3(x,h,z)
		var steep := absf(h-terrain_height(x+2.5,z))+absf(h-terrain_height(x,z+2.5))
		if steep>3.65: continue
		var patch := smoothstep(-.12,.46,_low.get_noise_2d(x*1.47,z*1.47))
		if _r(0.,1.) < .12+patch*.44:
			var type := 3 if z < -560. else (1 if x<998. else 4)
			_tree(p,type,_r(3.25,9.10))
		elif _r(0.,1.)<.31:
			var size := _r(.5,2.75)
			_put("clump",p,Vector3(1.20,.58,.91)*size,Color("a1aaa0").lerp(Color("b7aa8d"),_r(0.,1.)),Vector3(0,_r(0.,TAU),_r(-.2,.2)))
		else:
			_put("grass",p+Vector3.DOWN*.05,Vector3.ONE*_r(.64,1.44),Color("829371").lerp(Color("b9b582"),_r(0.,1.)),Vector3(0,_r(0.,TAU),0))
	for road: Array in EAST_ROADS:
		for j in range(1,road.size(),2):
			var a:Vector3=road[j-1]
			var b:Vector3=road[j]
			var side := Vector2(b.x-a.x,b.z-a.z).normalized().rotated(PI*.5)*8.9
			var at := Vector2((a.x+b.x)*.5,(a.z+b.z)*.5)+side
			if at.x>1014. and at.y>58. and at.y<246.: continue
			if at.x>878. and at.x<1064. and at.y> -839. and at.y< -678.: continue
			var ground := _ground(at.x,at.y)
			if ground.y<.6: continue
			_shaft(ground-Vector3.UP*.10,.24,2.77,WOOD,"pole")
			_put("box",ground+Vector3.UP*2.06,Vector3(1.51,.39,.14),Color("9b684c"))
			_put("box",ground+Vector3.UP*2.68,Vector3(.52,.41,.39),Color("e0ba77"))
			for sign:float in [-1.,1.]:
				var q := _ground(at.x+sign*1.6,at.y+.72)
				_put("clump",q,Vector3(.79,.48,.6),Color("a19c84"))

func v11_ground_cover_weight(target:float,dt:float) -> void:
	_v11_legacy_weight = lerpf(_v11_legacy_weight,clampf(target,0.,1.),1.-exp(-dt*9.))
	if _v11_low_grass and absf(_v11_sent_weight-_v11_legacy_weight)>.004:
		_v11_sent_weight=_v11_legacy_weight
		_v11_low_grass.set_shader_parameter("view_opacity",_v11_legacy_weight)
		_v11_low_petals.set_shader_parameter("view_opacity",_v11_legacy_weight)
	var next := _v11_legacy_weight>.010 if _v11_legacy_visible else _v11_legacy_weight>.035
	if next!=_v11_legacy_visible:
		_v11_legacy_visible = next
		for batch: MultiMeshInstance3D in _v11_legacy_nodes:
			batch.visible=next

func v11_ground_cover_stats() -> Dictionary:
	return {"configured_groups":_v11_legacy_nodes.size(),"enabled_groups":_v11_legacy_nodes.size() if _v11_legacy_visible else 0,"opacity":_v11_legacy_weight}
