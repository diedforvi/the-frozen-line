extends RefCounted
## Меши хвойных с настоящим стволом. Продольные и поперечные полосы
## повторяют одну пространственную дугу. При понижении детализации
## развилки и положение концов ветвей сохраняются.

const T=preload("res://landmarks/tests/needle_tiles.gd")
# Высота, вынос сучьев, нижняя живая мутовка, число ярусов, лап в ярусе,
# доля снежных шапок, провис, радиус у комля и наклон вершины.
const SHAPES:=[
	[10.68,2.365,.143,15,6,.695,.256,.192,.276],
	[7.06,1.726,.119,13,6,.81,.216,.136,.202],
	[12.857,1.82,.216,16,5,.628,.346,.184,.236],
	[8.945,2.388,.134,13,6,.919,.295,.171,.486],
	[12.272,2.674,.456,11,6,.421,.123,.212,.532],
	[8.382,2.27,.383,12,4,.479,.021,.117,.827],
	[6.586,1.69,.303,8,4,.296,.057,.137,.552],
]
const UP:=Vector3.UP
const BAND:=[.0,.313,.704,1.]
var tree:int
var rng:=RandomNumberGenerator.new()
var verts:=PackedVector3Array()
var normals:=PackedVector3Array()
var uvs:=PackedVector2Array()
var hints:=PackedColorArray()
var high:=PackedInt32Array()
var middle:=PackedInt32Array()
var low:=PackedInt32Array()
var height:float
var wide:float
var crown:float
var tiers:int
var limbs:int
var frost:float
var drop:float
var trunk:float
var bend:float

func grow(style:int,mat:Material) -> ArrayMesh:
	tree=style
	rng.seed=17734+tree*249
	if tree==7:
		_grass()
	else:
		var props:Array=SHAPES[style]
		height=props[0]
		wide=props[1]
		crown=props[2]
		tiers=props[3]
		limbs=props[4]
		frost=props[5]
		drop=props[6]
		trunk=props[7]
		bend=props[8]
		if tree==5:_birch()
		else:_conifer()
	var mesh:=ArrayMesh.new()
	var data:Array=[]
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=verts
	data[Mesh.ARRAY_NORMAL]=normals
	data[Mesh.ARRAY_TEX_UV]=uvs
	data[Mesh.ARRAY_COLOR]=hints
	data[Mesh.ARRAY_INDEX]=high
	var lods:Dictionary={}
	if middle.size()<high.size():lods[.084]=middle
	if low.size()<middle.size():lods[.169]=low
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data,[],lods)
	mesh.surface_set_material(0,mat)
	print(style,"  ",high.size()/3," / ",middle.size()/3," / ",low.size()/3)
	return mesh

func _vertex(p:Vector3,n:Vector3,uv:Vector2,tile:int,occlusion:float,bush:float) -> void:
	verts.append(p)
	normals.append(n.normalized())
	var inside:=Vector2(.016,.016)+uv*.968 if bush>.5 else uv
	uvs.append((Vector2(tile%4,tile/4)+inside)*.25)
	hints.append(Color(clampf(occlusion,0.,1.),bush,0.,1.))

func _pair(dest:PackedInt32Array,a:int,b:int) -> void:
	dest.append_array(PackedInt32Array([a,a+1,b,b,a+1,b+1]))

func _stem(a:Vector3,b:Vector3,r:float,end:float,n:int,white:bool=false,j:int=0) -> void:
	var axis:=(b-a).normalized()
	var ls:=axis.cross(Vector3.RIGHT if absf(axis.x)<.72 else Vector3.FORWARD).normalized()
	var rt:=axis.cross(ls)
	var tile:=T.BIRCH if white else T.BARK
	var bias:=rng.randf_range(.779,.862) if not white else rng.randf_range(.844,.976)
	for k in n+1:
		var t:=float(k)/n
		var m:=t*TAU
		var out:=ls*cos(m)+rt*sin(m)
		var pattern:=1.+.041*cos(3.*m)+.072*sin(5.*m)
		var uv:=Vector2(.035+t*.931,.031)
		var idx:=verts.size()
		_vertex(a-axis*.012+out*r*pattern,out+axis*.079,uv,tile,bias,0.)
		_vertex(b+axis*.012+out*end*pattern,out+axis*.079,uv+Vector2(0.,.926),tile,bias,0.)
		if k>0:
			_pair(high,idx-2,idx)
			if k%2==0:
				_pair(middle,idx-4,idx)
				if j==0 or tree==6:_pair(low,idx-4,idx)

