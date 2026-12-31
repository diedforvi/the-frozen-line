extends RefCounted
## Малые мастерские в выделенных секциях поезда. Желающий может пройти
## миниатюры в любом порядке. Вход в них не меняет глыбу или склад.
const C=preload("res://core/catalog.gd")
# Индекс, назначение, табличка, задача, практическая награда, кристаллы, краска.
const LOTS={
	6:["Мастерская промера","ПРОМЕР","Совместите рабочую кромку с тремя рисками на шаблоне. Перемещайте резец по высоте и по ширине, затем выставьте наклон.","Штанга удлиняет хват лопатки, скребка, лопаты и ледоруба на 35 см.",2,0xdf8432],
	52:["Зимняя оранжерея","ПИТОМНИК","Разделите запас воды поровну между большим и средним сосудами. Выберите, откуда и куда переливать. Кран закрывается, когда приёмник полон или источник пуст.","Кассета из плетёного льна добавляет 6% к вместимости рюкзака.",3,0x67965b],
	99:["Узловая почта","СВЯЗЬ","Правильно распределите четыре телеграммы. На каждом конверте указан номер вагона. Поменяйте местами два конверта, пока каждый не попадёт на свой участок.","Лотки работают до 115 м. Почтовый маяк ускоряет полёт «Стрижа» на 20%.",4,0xb64937],
	148:["Бронированная секция","РЕЗЕРВ","Перенесите три стёртых номера пломб из журнала на барабаны инвентарной машины. В каждой строке пропущена одна цифра.","Новая схема укладки повышает вместимость всех контейнеров на 35%.",5,0xa9a38d],
	185:["Электростанция","ДИНАМО","Подайте питание на все пять ламп. Каждый рубильник меняет состояние своей лампы и двух соседних. У крайних рубильников по одному соседу.","Генератор даёт 12% к скорости всех стационарных плавилен.",6,0xcaa139],
	220:["Лаборатория льда","КЕРН","Разложите шесть проб в порядке роста стоимости литра воды. Начните с самой дешёвой. Цена известна лаборанту по карточкам проб.","Мембрана увеличивает выручку от полярного и солёного льда на 10%.",7,0x72aa99],
	266:["Чайный экспресс","ЧАЙНАЯ","Соберите для смены посылку из трёх пачек чая. Вес на бирке равен 320 г. Нажмите на пачку, чтобы добавить или убрать её.","Теплоизоляция самовара увеличивает запас накопителей «Гейзера» на 25%.",8,0x97433c],
	343:["Спасательный отряд","ПОДЪЁМ","Поверните звенья и протяните непрерывный трос от левого верхнего карабина до правого нижнего. Лишние секции можно оставить на месте.","Запасная катушка удлиняет трос «Якоря» на 8 м на любой ступени.",9,0xdf6931],
	382:["Геофизическая станция","ВОЛНА","Настройте приёмник так, чтобы светлая волна легла точно поверх золотой. Меняйте размах, число колебаний и сдвиг сигнала.","Точная наводка сокращает время между рабочими циклами добытчиков на 20%.",10,0x8c8272],
	461:["Салон проекциониста","ЭКРАН","Восемь стёкол перемешались. Откройте два одинаковых рисунка. Если они разные, следующий выбор закроет оба.","Синхронизатор на 40% ускоряет разгон, торможение и рабочий цикл «Второй смены». Заменяет маяк для дронов, если тот ещё выключен.",11,0x7c494b],
	489:["Полярная обсерватория","СЕВЕР","Выведите все три звезды на верхний меридиан. Наружное кольцо увлекает два внутренних, среднее поворачивает и малое. Начните снаружи.","На карте доступен пульт погоды. Выберите ясный день, ночь, позёмку или туман.",12,0x4c7982]
}
const START={6:[1,3,0],52:[8,0,0],99:[3,2,0,1],148:[0,0,0],185:[1,0,0,0,1],220:[],266:[],343:[2,3,1,1,2,2,3,3,2],382:[1,4,0],461:[],489:[2,4,7]}
const SIZE=[8,5,3]
const ID=[8,59,121,188]
const TEA=[35,65,90,120,165,240]
const ICE_ORDER=[1,0,4,2,3,5]
const FILM=[16,12,25,29,25,16,29,12]
const PIPE=[10,12,6,6,3,12,9,10,3]

static func color(id:int) -> Color:
	return Color.hex((LOTS[id][5]<<8)|0xff)

