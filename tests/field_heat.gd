extends SceneTree
## Изолированные испытания «Гейзера». Бюджет и образцы льда задаёт стенд.
## Отдельно проверяются сколы в рабочей сцене в field_heat_drive.gd.
const S=preload("res://core/session.gd")
const Heat=preload("res://core/heat.gd")
const Swarm=preload("res://core/swarm.gd")
const HOME=Vector3(4.,0.,0.)
const SLOT="user://field_heat.sav"
var run
var heat
var group:=""
var checks:=0
var failures:=0
var loads:=0

func _initialize() -> void:
	call_deferred("_start")

func _ok(yes:bool,note:String) -> void:
	checks+=1
	if yes:return
	failures+=1
	if failures<=24:printerr("ОШИБКА ",group," · ",note)

func _near(value:float,ideal:float,note:String) -> void:
	if absf(value-ideal)<.00001:
		checks+=1
		return
	_ok(false,"%s · %.8f вместо %.8f"%[note,value,ideal])

func _give(a:Array,k:int,kg:float) -> void:
	a[k]+=kg
	run.charge(k,kg,"machine")

func _mass() -> void:
	var all:Array=[run.d.bag]
	for item in run.d.stations+run.d.vehicles+[run.d.swift]+run.d.swift.get("wing",[]):all.append(item.stock)
	for k in 6:
		var sum:float=run.d.processed[k]
		for a in all:
			if a[k]<-.00001:_ok(false,"отрицательный бункер")
			sum+=a[k]
		_near(sum,run.d.production[k],"баланс сорта "+str(k))
	var liquid:float=run.d.sold
	for s in run.d.stations+run.d.vehicles: liquid+=s.water
	_near(liquid,run.d.melted,"вода")

func _vehicle(k:int,p:Vector3=HOME) -> Dictionary:
	var v:=S.device(k,p,k)
	v.vehicle=true
	run.d.vehicles.append(v)
	return v

func _fresh(title:String,initial:=true) -> void:
	group=title
	print("Проверка · ",title)
	run=S.new()
	run.save_path=SLOT
	run.d.money=10000000.
	heat=Heat.new(run)
	_ok(run.equip(1) and run.improve("melt") and run.improve("melt") and run.improve("speed"),"доступ к контуру")
	_ok(not run.invest("heat_drive") and not run.invest("heat_boost"),"ранняя выдача")
	if initial:_ok(run.prototype("geyser"),"контур")

func _buy(key:String,levels:int=1) -> void:
	for step in levels:
		var before:float=run.d.money
		var price:int=run.quote(key)
		var prev:int=run.tier(key)
		_ok(run.invest(key),key)
		_ok(run.tier(key)==prev+1 and run.d.money==before-price,"оплата "+key)

func _save() -> void:
	_ok(run.write_save(),"запись")
	var before:Dictionary=run.d.duplicate(true)
	run=S.new()
	run.save_path=SLOT
	_ok(run.load_save(),"загрузка")
	_ok(run.d.vehicles==before.vehicles and run.d.salt_kg==before.salt_kg,"кузова и соль после загрузки")
	heat=Heat.new(run)
	_mass()
	loads+=1

func _baseline() -> void:
	_fresh("Старое состояние без теплового накопителя",false)
	for k in 6:
		var v:=_vehicle(k)
		_give(v.stock,k,65.)
		v.drive=.7
	run.d.riding=1
	_save()
	heat.tick(HOME,.25)
	var base:float=run.value("melt")*.75*.25
	for k in 6:
		_near(run.d.processed[k],base if k>=4 else 0.,"до «Гейзера»")
		_ok(not run.vehicle(k).has("heat"),"нет лишнего состояния")
	_ok(run.prototype("geyser"),"покупка")
	heat.tick(HOME,.25)
	_near(run.d.processed[1],base*.7,"добавка на ходу")
	run.d.riding=4
	heat.tick(HOME,.25)
	_near(run.d.processed[4],base*3.7,"штатная печь и двигатель")
	_near(run.d.processed[5],base*3.,"штатная печь на стоянке")
	for level in 3:
		_buy("heat_drive")
		var before:float=run.d.processed[4]
		var nominal:float=run.value("melt")*.75*.1
		heat.tick(HOME,.1)
		_near(run.d.processed[4]-before,nominal*(1.+.7*[1.6,2.45,3.8][level]),"множитель только к движению")
	_ok(heat.hint(1,"Удар","Бег").is_empty(),"старая подсказка")
	_mass()

