extends "res://station/tailor.gd"
## Детали камерных сцен. Стол, рейки, отделка и мелкая фурнитура
## одного материала собираются в общую сетку.
const SURFACE = preload("res://story/reels/surface.gdshader")
const VELLUM = preload("res://story/reels/vellum.gdshader")
const PRINT = preload("res://ui/fonts/Manrope.ttf")
const BLOCK = preload("res://ui/fonts/Unbounded.ttf")
const TOP := Basis(Vector3.RIGHT,-PI*.5)
const SIDE := Basis(Vector3.UP,PI*.5)
const BOTTOM := Basis(Vector3.RIGHT,PI*.5)
enum { PAINT, WOOD, UPRIGHT, STEEL, CLOTH, PAGE, SKIN, CERAMIC, STONE, LIT, PALM, HAIR, SCARF, HAND }
const CREAM := Color("#e1cfae")
const INK := Color("#1c2232")
const COLD := Color("#7db9d3")
const IRON := Color("#39434a")
const BRASS := Color("#c79656")
const COPPER := Color("#a56b43")
const SILVER := Color("#a1a5a2")
const BLUE := Color("#294156")
const CRIMSON := Color("#9c4339")
const HONEY := Color("#ffc887")
const NIGHT := Color("#263040")
static var _palette := {}
static var _fonts := {}

static func pigment(id: int) -> Material:
	if id==LIT:
		return material(true)
	if not _palette.has(id):
		var m:=ShaderMaterial.new()
		m.shader=SURFACE
		m.set_shader_parameter("finish",id)
		_palette[id]=m
	return _palette[id]

func join(parent: Node3D, id:=PAINT, casting:=true) -> MeshInstance3D:
	return node(parent,pigment(id),casting)

static func pivot(parent:Node3D,at:=Vector3.ZERO,rot:=Basis.IDENTITY) -> Node3D:
	var part:=Node3D.new()
	parent.add_child(part)
	part.position=at
	part.basis=rot
	return part

static func patch(parent:Node3D,at:Vector3,w:float,h:float,custom:Material,rot:=Basis.IDENTITY) -> MeshInstance3D:
	var tile:=QuadMesh.new()
	tile.size=Vector2(w,h)
	tile.material=custom
	var part:=instance(parent,tile,at,false)
	part.basis=rot
	return part

static func veil(parent:Node3D,at:Vector3,w:float,h:float,tone:Color,rot:=Basis.IDENTITY,
		shape:=0,falloff:=1.6) -> MeshInstance3D:
	var m:=ShaderMaterial.new()
	m.shader=VELLUM
	m.set_shader_parameter("shape",shape)
	m.set_shader_parameter("tint",tone)
	m.set_shader_parameter("edge",falloff)
	return patch(parent,at,w,h,m,rot)

static func font(id:int) -> Font:
	if not _fonts.has(id):
		var f:=FontVariation.new()
		f.base_font=BLOCK if id==2 else PRINT
		f.variation_opentype={0x77676874:711 if id in [1,2] else 498}
		if id==3:
			f.variation_transform=Transform2D(Vector2.RIGHT,Vector2(-.21,1.),Vector2.ZERO)
		_fonts[id]=f
	return _fonts[id]

## Ширина текста задаётся в метрах, без зависимости от разрешения окна.
static func type(parent:Node3D,words:String,at:Vector3,width:float,cap:float,color:Color,
		rot:=Basis.IDENTITY,id:=0,lit:=false) -> Label3D:
	var label:=Label3D.new()
	label.font=font(id)
	label.font_size=76
	label.text=words
	label.modulate=color
	label.shaded=not lit
	label.double_sided=false
	label.outline_size=0
	label.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var size:=label.font.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,76)
	label.pixel_size=minf(width/maxf(1.,size.x),cap/55.)
	label.position=at
	label.basis=rot
	label.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(label)
	return label

static func omni(parent:Node3D,at:Vector3,c:Color,power:float,reach:float,cast:=false) -> OmniLight3D:
	var bulb:=OmniLight3D.new()
	bulb.position=at
	bulb.light_color=c
	bulb.light_energy=power
	bulb.omni_range=reach
	bulb.omni_attenuation=1.28
	bulb.shadow_enabled=cast
	bulb.shadow_blur=1.48
	bulb.shadow_bias=.046
	bulb.shadow_normal_bias=.63
	parent.add_child(bulb)
	return bulb

static func spot(parent:Node3D,at:Vector3,to:Vector3,c:Color,power:float,reach:float,angle:float,
		cast:=true) -> SpotLight3D:
	var bulb:=SpotLight3D.new()
	bulb.position=at
	bulb.light_color=c
	bulb.light_energy=power
	bulb.spot_range=reach
	bulb.spot_angle=angle
	bulb.spot_attenuation=1.2
	bulb.spot_angle_attenuation=1.21
	bulb.shadow_enabled=cast
	bulb.shadow_blur=1.61
	bulb.shadow_bias=.041
	bulb.shadow_normal_bias=.33
	bulb.basis=Basis.looking_at(to-at,Vector3.UP)
	parent.add_child(bulb)
	return bulb

