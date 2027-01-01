extends "res://tests/novice.gd"
## Два способа оплатить «Кромку» с нуля, затем смежные вагоны через вход.
## Движение и прицел через контроллер, клавиши и события меню. Нет
## телепортаций, доплат и подмены льда. Сравнение той же сцены в двух пакетах.
var explore:=false
var stage_points:=[]
var road:=[]
var checks:=0
var edge_kinds:=[]
var reference:=false
var use_side:=false
var max_cars:=4
var remote_runs:=0
var drop_logged:={}
var presses:=0
var rebuild_ticks:=0

func go()->void:
	var args=OS.get_cmdline_user_args()
	explore="look" in args
	reference="old" in args
	use_side="side" in args
	if "early" in args:max_cars=1
	if "two" in args:max_cars=2
	graphical=DisplayServer.get_name()!="headless"
	profile="pass_%s_%s_%s"%["old" if reference else "new","look" if explore else "mine","side" if use_side else "door"]
	folder="res://.cache/"+profile+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	seed(7868)
	scene=load("res://main.tscn").instantiate()
	scene.test_mode=true
	root.add_child(scene)
	scene.set_process_input(false)
	scene.run.save_path="user://"+profile+".sav"
	scene.prefs.defaults()
	scene.begin(false)
	session=scene.run
	player=scene.player
	smelter=session.d.stations[0]
	started=Time.get_ticks_msec()
	await _advance(20)
	goal=2
	check(session.d.money==0. and session.d.tools==[0],"старт")
	await state("start",false)
	if explore:await _tour()
	else:await rolling()
	await state("first_purchase")
	if failed.is_empty() and not explore and max_cars>=2:
		if session.d.cars[0].get("open",false):
			await crossing(0)
		else:await visit(0)
	if max_cars>=2 and failed.is_empty():
		await leave(0)
		await state("ready")
		for i in range(1,max_cars):
			if not failed.is_empty():break
			await visit(i)
			if not failed.is_empty():break
			await leave(i)
	_release()
	_flush()
	var out={"version":ProjectSettings.get_setting("application/config/version"),"mode":profile,"graphical":graphical,
		"events":checkpoints,"stages":stage_points,"road":road,"extra":extra,"loads":saved_count,"end":_now(),
		"checks":checks,"rebuild_ticks":rebuild_ticks,"return":remote_runs,"errors":failed,"markers":edge_kinds,"volume":session.d.production}
	var f=FileAccess.open(folder+"review.json",FileAccess.WRITE)
	f.store_string(JSON.stringify(out,"\t"))
	f.close()
	print(profile," · ",checks," проверок, ",remote_runs," возвратов, ",saved_count," загрузок  ",failed)
	if not failed.is_empty():
		printerr("НЕУДАЧА ",failed," · ",player.position," ",scene.prompt()," ",player.cross)
		await _snap("error")
		quit(2)
		return
	scene._exit_clean()

func check(ok:bool,what:String)->bool:
	if failed!="":return false
	checks+=1
	if not ok:
		_fail(what)
		printerr(what)
	return ok

func accounting():
	var d:Dictionary=session.d
	var cargo:Array=[.0,.0,.0,.0,.0,.0]
	for v in d.vehicles:
		for i in 6:cargo[i]+=v.stock[i]
	check(absf(d.mined-d.sold-S.weight(smelter.stock)-smelter.water-S.weight(d.bag)-S.weight(cargo))<.0001,"вся добыча")
	var cash:=0.
	for i in 6:
		check(absf(d.production[i]-d.processed[i]-d.bag[i]-smelter.stock[i]-cargo[i])<.0001,"остаток сорта "+str(i))
		cash+=d.processed[i]*C.PRICE[i]
	var revenue:float=smelter.bill
	var wallet:=0.
	for item in d.ledger:
		if item.kind=="sale":revenue+=item.amount
		wallet+=item.amount
	check(absf(cash-revenue)<.001 and absf(wallet-d.money)<.001,"сверка выписки и воды")

