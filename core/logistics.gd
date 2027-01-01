extends RefCounted
const Line=preload("res://core/service_line.gd")
const C=preload("res://core/catalog.gd")
const S=preload("res://core/session.gd")
const ZONES:=[1,3,5,10,20,40]

signal layout_changed
# Импульс привода виден один раз в момент контакта. Данные груза и
# положение аппарата сохраняются независимо от частоты отрисовки.
signal drill_contact(machine_id:int,point:Vector3)
const Swarm=preload("res://core/swarm.gd")
const Network=preload("res://core/rail_net.gd")
var net
var swarm
var heat
var run
var route
var accumulator:=0.
var hose_timer:=0.
var dig_cursor:=0
var boiler_gain:=0.
var belt_gain:=0.
var timer:=0.
var last_drop:=0.
var working_count:=0

func _init(session,world) -> void:
	run=session
	swarm=Swarm.new(run)
	heat=preload("res://core/heat.gd").new(run)
	net=Network.new(run)
	layout_changed.connect(net.index)
	route=world

func nearest(point:Vector3,kinds:Array,radius:float=INF,space:bool=false) -> Dictionary:
	var result:Dictionary={}
	for p in run.d.stations:
		if p.kind not in kinds or not p.active: continue
		var distance:float=point.distance_to(p.pos)
		if distance<=radius and (not space or run.room(p)>.001):
			radius=distance
			result=p
	return result

func valid_position(p:Vector3,kind:int,ignore:int=-1) -> bool:
	var edge:=absf(p.x)
	if p.y>.4 or p.y<-.3 or edge>10.9 or p.z>27. or p.z<-10004.: return false
	if p.z>9.6 and edge<6.45: return false
	var clearance:float=1.85+C.thickness(C.index_at(p.z))*1.45
	if edge<maxf(3.55,clearance+1.24): return false
	for s in run.d.stations:
		if s.id==ignore or s.kind==2: continue
		if s.anchor.distance_to(p)<(2.74 if kind==0 or s.kind==0 else 2.03): return false
	for v in run.d.vehicles:
		if v.pos.distance_to(p)<3.: return false
	return true

func build(kind:int,point:Vector3) -> bool:
	if kind==2 or kind<0 or kind>=C.BUILD.size(): return false
	point.y=0.
	if not valid_position(point,kind):
		run.notify("Нужно свободное место рядом с поездом","warn")
		return false
	if not run.buy(C.BUILD[kind][1],C.BUILD[kind][0]): return false
	var s=run.new_device(kind,point)
	if kind>=3:S.fit_work_zone(s,3)
	s.rot=PI if run.d.player.z>point.z else 0.
	run.sound.emit("place")
	layout_changed.emit()
	return true

func link(src:int,dst:int) -> bool:
	var problem:String=net.jump_valid(src,dst)
	if problem!="":
		run.notify(problem,"warn")
		return false
	var a:Dictionary=net.addresses[src]
	var b:Dictionary=net.addresses[dst]
	if not run.buy(C.BUILD[2][1],C.BUILD[2][0]): return false
	var s=run.new_device(2,a.pos.lerp(b.pos,.5))
	s.from=src
	s.to=dst
	s.length=a.pos.distance_to(b.pos)
	run.sound.emit("place")
	layout_changed.emit()
	return true

func has_links(id:int) -> bool:
	for p in run.d.stations:
		if p.kind==2 and (p.from==id or p.to==id): return true
	return false

func dismantle(id:int) -> void:
	var p=run.station(id)
	if p.is_empty() or id==0: return
	if has_links(id):
		run.notify("Сначала снимите примыкающие ленты","warn")
		return
	if S.weight(p.stock)>.0001 or p.bill>.0001:
		run.notify("Сначала разгрузите оборудование","warn")
		return
	var pay:=floori(C.BUILD[p.kind][1]*.8)
	run.refund(pay,"Демонтаж · "+C.BUILD[p.kind][0],C.index_at(p.pos.z))
	if run.d.swift.chosen==id: run.d.swift.chosen=-1
	run.d.stations.erase(p)
	run.notify("Демонтаж   +%s" % C.money(pay))
	layout_changed.emit()