static func can_see(d:Dictionary,i:int) -> bool:
	if not LOTS.has(i):return false
	return d.get("permits",{}).get("atlas",false) or i==6 or i<=d.best+4 or d.discoveries.has(i) or d.boards.has(i)

static func name_for(d:Dictionary,i:int) -> String:
	return LOTS[i][0] if can_see(d,i) else C.CARS[C.car(i)]

static func board(r,i:int) -> Dictionary:
	if not LOTS.has(i):return {}
	if not r.d.boards.has(i):
		r.d.boards[i]={"state":START[i].duplicate(),"selected":-1,"turns":0,"back":[]}
	return r.d.boards[i]

static func mask(rot:int,bit:int) -> int:
	return ((bit<<rot) | (bit>>(4-rot))) & 15

static func linked(values:Array) -> Array:
	# Север, восток, юг, запад. Запитывается западный ввод верхней ячейки.
	var bits:=[]
	for n in range(9):bits.append(mask(values[n],PIPE[n]))
	if not bits[0]&8:return []
	var path:=[0]
	var index:=0
	while index<path.size():
		var p:int=path[index]
		index+=1
		for n in range(4):
			if bits[p] & (1<<n)==0:continue
			if (n==3 and p%3==0) or (n==1 and p%3==2):continue
			var q:int=p+[-3,1,3,-1][n]
			if q<0 or q>=9 or q in path:continue
			if bits[q] & (1<<((n+2)%4)):path.append(q)
	return path

static func solved(i:int,v:Array) -> bool:
	match i:
		6:return v==[3,1,2]
		52:return v==[4,4,0]
		99:return v==[0,1,2,3]
		148:return v==[6,5,4]
		185:return not v.has(0)
		220:return v==ICE_ORDER
		266:
			var weight:=0
			for n in v:weight+=TEA[n]
			return v.size()==3 and weight==320
		343:return 8 in linked(v) and bool(mask(v[8],PIPE[8])&2)
		382:return v==[3,2,3]
		461:return v.size()==8 and FILM[v[-1]]==FILM[v[-2]]
		489:return v==[0,0,0]
	return false

static func limit(i:int) -> int:
	return {6:3,52:3,99:4,148:3,185:5,220:6,266:6,343:9,382:3,461:8,489:3}.get(i,0)

static func play(r,i:int,n:int,delta:int=1) -> bool:
	if i not in LOTS or r.d.discoveries.has(i) or not r.d.cars.get(i,{}).get("powered",false):return false
	if n>=limit(i) or n< -2 or absi(delta)!=1:return false
	var sheet:=board(r,i)
	if n==-1:
		r.d.boards.erase(i)
		board(r,i)
		return false
	if n==-2:
		if sheet.selected>=0:sheet.selected=-1
		elif not sheet.back.is_empty():
			sheet.state=sheet.back.pop_back()
			sheet.turns=maxi(0,sheet.turns-1)
		return false
	var v:Array=sheet.state
	var prev:=v.duplicate()
	match i:
		6,148,382:
			var span:=10 if i==148 else (6 if i==382 else 5)
			v[n]=posmod(v[n]+delta,span)
		52,99:
			var a:int=sheet.selected
			if a<0:
				sheet.selected=n
				return false
			sheet.selected=-1
			if n==a:return false
			if i==52:
				var take:=mini(v[a],SIZE[n]-v[n])
				v[n]+=take
				v[a]-=take
			else:
				v[a]=prev[n]
				v[n]=prev[a]
		185:
			for j in range(maxi(n-1,0),mini(n+2,5)):v[j]=1-v[j]
		220:
			if n in v:v.erase(n)
			else:v.append(n)
		266:
			if n in v:v.erase(n)
			else:v.append(n)
		343:v[n]=posmod(v[n]+delta,4)
		461:
			if v.size()>=2 and v.size()%2==0 and FILM[v[-1]]!=FILM[v[-2]]:
				v.pop_back()
				v.pop_back()
			if not n in v:v.append(n)
		489:
			for k in range(n,3):v[k]=posmod(v[k]+delta,8)
	if v==prev:return false
	sheet.back.append(prev)
	if sheet.back.size()>24:sheet.back.pop_front()
	sheet.turns+=1
	r.sound.emit("switch")
	if not solved(i,v):return false
	sheet.back.clear()
	r.d.discoveries[i]=true
	r.d.crystals+=LOTS[i][4]
	r.sound.emit("done")
	r.notify("Открытие  ·  "+LOTS[i][0]+"   +%d крист."%LOTS[i][4],"good")
	r.changed.emit()
	return true

