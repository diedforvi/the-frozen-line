extends RefCounted
## Мастерская крупного плана. Индексированные профили сохраняют гладкие
## блики на оптике и эмали. Весь предмет отрисовывается одним материалом.
const SURFACE=preload("res://story/crossing/surface.gdshader")
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const O=Vector3.ZERO
const B=Basis.IDENTITY
const MATTE=0
const STEEL=1
const BRASS=2
const LACQUER=3
const WOOL=4
const LEATHER=5
const POWDER=6
const GLASS=7
const BULB=8
const WOOD=9
const FELT=10
const CHROME=11
const KNIT=12
const RED=13
const BLACK=0x141a20
const RIM=0xb2c2c0
const GOLD=0xd6ac6a
const WHITE=0xf5ebd4
const SLATE=0x2d3b44
const CORD=0xe81c22
const COLD=0xdbedfa
const FIRE=0xffbd68
var vertices:=PackedVector3Array()
var normals:=PackedVector3Array()
var tones:=PackedColorArray()
var params:=PackedVector2Array()
var indices:=PackedInt32Array()
var tint:Color
var uv:Vector2
static var _surface:ShaderMaterial

static func group(parent:Node,title:String="",at:=O)->Node3D:
	var g:=Node3D.new()
	if not title.is_empty():g.name=title
	g.position=at
	parent.add_child(g)
	return g

static func surface()->ShaderMaterial:
	if not _surface:
		_surface=ShaderMaterial.new()
		_surface.shader=SURFACE
	return _surface

func mesh(material:Material=null)->ArrayMesh:
	var result:=ArrayMesh.new()
	if vertices.is_empty(): return result
	var a:=[]
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=vertices
	a[Mesh.ARRAY_NORMAL]=normals
	a[Mesh.ARRAY_COLOR]=tones
	a[Mesh.ARRAY_TEX_UV]=params
	a[Mesh.ARRAY_INDEX]=indices
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	result.surface_set_material(0,surface() if not material else material)
	return result

func place(parent:Node,title:String="",shadow:=true,material:Material=null)->MeshInstance3D:
	var node:=MeshInstance3D.new()
	if not title.is_empty(): node.name=title
	node.mesh=mesh(material)
	if not shadow:node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node

func paint(code:int,finish:int,shade:=1.):
	tint=Color.hex((code<<8)|255)
	uv=Vector2(float(finish),shade)

func point(p:Vector3,n:Vector3):
	vertices.append(p)
	normals.append(n)
	tones.append(tint)
	params.append(uv)

func panel(a:int,b:int,c:int,d:int):
	indices.append_array(PackedInt32Array([a,c,b,a,d,c]))

func quad(a:Vector3,b:Vector3,c:Vector3,d:Vector3,code:int,finish:=MATTE):
	var n:Vector3=(b-a).cross(d-a).normalized()
	var i:=vertices.size()
	paint(code,finish)
	point(a,n)
	point(b,n)
	point(c,n)
	point(d,n)
	panel(i,i+1,i+2,i+3)

func box(pos:Vector3,size:Vector3,code:int,finish:=MATTE,bevel:=0.,basis:=B):
	var k:=size*.5
	var radius:=minf(bevel,minf(k.x,minf(k.y,k.z))*.98)
	paint(code,finish)
	for axis in 3:
		var j:=(axis+1)%3
		var m:=(axis+2)%3
		var u:Vector3=basis[j]*k[j]
		for s:float in [-1.,1.]:
			var n:=basis[axis]*s
			var a:=pos+n*k[axis]
			var v:Vector3=basis[m]*s*k[m]
			var idx:=vertices.size()
			if radius<.00001:
				point(a-u-v,n)
				point(a+u-v,n)
				point(a+u+v,n)
				point(a-u+v,n)
				panel(idx,idx+1,idx+2,idx+3)
				continue
			# Огибание скруглённых углов с одинаковыми нормалями на швах.
			var ix:=1.-radius/k[j]
			var iy:=1.-radius/k[m]
			for y:float in [-1.,-iy,iy,1.]:
				var av:=a+v*y
				for x:float in [-1.,-ix,ix,1.]:
					var offset:=n*radius+u*(x-clampf(x,-ix,ix))+v*(y-clampf(y,-iy,iy))
					var normal:=offset.normalized()
					point(av+u*x-offset+normal*radius,normal)
			for y in 3:
				for x in 3:
					var f:=idx+y*4+x
					panel(f,f+1,f+5,f+4)

func beam(a:Vector3,b:Vector3,width:float,height:float,code:int,finish:=MATTE,bevel:=.0):
	var dir:=b-a
	box((a+b)*.5,Vector3(width,height,dir.length()),code,finish,bevel,Basis.looking_at(dir,Vector3.FORWARD if absf(dir.normalized().y)>.997 else Y))

