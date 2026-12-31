extends RefCounted
## Сохраняет прежнюю площадь салазок у земли. Выше настила можно
## прицелиться через зазор над ящиком и рядом с узкой трубой. Дочерние
## формы принадлежат одному телу, поэтому все части вызывают тот же E.
const Frame=preload("res://works/foundry/frame.gd")
const Heater=preload("res://works/foundry/heater.gd")
const Intake=preload("res://works/foundry/intake.gd")
const Extra=preload("res://works/modules.gd")
var version:=Vector2i(-1,-1)
var owner_id:=0
var used:=0

func _box(body:StaticBody3D,start:Vector3,end:Vector3):
	var part:CollisionShape3D
	if used<body.get_child_count():
		part=body.get_child(used)
	else:
		part=CollisionShape3D.new()
		part.shape=BoxShape3D.new()
		body.add_child(part)
	part.position=(start+end)*.5
	part.shape.size=end-start
	part.disabled=false
	used+=1

func follow(body:StaticBody3D,mechanism,kit:Vector4i,crystal:bool,chain:int):
	var stamp:=Vector2i(mechanism.revision,chain)
	if stamp==version and owner_id==body.get_instance_id(): return
	owner_id=body.get_instance_id()
	version=stamp
	used=0
	body.position=Vector3.ZERO
	_box(body,Vector3(-1.2,.0,-.98),Vector3(1.2,.299,.98))
	# Небольшой допуск над открытым баком сохраняет приём груза при
	# привычном наведении между котлом и ящиком на высоте 1,35 м.
	var stove:float=[1.404,1.428,1.782,1.932,1.975,2.064,2.108][kit.x]
	if kit.x==0:
		_box(body,Vector3(-1.076,.27,-.699),Vector3(.087,stove,.351))
	else:
		_box(body,Vector3(-1.122,.27,-.941),Vector3(.031,.884,.327))
		_box(body,Vector3(-1.148,.857,-.819),Vector3(.036,stove,.316))
		var radius:=.116+.011*kit.x
		var reach:=Vector3(radius,.0,radius)
		_box(body,Heater.DUCT-reach+Vector3.UP*.624,Heater.DUCT+reach+Vector3.UP*Heater.TOPS[kit.x])
	if kit.y==0:
		_box(body,Vector3(.247,.268,-.434),Vector3(1.139,1.144,.513))
		_box(body,Vector3(-.05,.268,-.749),Vector3(.382,.912,-.311))
	else:
		_box(body,Vector3(.048,.268,-.622),Vector3(1.116,Intake.LIPS[kit.y],.036))
		_box(body,Vector3(.048,.268,.033),Vector3(1.116,Intake.LIPS[kit.y]+.064+.019*kit.y,.424))
	var height:float=[.65,1.01,1.184,1.256,1.541,1.719,1.839][kit.y]
	_box(body,Vector3(.137,.268,.403),Vector3(.929,height,.936))
	if kit.z>0:
		var half:=.181+.106*(kit.z-1)
		_box(body,Vector3(.551-half,.268,-.942),Vector3(.551+half,.799,-.742))
	if crystal: _box(body,Vector3(.949,.268,-.872),Vector3(1.184,1.275,-.627))
	if kit.w>0:
		_box(body,Vector3(-1.18,.268,.393),Vector3(-.058,1.528,.948))
		_box(body,Vector3(-1.188,.926,-.009),Vector3(-1.067,1.681,.742))
	var grade:int=mechanism.grade
	var sign_box:=Frame.board(grade)
	for sx in [-.584,.988]:
		_box(body,Vector3(sx-.056,.271,.584),Vector3(sx+.056,sign_box.position.y,.701))
	var left:=sign_box.position-Vector3(.03,.032,.03)
	var right:=sign_box.end+Vector3(.03,.072,.03)
	if grade==0: left.x=-.822
	if grade==1: right.x=1.179
	_box(body,left,right)
	if grade>=2:
		for side in [-1.,1.]:
			var top:=sign_box.get_center()+Vector3(side*.67,sign_box.size.y*.5,-.059)
			_box(body,top-Vector3(.064,.0,.064),top+Vector3(.064,.236,.064))
	if chain>0:
		_box(body,Vector3(-.68,2.647,.206),Vector3(1.075,2.755,.789))
		for i in chain:
			var p:=Extra.vessel(chain,i)
			_box(body,p-Vector3(.296,.0,.319),p+Vector3(.296,.991,.328))
	for i in range(used,body.get_child_count()):
		body.get_child(i).disabled=true
