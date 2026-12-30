extends "res://world/geometry.gd"
## Сечения ткани от низа до верха. Гладкое кольцо, стабильная нормаль
## у шва, замыкание осями без вырожденных граней в полюсах. В локальных
## координатах фигура смотрит по -Z. Каждая конечность вращается в суставе.
const WOOL=preload("res://station/weave.gdshader")
static var coat:ShaderMaterial

static func cloth() -> ShaderMaterial:
	if not coat:
		coat=ShaderMaterial.new()
		coat.shader=WOOL
	return coat

func build(parent:Node3D,loc:Vector3=Vector3.ZERO,dist:float=52.) -> MeshInstance3D:
	var m:=instance(parent,finish(cloth()),loc,true)
	m.visibility_range_end=dist
	return m

func _put(pos:Vector3,n:Vector3,c:Color) -> void:
	verts.append(offset+basis*pos)
	norms.append(basis*n.normalized())
	paint.append(c)

func _bridge(prev:int,next:int,count:int) -> void:
	for i in count:
		var j:=(i+1)%count
		tris.append_array(PackedInt32Array([prev+i,next+j,prev+j,prev+i,next+i,next+j]))

func _cap(start:int,count:int,p:Vector3,side:float,tone:Color) -> void:
	var axis:=verts.size()
	_put(p,Vector3.UP*side,tone)
	for k in count:
		var j:=(k+1)%count
		if side<0.:tris.append_array(PackedInt32Array([axis,start+k,start+j]))
		else:tris.append_array(PackedInt32Array([axis,start+j,start+k]))

func round_part(p:Vector3,r:Vector3,tone:Color,segments:int=12,n:int=7,rot:Basis=Basis.IDENTITY) -> void:
	var start:=verts.size()
	for k in range(1,n):
		var a:=PI*(float(k)/n-.5)
		for j in segments:
			var b:=TAU*j/segments
			var dir:=Vector3(sin(b)*cos(a),sin(a),cos(b)*cos(a))
			_put(p+rot*(dir*r),rot*(dir/r),tone)
		if k>1:_bridge(start+(k-2)*segments,start+(k-1)*segments,segments)
	_cap(start,segments,p-rot.y*r.y,-1.,tone)
	_cap(start+(n-2)*segments,segments,p+rot.y*r.y,1.,tone)

func loft(rows:Array,tone:Color,sides:int=15,folds:float=.0,rect:float=1.) -> void:
	# Высота, полуоси по X и Z, необязательный сдвиг Z и X.
	var start:=verts.size()
	var rings:=[]
	for k in rows.size():
		var a:Array=rows[k]
		var w:float=a[1]
		var r:float=a[2]
		var p:=Vector3(a[4] if a.size()>4 else 0.,a[0],a[3] if a.size()>3 else 0.)
		var ring:=PackedVector3Array()
		for j in sides:
			var b:=TAU*j/sides
			var dx:=sin(b)
			var dz:=cos(b)
			var dr:=folds*(.7*sin(b*5.+3.*p.y)+.41*sin(b*8.-9.*p.y))
			ring.append(p+Vector3((w+dr)*signf(dx)*pow(absf(dx),rect),folds*.31*sin(3.*b+7.*p.y),(r+dr)*signf(dz)*pow(absf(dz),rect)))
		rings.append(ring)
	for k in rings.size():
		var ring:PackedVector3Array=rings[k]
		var top:PackedVector3Array=rings[mini(k+1,rings.size()-1)]
		var bottom:PackedVector3Array=rings[maxi(0,k-1)]
		for j in sides:
			var tangent:=ring[(j+1)%sides]-ring[posmod(j-1,sides)]
			var n:=tangent.cross(top[j]-bottom[j]).normalized()
			var c:Color=tone.darkened(clampf((folds*6.)*(1.+cos(j*1.63+k*.79)),0.,.11))
			_put(ring[j],n,c)
		if k>0:_bridge(start+(k-1)*sides,start+k*sides,sides)
	for j in [0,rings.size()-1]:
		var a:Array=rows[j]
		_cap(start+j*sides,sides,Vector3(a[4] if a.size()>4 else 0.,a[0],a[3] if a.size()>3 else 0.),-1. if j==0 else 1.,tone)

func cord(points:Array,r:float,tone:Color,n:int=6) -> void:
	for i in range(1,points.size()):
		tube(points[i-1],points[i],r,r,tone,n,false)
	for p in points:round_part(p,Vector3.ONE*r,tone,n,4)

func half_ring(center:Vector3,r:Vector2,start:float,span:float,thick:float,tint:Color,n:int=14,slant:float=0.) -> void:
	var prev:=Vector3.ZERO
	for j in n+1:
		var t:=start+span*j/n
		var point:=center+Vector3(cos(t)*r.x,sin(t)*r.y,slant*cos(t)*r.x)
		if j>0:tube(prev,point,thick,thick,tint,6,false)
		prev=point