func cylinder(pos:Vector3,axis:Vector3,r:float,h:float,code:int,finish:=MATTE,sides:=16,top:=-1.,smooth:=true):
	var n:=axis.normalized()
	var a:=pos-n*h*.5
	var b:=pos+n*h*.5
	var u:=n.cross(Y if absf(n.y)<.98 else X).normalized()
	var v:=n.cross(u)
	var t:=r if top<0. else top
	var taper:=(r-t)/h
	var j:=vertices.size()
	var prev:=u
	paint(code,finish)
	point(a,-n)
	point(b,n)
	for k in sides+1:
		var theta:=TAU*k/sides
		var dir:=u*cos(theta)+v*sin(theta)
		var lo:=a+dir*r
		var hi:=b+dir*t
		var normal:=(dir+n*taper).normalized()
		var i:=vertices.size()
		if smooth:
			point(lo,normal)
			point(hi,normal)
		point(lo,-n)
		point(hi,n)
		if k>0:
			if smooth:
				panel(i-4,i,i+1,i-3)
				indices.append_array(PackedInt32Array([j,i-2,i+2,j+1,i+3,i-1]))
			else:
				indices.append_array(PackedInt32Array([j,i-6,i,j+1,i+1,i-5]))
				normal=((dir+prev)*.5+n*taper).normalized()
				point(a+prev*r,normal)
				point(lo,normal)
				point(hi,normal)
				point(b+prev*t,normal)
				panel(i+2,i+3,i+4,i+5)
		elif not smooth:
			point(lo,normal)
			point(lo,normal)
			point(hi,normal)
			point(hi,normal)
		prev=dir

func rod(a:Vector3,b:Vector3,r:float,code:int,finish:=MATTE,sides:=10):
	cylinder((a+b)*.5,b-a,r,a.distance_to(b),code,finish,sides)

func ellipsoid(pos:Vector3,r:Vector3,code:int,finish:=MATTE,orient:=B,sides:=16,poles:=10):
	paint(code,finish)
	var dirs:=PackedVector3Array()
	for i in sides+1:
		var phi:=i*TAU/sides
		dirs.append(Vector3(cos(phi),.0,-sin(phi)))
	for j in poles+1:
		var a:=(float(j)/poles-.5)*PI
		var y:=Y*sin(a)
		var w:=cos(a)
		for i in sides+1:
			var d:=dirs[i]*w+y
			point(pos+orient*(r*d),orient*(d/r).normalized())
			if not i or not j:continue
			var k:=vertices.size()-1
			panel(k-sides-2,k-sides-1,k,k-1)

func pipe(path:Array,r:float,code:int,finish:=MATTE,sides:=9,loop:=false):
	paint(code,finish)
	var tangent:=Y
	var idx:=vertices.size()
	for i in path.size():
		var a:Vector3=path[(i-1)%path.size()] if loop or i>0 else path[i]
		var b:Vector3=path[(i+1)%path.size()] if loop or i<path.size()-1 else path[i]
		var dir:=(b-a).normalized()
		var axis:=dir.cross(tangent)
		if axis.length_squared()<.0001:axis=dir.cross(X if absf(dir.x)<.7 else Z)
		axis=axis.normalized()
		tangent=axis.cross(dir)
		for j in sides:
			var k:=vertices.size()
			var theta:=TAU*j/sides
			var n:=tangent*cos(theta)+axis*sin(theta)
			point(path[i]+n*r,n)
			var next:=k+1 if j<sides-1 else k-j
			if i:panel(k-sides,next-sides,next,k)
			if loop and i==path.size()-1: panel(k,next,idx+(j+1)%sides,idx+j)

func rim(center:Vector3,axis:Vector3,r:float,thick:float,code:int,finish:=MATTE,sides:=32):
	var u:=axis.cross(X if absf(axis.normalized().x)<.8 else Z).normalized()
	var v:=axis.normalized().cross(u)
	var path:=[]
	for i in sides:
		var a:=i*TAU/sides
		path.append(center+(u*cos(a)+v*sin(a))*r)
	pipe(path,thick,code,finish,7,true)

func letters(center:Vector3,words:String,height:float,code:int,basis:=B,width:=0.,finish:=MATTE):
	var text:=TextMesh.new()
	text.text=words
	text.font_size=64
	text.depth=.0
	text.curve_step=1.6
	var a:=text.get_mesh_arrays()
	var box3:=text.get_aabb()
	var h:=height/maxf(box3.size.y,.00001)
	var w:=h if width<=.0 else minf(h,width/box3.size.x)
	paint(code,finish)
	var i:=vertices.size()
	for p:Vector3 in a[Mesh.ARRAY_VERTEX]: point(center+basis*((p-box3.get_center())*Vector3(w,h,1)),basis.z)
	for k:int in a[Mesh.ARRAY_INDEX]:indices.append(i+k)
