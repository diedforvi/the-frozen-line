extends RefCounted
const Halts=preload("res://core/halts.gd")
const Chapter=preload("res://core/chapter.gd")
const Rarities=preload("res://core/rarities.gd")
const Power=preload("res://core/power.gd")
const Waybill=preload("res://core/waybill.gd")
const Wish=preload("res://core/wishlist.gd")
const C = preload("res://core/catalog.gd")
const Jobs=preload("res://core/work_orders.gd")
const Collection=preload("res://core/collection.gd")
const Ledger=preload("res://core/ledger.gd")
const Notes=preload("res://core/route_notes.gd")
const Post=preload("res://core/post.gd")
const Tech=preload("res://core/rail_tech.gd")
const P=preload("res://core/projects.gd")
const Quarry=preload("res://ice/quarry.gd")
const VERSION := 2
const MOBILE_SLOT := -100
const SAVE_PATH := "user://railway.sav"

signal notice(message:String, tone:String)
signal sound(cue:String)
signal changed
signal transaction(entry:Dictionary)
signal unloading(target:Dictionary,kg:float,paid_id:int)
signal possession(icon:int,label:String,outcome:String)

var d:Dictionary
var save_path:String = SAVE_PATH
var from_backup:=false

static func empty() -> Array:
	return [0.,0.,0.,0.,0.,0.]

static func weight(stock:Array) -> float:
	var result := 0.
	for value in stock: result += value
	return result

static func move_stock(src:Array, dest:Array, limit:float=INF,mask:int=63) -> float:
	var taken := 0.
	for k in range(6):
		if not mask & (1<<k):continue
		var part := minf(limit-taken,src[k])
		if part <= 0.: continue
		dest[k] += part
		src[k] -= part
		taken += part
		if taken >= limit: break
	return taken

static func device(kind:int, pos:Vector3, id:int) -> Dictionary:
	return {"id":id, "kind":kind,"pos":pos,"stock":empty(),"water":0.0,"bill":0.0,"active":true,
		"zone":C.index_at(pos.z),"reach":1,"target":C.index_at(pos.z),"phase":"work","wait":0.,
		"from":-1,"to":-1,"anchor":pos,"moves":0,"trips":0,"spent":0.,"busy":false,"travel":0.,"rot":0.}

static func fit_work_zone(worker:Dictionary,length:int)->void:
	# Заказ хранит выбранную длину. В текущую зону попадают только
	# существующие вагоны. У полигона ровно одна цель с индексом −1.
	worker.plan_length=clampi(length,1,C.COUNT)
	worker.reach=1 if worker.zone==-1 else mini(worker.plan_length,C.COUNT-worker.zone)
	# Указатель вслед за последним вагоном означает «работа закончена».
	worker.target=clampi(worker.target,worker.zone,worker.zone+worker.reach)

func _init() -> void:
	reset()

func reset() -> void:
	from_backup=false
	var levels := {}
	for key in C.UPGRADES: levels[key]=0
	d = {
		"version":VERSION,"halts":{},"chapter":Chapter.fresh(),"trip_notes":[],"haul_m":.0,"snow_pass":{},"snow_cut":{},"ledger":[],"personal":Post.fresh(),"lantern":false,"money":0.0, "earned":0., "sold":0., "melted":0., "mined":0., "auto_kg":0.,"shift_kg":0.,
		"manual":0., "hits":0,"trips":0,"elapsed":0., "bag":empty(), "tool":0, "tools":[0],
		"levels":levels,"vehicles":[], "stations":[device(0,Vector3(6.7,0.,10.4),0)], "next_id":1,
		"player":Vector3(4.18,.05,7.15),"yaw":1.05,"pitch":.094,"riding":-1,"pilot":{},"pilot_light":false,"shift":{},"trial":{},"tandem":{},"rail_frame":{},"rail_kg":0.0,"comb_kg":.0,
		"assignment":-1,"orders":{},"dockets":{},"permits":{},
		"clock":9.2, "weather":0,"sky_timer":145.0, "next_event":240.0, "events":[],
		"cars":{}, "ice":{}, "progress":{}, "cleared":0, "train":0., "visited":{0:true},
		"best":0,"relics":{}, "pages":{}, "finds":0, "discoveries":{}, "badges":{},
		"contract":0, "base_sold":0., "contracts":0,"beacons":{}, "crystals":0,"mods":{},
		"delivered":{}, "first_ramp":false, "boards":{}, "lit":0, "started":{}, "wish":{}, "research":{}, "inactive":{}, "restored":{}, "salt_kg":0., "network_litres":0., "network_contracts":0,
		"quarry":{"active":false,"kind":0,"shape":0,"seed":0,"state":{},"progress":0.,"count":0,"medals":{},"kg":0.},
		"production":empty(), "processed":empty(),"swift":Tech.swift_state(), "won":false, "ride_played":false, "objective":true, "tutorial":"",
		"records":0, "certificate":0,"marker":-1,"halt_pin":[], "zone_clear":[0,0,0,0,0,0,0,0], "saved_at":0
	}

