extends RefCounted
## Отметки следователя принадлежат конкретному сохранению. Ни свет
## служебной шины, ни буксировка, ни синяя отметка обхода не считаются
## личным действием у щитка. Индексы в данных, как у поезда, от нуля.

const Cuts=preload("res://story/sequence.gd")
const Jobs=preload("res://core/work_orders.gd")
const MAIL:=0
const RESTAURANT:=31
const ENGINE:=499
const NOSE:=-7.65
const POST:=Vector3(1.59,2.0,5.8)
const CLIPS:=["intro","switch","phone"]
const CALLS:=["safe","catch","water","wheels","board","far","local","quiet","early","complete","legacy","prefix","line","hold","approach","memo"]
const COURSE:=[
	"Звонок из квартиры",
	"Тонкий край",
	"Дальний провод"
]

static func fresh()->Dictionary:
	return {"v":1,"legacy":false,"introduced":false,"skipped":[],
		"ribbon":false,"helped":false,"panel":false,"answer":false,
		"near":false,"visited":false,"first_log":[],"spots":{},
		"film":{},"radio":[],"heard":{},"cursor":.0,"echoes":[],"pending":{},
		"pinned":true,"return_to":-1,"resume_order":-1,
		"crew_hold":false,"edge":false,"dialled":false}

static func _number(x:Variant,limit:float)->bool:
	return typeof(x) in [TYPE_FLOAT,TYPE_INT] and is_finite(x) and x>=0. and x<=limit

static func valid(v:Variant)->bool:
	if not v is Dictionary or v.get("v",0)!=1:return false
	for key in ["legacy","introduced","ribbon","helped","panel","answer","near","visited","pinned","crew_hold","edge","dialled"]:
		if not v.get(key) is bool:return false
	if not v.get("return_to") is int or v.return_to< -1 or v.return_to>ENGINE:return false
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
	if f.id=="phone" and not v.panel or f.id=="switch" and not v.ribbon:return false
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
	if not v.has("cursor"):v.cursor=.0
	if not v.has("echoes"):v.echoes=[]
	if not v.has("pending"):v.pending={}
	if v.answer:v.crew_hold=false

static func watched(v:Dictionary,id:String)->bool:
	match id:
		"intro":return v.introduced
		"switch":return v.panel
		"phone":return v.answer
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
	return -1 if d.chapter.answer else (RESTAURANT if d.chapter.panel else MAIL)

# У дела и нарядов одна активная подсказка. За время вылазки
# игрок может закончить прежний наряд или выбрать другой.
static func track(d:Dictionary,on:bool)->void:
	var v:Dictionary=d.chapter
	v.pinned=on and not v.answer
	if v.pinned:
		if d.assignment>=0:
			v.resume_order=d.assignment
			d.assignment=-1
	else:
		var old:int=v.get("resume_order",-1)
		if d.assignment<0 and Jobs.next(d,old)>=0:d.assignment=old
		v.resume_order=-1

static func held(d:Dictionary)->bool:
	return not d.chapter.answer and not d.won and d.progress.get(ENGINE,0.)<1.

static func may_start(d:Dictionary)->bool:
	return d.won or d.chapter.answer

static func at_post(d:Dictionary)->bool:
	return d.chapter.panel and not d.chapter.answer

static func objective(d:Dictionary)->String:
	var v:Dictionary=d.chapter
	if v.answer:return "Свет в окнах   ·   Глава пройдена"
	if v.panel:
		return "№ 032   ·   Дальний аппарат" if v.visited else "№ 032   ·   Найти ресторан"
	if v.ribbon:return "№ 001   ·   Аварийный рубильник"
	return "№ 001   ·   Лента в двери"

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
	if i==MAIL:
		note_edge(d,source!="player" and source!="wave")
		offer(d,"board")
	if i in [MAIL,RESTAURANT] and not d.chapter.spots.has(i):
		d.chapter.spots[i]=d.cleared

static func finish(d:Dictionary,id:String,skipped:bool)->void:
	var v:Dictionary=d.chapter
	if watched(v,id):return
	if skipped and not v.skipped.has(id):v.skipped.append(id)
	match id:
		"intro":
			v.introduced=true
			if skipped:offer(d,"prefix")
		"switch":
			if not v.ribbon:return
			v.panel=true
			v.first_log=[MAIL]
			dismiss(v,["catch","safe","prefix","legacy","early","memo"])
			if skipped:offer(d,"line")
			if d.progress.get(MAIL,.0)<1.:offer(d,"wheels")
		"phone":
			if not v.panel:return
			v.answer=true
			v.crew_hold=false
			track(d,false)
			dismiss(v,["far","local","line","quiet","early","hold","approach"])
			offer(d,"complete")

