extends RefCounted
# Prepared data is plain numbers/pixels only. Threads never instantiate the
# game, edit the SceneTree or create textures, meshes, or rendering RIDs.
static var _job:RefCounted
static var _driver:Thread
static var _result:RefCounted
static var warm:=false

static func start()->void:
	if _job or _result: return
	_job=load("res://v27_terrain.gd").new()
	_driver=Thread.new()
	if _driver.start(_job.build)!=OK:
		_driver=null
		_job.build()
		_result=_job
		_job=null

static func progress()->float:
	if _result: return 1.
	if not _job: return 0.
	if _driver and _driver.is_alive(): return _job.fraction()
	if _driver: _driver.wait_to_finish()
	_result=_job
	_job=null
	_driver=null
	return 1.

static func take()->Variant:
	start()
	if _driver:
		_driver.wait_to_finish()
		_driver=null
	_result=_result if _result else _job
	_job=null
	var data:=_result
	_result=null
	warm=data.cached
	return data

static func cancel()->void:
	if _job: _job.stop()
	if _driver: _driver.wait_to_finish()
	_driver=null
	_job=null
	_result=null

const TILE:=64
const EDGE:=17
const EACH:=4225
const REBUILT:=preload("res://v40_coast.gd")
const ROBETTA := preload("res://v39_robetta_layout.gd")
const COUNT:=289
const RANGE:=1185921
const CACHE_NAME:="user://windletters-r326-south-heath.dat"
const VERSION:="c38d1d4c8043f54fafd92fa72a80aa86fb3b342328cf95950a2340d5e3b3ce25"
var lock:=Mutex.new()
var cancelled:=false
var cached:=false
var done:=0
var portions:=0
var checkpoint:=0.
var data:=PackedFloat32Array()
var chunks:Array=[]
var tessellation:=PackedInt32Array()
var result_map:=PackedByteArray()
var result_heights:=PackedFloat32Array()
var spots:=[]
var next:=0

func stop()->void:
	lock.lock()
	cancelled=true
	lock.unlock()

func _stopped()->bool:
	lock.lock()
	var halt:=cancelled
	lock.unlock()
	return halt

func _stage(at:float)->void:
	lock.lock()
	checkpoint=at
	lock.unlock()

func fraction()->float:
	lock.lock()
	var f:=minf(.995,checkpoint+.55*float(done)/N+.27*float(portions)/COUNT)
	lock.unlock()
	return f

func _worker()->void:
	var low:=FastNoiseLite.new()
	low.seed=1887
	low.frequency=.0089
	low.fractal_octaves=3
	var fine:=FastNoiseLite.new()
	fine.seed=457
	fine.frequency=.035
	fine.fractal_octaves=2
	while true:
		lock.lock()
		var band:=next
		next+=1
		var exit_now:=cancelled or band>=EDGE
		lock.unlock()
		if exit_now: break
		var start:=band*TILE
		var stop_at:=start+TILE
		var limit:=stop_at+int(band==EDGE-1)
		var lo:=maxi(0,start-4)
		var hi:=mini(N,stop_at+5)
		var elev:=PackedFloat32Array()
		elev.resize((hi-lo)*N)
		var paint:=PackedVector2Array()
		var heights:=PackedFloat64Array()
		heights.resize((TILE+1)*N)
		paint.resize((TILE+1)*N)
		for iz in range(lo,hi):
			var z:=iz*STEP-EXT
			var visible_row:=iz>=start and iz<=stop_at
			for ix in N:
				var x:=ix*STEP-EXT
				var n:=low.get_noise_2d(x,z)
				var d:=fine.get_noise_2d(x,z)
				var h:=_field(x,z,n,d)
				var j:=iz*N+ix
				if _grade_mix[j]>.001: h=lerpf(h,_road_grade[j],_grade_mix[j])
				elev[(iz-lo)*N+ix]=h
				if visible_row:
					var k:=(iz-start)*N+ix
					paint[k]=Vector2(n,d)
					heights[k]=h
			if iz>=start and iz<limit:
				lock.lock()
				done+=1
				var halt:=cancelled
				lock.unlock()
				if halt: return
		var parts:=[]
		for x0 in range(0,W,TILE):
			if _stopped(): return
			parts.append(_piece(x0,start,lo,elev,paint,heights))
			lock.lock()
			portions+=1
			lock.unlock()
		lock.lock()
		spots[band]=[elev.slice((start-lo)*N,(limit-lo)*N),parts]
		lock.unlock()

func _piece(x0:int,z0:int,lo:int,elev:PackedFloat32Array,paint:PackedVector2Array,heights:PackedFloat64Array)->Array:
	var verts:=PackedVector3Array()
	var normals:=PackedVector3Array()
	var colors:=PackedColorArray()
	var uv:=PackedVector2Array()
	var above:=false
	# Only truly submerged chunks are absent; these had no mesh in V26.
	for z in TILE+1:
		var p:=(z+z0-lo)*N+x0
		for x in TILE+1:
			if elev[p+x]>-.4:
				above=true
				break
		if above: break
	if not above: return []
	verts.resize(EACH)
	normals.resize(EACH)
	colors.resize(EACH)
	uv.resize(EACH)
	for z in TILE+1:
		for x in TILE+1:
			var ix:=x0+x
			var iz:=z0+z
			var i:=(iz-lo)*N+ix
			var j:=z*N+ix
			var k:=z*(TILE+1)+x
			var h:=elev[i]
			verts[k]=Vector3(ix*STEP-EXT,h,iz*STEP-EXT)
			var a:=elev[i-1 if ix>0 else i]-elev[i+1 if ix<W else i]
			var b:=elev[i-N if iz>0 else i]-elev[i+N if iz<W else i]
			normals[k]=Vector3(a,2.*STEP,b).normalized()
			var recess:=.5
			if ix>=4 and ix<=W-4 and iz>=4 and iz<=W-4:
				var bowl:=elev[i-4]+elev[i+4]+elev[i-4*N]+elev[i+4*N]-4.*h
				recess=clampf(.5+bowl*.028,0.,1.)
			var d:=paint[j]
			colors[k]=Color(_biome_tint(ix*STEP-EXT,iz*STEP-EXT,heights[j],d.x,d.y),recess)
			uv[k]=Vector2(_roads[iz*N+ix],d.y)
	return [verts,normals,colors,uv]

