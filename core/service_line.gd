extends RefCounted
## Первые четыре вагона. Почтовый рукав, переводная лебёдка и обратная
## ветка от кухонного котла. Лёд сразу переходит на существующий склад
## через обычную разгрузку. Отдельной копии груза у механизмов нет.
const W=preload("res://core/waybill.gd")
const C=preload("res://core/catalog.gd")
const HATCH:=Vector3(1.775,1.58,-12.17)
const WINCH:=Vector3(1.786,1.43,-32.145)
const RANGE:=2.56
const LOCAL:=1
const KITCHEN:=2

static func where(i:int)->Vector3:
	if i==1:return HATCH
	if i==2:return WINCH
	return W.target(3)

static func live(d:Dictionary,i:int)->bool:
	return d.cars.get(i,{}).get("powered",false)

static func selected(d:Dictionary)->int:
	return d.cars.get(2,{}).get("spur",0)

static func enabled(d:Dictionary,i:int)->bool:
	match i:
		1:return d.cars.get(1,{}).get("hatch",false)
		2:return selected(d)==LOCAL
		3:return selected(d)==KITCHEN and d.delivered.has(3)
	return false

static func source(d:Dictionary,i:int)->int:
	if i==1:return 0 if live(d,0) else -1
	if i==2 or i==3:
		if live(d,2):return 2
		if live(d,1) and live(d,0):return 0
	return -1

static func usable(d:Dictionary,i:int)->bool:
	return enabled(d,i) and source(d,i)>=0

static func at(d:Dictionary,p:Vector3)->int:
	if p.x<1.6 or p.y>1.38 or d.riding>=0:return -1
	var i:=C.index_at(p.z)
	if i<1 or i>3 or not usable(d,i):return -1
	var target:=where(i)
	if i==3:target.y=1.44
	return i if p.distance_squared_to(target)<RANGE*RANGE else -1

static func district_heat(d:Dictionary,p:Vector3)->bool:
	if p.distance_squared_to(Vector3.ZERO)>17.*17. or selected(d)!=KITCHEN:return false
	return d.cars.get(3,{}).get("switched",false) and live(d,2) and live(d,1) and live(d,0)

static func name_for(i:int)->String:
	return ["","Почтовый рукав","Лебёдка","Окно кухни"][i]

static func ready_text(d:Dictionary,i:int)->String:
	if i==1:
		if not enabled(d,1):return "Потянуть за скобу"
		if not live(d,0):return "Нужен свет в почтовом № 001"
		return "Рукав открыт   ·   Лоток № 001"
	if selected(d)==0:return "Запустить лебёдку у № 003"
	if selected(d)==LOCAL:return "Перевести лебёдку к кухне № 004"
	return "Вернуть лебёдку к № 003"

static func operate(run,i:int)->bool:
	var v:Dictionary=run.car_data(i)
	match i:
		1:
			if v.get("hatch",false):return false
			v.hatch=true
		2:
			v.spur=KITCHEN if selected(run.d)==LOCAL else LOCAL
		_:return false
	v.engaged=run.d.elapsed
	run.sound.emit("switch")
	run.changed.emit()
	return true

static func caption(d:Dictionary,i:int)->String:
	match i:
		1:
			if not live(d,0):return "Рукав открыт. Питание от щитка № 001"
			return "Почтовый рукав   ·   Лёд можно сдавать у окна"
		2:
			if selected(d)==KITCHEN:
				if not d.delivered.has(3):return "Лебёдка у кухни. Снимите груз с окна № 004"
				if source(d,3)<0:return "Для подачи с кухни нужен свет в № 003"
				return "Лебёдка принимает лёд под окном № 004"
			if source(d,2)<0:return "Подайте питание из № 003 или соедините № 001 и № 002"
			return "Лебёдка у № 003. После работы переведите её к кухне"
	return ""

# Неподвижная зона хода рукоятки сквозь стену льда. Положение привязано
# к рабочей части, нажатие возможно только после очистки её траектории.
static func obstacle(i:int,ice)->Vector3:
	if ice.is_clear():return Vector3.ZERO
	var half:=Vector3(.0,.104,.186) if i==1 else Vector3(.0,.19,.19)
	var origin:=where(i)
	origin.x=1.625
	if not ice.intersects_box(AABB(origin-half,2.*half+Vector3(3.84,0.,0.))):return Vector3.ZERO
	var hit:Vector3=ice.contact_point()
	return hit if hit.is_finite() else origin
