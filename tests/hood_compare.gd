extends SceneTree
## Сверка физики, одноразовых выплат и продажи на одних точках.
## Маркер baseline требует сохранённых до изменения результатов direct.
const H=preload("res://core/steam_hood.gd")
const Arm=preload("res://core/rail_frame.gd")
const Rack=preload("res://core/comb.gd")
const C=preload("res://core/catalog.gd")
var checks:=0
var faults:=0
var kg_error:=.0
var bill_error:=.0
var stats:=[]
var summary:=[]
var threshold:=0

func _test(ok:bool,msg:String)->bool:
	checks+=1
	if not ok:
		faults+=1
		printerr("Ошибка · ",msg)
	return ok

func _read(mode:String,block:Array,key:String)->Dictionary:
	var file:="user://tech_ride/%s_%03d_%03d_%s/"%[mode,block[0],block[1],key]
	var f:=file+"results.json"
	if not _test(FileAccess.file_exists(f),f):return {}
	var d:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(f))
	if not _test(d.method==mode and d.origin==block[0] and d.first==block[0] and d.last==block[1],f):return {}
	_test(d.faults==0 and d.reloads>0 and d.balance_error<.001,"проверка "+f)
	_test(d.comb==0. and d.line==0.,"нет двойного зачёта")
	if key=="before":return d
	if not _test(FileAccess.file_exists(file+"settled.json"),"нет полного расчёта "+file):return {}
	var e:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(file+"settled.json"))
	_test(e.faults==0 and e.loads>=2 and e.balance_error<.001,"загрузка после выплаты")
	var expected:float=d.prize+d.stock_value+d.initial_unsold
	bill_error=maxf(bill_error,absf(e.money-expected))
	_test(absf(e.money-expected)<.01 and absf(e.income-d.left_to_sell)<.01,"касса, начальный груз и сданный остаток")
	d.settled=e
	return d

func _blank()->Dictionary:
	return {"travel":.0,"with_sale":.0,"sold_money":.0,"mine":.0,"prize":.0,"stopped":.0,"calls":0,"switches":0,"jets":0,"quick":0}

func _sum(tot:Dictionary,d:Dictionary)->void:
	tot.travel+=d.active_seconds
	tot.with_sale+=d.settled.seconds
	tot.sold_money+=d.settled.money
	tot.mine+=d.mined
	tot.prize+=d.prize
	tot.stopped+=d.still_s
	tot.calls+=int(d.secondary+d.pressed)
	tot.switches+=d.custom.get("switches",[]).size()
	tot.jets+=int(d.custom.get("jets",0))
	for id in d.stops:
		if d.stops[id][1]<=120:tot.quick+=1

func _pair(block:Array)->void:
	var plain:=_read("direct",block,"check")
	var steam:=_read("hood",block,"check")
	if plain.is_empty() or steam.is_empty():return
	if "baseline" in OS.get_cmdline_user_args():
		var old:=_read("direct",block,"before")
		if old.is_empty():return
		_test(plain.stops==old.stops,"покадровое совпадение прямых остановок")
		for item in ["prize","active_seconds","mined","money","sold"]:
			_test(absf(plain[item]-old[item])<.001,"прежний прямой ход "+item)
	var n:int=block[1]+1-block[0]
	_test(plain.secondary==0 and plain.pressed==n and steam.pressed==0 and steam.secondary==1,"одно управление на участок")
	_test(steam.custom.jets==n*4 and absf(steam.custom.wide+steam.custom.deep-steam.mined)<.001,"сумма по форсункам")
	_test(plain.paid.size()==n and plain.paid==steam.paid,"выплаты по каждому номеру")
	_test(steam.active_seconds<plain.active_seconds and steam.settled.seconds<plain.settled.seconds,"сравнение с учётом распродажи")
	for i in range(block[0],block[1]+1):
		_test(Arm.owner(i)<0 and Rack.zone(i)<0,"за пределами рам и гребёнок")
		_test(plain.finishers.get(str(i),"")=="machine" and steam.finishers.get(str(i),"")=="machine","исполнитель № %03d"%(i+1))
	for k in 6:
		var a:float=plain.production[k]+plain.rime[k]
		var b:float=steam.production[k]+steam.rime[k]
		kg_error=maxf(kg_error,absf(a-b))
		_test(absf(a-b)<.001,"снятый лёд и изморозь · "+C.ICE[k])
	_sum(stats[0],plain)
	_sum(stats[1],steam)
	threshold+=n
	print("№ %03d–%03d · %.2f / %.2f с, с продажей %.2f / %.2f с, %.0f ₽ премий"%[block[0]+1,block[1]+1,plain.active_seconds,steam.active_seconds,plain.settled.seconds,steam.settled.seconds,steam.prize])
	summary.append({"from":block[0]+1,"to":block[1]+1,"direct":plain,"hood":steam})

func _initialize()->void:
	stats=[_blank(),_blank()]
	for b in H.HALLS:_pair(b)
	print("Сводка · ",stats)
	print("Вагонов %d · до %.9f кг со льдом на обшивке, до %.9f ₽ · %d проверок · %d ошибок"%[threshold,kg_error,bill_error,checks,faults])
	if not faults:
		var f:=FileAccess.open("user://tech_ride/steam.json",FileAccess.WRITE)
		if f:
			f.store_string(JSON.stringify({"summary":stats,"details":summary,"mass_error":kg_error,"money_error":bill_error,"checks":checks,"cars":threshold},"\t"))
			f.close()
		else:_test(false,"запись результатов")
	quit(2 if faults else 0)