func relocate(id:int,near:Vector3) -> bool:
	var p=run.station(id)
	if p.is_empty() or p.kind==2: return false
	if has_links(id):
		run.notify("Сначала снимите примыкающие ленты","warn")
		return false
	if id==0 and not run.can_relocate():
		run.notify("Для платформы продайте 2 600 л или освободите вагон","warn")
		return false
	if S.weight(p.stock)>.001 or p.bill>.001:
		run.notify("Дождитесь разгрузки и заберите оплату","warn")
		return false
	var side:=1. if near.x>=0 else -1.
	for k in [3.6,-3.6,6.,-6.,9.,-9.,12.,-12.]:
		var place:=Vector3(8.65*side,0.,near.z+k)
		if not valid_position(place,p.kind,id): continue
		p.pos=place
		p.anchor=place
		p.rot=0. if k>0. else PI
		p.phase="work"
		p.zone=C.index_at(near.z)
		p.target=p.zone
		if p.kind>=3:S.fit_work_zone(p,p.get("plan_length",p.reach))
		p.wait=0.
		layout_changed.emit()
		run.notify("Оборудование рядом с вами","good")
		return true
	run.notify("Здесь тесно · отойдите вдоль пути","warn")
	return false

func set_zone(s:Dictionary,index:int,length:int) -> void:
	if s.is_empty() or s.kind<3: return
	var quarry:bool=index==-1 and length==0 and s.kind!=4 and run.d.quarry.active
	s.zone=-1 if quarry else clampi(index,0,C.COUNT-1)
	s.target=s.zone
	S.fit_work_zone(s,1 if quarry else length)
	if quarry: s.extend=false
	s.wait=0.
	s.active=true
	s.phase="unload" if S.weight(s.stock)>.001 else "work"

func cargo(point:Vector3,dist:float=6.) -> Dictionary:
	var found:Dictionary={}
	for v in run.d.vehicles:
		var len:float=point.distance_to(v.pos)
		if len<=dist and not v.kind==run.d.riding:
			found=v
			dist=len
	return found

func unload(s:Dictionary,collect:bool=true,near_car:bool=true,post:int=-1) -> float:
	var kg:=0.
	var paid:=-1
	var full:bool=S.weight(run.d.bag)>=run.value("bag")-.002
	var incoming:float=S.weight(s.stock) if not s.has("vehicle") and s.kind==0 else .0
	if s.kind==0 and not s.has("vehicle") and collect and s.bill>0.:
		run.sell(s)
		paid=run.d.ledger.back().id
	kg+=S.move_stock(run.d.bag,s.stock,run.intake_space(s))
	var carried:=kg
	if full or carried>.0:S.Notes.dropped(run,carried,full,incoming,S.weight(run.d.bag))
	if post>=0 and run.d.riding>=0 and not s.has("vehicle"):
		var truck:Dictionary=run.vehicle(run.d.riding)
		if not truck.is_empty() and S.Chapter.RouteLine.drop_at(run.d,truck.pos)==post:
			kg+=S.move_stock(truck.stock,s.stock,run.intake_space(s))
	elif near_car and not s.has("vehicle"):
		var v:Dictionary=run.vehicle(run.d.riding) if run.d.riding>=0 else cargo(s.pos,8.5)
		if not v.is_empty() and v.pos.distance_to(s.pos)<9.:
			kg+=S.move_stock(v.stock,s.stock,run.room(s))
	if kg>0.:
		run.d.trips+=1
		# Вода в кассе была продана до прибавления этого груза.
		run.unloading.emit(s,kg,paid)
		run.sound.emit("switch")
		# На последнем шаге достаточно и сдачи своего льда напрямую.
		# Такая сдача не ставит почтовый штамп в журнале «Инея».
		if near_car and carried>.0001 and not s.has("vehicle") and s.kind==0:
			S.Power.graduate(run,true)
	elif run.intake_space(s)<=.001 and S.weight(run.d.bag)>.001:
		run.notify("Нет места для льда","warn")
	elif paid<0 and not s.has("vehicle") and s.kind==0 and S.weight(s.stock)>0.:
		run.notify("Лёд уже в плавке")
	return kg

func side_at(point:Vector3)->int:
	var i:=Line.at(run.d,point)
	if i<1 or not route or not route.services.has(i):return -1
	var post=route.services[i].side_post
	if not post or not post.visible or (i<3 and not post.free):return -1
	return i

