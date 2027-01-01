extends Node3D
## Двор загружается с секцией ориентира. Ни один житель и ни одна
## физическая цель не остаются жить в маршруте после выгрузки.
const H=preload("res://core/halts.gd")
const Capsule=preload("res://core/doorway.gd")
const Modules=preload("res://station/stops/modules.gd")
const Tasks=preload("res://station/stops/tasks.gd")
const Duty=preload("res://station/stops/duty.gd")
const YardTalk=preload("res://station/stops/yard_talk.gd")
const YARDS=[preload("res://station/stops/chute.gd"),preload("res://station/stops/pine.gd"),
	preload("res://station/stops/alder.gd"),preload("res://station/stops/bridge.gd"),
	preload("res://station/stops/pit.gd"),preload("res://station/stops/north.gd"),
	preload("res://station/stops/mountain.gd"),preload("res://station/stops/lake.gd")]
var zone:=-1
var run
var state:Dictionary
var yard
var tasks:Tasks
var residents:={}
var conversation:=YardTalk.new()
var waiting:=[]
var ice_key:=""
var shadow:=-1.
var indoor:=false
const YardDecor=preload("res://addons/veronika_atmosphere/station_life/yard_dressing.gd")
var yard_decor:YardDecor
var decor_quiet:=true
var decor_motion:=true

func set_decor_context(quiet:bool,motion:bool)->void:
	decor_quiet=quiet
	decor_motion=motion
	if yard_decor:yard_decor.context(quiet or H.quiet(run.d) or conversation.index>=0,motion)

func install(local,n:int)->void:
	zone=n
	name="Двор · "+H.NAMES[zone]
	run=local.run
	tasks=Tasks.new(local,n)
	state=tasks.s
	yard=YARDS[n].new()
	if n==0:yard.contact.connect(run.sound.emit)
	Modules.finish(zone)
	yard.mount(self,Modules.key(zone))
	if YardDecor.allowed() and (YardDecor.Markup.FLOOR.has(zone) or YardDecor.Markup.PEOPLE.has(zone)):
		yard_decor=YardDecor.new()
		add_child(yard_decor)
		yard_decor.install(zone)
	waiting=yard.rounds.keys()
	if n<2:
		ice_key=["chute","foot_b"][n]
		var ice:StaticBody3D=yard.props[ice_key]
		ice.set_meta("yard_ice",true)
	_sync()

func _course(id:String)->Array:
	if state.returned and yard.later.has(id):return yard.later[id]
	return yard.rounds[id]

func _sync()->void:
	if ice_key!="":yard.props[ice_key].collision_layer=2 if next_mass()>.0 else 8
	yard.animate(state.time,state)

func is_inside(pos:Vector3)->bool:
	return yard!=null and yard.covered(pos-global_position+Vector3.UP*1.14)

func leaving(pos:Vector3)->void:
	if state.visited and not state.returned and (pos.x<7.5 or absf(pos.z-global_position.z)>35.):
		state.away=true

func here(pos:Vector3)->bool:
	if pos.x<10.9 or not yard:return false
	var dz:=pos.z-global_position.z
	if zone==0:return dz< -21. and dz> -31. and pos.x<21.
	return absf(dz)<=21.

func tick(dt:float,pos:Vector3,day:float,force:bool)->void:
	if not yard:return
	if yard_decor:
		yard_decor.context(decor_quiet or H.quiet(run.d) or conversation.index>=0,decor_motion)
		yard_decor.step(dt,pos,force)
	var p:=pos-global_position
	var eye:=pos+Vector3.UP*1.619
	indoor=is_inside(pos)
	if here(pos) and run.d.riding<0 and not H.quiet(run.d):
		state.visited=true
		if state.away and not state.done:
			# Человек вернулся без поручения. Смена ещё на местах,
			# но у жителей появился повод заговорить о чём-то другом.
			state.back=true
			state.away=false
		if state.done and state.away and not state.returned:
			state.returned=true
			state.away=false
			if zone==2:
				var a:Dictionary=run.d.chapter.line
				state.bus_first=a.done==0 and a.board.get("page",-1)<2
			for id in residents:
				if yard.later.has(id):
					state.crew.erase(id)
					residents[id].begin(id,_course(id),state)
			_sync()
	var dark:=1.-smoothstep(.08,.72,day)
	if absf(dark-shadow)>.012:
		yard.power(1.,dark)
		shadow=dark
	# В движении загружаем людей по одному, до попадания в кадр.
	# При загрузке прямо в доме вся смена нужна с первого кадра.
	if absf(p.z)>105.:return
	while not waiting.is_empty():
		var id:String=waiting.pop_front()
		var duty:=Duty.new()
		duty.install(self,id,_course(id),state)
		residents[id]=duty
		if yard_decor:yard_decor.resident(id,duty.person)
		if not force and absf(p.z)>42.:break
	if absf(p.z)>76.:
		for duty in residents.values():duty.person.visible=false
		return
	if zone==0 and yard.has_method("mail"):yard.mail(state.done and H.envelope(run.d)>0)
	if zone==2:yard.fax(run.d.chapter.line.done>=3)
	if dt>.0:
		state.time+=dt
		yard.animate(state.time,state)
	for id in residents:
		var duty:Duty=residents[id]
		if id=="zoya":duty.person.exchange_pencil(run.d.chapter.line.call_done or run.d.chapter.line.doors)
		duty.tick(dt,p,eye,state.time,force)

