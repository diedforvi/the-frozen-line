extends "res://station/builder.gd"
## Все позиции двора локальны относительно центра своего вагона.
## В геометрии нет ссылок на сохранение. Одна смена может менять сразу
## позы жителей, расположение утвари и доступные для осмотра предметы.
const Modules=preload("res://station/stops/modules.gd")
var rounds:={}
var later:={}
var titles:={}
var roofs: Array[AABB]=[]

func build()->void:
	pass

func animate(t:float,s:Dictionary)->void:
	pass

func point(id:String,label:String,p:Vector3,size:Vector3)->StaticBody3D:
	var target:=use(shell,id,p,size)
	target.set_meta("action","halt")
	titles[id]=label
	return target

func crew(id:String,route:Array,return_route:Array=[])->void:
	rounds[id]=route
	if not return_route.is_empty():later[id]=return_route

func shelter(center:Vector3,size:Vector3)->void:
	roofs.append(AABB(center-size*.5,size))

func covered(p:Vector3)->bool:
	for roof in roofs:
		if roof.has_point(p):return true
	return false

func trail(path:Array,width:float=1.6)->void:
	var distance:=.0
	for k in range(1,path.size()):
		var a:Vector3=path[k-1]
		var b:Vector3=path[k]
		var dx:=(b-a).normalized()
		var lateral:=dx.cross(Vector3.UP)
		var rot:=Basis(Vector3.UP,atan2(-dx.x,-dx.z))
		var span:=a.distance_to(b)
		var count:=maxi(1,ceili(span/.226))
		for i in count:
			var p:=a.lerp(b,(i+.5)/count)
			wood.box(p+Vector3.UP*.009,Vector3(width+rng.randf_range(-.04,.04),.064,span/count-.009),
				BEAM.lerp(GREY,rng.randf_range(.15,.55)),rot)
			if distance>=.55:
				distance-=.55
				for signum in [-1,1]:
					g.drum(p+Vector3.UP*.041+lateral*signum*width*.4,.014,.006,IRON,5)
			distance+=span/count

# В снимок попадает только неизменная застройка и адреса деталей.
# Одна копия геометрии на станцию, независимо от количества сеансов.
func mount(parent:Node3D,key:String,make_model:=false)->void:
	if not make_model and (Kit.library.has(key) or not Modules.drawing and Kit.ready(key)):
		shell=Kit.library[key].instantiate()
		Modules.clothes(shell)
		var list:=[]
		Kit._flatten(shell,list)
		var links:Dictionary=shell.get_meta("parts")
		for field in links:
			var value=Kit._refs(links[field],list)
			if get(field) is Array:get(field).assign(value)
			else:set(field,value)
		parent.add_child(shell)
		return
	start(parent,key)
	build()
	finish()
	if Kit.bake:return
	if make_model:Modules.prepare(parent,self)
	var keys:=[]
	for prop in get_property_list():
		if not prop.usage & PROPERTY_USAGE_SCRIPT_VARIABLE:continue
		if prop.name in ["g","wood","light","glass","rng","shell"]:continue
		var data=get(prop.name)
		if data is Object and not data is Node:continue
		keys.append(String(prop.name))
	Kit.record(key,shell,self,keys)
