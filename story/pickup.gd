extends "res://story/switchboard/performer.gd"
## Та же Вера, что дежурит на посту. Игрок сохраняет контроль.
## На руке короткий подхват бумаги, в вагоне — второй конец в щели.
## Освобождение отмечает только Route.mine или реальный проход к ручке.
const Prop=preload("res://story/clues.gd")
const Finger=preload("res://station/grasp.gd")
const U=Vector3.UP
const R=Vector3.RIGHT
const Z=Vector3.BACK
const START=Vector3(2.563,.0,6.791)
const YAW=.602
const EDGE=Vector3(-.1165,-.137,.0)
const BASIS=Basis(U,PI*.5)
const LAST:=2.03
var piece:Node3D
var miss:=.0
var slip:=Transform3D.IDENTITY
var open:=1.
var held:=false
var link_layer:int

func join_clerk(body:Resident)->void:
	var note:=Prop.new()
	add_child(note)
	note.make_strip()
	piece=note.end
	piece.reparent(self,false)
	note.free()
	body.reparent(self,false)
	body.transform=Transform3D.IDENTITY
	link_layer=body.contact.collision_layer
	bind_body(body)

func _take(point:Transform3D,gap:float)->void:
	var glove:=person.fists[1]
	var wrist:=point*Finger.SLIP_WRIST
	var limb:Array=person.arm[1]
	var arm:Node3D=limb[0]
	var elbow:Node3D=limb[1]
	var hand:Node3D=limb[2]
	var fold:=_joint(arm,elbow,hand,wrist,Vector3(.66,-.81,.32))
	_align(arm,elbow,fold)
	var extension:=wrist-elbow.global_position
	var stretch:=clampf(extension.length()/(person.length*hand.position.length()),.94,1.128)
	_align(elbow,hand,wrist,stretch)
	hand.global_basis=global_basis*person.length
	miss=hand.global_position.distance_to(wrist)
	glove.mesh=Finger.slip(person.glove)
	glove.global_transform=point
	glove.set_blend_shape_value(0,gap)
	glove.visible=true
	person.resting[1].visible=false
	slip=point
	open=gap

func catch_edge(t:float,age:float,target:Vector3)->void:
	var wind:=smoothstep(.0,.323,t)
	var near:=smoothstep(.274,.394,t)
	var retrieve:=smoothstep(.411,1.152,t)
	var tuck:=smoothstep(1.34,1.856,t)
	var phase:=smoothstep(.0,.245,t)*(1.-retrieve)
	var ease:=smoothstep(1.852,LAST,t)
	var at:=Vector3(2.258,1.774,6.237)
	var pose:=BASIS*Basis(R,-.094)*Basis(Z,-.191)
	var pick:=at+pose*EDGE
	var hand:=pick+Vector3(.13,-.127,.074)*(1.-phase)
	hand=hand.lerp(Vector3(2.619,1.395,6.332),retrieve)
	hand=hand.lerp(Vector3(2.421,1.286,6.497),tuck)
	hand+=Vector3(.119,-.237,.048)*ease
	var rot:=pose*Basis(U,-.696*retrieve)*Basis(Z,.349*retrieve-.334*tuck)
	var qs:=Prop.RIBBON+Basis(Vector3.UP,PI*.5)*Basis(Z,-.146)*Vector3(.0,-.073,.089)
	var q:=qs.lerp(at,wind)+Vector3(-.012,.12,.038)*sin(wind*PI)
	var angle:=BASIS*Basis(Z,-.15)*Basis(R,-.177+sin(wind*PI)*.57)
	var state:=Transform3D(angle.slerp(pose,wind),q)
	held=t>=.323
	if held:state=Transform3D(rot,hand-rot*EDGE)
	var focus:=Vector3(1.78,1.894,5.905).lerp(hand,wind).lerp(target,smoothstep(.87,1.381,t)*(1.-tuck))
	if t<.0:focus=focus.lerp(target,.68*smoothstep(-.1,.98,sin(age*1.6)))
	play(age,START,YAW-.09*retrieve,focus,Vector3(-.089-.113*phase,.071-.081*retrieve,.024+.042*phase),.0)
	if t>=.0:speak("v21",t-.17)
	person.contact.collision_layer=0 if t>=.0 else link_layer
	piece.visible=t>=.0 and t<1.853
	if piece.visible:piece.global_transform=state
	var ready:=Transform3D(rot,hand)
	if not held:ready.origin.x+=.006*sin(age*4.76)*(1.-phase)
	_take(ready,maxf(1.-near,ease))
	reach(0,Vector3(2.232,.979,6.708).lerp(Vector3(2.311,1.161,6.513),retrieve),Vector3(-.682,-.39,.175))

func restore_body()->void:
	var body:=person
	for k in joints.size():joints[k].transform=rest[k]
	for i in 2:body.relax(i)
	body.stage_pose=false
	body.contact.collision_layer=link_layer
	body.reparent(get_parent())
	queue_free()