func _reservoir() -> void:
	_fresh("Заряд по доле скорости, накопитель, расход стоянки")
	var v:=_vehicle(1)
	var sled:=_vehicle(0)
	run.d.riding=1
	v.drive=.5
	for level in [8,18,40]:
		_buy("heat_reserve")
		_near(heat.capacity(),level,"ёмкость")
		var before:float=heat.stored(v)
		heat.tick(HOME,.2)
		_near(heat.stored(v),before+.1,"половина хода")
		for i in 200:heat.tick(HOME,.3)
		_near(heat.stored(v),level,"полный термос")
	_near(heat.stored(sled),0.,"сани")
	run.d.discoveries[266]=true
	_near(heat.capacity(),50.,"теплоизоляция")
	v.drive=1.1
	heat.tick(HOME,.2)
	_near(heat.stored(v),40.2,"не заряжать быстрее секунды в секунду")
	_save()
	v=run.vehicle(1)
	_near(heat.stored(v),40.2,"сохранение заряда")
	v.drive=0.
	_give(v.stock,0,.81)
	heat.tick(HOME,.25)
	_near(run.d.processed[0],0.,"нет стояночной плавки")
	_buy("heat_idle")
	var ratio:float=run.value("melt")*.75
	heat.tick(HOME,.25)
	_near(heat.stored(v),40.2-.81/ratio,"расход по остатку")
	_near(run.d.processed[0],.81,"плавка")
	var remaining:float=heat.stored(v)
	heat.tick(HOME,.25)
	_near(heat.stored(v),remaining,"пустой кузов")
	var combine:=_vehicle(4)
	combine.heat=6.
	_give(combine.stock,2,ratio*.3)
	heat.tick(HOME,.25)
	_near(heat.stored(combine),5.95,"встроенная плавка прежде запаса")
	_give(combine.stock,2,ratio*.07)
	heat.tick(HOME,.25)
	_near(heat.stored(combine),5.95,"не дублировать штатную печь")
	combine.heat=.013
	_give(combine.stock,2,ratio*.5)
	var sold:float=run.d.sold
	heat.tick(HOME,.25)
	_near(run.d.sold-sold,ratio*.263,"последняя доля секунды")
	_near(heat.stored(combine),0.,"запас исчерпан")
	_mass()

func _pipes() -> void:
	_fresh("Ближний кузов, остаток в рюкзаке, резерв «Стрижа»")
	var sled:=_vehicle(0)
	var a:=_vehicle(1,HOME+Vector3.FORWARD*5.)
	var b:=_vehicle(2,HOME+Vector3.BACK*7.)
	var wrong:=_vehicle(3,Vector3(-3.,0.,0.))
	for k in 6:_give(run.d.bag,k,4.)
	heat.tick(HOME,.1)
	_near(S.weight(run.d.bag),24.,"нужна покупка")
	_buy("heat_pipes")
	a.drive=.48
	heat.tick(HOME,.1)
	_near(S.weight(run.d.bag),24.,"в движении")
	a.drive=0.
	run.d.riding=1
	heat.tick(HOME,.1)
	_near(S.weight(run.d.bag),24.,"водитель не на снегу")
	run.d.riding=-1
	_give(a.stock,2,run.room(a)-7.2)
	heat.tick(HOME,.1)
	_near(run.room(a),0.,"точное заполнение")
	_near(S.weight(run.d.bag),16.8,"невместившийся груз")
	heat.tick(HOME,.1)
	_near(S.weight(b.stock),0.,"за пятью метрами")
	_buy("heat_pipes")
	heat.tick(HOME,.1)
	_near(S.weight(b.stock),16.8,"расширение до одиннадцати метров")
	_near(S.weight(wrong.stock)+S.weight(sled.stock),0.,"за поездом и сани")
	_ok(run.improve("bag") and run.improve("boots") and run.prototype("swift"),"личный дрон")
	for key in ["swift_grab","swift_lift","swift_dock"]:_buy(key)
	var c:=_vehicle(4,HOME+Vector3.RIGHT*2.)
	_give(c.stock,0,run.room(c)-15.)
	var swarm:=Swarm.new(run)
	run.d.stations[0].active=false
	run.d.swift.vehicle=false
	swarm.tick(HOME,.1)
	_give(run.d.bag,1,13.)
	_ok(swarm.send(HOME,true) and swarm.reserved(-104),"капсула в полёте")
	_give(run.d.bag,5,9.)
	heat.tick(HOME,.1)
	_near(c.stock[5],2.,"оставлено свободное место")
	_near(run.d.bag[5],7.,"остаток личной партии")
	for step in 100:
		swarm.tick(HOME,.1)
		if not swarm.in_transit():break
	_near(run.d.swift.total,13.,"приёмка без блокировки")
	_mass()

