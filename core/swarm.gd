extends RefCounted
## Личная группа сменных термокапсул. Первый аппарат живёт в прежнем слоте,
## ведомые хранят в нём свои маршруты и груз. Все массы учитываются по сортам.
const Session=preload("res://core/session.gd")
const Fleet=preload("res://fleet/layout.gd")
const EPS=.0001
const GARAGE=Session.MOBILE_SLOT
const FORMATION=[Vector3(1.05,1.76,1.21),Vector3(1.14,2.18,-1.23),Vector3(2.42,2.81,.06)]
const LANES=[8.55,7.36,9.74]
var run

func _init(session) -> void:
	run=session

func _owned() -> bool:
	return run.d.mods.get("swift",false)

func range_m() -> float:
	return run.amount("swift_range")

func capacity() -> float:
	return run.value("bag")*run.amount("swift_lift")

func units() -> Array:
	if not _owned(): return []
	var head:Dictionary=run.d.swift
	if not head.has("wing"): head.wing=[]
	if not head.wing is Array: return [head]
	var count:=clampi(run.tier("swift_extra"),0,2)
	while head.wing.size()<count:
		head.wing.append({"stock":Session.empty(),"phase":"ready","delivery":-1,
			"pos":Vector3.ZERO,"dir":0.,"init":false,"timer":0.,"trips":0,"total":0.})
	# Не удаляем сохранённую капсулу при смене версии дерева технологий.
	var team:=[head]
	for unit in head.wing:
		if team.size()==FORMATION.size(): break
		if unit is Dictionary and unit.has_all(["stock","phase","delivery","pos","dir","init","timer","trips","total"]):
			team.append(unit)
	return team

func available() -> int:
	if not _owned() or not run.d.swift.active: return 0
	var n:=0
	for a in units():
		if a.phase=="ready" and a.init and Session.weight(a.stock)<EPS: n+=1
	return n

func in_transit() -> bool:
	for a in units():
		if a.phase!="ready" or Session.weight(a.stock)>=EPS: return true
	return false

func reserved(id:int) -> bool:
	if id==-1: return false
	for a in units():
		if a.delivery==id and Session.weight(a.stock)>=EPS: return true
	return false

func _parked(v:Dictionary) -> bool:
	return v.kind!=run.d.riding and absf(v.get("drive",0.))<.001 and v.get("active",true)

func _key(s:Dictionary) -> int:
	# У транспорта номера пересекаются с номерами построек.
	return GARAGE-s.kind if s.has("vehicle") else s.id

func _destination(id:int) -> Dictionary:
	if id<=GARAGE:
		if run.tier("swift_dock")<1 or not run.d.swift.get("mobile",true): return {}
		var vehicle:Dictionary=run.vehicle(GARAGE-id)
		if vehicle.is_empty() or not _parked(vehicle): return {}
		return vehicle
	return run.station(id) if id>=0 else {}

func _booked(id:int,skip:int,group:Array) -> float:
	var mass:=0.
	for i in group.size():
		if i==skip: continue
		var other:Dictionary=group[i]
		if other.delivery==id and other.phase=="to_station": mass+=Session.weight(other.stock)
	return mass

func _choose(where:Vector3,kg:float,skip:int=-1) -> Dictionary:
	var chosen:int=run.d.swift.chosen
	var sorting:bool=run.tier("swift_sort")>0
	var dock:bool=run.tier("swift_dock")>0 and run.d.swift.get("mobile",true) and chosen<0
	var group:=units() if sorting else []
	var distance:=range_m()
	var best:Dictionary={}
	var score:=INF
	for mobile in [false,true]:
		if mobile and (not dock or (not best.is_empty() and score<distance*2.)): break
		var options:Array=run.d.vehicles if mobile else run.d.stations
		for s in options:
			if mobile:
				if s.kind not in [4,5] or not _parked(s): continue
			elif s.kind not in [0,1] or not s.active or (chosen>=0 and s.id!=chosen): continue
			var gap:float=where.distance_to(s.pos)
			if gap>distance: continue
			var reserved_kg:=_booked(_key(s),skip,group) if sorting else 0.
			var free:float=run.room(s)-reserved_kg
			if free<.001: continue
			# Без сортировки сохраняем ближайший доступный пункт. С сортировкой
			# сначала ищем место для всей партии и разгружаем соседние пункты.
			var rating:=gap
			if (sorting or dock) and free+EPS<kg: rating+=distance*2.
			if sorting and reserved_kg>EPS: rating+=minf(distance*.25,16.)
			if rating<=score:
				best=s
				score=rating
	return best

