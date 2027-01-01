extends RefCounted
## Отметки следователя принадлежат конкретному сохранению. Ни свет
## служебной шины, ни буксировка, ни синяя отметка обхода не считаются
## личным действием у щитка. Индексы в данных, как у поезда, от нуля.

const Cuts=preload("res://story/sequence.gd")
const RouteLine=preload("res://core/route_line.gd")
const LineWork=preload("res://core/line_work.gd")
const Wire=preload("res://core/wire.gd")
const Catalog=preload("res://core/catalog.gd")
const Jobs=preload("res://core/work_orders.gd")
const MAIL:=0
const RESTAURANT:=31
const ENGINE:=499
const NOSE:=-7.65
const POST:=Vector3(1.59,2.0,5.8)
const CLIPS:=["intro","switch","phone","exchange"]
const CALLS:=["safe","catch","water","wheels","board","far","local","quiet","early","complete","legacy","prefix","line","hold","approach","memo","fault","letter","red","closed","found","load","fork","green","wood","tape","record","open","failed","late","lead"]
const COURSE:=[
	"Звонок из квартиры",
	"Тонкий край",
	"Дальний провод",
	"Узловая почта"
]

static func fresh()->Dictionary:
	return {"line":RouteLine.fresh(),"v":2,"trace":{},"pick":-1,"fork":false,"bypass":false,"exchange":false,"misses":0,"console":false,
		"phone_help":false,"contact_help":false,"receiver":-1,"reaction":.0,"advice":false,"legacy":false,"introduced":false,"skipped":[],
		"phone_hint":0,"contact_hint":0,"tape_mark":0,
		"ribbon":false,"helped":false,"panel":false,"answer":false,
		"near":false,"visited":false,"first_log":[],"spots":{},
		"film":{},"radio":[],"heard":{},"cursor":.0,"echoes":[],"pending":{},
		"pinned":true,"return_to":-1,"parked":-1,"beacon":-1,"resume_order":-1,
		"crew_hold":false,"edge":false,"dialled":false}

static func _number(x:Variant,limit:float)->bool:
	return typeof(x) in [TYPE_FLOAT,TYPE_INT] and is_finite(x) and x>=0. and x<=limit