func build()->void:
	_roads.resize(RANGE)
	_road_grade.resize(RANGE)
	_grade_mix.resize(RANGE)
	_heath_paths()
	_stage(.035)
	if _stopped(): return
	tessellation.resize(TILE*TILE*6)
	for z in TILE:
		for x in TILE:
			var k:=z*(TILE+1)+x
			var j:=(z*TILE+x)*6
			tessellation[j]=k
			tessellation[j+1]=k+1
			tessellation[j+2]=k+TILE+1
			tessellation[j+3]=k+1
			tessellation[j+4]=k+TILE+2
			tessellation[j+5]=k+TILE+1
	if _read():
		cached=true
		_stage(.88)
		_stage(.995)
		return
	if _stopped(): return
	chunks.clear()
	data.clear()
	spots.resize(EDGE)
	var total:=clampi(OS.get_processor_count()-1,1,2)
	var pool:Array[Thread]=[]
	for i in total-1:
		var thread:=Thread.new()
		if thread.start(_worker)==OK: pool.append(thread)
	_worker()
	for thread in pool: thread.wait_to_finish()
	if _stopped(): return
	for pair:Array in spots:
		data.append_array(pair[0])
		chunks.append_array(pair[1])
	spots.clear()
	_stage(.08)
	_prepare_atlas()
	if _stopped(): return
	_stage(.125)
	_write()

# The on-disk file remains the unmodified base terrain, shared with earlier
# releases. Both warm and cold launches apply this small local edit once
# to sampler, normals, mesh vertices and the travel atlas in memory.
func _v34_reshape_meadow()->void:
	var alo:=int((368.+EXT)/STEP)
	var ahi:=int((745.+EXT)/STEP)
	var blo:=int((-401.+EXT)/STEP)
	var bhi:=int((-115.+EXT)/STEP)
	for iz in range(blo,bhi+1):
		if _stopped(): return
		var z:=iz*STEP-EXT
		for ix in range(alo,ahi+1):
			var x:=ix*STEP-EXT
			var q:=Vector2((x-552.)/139.,(z+261.+sin((x-552.)*.017)*7.3)/92.)
			var w:=(1.-smoothstep(.65,1.31,q.length()))*.985
			var idx:=iz*N+ix
			w*=1.-smoothstep(.03,.68,_grade_mix[idx])
			if w<.00001: continue
			var roll:=32.0+5.8*smoothstep(468.,650.,x)
			roll+=3.2*sin((x-485.)*.018)*cos((z+259.)*.024)+2.15*sin((z+277.)*.032)
			var path:=-261.+(1.-smoothstep(522.,566.,x))*(6.3+6.9*sin((x-420.)*.026))
			var lane:=1.-smoothstep(2.6,14.6,absf(z-path))
			var grade:=32.7+6.1*smoothstep(467.,658.,x)+1.5*sin((x-478.)*.019)
			data[idx]=lerpf(data[idx],lerpf(roll,grade,lane*.84),w)
	_v35_refresh_chunks(alo,ahi,blo,bhi)
	for iz in range(119,158):
		var z:=8.*(iz+.5)-EXT
		for ix in range(214,264):
			var x:=8.*(ix+.5)-EXT
			var i:=iz*340+ix
			var h:=terrain_height(x,z)
			if absf(h-result_heights[i])<.013:continue
			result_heights[i]=h
			var g:=clampf(1.-Vector2((x-552.)/163.,(z+261.)/109.).length(),0.,1.)*.63
			var mark:=Color("aba591").lerp(Color("bcacc2"),g)
			for k in 3:
				result_map[i*3+k]=roundi(lerpf(result_map[i*3+k],mark[k]*255.,g))

func _v35_settle_kingdom()->void:
	if _stopped():return
	var alo:=int((284.+EXT)/STEP)
	var ahi:=int((538.+EXT)/STEP)
	var blo:=int((-663.+EXT)/STEP)
	var bhi:=int((-427.+EXT)/STEP)
	for iz in range(blo,bhi+1):
		var z:=iz*STEP-EXT
		for ix in range(alo,ahi+1):
			var x:=ix*STEP-EXT
			var q:=Vector2((x-410.)/93.,(z+546.)/88.)
			var w:=1.-smoothstep(.63,1.30,q.length())
			if w<.0001:continue
			var i:=iz*N+ix
			var rise:=25.7+11.1*smoothstep(-491.,-609.,z)
			var flank:=smoothstep(7.,43.,absf(x-410.))
			var landform:=rise+flank*(1.2*cos((z+552.)*.076)+1.1*sin((x-410.)*.152))
			data[i]=lerpf(data[i],landform,w*(1.-smoothstep(.09,.62,_grade_mix[i])))
	_v35_refresh_chunks(alo,ahi,blo,bhi)
	for iz in range(86,118):
		var z:=8.*(iz+.5)-EXT
		for ix in range(201,239):
			var x:=8.*(ix+.5)-EXT
			var i:=iz*340+ix
			var h:=terrain_height(x,z)
			if absf(h-result_heights[i])<.015:continue
			result_heights[i]=h
			var g:=clampf(1.-Vector2((x-410.)/108.,(z+546.)/102.).length(),0.,1.)*.66
			for k in 3:result_map[i*3+k]=roundi(lerpf(result_map[i*3+k],Color("9d9a9b")[k]*255.,g))