func has_save() -> bool:
	return FileAccess.file_exists(save_path) or FileAccess.file_exists(save_path+".bak")

func write_save() -> bool:
	var previous:Variant=d.saved_at
	d.saved_at=int(Time.get_unix_time_from_system())
	var tmp := save_path+".tmp"
	if not _write_snapshot(tmp) or not _install_snapshot(tmp):
		d.saved_at=previous
		return false
	from_backup=false
	return true

func _write_snapshot(tmp:String)->bool:
	var file := FileAccess.open(tmp,FileAccess.WRITE)
	if not file: return false
	var ok:=file.store_buffer("FRZN".to_ascii_buffer()) and file.store_var(d)
	if ok:file.flush()
	ok=ok and file.get_error()==OK
	file.close()
	if not ok:return false
	# Носитель мог принять только префикс последнего буфера. Длину
	# Variant сверяем с закрытым файлом до перемещения обеих копий.
	file=FileAccess.open(tmp,FileAccess.READ)
	if not file or file.get_length()<=8 or file.get_buffer(4).get_string_from_ascii()!="FRZN":return false
	return file.get_32()==file.get_length()-8

func _install_snapshot(tmp:String)->bool:
	if not FileAccess.file_exists(save_path):return DirAccess.rename_absolute(tmp,save_path)==OK
	# При восстановлении не трогаем исправный резерв. При обычной записи
	# держим обе старые копии до последнего переименования.
	var old:=save_path+(".bad" if from_backup else ".bak")
	var prior:=old+".%d.%d.tmp"%[OS.get_process_id(),Time.get_ticks_usec()]
	var had_old:=FileAccess.file_exists(old)
	if had_old and DirAccess.rename_absolute(old,prior)!=OK:return false
	if DirAccess.rename_absolute(save_path,old)!=OK:
		if had_old:DirAccess.rename_absolute(prior,old)
		return false
	if DirAccess.rename_absolute(tmp,save_path)!=OK:
		if not FileAccess.file_exists(save_path) and DirAccess.rename_absolute(old,save_path)==OK:
			if had_old:DirAccess.rename_absolute(prior,old)
		return false
	if had_old:DirAccess.remove_absolute(prior)
	return true

func load_save() -> bool:
	for ext in ["",".bak"]:
		var file := FileAccess.open(save_path+ext,FileAccess.READ)
		if not file: continue
		if file.get_length()<8 or file.get_buffer(4).get_string_from_ascii()!="FRZN": continue
		# get_var сообщает ошибку декодера для оборванного Variant.
		# Сверяем размер перед чтением и при обрыве сразу идём к копии.
		var size:=file.get_32()
		if size<=0 or size>file.get_length()-8:continue
		file.seek(4)
		var loaded = file.get_var(false)
		# Каждая попытка работает со своим декодированным снимком. В 1.2
		# попадал одноразовый импульс aim. Вода, выручка и груз с 1.2
		# обязательны, поэтому восстанавливать их догадкой здесь нельзя.
		if loaded is Dictionary and loaded.get("version")==VERSION and loaded.get("stations") is Array:
			for item in loaded.stations:
				if item is Dictionary:item.erase("aim")
		if _valid(loaded):
			reset()
			d.merge(loaded,true)
			for station in d.stations:
				if station.kind<3 or station.zone==-1:continue
				# Старый перенос к хвосту оставлял часть зоны за составом,
				# а перенос оттуда сохранял укороченную зону. Законченную
				# работу не расширяем, даже если следующий заказ длиннее.
				var plan:int=station.get("plan_length",station.reach)
				var ongoing:bool=station.phase not in ["done","home","await_capacity"]
				if station.zone+station.reach>C.COUNT or (ongoing and station.reach<mini(plan,C.COUNT-station.zone)):
					fit_work_zone(station,plan)
			Chapter.migrate(d,not loaded.has("chapter"))
			Power.migrate(d)
			Post.migrate(d)
			if not Ledger.valid(d.ledger):d.ledger=[]
			if not Notes.valid(d.trip_notes):d.trip_notes=[]
			if typeof(d.haul_m) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(d.haul_m) or d.haul_m<.0:d.haul_m=.0
			for key in C.UPGRADES:
				if not d.levels.has(key): d.levels[key]=0
			if not ext.is_empty():
				from_backup=true
				notice.emit("Восстановлена резервная копия","info")
			return true
	return false

