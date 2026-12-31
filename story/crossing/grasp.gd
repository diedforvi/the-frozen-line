extends MeshInstance3D
## Варежка на руке. Ось Z идёт вдоль рукоятки, X от запястья к костяшкам,
## Y направлена от ладони наружу. После сцепления кисть движется вместе
## с предметом, при отпускании клубок пальцев раскрывается по дуге.
const P=preload("res://story/crossing/press.gd")
const X=P.X
const Y=P.Y
const Z=P.Z
const KNIT=0xd49d52
const BAND=0x6a2c28
const PATTERN=0xffefbf
const KNIT_DARK=0x834328
const HIDE=0x855037
const HANDLE=.014
const LENS=.0474
const BENDS=4
const SIDES=24
var _right:=false
var _vertices:Array[PackedVector3Array]=[]
var _weights:=PackedFloat32Array()
var thumb_start:=0
var thumb_end:=0

static func wrist(scoop:float)->Vector3:
	return Vector3(-.111,.028+lerpf(HANDLE,LENS,scoop),0.)

static func at(item:Transform3D,anchor:Vector3,rotation:Basis,scoop:=.0)->Transform3D:
	return item*Transform3D(rotation,anchor+rotation*wrist(scoop))

func prepare(right:bool):
	_right=right
	var shape:=ArrayMesh.new()
	shape.blend_shape_mode=Mesh.BLEND_SHAPE_MODE_NORMALIZED
	var rest:=[]
	var poses:Array[Array]=[]
	for i in (BENDS+1)*(1 if right else 2):
		var scoop:=1. if i>BENDS else .0
		var m:=_make(float(i%(BENDS+1))/BENDS,scoop)
		_vertices.append(m.vertices)
		_weights.append(1. if not i else .0)
		var data:=[]
		data.resize(Mesh.ARRAY_MAX)
		data[Mesh.ARRAY_VERTEX]=m.vertices
		data[Mesh.ARRAY_NORMAL]=m.normals
		if i==0:
			data[Mesh.ARRAY_COLOR]=m.tones
			data[Mesh.ARRAY_TEX_UV]=m.params
			data[Mesh.ARRAY_INDEX]=m.indices
			rest=data
		else:
			shape.add_blend_shape("Сгиб%d"%i)
			poses.append(data)
	shape.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,rest,poses)
	shape.surface_set_material(0,P.surface())
	mesh=shape
	extra_cull_margin=.17

func pose(bend:float,scoop:=.0):
	var at_bend:=clampf(bend,0.,1.)*BENDS
	for i in _weights.size():
		var mix_size:=scoop if i>BENDS else 1.-scoop
		var w:=maxf(.0,1.-absf(at_bend-float(i%(BENDS+1))))*mix_size
		if w==_weights[i]:continue
		_weights[i]=w
		if i>0:set_blend_shape_value(i-1,w)

# В сценарии контроля снимается положение каждой вершины ровно с теми
# весами, с которыми эта поза передана для рендеринга.
func points()->PackedVector3Array:
	var result:=PackedVector3Array()
	result.resize(_vertices[0].size())
	for i in _weights.size():
		var w:=_weights[i]
		if w==0.:continue
		if w==1.:return _vertices[i]
		var source:=_vertices[i]
		for k in result.size(): result[k]+=source[k]*w
	return result

func open_mitten()->P:
	return _make(.0,.0)

func _make(bend:float,scoop:float)->P:
	var m:=P.new()
	var r:=lerpf(HANDLE,LENS,scoop)
	var anchor:=wrist(scoop)
	var edge_a:=[]
	var edge_b:=[]
	var stitches:=[]
	# В сечениях у запястья оставлен свободный объём для подкладки.
	for span in [[-.128,.026,.027,.039],[-.103,.028,.032,.043],[-.083,.028,.033,.048],[-.062,.026,.032,.051],[-.041,.024,.029,.052],[-.02,.022,.024,.051]]:
		var center:=Vector3(span[0],r+span[1],0.)-anchor
		_section(m,center,Y,span[2],span[3],.0,.0,edge_a,edge_b)
	# Длина пальцев сохранена. На цилиндре 28 мм кончики уходят под
	# рукоятку, а под широкой оправой ладонь раскрывается чашей.
	var reach:=lerpf(3.045,1.486,scoop)
	var depth:=.021
	for i in 23:
		var s:=float(i)/22.
		var a:=reach*s
		var n:=Vector3(sin(a*bend),cos(a*bend),.0)
		var arc:=(n-Y)/bend if bend>.0001 else X*a
		var center:=(arc+Y)*(r+depth)-anchor
		var w:=.05-.009*s*s
		_section(m,center,n,depth,w,.0,s,edge_a,edge_b)
		if i in [3,5]:
			var stitch:=[]
			for j in 17:
				var f:=1.41*(j/8.-1.)
				stitch.append(center+n*(depth+.001)*cos(f)+Z*w*sin(f))
			stitches.append(stitch)
		if i==22:
			var dir:=Vector3(n.y,-n.x,.0)
			for j in range(1,7):
				var v:=PI*j/12.
				_section(m,center+dir*depth*sin(v),n,depth*cos(v),w*cos(v),v,1.,edge_a,edge_b)
	for j in stitches.size():m.pipe(stitches[j],.0024,BAND if j==0 else PATTERN,P.WOOL,6)
	for edge in [edge_a,edge_b]:m.pipe(edge,.00155,KNIT_DARK,P.WOOL,6)
	_thumb(m,anchor,bend,scoop)
	thumb_end=m.vertices.size()
	_trim(m)
	return m