func state(key:String,photo:bool=true):
	if failed!="":return
	accounting()
	var r:=_now()
	r.event=key
	r.returns=remote_runs
	r.prompt=scene.prompt()
	r.notes=scene.ui.notes.map(func(n):return n.text)
	if not reference:
		var plan:Dictionary=scene.Unload.resolve(scene)
		r.action=scene.Unload.action(scene,plan,r.bag)
		r.loadinfo=scene.ui.shipping_text(plan,r.bag,r.capacity,r.prompt,true)
		r.wallet=scene.ui.cash_rows.map(func(m):return scene.ui._cash_title(m))
		r.receiver=plan.type
	r.hub=scene.logistics.port_at(player.position)
	r.keys=presses
	stage_points.append(r)
	print(key," · %.1f с · %d попаданий · %.2f ₽ · %d сдач · %.1f м "%[r.elapsed,r.hits,r.money,r.trips,r.metres],r.prompt," · ",r.notes)
	if photo:await _snap(key)

func cut(alternate:bool=false):
	if failed!="":return
	while player.miner.rest>0. and failed.is_empty():await _advance()
	await _advance(4)
	_press("secondary" if alternate else "primary")
	clicks+=1
	while player.miner.windup>=0. and failed.is_empty():await _advance()
	await _advance(9)

func batch(label:String,pic:bool=false):
	if failed!="":return
	# Снимок ждёт кадр, плавильня в это время работает. Обе стороны
	# расчёта сверяем в одном такте непосредственно вокруг передачи.
	if pic:await state(label+"_before")
	var kg:=S.weight(session.d.bag)
	var water:float=smelter.water
	var before:float=session.d.money
	var old:float=smelter.bill
	var receiver:Dictionary={} if reference else scene.Unload.resolve(scene)
	var to_body:bool=receiver.get("type","")=="body"
	var cargo:Array=receiver.dst.stock.duplicate() if to_body else []
	var start_bag:Array=session.d.bag.duplicate()
	var p:=scene.prompt() as String
	var sold:float=session.d.sold
	var bins:Array=receiver.dst.stock.duplicate() if receiver.has("dst") else []
	_press("transfer")
	presses+=1
	var after:=S.weight(session.d.bag)
	if not reference:
		var old_water:float=.0 if to_body else water
		check(absf(session.d.sold-sold-old_water)<.00001,"нажатие продаёт ровно готовые литры")
		check(absf(session.d.money-before-(.0 if to_body else old))<.00001,"изменение счёта в такт передачи")
		if receiver.type=="wire":
			for sort in bins.size():
				check(absf(bins[sort]+start_bag[sort]-session.d.bag[sort]-receiver.dst.stock[sort])<.00001,"баланс рукава, сорт "+str(sort))
			print("Рукав № %03d   до нажатия %.5f л на %.5f ₽   продано %.5f л за %.5f ₽   принято %.5f кг"%[receiver.via+1,water,old,session.d.sold-sold,session.d.money-before,kg-after])
	await _advance(9)
	road.append([label,kg-after,water,session.d.money-before,session.d.hits,walked,p])
	if pic:await state(label+"_after")
	if not reference:
		if label=="filled":
			check(p.begins_with(scene.prefs.label("transfer")),"настоящая клавиша у двери")
			check(not scene.ui.notes.any(func(n):return n.text.contains("Рюкзак полон")),"нет предупреждения о полном рюкзаке после передачи")
		if label=="mixed" and old>.001:
			check(scene.ui.cash_rows.any(func(m):return scene.ui._cash_title(m).begins_with("Продано ") and scene.ui._cash_title(m).ends_with(" л воды")),"выплата названа отдельно")
	if not check(kg<.001 or after<kg-.00001,"передача "+label+" у "+str(player.position)):return
	if to_body:
		check(absf(session.d.money-before)<.00001 and smelter.bill>=old,"погрузка в кузов не продаёт воду на базе")
		for k in cargo.size():
			check(absf(cargo[k]+start_bag[k]-receiver.dst.stock[k]-session.d.bag[k])<.00001,"передача в кузов по сорту "+str(k))
	else:check(absf(session.d.money-before-old)<.00001,"оплата относится к уже готовой воде")
	accounting()

