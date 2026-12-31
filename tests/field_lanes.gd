extends "res://tests/field_resonance.gd"
## Парные испытания. Для исходного варианта отключается только выбор новых
## программ. Балансы и объёмы берутся из двух загрузок одного слота.
const L=preload("res://train/layout.gd")
const Density=preload("res://ice/field.gd")
const SAMPLES=[110,109,108,212,82,125]
var baseline:={}
var old_miner

func _begin(base:=108) -> bool:
	if not await _load(base):return false
	old_miner=null
	return true

func _snapshot(suffix:String) -> bool:
	run.save_path=TEMP+"route_"+suffix+".sav"
	var ok:bool=game.save_game()
	_ok(ok,"запись "+suffix)
	if ok:baseline[suffix]=_account()
	return ok

func _reload(suffix:String,previous:=false) -> bool:
	run.save_path=TEMP+"route_"+suffix+".sav"
	if not _ok(game.begin(true),"загрузка "+suffix):return false
	game.ui.visible="ui" in flags
	if previous:
		old_miner=game.player.miner._technique
		game.player.miner._technique=null
	else:old_miner=null
	_check_restored(baseline[suffix],_account())
	run.save_path=TEMP+"working.sav"
	await _frames(107 if view and suffix in ["filled","roof_108","roof_112"] else 18)
	return true

func _account() -> Dictionary:
	var d:Dictionary=run.d
	var v:=[]
	for car in d.vehicles:v.append(car.stock.duplicate())
	var left:=.0
	if game.route.fields.has(idx):left=game.route.fields[idx].remaining_kg()
	return {"mass":d.mined,"manual":d.manual,"hits":d.hits,"money":d.money,
		"earned":d.earned,"sold":d.sold,"melted":d.melted,"bag":d.bag.duplicate(),
		"by_kind":d.production.duplicate(),"processed":d.processed.duplicate(),
		"vehicles":v,"left":left,"cleared":d.cleared,"progress":run.clear_fraction(idx),
		"crystals":d.crystals,"rime":d.cars.get(idx,{}).get("rime_kg",.0),"author":d.cars.get(idx,{}).get("finished_by","")}

func _check_restored(a:Dictionary,b:Dictionary) -> void:
	for key in a:
		if key=="left":continue
		if a[key] is float:_ok(absf(a[key]-b[key])<.0001,"загрузка суммы "+key)
		else:_ok(a[key]==b[key],"загрузка поля "+key)
	_mass()

func _settle(kind:int) -> void:
	var v:Dictionary=run.vehicle(kind)
	for _j in 1650:
		if S.weight(v.stock)+v.water<.00001:break
		await physics_frame
	_ok(S.weight(v.stock)+v.water<.00001,"кузов и водяной бак опустели")
	await _frames(8)

func _weigh(a:Dictionary,b:Dictionary,k:int,gain:float,paid:=false,unpaid:=.0) -> void:
	_ok(absf(b.mass-a.mass-gain)<.0001,"общая масса")
	_ok(absf(b.manual-a.manual-gain)<.0001,"масса ручной работы")
	_ok(absf(b.rime-a.rime-unpaid)<.0001,"неоплаченная изморозь")
	_ok(absf(a.left-b.left-gain-unpaid)<.0001,"взято из самого поля %.6f кг = %.6f кг"%[a.left-b.left-unpaid,gain])
	for sort in 6:
		_ok(absf(b.by_kind[sort]-a.by_kind[sort]-(gain if sort==k else .0))<.0001,"добыча сорта %d"%sort)
		if paid:_ok(absf(b.processed[sort]-a.processed[sort]-(gain if sort==k else .0))<.0001,"переработка сорта %d"%sort)
	if paid:
		var price:float=run.price_per_litre(k)
		var total:=price*gain
		var reward:=0
		if b.cleared>a.cleared:reward=150+C.zone(idx)*155+mini(b.cleared,60)*22
		_ok(absf(b.sold-a.sold-gain)<.0001,"вода соответствует сырью")
		_ok(absf(b.melted-a.melted-gain)<.0001,"нет остатка")
		_ok(absf(b.money-a.money-total-reward)<.0001,"поступление на счёт")
		_ok(absf(b.earned-a.earned-total-reward)<.0001,"суммарно заработано")
		print("  Оплата №%03d · %s · %.6f кг × %.5f ₽ = %.6f ₽, в кассе %+.6f ₽, приз %d ₽"%[idx+1,C.ICE[k],gain,price,total,b.money-a.money,reward])
	_mass()