func side_send(point:Vector3)->bool:
	var i:=side_at(point)
	if i<1:return false
	var dst:=port_station(Line.source(run.d,i))
	if dst.is_empty():return false
	if unload(dst,true,false)>.0001:run.car_data(i).last_drop=run.d.elapsed
	return true

func port_at(point:Vector3) -> int:
	if run.d.riding>=0:return -1
	var index:=S.Power.port(run.d,point)
	if index<0 or route.ramp_blocked(C.index_at(point.z)):return -1
	return index

func port_station(index:int) -> Dictionary:
	if index<0:return {}
	var source:=S.Power.at_door(index)
	var kinds:=[0,1] if C.car(index) in [2,3] else [0]
	var receiver:=nearest(source,kinds,115. if run.d.discoveries.has(99) else 45.,true)
	if receiver.is_empty(): receiver=nearest(source,kinds,115. if run.d.discoveries.has(99) else 45.)
	if index==S.Chapter.Wire.OFFICE and S.Chapter.Wire.assigned(run.d.chapter,index) and (receiver.is_empty() or run.intake_space(receiver)<=.0001):
		# В узловой почте внутренний лоток и раструб у входа — один тракт.
		var return_line:=port_station(0)
		if not return_line.is_empty() and (receiver.is_empty() or run.intake_space(return_line)>.0001):return return_line
	return receiver

func post(point:Vector3) -> bool:
	var hub:=port_at(point)
	if hub<0:return false
	var dest:=port_station(hub)
	if dest.is_empty():
		run.notify("Нет работающей плавильни рядом с лотком № %03d"%(hub+1),"warn")
		return false
	var amount:=unload(dest,true,false)
	if amount>.0001:
		run.car_data(C.index_at(point.z)).shipped=true
		run.car_data(C.index_at(point.z)).pulse=run.d.elapsed
		if C.index_at(point.z)==0:S.Power.graduate(run)
	return true

func post_full(point:Vector3)->bool:
	if not run.d.get("permits",{}).get("chute",false):return false
	if S.weight(run.d.bag)<run.value("bag")-.0001:return false
	var hub:=port_at(point)
	if hub<0:return false
	var dest:=port_station(hub)
	if dest.is_empty() or (run.room(dest)<.0001 and dest.bill<=.0):return false
	return post(point)

func take(s:Dictionary) -> void:
	var kg:=S.move_stock(s.stock,run.d.bag,run.value("bag")-S.weight(run.d.bag))
	if kg>0.: run.notify("В рюкзак  "+C.mass(kg))
	else: run.notify("Нечего взять или рюкзак полон")

func _fly(s:Dictionary,to:Vector3,dt:float) -> bool:
	var dir:Vector3=to-s.pos
	if dir.length()>.12: s.rot=atan2(-dir.x,-dir.z)
	s.pos=s.pos.move_toward(to,dt*(10. if s.kind==4 else 6.5)*run.value("robot"))
	return s.pos.distance_to(to)<.06

func _drop(s:Dictionary,dt:float) -> void:
	if S.weight(s.stock)<=Network.EPS:
		net.reserve(s,{})
		s.phase="work"
		s.spent=0.
		return
	var dst:Dictionary=net.best_drop(s)
	net.reserve(s,dst)
	if dst.is_empty():
		s.phase="blocked"
		return
	s.phase="unload"
	var loc:Vector3=dst.pos+Vector3(0.,(3.92 if dst.has("vehicle") else (2.34 if dst.kind==0 else 1.48)),1.24)
	if _fly(s,loc,dt):
		net.reserve(s,{})
		var total:=S.move_stock(s.stock,dst.stock,net.drop_space(dst))
		if total>0.:
			s.trips+=1
			s.delivered=s.get("delivered",0.)+total
		if S.weight(s.stock)<Network.EPS:
			s.phase="work"
			s.spent=0.
			s.wait=.44