static func valid(v:Variant)->bool:
	if not v is Dictionary or v.get("v",0) not in [1,2]:return false
	if not RouteLine.valid(v):return false
	if v.has("line"):
		var a:Dictionary=v.line
		for job in ["board","rescue","retake"]:
			var b:Dictionary=a.get(job,{})
			if not LineWork.good(b):return false
			if b.is_empty():continue
			if job=="rescue" and b.n!=7:return false
			if job=="board" and b.n!=10 and (b.n==7 or b.n!=3+a.done):return false
		if a.get("screen","")=="replay" and not a.get("retake",{}).is_empty():
			var n:int=a.retake.n
			if n==10 and not a.credits:return false
			if n<10 and n>=3+a.done and not (n==7 and a.call_done):return false
	if v.v==2:
		if not v.get("trace") is Dictionary:return false
		if not v.get("pick",-1) is int or v.get("pick",-1) not in [-1,52,65]:return false
		for i in v.trace:
			if not i is int or i not in Wire.BAYS or not v.trace[i] is bool:return false
		for k in ["fork","bypass","exchange","console","phone_help","contact_help","advice"]:
			if not v.get(k) is bool:return false
		for device in ["phone","contact"]:
			var key:String=device+"_hint"
			if not v.has(key):continue # Партии 1.4 сохраняли только флажок указателя.
			if not v[key] is int or v[key] not in [0,1,2]:return false
			if v[device+"_help"] and v[key]!=2:return false
		if not v.get("tape_mark",0) is int or v.get("tape_mark",0) not in [0,1,2]:return false
		if not v.get("receiver") is int or v.receiver not in [-1,0,1]:return false
		if not v.get("misses") is int or v.misses<0 or not _number(v.get("reaction"),15.):return false
		if v.fork and not v.trace.has(Wire.FUSE) or v.bypass and not v.trace.has(Wire.PINE):return false
		if v.answer and not Wire.whole(v):return false
		if v.exchange and (not v.answer or not Wire.branch(v) or v.receiver!=1):return false
	for key in ["legacy","introduced","ribbon","helped","panel","answer","near","visited","pinned","crew_hold","edge","dialled"]:
		if not v.get(key) is bool:return false
	if not v.get("return_to") is int or v.return_to< -1 or v.return_to>ENGINE:return false
	var parked:Variant=v.get("parked",-1)
	if not parked is int or parked< -1 or parked>=Catalog.VEHICLES.size() or (parked>=0 and v.return_to<0):return false
	var beacon:Variant=v.get("beacon",-1)
	if not beacon is int or beacon< -1 or beacon>=Catalog.VEHICLES.size():return false
	var order:Variant=v.get("resume_order",-1)
	if not order is int or order< -1 or order>=Jobs.TASKS.size():return false
	for key in ["skipped","first_log","radio"]:
		if not v.get(key) is Array:return false
	if not v.get("heard") is Dictionary or not v.get("spots") is Dictionary:return false
	if not _number(v.get("cursor",.0),60.):return false
	if v.radio.size()>CALLS.size() or v.skipped.size()>CLIPS.size():return false
	for k in v.radio:
		if k not in CALLS:return false
	for k in v.skipped:
		if k not in CLIPS:return false
	if not v.get("echoes",[]) is Array or not v.get("pending",{}) is Dictionary:return false
	if v.get("echoes",[]).size()>CALLS.size():return false
	for k in v.get("echoes",[]):
		if k not in CALLS or not v.heard.has(k):return false
	for k in v.get("pending",{}):
		if k not in v.radio or not _number(v.pending[k],60.):return false
	if v.answer and not v.panel or v.panel and not v.ribbon:return false
	if v.panel!=(v.first_log==[MAIL]):return false
	var f:Variant=v.get("film")
	if not f is Dictionary:return false
	if f.is_empty():return true
	if f.get("id","") not in CLIPS or not f.get("replay") is bool:return false
	if not f.get("dial") is bool or not f.get("fast") is bool:return false
	if not f.get("shot") is int or f.shot<0 or f.shot>=Cuts.FILMS[f.id].size():return false
	if not _number(f.get("time"),90.):return false
	if not f.get("single",false) is bool or not f.get("read",false) is bool:return false
	if f.get("read",false) or f.get("single",false):
		if f.id!="intro" or Cuts.FILMS.intro[f.shot]!="boxes":return false
		if f.get("single",false) and (not f.replay or not f.get("read",false)):return false
	if f.id=="phone" and not v.panel or f.id=="switch" and not v.ribbon:return false
	if v.v==2 and f.id=="phone" and not Wire.connected(v):return false
	if f.id=="exchange" and (v.v!=2 or not v.answer or not Wire.branch(v) or v.receiver!=1):return false
	if f.replay and not watched(v,f.id):return false
	return true