func rolling():
	# Начальный ракурс рассчитан на ручку. Проверяем приём с дальнего края радиуса.
	await cut()
	await cut()
	if not check(_tag()=="door","доступ к ручке"):return
	_press("interact")
	await _advance(37)
	await _walk(Vector3(3.41,0.,6.57))
	await state("near",false)
	var due:=C.TOOLS[1][1] as float
	var first:=true
	var short:=false
	var first_at:=0
	for z in [6.9,7.44,7.9,8.35,6.42,5.94,5.46,4.98,4.55]:
		for y in [.59,1.08,1.56,2.01,2.46,2.94,3.38,.32]:
			for pass_id in 3:
				if failed!="" or session.d.money>=due:break
				await _aim(Vector3(1.99,y,z))
				await _advance(3)
				var target:Dictionary=player.look_ray(session.range_of(0))
				if target.is_empty() or not target.collider.has_meta("ice_id"):break
				var previous:int=session.d.hits
				await cut()
				if previous==session.d.hits:break
				var bag:=S.weight(session.d.bag)
				var partial:bool=not first and not short and session.d.hits>=first_at+3
				if bag>=session.value("bag")-.002 or partial or session.d.money+bag+smelter.bill+S.weight(smelter.stock)>=due:
					if first:
						first_at=session.d.hits
						_press("primary")
						await _advance(7)
					await batch("filled" if first else ("mixed" if partial else "load"),first or partial)
					first=false
					if partial:short=true
					if session.d.money+smelter.bill+S.weight(smelter.stock)>=due:
						while S.weight(smelter.stock)>EPS and failed=="":await _advance()
						if session.d.money<due:await batch("pay")
	if failed!="":return
	if not check(session.d.money>=due,"у одной двери не удалось накопить"):return
	await state("enough")
	await _stage(1)
	await reload_game()
	await state("restored")

func location(i:int)->Vector3:
	return Vector3(3.66,0.,5.8-20.*i)

func near_hub(i:int)->bool:
	return scene.logistics.port_at(player.position)>=0 or not scene.logistics.nearest(player.position,[0,1],5.).is_empty()

func takeaway(i:int,force:bool=false):
	if failed!="" or S.weight(session.d.bag)<.0001 or (not force and S.weight(session.d.bag)<session.value("bag")-.002):return
	var here:Vector3=player.position
	if use_side and i>0 and not near_hub(i):
		var side=scene.route.services[i].side_post
		if side and scene.Line.usable(session.d,i):
			var away:=Vector3(3.43,0.,side.mount.z)
			if scene.logistics.side_at(player.position)!=i:await _walk(away)
			if not check(scene.logistics.side_at(player.position)==i,"рядом с внешним приёмником "+str(i)):return
			await _aim(side.mount)
			await _advance(10)
			await batch("side_"+str(i+1),not drop_logged.has(i))
			drop_logged[i]=true
			if not check(not session.d.cars[i].get("shipped",false),"отличается от почтового поручения"):return
			if here.distance_to(player.position)>.35:await _walk(Vector3(maxf(here.x,3.54),0.,here.z))
			return
	if not near_hub(i):
		remote_runs+=1
		await _walk(location(i-1) if i>0 else Vector3(4.22,0.,7.14))
		await batch("walk_"+str(i),remote_runs==1)
		await _walk(Vector3(maxf(here.x,3.6),0.,here.z))
	else:await batch("onsite_"+str(i))

func visit(i:int):
	var code:=str(i+1)
	if use_side and i>0:
		await find_receiver(i)
		if failed!="":return
	await _walk(location(i))
	await _aim(scene.route.cars[i].handle_pos())
	await _advance(12)
	await state("arrive_"+code)
	for j in 8:
		if failed!="" or _tag()=="door":break
		await takeaway(i)
		await _aim(scene.route.cars[i].handle_pos())
		await cut()
	if not check(_tag()=="door","не удалось освободить ручку "+code):return
	_press("interact")
	await _advance(43)
	check(session.d.cars[i].get("open",false),"открытие "+code)
	await state("handle_"+code)
	await crossing(i)