func _courier(s:Dictionary,dt:float) -> void:
	if S.weight(s.stock)>Network.EPS:
		_drop(s,dt)
		return
	var mask:int=net.accepts(s)
	var best:Dictionary={}
	var dist:=INF
	for a in run.d.stations:
		if a.kind not in [1,3,5] or not a.active:continue
		if a.kind!=1 and a.phase not in ["unload","blocked"]:
			if not run.enabled("relay_shuttle") or a.phase not in ["work","travel"]:continue
			# Не преследуем добытчика из-за пары крошек, пока он пуст.
			if S.weight(a.stock)<.01:continue
		var index:=C.index_at(a.pos.z)
		if index<s.zone or index>=s.zone+s.reach: continue
		var gap:float=s.pos.distance_to(a.pos)
		if gap>=dist or Network.available(a.stock,mask)<=Network.EPS:continue
		best=a
		dist=gap
	if best.is_empty():
		s.phase="waiting"
		if run.enabled("relay_return") and s.pos.distance_to(s.anchor)>.06:
			s.phase="home"
			_fly(s,s.anchor,dt)
		return
	s.phase="collect"
	if _fly(s,best.pos+Vector3.UP*1.72,dt):
		var work:bool=best.kind!=1 and best.phase in ["work","travel"]
		var kg:=S.move_stock(best.stock,s.stock,run.room(s),mask)
		if kg<=Network.EPS:return
		if work:s.intercepted=s.get("intercepted",0.)+kg
		s.phase="unload"
		if best.kind>=3:
			var dest:int=best.get("destination",-1)
			if dest!=-1:net.inbound[dest]=maxf(0.,net.inbound.get(dest,0.)-kg)
			if S.weight(best.stock)<Network.EPS and not work:
				best.destination=-1
				best.phase="work"
				best.spent=0.

func _end_zone(s:Dictionary) -> void:
	if S.weight(s.stock)>Network.EPS:
		s.phase="unload"
		return
	# В бригаде очереди идут одновременно. У последнего вагона
	# могла остаться невидимая из головы зоны очередь.
	if s.zone>=0 and run.enabled("relay_team"):
		for i in range(s.zone,s.zone+s.reach):
			if run.clear_fraction(i)<1.:
				s.target=i
				net.redirect(s)
				return
	if s.zone!=-1 and s.get("extend",false) and run.enabled("relay"):
		var start:int=s.zone+s.reach
		while start<C.COUNT and run.clear_fraction(start)>=1.:start+=1
		var length:int=s.get("plan_length",s.reach)
		if start>=C.COUNT and run.enabled("relay_skip"):
			# Возврат к ближайшему пропуску с расположением зоны по ходу движения.
			var earlier:int=s.zone-1
			while earlier>=0 and run.clear_fraction(earlier)>=1.:earlier-=1
			if earlier>=0:start=earlier
		if start<C.COUNT:
			var radius:float=run.amount("relay_link")-minf(69.,run.amount("relay_link")*.07)
			var pos:=Vector3(0.,2.,-20.*start)
			var intake:int=net.relay_intake(pos,radius)
			if intake==Network.RelayIntake.READY:
				set_zone(s,start,length)
				run.notify("Эстафета  ·  робот № %d перешёл к вагону № %03d" % [s.id,start+1],"good")
				return
			if intake==Network.RelayIntake.FULL or s.phase=="await_capacity":
				# Приёмник, которого уже ждут, можно выключить или увезти.
				# Оставляем заказ в очереди до его возвращения либо смены зоны игроком.
				if s.phase!="await_capacity":
					run.notify("Эстафета  ·  для вагона № %03d освободите приёмник"%(start+1),"warn")
				s.phase="await_capacity"
				s.wait=.7
				return
			run.notify("Вагон № %03d  ·  нужен приёмник ближе %d м"%[start+1,roundi(radius)],"warn")
	if run.enabled("relay_return") and s.pos.distance_to(s.anchor)>.06:
		s.phase="home"
		return
	_finish(s)

func _finish(s:Dictionary)->void:
	s.phase="done"
	s.active=false
	run.notify("Зона робота № %d свободна" % s.id,"good")