static func _valid_stock(stock:Variant) -> bool:
	if not stock is Array or stock.size()!=C.ICE.size():return false
	for mass in stock:
		if typeof(mass) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(mass) or mass<0.:return false
	return true

static func _valid_swift(lead:Variant) -> bool:
	if not lead is Dictionary or not lead.has_all(["chosen","active"]):return false
	var wing=lead.get("wing",[])
	if not wing is Array or wing.size()>2:return false
	for a in [lead]+wing:
		if not a is Dictionary or not a.has_all(["pos","stock","phase","delivery","dir","timer","trips","total","init"]):return false
		if not a.pos is Vector3 or not a.pos.is_finite() or not _valid_stock(a.stock):return false
		if not a.phase in ["ready","return","blocked","to_station"]:return false
		for k in ["dir","timer","total"]:
			if typeof(a[k]) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(a[k]):return false
	return true

func _valid(value:Variant) -> bool:
	if not value is Dictionary or value.get("version")!=VERSION: return false
	if not value.has_all(["ice","player","stations","levels","bag","tools","tool","vehicles","money"]): return false
	if not value.ice is Dictionary or not value.levels is Dictionary or not value.player is Vector3 or not value.player.is_finite(): return false
	# Поля погоды прежней версии могут отсутствовать: reset() их восполнит.
	# Повреждённые значения не должны вытеснять исправный резерв.
	var weather=value.get("weather",0)
	if not weather is int or weather<0 or weather>3:return false
	var clock=value.get("clock",9.2)
	if not _finite_number(clock) or clock<0. or clock>=24.:return false
	var sky_timer=value.get("sky_timer",145.)
	if not _finite_number(sky_timer) or sky_timer<0.:return false
	if value.has("chapter") and not Chapter.valid(value.chapter):return false
	if value.has("swift") and not _valid_swift(value.swift): return false
	if not preload("res://core/twin_head.gd").valid(value.get("tandem",{})):return false
	if not value.get("tandem",{}).is_empty() and value.get("riding",-1)!=value.tandem.kind:return false
	if not value.get("trial",{}) is Dictionary or not value.get("rail_frame",{}) is Dictionary:return false
	for key in ["rail_kg","comb_kg"]:
		if typeof(value.get(key,0.)) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(value.get(key,0.)) or value.get(key,0.)<.0:return false
	if not value.get("next_id",1) is int or value.get("next_id",1)<1:return false
	if value.get("tutorial","") not in ["","port","melter","clear","skip"]:return false
	if not Halts.valid(value.get("halts",{})) or not Halts.valid_pin(value.get("halt_pin",[])):return false
	if not Post.valid(value):return false
	if not value.get("cars",{}) is Dictionary or not value.get("progress",{}) is Dictionary:return false
	for i in value.get("cars",{}):
		if not i is int or i<0 or i>=C.COUNT or not value.cars[i] is Dictionary:return false
	for i in value.get("progress",{}):
		if not i is int or i<0 or i>=C.COUNT:return false
		var share=value.progress[i]
		if typeof(share) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(share) or share<0. or share>1.000001:return false
	# Старый формат без поля получит штатное значение reset(). Присутствующие
	# итоги обязаны покрывать все индексируемые сорта и районы, иначе
	# следующий autosave вытеснит исправный резерв неполной основной записью.
	for key in ["production","processed"]:
		if value.has(key) and not _valid_stock(value[key]):return false
	if value.has("zone_clear"):
		if not value.zone_clear is Array or value.zone_clear.size()!=C.NAMES.size():return false
		for count in value.zone_clear:
			if not count is int or count<0:return false
	if not _valid_stock(value.bag) or not value.stations is Array or value.stations.is_empty(): return false
	if not value.vehicles is Array or not value.tools is Array or not value.tool is int or value.tool not in value.tools or 0 not in value.tools: return false
	for id in value.tools:
		if not id is int or id<0 or id>=C.TOOLS.size():return false
	if typeof(value.money) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(value.money) or value.money<0.:return false
	for key in C.UPGRADES:
		var level=value.levels.get(key,0)
		if not level is int or level<0 or level>=C.UPGRADES[key][2].size(): return false
	if value.has("research"):
		if not value.research is Dictionary: return false
		for key in value.research:
			if key not in P.DB: continue
			var lv=value.research[key]
			if not lv is int or lv<0 or lv>P.limit(key): return false
	return _valid_equipment(value.stations,value.vehicles,value.get("next_id",1))

static func _finite_number(value:Variant)->bool:
	return typeof(value) in [TYPE_FLOAT,TYPE_INT] and is_finite(value)

