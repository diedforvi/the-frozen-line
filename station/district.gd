extends Node3D
## Вся станция живёт в секции первого вагона. Мировой ноль района
## совмещён с центром вагона, а не с центром 60-метровой секции.
const Building=preload("res://station/building.gd")
const Course=preload("res://station/course.gd")
const G=preload("res://world/geometry.gd")
const Places=preload("res://landmarks/restoration.gd")
const Plan=Course.Plan
var mementos=preload("res://station/mementos.gd").new()
var yard=preload("res://station/paths.gd").new()
var works=Node3D.new()
var machine=preload("res://station/rooms.gd").new()
var rooms=preload("res://station/rooms.gd").new()
var depot=preload("res://landmarks/iney.gd").new()
var site
var course
var hall=Building.new()
var shop=Building.new()
var state:Dictionary
var run
var start_delay:=0.
const Shift=preload("res://station/motion.gd")
var residents:={}
var night:=-1.
var prev:=-1
var indoor:=false

func install(local) -> void:
	course=local
	state=course.state
	run=course.run
	hall.install(self,false,state)
	add_child(works)
	works.transform=Plan.SHOP
	works.name="Мастерская во дворе"
	shop.install(works,true,state)
	machine.install(works,course,true)
	rooms.install(self,course)
	add_child(mementos)
	mementos.sync(run.d.personal,works)
	add_child(depot)
	depot.install(course)
	yard.install(self,course)
	Places.refresh(get_parent(),0,run.d.restored)
	site=get_parent().get_node("Восстановление")
	site.set_process(false)
	for id in ["vera","timur"]:
		var shift=Shift.new()
		shift.install(self if id=="vera" else works,course,id,hall)
		residents[id]=shift
	if residents.vera.through:
		hall.slide=1.
		hall.adjust(0.,Vector3.ZERO,0.,state.grid,run.d.clock,true)

func is_inside(p:Vector3) -> bool:
	return hall.inside(p) or shop.inside(Plan.local(p))

func interact(key:String) -> bool:
	if key in ["clock","rear"]:
		hall.toggle(run,key=="rear")
		return false
	if key=="workshop":
		shop.toggle(run)
		return false
	if residents.has(key):residents[key].face(run.d.player)
	course.open(key)
	return not course.card.is_empty()

func tick(dt:float,p:Vector3,day:float) -> void:
	indoor=is_inside(p)
	if p.z< -126. or absf(p.x)>48.:return
	var dark:=1.-smoothstep(.08,.72,day)
	mementos.sync(run.d.personal,works)
	if site.active!=course.fixed():Places.refresh(get_parent(),0,run.d.restored)
	if site.active:site._process(dt)
	depot.tick(dt,day)
	yard.tick(dt,dark)
	rooms.tick(dt,course,dark)
	machine.tick(dt,course,dark)
	residents.vera.tick(dt,p)
	residents.timur.tick(dt,Plan.local(p))
	hall.adjust(dt,p,dark,state.grid,run.d.clock,residents.vera.through)
	mementos.face_window(hall.shutter)
	shop.adjust(dt,Plan.local(p),dark,course.fixed(),run.d.clock,false)

func restore_clearance(player:CharacterBody3D,camp:Node3D=null) -> void:
	# Старые сохранения могли стоять прямо на месте новой стены.
	# Проверяем только пересечение со станцией, пол и настил пропускаем.
	var p:=player.position
	if p.z< -46. or p.z>30. or p.y>5.:return
	var test:=PhysicsShapeQueryParameters3D.new()
	var shape:=CapsuleShape3D.new()
	shape.radius=.32
	shape.height=1.77
	test.shape=shape
	test.collision_mask=1
	test.transform=Transform3D(Basis.IDENTITY,p+Vector3.UP*1.014)
	var space:=get_world_3d().direct_space_state
	var blocked:=false
	for hit in space.intersect_shape(test):
		if is_ancestor_of(hit.collider) or (camp and camp.is_ancestor_of(hit.collider)):blocked=true
	if not blocked:return
	for i in range(1,11):
		for step in 16:
			var candidate:=p+Vector3.LEFT.rotated(Vector3.UP,step*PI/8.)*i*.43
			if candidate.x>26. or candidate.x<11.:continue
			candidate.y=.075
			test.transform=Transform3D(Basis.IDENTITY,candidate+Vector3.UP*.94)
			if space.intersect_shape(test,1).is_empty():
				player.warp(candidate,player.yaw,player.pitch)
				run.d.player=candidate
				run.notify("Ближайшая свободная площадка у станции")
				return

