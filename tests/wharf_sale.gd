extends "res://tests/loading.gd"
## Первая продажа с места появления. Без выдачи ресурсов и без подмены
## луча камеры. Отдельный запуск с -- resume читает оба снимка с диска,
## -- loading прогоняет прежний стенд в изолированном профиле.
const PROFILE="user://wharf_sale/"

func _band()->String:
	var offer:=Drop.resolve(scene)
	return scene.ui.shipping_text(offer,S.weight(session.d.bag),session.value("bag"),scene.prompt(offer),scene.prefs.opts.hints and session.d.objective)

func _bind()->void:
	session=scene.run
	player=scene.player
	smelter=session.d.stations[0]

func go()->void:
	var args:=OS.get_cmdline_user_args()
	var again:=args.has("resume")
	graphical=DisplayServer.get_name()!="headless"
	var id:="%dx%d"%[root.size.x,root.size.y] if graphical else "logic"
	if args.has("loading"):id="loading_"+id
	folder="res://.cache/wharf_sale/"+id+("/resume/" if again else "/first/")
	for p in [folder,PROFILE]:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(p))
	scene=load("res://main.tscn").instantiate()
	scene.test_mode=true
	root.add_child(scene)
	scene.run.save_path=PROFILE+id+".sav"
	scene.prefs.save_path=PROFILE+id+".cfg"
	scene.prefs.defaults()
	scene.prefs.opts.hints=true
	scene.prefs.opts.caption_scale=1.35
	if again:scene.prefs.load_options()
	started=Time.get_ticks_msec()
	if scene.begin(again,not again and not args.has("loading")):
		_bind()
		if scene.chapter.cinematic:
			# Штатный пропуск вступления ставит передачу в очередь.
			scene.chapter.skip()
		await _advance(20)
		if args.has("loading"):
			await receive()
			if failed=="":await boilers()
		else:
			if not again:await _first()
			if failed=="":await _sale(again)
			if failed=="" and not again:await _layout()
	else:failed="Вход в игру"
	_release()
	print("Первая продажа · ",id," · проверок ",tests," · ","успешно" if failed=="" else failed)
	if failed!="":
		printerr(failed)
		await _snap("error")
		quit(2)
	else:scene._exit_clean()

func _first()->void:
	var start:Vector3=player.position
	for n in 2:
		_press("primary")
		await _advance(48)
		print("Удар ",n+1,"  ",S.weight(session.d.bag)," кг, ",scene.prompt()," ",_tag())
	if not expect(session.d.hits==2 and _tag()=="door","После двух ударов доступна ручка"):return
	_key(KEY_E)
	await _advance(60)
	if not expect(session.d.cars[0].open and scene.route.ramp_blocked(0),"Лёд под трапом остался"):return
	if not expect(Drop.resolve(scene).type=="station" and player.position.distance_to(start)<.03,"Сдача с исходной позиции"):return
	_key(KEY_R)
	if not expect(session.d.money==0. and S.weight(session.d.bag)==0. and S.weight(smelter.stock)>.0,"Лёд принят, деньги не начислены"):return
	if not expect(is_equal_approx(scene.ui.goods_life,3.55),"Квитанция в начале"):return
	await _advance(19)
	print("Плавка ",smelter.bill,"  ",scene.prompt(),"  ",_band())
	if not expect(S.weight(smelter.stock)>.0 and smelter.bill>0. and _band().contains("В плавке") and _band().contains(S.Ledger.rub(smelter.bill,false)),"Часть воды готова"):return
	_check_bins()
	await _snap("partial")
	_press("pack")
	var paused:Dictionary=session.d.duplicate(true)
	_key(KEY_R)
	await _advance(30)
	if not expect(scene.ui.page=="pack" and session.d==paused,"В рюкзаке не идут плавка и продажа по горячей клавише"):return
	_press("pack")
	var seen:=false
	for tick in 234:
		var before:float=scene.ui.goods_life
		await _advance()
		if before>0. and scene.ui.goods_life==0.:
			seen=true
			if not expect(_band().contains("R   Продать воду") and _band().contains("9,35 ₽"),"В момент смены квитанции видна продажа"):return
			await _snap("handover")
	if not expect(seen,"Снятие квитанции"):return
	print("Готово ",smelter.bill,"  ",scene.prompt(),"  ",_band())
	await _snap("ready")
	if graphical:
		var rect:Rect2=scene.ui.caption_area
		var p:Vector2=scene.ui.ramp_screen
		if not expect(rect.has_area() and p!=Vector2.ZERO and not rect.grow(18.).has_point(p),"Видны титры и место удара под трапом"):return
	if not expect(scene.ui.goods_life==0. and session.d.money==0. and smelter.bill>0. and S.weight(smelter.stock)==0.,"Квитанция погасла, бак готов"):return
	if not expect(_band().contains("R   Продать воду") and _band().contains(S.Ledger.rub(smelter.bill,false)),"Пропала продажа или сумма"):return
	if not expect(scene.prompt()!="Подойдите ближе" and scene._station_hint(smelter,"E   ").contains(S.Ledger.rub(smelter.bill,false)),"Цена при другом способе продажи и дистанция до льда"):return
	_check_bins()
	_press("pack")
	await _advance(4)
	await _snap("pack")
	_press("pack")
	if not expect(scene.save_game(),"Запись до продажи"):return
	var due:float=smelter.bill
	_key(KEY_R)
	_key(KEY_R)
	if not expect(is_equal_approx(session.d.money,due) and session.d.ledger.size()==1 and smelter.bill==0.,"С того же места — одна выплата по R"):return
	_check_bins()
	await _snap("original")
	if not expect(scene.begin(true),"Возврат к первой продаже"):return
	_bind()
	await _advance(20)
	_key(KEY_H)
	if not expect(_band()=="","Подсказка выключена горячей клавишей"):return
	await _advance(3)
	await _snap("hidden")
	_key(KEY_H)
	scene.prefs.opts.hints=false
	if not expect(_band()=="","Подсказка выключена в настройках"):return
	scene.prefs.opts.hints=true
	scene.prefs.assign("transfer",KEY_U)
	# Взгляд в сторону сохраняет продажу в радиусе приёма, а уход убирает.
	await _aim(player.camera.global_position+Vector3.UP*2.+Vector3.RIGHT)
	await _advance(4)
	await _snap("away")
	if not expect(scene.prompt().begins_with("U   Продать воду") and _band()==scene.prompt(),"При повороте камеры доступна та же продажа"):return
	if graphical and not expect(scene.ui.hud_action=="","Нет дубля под прицелом"):return
	await _walk(Vector3(4.18,0.,2.8))
	if not expect(not Drop.can_sell(Drop.resolve(scene)) and not _band().contains("Продать"),"За пределами приёма предложение снято"):return
	_key(KEY_U)
	if not expect(session.d.money==0. and smelter.bill>0.,"Удалённой продажи нет"):return
	await _snap("far")