static func _valid_equipment(stations:Array,vehicles:Array,next_id:int)->bool:
	var by_id:={}
	for station in stations:
		if not _valid_device(station,false) or by_id.has(station.id) or station.id>=next_id:return false
		by_id[station.id]=station.kind
	if stations[0].id!=0 or stations[0].kind!=0:return false
	for station in stations:
		if station.kind!=2:continue
		if station.from==station.to or by_id.get(station.from)!=1 or by_id.get(station.to) not in [0,1]:return false
	var owned:={}
	for vehicle_state in vehicles:
		if not _valid_device(vehicle_state,true) or owned.has(vehicle_state.kind):return false
		owned[vehicle_state.kind]=true
	return true

static func _valid_device(record:Variant,mobile:bool)->bool:
	if not record is Dictionary:return false
	if not record.get("id") is int or record.id<0 or not record.get("kind") is int:return false
	var kinds:int=C.VEHICLES.size() if mobile else C.BUILD.size()
	if record.kind<0 or record.kind>=kinds:return false
	if record.has("vehicle")!=mobile or (mobile and not is_same(record.vehicle,true)):return false
	for key in ["pos","anchor"]:
		if not record.get(key) is Vector3 or not record[key].is_finite():return false
	if not _valid_stock(record.get("stock")):return false
	for key in ["water","bill","spent","travel"]:
		if not _finite_number(record.get(key)) or record[key]<0.:return false
	if record.travel>1. or not _finite_number(record.get("rot")) or not _finite_number(record.get("wait")):return false
	# Таймер робота может перейти через ноль на длину текущего такта.
	for key in ["active","busy"]:
		if not record.get(key) is bool:return false
	for key in ["from","to","trips","moves","zone","target","reach"]:
		if not record.get(key) is int:return false
	if record.trips<0 or record.moves<0 or record.reach<1 or record.reach>C.COUNT:return false
	var drill:bool=not mobile and record.kind in [3,5]
	var first:int=-1 if drill else 0
	if record.zone<first or record.zone>=C.COUNT:return false
	if drill:
		if record.zone==-1 and record.reach!=1:return false
		if record.target<record.zone or record.target>record.zone+record.reach:return false
	elif record.target<0 or record.target>=C.COUNT:return false
	if not _valid_device_options(record):return false
	if mobile:return record.get("phase")=="work"
	match record.kind:
		2:
			return record.get("phase")=="work" and _finite_number(record.get("length")) and record.length>0.
		3,5:
			return record.get("phase") in ["work","permit","travel","unload","blocked","done","home","await_capacity"]
		4:
			return record.get("phase") in ["work","waiting","collect","unload","blocked","home"]
		_:
			return record.get("phase")=="work"

static func _valid_device_options(record:Dictionary)->bool:
	for key in ["network","delivered","pumped","intercepted","heat"]:
		if record.has(key) and (not _finite_number(record[key]) or record[key]<0.):return false
	for key in ["standby","reversing","extend"]:
		if record.has(key) and not record[key] is bool:return false
	if record.has("drive") and not _finite_number(record.drive):return false
	if record.has("destination") and not record.destination is int:return false
	if record.has("reroutes") and (not record.reroutes is int or record.reroutes<0):return false
	if record.has("mask") and (not record.mask is int or record.mask<0 or record.mask>63):return false
	if record.has("plan_length") and (not record.plan_length is int or record.plan_length<1 or record.plan_length>C.COUNT):return false
	return true

func car_data(i:int) -> Dictionary:
	if not d.cars.has(i): d.cars[i]={}
	return d.cars[i]

func rank() -> int:
	for i in range(C.SALES.size()-1,0,-1):
		if d.sold>=C.SALES[i]: return i
	return 0

func frame_capacity(frame_index:int,level:int) -> float:
	var base:=floorf(C.FRAME[frame_index]*C.UPGRADES.bag[2][level])
	var pocket:=8. if d.delivered.has(0) else 0.
	return floorf((base+amount("field_bag")+pocket)*(1.06 if d.discoveries.has(52) else 1.))

func value(key:String,advance:int=0) -> float:
	var num:float=C.UPGRADES[key][2][d.levels[key]+advance]
	match key:
		"bag": return frame_capacity(rank(),d.levels.bag+advance)
		"melt": return ceilf(C.FRAME[rank()]*.32*num)
		"tank": return C.FRAME[rank()]*5.*num
	return num

func can_relocate() -> bool:
	return d.cleared>0 or d.sold>=C.SALES[3]

func upgrade_cost(key:String) -> int:
	var prices:Array = C.UPGRADES[key][3]
	var level:int = d.levels[key]
	return prices[level] if level < prices.size() else -1

func notify(s:String, style:String="info") -> void:
	notice.emit(s,style)

func earn(amount:float,label:String="Начисление",kind:String="other",car:int=-1,litres:float=0.) -> void:
	if amount<=0.:return
	d.money+=amount
	d.earned+=amount
	transaction.emit(Ledger.note(d,amount,label,kind,car,litres))

