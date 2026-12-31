extends RefCounted
## Коллекция помнит открытие. Личные вещи отвечают только за физический
## экземпляр, деньги или обмен. История кошелька не является реестром прав.
const C=preload("res://core/catalog.gd")
const FOX=7
const RECEIVERS=["timur","vera"]
const NAMES=["Тимур Бекетов","Вера Ланская"]
const LOCATIONS=["мастерская во дворе","зал ожидания у путей"]
const COMPASS=["Выключен","Плавильня","Потерянная почта"]

static func fresh()->Dictionary:
	return {"fox":"","fox_value":0,"cargo":[],"deliveries":[0,0],"opened":0,"compass":0,"number":0}

# Проверяем денежные обещания и их принадлежность до создания предметов.
# Старая посылка в снегу не имела адреса. В рюкзаке уже должна быть бирка.
static func valid(d:Dictionary)->bool:
	var p=d.get("personal",{})
	if not p is Dictionary:return false
	var stage=p.get("fox","")
	if stage not in ["","held","kept","sold","traded","settled"]:return false
	if p.get("compass",0) not in [0,1,2]:return false
	for k in ["fox_value","opened","number"]:
		if not p.get(k,0) is int or p.get(k,0)<0:return false
	if stage in ["held","kept"] and p.get("fox_value",0)<1:return false
	var sent=p.get("deliveries",[0,0])
	if not sent is Array or sent.size()!=RECEIVERS.size():return false
	for count in sent:
		if not count is int or count<0:return false
	var unique:={}
	for loose in [false,true]:
		var pieces=d.get("events",[]) if loose else p.get("cargo",[])
		if not pieces is Array:return false
		for job in pieces:
			if not job is Dictionary or not job.has_all(["id","cash"]):return false
			if not job.id is int or job.id<1 or unique.has(job.id):return false
			unique[job.id]=true
			if typeof(job.cash) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(job.cash) or job.cash<0.:return false
			if loose and (not job.get("pos") is Vector3 or not job.pos.is_finite()):return false
			if not loose or job.has("to"):
				if job.get("to") not in [0,1] or not job.get("index") is int or job.index<0 or job.index>=C.COUNT:return false
			if job.has("issued") and (typeof(job.issued) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(job.issued)):return false
	return true

static func migrate(d:Dictionary)->void:
	if not d.personal is Dictionary:d.personal=fresh()
	d.personal.merge(fresh(),false)
	if d.personal.fox=="" and d.cars.get(0,{}).get("bonus",false):
		# В старой версии этот тайник оплачен при открытии. Другая
		# лиса из любого вагона сама по себе не доказывает эту выплату.
		d.personal.fox="settled"
	for parcel in d.events:
		if not parcel.has("to"):address(d,parcel)
		if not parcel.has("issued"):parcel.issued=d.elapsed
		d.next_id=maxi(d.next_id,parcel.id+1)
	for parcel in d.personal.cargo:
		d.next_id=maxi(d.next_id,parcel.id+1)

static func address(d:Dictionary,parcel:Dictionary)->void:
	parcel.to=int(d.personal.number)%2
	parcel.index=C.index_at(parcel.pos.z)
	parcel.issued=d.elapsed
	d.personal.number+=1

static func take_fox(d:Dictionary,price:int)->bool:
	if d.personal.fox!="":return false
	d.personal.fox="held"
	d.personal.fox_value=price
	return true

static func has_fox(d:Dictionary)->bool:
	return d.personal.fox in ["held","kept"]

static func offer_fox(run,result:String)->bool:
	var p:Dictionary=run.d.personal
	if not has_fox(run.d) or result not in ["sold","traded","kept"] or p.fox==result:return false
	p.fox=result
	if result=="sold":
		run.earn(p.fox_value,"Вера · фарфоровая лиса","sale_fox",0)
		run.sound.emit("sale")
	elif result=="traded":
		p.compass=1
		run.possession.emit(-3,"Путевой компас","С фонарём показывает ближайшую плавильню.")
		run.sound.emit("loot")
	run.changed.emit()
	return true

static func take_parcel(run,id:int)->Dictionary:
	for job in run.d.events:
		if job.id!=id:continue
		if not job.has("to"):address(run.d,job)
		run.d.events.erase(job)
		run.d.personal.cargo.append(job)
		run.possession.emit(-2,"Потерянная почта","В рюкзаке  ·  "+NAMES[job.to])
		run.sound.emit("loot")
		run.changed.emit()
		return job
	return {}

static func letter(d:Dictionary,id:int)->Dictionary:
	for job in d.personal.cargo:
		if job.id==id:return job
	return {}

static func for_person(d:Dictionary,name:String)->Dictionary:
	for p in d.personal.cargo:
		if RECEIVERS[p.to]==name:return p
	return {}

static func resolve(run,id:int,where:String)->bool:
	var p:Dictionary=run.d.personal
	var job:=letter(run.d,id)
	if job.is_empty() or where not in ["open","mail",RECEIVERS[job.to]]:return false
	p.cargo.erase(job)
	var opened:=where=="open"
	if opened:p.opened+=1
	else:p.deliveries[job.to]+=1
	run.d.crystals+=2
	run.d.records+=1
	var title:String="Содержимое посылки" if opened else "Доставка · "+NAMES[job.to]
	run.earn(job.cash,title,"parcel" if opened else "delivery",job.index)
	run.sound.emit("sale")
	run.possession.emit(-2,"Посылка вскрыта" if opened else "Почта доставлена","+"+C.money(job.cash)+"   ·   +2 кристалла")
	run.changed.emit()
	return true

static func for_route(game)->Dictionary:
	var d:Dictionary=game.run.d
	if d.personal.fox!="traded" or d.personal.compass==0 or not d.lantern:return {}
	var point:Vector3=d.player
	if d.personal.compass==1:
		var s:Dictionary=game.logistics.nearest(point,[0],INF,true)
		if not s.is_empty():return {"dest":s.pos+Vector3.UP*2.35,"label":"Приём  ·  "+C.mass(game.run.room(s))}
	else:
		var dest:={}
		var gap:=INF
		for job in d.events:
			var dist:float=point.distance_squared_to(job.pos)
			if dist>=gap:continue
			dest={"dest":job.pos+Vector3.UP*.62,"label":"Почта"}
			gap=dist
		return dest
	return {}

