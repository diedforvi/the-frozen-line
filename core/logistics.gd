extends RefCounted
const C=preload("res://core/catalog.gd")
const S=preload("res://core/session.gd")
const BELT_RANGE:=48.
const ZONES:=[1,3,5,10,20,40]

signal layout_changed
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
var last_sold:=0.
var timer:=0.
var last_drop:=0.
var last_notice:=0.
var working_count:=0

func _init(session,world) -> void:
	run=session
	swarm=Swarm.new(run)
	heat=preload("res://core/heat.gd").new(run)
	net=Network.new(run)
	layout_changed.connect(net.index)
	route=world
	last_sold=run.d.sold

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
	if kind>=3: s.reach=3
	s.rot=PI if run.d.player.z>point.z else 0.
	run.sound.emit("place")
	layout_changed.emit()
	return true

func link(src:int,dst:int) -> bool:
	var a=run.station(src)
	var b=run.station(dst)
	if a.is_empty() or b.is_empty() or src==dst or a.kind!=1 or b.kind not in [0,1]:
		run.notify("Выберите контейнер и другую точку приёма","warn")
		return false
	if a.pos.distance_to(b.pos)>BELT_RANGE or a.pos.x*b.pos.x<0.:
		run.notify("Одна сторона пути, длина ленты до 48 м","warn")
		return false
	# У контейнера один исходящий путь. Не допускаем кольца.
	var next_id:=dst
	for k in range(run.d.stations.size()):
		var end:=next_id
		for line in run.d.stations:
			if line.kind!=2: continue
			if line.from==src:
				run.notify("На выходе уже стоит лента","warn")
				return false
			if line.from==next_id: end=line.to
		if end==src:
			run.notify("Кольцевая лента не доставляет груз","warn")
			return false
		if end==next_id: break
		next_id=end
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
	run.d.money+=pay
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
		p.wait=0.
		layout_changed.emit()
		run.notify("Оборудование рядом с вами","good")
		return true
	run.notify("Здесь тесно · отойдите вдоль пути","warn")
	return false

func set_zone(s:Dictionary,index:int,length:int) -> void:
	if s.is_empty() or s.kind<3: return
	var quarry:bool=index==-1 and length==0 and s.kind!=4 and run.d.quarry.active
	s.zone=-1 if quarry else clampi(index,0,499)
	s.reach=1 if quarry else clampi(length,1,500-s.zone)
	if quarry: s.extend=false
	s.target=s.zone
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

func unload(s:Dictionary,collect:bool=true,near_car:bool=true) -> float:
	var kg:=0.
	if s.kind==0 and not s.has("vehicle") and collect: run.sell(s)
	kg+=S.move_stock(run.d.bag,s.stock,run.room(s))
	if near_car and not s.has("vehicle"):
		var v:Dictionary=run.vehicle(run.d.riding) if run.d.riding>=0 else cargo(s.pos,8.5)
		if not v.is_empty() and v.pos.distance_to(s.pos)<9.:
			kg+=S.move_stock(v.stock,s.stock,run.room(s))
	if kg>0.:
		run.d.trips+=1
		run.notify("Передано  "+C.mass(kg),"good")
		run.sound.emit("switch")
	elif run.room(s)<=.001:
		run.notify("Нет места для льда","warn")
	elif not s.has("vehicle") and s.kind==0 and S.weight(s.stock)>0.:
		run.notify("Плавка · осталось "+C.mass(S.weight(s.stock)))
	return kg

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
	return true

func take(s:Dictionary) -> void:
	var kg:=S.move_stock(s.stock,run.d.bag,run.value("bag")-S.weight(run.d.bag))
	if kg>0.: run.notify("В рюкзак  "+C.mass(kg))
	else: run.notify("Нечего взять или рюкзак полон")

func _line(s:Dictionary,dt:float) -> void:
	var a=run.station(s.from)
	var b=run.station(s.to)
	if a.is_empty() or b.is_empty(): return
	var rate:float=run.value("line")*dt
	var distance:float=s.length
	# Партия проходит всю ленту. Выход заполнен — лента останавливается.
	if S.weight(s.stock)>.001:
		s.travel=minf(1.,s.travel+dt*(6.+run.d.levels.line*2.)/distance)
		if s.travel>=1. and b.active: S.move_stock(s.stock,b.stock,run.room(b))
	if S.weight(s.stock)<.001 and a.active:
		s.travel=0.
		S.move_stock(a.stock,s.stock,maxf(rate,run.value("line")*distance/(6.+run.d.levels.line*2.)))
	s.busy=S.weight(s.stock)>0. and s.travel<1.

func _fly(s:Dictionary,to:Vector3,dt:float) -> bool:
	var dir:Vector3=to-s.pos
	if dir.length()>.12: s.rot=atan2(-dir.x,-dir.z)
	s.pos=s.pos.move_toward(to,dt*(10. if s.kind==4 else 6.5)*run.value("robot"))
	return s.pos.distance_to(to)<.06