func _trunk(t:float) -> Vector3:
	var curve:=maxf(t,0.)
	return Vector3(bend*(curve*curve+.16*curve*sin(t*7.72)),t*height,.1*sin(t*8.+tree)*curve)

func _conifer() -> void:
	var steps:=10
	for i in steps:
		var t0:=float(i)/steps
		var t1:=float(i+1)/steps
		var radius:=trunk*pow(1.002-t0,.69)
		var after:=trunk*pow(1.002-t1,.69)
		if i==0:radius*=1.225
		_stem(_trunk(-.077 if i==0 else t0),_trunk(t1),radius,after,8)
	# Обломанные сухие сучки выходят на просвет между живыми лапами.
	for j in (8 if tree!=6 else 19):
		var s:=rng.randf_range(.067,.955 if tree==6 else crown+.19)
		var d:=Vector3.RIGHT.rotated(UP,j*2.416)
		var a:=_trunk(s)
		var b:=a+d*wide*rng.randf_range(.147,.922 if tree==6 else .39)+UP*rng.randf_range(-.263,.113)
		_stem(a,b,.04,.021,6,false,1)
		if j%3==0 or tree==6:
			_dry(a.lerp(b,.55),b+d*.534+UP*.19,.39,.66)
	if tree==6:
		for i in 5:
			var start:=_trunk(.614+i*.057)
			var dir:=Vector3(.774,.844,.017).rotated(UP,i*2.39)
			_dry(start,start+dir,.926,.781)
		return
	var angle:=rng.randf_range(0.,TAU)
	for j in tiers:
		var t:=(j+.37)/tiers
		var pos:=lerpf(crown,.987,t)
		var full:=wide*(1.-t*.702)*(.839+.218*sin(t*4.312))
		if tree==2:full*=1.+.207*t
		if tree==3:full*=1.-.355*t
		if tree==4:full=wide*(.705+.313*sin(t*PI)-t*.363)
		if t>.86:full*=lerpf(1.,.418,smoothstep(.86,1.,t))
		var count:=limbs+rng.randi_range(-1,1)
		if j==tiers-1:count=4
		for i in count:
			if j==0 and rng.randf()<.26:continue
			var h:=clampf(pos+rng.randf_range(-.024,.024),.05,.994)
			var theta:=angle+TAU*i/count+rng.randf_range(-.255,.255)
			var reach:=full*rng.randf_range(.766,1.226)
			if tree==3:reach*=1.+.156*cos(theta)
			if tree==4:reach*=rng.randf_range(.569,1.15)
			var down:=lerpf(drop,-.231,pow(t,3.47))+rng.randf_range(-.142,.166)
			var lift:=rng.randf_range(-.07,.121)
			var heaviness:=frost+rng.randf_range(-.269,.278)+t*.206-.174
			var level:int=0 if heaviness<.31 else (2 if heaviness>.728 else 1)
			var kind:=level*2+rng.randi_range(0,1)
			var shade:float=(.534+.471*t)*rng.randf_range(.84,1.086)
			var span:=reach*rng.randf_range(.419,.692)+.106
			var depth:=span*rng.randf_range(.769,1.238)
			var roll:=rng.randf_range(-.396,.412)
			var lean:=rng.randf_range(-.116,.13)
			var d:=Vector3.RIGHT.rotated(UP,theta)
			var branch:=_trunk(h)
			if tree==4:down-=.127
			_frond(branch,d,reach,down,lift,lean,roll,span,kind,shade,false,(j+i)%2==0)
			_frond(branch,d,reach,down,lift,lean,roll,depth,kind+6,shade*.935,true,true)
		angle+=2.372+rng.randf_range(-.184,.18)
	for j in 3:
		var d:=Vector3.RIGHT.rotated(UP,TAU*j/3.)
		_dry(_trunk(.933),_trunk(1.024)+d*.091,.398,.955,10+j%2)