func _v36_grade_campus()->void:
	if _stopped():return
	var alo:=int((682.+EXT)/STEP)
	var ahi:=int((878.+EXT)/STEP)
	var blo:=int((-589.+EXT)/STEP)
	var bhi:=int((-398.+EXT)/STEP)
	for iz in range(blo,bhi+1):
		var z:=iz*STEP-EXT
		for ix in range(alo,ahi+1):
			var x:=ix*STEP-EXT
			var q:=Vector2((x-778.)/72.,(z+491.)/69.)
			var w:=1.-smoothstep(.78,1.26,q.length())
			if w<.0001:continue
			var i:=iz*N+ix
			var h:=52.64+2.98*smoothstep(-440.,-544.,z)+smoothstep(16.,49.,absf(x-778.))*1.17
			var court:=1.-smoothstep(.79,1.14,Vector2((x-778.)/34.,(z+522.)/27.).length())
			var road_keep:float=smoothstep(.045,.68,_grade_mix[i])*(1.-court*.94)
			data[i]=lerpf(data[i],h,w*(1.-road_keep))
	_v35_refresh_chunks(alo,ahi,blo,bhi)
	for iz in range(95,121):
		var z:=8.*(iz+.5)-EXT
		for ix in range(254,282):
			var x:=8.*(ix+.5)-EXT
			var i:=iz*340+ix
			var h:=terrain_height(x,z)
			if absf(h-result_heights[i])<.015:continue
			result_heights[i]=h
			var g:=clampf(1.-Vector2((x-778.)/88.,(z+491.)/88.).length(),0.,1.)*.64
			for k in 3:result_map[i*3+k]=roundi(lerpf(result_map[i*3+k],Color("a8b2a1")[k]*255.,g))

func _v37_grade_harbor_town()->void:
	if _stopped():return
	var alo:=int((851.+EXT)/STEP)
	var ahi:=int((1017.+EXT)/STEP)
	var blo:=int((-359.+EXT)/STEP)
	var bhi:=int((-187.+EXT)/STEP)
	for iz in range(blo,bhi+1):
		var z:=iz*STEP-EXT
		for ix in range(alo,ahi+1):
			var x:=ix*STEP-EXT
			var q:=Vector2((x-935.)/65.,(z+274.)/67.)
			var w:=1.-smoothstep(.74,1.24,q.length())
			if w<.0001:continue
			var i:=iz*N+ix
			var landform:=31.1+3.0*smoothstep(-239.,-322.,z)-1.24*smoothstep(936.,976.,x)
			data[i]=lerpf(data[i],landform,w*(1.-smoothstep(.045,.68,_grade_mix[i])))
	_v35_refresh_chunks(alo,ahi,blo,bhi)
	for iz in range(125,147):
		for ix in range(276,298):
			var x:=8.*(ix+.5)-EXT
			var z:=8.*(iz+.5)-EXT
			var i:=iz*340+ix
			var h:=terrain_height(x,z)
			if absf(h-result_heights[i])>.015:result_heights[i]=h

func _v38_grade_wall_pass()->void:
	var alo:=int((879.+EXT)/STEP)
	var ahi:=int((1035.+EXT)/STEP)
	var blo:=int((-629.+EXT)/STEP)
	var bhi:=int((-390.+EXT)/STEP)
	for iz in range(blo,bhi+1):
		if _stopped():return
		var z:=iz*STEP-EXT
		var dz:=z+509.
		for ix in range(alo,ahi+1):
			var x:=ix*STEP-EXT
			var dx:=x-957.
			var footprint:=1.-smoothstep(.77,1.,Vector2(dx/77.,dz/119.).length())
			var crest:=exp(-pow(dx/22.,2.))
			var shoulders:=smoothstep(17.,86.,absf(dz))
			# Near the breach the roads share a level; farther up, the
			# wall retains the silhouette of an old ridge fortification.
			var h:=35.4+dz*.021+shoulders*(4.3+7.1*crest)+1.26*sin(dx*.052+dz*.027)
			var i:=iz*N+ix
			data[i]=lerpf(data[i],h,footprint*(1.-smoothstep(.048,.40,_grade_mix[i])))
	_v35_refresh_chunks(alo,ahi,blo,bhi)
	for iz in range(91,122):
		for ix in range(278,300):
			var x:=8.*(ix+.5)-EXT
			var z:=8.*(iz+.5)-EXT
			var i:=iz*340+ix
			result_heights[i]=terrain_height(x,z)
			var edge:=1.-smoothstep(2.,6.,absf(x-957.))
			if absf(z+509.)>4. and absf(z+509.)<90.:
				for k in 3:result_map[i*3+k]=roundi(lerpf(result_map[i*3+k],Color("ad9880")[k]*255.,edge*.73))