## Вытянутый прямоугольник с закруглёнными углами и скосом фаски.
func slab(at:Vector3,size:Vector3,corner:float,tone:Color,rot:=Basis.IDENTITY,bevel:=0.,steps:=5) -> void:
	var r:=minf(corner,minf(size.x,size.y)*.5)
	var lip:=minf(bevel,minf(size.z*.45,r*.69))
	var d:=size.z*.5
	var sections:=[[-d,0.,0.],[d,0.,0.]]
	if lip>0.:
		sections=[[-d,lip,-.86],[-d+lip,.0,-.08],[d-lip,.0,.08],[d,lip,.86]]
	var centers:=[Vector2(1.,1.),Vector2(-1.,1.),Vector2(-1.,-1.),Vector2(1.,-1.)]
	var edges:=[]
	var count:=(steps+1)*4
	for row in sections:
		var k:=verts.size()
		for q in 4:
			var center:Vector2=centers[q]*Vector2(size.x*.5-r,size.y*.5-r)
			for j in steps+1:
				var a:=(q+float(j)/steps)*PI*.5
				var norm:=Vector2(cos(a),sin(a))
				var v:=center+norm*(r-float(row[1]))
				var p:=at+rot*Vector3(v.x,v.y,row[0])
				_put(p,rot*Vector3(norm.x,norm.y,row[2]),tone)
		if not edges.is_empty():
			_bridge(k-count,k,count)
		edges.append(k)
	for side in [-1,1]:
		var start:int=edges[0] if side<0 else edges.back()
		var base:=verts.size()
		var normal:=rot.z*float(side)
		for j in count:
			verts.append(verts[start+j])
			norms.append(basis*normal)
			paint.append(tone)
		var center:=verts.size()
		_put(at+normal*d,normal,tone)
		for j in count:
			var q:=(j+1)%count
			if side>0:
				tris.append_array(PackedInt32Array([center,base+q,base+j]))
			else:
				tris.append_array(PackedInt32Array([center,base+j,base+q]))

func disc(at:Vector3,r:float,h:float,c:Color,segments:=24,rot:=Basis.IDENTITY) -> void:
	var dir:=rot.z*h*.5
	tube(at-dir,at+dir,r,r,c,segments)

## Обод без заглушек, в том числе кольцо ключа и край кинобобины.
func loop(at:Vector3,r:float,thick:float,c:Color,rot:=Basis.IDENTITY,segments:=24,n:=7) -> void:
	var k:=verts.size()
	for i in segments+1:
		var a:=i*TAU/segments
		var axis:=rot*Vector3(cos(a),sin(a),0.)
		for j in n:
			var b:=j*TAU/n
			var out:=axis*cos(b)+rot.z*sin(b)
			_put(at+axis*r+out*thick,out,c)
		if i>0:
			_bridge(k+(i-1)*n,k+i*n,n)

func face_frame(at:Vector3,w:float,h:float,d:float,border:float,c:Color,rot:=Basis.IDENTITY) -> void:
	for s in [-1.,1.]:
		box(at+rot.x*(w-border)*.5*s,Vector3(border,h,d),c,rot)
		box(at+rot.y*(h-border)*.5*s,Vector3(w-2.*border,border,d),c,rot)

func marks(at:Vector3,w:float,h:float,count:int,c:Color,rot:=Basis.IDENTITY) -> void:
	for i in count:
		var length:=w*(.57+.39*absf(sin(i*3.2+1.)))
		var y:=(.5-(i+.5)/count)*h
		box(at+rot*Vector3((length-w)*.5,y,0.),Vector3(length,h/count*.17,.0002),c,rot)

## Непрерывная тонкая прядь. Скользящий базис не даёт шву перескочить
## на обратную сторону на стыках. К обоим концам толщина уменьшается.
func fiber(path:Array,width:float,tone:Color,segments:=6) -> void:
	var transverse:=Vector3.BACK
	for i in path.size():
		var axis:Vector3=(path[mini(path.size()-1,i+1)]-path[maxi(0,i-1)]).normalized()
		if absf(axis.dot(transverse))>.995:
			transverse=Vector3.UP if absf(axis.y)<.9 else Vector3.RIGHT
		var orth:=axis.cross(transverse).normalized()
		transverse=orth.cross(axis)
		var k:=verts.size()
		var t:=float(i)/(path.size()-1)
		var radius:=width*(.28+.72*sin(PI*t))
		for j in segments:
			var angle:=j*TAU/segments
			var n:=transverse*cos(angle)+orth*sin(angle)
			_put(path[i]+n*radius,n,tone)
		if i>0:_bridge(k-segments,k,segments)