func _frond(p:Vector3,d:Vector3,reach:float,down:float,lift:float,lean:float,
		roll:float,span:float,tile:int,shade:float,side:bool,distant:bool) -> void:
	var first:=verts.size()
	var across:=d.cross(UP)
	var width_axis:=(-UP if side else across).rotated(d,roll)
	for j in BAND.size():
		var u:float=BAND[j]
		var y:float=-down*u-lift*sin(PI*u)+.029*pow(u,4.)
		var center:=p+(d*u+UP*y+across*(lean*sin(PI*u)))*reach
		var light_at:float=shade*(.536+.57*smoothstep(-.153,.923,u))
		for edge in 2:
			var sign:=float(edge*2-1)
			var twist:=width_axis.rotated(d,roll*(u-.5)*.636)
			var tip:=center+twist*sign*span*(.388+.167*sin(PI*u))
			if side:tip-=UP*span*.119
			var normal:=d*(.344+u*.247)+UP*(.276 if side else .514)
			if side:normal-=UP*sign*.316
			else:normal+=across*sign*.643
			_vertex(tip,normal,Vector2(u,float(edge)),tile,light_at,1.)
		if j and side:_pair(high,first+(j-1)*2,first+j*2)
	if not side:
		# В средней части лапы снег лежит домиком. На двух поперечных
		# срезах поднимаем центральный побег, крылья опускаем к кончикам.
		for j in [1,2]:
			var u:float=BAND[j]
			var ridge:Vector3=(verts[first+2*j]+verts[first+2*j+1])*.5+UP*span*(.168-.073*u)
			_vertex(ridge,d*.324+UP*.931,Vector2(u,.5),tile,shade*(.798+.281*u),1.)
		for idx in [0,1,8,1,3,8,8,2,0,2,8,4,8,9,4,8,3,9,3,5,9,4,9,6,9,7,6,9,5,7]:
			high.append(first+idx)
	_pair(middle,first,first+6)
	if distant:_pair(low,first,first+6)

func _dry(a:Vector3,b:Vector3,width:float,shade:float,tile:int=T.WILLOW) -> void:
	var d:=(b-a).normalized()
	var axis:=d.cross(Vector3.RIGHT if absf(d.y)>.901 else UP).normalized()
	for i in 2:
		var start:=verts.size()
		var dir:=axis.rotated(d,float(i)*1.57+rng.randf_range(-.29,.29))
		for k in 2:
			var p:=a if k==0 else b
			for side in 2:
				var sign:=float(side*2-1)
				var normal:=Vector3(d.x,.343,d.z)+dir*(sign*.316)
				_vertex(p+dir*(width*.5*sign),normal,Vector2(float(k),float(side)),tile,shade,1.)
		_pair(high,start,start+2)
		_pair(middle,start,start+2)
		if i==1:_pair(low,start,start+2)

func _birch() -> void:
	for i in 4:
		var t0:=i*.119-.057
		_stem(_trunk(t0),_trunk(t0+.119),trunk*(1.-t0),trunk*(.881-t0),8,true)
	for j in 4:
		var base:=.419 if j<2 else rng.randf_range(.247,.394)
		var angle:=j*2.412+rng.randf_range(-.283,.23)
		var dir:=Vector3.RIGHT.rotated(UP,angle)
		var end:=_trunk(rng.randf_range(.804,1.027))+dir*wide*rng.randf_range(.356,.875)
		var foot:=_trunk(base)
		var last:=foot
		for i in 7:
			var t:=(i+1.)/7.
			var pt:=foot.lerp(end,t)+dir*(.356*sin(t*PI)) + Vector3.RIGHT*rng.randf_range(-.16,.111)
			var r0:=.067*maxf(0.,1.-t)
			_stem(last,pt,r0+.016,r0+.0083,6,true)
			for k in 2:
				var a:=angle+1.814*i+PI*k
				var h:=Vector3.RIGHT.rotated(UP,a)
				var toward:=h*rng.randf_range(.725,1.327)+UP*rng.randf_range(.392,1.244)
				var start:=pt.lerp(last,rng.randf_range(.0,.869))
				var finish:=start+toward
				_dry(start,finish,toward.length()*.77,rng.randf_range(.729,1.))
			last=pt

func _grass() -> void:
	for j in 3:
		var axis:=Vector3.RIGHT.rotated(UP,TAU*j/3.)
		var p:=axis.cross(UP)*.064
		var start:=verts.size()
		for i in 2:
			var sign:=float(i*2-1)
			var n:=axis*sign+.46*UP
			_vertex(p+axis*sign*.408+UP*.469,n,Vector2(float(i),0.),T.BRUSH,.97,1.)
			_vertex(p+axis*sign*.408-UP*.061,n,Vector2(float(i),1.),T.BRUSH,.347,1.)
		_pair(high,start,start+2)
		_pair(middle,start,start+2)
		_pair(low,start,start+2)