# Профиль замкнут и снаружи, и со стороны ладони. Замшевый подхват
# заканчивается в сгибе и хорошо виден при переносе объектива.
func _section(m:P,center:Vector3,n:Vector3,d:float,w:float,v:float,s:float,edge_a:Array,edge_b:Array):
	var start:=m.vertices.size()
	for i in SIDES:
		var rad:=TAU*i/SIDES
		var normal:=(n*cos(rad)*.05+Z*sin(rad)*.022).normalized()
		normal=normal*cos(v)+Vector3(n.y,-n.x,.0)*sin(v)
		var point:=center+n*d*cos(rad)+Z*w*sin(rad)
		var palm:=cos(rad)<-.14
		m.paint(HIDE if palm else KNIT,P.LEATHER if palm else P.KNIT,.86+.14*s if palm else 1.)
		m.point(point,normal)
		if i==SIDES/4:edge_a.append(point)
		if i==SIDES*3/4:edge_b.append(point)
		if start==0:continue
		var k:=start+i
		var j:=start+(i+1)%SIDES
		m.panel(k-SIDES,j-SIDES,j,k)

func _thumb(m:P,origin:Vector3,bend:float,scoop:float):
	thumb_start=m.vertices.size()
	var s:float=-1. if _right else 1.
	var path:=PackedVector3Array()
	var widths:=PackedFloat32Array()
	for span in [[-.099,.038,.023,.021],[-.085,.033,.035,.025],[-.071,.024,.045,.026],[-.057,.011,.049,.024],[-.047,.001,.047,.022],[-.036,-.007,.043,.020],[-.030,-.011,.036,.017],[-.028,-.013,.030,.013],[-.027,-.014,.026,.008],[-.027,-.014,.024,.00001]]:
		var a:=float(path.size())/9.
		var point:=Vector3(span[0],span[1],span[2]*s)
		point+=X*.00272*smoothstep(.35,.68,a)
		point+=Vector3(-.03771*smoothstep(0.,.75,a),.033-.019*a,.002*s)*scoop
		point+=Vector3(-.021,.031,.023*s)*smoothstep(.0,.83,a)*(1.-bend)
		path.append(point-origin)
		widths.append(span[3])
	var side:=Z
	for i in path.size():
		var dir:=(path[mini(path.size()-1,i+1)]-path[maxi(i-1,0)]).normalized()
		side=(side-side.project(dir)).normalized()
		var up:=dir.cross(side)
		var start:=m.vertices.size()
		for j in 18:
			var f:=TAU*j/18.
			var n:=side*cos(f)+up*sin(f)
			var tip:=smoothstep(5.,9.,i)
			m.paint(KNIT_DARK if i>5 else KNIT,P.LEATHER if i>5 else P.KNIT)
			m.point(path[i]+n*widths[i],n.lerp(dir,tip).normalized())
			if not i:continue
			var k:=start+j
			var b:=start+(j+1)%18
			m.panel(k-18,b-18,b,k)

func _trim(m:P):
	for k in 8:
		var x:=-.05+.01*k
		m.cylinder(X*x,X,.049+.001*(k%2),.0103,BAND if k<3 or k==5 else PATTERN if k==3 else KNIT_DARK,P.KNIT,24)
	for i in 24:
		var a:=i*TAU/24.
		var dir:=Y*cos(a)+Z*sin(a)
		m.rod(dir*.049-X*.054,dir*.049+X*.023,.0012,KNIT_DARK,P.WOOL,5)
	# Снежинка повторяется на варежке, снятой для подкладки.
	for k in 8:
		var a:=k*PI*.25
		var d:=Vector3(cos(a),0.,sin(a))
		var c:=Vector3(.054,.03,.0)
		var e:=c+d*.031-Y*(.006*d.z*d.z+.006*d.x)
		m.rod(c,e,.0023,PATTERN,P.WOOL,6)
		for j:float in [-1.,1.]:
			var branch:=d.rotated(Y,j*.714)
			var stem:=c.lerp(e,.47)
			var tip:=stem+branch*.01-Y*.001
			m.rod(stem,tip,.0019,PATTERN,P.WOOL,6)