func refund(amount:float,label:String,car:int)->void:
	if amount<=0.:return
	d.money+=amount
	transaction.emit(Ledger.note(d,amount,label,"refund",car))

func buy(cost:int, title:String) -> bool:
	if not 1 in d.tools and title!=C.TOOLS[1][0]:
		notify("Сначала купите скребок за %s" % C.money(C.TOOLS[1][1]) ,"warn")
		return false
	if cost<0 or d.money+0.0001<cost:
		notify("Не хватает %s" % C.money(ceilf(cost-d.money)),"warn")
		return false
	var before:float=d.money
	d.money=maxf(0.,d.money-cost)
	if before>d.money:transaction.emit(Ledger.note(d,d.money-before,title,"purchase"))
	notify("%s   −%s" % [title,C.money(cost)],"receipt")
	sound.emit("buy")
	return true

func improve(key:String) -> bool:
	var price := upgrade_cost(key)
	if price<0: return false
	if not buy(price,C.UPGRADES[key][0]): return false
	d.levels[key] += 1
	changed.emit()
	return true

func equip(id:int) -> bool:
	if id < 0 or id >= C.TOOLS.size(): return false
	if not id in d.tools:
		if not buy(C.TOOLS[id][1], C.TOOLS[id][0]): return false
		d.tools.append(id)
		d.tools.sort()
	d.tool=id
	changed.emit()
	return true

func tier(key:String) -> int:
	if key in C.UPGRADES: return d.levels.get(key,0)
	if key in P.DB: return d.research.get(key,0)
	return int(d.mods.get(key,false))

func enabled(key:String) -> bool:
	return tier(key)>0 and not d.inactive.get(key,false)

func amount(key:String,delta:int=0) -> float:
	var num:=P.value(key,tier(key)+delta)
	if key=="heat_reserve" and d.discoveries.has(266):num*=1.25
	if key=="hook_reach" and d.discoveries.has(343):num+=8.
	# Полёт ведёт узловая почта. Старый проектор сохраняет турбины
	# даже у тех, кто миновал почту. Одна поправка на оба источника.
	if key=="swift_speed" and (d.discoveries.has(99) or d.discoveries.has(461)):num*=1.20
	if key=="line_buffer" and d.discoveries.has(148):num*=1.35
	return num

func range_of(id:int) -> float:
	return C.TOOLS[id][3]+(amount("field_gloves") if id<=5 else 0.)+(.35 if id<=3 and d.discoveries.has(6) else 0.)

func quote(key:String) -> int:
	if key in P.DB:
		var list:Array=P.DB[key][2]
		return list[tier(key)] if tier(key)<list.size() else -1
	if key in Tech.RARE: return -1 if d.mods.has(key) else Tech.RARE[key][1]
	if key in Tech.EXTRAS: return -1 if d.mods.has(key) else Tech.EXTRAS[key][1]
	if key in C.UPGRADES: return upgrade_cost(key)
	return -1

func invest(key:String) -> bool:
	if key not in P.DB: return false
	var price:=quote(key)
	if price<0: return false
	if not requirements_met(key):
		notify("Ещё не все условия выполнены","warn")
		return false
	if not buy(price,P.DB[key][1]): return false
	d.research[key]=tier(key)+1
	d.inactive.erase(key)
	if key=="swift_early": d.swift.threshold=.7
	if key=="swift_grab": d.swift.vehicle=true
	if key=="swift_dock": d.swift.mobile=true
	changed.emit()
	return true

func toggle_part(key:String) -> void:
	if key not in P.TOGGLES or tier(key)<1: return
	if enabled(key): d.inactive[key]=true
	else: d.inactive.erase(key)
	changed.emit()

func requirements_met(key:String) -> bool:
	if not 1 in d.tools: return false
	if key in P.DB:
		var deps:Dictionary=P.DB[key][3]
		for tag in deps:
			if tier(tag)<deps[tag]: return false
		return true
	if key in Tech.RARE:
		var prereqs:Dictionary=Tech.RARE[key][2]
		for tag in prereqs:
			if d.levels.get(tag,0)<prereqs[tag]: return false
	return true

func prototype(key:String) -> bool:
	if d.mods.has(key): return false
	if key in Tech.RARE:
		if not requirements_met(key):
			notify("Сначала соберите нужные узлы","warn")
			return false
		var tech:Array=Tech.RARE[key]
		if not buy(tech[1],tech[0]): return false
		if key=="swift": d.swift.active=true
	elif key in Tech.EXTRAS:
		var tech:Array=Tech.EXTRAS[key]
		if d.crystals<tech[1]: return false
		d.crystals-=tech[1]
		sound.emit("buy")
		notify("Установлено · "+tech[0],"good")
	else: return false
	d.mods[key]=true
	changed.emit()
	return true

