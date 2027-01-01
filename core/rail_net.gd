extends RefCounted
## Отправки по грузовой стрелке. Целостность цепи проверяется до оплаты.
## Сортировка работает при взятии партии. Уже взятый лёд не меняется.
const S=preload("res://core/session.gd")
const C=preload("res://core/catalog.gd")
const ALL=63
const EPS=.000001
enum RelayIntake { MISSING, FULL, READY }
var run
var addresses:Dictionary={}
var feeders:Dictionary={}
var branches:Dictionary={}
var inbound:Dictionary={}
var targets:Dictionary={}
var heated:Dictionary={}
var service_timer:=0.

func _init(session) -> void:
	run=session
	index()

func index() -> void:
	addresses.clear()
	feeders.clear()
	branches.clear()
	inbound.clear()
	targets.clear()
	for s in run.d.stations:
		addresses[s.id]=s
		if s.kind==2:
			if not branches.has(s.from):branches[s.from]=[]
			branches[s.from].append(s)
			if not s.active:continue
			feeders[s.to]=true
			if not s.get("reversing",false):inbound[s.to]=inbound.get(s.to,0.)+S.weight(s.stock)
		elif s.kind>=3 and s.active:
			if s.phase in ["unload","blocked"] and s.get("destination",-1)!=-1:
				inbound[s.destination]=inbound.get(s.destination,0.)+S.weight(s.stock)
			if s.kind!=4 and s.phase in ["work","travel","unload","blocked"] and s.target<s.zone+s.reach:
				if not targets.has(s.target):targets[s.target]=[]
				targets[s.target].append(s.id)

func jump_valid(src:int,dst:int,refresh:bool=true) -> String:
	if refresh:index()
	var a:Dictionary=addresses.get(src,{})
	var b:Dictionary=addresses.get(dst,{})
	if a.is_empty() or b.is_empty() or src==dst or a.kind!=1 or b.kind not in [0,1]:
		return "Выберите контейнер и другую точку приёма"
	var span:float=run.amount("line_span")
	if a.pos.distance_to(b.pos)>span or a.pos.x*b.pos.x<0.:return "Прокладывайте с одной стороны пути, до %d м"%span
	var out:Array=branches.get(src,[])
	for line in out:
		if line.to==dst:return "Лента уже проложена"
	if out.size()>=run.amount("line_hub"):
		return "Все выходы заняты" if run.enabled("line_hub") else "Для развилки нужна грузовая стрелка"
	var pending:=[dst]
	var visited:={}
	while not pending.is_empty():
		var vertex:int=pending.pop_back()
		if vertex==src:return "Лента замкнёт путь в кольцо"
		if visited.has(vertex):continue
		visited[vertex]=true
		for line in branches.get(vertex,[]):pending.append(line.to)
	return ""

func accepts(s:Dictionary) -> int:
	return s.get("mask",ALL) if run.enabled("dispatch") else ALL

static func available(stock:Array,mask:int) -> float:
	var result:=0.
	for i in range(6):
		if mask & (1<<i):result+=stock[i]
	return result

func toggle(s:Dictionary,k:int) -> void:
	if not run.enabled("dispatch") or s.is_empty() or s.kind not in [2,4] or k not in range(-2,6):return
	var next:int=accepts(s)
	if k==-1:next=ALL
	elif k==-2:next=0
	else:next=next^(1<<k)
	s.mask=next

func _room(b:Dictionary) -> float:
	return maxf(0.,run.room(b)-inbound.get(b.id,0.))