func _v39_rebuild_robetta()->void:
	var alo:=int((-1297.+EXT)/STEP)
	var ahi:=int((-570.+EXT)/STEP)
	var blo:=int((-426.+EXT)/STEP)
	var bhi:=int((500.+EXT)/STEP)
	for iz in range(blo,bhi+1):
		if _stopped():return
		var z:=iz*STEP-EXT-ROBETTA.CORE.y
		for ix in range(alo,ahi+1):
			var x:=ix*STEP-EXT-ROBETTA.CORE.x
			var index:=iz*N+ix
			data[index]=ROBETTA.height(x,z,data[index])
	# Most of the west shelf was ocean in the shared base cache, and the
	# original cache skips fully submerged chunks. Revive those selected
	# tiles before rebuilding normals; otherwise collision exists in air.
	_v39_revive_sea_chunks(alo,ahi,blo,bhi)
	_v35_refresh_chunks(alo,ahi,blo,bhi)
	for iz in range(117,233):
		for ix in range(7,99):
			var x:=8.*(ix+.5)-EXT
			var z:=8.*(iz+.5)-EXT
			var next:=terrain_height(x,z)
			var i:=iz*340+ix
			if absf(next-result_heights[i])<.04:continue
			result_heights[i]=next
			var q:=Vector2(x,z)-ROBETTA.CORE
			var fade:=1.-smoothstep(.81,1.06,ROBETTA.rect(q.x,q.y))
			var coast:=smoothstep(-1.,4.,next)
			var ink:=Color("568fa5").lerp(Color("babab0"),coast)
			for k in 3:result_map[i*3+k]=roundi(lerpf(result_map[i*3+k],ink[k]*255.,fade*.83))

func _v39_revive_sea_chunks(alo:int,ahi:int,blo:int,bhi:int)->void:
	var low:=FastNoiseLite.new()
	low.seed=1887
	low.frequency=.0089
	low.fractal_octaves=3
	var fine:=FastNoiseLite.new()
	fine.seed=457
	fine.frequency=.035
	fine.fractal_octaves=2
	for cz in range(floori(float(blo)/TILE),floori(float(bhi)/TILE)+1):
		for cx in range(floori(float(alo)/TILE),floori(float(ahi)/TILE)+1):
			if _stopped():return
			var j:=cz*EDGE+cx
			if not chunks[j].is_empty():continue
			var land_found:=false
			for i in range(0,TILE+1,2):
				for k in range(0,TILE+1,2):
					if data[(cz*TILE+i)*N+cx*TILE+k]>-.35:
						land_found=true
						break
				if land_found:break
			if not land_found:continue
			var paint:=PackedVector2Array()
			var hs:=PackedFloat64Array()
			paint.resize((TILE+1)*N)
			hs.resize((TILE+1)*N)
			for dz in TILE+1:
				for dx in TILE+1:
					var gx:=cx*TILE+dx
					var gz:=cz*TILE+dz
					var wx:=gx*STEP-EXT
					var wz:=gz*STEP-EXT
					paint[dz*N+gx]=Vector2(low.get_noise_2d(wx,wz),fine.get_noise_2d(wx,wz))
					hs[dz*N+gx]=data[gz*N+gx]
			chunks[j]=_piece(cx*TILE,cz*TILE,0,data,paint,hs)

func _v35_refresh_chunks(alo:int,ahi:int,blo:int,bhi:int)->void:
	var ax:=alo-5
	var bx:=ahi+5
	var az:=blo-5
	var bz:=bhi+5
	for cz in range(floori(float(az)/TILE),floori(float(bz)/TILE)+1):
		for cx in range(floori(float(ax)/TILE),floori(float(bx)/TILE)+1):
			if _stopped():return
			var j:=cz*EDGE+cx
			var part:Array=chunks[j]
			if part.is_empty():continue
			var v:PackedVector3Array=part[0]
			var n:PackedVector3Array=part[1]
			var c:PackedColorArray=part[2]
			for dz in TILE+1:
				var gz:=cz*TILE+dz
				if gz<az or gz>bz:continue
				for dx in TILE+1:
					var gx:=cx*TILE+dx
					if gx<ax or gx>bx:continue
					var index:=gz*N+gx
					var k:=dz*(TILE+1)+dx
					var h:=data[index]
					var gv:=v[k]
					gv.y=h
					v[k]=gv
					n[k]=Vector3(data[index-1]-data[index+1],2.*STEP,data[index-N]-data[index+N]).normalized()
					var col:=c[k]
					col.a=clampf(.5+(data[index-4]+data[index+4]+data[index-4*N]+data[index+4*N]-4.*h)*.028,0.,1.)
					c[k]=col
			chunks[j]=[v,n,c,part[3]]

# Flat numeric file, never a Resource or Variant deserialisation. Bounds
# checks, version, exact sizes and a digest protect against partial writes.
func _sha(buf:PackedByteArray)->PackedByteArray:
	var hash:=HashingContext.new()
	hash.start(HashingContext.HASH_SHA256)
	hash.update(VERSION.to_utf8_buffer())
	hash.update(buf)
	return hash.finish()