func find_in_car(i:int,bonus:bool=false) -> void:
	var data := car_data(i)
	var key := "bonus" if bonus else "loot"
	if data.get(key,false): return
	data[key]=true
	d.finds += 1
	var id:=Collection.item_for(i,bonus)
	d["last_relic"]=id
	var fresh:bool = not d.relics.has(id)
	d.relics[id]=d.relics.get(id,0)+1
	var amount:int = (38 + (i*31)%120 + C.zone(i)*215)*(4 if bonus else 1)
	var personal_fox:bool=i==0 and bonus and id==Post.FOX
	if personal_fox:
		Post.take_fox(d,amount)
	else:
		earn(amount,"Тайник" if bonus else "Чемодан","cache" if bonus else "case",i)
	d.crystals+=2 if bonus else 1
	var result:="В рюкзаке   ·   +2 кристалла\nПокажите Вере на вокзале." if personal_fox else (("В коллекции" if fresh else "Ещё один экземпляр")+"   ·   +"+C.money(amount)+"   ·   +%d крист."%(2 if bonus else 1))
	possession.emit(id,C.RELICS[id],result)
	sound.emit("loot")
	if not d.pages.has(C.zone(i)):
		d.pages[C.zone(i)] = true
		notify("Новая страница журнала · "+C.NAMES[C.zone(i)])
	if bonus:
		var eligible:Array = []
		for tag in ["boots","power","jump","tempo","width","yield"]:
			if upgrade_cost(tag)>0: eligible.append(tag)
		if eligible.size()>0 and d.tools.has(1):
			var tag:String=eligible[i%eligible.size()]
			d.levels[tag]+=1
			notify("Найдено улучшение · "+C.UPGRADES[tag][0],"good")
	if i==0:Power.graduate(self)
	changed.emit()

func ice_kind(i:int) -> int:
	return d.quarry.kind if i==-1 else C.sort_id(i)

func clear_fraction(i:int) -> float:
	if i==-1: return d.quarry.progress if d.quarry.active else 1.
	return d.progress.get(i,0.)

func quarry_title() -> String:
	return Quarry.FORMS[d.quarry.shape]

func order_ice(shape:int,kind:int) -> bool:
	var a:Dictionary=d.quarry
	if not d.won or a.active or shape<0 or shape>=Quarry.FORMS.size() or kind<0 or kind>=C.ICE.size(): return false
	a.shape=shape
	a.kind=kind
	a.seed=a.count*5+shape
	a.active=true
	a.progress=0.
	a.state={}
	notify("На полигоне · «"+quarry_title()+"», "+C.ICE[kind].to_lower()+" лёд","good")
	sound.emit("place")
	changed.emit()
	return true

# Записываем только реальное последнее касание. Старые освобождённые
# вагоны остаются без подписи, их способ расчистки восстановить нельзя.
const FINISHERS={"player":"Вручную","machine":"Из кабины","bot":"Роботы","shift":"Смена","line":"Путевая рама","past":"Ранее"}

func finishers() -> Dictionary:
	var counts:={}
	for key in FINISHERS:counts[key]=0
	for i in d.progress:
		if i<0 or i>=C.COUNT or d.progress[i]<1.:continue
		var how=d.cars.get(i,{}).get("finished_by","past")
		counts[how if counts.has(how) else "past"]+=1
	return counts

func progress(i:int, part:float,source:String="past") -> void:
	if i==-1:
		var a:Dictionary=d.quarry
		if not a.active: return
		a.progress=maxf(a.progress,part)
		if a.progress>=1.:
			a.active=false
			a.state={}
			a.count+=1
			var key:int=a.shape*C.ICE.size()+a.kind
			var trophy:=1 if a.medals.has(key) else 3
			d.crystals+=trophy
			a.medals[key]=a.medals.get(key,0)+1
			notify("Полигон свободен   +%d крист.   ·   Новая поставка на карте"%trophy,"good")
			sound.emit("done")
			changed.emit()
		return
	var prev:float=d.progress.get(i,0.)
	if part<=prev: return
	d.progress[i]=part
	if not d.halts.is_empty():Halts.at_car(d,i)
	d.train += part-prev
	if part>=1.:
		Power.switch_on(self,i,false)
		if source=="wave":source="player"
		if source in FINISHERS:car_data(i).finished_by=source
		d.cleared+=1
		Chapter.at_clear(d,i,source)
		d.zone_clear[C.zone(i)]+=1
		d.crystals+=1
		var prize:int=150+C.zone(i)*155+mini(d.cleared,60)*22
		earn(prize,"Расчистка вагона","clear",i)
		if source!="line":
			sound.emit("done")
		if d.zone_clear[C.zone(i)]==5:
			d.beacons[C.zone(i)]=true
			d.crystals+=5
			notify("Маяк зажжён · "+C.NAMES[C.zone(i)],"good")
		if d.cleared==C.COUNT:
			d.marker=499
			if Chapter.may_start(d):notify("Состав свободен! Запустите локомотив № 500","good")
			else:notify("Все вагоны свободны   ·   "+Chapter.objective(d),"good")
		if i==0:Power.graduate(self)
		changed.emit()

