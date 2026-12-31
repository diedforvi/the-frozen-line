extends Node3D
## Движение частиц задано фазой проезда. Вычисления координат выполняются на ГП.
const L=preload("res://train/layout.gd")
const FLAKES=preload("res://world/journey/flakes.gdshader")
const BEAM=preload("res://world/journey/beam.gdshader")
const LAYERS:=[
	[1260,3250,5430], # свободный снег
	[420,1060,1740],  # снежная пыль от тележек и отвала
	[48,113,177],     # низкая позёмка
	[19,31,42],       # след горячего воздуха над радиатором
	[108,246,438]     # блёстки в столбах света
]
var _layers:Array[MultiMeshInstance3D]=[]
var _materials:Array[ShaderMaterial]=[]
var _cones:Array[ShaderMaterial]=[]
var _on:=true

func prepare(suspended:Node3D)->void:
	if DisplayServer.get_name()=="headless":return
	for i in LAYERS.size():
		var mat:=ShaderMaterial.new()
		mat.shader=FLAKES
		mat.set_shader_parameter(&"style",i)
		mat.render_priority=5 if i<2 or i==4 else 3
		_materials.append(mat)
		var quad:=QuadMesh.new()
		quad.material=mat
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.use_custom_data=true
		mm.mesh=quad
		mm.instance_count=LAYERS[i][2]
		mm.custom_aabb=AABB(Vector3(-9.,-2.,-24.),Vector3(20.,13.,67.))
		var rng:=RandomNumberGenerator.new()
		rng.seed=502601+1031*i
		for k in mm.instance_count:
			mm.set_instance_transform(k,Transform3D.IDENTITY)
			mm.set_instance_custom_data(k,Color(rng.randf(),rng.randf(),rng.randf(),rng.randf()))
		var cloud:=MultiMeshInstance3D.new()
		cloud.name=["Снегопад","Веер кристаллов","Снежная пыль","Тёплый воздух","Снег в лучах"][i]
		cloud.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cloud.multimesh=mm
		add_child(cloud)
		_layers.append(cloud)
	for k in L.HEADLIGHTS.size():
		var mat:=ShaderMaterial.new()
		mat.shader=BEAM
		mat.render_priority=2
		mat.set_shader_parameter(&"projector",k==0)
		var shape:=QuadMesh.new()
		shape.material=mat
		var cone:=MeshInstance3D.new()
		cone.name="Столб света %d"%k
		cone.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cone.extra_cull_margin=16.
		cone.mesh=shape
		cone.position=L.HEADLIGHTS[k]+Vector3.FORWARD*.061
		cone.rotation_degrees=Vector3(-15. if k==0 else -22.,-signf(cone.position.x)*4.5,0.)
		suspended.add_child(cone)
		_cones.append(mat)

func configure(quality:int,snow:bool)->void:
	_on=snow
	for i in _layers.size():
		_layers[i].visible=snow or i==3
		_layers[i].multimesh.visible_instance_count=LAYERS[i][quality]
	for mat in _cones:
		mat.set_shader_parameter(&"density",1. if snow else .36)

func update_position(phase:float)->void:
	for i in _materials.size():
		if _on or i==3:_materials[i].set_shader_parameter(&"phase",phase)

## На реальном пути монтажная рама движется вместе с локомотивом.
## Объёмный снег уже есть в воздухе. Фонарь и радиатор работают на месте.
func departure(seconds:float,metres:float,light:float):
	if _materials.is_empty():return
	_layers[0].visible=false
	var strength:=smoothstep(.15,4.3,seconds)
	for k in [1,2]:
		_materials[k].set_shader_parameter(&"phase",metres/176.)
		_materials[k].set_shader_parameter(&"run_factor",strength)
	for k in [3,4]:_materials[k].set_shader_parameter(&"phase",seconds/24.)
	for cone in _cones:cone.set_shader_parameter(&"density",(1.-light*.85)*(1. if _on else .43))