func _grid_step(s:Dictionary,dt:float,other:float=1.) -> float:
	var amp:float=heat.grid(s,dt,other)
	run.melt(s,dt*amp*other)
	return amp

func _grid() -> void:
	_fresh("Стояночная сеть, резервуар и последовательность потребителей")
	for key in ["heat_reserve","heat_idle","heat_pipes","heat_grid"]:_buy(key)
	var s:Dictionary=run.d.stations[0]
	var other:Dictionary=run.new_device(0,s.pos+Vector3.FORWARD*4.)
	var v:=_vehicle(2,s.pos+Vector3.FORWARD*12.)
	v.heat=8.
	_near(heat.grid(s,.2),1.,"пустая станция")
	_give(s.stock,2,84.)
	_give(other.stock,1,29.)
	_give(v.stock,4,48.)
	s.active=false
	_near(heat.grid(s,.2),1.,"выключенная станция")
	s.active=true
	var rate:float=run.value("melt")
	_near(_grid_step(s,.2,1.25),2.,"два потока")
	_near(_grid_step(other,.2),1.,"один адрес")
	_near(run.d.processed[2],.4*rate*1.25,"сочетание с другими ускорениями")
	heat.tick(HOME,.2)
	_near(v.heat,7.8,"секунда не расходуется дважды")
	_near(run.d.processed[4],0.,"нет двойной плавки")
	run.d.riding=2
	_near(heat.grid(s,.2),1.,"занятый мотор")
	heat.tick(HOME,.2)
	_near(run.d.processed[4],.2*.75*rate,"стоянка без сети")
	run.d.riding=-1
	v.pos=s.pos+Vector3.FORWARD*30.
	_near(heat.grid(s,.2),1.,"за пределами сети")
	_buy("heat_grid")
	_near(_grid_step(s,.2),2.,"дальность 30 метров")
	heat.tick(HOME,.2)
	v.pos=Vector3(-4.,0.,s.pos.z)
	_near(heat.grid(s,.2),1.,"другой борт")
	v.pos=s.pos+Vector3.RIGHT*3.
	var allowance:float=run.value("tank")-rate*.31
	# Ранее уже была вода. Ставим точно известный остаток бака и
	# синхронизируем испытательные счётчики этой исходной воды.
	var prior:float=allowance-s.water
	s.water=allowance
	run.d.processed[0]+=prior
	run.d.production[0]+=prior
	run.d.melted+=prior
	var old:float=v.heat
	_near(_grid_step(s,.2),1.55,"заполнение последних литров")
	_near(s.water,run.value("tank"),"полный бак")
	_near(old-v.heat,.11,"оплата только до заполнения")
	heat.tick(HOME,.2)
	_near(old-v.heat,.20,"остаток секунды проходит в кузов")
	_near(heat.grid(s,.2),1.,"полный бак не отбирает тепло")
	_mass()

func _salt() -> void:
	_fresh("Бортовая соль, стоимость воды и повторная загрузка")
	_buy("heat_drive",2)
	_ok(not run.invest("heat_salt") and run.improve("yield"),"условие выхода воды")
	_buy("heat_salt")
	var boiler:Dictionary=run.d.stations[0]
	_give(boiler.stock,3,33.)
	run.melt(boiler,2.)
	_near(run.d.salt_kg,0.,"стационарный котёл")
	var amount:=11999.75
	var v:=_vehicle(5)
	var price:float=run.price_per_litre(3)
	var before:float=run.d.money
	_give(v.stock,3,amount)
	for i in 8000:
		heat.tick(HOME,.2)
		if v.stock[3]<.000001:break
	_ok(run.d.crystals==0,"рано выдавать кристалл")
	_near(run.d.salt_kg,amount,"доля до награды")
	_save()
	v=run.vehicle(5)
	_give(v.stock,3,12000.75)
	for i in 4000:
		heat.tick(HOME,.2)
		if v.stock[3]<.000001:break
	_near(run.d.salt_kg,.5,"остаток после двух наград")
	_ok(run.d.crystals==2,"ровно два кристалла")
	_near(run.d.money-before,24000.5*price,"стоимость воды")
	_save()
	heat.tick(HOME,.25)
	_ok(run.d.crystals==2,"без повторной награды")
	_mass()