static func migrate(d:Dictionary,old:bool)->void:
	var v:Dictionary=d.chapter
	if old:
		v.legacy=true
		v.introduced=true
		v.skipped.append("intro")
		# В старой игре уже оплаченные действия остаются оплаченными.
		# Обычное питание вагона не выполняет действие героя.
		var first:Dictionary=d.cars.get(MAIL,{})
		if d.progress.get(MAIL,.0)>=1. or first.get("switched",false) or first.get("open",false):
			v.ribbon=true
			v.helped=true
		if d.sold>0.:v.heard.water=true
		if d.progress.get(MAIL,.0)>=1.:v.heard.board=true
		v.pinned=not d.won
		if not d.won:offer(d,"legacy")
	if not v.has("resume_order"):v.resume_order=-1
	if not v.has("parked"):v.parked=-1
	if not v.has("beacon"):v.beacon=-1
	if not v.has("cursor"):v.cursor=.0
	if not v.has("echoes"):v.echoes=[]
	if not v.has("pending"):v.pending={}
	if not v.has("pick"):v.pick=-1
	# До 1.5 игрок просил только показать место. Открываем вопрос,
	# а раскрытие ответа оставляем на его усмотрение. Ошибки здесь
	# не учитываются. Уже начатый или пройденный эпизод не прерываем.
	for device in ["phone","contact"]:
		if not v.has(device+"_hint"):
			v[device+"_hint"]=1 if v.get(device+"_help",false) else 0
			v[device+"_help"]=false
	if not v.has("tape_mark"):
		v.tape_mark=Wire.CALL_MARK if v.get("exchange",false) or v.film.get("id","")=="exchange" else 0
	var upgrade:bool=v.v<2
	if upgrade:
		v.merge(fresh(),false)
		v.v=2
		# В 1.3 звонок был законным и без осмотра двух муфт. Нельзя
		# прервать услышанный ответ или отозвать его при повторе.
		if v.answer or v.film.get("id","")=="phone":
			v.trace[Wire.LETTER]=true
			v.trace[Wire.FUSE]=true
		if v.answer:
			dismiss(v,["complete"])
			if not d.won and d.assignment<0:v.pinned=true
			if not d.won:offer(d,"lead")
		elif v.panel and not Wire.whole(v):offer(d,"fault")
	if old or upgrade:
		for i in Wire.BAYS:
			if d.progress.get(i,.0)>=1.:v.trace[i]=true
	if old or upgrade:v.erase("line")
	RouteLine.migrate(d)

static func watched(v:Dictionary,id:String)->bool:
	match id:
		"intro":return v.introduced
		"switch":return v.panel
		"phone":return v.answer
		"exchange":return v.exchange
	return false

static func offer(d:Dictionary,id:String)->void:
	var v:Dictionary=d.chapter
	if id not in CALLS or v.heard.has(id) or v.radio.has(id):return
	v.radio.append(id)

static func dismiss(v:Dictionary,ids:Array)->void:
	if not v.radio.is_empty() and v.radio.front() in ids:v.cursor=.0
	for k in ids:
		v.pending.erase(k)
		v.radio.erase(k)

static func target(d:Dictionary)->int:
	return Wire.next(d)

# У дела и нарядов одна активная подсказка. За время вылазки
# игрок может закончить прежний наряд или выбрать другой.
static func track(d:Dictionary,on:bool)->void:
	var v:Dictionary=d.chapter
	v.pinned=on and not v.exchange
	if v.pinned:
		if d.assignment>=0:
			v.resume_order=d.assignment
			d.assignment=-1
	else:
		var old:int=v.get("resume_order",-1)
		if d.assignment<0 and Jobs.next(d,old)>=0:d.assignment=old
		v.resume_order=-1

static func step(d:Dictionary)->int:
	return RouteLine.step(d)

static func limit(d:Dictionary)->int:
	return RouteLine.limit(d)

static func locked(d:Dictionary,i:int)->bool:
	return RouteLine.locked(d,i)

static func waiting(d:Dictionary,i:int)->bool:
	return RouteLine.waiting(d,i)

static func held(d:Dictionary)->bool:
	return locked(d,ENGINE)

static func may_start(d:Dictionary)->bool:
	return d.won or step(d)==RouteLine.LAST

static func at_post(d:Dictionary)->bool:
	return Wire.connected(d.chapter) and not d.chapter.answer

# У цели личного выезда общее задание про чемодан только мешает.
static func visiting(d:Dictionary,i:int)->bool:
	var v:Dictionary=d.chapter
	return i in [0,31,99] and not v.exchange and d.assignment<0 and (v.pinned or v.return_to>=0) and target(d)==i

static func objective(d:Dictionary)->String:
	return RouteLine.title(d) if d.chapter.exchange else Wire.route_hint(d)

static func _energise(d:Dictionary)->void:
	var v:Dictionary=d.chapter
	if not v.panel or v.answer:return
	if Wire.whole(v):
		dismiss(v,["fault","open","early"])
		offer(d,"closed")
	else:offer(d,"fault")