func charge(kind:int,kg:float,source:String) -> void:
	d.mined+=kg
	d.production[kind]+=kg
	if source=="bot": d.auto_kg+=kg
	elif source=="player":
		d.manual+=kg
		d.hits+=1

func visit(i:int) -> void:
	d.best=maxi(d.best,i)
	if i==d.marker: d.marker=-1
	var zone := C.zone(i)
	if i>1 and not d.get("promer_seen",false):
		d.promer_seen=true
		notify("На карте отмечена испытательная мастерская № 007")
	if i in Jobs.SITES and not d.cars.get(i,{}).get("task_seen",false) and (i>=5 or d.tools.has(1)):
		car_data(i).task_seen=true
		if not Jobs.has_site(d,i):notify("Наряд № %03d   ·   "%(i+1)+Jobs.TASKS[Jobs.order(i)].name+"   ·   Журнал")
	if Rarities.LOTS.has(i) and not d.cars.get(i,{}).get("found",false):
		car_data(i).found=true
		notify("Особый вагон   ·   "+Rarities.LOTS[i][0],"good")
	if not d.visited.has(zone):
		d.visited[zone]=true
		notify("Новый участок · "+C.NAMES[zone],"good")
		sound.emit("loot")

func station(id:int) -> Dictionary:
	for item in d.stations:
		if item.id==id: return item
	return {}

func new_device(kind:int,pos:Vector3) -> Dictionary:
	var s:=device(kind,pos,d.next_id)
	d.next_id+=1
	d.stations.append(s)
	return s

func vehicle(id:int) -> Dictionary:
	for v in d.vehicles:
		if v.kind == id: return v
	return {}

func room(store:Dictionary) -> float:
	var cap:float=value("tank")
	if store.has("vehicle"):
		cap=C.VEHICLES[store.kind][2]*value("cargo")
	elif store.kind==1: cap*=2.*amount("line_buffer")
	elif store.kind>=3:
		cap=[0,0,0,260,1750,870][store.kind]*value("drill")*amount("relay_pack")
	return maxf(0.,cap-weight(store.stock))

# Полный объём нужен для шкалы и самой разгрузки капсулы. Любой
# другой источник перед добычей вычитает места, уже занятые в воздухе.
func intake_space(v:Dictionary)->float:
	var left:=room(v)
	if v.has("vehicle") and v.kind>=4 and enabled("swift_dock"):
		for unit in [d.swift]+d.swift.get("wing",[]):
			if unit.delivery==MOBILE_SLOT-v.kind and unit.phase in ["to_station","blocked"]:
				left-=weight(unit.stock)
	return maxf(.0,left)

func sell(s:Dictionary, quiet:bool=false) -> void:
	var money:float=s.bill
	if money<=0.: return
	var before:=rank()
	if d.sold==0. and s.water>0.:Chapter.offer(d,"water")
	d.sold+=s.water
	if s.get("network",0.)>0.:
		d.network_litres+=minf(s.network,s.water)
		s.network=0.
		var wagons:=floori((d.network_litres+.000001)/20000.)
		if wagons>0:
			d.network_contracts+=wagons
			d.network_litres=maxf(0.,d.network_litres-wagons*20000.)
			earn(2500.*wagons,"Наливная цистерна","tank",C.index_at(s.get("pos",d.player).z))
			if not quiet:notify("Наливная цистерна   +"+C.money(2500.*wagons),"good")
	if rank()>before:
		if before<3 and rank()>=3 and d.cleared==0: notify("Плавильню теперь можно переносить  ·  Цех → Управление","good")
		notify("Депо · рама %d уровня, рюкзак до %d кг" % [rank()+1,value("bag")],"good")
		sound.emit("done")
	var automatic:=quiet
	earn(money,"Автопродажа воды" if automatic else "Продажа воды","auto" if automatic else "sale",C.index_at(s.get("pos",d.player).z),s.water)
	s.water=0.
	s.bill=0.
	if not quiet:
		sound.emit("sale")
		if not d.get("starter_shown",false) and 1 not in d.tools and Waybill.present(self,0):
			d.starter_shown=true
			notify("На окне № 001 · сумка на 8 кг и 32 ₽")