func _write()->void:
	var disk:=DirAccess.open("user://")
	if not disk or disk.get_space_left()<96000000: return
	var raw:=data.to_byte_array()
	raw.append_array(result_map)
	raw.append_array(result_heights.to_byte_array())
	for part:Array in chunks:
		if _stopped(): return
		raw.append(int(not part.is_empty()))
		for channel in part:
			raw.append_array(channel.to_byte_array())
	var path:=CACHE_NAME+".tmp."+str(OS.get_process_id())
	var file:=FileAccess.open(path,FileAccess.WRITE)
	if not file: return
	file.store_buffer(_sha(raw))
	file.store_buffer(raw)
	file.flush()
	var good:=file.get_error()==OK
	file.close()
	if good and DirAccess.rename_absolute(path,CACHE_NAME)==OK: return
	DirAccess.remove_absolute(path)

func _read()->bool:
	if FileAccess.file_exists(CACHE_NAME) and _read_cache(CACHE_NAME):return true
	if _stopped():return false
	chunks.clear()
	return _read_cache("res://r326_south_heath.dat")

func _read_cache(path:String)->bool:
	var file:=FileAccess.open(path,FileAccess.READ)
	if not file: return false
	var length:=file.get_length()
	const BASE:=RANGE*4+340*340*7
	if length<BASE+COUNT+32 or length>BASE+COUNT*(EACH*48+1)+32: return false
	var digest:=file.get_buffer(32)
	var raw:=file.get_buffer(length-32)
	if raw.size()!=length-32 or digest!=_sha(raw): return false
	data=raw.slice(0,RANGE*4).to_float32_array()
	result_map=raw.slice(RANGE*4,RANGE*4+340*340*3)
	result_heights=raw.slice(RANGE*4+340*340*3,BASE).to_float32_array()
	var at:=BASE
	for j in COUNT:
		if _stopped() or at>=raw.size(): return false
		var flag:=raw[at]
		at+=1
		if flag==0:
			chunks.append([])
			continue
		if flag!=1 or at+EACH*48>raw.size(): return false
		var a:=raw.slice(at,at+EACH*12).to_vector3_array()
		at+=EACH*12
		var b:=raw.slice(at,at+EACH*12).to_vector3_array()
		at+=EACH*12
		var c:=raw.slice(at,at+EACH*16).to_color_array()
		at+=EACH*16
		var d:=raw.slice(at,at+EACH*8).to_vector2_array()
		at+=EACH*8
		chunks.append([a,b,c,d])
	return at==raw.size()

func _prepare_atlas()->void:
	var aa:=Image.create(340,340,false,Image.FORMAT_RGB8)
	var noise:=FastNoiseLite.new()
	noise.seed=719
	noise.frequency=.075
	noise.fractal_octaves=3
	result_heights.resize(340*340)
	const SEA:=Color("8cb9bc")
	const CREAM:=Color("fff1cf")
	var grid := 2.0*1360.0/float(340)
	var low := Color("d0d49f")
	var forest := Color("77a07d")
	var dunes := Color("dda66c")
	var upland := Color("b79870")
	var ridge := Color("928c78")
	var high := Color("f6efdb")
	var beach := Color("ead49e")
	var deep := Color("599299")
	for iz in range(0,340):
		if _stopped():return
		var z := (float(iz)+0.5)*grid-1360.0
		var line := iz*340
		for ix in 340:
			var x := (float(ix)+0.5)*grid-1360.0
			var idx := line+ix
			var h := float(terrain_height(x,z))
			result_heights[idx] = h
			var west := result_heights[idx-1] if ix > 0 else h
			var north := result_heights[idx-340] if iz > 0 else h
			var fiber := noise.get_noise_2d(ix,iz)
			var pen := 0.019*sin(157.36*ix+107.42*iz)+fiber*0.055
			var c: Color
			if h < -0.30:
				c = SEA.lerp(deep,smoothstep(0.0,42.0,-h)).lerp(CREAM,0.12)
				if minf(west,north) < -0.30 and maxf(west,north) >= -0.30:
					c = Color("4e8586")
				elif h > -3.0:
					c = SEA.lerp(CREAM,0.40)
			else:
				var woodland := smoothstep(0.02,0.85,0.27+fiber*1.3+0.23*cos(x*0.013+z*0.007)-0.00046*x)
				c = low.lerp(forest,woodland)
				var warmth := smoothstep(40.0,360.0,x+70.0*fiber)*(1.0-smoothstep(290.0,650.0,absf(z)))
				c = c.lerp(dunes,warmth*0.80)
				c = c.lerp(upland,0.68*smoothstep(29.0,78.0,h))
				c = c.lerp(ridge,0.79*smoothstep(52.0,133.0,h))
				c = c.lerp(high,smoothstep(100.0,168.0,h+fiber*11.0))
				c = beach.lerp(c,smoothstep(0.0,7.5,h))
				if minf(west,north) < -0.30:
					c = Color("7b9076")
				elif h > 9.0 and (floori(h/16.0) != floori(west/16.0) or floori(h/16.0) != floori(north/16.0)):
					c = c.lerp(Color("6c5f44"),0.16)
				pen += clampf((2.0*h-west-north)*0.016,-0.15,0.15)
			var edge := mini(mini(ix,iz),mini(340-1-ix,340-1-iz))
			pen -= (1.0-smoothstep(0.0,19.0,edge))*0.075
			var rr:=REBUILT.radius(x,z)
			if rr<224. and h>0.:
				c=Color("d3bd9e").lerp(Color("ece0c5"),.64+.26*fiber)
			elif h>0.:
				c=forest.lerp(low,.23+.29*fiber)
				c=c.lerp(Color("9db39b"),.42*smoothstep(90.,210.,h))
			aa.set_pixel(ix,iz,Color(c.r+pen,c.g+pen,c.b+pen))
	result_map=aa.get_data()

