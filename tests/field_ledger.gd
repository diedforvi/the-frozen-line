extends SceneTree
## Читает только контрольные слоты полевых проверок, включая их резервные
## копии. Текущие цены инструментов не влияют на сумму уже совершённых продаж.
const Session=preload("res://core/session.gd")
const Catalog=preload("res://core/catalog.gd")
const SLOTS=["trip","early","door","door_early","swift_start","swift_paid","swift","cross","relay"]
var checked:=0
var failures:=0
var max_gap:=0.
var currencies:=0

func _initialize() -> void:
	for name in SLOTS:
		for suffix in [".sav",".sav.bak"]:
			var path:="user://field_%s%s" % [name,suffix]
			if FileAccess.file_exists(path): _read_slot(path)
	if checked==0:
		printerr("Нет полевых сохранений. Сначала пройдите field_trip.gd.")
		quit(2)
		return
	print("Проверено партий ",checked,", счетов ",currencies,", максимальное расхождение массы ",max_gap," кг, ошибок ",failures)
	quit(0 if failures==0 else 2)

func _test(actual:float,expected:float,label:String,mass:bool=true) -> void:
	var gap:=absf(actual-expected)
	if mass: max_gap=maxf(max_gap,gap)
	if gap>.001 or not is_finite(gap):
		printerr(label," получено ",actual,", ожидалось ",expected)
		failures+=1

func _read_slot(path:String) -> void:
	var run:=Session.new()
	run.save_path=path
	var fallback:Array[String]=[]
	run.notice.connect(func(label:String,_tone:String): fallback.append(label))
	if not run.load_save() or not fallback.is_empty():
		printerr("Повреждён тестовый слот ",path)
		failures+=1
		return
	var d:=run.d
	var containers:Array=[d.bag,d.swift.stock]
	for unit in d.swift.get("wing",[]): containers.append(unit.stock)
	var water:=0.
	var bill:=0.
	for station in d.stations+d.vehicles:
		containers.append(station.stock)
		water+=station.water
		bill+=station.bill
	var sales:=0.
	for k in Catalog.ICE.size():
		var known:float=d.processed[k]
		for crate in containers:
			if crate[k]<-.001:
				printerr("Отрицательный запас ",path," ",Catalog.ICE[k])
				failures+=1
			known+=crate[k]
		_test(known,d.production[k],path+" "+Catalog.ICE[k])
		sales+=d.processed[k]*Catalog.PRICE[k]
	_test(Session.weight(d.production),d.mined,path+" добыча")
	_test(Session.weight(d.processed),d.melted,path+" переработка")
	_test(water+d.sold,d.melted,path+" продажа и остатки")
	if d.finds==0 and d.contracts==0 and d.cleared==0 and d.levels.yield==0 and not d.mods.has("filter"):
		_test(sales-bill,d.earned,path+" выручка",false)
		currencies+=1
	print(path," · %.2f кг · %.2f л · %.2f ₽" % [d.mined,d.sold,d.earned])
	checked+=1
