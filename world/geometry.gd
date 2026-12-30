extends RefCounted

## Простая сборка цветных деталей в один индексированный меш.
var verts := PackedVector3Array()
var norms := PackedVector3Array()
var paint := PackedColorArray()
var tris := PackedInt32Array()
var basis := Basis.IDENTITY
var offset := Vector3.ZERO
static var matte:StandardMaterial3D
static var lit:StandardMaterial3D

static func material(glow:bool=false) -> StandardMaterial3D:
	if glow and lit: return lit
	if not glow and matte: return matte
	var m:=StandardMaterial3D.new()
	m.vertex_color_use_as_albedo=true
	m.vertex_color_is_srgb=true
	m.cull_mode=BaseMaterial3D.CULL_DISABLED
	m.roughness=.83
	if glow:
		m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		lit=m
	else: matte=m
	return m

func place(p:Vector3=Vector3.ZERO,angle:float=0.) -> void:
	offset=p
	basis=Basis(Vector3.UP,angle)

func tri(a:Vector3,b:Vector3,c:Vector3,color:Color) -> void:
	var start:=verts.size()
	var n:Vector3=basis*((b-a).cross(c-a)).normalized()
	for pt in [a,b,c]:
		verts.append(offset+basis*pt)
		norms.append(n)
		paint.append(color)
	tris.append(start)
	tris.append(start+2)
	tris.append(start+1)

func quad(a:Vector3,b:Vector3,c:Vector3,d:Vector3,color:Color) -> void:
	var start:=verts.size()
	var n:Vector3=basis*((b-a).cross(c-a)).normalized()
	for pt in [a,b,c,d]:
		verts.append(offset+basis*pt)
		norms.append(n)
		paint.append(color)
	tris.append_array(PackedInt32Array([start,start+2,start+1,start,start+3,start+2]))

func box(pos:Vector3,dim:Vector3,color:Color,rot:Basis=Basis.IDENTITY) -> void:
	var x:=rot.x*dim.x*.5
	var y:=rot.y*dim.y*.5
	var z:=rot.z*dim.z*.5
	quad(pos-x-y+z,pos+x-y+z,pos+x+y+z,pos-x+y+z,color)
	quad(pos+x-y-z,pos-x-y-z,pos-x+y-z,pos+x+y-z,color)
	quad(pos-x+y+z,pos+x+y+z,pos+x+y-z,pos-x+y-z,color)
	quad(pos-x-y-z,pos+x-y-z,pos+x-y+z,pos-x-y+z,color)
	quad(pos+x-y+z,pos+x-y-z,pos+x+y-z,pos+x+y+z,color)
	quad(pos-x-y-z,pos-x-y+z,pos-x+y+z,pos-x+y-z,color)

func rod(a:Vector3,b:Vector3,width:float,color:Color,deep:float=-1.) -> void:
	var z:Vector3=(a-b).normalized()
	var y:=Vector3.UP if absf(z.y)<.99 else Vector3.FORWARD
	var x:=y.cross(z).normalized()
	box((a+b)*.5,Vector3(width,width if deep<0. else deep,a.distance_to(b)),color,Basis(x,z.cross(x),z))

func tube(a:Vector3,b:Vector3,r:float,end:float,color:Color,sides:int=10,cap:bool=true) -> void:
	var axis:Vector3=(b-a).normalized()
	var u:Vector3=axis.cross(Vector3.RIGHT if absf(axis.x)<.95 else Vector3.UP).normalized()
	var v:Vector3=axis.cross(u)
	var prev:Vector3=u
	for j in range(1,sides+1):
		var angle:float=j*TAU/sides
		var point:=u*cos(angle)+v*sin(angle)
		if end<.001: tri(a+prev*r,a+point*r,b,color)
		else: quad(a+prev*r,a+point*r,b+point*end,b+prev*end,color)
		if cap:
			tri(a,a+point*r,a+prev*r,color)
			if end>.001: tri(b,b+prev*end,b+point*end,color)
		prev=point

func drum(pos:Vector3,r:float,h:float,color:Color,sides:int=12,top:float=-1.) -> void:
	var d:=Vector3.UP*h*.5
	tube(pos-d,pos+d,r,r if top<0 else top,color,sides)

func ellipsoid(pos:Vector3,rad:Vector3,color:Color,sides:int=9,rings:int=5) -> void:
	for j in range(rings):
		var a:float=PI*(float(j)/rings-.5)
		var b:float=PI*((j+1.)/rings-.5)
		var prev:=Vector3.RIGHT
		for i in range(1,sides+1):
			var angle:float=i*TAU/sides
			var cur:=Vector3(cos(angle),0.,-sin(angle))
			var p:=pos+(prev*cos(a)+Vector3.UP*sin(a))*rad
			var q:=pos+(cur*cos(a)+Vector3.UP*sin(a))*rad
			var u:=pos+(cur*cos(b)+Vector3.UP*sin(b))*rad
			var v:=pos+(prev*cos(b)+Vector3.UP*sin(b))*rad
			if j==0: tri(p,u,v,color)
			elif j==rings-1: tri(p,q,v,color)
			else: quad(p,q,u,v,color)
			prev=cur

func finish(custom:Material=null) -> ArrayMesh:
	var mesh:=ArrayMesh.new()
	if verts.size()==0: return mesh
	var arrays:Array=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=verts
	arrays[Mesh.ARRAY_NORMAL]=norms
	arrays[Mesh.ARRAY_COLOR]=paint
	arrays[Mesh.ARRAY_INDEX]=tris
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	mesh.surface_set_material(0,custom if custom else material())
	return mesh

func node(parent:Node,custom:Material=null,shadow:bool=true) -> MeshInstance3D:
	return instance(parent,finish(custom),Vector3.ZERO,shadow)

static func instance(parent:Node,mesh:Mesh,pos:Vector3=Vector3.ZERO,shadow:bool=true) -> MeshInstance3D:
	var node:=MeshInstance3D.new()
	node.mesh=mesh
	node.position=pos
	if not shadow: node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node

static func batch(parent:Node,mesh:Mesh,poses:Array,shadow:bool=true) -> MultiMeshInstance3D:
	if poses.is_empty(): return null
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.mesh=mesh
	mm.instance_count=poses.size()
	for i in range(poses.size()): mm.set_instance_transform(i,poses[i])
	var node:=MultiMeshInstance3D.new()
	node.multimesh=mm
	if not shadow: node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node

static func collider(parent:Node,pos:Vector3,size:Vector3,action:String="",id:int=-1) -> StaticBody3D:
	var body:=StaticBody3D.new()
	var shape:=CollisionShape3D.new()
	var box:=BoxShape3D.new()
	box.size=size
	shape.shape=box
	body.position=pos
	if action!="":
		body.set_meta("action",action)
		body.set_meta("device_id",id)
	body.add_child(shape)
	parent.add_child(body)
	return body

static func caption(parent:Node,words:String,pos:Vector3,height:float,heading:float=0.,color:Color=Color.WHITE,lit_up:bool=true) -> Label3D:
	var l:=Label3D.new()
	l.text=words
	l.modulate=color
	l.font_size=84
	l.outline_size=0
	l.position=pos
	l.rotation.y=heading
	l.font=preload("res://ui/fonts/Unbounded.ttf")
	l.pixel_size=height/84.
	l.shaded=not lit_up
	l.double_sided=false
	l.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	parent.add_child(l)
	return l

