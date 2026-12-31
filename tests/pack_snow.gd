extends SceneTree
## Заготовки сугробов и каменистого конца пути. Независимый генератор
## для повторной сборки без промежуточного импорта или модулей вне игры.
const Grove=preload("res://landmarks/grove.gd")
const Ridges=preload("res://landmarks/ridges.gd")
var noise:=FastNoiseLite.new()
var failed:=false

func _initialize()->void:
	noise.seed=315817
	noise.frequency=.125
	noise.noise_type=FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.fractal_octaves=4
	noise.fractal_gain=.43
	var bank:=surface(20,14,false)
	var end:=surface(178,58,true)
	var material:=ShaderMaterial.new()
	material.shader=Ridges.SLOPE
	material.set_shader_parameter("bedrock",Ridges.SCHIST)
	end.surface_set_material(0,material)
	var groups:=[[],[],[],[],[],[],[],[]]
	var rand:=RandomNumberGenerator.new()
	rand.seed=510085
	for k in 65:
		var x:=rand.randf_range(-32.8,43.)
		var z:=rand.randf_range(38.1,62.)
		if z<48. and absf(x-6.)<6.:continue
		var point:=Vector3(x,rise(x,z)-.327,z-40.)
		var w:=rand.randf_range(.57,1.144)
		var rot:=Basis(Vector3.UP,rand.randf_range(0.,TAU))
		var style:=Grove._kind(0,rand.randf())
		groups[style].append(Transform3D(rot.scaled_local(Vector3(w,w*rand.randf_range(.91,1.276),w)),point))
	end.set_meta("groups",groups)
	for part in [[bank,"drift"],[end,"terminus"]]:
		var path:="res://landmarks/"+str(part[1])+".res"
		if ResourceSaver.save(part[0],path,ResourceSaver.FLAG_COMPRESS)!=OK:failed=true
		print(path,"   ",part[0].get_aabb(),"   ",part[0].surface_get_array_len(0))
	quit(2 if failed else 0)

func rise(x:float,z:float)->float:
	var toe:=32.51+.65*noise.get_noise_2d(x*.84,128.)+.216*sin(.37*x)
	var gap:=z-toe
	var s:=noise.get_noise_2d(x*.667,z*.53)
	var rough:=noise.get_noise_2d(x*1.54,z*1.46)
	var cap:=noise.get_noise_2d(x*3.1,z*2.9)
	var height:=1.52+.74*s+.54*rough
	# Низкая белая кромка вровень с границей снега. Дальше —
	# изрезанный уступ со сланцем и соснами на верхней полке.
	var p:=gap+rough*1.52+cap*.36
	var side:=1.-smoothstep(.0,8.,absf(x-6.))
	height*=.89+.31*side
	var ramp:=smoothstep(-.4,.61,gap)*1.346
	var summit:=smoothstep(.18,5.55+s*2.5,gap)*(height+1.934-.872*side)
	var slab:=(smoothstep(4.65,6.42,p)+.78*smoothstep(7.85,10.64,p))*(1.243+1.87*s+.44*rough)
	var slope:=smoothstep(8.,23.,gap)*(3.66+6.84*s+1.67*rough)
	var detail:=smoothstep(2.,6.,gap)*(.975*rough+.315*cap)
	var ledges:=slope+slab+summit+ramp+detail
	return -.51+ledges-14.*smoothstep(63.,71.,z)

func drift(x:float,z:float)->float:
	var b:=noise.get_noise_2d(x*3.1,z*3.1)
	var a:=.196*sin(z*2.15+.673*x)+.23*b
	var p:=Vector2((x+.227)*.39,(z+a)*.63)
	var q:=Vector2((x-1.6)*.53,(z+.21*b-.27)*.73)
	var r:=Vector2((x+.65)*.59,(z-.67)*.79)
	var swell:=maxf(.0,1.03-p.length_squared())
	var second:=maxf(.0,.97-q.length_squared())
	var ledge:=maxf(.0,1.-r.length_squared())
	return -.085+maxf(.854*pow(swell,1.27)+.197*ledge,.571*pow(second,1.34))+.168*b*swell+.048*sin(x*3.81+z*2.32)*second

func surface(nx:int,nz:int,border:bool)->ArrayMesh:
	var vertices:=PackedVector3Array()
	var normals:=PackedVector3Array()
	var indexes:=PackedInt32Array()
	var w:=nx+1
	for j in nz+1:
		var u:=float(j)/float(nz)
		for k in w:
			var a:=float(k)/float(nx)
			var x:=lerpf(-51.,57.,a) if border else lerpf(-3.368,3.985,a)
			var z:=lerpf(31.23,71.,pow(u,1.56)) if border else lerpf(-2.282,2.528,u)
			var y:=rise(x,z) if border else drift(x,z)
			vertices.append(Vector3(x,y,z-40. if border else z))
			if j==nz or k==nx:continue
			var h:=j*w+k
			indexes.append_array(PackedInt32Array([h,h+1,h+w+1,h,h+w+1,h+w]))
	for j in nz+1:
		for k in w:
			var id:=j*w+k
			var dx:=vertices[id+int(k<nx)]-vertices[id-int(k>0)]
			var dz:=vertices[id+w*int(j<nz)]-vertices[id-w*int(j>0)]
			normals.append(dz.cross(dx).normalized())
	var arrays:=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=vertices
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_INDEX]=indexes
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return mesh