func _boost() -> void:
	_fresh("Два вида насадок и выключатели")
	for key in ["heat_drive","heat_reserve","heat_idle","heat_nozzle","heat_boost"]:_buy(key)
	for k in 6:
		var v:=_vehicle(k)
		run.d.riding=k
		v.heat=8.
		_near(heat.boost(v,false),1.,"требуется ускорение")
		_near(heat.boost(v,true),1.35 if k>=3 else 1.,"выбор машины")
		if k<3:continue
		run.toggle_part("heat_boost")
		_near(heat.boost(v,true),1.,"проект отключён")
		run.toggle_part("heat_boost")
		heat.burst(v,v.pos+Vector3.UP)
		_near(v.heat,8.-Heat.BOOST_COST[k],"расход импульса")
		v.heat=Heat.BOOST_COST[k]-.01
		_near(heat.boost(v,true),1.,"слабый заряд")
	_ok("Пар" in heat.hint(1,"ЛКМ","Бег") and "Разгон" in heat.hint(5,"ЛКМ","Бег"),"подсказки")
	run.toggle_part("heat_nozzle")
	_ok(not "Пар" in heat.hint(1,"ЛКМ","Бег"),"выключенное сопло")
	_save()
	_ok(not run.enabled("heat_nozzle") and run.enabled("heat_boost"),"параметры при загрузке")

func _stress() -> void:
	_fresh("Двадцать модельных минут на общей линии")
	for key in ["heat_drive","heat_drive","heat_drive","heat_reserve","heat_reserve","heat_reserve","heat_pipes","heat_pipes","heat_idle","heat_grid","heat_grid","heat_nozzle","heat_boost"]:_buy(key)
	_ok(run.improve("yield") and run.improve("auto"),"реализация воды")
	_buy("heat_salt")
	for i in [1,2]: run.new_device(0,Vector3(6.,0.,i*-5.))
	for i in 5: _vehicle(i+1,Vector3(4.5,0.,i*4.-10.))
	var rng:=RandomNumberGenerator.new()
	rng.seed=40126
	var initial:=loads
	var boosted:=0
	var network:=0
	var charged:=0.
	var spent:=0.
	var elapsed:=Time.get_ticks_usec()
	for step in 12000:
		if step%55==0:
			run.d.riding=rng.randi_range(-1,5)
			if run.d.riding==0: run.d.riding=-1
		if step%500==499:_save()
		var before:float=0.
		var added:=0.
		for v in run.d.vehicles:
			before+=heat.stored(v)
			v.drive=rng.randf_range(.12,1.25) if v.kind==run.d.riding else 0.
			added+=minf(heat.capacity()-heat.stored(v),.1*minf(1.,v.drive))
			if step%23==1:_give(v.stock,rng.randi_range(0,5),minf(run.room(v),rng.randf_range(0.,250.)))
		if step%11==0 and run.d.riding<0:_give(run.d.bag,rng.randi_range(0,5),minf(22.,run.value("bag")-S.weight(run.d.bag)))
		for s in run.d.stations:
			if step%43==0:s.active=rng.randf()>.18
			if step%14==1:_give(s.stock,rng.randi_range(0,5),minf(run.room(s),rng.randf_range(0.,350.)))
			var beyond:=_grid_step(s,.1,1.12)
			if beyond>1.:network+=1
		heat.tick(HOME,.1)
		var current:=0.
		for v in run.d.vehicles:
			_ok(0.<=heat.stored(v) and heat.stored(v)<=heat.capacity(),"уровень")
			current+=heat.stored(v)
		var drained:float=before+added-current
		_ok(drained>-.000001 and drained<=.500001,"двойное использование")
		spent+=drained
		charged+=added
		if step%15==13 and run.d.riding>=3:
			var truck:Dictionary=run.vehicle(run.d.riding)
			if heat.boost(truck,true)>1.:
				spent+=Heat.BOOST_COST[truck.kind]
				heat.burst(truck,truck.pos)
				boosted+=1
		_mass()
	var balance:float=charged-spent
	for v in run.d.vehicles: balance-=heat.stored(v)
	_near(balance,0.,"баланс заряда")
	print("Смена · заряд %.3f с · расход %.3f с · подключений %d · импульсов %d · воды %.3f л · загрузок %d · расчёт %.3f с"%[charged,spent,network,boosted,run.d.sold,loads-initial,(Time.get_ticks_usec()-elapsed)*.000001])

func _start() -> void:
	_baseline()
	_reservoir()
	_pipes()
	_grid()
	_salt()
	_boost()
	if "long" in OS.get_cmdline_user_args():_stress()
	print("Контур «Гейзер» · проверок ",checks," · загрузок ",loads," · ошибок ",failures)
	quit(0 if failures==0 else 2)