func _pair(suffix:String,mode:String,key:="",loaded:=false) -> Dictionary:
	if not await _reload(suffix,true):return {}
	var p=game.player
	var before:=_account()
	_view("До · "+group)
	var old:=await _swing()
	var after:=_account()
	_weigh(before,after,run.ice_kind(idx),old.mass)
	_ok(old.act.is_empty(),"прежний режим")
	if mode=="echo" or loaded:_ok(old.mass<.0001,"прежде нельзя было снять")
	if not await _reload(suffix):return {}
	p=game.player
	_view("Сейчас · "+group)
	var plan:Dictionary=p.miner.preview()
	if not _ok(plan.get("mode")==mode,"режим "+mode):return {}
	_ok(not p.miner.special_hint().is_empty(),"подсказка до контакта")
	_check_restored(before,_account())
	var start:=_account()
	var now:=await _swing(true,key)
	_ok(now.act.get("mode")==mode and now.mass>.0,"работающий режим "+mode)
	if not loaded:_ok(absf(now.time-old.time)<.001,"сохранён темп")
	var finish:=_account()
	_weigh(start,finish,run.ice_kind(idx),now.mass)
	if mode=="rotor":
		if key in ["roof_108","roof_112","filled"]:await _watch_bin(key)
		_ok(start.bag==finish.bag,"рез минует рюкзак")
		if plan.vehicle>=4:
			await _settle(plan.vehicle)
			_weigh(start,_account(),run.ice_kind(idx),now.mass,true)
	else:_ok(absf(S.weight(finish.bag)-S.weight(start.bag)-now.mass)<.0001,"импульс в рюкзак")
	print("  Сравнение · %.6f → %.6f кг, %+.2f → %+.2f ₽, %.3f → %.3f с"%[old.mass,now.mass,old.price,now.price,old.time,now.time])
	var state:String="after_"+suffix
	_snapshot(state)
	await _reload(state)
	_ok(absf(_account().left-baseline[state].left)<.0001,"поле после загрузки")
	return now

func _prep_side(i:int) -> bool:
	group="Салон №%03d"%(i+1)
	if not await _begin():return false
	idx=i
	var z:float=-20.*idx
	await _at(Vector3(5.81,.05,z+3.26),Vector3(1.42,1.71,z))
	game.fleet.call_vehicle(5)
	var v=run.vehicle(5)
	var removed:float=game.fleet.work(v,idx,true,false,z+8.77)
	_ok(removed>.0,"открываем площадку комбайном")
	await _settle(5)
	await _tool(8)
	var knob:=L.HANDLE+Vector3.BACK*z
	await _place(knob+Vector3(2.044,-1.69,.0),knob)
	_view("У ручки")
	_press("interact")
	await _frames(73)
	var opened:bool=run.car_data(i).get("open",false)
	print("Подготовка · ",removed," кг с торца · дверь ",opened," · трап ",game.route.ramp_blocked(i))
	_ok(opened and not game.route.ramp_blocked(i),"есть доступ внутрь")
	return opened

func _inside() -> void:
	if not await _prep_side(108):return
	var z:float=-20.*idx
	await _place(Vector3(.0,1.21,z-.5),Vector3(-1.415,1.67,z+.4))
	_view("У прицела")
	_snapshot("inside")
	await _pair("inside","echo","cabin")

func _front() -> void:
	if not await _prep_side(108):return
	var z:float=-20.*idx
	group="Дальний борт"
	await _place(Vector3(5.63,.18,z+3.66),Vector3(1.53,1.67,z+3.7))
	_view("Сталь снаружи")
	_snapshot("outside")
	await _pair("outside","echo","steel")

func _roof(i:int,left:=false,receiver:=4) -> bool:
	group="Продольный рез №%03d"%(i+1)
	var base:=76 if i<108 else (205 if i>=205 else 108)
	if not await _begin(base):return false
	idx=i
	var z:float=-20.*idx
	await _tool(9)
	var side:float=-1. if left else 1.
	await _place(Vector3(side*1.295,8.35,z+6.6),Vector3(.52,4.35,z+1.4))
	if receiver>=0:game.fleet.call_vehicle(receiver)
	await _frames(23)
	for angle:float in [-.212,-.246,-.287,-.326,-.38,-.52,-.65]:
		await _aim(.045*side,angle)
		await _frames(9)
		var d:Dictionary=game.player.miner.preview()
		if not d.is_empty():
			_ok(d.vehicle==receiver,"ближайший заказанный кузов")
			break
	_view("Направляющие")
	return _ok(not game.player.miner.preview().is_empty(),"видна направляющая реза")

func _cash(i:int) -> void:
	var side:bool=not i in [108,82,212,112]
	if not _ok(await _roof(i,side),"подвод кузова"):return
	_snapshot("roof_%03d"%i)
	await _pair("roof_%03d"%i,"rotor","roof_%03d"%i)

func _start() -> void:
	if not _boot():return
	if flags.is_empty():flags=PackedStringArray(["cabin","steel","cash"])
	if "cabin" in flags:await _inside()
	if "steel" in flags:await _front()
	if "cash" in flags:
		for i:int in SAMPLES:await _cash(i)
	if "roof" in flags:await _cash(108)
	if "thin" in flags:await _cash(112)
	print("Развилки · проверок ",checks," · кадров ",snaps," · ошибок ",failures)
	game.queue_free()
	await process_frame
	await process_frame
	quit(0 if failures==0 else 2)