const C_789a56:=Color("789a56")
const C_b1bd70:=Color("b1bd70")
const C_428e70:=Color("428e70")
const C_6caa70:=Color("6caa70")
const C_e1a360:=Color("e1a360")
const C_c27650:=Color("c27650")
const C_c5cb7f:=Color("c5cb7f")
const C_e0ab89:=Color("e0ab89")
const C_72bda1:=Color("72bda1")
const C_759399:=Color("759399")
const C_9aabaf:=Color("9aabaf")
const C_ebcf95:=Color("ebcf95")
const C_537b51:=Color("537b51")
const C_a5bc63:=Color("a5bc63")
const C_828f9a:=Color("828f9a")
const C_edf6fd:=Color("edf6fd")
const C_9f763b:=Color("9f763b")
const C_edb557:=Color("edb557")
const C_748e91:=Color("748e91")
const C_adbcab:=Color("adbcab")
const C_a1b1be:=Color("a1b1be")
const C_74938b:=Color("74938b")
const C_b0b28a:=Color("b0b28a")
const C_777d59:=Color("777d59")
const C_b6ad70:=Color("b6ad70")
const C_c8b184:=Color("c8b184")
const CENTERS := [Vector2(0,-62),Vector2(-260,-90),Vector2(-105,-305),Vector2(240,-198),Vector2(260,145),Vector2(-132,242)]
const LEVELS := [17.0,15.5,56.0,23.0,6.5,14.0]
const W := 1088
const N := W + 1
const EXT := 1360.0
const STEP := 2.5
var _roads := PackedFloat32Array()
var _road_grade := PackedFloat32Array()
var _grade_mix := PackedFloat32Array()
var travel_roads: Array = []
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
func _d2(x: float, z: float, cx: float, cz: float, rx: float, rz: float) -> float:
	var u := (x-cx)/rx
	var v := (z-cz)/rz
	return u*u + v*v

func _field(x:float,z:float,n:float,d:float)->float:
	return REBUILT.height(x,z,n,d)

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

func _biome_tint(x: float,z: float,h: float,noise: float, detail: float) -> Color:
	var g := C_789a56.lerp(C_b1bd70,clampf(0.50+0.9*noise,0,1))
	var c := C_428e70.lerp(C_6caa70,noise+0.5)
	g = g.lerp(c, smoothstep(0.0,0.75,1.28-_d2(x,z,-272,-82,206,217)+0.34*noise))
	c = C_e1a360.lerp(C_c27650,0.5+noise*0.8)
	g = g.lerp(c,smoothstep(94,225,x+noise*32.0)*smoothstep(9,156,-z+noise*24.0))
	c = C_c5cb7f.lerp(C_e0ab89,noise+0.38)
	g = g.lerp(c,smoothstep(82.0,205.0,z+noise*38.0)*smoothstep(-95.0,22.0,-x))
	g = g.lerp(C_72bda1, smoothstep(98.0,288.0,x+noise*22.0)*smoothstep(-68.0,110.0,z+noise*33.0))
	var snow := smoothstep(30.0,52.0,h + detail*5.0 - maxf(x-133.0,0.0)*0.65)*smoothstep(100.0,218.0,-z)
	g = g.lerp(C_759399,snow*0.91)
	g = g.lerp(C_9aabaf,smoothstep(40.0,57.0,h+detail*8.0)*snow)
	g = g.lerp(C_ebcf95,1.0-smoothstep(1.0,5.0,h+detail*2.0))
	if z > 395. and absf(x)<550.:
		var alpine := smoothstep(395.,520.,z)
		var high := smoothstep(64.,119.,h+7.*detail)
		g = g.lerp(C_537b51.lerp(C_a5bc63,clampf(.48+1.31*noise+.35*detail,0.,1.)),alpine)
		g = g.lerp(C_828f9a.lerp(C_edf6fd,smoothstep(101.,138.,h+9.*detail)),alpine*high)
	if x>314. and z>153.:
		g = g.lerp(C_9f763b.lerp(C_edb557,noise+.51),smoothstep(314.,375.,x)*smoothstep(153.,218.,z)*.86)
	if x < -345. and z < -350.:
		g = g.lerp(C_748e91.lerp(C_adbcab,detail+.4),smoothstep(345.,492.,-x)*smoothstep(350.,440.,-z)*.77)
	if z< -470.:
		g = g.lerp(C_a1b1be,smoothstep(74.,129.,h+9.*detail))
	if x>666. and z> -1090. and z<575.:
		var east_mix := smoothstep(680.,891.,x)
		var shingle := C_74938b.lerp(C_b0b28a,clampf(.46+noise,0.,1.))
		var loam := C_777d59.lerp(C_b6ad70,clampf(.56+noise*1.2+detail*.15,0.,1.))
		var vine := smoothstep(510.,725.,-z)*smoothstep(754.,930.,x)
		g = g.lerp(shingle.lerp(loam,vine),east_mix*.87)
		g = g.lerp(C_c8b184,east_mix*(1.-smoothstep(0.8,6.1,h))*.78)
	return g*(1.0+detail*0.137)

func terrain_height(x: float, z: float) -> float:
	var u := clampf((x+EXT)/STEP, 0.0, W-0.001)
	var v := clampf((z+EXT)/STEP, 0.0, W-0.001)
	var i := int(u)+int(v)*N
	u -= floorf(u)
	v -= floorf(v)
	if u+v <= 1.0:
		return data[i]*(1.0-u-v)+data[i+1]*u+data[i+N]*v
	return data[i+N+1]*(u+v-1.0)+data[i+1]*(1.0-v)+data[i+N]*(1.0-u)


