extends Node3D
## Видоискатель и глубина резкости читают цвет и глубину только своего
## SubViewport. Падающий снег привязан к времени показа, а не к TIME.
const NEGATIVE=preload("res://story/crossing/negative.gdshader")
const FLAKE=preload("res://story/crossing/flake.gdshader")
const CONTACT=preload("res://story/crossing/contact.gdshader")
const G=preload("res://world/geometry.gd")
var stock:=ShaderMaterial.new()
var ground:=ShaderMaterial.new()
var powder:=ShaderMaterial.new()
var near_snow:MultiMeshInstance3D
var wide_snow:MultiMeshInstance3D
var dark:Array[ShaderMaterial]=[]

func prepare():
	var sheet:=QuadMesh.new()
	sheet.size=Vector2(2.,2.)
	stock.shader=NEGATIVE
	stock.render_priority=-99
	sheet.material=stock
	var layer:=G.instance(self,sheet,Vector3.ZERO,false)
	layer.name="Оптика"
	layer.extra_cull_margin=1882.
	layer.ignore_occlusion_culling=true
	near_snow=_snow(ground,false)
	wide_snow=_snow(powder,true)

func _snow(mat:ShaderMaterial,broad:bool)->MultiMeshInstance3D:
	var mesh:=QuadMesh.new()
	var cloud:=MultiMesh.new()
	mat.shader=FLAKE
	mat.render_priority=3
	mat.set_shader_parameter("broad",1. if broad else .0)
	mesh.material=mat
	cloud.transform_format=MultiMesh.TRANSFORM_3D
	cloud.use_custom_data=true
	cloud.mesh=mesh
	cloud.instance_count=3044 if broad else 641
	var rng:=RandomNumberGenerator.new()
	rng.seed=1211344
	for i in cloud.instance_count:
		var extents:=Vector3(42.,66.,49.) if broad else Vector3(3.21,4.2,4.427)
		var center:=Vector3(.0,.0,-20.) if broad else Vector3(-.69,.0,-2.085)
		var p:=center+Vector3(rng.randf_range(-1.,1.),rng.randf(),rng.randf_range(-1.,1.))*extents
		cloud.set_instance_transform(i,Transform3D(Basis.IDENTITY,p))
		cloud.set_instance_custom_data(i,Color(rng.randf(),rng.randf(),rng.randf(),1.))
	var snow:=MultiMeshInstance3D.new()
	snow.multimesh=cloud
	snow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	snow.extra_cull_margin=61.
	add_child(snow)
	return snow

func shade(parent:Node,at:Vector3,size:Vector2,square:bool):
	var mat:=ShaderMaterial.new()
	mat.shader=CONTACT
	mat.render_priority=-8
	mat.set_shader_parameter("square",1. if square else .0)
	dark.append(mat)
	var plane:=PlaneMesh.new()
	plane.size=size
	plane.material=mat
	var shadow:=G.instance(parent,plane,at+Vector3.UP*.0014,false)
	shadow.name="Контакт"

func set_frame(shot:String,t:float,aim:float,iris:float,eye:float):
	var wide:=shot=="forest"
	wide_snow.visible=wide
	near_snow.visible=not wide
	ground.set_shader_parameter("t",t)
	ground.set_shader_parameter("finder",eye)
	powder.set_shader_parameter("t",t-12.6)
	stock.set_shader_parameter("focus",aim)
	stock.set_shader_parameter("aperture",iris if get_viewport().msaa_3d==Viewport.MSAA_DISABLED else 0.)
	stock.set_shader_parameter("finder",eye)
	dark[0].set_shader_parameter("weight",.67*smoothstep(.51,.946,t))
	dark[1].set_shader_parameter("weight",.81*smoothstep(2.27,2.66,t))