func status(s:Dictionary) -> String:
	if s.phase=="done" and not s.active:return "Зона чиста"
	if not s.active:return "Выключено"
	match s.kind:
		0:
			if s.water>=run.value("tank")-.001:return "Бак полон · продайте воду"
			if S.weight(s.stock)<=EPS:return "Нужен лёд" if not s.bill>0. else "Заберите выручку"
			return "Идёт плавка"
		1:
			if run.room(s)<.001:return "Заполнен · нужен выход"
			if S.weight(s.stock)<EPS:return "Ждёт груз"
			if not branches.has(s.id):return "Хранение"
			for line in branches[s.id]:
				if not line.active or available(s.stock,accepts(line))<=EPS:continue
				var dest:Dictionary=addresses.get(line.to,{})
				if can_receive(dest) and _room(dest)>EPS:return "Передача"
			for line in branches[s.id]:
				if line.active and available(s.stock,accepts(line))>EPS:return "Нет свободного выхода"
			return "Проверьте фильтры лент"
		2:
			var a:Dictionary=addresses.get(s.from,{})
			var b:Dictionary=addresses.get(s.to,{})
			if a.is_empty() or b.is_empty():return "Нет связи"
			if s.get("reversing",false):return "Назад к стрелке" if s.travel>0. else "Занята стрелка"
			if not b.active:return "Приёмник выключен"
			if not can_receive(b):return "Приёмник полон"
			if S.weight(s.stock)>EPS:return "Лёд в пути" if s.travel<1. else "Разгрузка"
			if not a.active:return "Источник выключен"
			if not accepts(s):return "Все сорта отключены"
			if S.weight(a.stock)<=EPS:return "Пустой источник"
			if available(a.stock,accepts(s))<=EPS:return "Нет нужного сорта"
			if available(a.stock,_eligible(s,a))<=EPS:return "Резерв готов"
			return "Забирает груз"
		4:
			if not accepts(s) and S.weight(s.stock)<EPS:return "Все сорта отключены"
			if s.phase=="waiting":return "Нет груза в зоне"
	if s.phase=="blocked":return "Нужен свободный приёмник"
	if s.phase=="await_capacity":return "Ждёт места для эстафеты"
	if s.phase=="home":return "На базу"
	if s.phase=="collect":return "Перехват груза"
	if s.phase=="unload":return "Везёт лёд"
	if s.phase=="travel":return "В пути"
	return "Добыча"

func reclaim(s:Dictionary) -> void:
	if s.is_empty() or s.kind!=2 or not run.enabled("dispatch"):return
	var source:Dictionary=run.station(s.from)
	if source.is_empty():return
	s.active=false
	var kg:=S.move_stock(s.stock,source.stock,run.room(source))
	if kg>EPS:run.notify("На склад вернулось "+C.mass(kg))
	if S.weight(s.stock)>EPS:run.notify("Для остатка освободите место в контейнере","warn")
	else:
		s.travel=0.
		s.reversing=false
	s.busy=false

func line_speed()->float:
	return (6.+run.d.levels.line*2.)*run.amount("line_pulse")

func multiplier(s:Dictionary)->float:
	return run.amount("line_furnace") if feeders.has(s.id) else 1.

func can_receive(b:Dictionary)->bool:
	return not b.is_empty() and b.active and run.room(b)>EPS and (
		b.kind!=0 or not run.enabled("dispatch") or b.water<run.value("tank")-EPS)

func standby(s:Dictionary) -> bool:
	return s.get("standby",false) and run.enabled("line_hub")

func set_standby(s:Dictionary)->void:
	if s.is_empty() or s.kind!=2 or not run.enabled("line_hub"):return
	s.standby=not standby(s)

func _primary_free(s:Dictionary,k:int)->bool:
	for q in branches.get(s.from,[]):
		if q.id==s.id or not q.active or standby(q) or not (accepts(q)&(1<<k)):continue
		var b:Dictionary=addresses.get(q.to,{})
		if can_receive(b) and _room(b)>EPS:return true
	return false

func _eligible(line:Dictionary,source:Dictionary)->int:
	var mask:=accepts(line)
	if standby(line):
		for k in range(6):
			if mask&(1<<k) and source.stock[k]>EPS and _primary_free(line,k):
				mask&=~(1<<k)
	return mask

func _choices(s:Dictionary,k:int)->int:
	var peers:=1
	for q in branches.get(s.from,[]):
		if q.id==s.id or not q.active or not (accepts(q)&(1<<k)) or standby(q)!=standby(s):continue
		if S.weight(q.stock)>EPS or q.get("reversing",false):continue
		var b:Dictionary=addresses.get(q.to,{})
		if can_receive(b) and _room(b)>EPS:peers+=1
	return peers