# Surveyed paths. The colour field, live walking sampler and atlas all
# consume the same splines on both a hot load and regenerated terrain.
const HEATH_TRACK:=[
	[Vector2(87.00,453.00),Vector2(86.93,459.25),Vector2(86.92,465.50),Vector2(87.00,470.00),Vector2(87.05,471.75),Vector2(87.37,477.99),Vector2(87.89,484.22),Vector2(88.62,490.44),Vector2(89.57,496.63),Vector2(90.00,499.00),Vector2(90.76,502.78),Vector2(92.18,508.90),Vector2(93.85,514.95),Vector2(95.77,520.92),Vector2(97.95,526.80),Vector2(100.39,532.56),Vector2(102.00,536.00),Vector2(103.09,538.19),Vector2(106.03,543.69),Vector2(109.11,549.13),Vector2(112.24,554.54),Vector2(115.32,559.99),Vector2(118.26,565.51),Vector2(119.00,567.00),Vector2(120.96,571.17),Vector2(123.36,576.97),Vector2(125.38,582.91),Vector2(126.96,588.98),Vector2(128.00,595.00),Vector2(128.02,595.18),Vector2(128.52,601.49),Vector2(128.43,607.84),Vector2(127.75,614.15),Vector2(126.49,620.34),Vector2(124.65,626.32),Vector2(124.00,628.00),Vector2(122.21,632.02),Vector2(119.28,637.46),Vector2(115.94,642.70),Vector2(112.33,647.82),Vector2(108.55,652.87),Vector2(104.73,657.92),Vector2(101.00,663.00),Vector2(100.96,663.05),Vector2(97.38,668.30),Vector2(94.07,673.71),Vector2(91.13,679.27),Vector2(88.65,685.02),Vector2(86.73,690.95),Vector2(86.00,694.00),Vector2(85.45,697.09),Vector2(84.86,703.38),Vector2(84.95,709.73),Vector2(85.71,716.04),Vector2(87.11,722.19),Vector2(88.00,725.00),Vector2(89.16,728.09),Vector2(91.76,733.72),Vector2(94.76,739.17),Vector2(98.03,744.51),Vector2(101.40,749.81),Vector2(104.72,755.15),Vector2(107.86,760.60),Vector2(110.66,766.23),Vector2(111.00,767.00),Vector2(112.98,772.12),Vector2(114.74,778.21),Vector2(115.87,784.44),Vector2(116.31,790.73),Vector2(116.00,797.00),Vector2(116.00,797.01),Vector2(114.90,803.20),Vector2(113.06,809.24),Vector2(110.56,815.07),Vector2(107.47,820.62),Vector2(103.89,825.85),Vector2(103.00,827.00),Vector2(99.88,830.70),Vector2(95.53,835.20),Vector2(90.92,839.44),Vector2(86.15,843.52),Vector2(81.31,847.51),Vector2(76.48,851.49),Vector2(71.74,855.55),Vector2(68.00,859.00),Vector2(67.19,859.79),Vector2(62.88,864.24),Vector2(58.80,868.91),Vector2(54.91,873.75),Vector2(51.19,878.77),Vector2(47.60,883.92),Vector2(44.13,889.19),Vector2(40.74,894.56),Vector2(38.00,899.00),Vector2(37.39,899.99),Vector2(34.12,905.49),Vector2(31.01,911.06),Vector2(28.21,916.73),Vector2(25.82,922.50),Vector2(23.97,928.40),Vector2(23.00,933.00),Vector2(22.79,934.44),Vector2(22.34,940.62),Vector2(22.57,946.89),Vector2(23.45,953.17),Vector2(24.89,959.42),Vector2(26.87,965.56),Vector2(29.30,971.53),Vector2(32.00,977.00),Vector2(32.15,977.28),Vector2(35.36,982.76),Vector2(38.89,987.98),Vector2(42.72,992.95),Vector2(46.81,997.69),Vector2(51.14,1002.23),Vector2(55.66,1006.58),Vector2(60.35,1010.76),Vector2(63.00,1013.00),Vector2(65.19,1014.79),Vector2(70.13,1018.71),Vector2(75.13,1022.53),Vector2(80.18,1026.31),Vector2(85.22,1030.07),Vector2(90.22,1033.86),Vector2(95.14,1037.72),Vector2(99.96,1041.67),Vector2(104.63,1045.76),Vector2(109.11,1050.02),Vector2(112.00,1053.00),Vector2(113.38,1054.50),Vector2(117.41,1059.19),Vector2(121.25,1064.07),Vector2(124.92,1069.12),Vector2(128.45,1074.30),Vector2(131.88,1079.58),Vector2(135.24,1084.92),Vector2(138.57,1090.30),Vector2(139.00,1091.00)],
	[Vector2(90.00,499.00),Vector2(85.08,503.17),Vector2(80.09,507.14),Vector2(74.99,510.71),Vector2(69.70,513.67),Vector2(69.00,514.00),Vector2(64.17,515.86),Vector2(58.35,517.29),Vector2(52.19,518.04),Vector2(45.64,518.22),Vector2(40.00,518.00),Vector2(38.66,517.91),Vector2(31.41,517.36),Vector2(24.56,517.26),Vector2(18.83,518.30),Vector2(16.00,520.00),Vector2(14.95,521.22),Vector2(13.07,526.19),Vector2(12.46,532.59),Vector2(12.34,539.72),Vector2(12.00,546.00),Vector2(11.90,546.87),Vector2(10.59,553.53),Vector2(8.51,559.73),Vector2(5.90,565.57),Vector2(2.96,571.14),Vector2(-0.07,576.57),Vector2(-2.97,581.95),Vector2(-5.52,587.40),Vector2(-7.49,593.02),Vector2(-8.00,595.00),Vector2(-8.69,598.89),Vector2(-9.03,605.02),Vector2(-8.57,611.28),Vector2(-7.35,617.59),Vector2(-5.41,623.83),Vector2(-2.80,629.92),Vector2(0.00,635.00),Vector2(0.46,635.74),Vector2(4.24,641.24),Vector2(8.25,646.52),Vector2(12.16,651.68),Vector2(15.66,656.82),Vector2(18.42,662.06),Vector2(20.00,667.00),Vector2(20.10,667.51),Vector2(20.53,673.25),Vector2(19.93,679.22),Vector2(18.61,685.38),Vector2(16.88,691.66),Vector2(15.05,698.02),Vector2(13.42,704.38),Vector2(12.31,710.70),Vector2(12.00,716.00),Vector2(12.02,716.91),Vector2(12.73,722.99),Vector2(14.27,728.95),Vector2(16.42,734.83),Vector2(18.96,740.66),Vector2(21.68,746.49),Vector2(24.34,752.33),Vector2(26.73,758.24),Vector2(28.64,764.24),Vector2(29.83,770.36),Vector2(30.00,772.00),Vector2(30.11,776.64),Vector2(29.46,783.00),Vector2(27.94,789.31),Vector2(25.64,795.45),Vector2(22.61,801.30),Vector2(18.94,806.73),Vector2(14.69,811.62),Vector2(11.00,815.00),Vector2(9.94,815.85),Vector2(4.77,819.36),Vector2(-0.74,822.30),Vector2(-6.49,824.82),Vector2(-12.39,827.06),Vector2(-18.36,829.18),Vector2(-24.28,831.34),Vector2(-30.09,833.68),Vector2(-35.00,836.00),Vector2(-35.68,836.36),Vector2(-41.00,839.48),Vector2(-46.07,842.99),Vector2(-50.94,846.84),Vector2(-55.66,850.94),Vector2(-60.26,855.23),Vector2(-64.79,859.64),Vector2(-69.30,864.10),Vector2(-73.82,868.54),Vector2(-78.42,872.90),Vector2(-83.00,877.00),Vector2(-83.12,877.10),Vector2(-87.96,881.10),Vector2(-92.93,884.90),Vector2(-98.02,888.53),Vector2(-103.21,892.01),Vector2(-108.48,895.38),Vector2(-113.81,898.65),Vector2(-119.19,901.86),Vector2(-124.59,905.02),Vector2(-128.00,907.00)],
	[Vector2(128.00,595.00),Vector2(133.11,598.58),Vector2(138.26,602.11),Vector2(143.46,605.56),Vector2(148.75,608.88),Vector2(154.16,612.03),Vector2(159.71,614.97),Vector2(164.00,617.00),Vector2(165.45,617.64),Vector2(171.35,620.07),Vector2(177.32,622.38),Vector2(183.27,624.70),Vector2(189.09,627.17),Vector2(194.68,629.92),Vector2(199.94,633.08),Vector2(204.77,636.80),Vector2(205.00,637.00),Vector2(209.10,641.16),Vector2(212.95,646.07),Vector2(216.38,651.39),Vector2(219.47,656.97),Vector2(221.00,660.00),Vector2(222.28,662.67),Vector2(224.88,668.40),Vector2(227.32,674.15),Vector2(229.68,679.91),Vector2(232.03,685.65),Vector2(234.42,691.38),Vector2(236.94,697.07),Vector2(239.65,702.71),Vector2(242.61,708.30),Vector2(243.00,709.00),Vector2(245.88,713.80),Vector2(249.49,719.13),Vector2(253.45,724.16),Vector2(257.76,728.77),Vector2(262.44,732.86),Vector2(267.00,736.00),Vector2(267.49,736.29),Vector2(272.91,739.02),Vector2(278.63,741.17),Vector2(284.59,742.90),Vector2(290.70,744.37),Vector2(296.90,745.75),Vector2(303.11,747.20),Vector2(309.25,748.87),Vector2(315.27,750.93),Vector2(320.00,753.00),Vector2(321.07,753.54),Vector2(326.60,756.80),Vector2(331.78,760.67),Vector2(336.53,765.09),Vector2(340.79,769.98),Vector2(344.49,775.30),Vector2(347.54,780.97),Vector2(349.88,786.94),Vector2(351.00,791.00),Vector2(351.44,793.14),Vector2(352.26,799.51),Vector2(352.52,805.99),Vector2(352.44,812.50),Vector2(352.22,818.99),Vector2(352.06,825.38),Vector2(352.18,831.62),Vector2(352.78,837.64),Vector2(354.07,843.36),Vector2(355.00,846.00),Vector2(356.25,848.74),Vector2(359.33,853.77),Vector2(363.17,858.51),Vector2(367.61,863.01),Vector2(372.49,867.35),Vector2(377.65,871.57),Vector2(382.00,875.00)],
]

func _heath_paths()->void:
	for i in HEATH_TRACK.size():
		var lane:Array=HEATH_TRACK[i]
		travel_roads.append(lane)
		_road(lane,4.32 if i==0 else 2.63)