func crossing(i:int):
	var code:=str(i+1)
	await _walk(location(i))
	for j in 45:
		if failed!="" or not scene.route.ramp_blocked(i):break
		await takeaway(i)
		if failed!="":return
		# На крупной выемке меш и коллизия публикуются вместе. В это
		# время точку следующего удара не выдаём. Дождаться новой геометрии
		# или выезда трапа, не подменяя ни лёд, ни состояние механизма.
		if player.foot_of_ramp==Vector3.ZERO and scene.route.ramp_blocked(i):
			var field=scene.route.fields[i]
			var waiting:=0
			while waiting<90 and player.foot_of_ramp==Vector3.ZERO and scene.route.ramp_blocked(i):
				if field.is_rebuilding():
					check(not scene.route.cars[i]._step.visible,"ступени сложены при смене геометрии")
					check(scene.route.cars[i]._ramp.collision_layer==0,"нет подъёма при смене геометрии")
				if failed!="":return
				waiting+=1
				await _advance()
			rebuild_ticks+=waiting
			print("Контроль лестницы № ",code," ожидание в тактах ",waiting," после ",session.d.hits," ударов, блокировка ",scene.route.ramp_blocked(i))
		if not scene.route.ramp_blocked(i):break
		if not check(player.foot_of_ramp!=Vector3.ZERO,"мешающий лёд под ступенью"):return
		await _aim(player.foot_of_ramp)
		await _advance(7)
		var prev:int=session.d.hits
		await cut()
		if prev==session.d.hits:
			await _walk(location(i)+Vector3(-.59,0.,0.))
			await _aim(player.foot_of_ramp)
			await cut(true)
			await _walk(location(i))
	if not check(not scene.route.ramp_blocked(i),"не выходит трап "+code):return
	await _advance(45)
	await _aim(Vector3(1.59,1.7,-20.*i+5.8))
	await _advance(9)
	await state("stairs_"+code)
	await reload_game()
	await finish_door(i)

func finish_door(i:int):
	var code:=str(i+1)
	for j in 23:
		if failed!="":return
		if player.doorway.point==Vector3.ZERO:
			var field=scene.route.fields[i]
			var updating:bool=field.is_rebuilding()
			var ticks:=0
			while field.is_rebuilding() and ticks<90 and failed=="":
				await _advance()
				ticks+=1
			if not check(not field.is_rebuilding(),"дожидаемся публикации поверхности"):return
			await _advance(3)
			print("Кромка № ",code," после ",session.d.hits," ударов. Обновлялась ",updating," тактов ",ticks," после обновления ",player.doorway.point," в ",player.position)
			if player.doorway.point==Vector3.ZERO:break
		await takeaway(i)
		if failed!="":return
		var point:Vector3=player.doorway.point
		if point==Vector3.ZERO:break
		await _aim(Vector3(1.59,1.6,-20.*i+5.8))
		await _advance(6)
		var desc:String=player.doorway.description
		if not edge_kinds.has(desc):
			edge_kinds.append(desc)
			await state("edge_"+code+"_"+str(j))
		await _aim(point)
		await _advance(7)
		var prev:int=session.d.hits
		await cut(desc.contains("края"))
		if prev==session.d.hits:
			await _walk(location(i)+Vector3(-.48,0.,0.))
			await _aim(point)
			await cut()
	if not check(player.doorway.point==Vector3.ZERO,"мешает проходу "+code):return
	await state("clear_"+code,false)
	await _walk(Vector3(0.,0.,5.8-20.*i))
	if not check(scene._in_saloon(i),"не удалось войти "+code):return
	await _aim(scene.route.cars[i].breaker_pos())
	await _advance(10)
	if not check(_tag()=="breaker","найден щиток "+code):return
	_press("interact")
	if i==0:await _take_lever()
	await _advance(23)
	await state("lit_"+code)
	if not reference and i==1:
		var mass:=S.weight(session.d.bag)
		var bar:String=scene.ui.shipping_text(scene.Unload.resolve(scene),mass,session.value("bag"),scene.prompt(),true)
		check(bar.contains("Лоток № 001") and (bar+scene.prompt()).contains(scene.prefs.label("transfer") if mass>.001 else "можно сдавать"),"объяснение связи вагонов")
	if use_side and i==3:check(scene.Line.district_heat(session.d,smelter.pos),"обратная тепловая магистраль")
	check(S.Power.on(session.d,i),"восстановлено питание "+code)
	await reload_game()
	if S.weight(session.d.bag)>.001 and near_hub(i):await batch("port_"+code,true)
	await _advance(35)
	await state("inside_"+code,false)

