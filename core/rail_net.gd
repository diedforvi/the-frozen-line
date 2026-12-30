extends RefCounted
## Отправки по грузовой стрелке. Целостность цепи проверяется до оплаты.
## Сортировка работает при взятии партии. Уже взятый лёд не меняется.
const S=preload("res://core/session.gd")
const C=preload("res://core/catalog.gd")
const ALL=63
const EPS=.000001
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
			inbound[s.to]=inbound.get(s.to,0.)+S.weight(s.stock)
		elif s.kind>=3 and s.active:
			if s.phase in ["unload","blocked"] and s.get("destination",-1)>=0:
				inbound[s.destination]=inbound.get(s.destination,0.)+S.weight(s.stock)
			elif s.phase in ["work","travel"] and s.kind!=4:
				if not targets.has(s.target):targets[s.target]=[]
				targets[s.target].append(s.id)

func jump_valid(src:int,dst:int) -> String:
	index()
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
	if s.phase=="done":return "Зона чиста"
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
				if line.active and available(s.stock,accepts(line))>EPS:return "Передача"
			return "Проверьте фильтры лент"
		2:
			var a:Dictionary=addresses.get(s.from,{})
			var b:Dictionary=addresses.get(s.to,{})
			if a.is_empty() or b.is_empty():return "Нет связи"
			if not b.active:return "Приёмник выключен"
			if run.room(b)<EPS:return "Приёмник полон"
			if S.weight(s.stock)>EPS:return "Лёд в пути" if s.travel<1. else "Разгрузка"
			if not a.active:return "Источник выключен"
			if not accepts(s):return "Все сорта отключены"
			if S.weight(a.stock)<=EPS:return "Пустой источник"
			if available(a.stock,accepts(s))<=EPS:return "Нет нужного сорта"
			return "Забирает груз"
		4:
			if not accepts(s) and S.weight(s.stock)<EPS:return "Все сорта отключены"
			if s.phase=="waiting":return "Нет груза в зоне"
	if s.phase=="blocked":return "Нужен свободный приёмник"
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
	else:s.travel=0.
	s.busy=false

func line_tick(s:Dictionary,dt:float) -> void:
	var a:Dictionary=addresses.get(s.from,{})
	var b:Dictionary=addresses.get(s.to,{})
	s.busy=false
	if a.is_empty() or b.is_empty():return
	var speed:float=(6.+run.d.levels.line*2.)*run.amount("line_pulse")
	var kg:=S.weight(s.stock)
	if kg>EPS:
		s.travel=minf(1.,s.travel+dt*speed/maxf(s.length,.1))
		if s.travel>=1. and b.active:
			var delivered:=S.move_stock(s.stock,b.stock,run.room(b))
			inbound[b.id]=maxf(0.,inbound.get(b.id,0.)-delivered)
			if delivered>EPS:s.delivered=s.get("delivered",0.)+delivered
		kg=S.weight(s.stock)
	if kg<=EPS and a.active and b.active:
		var slots:=_room(b)
		var mask:=accepts(s)
		if slots>EPS and mask>0:
			s.travel=0.
			var rate:float=run.value("line")
			var batch:=minf(slots,rate*maxf(dt,s.length/speed))
			# Делим запас между подходящими выходами. Закрытая ветка не
			# резервирует груз. Для каждого сорта список выходов свой.
			if branches[s.from].size()>1:
				for k in range(6):
					var flag:=1<<k
					if not mask&flag or a.stock[k]<=EPS:continue
					var choices:=1
					for q in branches[s.from]:
						if q.id==s.id or not q.active or not accepts(q)&flag or S.weight(q.stock)>EPS:continue
						if addresses[q.to].active and _room(addresses[q.to])>EPS:choices+=1
					var piece:=S.move_stock(a.stock,s.stock,minf(a.stock[k]/choices,batch),flag)
					batch-=piece
					if batch<=EPS:break
			else:
				S.move_stock(a.stock,s.stock,batch,mask)
			kg=S.weight(s.stock)
			inbound[b.id]=inbound.get(b.id,0.)+kg
	s.busy=kg>EPS and s.travel<1.

func best_drop(bot:Dictionary) -> Dictionary:
	var max_dist:float=run.amount("relay_link")
	var target:Dictionary={}
	var amount:=S.weight(bot.stock)
	var best:=INF
	for b in run.d.stations:
		if not b.active or b.kind>1 or (b.kind==1 and bot.kind==4):continue
		var distance:float=bot.pos.distance_to(b.pos)
		if distance>max_dist:continue
		var room:float=run.room(b)
		if room<=.001:continue
		var score:=distance
		if run.enabled("relay_seek"):
			var exclude:=amount if b.id==bot.get("destination",-1) else 0.
			var booked:=maxf(0.,inbound.get(b.id,0.)-exclude)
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
	var next:int=b.get("id",-1)
	if prev==next:return
	var kg:=S.weight(bot.stock)
	if prev>=0:inbound[prev]=maxf(0.,inbound.get(prev,0.)-kg)
	if next>=0:inbound[next]=inbound.get(next,0.)+kg
	bot.destination=next

func redirect(bot:Dictionary) -> void:
	if not run.enabled("relay_team") or bot.zone<0:return
	var pick:int=-1
	var shortest:=INF
	for k in range(bot.zone,bot.zone+bot.reach):
		if run.clear_fraction(k)>=1.:continue
		var owners:Array=targets.get(k,[])
		if not owners.is_empty() and owners.min()!=bot.id:continue
		if k==bot.target:return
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
		if p.kind>1 or not p.active or run.room(p)<=.001:continue
		var dist:float=v.pos.distance_to(p.pos)
		if dist<range_m:
			range_m=dist
			dest=p
	if dest.is_empty():return
	var kg:=S.move_stock(v.stock,dest.stock,run.room(dest))
	if kg>EPS:run.d.trips+=1

