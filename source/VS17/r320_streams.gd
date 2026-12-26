extends RefCounted
## Each ribbon rest mesh stores width, fall-time and source blade angle. The
## shader reconstructs the release point as the blade was at that instant.
var tool:=SurfaceTool.new()

func _point(u:float,v:float,j:float,k:float,s:float)->void:
	tool.set_normal(Vector3.UP)
	tool.set_uv(Vector2(u,v))
	tool.set_uv2(Vector2(j,k))
	tool.add_vertex(Vector3(s,u,v))
func _strip(count:int,j:float,k:float,s:float)->void:
	for i in count:
		var a:=i/float(count)
		var b:=(i+1.)/count
		_point(-1.,a,j,k,s);_point(1.,a,j,k,s);_point(1.,b,j,k,s)
		_point(-1.,a,j,k,s);_point(1.,b,j,k,s);_point(-1.,b,j,k,s)
func cook()->ArrayMesh:
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 14:
		var a:=TAU*j/14.
		for l in 3:_strip(17,a,0.,l*.5)
		for l in 8:_strip(1,a,1.,fposmod(l*.781+j*.031,1.))
	for i in 86:_strip(1,i%3,2.,fposmod(i*.618034,1.))
	for i in 15:_strip(38,i%3,3.,float(i)/15.)
	return tool.commit()