func next_mass()->float:
	if ice_key=="" or state.chips>=yard.chip_kg.size():return .0
	return yard.chip_kg[state.chips]

func chip(body:Node)->Dictionary:
	# У льда двора собственная геометрия, хранится число снятых целых
	# сколов. Нет перехода в поле вагона или повторной оплаты за тот же скол.
	var kg:=next_mass()
	if kg<=.0 or body!=yard.props[ice_key] or H.quiet(run.d):return {}
	if run.weight(run.d.bag)+kg>run.value("bag"):
		run.notify("Для целого скола освободите место в рюкзаке")
		return {}
	var kind:int=run.ice_kind(H.SPOTS[zone])
	run.d.bag[kind]+=kg
	run.charge(kind,kg,"player")
	tasks.chip()
	_sync()
	return {"amount":kg,"kind":kind}

func label(id:String,prefs,dist:float)->String:
	var e:String=prefs.label("interact")+"   "
	if id==ice_key and next_mass()>.0:
		if dist>run.range_of(run.d.tool):return "Подойдите ближе к наледи"
		if run.weight(run.d.bag)+next_mass()>run.value("bag"):return "Освободите место для целого скола"
		return prefs.label("primary")+"   Сколоть наледь   ·   "+e+"Осмотреть"
	if residents.has(id):return e+Tasks.Speech.STAFF[id][0]+"   ·   Поговорить"
	return e+yard.titles.get(id,"Осмотреть")

func interact(target:Node3D,eye:Vector3)->bool:
	if H.quiet(run.d) or not is_ancestor_of(target):return false
	conversation.silence()
	var key:String=target.get_meta("point","")
	if residents.has(key):residents[key].face(to_local(run.d.player),eye,state.time)
	tasks.open(key)
	return tasks.local.card.has("halt")

func reply(op:String,ticket:int)->bool:
	if not tasks.reply(op,ticket):return false
	_sync()
	return true

func restore_clearance(player:CharacterBody3D)->void:
	# В старом сохранении человек мог стоять внутри будущей кухни.
	# Сначала проверяем исходную капсулу. Только при пересечении с новой
	# застройкой ищем место с опорой и свободной высотой.
	var p:=player.position
	if p.x<10.9 or absf(p.z-global_position.z)>31. or p.y>9.:return
	var test:=PhysicsShapeQueryParameters3D.new()
	var shape:=CapsuleShape3D.new()
	shape.radius=Capsule.RADIUS
	shape.height=Capsule.HEIGHT
	test.shape=shape
	# Наледь жёлоба и опоры — второй слой. Нужна та же капсула
	# и оба слоя, по которым на следующем шаге пойдёт персонаж.
	test.collision_mask=player.collision_mask
	test.transform=Transform3D(Basis.IDENTITY,p+Vector3.UP*(Capsule.CENTER+.003))
	var space:=get_world_3d().direct_space_state
	var blocked:=false
	for hit in space.intersect_shape(test):
		# У грузового навеса часть опор принадлежит старому вокзалу.
		# Не вмешиваемся в остальные помещения Инея.
		if is_ancestor_of(hit.collider) or ((zone>0 or here(p)) and get_parent().is_ancestor_of(hit.collider)):
			blocked=true
			break
	if not blocked:return
	for i in range(55):
		for j in (1 if i==0 else 24):
			var candidate:=p+Vector3.LEFT.rotated(Vector3.UP,j*PI/12.)*(.46*i)
			if candidate.x>37. or candidate.x<9.:continue
			# Приподнятый настил иногда позволяет сохранить обе
			# горизонтальные координаты и просто встать на него.
			candidate.y=.82
			var floor_hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(candidate,candidate-Vector3.UP*1.1,1))
			if floor_hit.is_empty() or floor_hit.normal.y<.85 or floor_hit.position.y>.62:continue
			candidate.y=floor_hit.position.y+.014
			test.transform=Transform3D(Basis.IDENTITY,candidate+Vector3.UP*Capsule.CENTER)
			if not space.intersect_shape(test,1).is_empty():continue
			player.warp(candidate,player.yaw,player.pitch)
			run.d.player=candidate
			run.notify("Ближайшее свободное место у станции")
			return