func leave(i:int):
	if failed!="":return
	var here:=location(i)
	if player.position.x<1.6:
		await _walk(Vector3(.08,0.,here.z))
		await _walk(here+Vector3(.34,0.,0.))
	if S.weight(session.d.bag)>.001 or smelter.bill>.001:
		await batch("exit_"+str(i+1))
	await state("left_"+str(i+1),false)
	if use_side and i==2:
		var wheel:Vector3=scene.route.services[i].side_post.mount
		await _walk(Vector3(3.28,0.,wheel.z))
		await _aim(wheel)
		await _advance(17)
		if not check(_tag()=="side_post","поворот в сторону кухни"):return
		_press("interact")
		await _advance(48)
		await state("to_kitchen")
		await reload_game()
		check(scene.Line.selected(session.d)==2 and not scene.Line.enabled(session.d,2),"лебёдка осталась у кухни")
	if use_side and i==3:
		await reload_game()
		check(scene.Line.district_heat(session.d,smelter.pos),"обогрев сохранился")

func find_receiver(i:int):
	var code:=str(i+1)
	await _walk(location(i)+Vector3(.581,0.,3.81))
	await _aim(scene.route.cars[i].handle_pos())
	await _advance(24)
	var visible:bool=player.coupling!=null and player.camera.is_position_in_frustum(player.coupling.mount)
	await state("approach_"+code)
	if i==3:
		await kitchen()
		return
	if not check(visible,"виден наружный механизм "+code):return
	var point:Vector3=player.coupling.mount
	await _walk(Vector3(3.205,0.,point.z))
	await _aim(point)
	await _advance(17)
	await state("frozen_"+code)
	if not check(_tag()!="side_post" and not scene.Line.enabled(session.d,i),"нельзя включить сквозь лёд"):return
	var reloaded:=false
	for j in 17:
		if failed!="":return
		var unit=scene.route.services[i].side_post
		if unit.free:break
		await takeaway(i)
		if failed!="":return
		unit=scene.route.services[i].side_post
		if j>0 and not reloaded:
			await reload_game()
			unit=scene.route.services[i].side_post
			reloaded=true
		var cell:Vector3=unit.mark
		if not check(cell!=Vector3.ZERO,"видна точка скола"):return
		await _aim(cell)
		await _advance(9)
		var prev:int=session.d.hits
		await cut()
		if not check(session.d.hits>prev,"удар по скобе "+code):return
	await _aim(point)
	await _advance(17)
	await state("lever_"+code)
	if not check(_tag()=="side_post","доступен привод "+code):return
	_press("interact")
	await _advance(51)
	await state("activated_"+code)
	if not check(scene.Line.enabled(session.d,i),"включился механизм "+code):return
	await reload_game()
	check(scene.logistics.side_at(player.position)==i,"сохранение работающего приёмника")
	await takeaway(i,true)

func kitchen():
	var pickup:=S.Waybill.target(3)
	await _walk(Vector3(3.38,0.,pickup.z))
	await _aim(pickup)
	await _advance(15)
	await state("cover")
	if not check(scene.logistics.side_at(player.position)<0,"багаж закрывает люк"):return
	for j in 19:
		if failed!="":return
		if player.package and player.package.count==6:break
		await takeaway(3)
		await _aim(pickup)
		await _advance(9)
		# Пока несли лёд, могла освободиться последняя точка. В игре
		# уже видно «Забрать груз», удар по седьмому креплению лишний.
		if player.package and player.package.count==6 and _tag()=="package":break
		if not check(player.package and player.package.mark!=Vector3.ZERO,"доступна ведомость у кухни"):return
		await _aim(player.package.mark)
		await cut()
	await _aim(pickup)
	await _advance(14)
	if not check(_tag()=="package","крепления у кухни"):return
	var prev:float=session.d.money
	_press("interact")
	await _advance(39)
	await state("uncovered")
	check(absf(session.d.money-prev-180.)<.00001,"сохранена награда за ведомость")
	await reload_game()
	if not check(scene.logistics.side_at(player.position)==3,"кухня приняла лебёдку"):return
	_press("interact")
	await _advance(9)
	check(absf(session.d.money-prev-180.)<.00001,"нет второй награды")
	await takeaway(3,true)
