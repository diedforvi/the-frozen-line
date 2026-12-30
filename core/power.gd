extends RefCounted
## Местная шина состава. Номер вагона определяет соседей, сами вагоны
## могут не быть загружены. Включение света не меняет ни лёд, ни деньги.
const C=preload("res://core/catalog.gd")
const SERVICES=[
	"Почтовый лоток отправляет лёд с порога к плавильне в пределах 45 м.",
	"Пульт проводника связывает соседние отсеки. Работает обогрев салона.",
	"Рольганг грузового вагона отправляет лёд к контейнеру или плавильне.",
	"Багажная лента принимает груз и передаёт в соседние секции.",
	"Котёл разогревает соседние плавильни. Скорость плавки рядом выше на 25%.",
	"Работает насос. Вода из соседних плавилен автоматически уходит на продажу.",
	"Тиски и точило помогают инструменту. У вагона быстрее проходит замах.",
	"Восстановлена диспетчерская связь с головной машиной."
]
const SYSTEMS=["Почтовый лоток","Обогрев салона","Рольганг","Багажная лента","Котёл","Насос","Точило","Рация"]

static func on(d:Dictionary,i:int) -> bool:
	return d.cars.get(i,{}).get("powered",false)

static func at_door(i:int) -> Vector3:
	return Vector3(1.59,1.08,-20.*i+5.8)

static func nearby(d:Dictionary,pos:Vector3,kind:int) -> bool:
	var k:=C.index_at(pos.z)
	for i in range(maxi(0,k-1),mini(C.COUNT,k+2)):
		if d.cars.get(i,{}).get("switched",false) and C.car(i)==kind and pos.distance_squared_to(Vector3(0.,0.,-20.*i))<17.*17.:return true
	return false

# Лотки соседних секций связаны только непрерывным рядом запитанных вагонов.
# Проверяется ограниченный сегмент, без обхода всего 10-километрового пути.
static func channel(d:Dictionary,i:int) -> int:
	if not on(d,i):return -1
	if C.car(i) in [0,2,3]:return i
	for dir in [-1,1]:
		for distance in range(1,4):
			var j:int=i+distance*dir
			if not on(d,j):break
			if C.car(j) in [0,2,3]:return j
	return -1

static func port(d:Dictionary,pos:Vector3) -> int:
	var i:=C.index_at(pos.z)
	if not on(d,i) or not d.cars[i].get("open",false):return -1
	if pos.distance_squared_to(at_door(i))>4.5*4.5 or pos.x<-.8:return -1
	return channel(d,i)

static func switch_on(run,i:int,manual:bool=true) -> bool:
	var d:Dictionary=run.d
	if i<0 or i>=C.COUNT:return false
	var car:Dictionary=run.car_data(i)
	if car.get("switched",false) or (on(d,i) and not manual):return false
	var kind:=C.car(i)
	if not on(d,i): d.lit+=1
	car.powered=true
	if manual:
		car.switched=true
		run.sound.emit("switch")
		var title:String="Свет в № %03d   ·   "%(i+1)
		var announcement:String=SYSTEMS[kind]
		if not d.started.has(kind):
			d.started[kind]=true
			d.crystals+=1
			announcement+="   +1 крист."
		run.notify(title+announcement,"good")
		if on(d,i-1) or on(d,i+1):run.notify("Связь с соседней секцией восстановлена","good")
		run.changed.emit()
	return true

static func migrate(d:Dictionary) -> void:
	d.lit=0
	for i in d.progress:
		if i>=0 and i<C.COUNT and d.progress[i]>=1.:
			if not d.cars.has(i): d.cars[i]={}
			d.cars[i].powered=true
	for i in d.cars:
		if on(d,i): d.lit+=1

static func intro(run,i:int,obstructed:bool=false) -> Array:
	var d:Dictionary=run.d
	var v:Dictionary=d.cars.get(i,{})
	if i<0 or i>1 or d.best>3 or d.riding>=0 or d.won:return []
	if not 1 in d.tools and not v.get("open",false) and (d.hits==0 or i>0):return []
	if i==1 and not on(d,0): return []
	if not v.get("switched",false):
		if not v.get("open",false):return [0,"Освободите ручку двери"]
		if obstructed:return [1,"Освободите трап   +25 ₽" if i==0 and not d.first_ramp else "Расчистите лёд под дверью"]
		if d.player.x>1.55 or d.player.y<.8:return [2,"Вырежьте проход и войдите"]
		return [3,"Включите щиток у двери" if not on(d,i) else "Подключите пульт у двери"]
	if not v.get("loot",false):return [4,"Найдите чемодан в вагоне"]
	if not v.get("bonus",false):
		return [5,"Заберите находку за стеной" if v.get("secret",false) else "Поверните рычаг в конце вагона"]
	if not v.get("shipped",false) and v.get("open",false):return [6,"Сдайте лёд у входа в вагон"]
	return []

static func after_power(run,i:int) -> String:
	var d:Dictionary=run.d
	if i<=1 and not on(d,1) and on(d,0):return "Верните свет в соседний вагон № 002"
	if d.lit<3 and d.best<3: return "Соедините 3 вагона светом  ·  %d / 3"%d.lit
	var z:=C.zone(i)
	if d.zone_clear[z]<5:return "Откройте маяк  ·  %d из 5 вагонов на участке"%d.zone_clear[z]
	if z<7 and not d.visited.has(z+1):return "Дойдите до станции «"+C.NAMES[z+1]+"»"
	return ""