func _alternate(s:Dictionary)->bool:
	if not run.enabled("line_hub"):return false
	for peer in branches.get(s.from,[]):
		if peer.id==s.id or not peer.active or available(s.stock,accepts(peer))<=EPS:continue
		var b:Dictionary=addresses.get(peer.to,{})
		if can_receive(b) and _room(b)>EPS:return true
	return false

func _load(s:Dictionary,a:Dictionary,b:Dictionary,dt:float) -> void:
	if not a.active or not can_receive(b):return
	var slots:=_room(b)
	if slots<=EPS:return
	var mask:=_eligible(s,a)
	if not mask:return
	s.travel=0.
	var batch:=minf(slots,run.value("line")*maxf(dt,s.length/line_speed()))
	# Делим запас между параллельными рабочими лентами по каждому сорту.
	# Резервный выход принимает только те сорта, которым некуда ехать.
	if branches[s.from].size()>1:
		for k in range(6):
			var flag:=1<<k
			if not (mask&flag) or a.stock[k]<=EPS:continue
			batch-=S.move_stock(a.stock,s.stock,minf(a.stock[k]/_choices(s,k),batch),flag)
			if batch<=EPS:break
	else:S.move_stock(a.stock,s.stock,batch,mask)
	inbound[b.id]=inbound.get(b.id,0.)+S.weight(s.stock)

func line_tick(s:Dictionary,dt:float) -> void:
	var a:Dictionary=addresses.get(s.from,{})
	var b:Dictionary=addresses.get(s.to,{})
	s.busy=false
	if a.is_empty() or b.is_empty():return
	var step:=dt*line_speed()/maxf(s.length,.1)
	var kg:=S.weight(s.stock)
	if kg>EPS and not s.get("reversing",false) and not can_receive(b) and _alternate(s):
		# При отказе в пути партия едет назад к развилке. Лёд хранится
		# на этой же ленте, включая сохранение в середине разворота.
		s.reversing=true
		inbound[b.id]=maxf(0.,inbound.get(b.id,0.)-kg)
		s.reroutes=s.get("reroutes",0)+1
	if s.get("reversing",false):
		s.travel=maxf(.0,s.travel-step)
		s.busy=s.travel>0.
		if not s.busy:
			S.move_stock(s.stock,a.stock,run.room(a))
			if S.weight(s.stock)<=EPS:s.reversing=false
			# Развилка разгружает в соседнюю ленту даже при полном складе.
			elif a.active:
				for peer in branches.get(s.from,[]):
					if peer.id==s.id or not peer.active or S.weight(peer.stock)>EPS or peer.get("reversing",false):continue
					var end:Dictionary=addresses.get(peer.to,{})
					if not can_receive(end):continue
					var capacity:=minf(_room(end),run.value("line")*maxf(dt,peer.length/line_speed()))
					var moved:=S.move_stock(s.stock,peer.stock,capacity,accepts(peer))
					if moved>EPS:
						peer.travel=0.
						inbound[end.id]=inbound.get(end.id,0.)+moved
				if S.weight(s.stock)<=EPS:s.reversing=false
				elif can_receive(b):s.reversing=false
		return
	if kg>EPS:
		s.travel=minf(1.,s.travel+step)
		if s.travel>=1. and can_receive(b):
			var delivered:=S.move_stock(s.stock,b.stock,run.room(b))
			inbound[b.id]=maxf(0.,inbound.get(b.id,0.)-delivered)
			if delivered>EPS:s.delivered=s.get("delivered",0.)+delivered
		kg=S.weight(s.stock)
	if kg<=EPS:_load(s,a,b,dt)
	s.busy=S.weight(s.stock)>EPS and s.travel<1.

func depot_key(device:Dictionary)->int:
	if device.has("vehicle"):return -100-device.kind
	return device.get("id",-1)

func decks()->Array:
	var list:=[]
	if run.d.get("permits",{}).get("deck",false) and run.enabled("dispatch"):
		for v in run.d.vehicles:
			if v.kind>=4 and v.kind!=run.d.riding and v.active and v.kind!=run.d.get("shift",{}).get("kind",-1):
				list.append(v)
	return list