static func expose(d:Dictionary,i:int,source:String,silent:=false)->void:
	var v:Dictionary=d.chapter
	if v.trace.has(i) or i not in Wire.BAYS:return
	var crew:=source not in ["player","wave"]
	v.trace[i]=crew
	if i==d.marker and i in Wire.POINTS and v.pinned and d.assignment<0:d.marker=-1
	if silent or v.exchange:return
	if i in [Wire.LETTER,Wire.FUSE] and not v.answer:
		if crew:offer(d,"found")
		else:offer(d,"letter" if i==Wire.LETTER else "red")
		_energise(d)
	elif i in [Wire.GARDEN,Wire.PINE] and v.answer:
		dismiss(v,["fork","late"])
		offer(d,"green" if i==Wire.GARDEN else "wood")

static func probe(d:Dictionary,i:int,ice,source:String,silent:=false)->void:
	RouteLine.probe(d,i,ice,source,silent)
	if i not in Wire.BAYS or d.chapter.trace.has(i):return
	if Wire.obstacle(i,ice)==Vector3.ZERO:expose(d,i,source,silent)

static func note_edge(d:Dictionary,helped:bool)->void:
	var v:Dictionary=d.chapter
	if v.ribbon:return
	v.ribbon=true
	v.helped=helped
	# Не посылать обратно к уже найденному кончику ленты.
	var missed:bool="prefix" in v.radio and v.cursor<4.
	if "prefix" in v.radio:
		dismiss(v,["prefix"])
		v.heard.prefix=true
	offer(d,"catch" if helped else "safe")
	if missed:offer(d,"memo")

static func set_hold(d:Dictionary)->void:
	if d.chapter.crew_hold:return
	d.chapter.crew_hold=true
	offer(d,"hold")

static func at_clear(d:Dictionary,i:int,source:String)->void:
	RouteLine.at_clear(d,i,source)
	if i==MAIL:
		note_edge(d,source!="player" and source!="wave")
		offer(d,"board")
	if i in Wire.BAYS:expose(d,i,source)
	if (i in [MAIL,RESTAURANT] or i in Wire.BAYS) and not d.chapter.spots.has(i):
		d.chapter.spots[i]=d.cleared

static func finish(d:Dictionary,id:String,skipped:bool)->void:
	var v:Dictionary=d.chapter
	if watched(v,id) or id not in CLIPS:return
	if id=="switch" and not v.ribbon:return
	if id=="phone" and not Wire.connected(v):return
	if id=="exchange" and not (v.answer and Wire.branch(v) and v.receiver==1):return
	if skipped and not v.skipped.has(id):v.skipped.append(id)
	match id:
		"intro":
			v.introduced=true
			if skipped:offer(d,"prefix")
		"switch":
			if not v.ribbon:return
			v.panel=true
			RouteLine.record(d,0)
			v.first_log=[MAIL]
			dismiss(v,["catch","safe","prefix","legacy","early","memo"])
			if skipped:offer(d,"line")
			if d.progress.get(MAIL,.0)<1.:offer(d,"wheels")
			_energise(d)
		"phone":
			if not v.panel:return
			v.answer=true
			RouteLine.record(d,1)
			dismiss(v,["far","local","line","quiet","early","approach","fault","letter","red","closed","found","open","load","wheels"])
			# Фактический разговор остаётся первым после паузы даже при
			# отложенной очереди от удалённой техники. Остальное дождётся.
			if not v.radio.is_empty() and v.cursor>0.:v.pending[v.radio[0]]=v.cursor
			v.cursor=.0
			v.reaction=3.1
			offer(d,"complete")
			if "complete" in v.radio:
				v.radio.erase("complete")
				v.radio.push_front("complete")
			if not Wire.branch(v):offer(d,"fork")
			else:offer(d,"green" if Wire.heat(v) else "wood")
		"exchange":
			v.exchange=true
			RouteLine.record(d,2)
			track(d,false)
			dismiss(v,["hold","complete","fork","green","wood","tape","open","failed","late","lead"])
			offer(d,"record")

