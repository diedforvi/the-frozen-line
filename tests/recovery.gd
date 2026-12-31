extends SceneTree
## Повреждаем только собственные временные данные. Исходная партия,
## настройки игрока и последняя выбранная ячейка не участвуют.
const Session=preload("res://core/session.gd")
var checks:=0
var faults:=0
var route
var slot_path:=""
var expected:Dictionary

func verify(ok:bool,label:String)->void:
	checks+=1
	if ok:return
	faults+=1
	printerr("Расхождение при восстановлении · ",label)

func _initialize()->void:
	call_deferred("go")

func reader()->RefCounted:
	var item=Session.new()
	item.save_path=slot_path
	return item

func store_broken(value:Dictionary)->void:
	var f:=FileAccess.open(slot_path,FileAccess.WRITE)
	f.store_buffer("FRZN".to_ascii_buffer())
	f.store_var(value)
	f.close()

func restore(tag:String)->void:
	var item=reader()
	verify(item.load_save() and item.from_backup,"открылась копия · "+tag)
	verify(item.d==expected,"целая партия · "+tag)
	verify(not Session.Post.offer_fox(item,"sold") and not Session.Post.resolve(item,2,"open"),"нет повтора · "+tag)
	verify(item.write_save() and not item.from_backup,"записана исправная · "+tag)
	verify(FileAccess.file_exists(slot_path+".bad"),"прежняя запись отложена · "+tag)
	var next=reader()
	verify(next.load_save() and not next.from_backup,"основная снова открывается · "+tag)
	next.d.saved_at=expected.saved_at
	verify(next.d==expected,"после замены · "+tag)
	verify(not Session.Post.offer_fox(next,"sold") and not Session.Post.resolve(next,2,"open"),"оплата сохранилась · "+tag)

func go()->void:
	var directory:="user://recovery_%d_%d"%[OS.get_process_id(),Time.get_ticks_usec()]
	DirAccess.make_dir_recursive_absolute(directory)
	slot_path=directory+"/test.sav"
	route=reader()
	route.reset()
	route.find_in_car(0,true)
	verify(Session.Post.offer_fox(route,"sold"),"первая передача вещи")
	for id in [1,2,3]:
		var pack:={"id":id,"pos":Vector3(8.,0.,6.),"cash":90}
		Session.Post.address(route.d,pack)
		route.d.events.append(pack)
		if id!=1: Session.Post.take_parcel(route,id)
	route.d.next_id=4
	verify(Session.Post.resolve(route,2,"vera"),"передано адресату")
	route.d.bag=[1.,2.,3.,4.,5.,6.]
	route.d.stations[0].stock=[2.,0.,3.,0.,0.,4.]
	route.d.tutorial="skip"
	verify(route.write_save(),"сохранение")
	expected=route.d.duplicate(true)
	verify(expected.money==242. and expected.personal.cargo.size()==1,"начальная сумма и посылка")
	verify(route.write_save(),"предыдущая запись рядом")
	for key in ["оборван файл","заголовок","версия","монеты","сорт","статус","адрес","повтор","счётчик","координата","этап","секция","масса","время","цена","наличие","мешок"]:
		var bad:=expected.duplicate(true)
		var p:Dictionary=bad.personal
		match key:
			"версия":bad.version=77
			"монеты":bad.money=INF
			"сорт":bad.bag[5]=NAN
			"статус":p.fox="повтор"
			"адрес":p.cargo[0].to=2
			"повтор":bad.events.append(p.cargo[0].duplicate(true))
			"счётчик":p.deliveries=[3]
			"координата":bad.events[0].pos.x=INF
			"этап":bad.tutorial="касса"
			"секция":bad.cars[511]={}
			"масса":bad.progress[0]=-.5
			"время":p.cargo[0].issued=INF
			"цена":bad.events[0].cash=-100
			"наличие":p.fox="held";p.fox_value=-10
			"мешок":p.cargo=14
		store_broken(bad)
		if key in ["оборван файл","заголовок"]:
			var f:=FileAccess.open(slot_path,FileAccess.READ_WRITE)
			if key=="оборван файл":f.resize(f.get_length()-73)
			else:f.resize(3)
			f.close()
		restore(key)
	var damaged:=expected.duplicate(true)
	damaged.ledger=[{"bad":1}]
	store_broken(damaged)
	var plain=reader()
	verify(plain.load_save() and not plain.from_backup and plain.d.ledger.is_empty(),"испорчена лишь выписка")
	verify(plain.d.money==expected.money and plain.d.personal==expected.personal,"покупки и грузы сохранены")
	verify(not Session.Post.resolve(plain,2,"open"),"право погашено при сбросе истории")
	verify(Session.Post.resolve(plain,3,"open") and plain.d.money==332.,"оставленная посылка открывается")
	verify(plain.write_save(),"вскрытие")
	var again=reader()
	verify(again.load_save() and not Session.Post.resolve(again,3,"open") and again.d.money==332.,"одна выплата при возврате")
	var prior:=expected.duplicate(true)
	prior.erase("personal")
	prior.erase("ledger")
	prior.erase("tutorial")
	prior.events=[{"id":11,"cash":90,"pos":Vector3(3.,.0,5.)}]
	store_broken(prior)
	var legacy=reader()
	verify(legacy.load_save() and not legacy.from_backup and legacy.d.next_id==12,"старый номер отправления")
	verify(legacy.d.personal.fox=="settled" and not Session.Post.offer_fox(legacy,"sold"),"старый экземпляр оплачен")
	verify(legacy.d.events[0].to==0 and legacy.d.money==242.,"назначен адрес без зачисления")
	for suffix in ["",".tmp",".bak",".bad"]:
		if FileAccess.file_exists(slot_path+suffix):DirAccess.remove_absolute(slot_path+suffix)
	DirAccess.remove_absolute(directory)
	print("Сохранения · ",checks," проверок · ошибок ",faults," · 17 повреждений, резервные копии и миграция")
	quit(2 if faults else 0)