func _receivers()->Array:
	if run.d.get("permits",{}).get("deck",false):
		return run.d.stations+decks()
	return run.d.stations

func _accepts_robot(receiver:Dictionary,kind:int)->bool:
	if receiver.has("vehicle"):
		return true # В _receivers попадают только доступные платформы.
	return receiver.active and (receiver.kind==0 or (receiver.kind==1 and kind!=4))

func drop_space(receiver:Dictionary)->float:
	if run.enabled("relay_seek") and not can_receive(receiver):return 0.
	return run.intake_space(receiver)

func relay_intake(point:Vector3,radius:float)->RelayIntake:
	var result:=RelayIntake.MISSING
	for receiver in _receivers():
		if not _accepts_robot(receiver,3) or point.distance_to(receiver.pos)>radius:continue
		result=RelayIntake.FULL
		var space:=drop_space(receiver)
		if run.enabled("relay_seek"):
			space-=inbound.get(depot_key(receiver),0.)
		if space>EPS:return RelayIntake.READY
	return result

func best_drop(bot:Dictionary) -> Dictionary:
	var max_dist:float=run.amount("relay_link")
	var target:Dictionary={}
	var amount:=S.weight(bot.stock)
	var best:=INF
	for b in _receivers():
		if not _accepts_robot(b,bot.kind):continue
		var address:=depot_key(b)
		var distance:float=bot.pos.distance_to(b.pos)
		if distance>max_dist:continue
		var room:=drop_space(b)
		if room<=EPS:continue
		# Удерживаем адрес на последних метрах, пока приёмник может
		# принять партию. Малая флуктуация очереди не разворачивает борт.
		var score:=distance
		if bot.get("destination",-1)==address:score-=minf(8.,distance*.5)
		if run.enabled("relay_seek"):
			var exclude:=amount if address==bot.get("destination",-1) else 0.
			var booked:=maxf(0.,inbound.get(address,0.)-exclude)
			var free:=maxf(0.,room-booked)
			var shortage:=maxf(.0,amount-free)/maxf(1.,amount)
			score+=shortage*max_dist+minf(150.,booked*.18)
			if b.kind==0 and b.water>=run.value("tank")-.001:score+=max_dist
		if score<best:
			target=b
			best=score
	return target

func reserve(bot:Dictionary,b:Dictionary) -> void:
	var prev:int=bot.get("destination",-1)
	var next:=depot_key(b)
	if prev==next:return
	var kg:=S.weight(bot.stock)
	if prev!=-1:inbound[prev]=maxf(0.,inbound.get(prev,0.)-kg)
	if next!=-1:inbound[next]=inbound.get(next,0.)+kg
	bot.destination=next

func redirect(bot:Dictionary) -> void:
	if not run.enabled("relay_team") or bot.zone<0:return
	var pick:int=-1
	var shortest:=INF
	for k in range(bot.zone,bot.zone+bot.reach):
		if run.clear_fraction(k)>=1.:continue
		var owners:Array=targets.get(k,[])
		if not owners.is_empty() and owners.min()!=bot.id:continue
		if k==bot.target:
			if owners.is_empty():targets[k]=[bot.id]
			return
		var dist:float=absf(-20.*k-bot.pos.z)
		if dist<shortest:
			pick=k
			shortest=dist
	if pick>=0:
		if targets.has(bot.target):targets[bot.target].erase(bot.id)
		bot.target=pick
		targets[pick]=[bot.id]

func pump(v:Dictionary) -> void:
	if not run.enabled("line_pump") or S.weight(v.stock)<EPS:return
	var range_m:float=run.amount("line_pump")
	var dest:Dictionary={}
	for p in run.d.stations:
		if p.kind>1 or not can_receive(p) or p.pos.x*v.pos.x<0.:continue
		var dist:float=v.pos.distance_to(p.pos)
		if dist<range_m:
			range_m=dist
			dest=p
	if dest.is_empty():return
	var kg:=S.move_stock(v.stock,dest.stock,run.room(dest))
	if kg>EPS:
		run.d.trips+=1
		dest.pumped=dest.get("pumped",0.)+kg

