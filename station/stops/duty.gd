extends RefCounted
## Отрезок пути и фаза шага принадлежат сохранению. Координаты
## восстанавливаются по точкам двора, в том числе после правки планировки.
const Person=preload("res://station/stops/person.gd")
const WALK:=1.15
var person:=Person.new()
var a:Dictionary
var path:Array
var close:=false
var moving:=false
var next_pose:=-1.
var job:=""

func install(parent:Node3D,id:String,points:Array,s:Dictionary)->void:
	parent.add_child(person)
	person.setup(id)
	person.name=id
	begin(id,points,s)

func begin(id:String,points:Array,s:Dictionary)->void:
	path=points
	if not s.crew.has(id) or s.crew[id].leg>=path.size():
		s.crew[id]={"leg":0,"wait":float(path[0][3]),"yaw":float(path[0][1]),"distance":.0,"stride":.0}
	a=s.crew[id]
	var start:Vector3=path[a.leg][0]
	var end:Vector3=path[(a.leg+1)%path.size()][0]
	person.position=start.move_toward(end,a.distance)
	person.rotation.y=a.yaw
	job=path[a.leg][2]
	next_pose=-1.

func _walk(dt:float,p:Vector3)->void:
	var leg:int=(a.leg+1)%path.size()
	var dest:Vector3=path[leg][0]
	var diff:=dest-person.position
	var left:=diff.length()
	if left>.001:
		var yaw:=atan2(-diff.x,-diff.z)
		a.yaw=rotate_toward(a.yaw,yaw,4.7*dt)
		if absf(angle_difference(a.yaw,yaw))>.66:return
		var distance:=minf(dt*WALK,left)
		var step:=person.position+diff.normalized()*distance
		var before:=Vector2(p.x-person.position.x,p.z-person.position.z).length_squared()
		var after:=Vector2(p.x-step.x,p.z-step.z).length_squared()
		if after<.43 and after<before and absf(p.y-step.y)<1.76:return
		a.distance+=distance
		a.stride=fposmod(a.stride+TAU*distance/1.22,TAU)
		person.position=step
		moving=true
		if left-distance>.001:return
	a.distance=.0
	a.leg=leg
	a.wait=float(path[leg][3])
	person.position=dest

func tick(dt:float,p:Vector3,eye:Vector3,t:float,instant:bool=false)->void:
	var d2:=person.position.distance_squared_to(p)
	person.visible=d2<53.*53.
	if not person.visible:
		next_pose=-1.
		return
	moving=false
	close=d2<(6.8 if close else 4.4)
	if dt>.0:
		if a.wait<=.0 and path.size()>1:_walk(dt,p)
		else:
			if path.size()>1:a.wait=maxf(.0,a.wait-dt)
			a.yaw=rotate_toward(a.yaw,path[a.leg][1],dt*4.2)
	job="walk" if moving else path[a.leg][2]
	# A base-pose LOD may skip this frame. Retire presentation offsets
	# immediately when native movement, attention or work takes over.
	if person.decor_active and (moving or a.distance>.001 or close or job not in ["watch","idle"]):person.clear_decor_pose()
	person.rotation.y=a.yaw
	if instant or t>=next_pose:
		var stride_speed:=1. if moving or a.distance>.001 else .0
		person.pose(t,job,a.stride,stride_speed,eye,close and not moving)
		next_pose=t+(.0 if d2<64. else (.052 if d2<361. else .161))

func face(p:Vector3,eye:Vector3,t:float,restore:=false)->void:
	var offset:=p-person.position
	if job!="sit" and not restore:
		a.yaw=atan2(-offset.x,-offset.z)
		person.rotation.y=a.yaw
	person.pose(t,"sit" if job=="sit" else "talk",a.stride,.0,eye,true)
	next_pose=-1.