func receiver(where:Vector3) -> Dictionary:
	if not _owned(): return {}
	var kg:=minf(capacity(),Session.weight(run.d.bag))
	return _choose(where,kg)

func _source(where:Vector3,mobile:bool) -> Dictionary:
	if run.tier("swift_grab")<1 or not run.d.swift.get("vehicle",true): return {}
	var best:Dictionary={}
	var distance:=9.
	for v in run.d.vehicles:
		if not _parked(v) or Session.weight(v.stock)<EPS: continue
		# Не перекладываем лёд между двумя машинами с собственными печами.
		if mobile and v.kind>=4: continue
		var gap:float=where.distance_to(v.pos)
		if gap<=distance:
			distance=gap
			best=v
	return best

func _threshold() -> float:
	if run.tier("swift_early")<1: return 1.
	return clampf(run.d.swift.get("threshold",.7),.5,1.)

func send(where:Vector3,manual:bool=true) -> bool:
	if not _owned() or not run.d.swift.active or run.d.riding>=0: return false
	if absf(where.x)<1.76 and where.y<4.2:
		if manual: run.notify("Для погрузки выйдите из вагона")
		return false
	var bag:=Session.weight(run.d.bag)
	# Датчик относится к рюкзаку. Пока игрок накапливает свою порцию,
	# свободная капсула может обслуживать припаркованный рядом кузов.
	var collect_bag:bool=bag>=EPS and (manual or bag>=run.value("bag")*_threshold()-.002)
	var reserved_bag:float=bag if collect_bag else .0
	var source:=_source(where,false) if reserved_bag<capacity()-EPS else {}
	if not collect_bag and source.is_empty(): return false
	var all:=units()
	var index:=-1
	for i in all.size():
		var unit:Dictionary=all[i]
		if not unit.init or unit.phase!="ready" or Session.weight(unit.stock)>=EPS: continue
		if unit.pos.distance_to(where)>4.4: continue
		index=i
		break
	if index<0:
		if manual: run.notify("«Стриж» ещё в пути")
		return false
	var kg:=reserved_bag+(Session.weight(source.stock) if not source.is_empty() else 0.)
	var dst:=_choose(where,minf(capacity(),kg),index)
	if dst.is_empty():
		if manual: run.notify("«Стриж»  ·  нет приёмника в пределах %d м" % roundi(range_m()),"warn")
		return false
	if dst.has("vehicle") and not source.is_empty(): source=_source(where,true)
	var a:Dictionary=all[index]
	var amount:=Session.move_stock(run.d.bag,a.stock,capacity()) if collect_bag else .0
	if not source.is_empty() and capacity()-amount>=EPS:
		amount+=Session.move_stock(source.stock,a.stock,capacity()-amount)
	if amount<EPS: return false
	a.delivery=_key(dst)
	a.phase="to_station"
	a.timer=.25
	run.sound.emit("switch")
	return true

func _home(where:Vector3,index:int) -> Vector3:
	var side:=1. if where.x>=0 else -1.
	var offset:Vector3=FORMATION[index]
	var target:=where+offset
	target.x=side*maxf(4.25,absf(where.x)+offset.x)
	if absf(where.x)<1.77:
		if where.y<4.2:
			target=Vector3(4.5,2.1,where.z+1.)+offset-FORMATION[0]
		else:
			# Можно отдавать лёд с крыши. Весь строй остаётся возле игрока.
			target.x=side*maxf(2.15,absf(where.x)+offset.x)
	if run.d.riding>=0: target.y+=2.2
	return target

