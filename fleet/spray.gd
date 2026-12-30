extends MeshInstance3D
## Серия тонких белых и синих пластин из-под резцов в дополнение к крупным
## физическим осколкам поля. Одна общая сетка, локальные фазы одного удара.
const EFFECT=preload("res://fleet/spray.gdshader")
static var pattern:ArrayMesh
var state:=Vector4.ZERO

func _ready():
	if not pattern:pattern=_chips()
	mesh=pattern
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb=AABB(Vector3(-3.2,-4.,-.5),Vector3(6.4,8.,4.7))
	top_level=true
	hide()

func trigger(at:Vector3,direction:Vector3,amount:float,vertical:bool,delay:float):
	if amount<=.00001:return
	var z:=direction.slide(Vector3.UP).normalized()
	if z.is_zero_approx():z=Vector3.RIGHT
	global_transform=Transform3D(Basis(Vector3.UP.cross(z),Vector3.UP,z),at)
	state=Vector4(.0,clampf(log(1.+amount)*.118,.16,1.),float(vertical),delay)
	set_instance_shader_parameter(&"burst",state)
	show()

func tick(dt:float):
	if not visible:return
	state.x+=dt
	if state.x>state.w+.992:
		hide()
		return
	set_instance_shader_parameter(&"burst",state)

static func _chips()->ArrayMesh:
	var draw:=SurfaceTool.new()
	draw.begin(Mesh.PRIMITIVE_TRIANGLES)
	var random:=RandomNumberGenerator.new()
	random.seed=553011
	for i in 117:
		draw.set_uv(Vector2(random.randf(),random.randf()))
		draw.set_uv2(Vector2(random.randf(),random.randf()))
		var length:=random.randf_range(.046,.146)*(.51 if i%3==0 else 1.)
		var shape:=Vector3(length*random.randf_range(.22,.74),length,length*.29)
		var a:=Vector3(-.44,-.15,-.13)*shape
		var b:=Vector3(.32,-.53,.1)*shape
		var c:=Vector3(.47,.35,.32)*shape
		var d:=Vector3(-.16,.5,.0)*shape
		var peak:=Vector3(-.021,-.08,.7)*shape
		for side in [[a,b,peak],[b,c,peak],[c,d,peak],[d,a,peak]]:
			draw.set_color(Color(random.randf_range(.08,1.),.0,.0,1.))
			for v:Vector3 in side:draw.add_vertex(v)
	var paint:=ShaderMaterial.new()
	paint.shader=EFFECT
	draw.set_material(paint)
	return draw.commit()
