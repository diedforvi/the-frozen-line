extends RefCounted
## Рабочие районы. До проверки напряжения открыт борт, дверь и крыша.
## Под напряжением остаётся короткий участок у головной сцепки.
## Индекс вагона начинается с нуля, ends содержит видимые номера.
const END:=[6,43,107,151,209,255,320,369,433,487,500]
const LAST:=10
const PARTS:=[[],[6,20],[],[109,126],[179,202],[235,249],[257,284],[343],[382],[461],[]]
const TITLES:=[
	"Первое включение","Звонок из ресторана","Узловая почта",
	"Дорога домой","Ответ с моста","Два путевых листа",
	"Под снегом","Папа на линии","Пропущенная минута","По краям кадра",
	"Встречающие"]
const OBJECTS:={
	109:"Кассета с негативом",126:"Проявочная машина",179:"Лента механика",202:"Ключ обходчика",
	235:"Два фидера",249:"Путевые листы",257:"Излучатель",284:"Самописец",343:"Связь с убежищем",
	382:"Бортовая запись",461:"Проекционная будка"}
## Год относится к порядку первого ответа, а не к номеру вагона.
const POSTS:=[0,6,20,31,52,65,84,99,109,126,148,179,193,202,235,249,257,280,284,319,343,352,382,409,438,461,486]
const LIMIT:=-7.65
# Сохраняем вариант впервые открытой страницы. Сам текст принадлежит
# сценарию и не копируется в файл вместе с каждой партией.
const REPLIES:={"meet":["counter","call"],"picture":["bus"],"lift":["early"],
	"jack":["known","intro"],"exit":["called"]}

static func fresh()->Dictionary:
	return {"version":1,"done":0,"pieces":{},"held":{},"visits":[],"route":[],
		"route_choice":-1,"route_page":0,"review":-1,"retake":{},"still":.0,"first":-1,"posts":[],"queued":[],"side":-1,"board":{},"stage_help":{},"mistakes":{},
		"base":{},"at":-1,"focus":-1,"sample":-1,"received":-1,"offline":false,"shown":-1,"pending":-1,
		"early":false,"drive":false,"doors":false,"ending":0,"credits":false,
		"old_run":false,"returned":false,"screen":"","rescue":{},"call_done":false,"flipped":false,"tip":false}

static func valid(v:Dictionary)->bool:
	if not v.has("line"):return true
	var a:Variant=v.line
	if not a is Dictionary or a.get("version")!=1:return false
	var replies:Variant=a.get("replies",{})
	if not replies is Dictionary or replies.size()>REPLIES.size():return false
	for k in replies:
		if not REPLIES.has(k) or not replies[k] is String:return false
		if replies[k]!="" and replies[k] not in REPLIES[k]:return false
	for key in ["done","at","first","side","focus","pending","shown","ending"]:
		if not a.get(key) is int:return false
	if a.done<0 or a.done>7 or (a.done>0 and not v.exchange):return false
	if a.first not in [-1,0,1] or a.side not in [-1,0,1,2] or a.at< -1 or a.at>=500:return false
	for key in ["offline","early","drive","doors","old_run","returned","credits"]:
		if not a.get(key) is bool:return false
	if a.has("gate_memory") and (not a.doors or a.gate_memory not in ["early","arrival","late"]):return false
	for flag in ["call_done","flipped","tip"]:
		if a.has(flag) and not a[flag] is bool:return false
	if not a.get("route_choice",-1) is int or not a.get("route_page",0) is int:return false
	if not a.get("review",-1) is int or a.get("review",-1)< -1 or a.get("review",-1)>10:return false
	if not a.get("retake",{}) is Dictionary or not a.get("rescue",{}) is Dictionary:return false
	if not (a.get("still",.0) is float or a.get("still",.0) is int) or not is_finite(a.get("still",.0)) or a.get("still",.0)<.0 or a.get("still",.0)>10.:return false
	if a.get("screen","") not in ["","call","route","replay","record","archive","contact","solve","gates","rescued","feed","last","result","sample"]:return false
	for key in ["sample","received"]:
		if not a.get(key,-1) is int or (a.get(key,-1)!=-1 and a[key] not in OBJECTS):return false
	if not a.get("result",3) is int or a.get("result",3)<3 or a.get("result",3)>9:return false
	for key in ["board","base","stage_help","mistakes","pieces","held"]:
		if not a.get(key) is Dictionary:return false
	if not a.base.is_empty():
		var memory:Dictionary=a.base
		if not memory.get("car") is int or memory.car<0 or memory.car>=500:return false
		if not memory.get("vehicle") is int or memory.vehicle< -1 or memory.vehicle>32:return false
		for field in ["yaw","pitch"]:
			if not memory.get(field) is float or not is_finite(memory[field]):return false
		if memory.vehicle>=0 and (not memory.get("position") is Vector3 or not memory.position.is_finite()):return false
		if memory.has("route"):
			if not memory.route is Dictionary:return false
			if not memory.route.get("clearing") is bool or not memory.route.get("target") is int or memory.route.target<0 or memory.route.target>=500:return false
	for key in ["visits","route","posts","queued"]:
		if not a.get(key) is Array:return false
	if a.posts.size()+a.queued.size()>POSTS.size() or a.visits.size()>10:return false
	var seen:={}
	for j in a.posts+a.queued:
		if not j is int or j not in POSTS or seen.has(j):return false
		seen[j]=true
	if not a.posts.is_empty() and (a.posts[0]!=0 or not v.panel):return false
	for k in a.pieces:
		if k not in OBJECTS or not a.pieces[k] is bool:return false
	for k in a.held:
		if not k is int or k<0 or k>=500 or not a.held[k] is bool:return false
	var log:={}
	for k in a.visits:
		if not k is Dictionary or not k.get("stage") is int or not k.get("clear") is int:return false
		if k.stage<0 or k.stage>=10 or log.has(k.stage) or k.clear<0 or k.clear>500:return false
		log[k.stage]=true
	for key in ["stage_help","mistakes"]:
		for k in a[key]:
			if not k is int or not a[key][k] is int or a[key][k]<0:return false
	return true

