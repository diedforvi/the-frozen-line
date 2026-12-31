extends RefCounted
## Местные наблюдения для депо. Никаких внешних данных, расчёт
## по последним пяти минутам активной работы в текущем сохранении.
const PERIOD:=300.
const LIMIT:=72
const KINDS=["full","queue","skip","bed","drone"]

static func valid(rows:Variant)->bool:
	if not rows is Array or rows.size()>LIMIT:return false
	for row in rows:
		if not row is Array or row.size()!=3 or row[1] not in KINDS:return false
		for k in [0,2]:
			if typeof(row[k]) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(row[k]) or row[k]<.0:return false
	return true

static func add(d:Dictionary,what:String,n:float=.0,debounce:float=.0)->void:
	var rows:Array=d.trip_notes
	var clock:float=d.elapsed
	while not rows.is_empty() and clock-rows.front()[0]>PERIOD:rows.pop_front()
	if debounce>.0:
		for j in range(rows.size()-1,-1,-1):
			if clock-rows[j][0]>debounce:break
			if rows[j][1]==what:return
	if rows.size()>=LIMIT:rows.pop_front()
	rows.append([clock,what,n])

static func walk(run,from:Vector3,to:Vector3)->void:
	# Переезд по карте, посадка, лебёдка и свободное падение не
	# прибавляются к пешей дороге с тяжёлым рюкзаком.
	if run.d.riding>=0:return
	var carry:float=run.weight(run.d.bag)
	if carry<.001:
		run.d.haul_m=.0
	elif carry>=run.value("bag")*.85:
		var gap:=Vector2(to.x-from.x,to.z-from.z).length()
		if gap<.35:run.d.haul_m+=gap

static func dropped(run,carried:float,full:bool,backlog:float,stock:float)->void:
	var d:Dictionary=run.d
	if carried>.0001:
		if full and d.riding<0:add(d,"full",d.haul_m)
		d.haul_m=.0
	if backlog>0. and (stock>.0001 or backlog>run.value("tank")*.6):
		add(d,"queue",backlog,1.8)

static func window(d:Dictionary)->Dictionary:
	var totals:={"metres":0.,"peak":0.,"last":""}
	for key in KINDS:totals[key]=0
	for entry in d.trip_notes:
		if d.elapsed-entry[0]>PERIOD or entry[0]>d.elapsed:continue
		totals[entry[1]]+=1
		totals.last=entry[1]
		if entry[1]=="full":totals.metres+=entry[2]
		if entry[1]=="queue":totals.peak=maxf(totals.peak,entry[2])
	return totals

static func review(run,labels)->Dictionary:
	var d:Dictionary=run.d
	if d.won or d.trip_notes.is_empty():return {}
	var t:=window(d)
	if t.skip>=2 and (t.last=="skip" or d.riding>=3):
		return {"key":"skip","heading":"Лёд остаётся за спиной","fact":"Вагонов с остатками после проезда   ·   %d"%t.skip,"free":"Держите "+labels.label("jump")+" вместе с газом для малого хода. На толстом льду остановитесь и проверьте три полосы.","steps":["pilot_brake","pilot_scan","pilot_blade","pilot_roof","pilot_snow"]}
	if t.bed>0 and d.riding>=3:
		return {"key":"bed","heading":"Заполняется кузов","fact":"Остановок из-за груза   ·   %d"%t.bed,"free":"Без покупки можно перегрузить лёд рядом с плавильней. Подведите машину и нажмите "+labels.label("transfer")+".","steps":["geyser","cargo","heat_drive","melt"]}
	if t.queue>=2:
		return {"key":"queue","heading":"Печь не успевает за добычей","fact":"При сдаче оставалось до %d кг льда в приёмнике"%ceili(t.peak),"free":"Включите котёл в вагоне-ресторане. Плавильня в радиусе 17 м будет работать на четверть быстрее.","steps":["melt","tank","auto","heat_idle","line_furnace"]}
	if t.full>=2:
		var advice:="Отправляйте лёд через лоток у двери освещённого почтового вагона. Его можно связать с соседним щитком."
		if run.can_relocate():advice="Подтяните пустую плавильню через Цех. Если она далеко от вас и свободна, нажмите "+labels.label("transfer")+" с грузом."
		var items:=["bag","swift","boots","field_bag"]
		if run.enabled("swift"):items=["swift_lift","swift_speed","swift_range","bag","swift_extra"]
		return {"key":"full","heading":"Частые разгрузки","fact":"Полных рюкзаков   ·   %d       С грузом пешком   ·   %d м"%[t.full,roundi(t.metres)],"free":advice,"steps":items}
	if t.drone>=3:
		return {"key":"drone","heading":"Работа со «Стрижом»","fact":"Доставок дроном   ·   %d"%t.drone,"free":"На вкладке «Лётное звено» выберите ближайший приёмник. Чем короче путь, тем чаще можно забирать лёд.","steps":["swift_speed","swift_lift","swift_extra","swift_dock"]}
	return {}