func _drill(s:Dictionary,dt:float,allow_hit:bool) -> bool:
	s.busy=false
	if s.phase in ["unload","blocked"]:
		_drop(s,dt)
		return false
	if s.wait>0.:
		s.wait-=dt
		return false
	if s.phase=="home":
		if not run.enabled("relay_return") or _fly(s,s.anchor,dt):_finish(s)
		return false
	while s.target<s.zone+s.reach and run.clear_fraction(s.target)>=1.: s.target+=1
	if s.target>=s.zone+s.reach:
		_end_zone(s)
		return false
	net.redirect(s)
	s.phase="work"
	var i:int=s.target
	if S.Chapter.waiting(run.d,i):
		if S.weight(s.stock)>.0001:s.phase="unload"
		else:
			s.wait=.55
			s.phase="permit"
		return false
	var approach:=Vector3(7.7 if s.anchor.x>=0 else -7.7,5.6,-20.*i)
	if absf(s.pos.z-approach.z)>14.:
		s.phase="travel"
		_fly(s,approach,dt)
		return false
	var ice=route.field_for_worker(i)
	var target:Vector3=ice.next_target()
	var fly:Vector3=target+Vector3(signf(target.x)*1.3,1.2,0.)
	fly.y=maxf(fly.y,1.65)
	if s.kind==5:
		fly.y=maxf(target.y+1.2,9.3 if i==-1 else 4.7+C.thickness(i))
	if not _fly(s,fly,dt):
		s.phase="travel"
		return false
	if not allow_hit:return false
	var space:=minf(run.room(s),maxf(0.,ice.total_kg()*.14-s.spent))
	if space<.005:
		s.phase="unload"
		return false
	var size:float=(1.34 if s.kind==3 else 2.18)*pow(run.value("drill"),.29)
	var radii:=Vector3.ONE*size
	if s.kind==5 and target.y>=3.9 and run.enabled("relay_roof"):
		radii.x*=run.amount("relay_roof")
		radii.z*=sqrt(run.amount("relay_roof"))
	var amount:float=route.mine(i,target,radii,space,"bot")
	s.stock[run.ice_kind(i)]+=amount
	s.spent+=amount
	s.wait=(1.5 if s.kind==3 else 1.17)/run.value("robot")*(.8 if run.d.discoveries.has(382) else 1.)
	s.busy=true
	if amount>0.:drill_contact.emit(s.id,target)
	if amount>=space-.003 or run.clear_fraction(i)>=1.: s.phase="unload"
	return true

func tick(delta:float,where:Vector3) -> void:
	accumulator+=delta
	if accumulator<.10: return
	var dt:=minf(accumulator,.5)
	accumulator=0.
	timer+=dt
	var n:int=run.d.stations.size()
	net.index()
	if run.d.get("permits",{}).get("chute",false) and S.weight(run.d.bag)>=run.value("bag")-.0001:
		post_full(where)
	if run.enabled("line_pump"):
		for v in run.d.vehicles:net.pump(v)
	var allowance:=2
	boiler_gain=0.
	belt_gain=0.
	working_count=0
	for j in range(n):
		var s:Dictionary=run.d.stations[(j+dig_cursor)%n]
		if not s.active: continue
		var gain:=maxf(0.,1.-where.distance_to(s.pos)*.073)
		match s.kind:
			0:
				s.busy=S.weight(s.stock)>.0001 and s.water<run.value("tank")
				if s.busy: boiler_gain=maxf(boiler_gain,gain)
				var factor:float=(1.12 if run.d.discoveries.has(185) else 1.)*(1.25 if S.Power.nearby(run.d,s.pos,4) or Line.district_heat(run.d,s.pos) else 1.)
				var connected:bool=net.feeders.has(s.id)
				if connected:factor*=run.amount("line_furnace")
				run.melt(s,dt*factor*heat.grid(s,dt,factor),1.,connected)
				if s.bill>0. and S.Power.nearby(run.d,s.pos,5):run.sell(s,true)
			2:
				net.line_tick(s,dt)
				if s.busy: belt_gain=maxf(belt_gain,gain)
			3,5:
				if _drill(s,dt,allowance>0): allowance-=1
				working_count+=1
			4:
				_courier(s,dt)
				working_count+=1
	dig_cursor=(dig_cursor+1)%maxi(1,n)
	heat.tick(where,dt)
	if run.d.mods.get("swift",false):
		swarm.tick(where,dt)
	if run.value("transfer")>0. and S.weight(run.d.bag)>0. and timer>hose_timer:
		hose_timer=timer+.68
		var dst:=nearest(where,[0,1],run.value("transfer"),true)
		if not dst.is_empty():
			S.move_stock(run.d.bag,dst.stock,run.room(dst))

## Сменные термокапсулы. Физический груз либо в руках, либо в дроне,
## либо в бункере. При отказе приёмника груз остаётся в капсуле.
func swift_receiver(where:Vector3) -> Dictionary:
	return swarm.receiver(where)

func send_capsule(where:Vector3,manual:bool=true) -> bool:
	return swarm.send(where,manual)
