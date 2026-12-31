extends Node3D
## Геометрия игровой модели остаётся в мировом масштабе. Запястье
## задаёт начало рукава, а положение локтя определяет его наклон.
const Shell=preload("res://hands/outfit.gd")
const Cloth=preload("res://station/tailor.gd")
const Glove=preload("res://hands/baked/glove.res")
const Sleeve=preload("res://hands/baked/sleeve.res")
const Shovel=preload("res://hands/baked/body0.res")
const Grain=preload("res://hands/baked/grain.res")
const Weave=preload("res://hands/baked/weave.res")
const Worn=preload("res://hands/baked/wear.res")
const Coat=preload("res://hands/finish.gdshader")
const PERSON=Color("#234056")
var gloves:Array[MeshInstance3D]=[]
var sleeves:Array[MeshInstance3D]=[]
var toy:MeshInstance3D
var thigh:MeshInstance3D
var coat:=ShaderMaterial.new()
var prop:=ShaderMaterial.new()

func _model(source:Mesh,mat:ShaderMaterial) -> MeshInstance3D:
	var obj:=MeshInstance3D.new()
	obj.mesh=source
	obj.material_override=mat
	add_child(obj)
	return obj

func _ready() -> void:
	for mat in [coat,prop]:
		mat.shader=Coat
		mat.set_shader_parameter("hide_tex",Grain)
		mat.set_shader_parameter("weave_tex",Weave)
		mat.set_shader_parameter("wear_tex",Worn)
		mat.set_shader_parameter("edge_band",Vector2(.175,.356))
		mat.set_shader_parameter("daylight",.63)
		mat.set_shader_parameter("indoors",.82)
		mat.set_shader_parameter("snow",.275)
		mat.set_shader_parameter("sunlight",Vector3(-.44,.63,.637).normalized())
	for k in 2:
		gloves.append(_model(Glove,coat))
		sleeves.append(_model(Sleeve,coat))
	toy=_model(Shovel,prop)
	var fabric:=Cloth.new()
	fabric.loft([[-.62,.08,.105,-.225],[-.39,.103,.119,-.154],[-.251,.109,.131,-.109],
		[-.198,.113,.137,-.094],[-.113,.124,.129,-.018],[-.025,.122,.125,.021],
		[.061,.12,.143,.06],[.173,.118,.141,.116],[.34,.154,.181,.22],[.451,.158,.185,.266],[.608,.175,.209,.293]],PERSON,25,.004,.825)
	fabric.loft([[-.17,.124,.135,-.065],[-.136,.129,.135,-.031],[-.13,.124,.126,-.031]],Color("#517084"),23,.002,.82)
	fabric.box(Vector3(.015,.002,-.116),Vector3(.158,.129,.021),Color("#324352"),Basis(Vector3.RIGHT,.32))
	for side:float in [-1,1]:
		fabric.cord([Vector3(side*.112,-.35,-.137),Vector3(.12*side,-.17,-.048),
			Vector3(.127*side,.0,.035),Vector3(.138*side,.149,.106)],.0032,Color("#62717a"))
	for s:float in [-1,1]:
		var start:=Vector3(.119,-.095,-.071*s-.049)
		var thread:=Color("#628190")
		for i in 12:
			var p:=start.lerp(Vector3(.129,.162,.126-.079*s),float(i)/12.)
			fabric.rod(p,p+Vector3(.0,.011,.008),.0014,thread)
	thigh=fabric.build(self)
	thigh.position=Vector3(.189,-.637,1.116)
	thigh.visible=false

## Общая яркость тёплого света в вагоне и доля изморози на совке, обе 0…1.
func light(level:float,damp:float) -> void:
	for mat in [coat,prop]:
		mat.set_shader_parameter("ambient_energy",Vector3(.24,.372,.61).lerp(Vector3(.51,.43,.374),level))
		mat.set_shader_parameter("direct_energy",Vector3(.42,.619,.85).lerp(Vector3(1.11,.79,.43),level))
		mat.set_shader_parameter("car_light",level)
	prop.set_shader_parameter("coverage",damp)
	prop.set_shader_parameter("grip_enabled",1. if gloves[1].visible and toy.position.distance_to(gloves[1].position)<.079 else .0)