func _sale(again:bool)->void:
	var due:float=smelter.bill
	if not again:
		if not expect(scene.begin(true),"Загрузка до продажи"):return
		_bind()
		await _advance(20)
	if not expect(scene.prefs.label("transfer")=="U" and _band().contains("U   Продать воду") and _band().contains(S.Ledger.rub(due,false)),"Продажа после загрузки"):return
	await _snap("restored")
	_key(KEY_R)
	if not expect(session.d.money==0. and smelter.bill==due,"Старая клавиша отключена"):return
	_key(KEY_U)
	_key(KEY_U)
	if not expect(smelter.water==0. and smelter.bill==0. and is_equal_approx(session.d.money,due) and session.d.ledger.size()==1,"Выручка зачислена один раз"):return
	_check_bins()
	if not expect(not _band().contains("Продать"),"После продажи подсказка снята"):return
	await _advance(8)
	await _snap("paid")
	# При перезапуске не замещаем контрольный снимок первой выплаты.
	session.save_path=session.save_path.get_basename()+"_paid.sav"
	if not again and not expect(scene.save_game(),"Запись после продажи"):return
	if not expect(scene.begin(true),"Загрузка после продажи"):return
	_bind()
	await _advance(20)
	_key(KEY_U)
	expect(is_equal_approx(session.d.money,due) and session.d.ledger.size()==1 and not _band().contains("Продать"),"Повтор после загрузки не оплачен")
	_check_bins()

func _layout()->void:
	# Отдельный стенд после чистого прохождения, без записи в сохранение.
	# Проверяем длинное назначение, большую сумму, цель покупки и масштаб.
	scene.ui.clear_receipts()
	session.d.sold=1200000.
	session.d.levels.tank=6
	smelter.stock[0]=86000.
	smelter.water=900000.
	smelter.bill=1324000.21
	S.Wish.toggle(session,"tools",1)
	scene.prefs.bind("transfer",KEY_KP_MULTIPLY)
	scene.ui._accepted(smelter,86000.,-1)
	await _advance(5)
	await _snap("wide")
	var line:=_band()
	var space:float=scene.ui.size.x-505.-38.
	print("Полоса ",scene.ui.length(line,16,scene.ui.heavy)," / ",space," · ",line)
	if not expect(line.contains(scene.prefs.label("transfer")) and line.contains(S.Ledger.rub(smelter.bill,false)),"Большая сумма на полосе"):return
	if graphical:
		if not expect(scene.ui.length(line,13,scene.ui.heavy)<=space and scene.ui.info_shift>38.,"Помещается на холсте и ниже цели"):return
	var previous:=smelter.duplicate(true)
	previous.bill=55.85
	var offer:={"type":"station","dst":previous}
	var label:String=scene.ui.shipping_text(offer,.0,session.value("bag"),"E",true)
	if not expect(label.contains("55,85 ₽") and not label.contains("Принято"),"У другой плавильни показана только её цена"):return
	smelter.active=false
	expect(not Drop.can_sell(Drop.resolve(scene)) and not _band().contains("Продать"),"Выключенная плавильня")