func price_per_litre(kind:int) -> float:
	var lab_bonus:=1.1 if kind in [3,5] and d.discoveries.has(220) else 1.
	return C.PRICE[kind]*value("yield")*(1.15 if d.mods.has("filter") else 1.)*lab_bonus

func melt(s:Dictionary,delta:float,drive_efficiency:float=1.,network:bool=false) -> void:
	if not s.active: return
	var auto:bool=value("auto")>0. or s.has("vehicle")
	var left:=minf(value("melt")*delta*(.75*drive_efficiency if s.has("vehicle") else 1.), value("tank")-s.water)
	for kind in range(6):
		if left<=0.: break
		var part:=minf(left,s.stock[kind])
		if part<=0.: continue
		s.stock[kind]-=part
		left-=part
		s.water+=part
		s.bill+=part*price_per_litre(kind)
		d.melted+=part
		d.processed[kind]+=part
		if network and enabled("line_vault"):
			s.network=s.get("network",0.)+part
		if kind==3 and s.has("vehicle") and enabled("heat_salt"):
			d.salt_kg+=part
			var bonus:=floori((d.salt_kg+.000001)/12000.)
			if bonus>0:
				d.crystals+=bonus
				d.salt_kg=maxf(0.,d.salt_kg-12000.*bonus)
				notify("Уловитель солей   +%d крист."%bonus,"good")
	if auto: sell(s,true)

func seconds_to_water(s:Dictionary) -> int:
	return ceili(weight(s.stock)/value("melt"))

func goal(handle_clear:=false) -> String:
	if d.won:
		if d.quarry.active: return "Полигон · «"+quarry_title()+"»   ·   %d%%"%floori(d.quarry.progress*100.)
		if d.quarry.count==0: return "Выберите ледяной монолит на карте"
		if d.relics.size()<C.RELICS.size(): return "Соберите коллекцию  ·  %d / %d" % [d.relics.size(),C.RELICS.size()]
		return "Свободный маршрут  ·  исследуйте тайники"
	if d.cleared==C.COUNT or d.chapter.crew_hold:
		return "Поверните ключ в локомотиве № 500" if Chapter.may_start(d) else Chapter.objective(d)
	if not 1 in d.tools:
		if d.money>=C.TOOLS[1][1]: return "Купите скребок в магазине"
		var s:Dictionary=d.stations[0]
		if seconds_to_water(s)>0:
			if s.water>=value("tank")-.001: return "Бак полон · продайте воду"
			return "Идёт плавка  ·  ещё %d с" % seconds_to_water(s)
		if s.bill>.001: return "Заберите выручку у плавильни"
		if weight(d.bag)>=value("bag")-.01: return "Разгрузите рюкзак"
		return "Заполните рюкзак льдом" if d.sold<1. else "На скребок ещё %s" % C.money(ceilf(C.TOOLS[1][1]-d.money))
	var i:=C.index_at(d.player.z)
	var clear:=clear_fraction(i)>=1.
	if Rarities.LOTS.has(i) and not d.discoveries.has(i):
		if not d.cars.get(i,{}).get("open",false):
			return "Откройте дверь особого вагона" if clear or handle_clear else "Освободите вход в особый вагон"
		if not Power.on(d,i):return "Включите щиток в особом вагоне"
		return "Осмотрите прибор справа от входа"
	if d.assignment>=0 and Jobs.next(d,d.assignment)>=0:
		var dest:=Jobs.next(d,d.assignment)
		return "№ %03d   ·   "%(dest+1)+Jobs.SITES[dest][0]
	var step:=Power.intro(self,i)
	if not step.is_empty():return "Откройте дверь вагона" if step[0]==0 and handle_clear else step[1]
	if Chapter.visiting(d,i):return Chapter.objective(d)
	if d.finds==0:
		if d.cars.get(i,{}).get("open",false):
			if absf(d.player.x)<1.55: return "Найдите чемодан в вагоне"
			if clear:return "Войдите в вагон и найдите чемодан"
			return "Расчистите проём от порога до крыши"
		if clear or handle_clear:return "Откройте дверь и найдите чемодан"
		return "Освободите ручку двери и найдите чемодан"
	var task:=Power.after_power(self,i)
	if task!="" and (i<2 or d.lit<=2):return task
	if d.best<=9 and not d.discoveries.has(6):return "Испытайте резец в мастерской № 007"
	if d.cleared==0: return "Испытайте скребок на фирне у вагона № 002"
	if d.vehicles.is_empty(): return "Попробуйте сани для перевозки льда"
	if d.stations.size()==1: return "Поставьте контейнер у следующего вагона"
	if d.auto_kg<1.: return "Запустите бурового робота"
	if task!="":return task
	return "Освободите состав  ·  %d / 500" % d.cleared