## В раскрытой перчатке проход между подушечкой большого пальца и остальными
## направлен под углом к оси предплечья. Последний участок кисть проходит
## вдоль этого просвета. Уход после отпускания проходит тем же путём обратно.
static func enter(i:int,center:Vector3,handle:Vector3,wrist:Vector3,from:Vector3,apart:float)->Vector3:
	var y:=handle.normalized()
	var x:=wrist.slide(y).normalized()
	var z:=x.cross(y)*(1. if i==1 else -1.)
	var delta:Vector3=(from-center)*apart
	var d:=delta.slide(y).length()
	if d<.00001:return center+delta
	var tangent:Vector3=x*.921-z*.389
	var arc:=tangent.signed_angle_to(delta.slide(y),y)
	return center+tangent.rotated(y,arc*smoothstep(.115,.288,d))*d+y*delta.dot(y)

## Показать или убрать только руку с индексом 0 (левая) или 1 (правая).
func enabled(i:int,on:bool) -> void:
	gloves[i].visible=on
	sleeves[i].visible=on

## Все аргументы в локальном пространстве Forearms. point в центре хвата,
## handle вдоль черенка, wrist задаёт направление запястья, elbow — цель рукава.
func hold(i:int,point:Vector3,handle:Vector3,wrist:Vector3,elbow:Vector3,radius:=.0164,open:=.0,effort:=.45) -> void:
	var y:=handle.normalized()
	var x:=wrist.slide(y).normalized()
	var z:=x.cross(y)*(1. if i==1 else -1.)
	var grip:=Basis(x,y,z)
	gloves[i].transform=Transform3D(grip,point)
	Shell.fit(gloves[i],radius,open,effort)
	var origin:=gloves[i].transform*Shell.WRIST
	# Резинка остаётся на запястье даже при вытянутой руке. Если локоть
	# заходит за рукоять, развести предплечье и рукоять до поворота манжеты.
	var radial:Vector3=grip*Vector3(Shell.WRIST.x,.0,Shell.WRIST.z).normalized()
	var along:=(elbow-origin).normalized()
	var limit:=.23
	if along.dot(radial)<limit:
		var rest:=along.slide(radial)
		if rest.length_squared()<.0001:rest=-grip.y
		along=rest.normalized()*sqrt(1.-limit*limit)+radial*limit
	var top:=Vector3(.0,1.,.53).slide(along)
	if top.length_squared()<.0001:top=grip.x.slide(along)
	top=top.normalized()
	var jacket:=Basis(along.cross(top)*.84,along,top*.84)
	jacket.y*=clampf(origin.distance_to(elbow)/.392,.84,1.08)
	sleeves[i].transform=Transform3D(jacket,origin)

## Захват поперечной ручки перед собой, compression от 0 до 1.
func cross_handle(i:int,point:Vector3,compression:float=.0,radius:=.023,open:=.0) -> void:
	var s:=1. if i==1 else -1.
	var elbow:=Vector3(.262*s,-.293+.023*compression,.936-.032*compression)
	var near:=smoothstep(.519,.914,point.z)
	elbow+=Vector3(.294*s,-.339,.431)*near
	if i==1:
		if radius>.0229:elbow.x-=.132
		elbow.y-=.164*smoothstep(-.315,-.208,point.y)
		elbow.y=minf(elbow.y,point.y-.19)
	hold(i,point,Vector3.LEFT*s,Vector3(.0,-.077+compression*.14,.96),elbow,radius,open,.52+compression*.47)

## Лопатка в правой руке. Ось черенка +Y, наклейка смотрит в +Z.
## drop смещает хват вдоль черенка в метрах, twist вращает кисть в радианах.
## wipe от 0 до 1 приподнимает локоть для движения вдоль ноги.
func grasp(at:Vector3,attitude:Basis,drop:=.0,twist:=.0,wipe:=.0) -> void:
	toy.transform=Transform3D(attitude,at)
	var rad:=attitude*Vector3(cos(twist),.0,sin(twist))
	hold(1,at+attitude*Vector3.UP*drop,attitude.y,rad,Vector3(.497,-.412,1.25).lerp(Vector3(.586,.075,1.553),wipe),.0164,.0,.54+wipe*.18)