static func step(d:Dictionary)->int:
	var v:Dictionary=d.chapter
	if not v.panel:return 0
	if not v.answer:return 1
	if not v.exchange:return 2
	return 3+int(v.get("line",{}).get("done",0))

static func limit(d:Dictionary)->int:
	if d.won:return 500
	return END[step(d)]

static func locked(d:Dictionary,i:int)->bool:
	return i>=0 and i<500 and i>=limit(d) and d.progress.get(i,.0)<1.

static func waiting(d:Dictionary,i:int)->bool:
	return locked(d,i) and (d.chapter.line.held.has(i) or i==499 and d.chapter.crew_hold)

static func set_wait(d:Dictionary,i:int)->void:
	var a:Dictionary=d.chapter.line
	if not locked(d,i) or a.held.has(i):return
	a.held[i]=true
	a.pending=step(d)

static func at(i:int)->Vector3:
	var z:float={109:3.26,126:7.47,179:2.08,202:7.44,235:3.28,249:7.51,257:3.26,284:2.09,343:7.52,382:3.21,461:7.43}.get(i,5.8)
	return Vector3(1.724,1.56 if z>5. else 1.77,z-i*20.)

static func obstruction(i:int,ice)->Vector3:
	if ice.is_clear():return Vector3.ZERO
	var p:=at(i)
	if not ice.intersects_box(AABB(p-Vector3(.1,.085,.12),Vector3(3.96,.17,.24))):return Vector3.ZERO
	var contact:Vector3=ice.contact_point()
	return contact if contact.is_finite() else p

static func missing(d:Dictionary)->Array:
	var v:Dictionary=d.chapter
	var need:=[]
	var n:=step(d)
	if n==7 and (v.line.call_done or v.line.drive and v.line.pieces.has(249)):return need
	if n==0:return need if v.ribbon else [0]
	if n==1:
		for i in [6,20]:
			if not v.trace.has(i):need.append(i)
	elif n==2:
		if not v.trace.has(52) and not v.trace.has(65):need.append(52)
	else:
		for i in PARTS[n]:
			if not v.line.pieces.has(i):need.append(i)
	return need

static func ready(d:Dictionary)->bool:
	return step(d)<LAST and missing(d).is_empty()

static func next(d:Dictionary)->int:
	var list:=missing(d)
	if not list.is_empty():
		var pin:int=d.chapter.line.focus
		return pin if pin in list else list[0]
	var n:=step(d)
	if n<3:return [0,31,99][n]
	if n==LAST:return 499
	return PARTS[n][-1]

static func title(d:Dictionary)->String:
	var n:=step(d)
	if n==LAST:return "Ключ в кабине № 500" if d.cleared==500 else "Состав к отправке"
	var m:=missing(d)
	if m.is_empty():return TITLES[n]
	if n>=3:return "№ %03d   ·   %s"%[next(d)+1,OBJECTS[next(d)]]
	return TITLES[n]