func _landing(s:Dictionary,index:int) -> Vector3:
	var side:=signf(s.pos.x)
	var target:Vector3
	if s.has("vehicle"):
		var bin:Vector3=Fleet.ORIGIN_BIN[s.kind]
		bin.y=Fleet.BODY_SIZE[s.kind].y+.38
		target=s.pos+bin.rotated(Vector3.UP,s.rot)
	else:
		target=s.pos+Vector3(-1.06*side,2.6 if s.kind==0 else 1.91,-.89)
	if index==1: target+=Vector3(.32*side,.56,1.35)
	if index==2: target+=Vector3(1.23*side,1.13,.14)
	return target

func _move(a:Dictionary,target:Vector3,dt:float,index:int) -> bool:
	var next:=target
	var pos:Vector3=a.pos
	var diff:=target-pos
	var crossing:=signf(pos.x)!=signf(target.x)
	var altitude:=9.7+index*.93
	if crossing and pos.y<altitude-.2:
		next=Vector3(pos.x,altitude,pos.z)
	elif crossing or (absf(pos.x)<minf(4.,absf(target.x)-.2) and pos.y>7.5):
		next.y=altitude
	elif absf(diff.z)>6.:
		next.x=signf(pos.x)*LANES[index]
		next.y=4.75+index*.89
	if Vector2(diff.x,diff.z).length()>.1: a.dir=atan2(-diff.x,-diff.z)
	var speed:float=(12.5+run.d.levels.robot*3.25)*run.amount("swift_speed")
	a.pos=pos.move_toward(next,dt*speed)
	return a.pos.distance_to(target)<.09

func _fly(a:Dictionary,index:int,where:Vector3,dt:float) -> void:
	var home:=_home(where,index)
	if not a.init:
		a.pos=home
		a.init=true
	var cargo:=Session.weight(a.stock)
	if cargo>=EPS and not run.d.swift.active: return
	a.timer=maxf(0.,a.timer-dt)
	if a.timer>0.: return
	if cargo<EPS:
		# Пустой аппарат догоняет игрока после далёкого переезда.
		if a.pos.distance_to(home)>maxf(136.,range_m()+15.): a.pos=home
		if _move(a,home,dt,index) or a.pos.distance_to(where)<3.05: a.phase="ready"
		else: a.phase="return"
		return
	var s:=_destination(a.delivery)
	if s.is_empty() or not s.active or run.room(s)<.001 or a.phase=="blocked":
		s=_choose(a.pos,cargo,index)
		if s.is_empty():
			if a.phase!="blocked": run.notify("«Стриж» ждёт свободный приёмник","warn")
			a.phase="blocked"
			return
		a.delivery=_key(s)
		a.phase="to_station"
	if not _move(a,_landing(s,index),dt,index): return
	if s.kind==0 and not s.has("vehicle"): run.sell(s,true)
	var kg:=Session.move_stock(a.stock,s.stock,run.room(s))
	var head:Dictionary=run.d.swift
	head.total+=kg
	if index>0: a.total+=kg
	a.timer=.29
	if Session.weight(a.stock)<EPS:
		a.phase="return"
		a.delivery=-1
		head.trips+=1
		if index>0: a.trips+=1
		run.d.trips+=1
		Session.Notes.add(run.d,"drone",kg)
		if head.trips==1: run.notify("«Стриж» доставил "+Session.C.mass(kg)+"  ·  выручка при следующем рейсе","good")

func tick(where:Vector3,dt:float) -> void:
	if not _owned() or dt<=0.: return
	var group:=units()
	for i in group.size(): _fly(group[i],i,where,dt)
	for i in group.size():
		if not send(where,false): break