func _drop(s:Dictionary,dt:float) -> void:
	var dst:=nearest(s.pos,[0] if s.kind==4 else [1,0],900.,true)
	if dst.is_empty():
		s.phase="blocked"
		return
	s.phase="unload"
	var loc:Vector3=dst.pos+Vector3(0.,2.34 if dst.kind==0 else 1.48,1.24)
	if _fly(s,loc,dt):
		var total:=S.move_stock(s.stock,dst.stock,run.room(dst))
		if total>0.: s.trips+=1
		if S.weight(s.stock)<.001:
			s.phase="work"
			s.spent=0.
			s.wait=.44

func _courier(s:Dictionary,dt:float) -> void:
	if S.weight(s.stock)>.0001:
		_drop(s,dt)
		return
	var best:Dictionary={}
	var dist:=INF
	for a in run.d.stations:
		if a.kind not in [1,3,5] or S.weight(a.stock)<.01: continue
		if a.kind!=1 and a.phase not in ["unload","blocked"]: continue
		var index:=C.index_at(a.pos.z)
		if index<s.zone or index>=s.zone+s.reach: continue
		var gap:float=s.pos.distance_to(a.pos)
		if gap<dist:
			best=a
			dist=gap
	if best.is_empty():
		s.phase="waiting"
		return
	s.phase="collect"
	if _fly(s,best.pos+Vector3.UP*1.72,dt):
		S.move_stock(best.stock,s.stock,run.room(s))
		s.phase="unload"
		if best.kind>=3 and S.weight(best.stock)<.001:
			best.phase="work"
			best.spent=0.

func _drill(s:Dictionary,dt:float,allow_hit:bool) -> bool:
	s.busy=false
	if s.phase in ["unload","blocked"]:
		_drop(s,dt)
		return false
	if s.wait>0.:
		s.wait-=dt
		return false
	while s.target<s.zone+s.reach and run.clear_fraction(s.target)>=1.: s.target+=1
	if s.target>=s.zone+s.reach:
		if s.zone!=-1 and s.get("extend",false) and run.d.mods.get("relay",false) and s.target<C.COUNT and S.weight(s.stock)<=.001:
			var start:int=s.target
			while start<C.COUNT and run.d.progress.get(start,0.)>=1.: start+=1
			if start<C.COUNT and not nearest(Vector3(0.,2.,-20.*start),[0,1],831.).is_empty():
				set_zone(s,start,mini(s.reach,C.COUNT-start))
				run.notify("Эстафета  ·  робот № %d перешёл к вагону № %03d" % [s.id,start+1],"good")
				return false
			if start<C.COUNT: run.notify("Для нового участка нужен приёмник поближе","warn")
		if S.weight(s.stock)>0.:
			s.phase="unload"
		else:
			s.phase="done"
			s.active=false
			run.notify("Зона робота № %d свободна" % s.id,"good")
		return false
	if not allow_hit: return false
	s.phase="work"
	var i:int=s.target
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
	var space:=minf(run.room(s),maxf(0.,ice.total_kg()*.14-s.spent))
	if space<.005:
		s.phase="unload"
		return false
	var size:float=(1.34 if s.kind==3 else 2.18)*pow(run.value("drill"),.29)
	var amount:float=route.mine(i,target,Vector3.ONE*size,space,"bot")
	s.stock[run.ice_kind(i)]+=amount
	s.spent+=amount
	s.wait=(1.5 if s.kind==3 else 1.17)/run.value("robot")*(.8 if run.d.discoveries.has(382) else 1.)
	s.busy=true
	s.aim=target
	if amount>=space-.003 or run.clear_fraction(i)>=1.: s.phase="unload"
	return true

func tick(delta:float,where:Vector3) -> void:
	accumulator+=delta
	if accumulator<.10: return
	var dt:=minf(accumulator,.5)
	accumulator=0.
	timer+=dt
	var n:int=run.d.stations.size()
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
				var factor:float=(1.12 if run.d.discoveries.has(185) else 1.)*(1.25 if S.Power.nearby(run.d,s.pos,4) else 1.)
				run.melt(s,dt*factor*heat.grid(s,dt,factor))
				if s.bill>0. and S.Power.nearby(run.d,s.pos,5):run.sell(s,true)
			2:
				_line(s,dt)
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
	if timer>last_notice+12. and run.value("auto")>0.:
		if run.d.sold-last_sold>1.:
			run.notify("Водовоз забрал %s" % C.mass(run.d.sold-last_sold))
		last_notice=timer
		last_sold=run.d.sold


## Сменные термокапсулы. Физический груз либо в руках, либо в дроне,
## либо в бункере. При отказе приёмника груз остаётся в капсуле.
func swift_receiver(where:Vector3) -> Dictionary:
	return swarm.receiver(where)

func send_capsule(where:Vector3,manual:bool=true) -> bool:
	return swarm.send(where,manual)