static func _light(d:Dictionary,i:int)->void:
	if i not in POSTS:return
	var v:Dictionary=d.chapter
	var a:Dictionary=v.line
	if a.posts.has(i) or a.queued.has(i):return
	if i==0 and not v.panel:return
	if not v.panel or (i==235 and a.first<0):
		a.queued.append(i)
		return
	a.posts.append(i)

static func flush(d:Dictionary,all_posts:=false)->void:
	if not d.chapter.panel:return
	var a:Dictionary=d.chapter.line
	_light(d,0)
	var old:Array=a.queued.duplicate()
	a.queued.clear()
	for i in old:_light(d,i)
	if all_posts:
		for i in POSTS:_light(d,i)

static func collect(d:Dictionary,i:int,crew:bool,silent:=false)->void:
	var a:Dictionary=d.chapter.line
	if i not in OBJECTS or a.pieces.has(i):return
	a.pieces[i]=crew
	if i==a.focus:
		if d.get("marker",-1)==i:d.marker=-1
		a.focus=-1
	_light(d,i)
	if not silent:
		a.received=i
		if i in PARTS[step(d)]:a.pending=step(d)

static func probe(d:Dictionary,i:int,ice,source:String,silent:=false)->void:
	if i not in OBJECTS or d.chapter.line.pieces.has(i):return
	if obstruction(i,ice)==Vector3.ZERO:collect(d,i,source not in ["player","wave"],silent)

static func at_clear(d:Dictionary,i:int,source:String)->void:
	collect(d,i,source not in ["player","wave"])
	_light(d,i)
	if step(d)<LAST and i+1==limit(d):d.chapter.line.pending=step(d)

static func record(d:Dictionary,n:int)->void:
	var a:Dictionary=d.chapter.line
	for past in a.visits:
		if past.stage==n:return
	a.visits.append({"stage":n,"clear":int(d.cleared),"time":d.elapsed,"car":clampi(roundi(-d.player.z/20.),0,499)})
	a.pending=-1
	a.shown=-1
	a.received=-1
	a.focus=-1
	for i in a.held.keys():
		if not locked(d,i):a.held.erase(i)
	flush(d,n==9)
	if n==9:d.chapter.crew_hold=false

## Вариант рассказа закрепляется в момент открытия. Для прежней партии
## доступны флаг раннего открытия и та фраза, которую показала бы 1.5.0.
static func gate_memory(a:Dictionary)->String:
	if a.has("gate_memory"):return a.gate_memory
	if a.early:return "early"
	return "arrival" if a.done<6 else "late"

static func migrate(d:Dictionary)->void:
	var v:Dictionary=d.chapter
	var imported:bool=not v.has("line")
	if imported:v.line=fresh()
	else:v.line.merge(fresh(),false)
	var a:Dictionary=v.line
	if imported:
		a.old_run=d.won
		flush(d)
		for i in d.progress:
			if d.progress[i]>=1.:
				collect(d,i,true,true)
				_light(d,i)
		if d.won:
			# Уже выполненный пуск не требуется доказывать заново.
			a.doors=true
		elif d.cleared>=limit(d):a.pending=step(d)
	if a.doors and not a.has("gate_memory"):
		a.gate_memory=gate_memory(a)
	if step(d)==LAST or d.won:v.crew_hold=false
	if imported and v.crew_hold and locked(d,499):a.held[499]=true


## В обеих половинах стоят штатные ящики связи. Рубильник в Заречье
## добавляет к ним работу почтового тракта либо подогрев трёх соседних
## секций с каждой стороны. Обе ветви можно включить, ответ всегда один.
static func drop_at(d:Dictionary,p:Vector3)->int:
	var a:Dictionary=d.chapter.line
	if a.side not in [0,2]:return -1
	var radius:=8.4 if d.riding>=0 else 2.85
	for i in a.pieces:
		if i<235:continue
		var delta:Vector3=p-at(i)
		delta.y*=.54
		if p.x>=1.55 and delta.length_squared()<=radius*radius:return i
	return -1

static func warm(d:Dictionary,i:int)->bool:
	if i<232 or d.chapter.line.side not in [1,2]:return false
	for j in d.chapter.line.pieces:
		if j>=235 and absi(i-j)<=3:return true
	return false

static func gaps(d:Dictionary)->Array:
	# Фотолента открывает виды уже посещённого пути. Один маркер
	# не раскрывает адреса или решения других заданий.
	var items:=[]
	for i in mini(int(d.best)+1,limit(d)):
		if d.progress.get(i,.0)<1.:items.append(i)
	return items
